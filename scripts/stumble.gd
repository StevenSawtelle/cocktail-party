extends Arena
## Stumble Home. A maze of motel screens, seen through your own eyes. Each of you has a room of your own, under one of the
## four big signs.
## You see the way from above first. Every round you have had one more, and the floor tips a little further.
const CELL := 2.4
const NX := 10
const NZ := 10
const T := .17           ## half as thick as a screen
const HIGH := 2.3        ## and how tall
const HEAD := 1.95       ## how high your eyes are
const SIGNS := ["martini", "star", "sun", "cactus"]
const NAMES := ["glass", "star", "sun", "cactus"]
const TINTS := [["0f8f8a", "0b6a70"], ["d8482a", "a32c24"], ["f0a030", "c8741c"], ["7a3590", "56246c"]]
const PAY := [3, 2, 1, 0]
var clock := 0.0
var views := []          ## one for each person at this computer: {s, cam, sub, who, rect, up}
var grabbed := false
var vert := {}           ## which screens stand: Vector2i(line, row), and Vector2i(column, line)
var flat_ := {}
var hedge: Node3D        ## this round's screens
var rooms := [0, 1, 2, 3]      ## seat: which side their room is on
var water := {}          ## number: {x, z, n}
var home_ := []          ## who is back, first one first
var over_ := false
var round_ := 0
var flags := []          ## mark the four doors while you look down from above
var dist_ := [{}, {}, {}, {}]      ## side: steps to its door from every square

func _ready() -> void:
	jumps = false
	bumps = false
	steps = true
	keep = false
	half = Vector2(12, 12)
	scene(24, 14)
	var l := locals()
	for i in l.size():
		var v := {s = l[i], cam = cam, sub = null, who = [], rect = Rect2(), up = 1.0}
		if l.size() > 1:
			v.sub = SubViewport.new()
			v.sub.world_3d = get_viewport().find_world_3d()
			v.sub.msaa_3d = get_viewport().msaa_3d
			v.sub.render_target_update_mode = SubViewport.UPDATE_ALWAYS
			add_child(v.sub)
			v.cam = Camera3D.new()
			v.cam.environment = cam.environment
			v.sub.add_child(v.cam)
			v.cam.make_current()
		v.cam.far = 160.0
		v.cam.near = .05
		# everybody is drawn once for each view, turned to face whoever is looking
		v.cam.cull_mask = 1 | 2 << i
		for s in S:
			Garnish.shade = false
			Garnish.backs = true
			var c := Garnish.make(self, look_of(s.p), Vector3.ZERO, SIZE)
			Garnish.shade = true
			Garnish.backs = false
			_layer(c, 2 << i)
			v.who.append(c)
		views.append(v)
	if l.size() > 1: cam.cull_mask = 0
	for s in S: _layer(s.g, 1 << 19)
	cam.environment.background_color = Color("6a1f55")
	_begin()

func frame() -> void: pass

static func _layer(n: Node, k: int) -> void:
	if n is VisualInstance3D: n.layers = k
	for c in n.get_children(): _layer(c, k)

# ---------- the maze ----------
func has_v(l: int, r: int) -> bool: return vert.has(Vector2i(l, r))
func has_f(c: int, l: int) -> bool: return flat_.has(Vector2i(c, l))

## How high whatever stands here is: a screen, or nothing.
func high(x: float, z: float, more := 0.0) -> float:
	var u := (x + half.x) / CELL
	var w := (z + half.y) / CELL
	var t := (T + more) / CELL
	var l := roundi(u)
	if absf(u - l) < t and (has_v(l, floori(w - t)) or has_v(l, floori(w + t)) or has_v(l, floori(w))): return HIGH
	l = roundi(w)
	if absf(w - l) < t and (has_f(floori(u - t), l) or has_f(floori(u + t), l) or has_f(floori(u), l)): return HIGH
	return 0.0
## Nobody gets closer to a wall than an arm's length, so nothing ever pokes through one.
const CLEAR := .52
func floor_at(x: float, z: float) -> float:
	if absf(x) > half.x - .3 or absf(z) > half.y - .3: return HIGH
	return high(x, z, CLEAR)

func cell(x: float, z: float) -> Vector2i: return Vector2i(clampi(floori((x + half.x) / CELL), 0, NX - 1), clampi(floori((z + half.y) / CELL), 0, NZ - 1))
func mid(c: Vector2i) -> Vector2: return Vector2((c.x + .5) * CELL - half.x, (c.y + .5) * CELL - half.y)
func open(c: Vector2i, d: Vector2i) -> bool:
	var o := c + d
	if o.x < 0 or o.y < 0 or o.x >= NX or o.y >= NZ: return false
	if d.x: return not has_v(maxi(c.x, o.x), c.y)
	return not has_f(c.x, maxi(c.y, o.y))
const FOUR := [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]

## The square in front of the door on this side, and where the door is.
func door(k: int) -> Vector2:
	var far: float = half.y if k % 2 == 0 else half.x
	var p := Vector3(CELL / 2, 0, -far).rotated(Vector3.UP, -k * PI / 2)
	return Vector2(p.x, p.z)

## The same place, a quarter of the way round.
func _quarter(c: Vector2i) -> Vector2i: return Vector2i(NX - 1 - c.y, c.x)
## Takes a screen away on all four sides at once.
func _all(c: Vector2i, d: Vector2i) -> void:
	for k in 4:
		_knock(c, d)
		c = _quarter(c)
		d = Vector2i(-d.y, d.x)
func _in(c: Vector2i) -> bool: return c.x >= 0 and c.y >= 0 and c.x < NX and c.y < NZ

## One pattern, turned round the middle four times. So every way home is as long as the others, with as many corners.
func _maze() -> void:
	vert.clear()
	flat_.clear()
	for l in range(1, NX): for r in NZ: vert[Vector2i(l, r)] = true
	for c in NX: for l in range(1, NZ): flat_[Vector2i(c, l)] = true
	# an open square in the middle to set off from
	var a := Vector2i(NX / 2, NZ / 2)
	var seen_ := {}
	var see := func(c: Vector2i) -> void:
		for k in 4:
			seen_[c] = true
			c = _quarter(c)
	see.call(a)
	_all(a, Vector2i.LEFT)
	var path := [a]
	while path:
		var c: Vector2i = path.back()
		var to := FOUR.filter(func(d): return _in(c + d) and not seen_.has(c + d))
		if to.is_empty():
			path.pop_back()
			continue
		var d: Vector2i = to[randi() % to.size()]
		_all(c, d)
		see.call(c + d)
		path.append(c + d)
	# and a second way round here and there, the same for everybody
	for i in int(tu("gaps")) / 4:
		var c := Vector2i(randi() % NX, randi() % NZ)
		var d: Vector2i = FOUR[randi() % 4]
		if _in(c + d): _all(c, d)
	for k in 4: _steps(k)

## How many steps every square is from one of the doors.
func _steps(k: int) -> void:
	var at_ := door(k)
	var a := cell(clampf(at_.x, -half.x + .1, half.x - .1), clampf(at_.y, -half.y + .1, half.y - .1))
	var d_ := {a: 0}
	var l_ := [a]
	while l_:
		var c: Vector2i = l_.pop_front()
		for d in FOUR: if open(c, d) and not d_.has(c + d):
			d_[c + d] = d_[c] + 1
			l_.append(c + d)
	dist_[k] = d_

## How long the shortest way home is.
func _near() -> int: return range(4).map(func(k): return dist_[k].get(Vector2i(NX / 2, NZ / 2), 0)).min()

func _knock(c: Vector2i, d: Vector2i) -> void:
	var o := c + d
	if d.x: vert.erase(Vector2i(maxi(c.x, o.x), c.y))
	else: flat_.erase(Vector2i(c.x, maxi(c.y, o.y)))

## The screens, painted like the wall they stand nearest to, so you can tell which way you are going.
func _build() -> void:
	if is_instance_valid(hedge): hedge.free()
	hedge = Kit.grp(W)
	var g := Kit.grp(hedge)
	var put_ := func(x: float, z: float, wide: float, deep: float) -> void:
		var a := absf(x) / half.x
		var b := absf(z) / half.y
		var k := (0 if z < 0 else 2) if b > a else 1 if x > 0 else 3
		Kit.add(g, Kit.extrude(Kit.rrect(wide, HIGH - .1, .04), deep), Kit.paint(TINTS[k][0], TINTS[k][1]), Vector3(x, (HIGH - .1) / 2, z), 1.0, {line = .0035})
		Kit.add(g, Kit.extrude(Kit.rrect(wide + .14, .16, .05), deep + .14), "cream", Vector3(x, HIGH - .08, z), 1.0, {line = .0035})
		# a band of paint along both sides
		var n := maxi(1, roundi(maxf(wide, deep) / 1.2))
		for i in n: for side in [-1, 1]:
			var f := Kit.grp(g, x, 1.2, z)
			f.rotation.y = (0.0 if side > 0 else PI) if wide > deep else side * PI / 2
			var u := (i - (n - 1) / 2.0) * (maxf(wide, deep) - .54) / n   # clear of the posts
			Kit.paper(f, Kit.poly([[-.34, 0], [0, .5], [.34, 0], [0, -.5]]), "fff0d0", Vector3(u, 0, T + .012))
			Kit.paper(f, Kit.poly([[-.2, 0], [0, .3], [.2, 0], [0, -.3]]), TINTS[k][1], Vector3(u, 0, T + .02))
	# a screen runs from post to post, and its ends are always inside one. So no two screens ever share a face, or a corner
	var post := func(x: float, z: float) -> void:
		var b := absf(z) / half.y > absf(x) / half.x
		var k := (0 if z < 0 else 2) if b else 1 if x > 0 else 3
		Kit.add(g, Kit.extrude(Kit.rrect(.54, HIGH + .02, .03), .54), Kit.flat(TINTS[k][1]), Vector3(x, (HIGH + .02) / 2, z), 1.0, {line = .0035})
		Kit.add(g, Kit.extrude(Kit.rrect(.66, .2, .05), .66), "cream", Vector3(x, HIGH + .04, z), 1.0, {line = .0035})
	var posts := {}
	for l in range(1, NX):
		var r := 0
		while r < NZ:
			var e := r
			while e < NZ and has_v(l, e):
				e += 1
				if has_f(l - 1, e) or has_f(l, e): break
			if e > r:
				var a0 := r * CELL - (T if r == 0 else 0.0)
				var a1 := e * CELL + (T if e == NZ else 0.0)
				put_.call(l * CELL - half.x, (a0 + a1) / 2 - half.y, T * 2, a1 - a0)
				for n in [r, e]: if n > 0 and n < NZ: posts[Vector2i(l, n)] = true
			r = e if e > r else r + 1
	for l in range(1, NZ):
		var c := 0
		while c < NX:
			var e := c
			while e < NX and has_f(e, l):
				e += 1
				if has_v(e, l - 1) or has_v(e, l): break
			if e > c:
				var a0 := c * CELL - (T if c == 0 else 0.0)
				var a1 := e * CELL + (T if e == NX else 0.0)
				put_.call((a0 + a1) / 2 - half.x, l * CELL - half.y, a1 - a0, T * 2)
				for n in [c, e]: if n > 0 and n < NX: posts[Vector2i(n, l)] = true
			c = e if e > c else c + 1
	for q in posts: post.call(q.x * CELL - half.x, q.y * CELL - half.y)
	Kit.bake(g)
	# four doors stand open with the light on, one for each of you, with your own colour round it
	flags.clear()
	for p in 4:
		var k: int = rooms[p]
		var c := G.colour(S[p].p)
		var at_ := door(k)
		var d := Kit.grp(hedge, at_.x, 0, at_.y)
		d.rotation.y = -k * PI / 2
		Kit.paper(d, Kit.rrect(2.5, 3.56, .14), Kit.INK, Vector3(0, 1.7, -.21))
		Kit.paper(d, Kit.rrect(2.36, 3.46, .1), c, Vector3(0, 1.7, -.2))
		Kit.paper(d, Kit.rrect(1.9, 3.14, .06), "ffd84a", Vector3(0, 1.6, -.19))
		Sets.icon(d, SIGNS[k], "f03a22", Vector3(0, 2.0, -.17), .62)
		Kit.add(d, Kit.extrude(Kit.rrect(1.9, 1.3, .1), 0), Kit.flat("ffd84a"), Vector3(0, .02, .75), 1.0, {line = 0.0, rx = -PI / 2})
		# and round the big sign on the roof, which you can see from anywhere
		Kit.paper(d, Kit.ell(2.2, 2.2, 48), Kit.INK, Vector3(0, 6.7, -.8))
		Kit.paper(d, Kit.ell(2.08, 2.08, 48), c, Vector3(0, 6.7, -.78))
		Kit.bake(d)
		# from above, a sign lying over each door, in its owner's colour
		var flag := Kit.grp(hedge, at_.x * .86, 4.2, at_.y * .8)
		flag.rotation.x = -1.16
		Kit.paper(flag, Kit.ell(1.36, 1.36, 44), Kit.INK)
		Kit.paper(flag, Kit.ell(1.24, 1.24, 44), c, Vector3(0, 0, .02))
		Kit.paper(flag, Kit.ell(.98, .98, 44), "ffd84a", Vector3(0, 0, .03))
		Sets.icon(flag, SIGNS[k], "f03a22", Vector3(0, 0, .05), .72, "0fa39a")
		flags.append(flag)
	# a glass of water down a few of the dead ends
	water.clear()
	var ends_ := []
	for c in dist_[0]: if range(4).all(func(k): return dist_[k].get(c, 0) > 1) and FOUR.filter(func(q): return open(c, q)).size() == 1 and Vector2(c.x - 4.5, c.y - 3.5).length() > 1.5: ends_.append(c)
	ends_.shuffle()
	# in fours, so everybody has one just as handy
	var pick := []
	for c in ends_: if c not in pick: for k in 4:
		pick.append(c)
		c = _quarter(c)
	for i in mini(int(tu("water")), pick.size()):
		var p := mid(pick[i])
		var n := Kit.grp(hedge, p.x, 1.1, p.y)
		Kit.add(n, Kit.lathe([[0, -.45], [.3, -.45], [.42, .5], [0, .5]], 22), Kit.paint("7fd8f4", "3fa6d0"), Vector3.ZERO, 1.0, {line = .005})
		Kit.add(n, Kit.lathe([[0, .505], [.36, .505]], 22), Kit.flat("d8f6ff"), Vector3.ZERO, 1.0, {line = 0.0})
		water[i] = {x = p.x, z = p.y, n = n}

func _yard() -> void:
	var g := Kit.grp(W)
	var tile := func(p: PackedVector2Array, c, x: float, y: float, z: float) -> Node3D: return Kit.add(g, Kit.extrude(p, 0), Kit.flat(c), Vector3(x, y, z), 1.0, {line = 0.0, rx = -PI / 2})
	Places.lot(g)
	for x in 14: for z in 14: tile.call(Kit.rrect(1.86, 1.86, .12), ["e6a05a", "de9550"][(x + z) % 2], (x - 6.5) * 1.95, 0, (z - 6.5) * 1.95)
	# a big sun laid into the floor
	for q in [[4.6, "8a3a1a"], [4.45, "ffb81c"], [3.5, "8a3a1a"], [3.38, "f4c27a"]]: tile.call(Kit.ell(q[0], q[0], 56), q[1], 0, .004 + (4.6 - q[0]) * .004, 0)
	tile.call(Sets.spark(4.3, 3.3, 24), "f0662a", 0, .006, 0)
	tile.call(Kit.ell(3.38, 3.38, 56), "f4c27a", 0, .013, 0)
	# four sides, each a different colour, so you always know which way you are facing
	var looks := [["0f8f8a", "0b6a70", "ff6a13", "martini"], ["d8482a", "a32c24", "ffb81c", "star"], ["f0a030", "c8741c", "0f8f8a", "sun"], ["7a3590", "56246c", "ff8fb4", "cactus"]]
	for k in 4:
		var far: float = (half.y if k % 2 == 0 else half.x) + .32
		var w: float = (half.x if k % 2 == 0 else half.y) + .32
		var side := Kit.grp(W)
		side.rotation.y = -k * PI / 2
		var a := Kit.grp(side, 0, 0, -far)
		var c: Array = looks[k]
		Kit.paper(a, Sets.slab(-w, 0, w, 4.6), c[0])
		Kit.paper(a, Sets.slab(-w, 0, w, .7), c[1], Vector3(0, 0, .02))
		Kit.paper(a, Sets.slab(-w, .7, w, .78), Kit.INK, Vector3(0, 0, .03))
		# doors with a lit window beside each
		var n := 4 if k % 2 == 0 else 3
		for i in n:
			var x := (i - (n - 1) / 2.0) * w * 2 / n
			Kit.paper(a, Kit.rrect(1.62, 3.0, .1), Kit.INK, Vector3(x - 1.2, 1.5, .04))
			Kit.paper(a, Kit.rrect(1.46, 2.86, .06), c[2], Vector3(x - 1.2, 1.5, .05))
			Kit.paper(a, Kit.rrect(1.02, .95, .08), Kit.col(c[2]).darkened(.18), Vector3(x - 1.2, 2.15, .06))
			Kit.paper(a, Kit.rrect(1.02, .95, .08), Kit.col(c[2]).darkened(.18), Vector3(x - 1.2, .85, .06))
			Kit.paper(a, Kit.ell(.09, .09, 14), "fff0d0", Vector3(x - .66, 1.45, .07))
			Kit.paper(a, Kit.rrect(2.3, 1.6, .14), Kit.INK, Vector3(x + 1.15, 2.1, .04))
			Kit.paper(a, Kit.rrect(2.12, 1.42, .1), "ffd98a", Vector3(x + 1.15, 2.1, .05))
			for d in [-1, 1]: Kit.paper(a, Kit.poly([[0, .71], [d * 1.0, .71], [d * 1.0, -.71], [d * .72, -.71]]), "ffb850", Vector3(x + 1.15, 2.1, .06))
			Kit.paper(a, Kit.rrect(.08, 1.5, .02), Kit.INK, Vector3(x + 1.15, 2.1, .07))
		# the roof: a striped edge that hangs over, and a string of bulbs
		Kit.add(a, Kit.extrude(Sets.slab(-w - .4, 0, w + .4, .72), .9), Kit.flat("fff0d0"), Vector3(0, 4.3, .3), 1.0, {line = .003})
		for i in int(w): Kit.paper(a, Kit.poly([[-.5, 0], [.5, 0], [.5, .72], [-.5, .72]]), c[2], Vector3(-w + 1 + i * 2, 4.3, .77))
		Kit.bake(a)
		Sets.bulbs(Sets.mover(side), Vector3(-w + .3, 4.2, -far + .85), Vector3(w - .3, 4.2, -far + .85), 13, .35, .11)
		# a lit sign over the roof
		var board := Kit.grp(side, CELL / 2, 6.7, -far - .4)
		Kit.paper(board, Kit.ell(1.75, 1.75, 44), Kit.INK, Vector3(0, 0, 0))
		Kit.paper(board, Kit.ell(1.62, 1.62, 44), c[1], Vector3(0, 0, .02))
		Kit.paper(board, Kit.ell(1.38, 1.38, 44), c[0], Vector3(0, 0, .04))
		Sets.icon(board, c[3], "fff0d0", Vector3(0, 0, .06), 1.0)
		for d in [-1, 1]: Kit.stick(side, Vector2(CELL / 2 + d * .9, 4.9), Vector2(CELL / 2 + d * .9, 5.4), .09, .09, Kit.INK, -far - .4)
		# hills behind it all
		Sets.mesas(side, Vector3(0, 3.0, -far - 22), 7.0, "4a1548", k + 2, 40.0)
	Sets.moon(W, Vector3(9, 19, -44), 3.6)
	var r := Sets.rng(4)
	var sky_ := Kit.grp(W)
	for i in 54:
		var a := r.randf() * TAU
		var st := Kit.paper(sky_, Sets.spark(r.randf_range(.18, .42), .06, 4), "ffe9a8", Vector3(sin(a) * 46, r.randf_range(14, 34), cos(a) * 46))
		st.rotation.y = a + PI
	Kit.bake(sky_)
	Kit.bake(g)

func _play() -> void:
	await deal()
	level()
	hedge = null
	water.clear()
	clock = 0
	rooms = [0, 1, 2, 3]
	_yard()
	var rounds_ := int(tu("rounds"))
	for s in S: s.merge({score = 0, card = "", pitch = 0.0, tv = 0.0, by_mouse = false, yaw = 0.0, wob = 0.0, secs = 0.0, big = 1.1}, true)
	await _lay(0)
	await countdown("Find your way home")
	for k in rounds_:
		stands(k + 1, rounds_)
		if k: await _lay(k)
		await _go(k, rounds_)
	Dress.say(top, "Everybody is home!")
	await wait(1.0)
	var o := S.duplicate()
	o.sort_custom(func(a, b): return a.score > b.score if a.score != b.score else a.p.slot < b.p.slot)
	finish(o)

## A new maze and a new room, seen from above.
func _lay(k: int) -> void:
	round_ = k
	seed(await N.agree("maze", randi()))
	# a different room from last time for everybody
	var was := rooms.duplicate()
	while rooms == was or k and range(4).any(func(i): return rooms[i] == was[i]): rooms.shuffle()
	# and a way home that is neither a step nor a trek
	for i in 60:
		_maze()
		if _near() >= 12 and _near() <= 19: break
	_build()
	home_ = []
	over_ = false
	live = false
	for i in 4:
		var s: Dictionary = S[i]
		var at_ := Vector3(.7, 0, -.7).rotated(Vector3.UP, -rooms[i] * PI / 2)
		put(s, at_.x, at_.z)
		s.done = false
		# everybody sets off facing the wrong way
		s.yaw = -(rooms[i] + 2) * PI / 2
		s.pitch = 0.0
		s.wob = tu("sway") * (.35 + .5 * k)
		s.card = ""
		_look(s)
	Dress.say(top, _where())

## Which room is yours. With more than one of you at this computer, each picture says so for itself.
func _where(first := "Your room:") -> String: return "%s the %s" % [first, NAMES[rooms[locals()[0].p.slot]]] if locals().size() == 1 else "Find your own room"

func _go(k: int, n: int) -> void:
	Dress.say(top, "Last one. Double! " + _where("Find") if k == n - 1 and n > 1 else "One more drink. " + _where("Find") if k else _where())
	if k: for s in S:
		s.sip_ = 1.0
		s.g.pouring = true
	if k: G.sfx("gulp")
	await wait(tu("peek"))
	for s in S: s.g.pouring = false
	await N.meet("off")
	clock = 0
	live = true
	G.sfx("go")
	Dress.say(top, _where("Find"))
	while not over_: await get_tree().process_frame
	live = false
	for s in S:
		s.secs += clock if s not in home_ else 0.0
		s.vx = 0.0
		s.vz = 0.0
	Dress.say(top, "%s home first!" % ("You were" if you(home_[0]) else "%s was" % home_[0].p.name) if home_ else "Nobody made it home")
	await wait(1.8)

func _look(s: Dictionary) -> void:
	s.dx = -sin(s.yaw)
	s.dz = -cos(s.yaw)

func eye(s: Dictionary) -> Vector3: return s.g.position + Vector3(0, HEAD, 0)

# ---------- playing ----------
func _by(s: Dictionary) -> String:
	var d := int(G.hands[s.p.hand].trim_prefix("pad")) if G.duo and G.hands[s.p.hand].begins_with("pad") else G.pad_id if not G.duo and G.pad() else -1
	# a phone has one stick, so it turns and walks with it, like the arrow keys
	if d >= 0: return "keys" if d >= Phones.FIRST else "pad"
	return "mouse" if G.mouse(s.p) else "keys"

func _input(e: InputEvent) -> void:
	if not e is InputEventMouseMotion or not live or G._pause or G.auto: return
	for s in locals():
		if _by(s) != "mouse" or not s.has("yaw"): continue
		if e.relative.length() > 1.5: s.by_mouse = true
		var k: float = tu("look")
		s.yaw -= e.relative.x * .0042 * k
		s.pitch = clampf(s.pitch - e.relative.y * .0034 * k, -.5, .5)

func _turn(s: Dictionary, dt: float) -> void:
	var by := _by(s)
	var x := 0.0
	var y := 0.0
	match by:
		"pad":
			for d in ([int(G.hands[s.p.hand].trim_prefix("pad"))] if G.duo else Input.get_connected_joypads()):
				if d >= Phones.FIRST: continue      # a phone has one stick
				var v := Vector2(Input.get_joy_axis(d, JOY_AXIS_RIGHT_X), Input.get_joy_axis(d, JOY_AXIS_RIGHT_Y))
				if v.length() > .18:
					x += v.x
					y -= v.y
			s.by_mouse = false
		"mouse":
			x = float(Input.is_physical_key_pressed(KEY_RIGHT) or Input.is_physical_key_pressed(KEY_E)) - float(Input.is_physical_key_pressed(KEY_LEFT) or Input.is_physical_key_pressed(KEY_Q))
			if x: s.by_mouse = false
		"keys": x = lean(s, "left", "right")
	var fast: float = 2.7 * tu("turn")
	s.tv = move_toward(s.tv, x * fast, dt * 16)
	s.yaw -= s.tv * dt
	s.pitch += y * dt * 1.3 * tu("turn")
	if not s.by_mouse: s.pitch = lerpf(s.pitch, 0.0, minf(1, dt * 5))
	s.pitch = clampf(s.pitch, -.5, .5)
	# after a few drinks your feet have ideas of their own
	if s.wob > 0 and not s.done: s.yaw += sin(now * 1.1 + s.p.slot * 2) * sin(now * .43) * s.wob * .55 * dt * minf(1, Vector2(s.vx, s.vz).length() / 3)
	_look(s)

func _my_pad(s: Dictionary) -> Dictionary:
	if G.auto: return think(s)
	var o := {}
	if not G._pause:
		var by := _by(s)
		var side := 0.0
		if by == "pad": side = lean(s, "left", "right")
		elif by == "mouse": side = float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A))
		var v := Vector2(side, lean(s, "fwd", "back"))
		if v.length() < .3: v = Vector2.ZERO
		v = v.limit_length(1)
		# forward is wherever you are looking
		v = v.rotated(-s.yaw)
		o = {x = v.x, z = v.y, act = s.get("a_", false)}
	s.j_ = false
	s.a_ = false
	return o

func on_hit(_by_: Dictionary, s: Dictionary, _how: String) -> void: s.g.pop(-8)

func _move(s: Dictionary, i: Dictionary) -> void:
	super(s, i)
	_look(s)
	if not live or s.done: return
	for id in water: if Vector2(water[id].x - s.x, water[id].z - s.z).length() < .95: ask("sip%d_%d" % [s.p.slot, id], "sip", [s.p.slot, id])
	if Vector2(s.x, s.z).distance_to(door(rooms[s.p.slot])) < 1.25: ask("home%d" % s.p.slot, "home", [s.p.slot, round_])

func tick() -> void:
	if not live: return
	clock += STEP
	drain(maxf(0, tu("time") - clock), tu("time"))
	if N.boss and not over_ and (clock > tu("time") or home_.size() >= 3 and clock > float(home_[2].at_) + 1.0): N.tell("shut", [round_])

func allow(n: String, a: Array) -> bool:
	match n:
		"sip": return live and water.has(a[1])
		"home": return live and not over_ and a[1] == round_ and S[a[0]] not in home_
	return super(n, a)

func on_ev(n: String, a: Array) -> void:
	super(n, a)
	match n:
		"shut": if a[0] == round_: over_ = true
		"sip":
			if not water.has(a[1]): return
			water[a[1]].n.queue_free()
			water.erase(a[1])
			var s: Dictionary = S[a[0]]
			s.wob = 0.0
			s.g.pop(7)
			var wet_ := int(tu("wet"))
			s.score += wet_
			pop("+%d, sobered up!" % wet_ if wet_ else "Sobered up!", s.x - sin(s.yaw) * 1.6, s.z - cos(s.yaw) * 1.6, G.loud(s.p), 0.0)
			if s.p.human: G.sfx("gulp")
		"home":
			var s: Dictionary = S[a[0]]
			if s in home_: return
			home_.append(s)
			s.done = true
			s.at_ = clock
			s.secs += clock
			var got_: int = PAY[home_.size() - 1] * (2 if round_ == int(tu("rounds")) - 1 and round_ > 0 else 1)
			s.score += got_
			s.g.mood = "happy"
			s.g.pop(9)
			var q := door(rooms[a[0]])
			pop("Home! +%d" % got_ if got_ else "Home!", q.x, q.y, G.loud(s.p), .4)
			Fx.burst(W, Vector3(q.x, 2, q.y), ["ffd84a", "fff0d0", "f03a22"], 14, 5, .12, 0)
			if s.p.human: G.sfx("win", 1.1)
			else: G.sfx("ding", .8)

# ---------- picture ----------
func _grab(on: bool) -> void:
	if on == grabbed: return
	grabbed = on
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if on else Input.MOUSE_MODE_VISIBLE

func _exit_tree() -> void:
	_grab(false)
	super()

func _process(dt: float) -> void:
	if live and not G._pause and not G.auto: for s in locals(): if not s.done: _turn(s, dt)
	super(dt)
	if not W: return
	_grab(live and not practice and not G._pause and not G.auto and not OS.has_environment("SHOTS") and get_window().has_focus() and locals().any(func(s): return _by(s) == "mouse"))
	for id in water: if is_instance_valid(water[id].n): water[id].n.position.y = 1.15 + sin(now * 3 + id) * .1
	for i in flags.size(): if is_instance_valid(flags[i]):
		flags[i].visible = not live
		# yours is the big one
		flags[i].scale = Vector3.ONE * (1.25 + .09 * sin(Time.get_ticks_msec() * .006) if S[i] in locals() else .85)
	_views(dt)

func _views(dt: float) -> void:
	var size := ui.size
	var n := views.size()
	var px: float = Vector2(get_viewport().size).x / maxf(1, size.x)
	for i in n:
		var v: Dictionary = views[i]
		var s: Dictionary = v.s
		if n == 1: v.rect = Rect2(Vector2.ZERO, size)
		else:
			# two side by side, or a grid. The cards keep the strip along the bottom
			var h := size.y - 104
			var w := size.x / 2
			if n == 2: v.rect = Rect2(i * w, 0, w, h)
			else: v.rect = Rect2((i % 2) * w, i / 2 * h / 2, size.x if n == 3 and i == 2 else w, h / 2)
			var want := Vector2i((v.rect.size * px).max(Vector2(16, 16)))
			if v.sub.size != want: v.sub.size = want
		if not s.has("yaw"): continue
		# from above until you set off, and again once you are home
		var above: bool = not live or s.done
		v.up = move_toward(v.up, 1.0 if above else 0.0, dt * 1.6)
		var u := smoothstep(0, 1, v.up)
		var roll: float = s.wob * (sin(now * 1.35) * .11 + sin(now * .8 + 1) * .05)
		var a := Transform3D(Basis.from_euler(Vector3(s.pitch, s.yaw, roll)), eye(s))
		var shape: float = v.rect.size.x / maxf(1, v.rect.size.y)
		var tall := 30.5 * maxf(1.0, 1.55 / shape)
		var b := Transform3D(Basis.from_euler(Vector3(-1.16, 0, 0)), Vector3(0, tall, tall * .44 - .3))
		v.cam.transform = Transform3D(Basis(a.basis.get_rotation_quaternion().slerp(b.basis.get_rotation_quaternion(), u)), a.origin.lerp(b.origin, u))
		v.cam.fov = lerpf(70 + sin(now * .9) * 5 * s.wob, 52, u)
		for k in 4:
			var o: Dictionary = S[k]
			var c: Garnish = v.who[k]
			# whoever is standing in your face is left out, or you would see nothing else
			c.visible = (o != s or u > .5) and o.g.visible and (u > .5 or Vector2(o.x - s.x, o.z - s.z).length() > 1.7)
			c.position = o.g.position
			c.scale = o.g.scale * (1 + .35 * u)
			for f in ["walk", "air", "punch", "dizzy", "mood", "sq", "sqv", "pouring"]: c.set(f, o.g.get(f))
			# always square to you, with the front or the back showing
			var d: Vector3 = v.cam.position - c.position
			var away: bool = u < .5 and d.x * o.dx + d.z * o.dz < 0
			var w := Vector3(o.dx, 0, o.dz)
			c.aim = Vector2(w.dot(v.cam.global_basis.x), w.dot(v.cam.global_basis.z))
			var yaw := atan2(d.x, d.z) + (PI if away else 0.0)
			c.face = lerp_angle(c.face, yaw, minf(1, dt * 14)) if c.has_meta("seen") else yaw
			c.set_meta("seen", true)

## A place in the world on somebody's part of the screen, or null when it is behind them.
func seen(v: Dictionary, p: Vector3) -> Variant:
	if v.cam.is_position_behind(p): return null
	var q: Vector2 = v.cam.unproject_position(p) / v.cam.get_viewport().get_visible_rect().size
	if q.x < 0 or q.x > 1 or q.y < 0 or q.y > 1: return null
	return v.rect.position + q * v.rect.size

func _paint() -> void:
	var n := views.size()
	if n > 1:
		ui.draw_rect(Rect2(Vector2.ZERO, ui.size), Color("3d1240"))
		for v in views: ui.draw_texture_rect(v.sub.get_texture(), v.rect, false)
		for v in views: ui.draw_rect(v.rect, UI.INK, false, 6)
	for v in views:
		var s: Dictionary = v.s
		if not s.has("yaw"): continue
		var r: Rect2 = v.rect
		var small := 1.0 if n == 1 else .8
		for p in pops:
			var at_ = seen(v, p.p + Vector3(0, 2.3 + p.t * 1.2, 0))
			if at_ != null: UI.big(ui, p.s, at_, int(36 * small * minf(1, .5 + p.t * 5)), p.c, Color("8f1030"))
		# which one of them is you, from above
		if v.up > .9 and phase in ["count", "play"]:
			var me_ = seen(v, Vector3(s.x, 2.6, s.z))
			if me_ != null: pointer(me_, s, G.colour(s.p))
		if n > 1:
			var tag := Rect2(r.position + Vector2(14, r.size.y - 46), Vector2(48, 30))
			UI.cut(ui, tag, G.colour(s.p), s.p.slot, 3)
			UI.text(ui, "P%d" % (s.p.hand + 1), tag.get_center(), 20, UI.INK)
			var say_ := "The %s" % NAMES[rooms[s.p.slot]]
			var w_ := UI.body().get_string_size(Words.t(say_), HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x + 26
			UI.cut(ui, Rect2(tag.end.x + 8, tag.position.y, w_, 30), UI.CREAM, s.p.slot + 1, 3)
			UI.text(ui, say_, Vector2(tag.end.x + 8 + w_ / 2, tag.get_center().y), 20, UI.INK, UI.body())
	UI.sign_(ui, top.label.text, "", top)
	paint_cards()
	paint_words()

# ---------- bots ----------
func think(s: Dictionary) -> Dictionary:
	var c := cell(s.x, s.z)
	var sk := skill()
	var way_: Dictionary = dist_[rooms[s.p.slot]]
	if s.get("to_", c) == c or not s.has("to_") or s.get("in_", -1) != round_ or not open(s.get("from_", c), s.to_ - s.get("from_", c)):
		if s.get("in_", -1) != round_:
			s.in_ = round_
			s.last_ = c
			s.lag = randf_range(.2, 1.2)
		var ways := FOUR.filter(func(d): return open(c, d))
		var best: Vector2i = ways[0]
		for d in ways: if way_.get(c + d, 99) < way_.get(c + best, 99): best = d
		# now and then they take the wrong turning, and find out at the end of it
		var other := ways.filter(func(d): return d != best and c + d != s.last_)
		if other and randf() < .42 - .22 * sk: best = other.pick_random()
		s.last_ = c
		s.from_ = c
		s.to_ = c + best
	if s.lag > 0: return {}
	var p := mid(s.to_)
	if c == s.to_ or way_.get(c, 9) == 0: p = door(rooms[s.p.slot])
	var o := toward(s, p.x, p.y, .08)
	var k := lerpf(.46, .72, sk)
	if o.x or o.z: s.yaw = lerp_angle(s.yaw, atan2(-o.x, -o.z), .12)
	return {x = o.x * k, z = o.z * k, act = shove_near(s, .01)}
