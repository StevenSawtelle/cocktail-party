extends Parlor
## Pool Sharks. The motel's pool is a pool table and you are the cue ball. Everybody lines up a shot, then all of you go
## at once. Knock things into the pockets. Whoever touched it last gets the points.
const HALF := Vector2(8.3, 4.35)
const TICK := 1.0 / 240
const ME := .66          ## how big a swimmer is
const BALL := .5
const POCKET := .98
const LIP := .9          ## how wide the holes are cut
const RAIL := .17        ## how far the rails stand out of the water
const HOLES := [Vector2(-8.15, -4.2), Vector2(0, -4.5), Vector2(8.15, -4.2), Vector2(-8.15, 4.2), Vector2(0, 4.5), Vector2(8.15, 4.2)]
const SEATS := [Vector2(-5.6, -2.1), Vector2(-5.6, 2.1), Vector2(5.6, -2.1), Vector2(5.6, 2.1)]
const SPOTS := [Vector2(0, 0), Vector2(1.7, -1.3), Vector2(-1.7, 1.3), Vector2(1.7, 1.3), Vector2(-1.7, -1.3), Vector2(0, 2.4), Vector2(0, -2.4)]
const COLS := ["ffb81c", "4a8bf0", "f03a22", "7a3590", "ff6a13", "1f9a55", "8f1030"]
var bodies := []         ## four of you, then the balls: {p, v, r, by, gone, slot, n, fall}
var rolling := false
var spare := 0.0
var cues := []
var shown_ := false      ## everybody's cue is out
var shot := 0
var sunk := []           ## what went in this time, in order: [body, by]
var walls := []          ## the cushions, from pocket to pocket: [from, to]
var solo := false        ## one at a time
var up_now := [0, 1, 2, 3]      ## whose shot it is

func _ready() -> void:
	shoves = false
	jumps = false
	keep = false
	scene(23.0, 13.0, 11.6, 17.2, Vector3(0, .9, -.2))
	tags = false
	ground = .03
	_begin()

func _play() -> void:
	await deal()
	level()
	bodies = []
	rolling = false
	shown_ = false
	_cushions()
	_room()
	for i in 4:
		put(S[i], SEATS[i].x, SEATS[i].y)
		S[i].merge({score = 0, card = "", still = true, big = 1.0, dx = 0.0, dz = 1.0, sip_ = 0.0, hot = false, ang = 0.0, pow = 0.0, held_ = -1.0, sunk_ = 0}, true)
		S[i].ang = (-SEATS[i]).angle()
		S[i].g.mood = "idle"
		bodies.append({p = SEATS[i], v = Vector2.ZERO, r = ME, by = -1, gone = false, slot = i, n = _tube(i), fall = 0.0})
	for i in SPOTS.size(): bodies.append({p = SPOTS[i], v = Vector2.ZERO, r = BALL, by = -1, gone = false, slot = -1, n = _ball(i), fall = 0.0})
	cues = range(4).map(func(i): return _cue(i))
	await countdown("You are the cue ball")
	live = true
	var n := int(tu("shots"))
	for k in n:
		stands(k + 1, n, "Shot")
		if solo: for i in 4: await _shot(k, n, [i])
		else: await _shot(k, n, [0, 1, 2, 3])
	live = false
	Dress.say(top, "Everybody out of the pool!")
	await wait(1.4)
	# in turns there is no such thing as quickest
	if solo: for s in S: s.quick_ = 0.0
	rank()

func _shot(k: int, n: int, who_: Array) -> void:
	shot = k
	up_now = who_
	turn_ = who_[0] if solo else -1
	sunk = []
	for s in S:
		s.held_ = -1.0
		s.pow = 0.0
	var last := k == n - 1 and n > 1
	var one_: Dictionary = S[who_[0]]
	if solo: Dress.say(top, ("Your last shot. Double!" if last else "Your shot") if you(one_) else "%s: last shot. Double!" % one_.p.name if last else "%s's shot" % one_.p.name)
	else: Dress.say(top, "Last shot. Double points!" if last else "Line up your shot")
	var r := await gather(tu("think"), _bot)
	for i in 4:
		var v = r[i][0]
		S[i].ang = v[0] if v is Array else 0.0
		S[i].pow = v[1] if v is Array else 0.0
	# every cue comes out, draws back, and strikes together
	shown_ = true
	G.sfx("tick")
	await wait(.7)
	await N.meet("go")
	shown_ = false
	Dress.say(top, "Shoot!")
	for b in bodies: b.by = -1
	for i in 4: if S[i].pow > 0: bodies[i].v = Vector2.from_angle(S[i].ang) * lerpf(4.0, 17.5, S[i].pow) * tu("power")
	G.sfx("hit", 1.3)
	kick(.1)
	spare = 0.0
	rolling = true
	while rolling: await get_tree().process_frame
	# the host's table is the one that counts
	var l: Array = await N.agree("table", [bodies.map(func(b): return [snappedf(b.p.x, .001), snappedf(b.p.y, .001), b.gone]), sunk])
	var got_ := [0, 0, 0, 0]
	for q in l[1]:
		var who: int = q[0]
		var by_: int = q[1]
		if who < 4 and (by_ < 0 or by_ == who): got_[who] -= 1
		elif by_ >= 0: got_[by_] += 2 if who < 4 else 1
	for i in 4:
		var s: Dictionary = S[i]
		var g_: int = got_[i] * (2 if last else 1)
		if g_ > 0: s.sunk_ += g_
		var was: int = s.score
		s.score = maxi(0, s.score + g_)
		s.g.mood = "happy" if g_ > 0 else "idle"
		if g_ > 0 or s.score != was: pop("+%d" % g_ if g_ > 0 else str(g_), bodies[i].p.x if not bodies[i].gone else SEATS[i].x, bodies[i].p.y if not bodies[i].gone else SEATS[i].y, G.loud(s.p) if g_ > 0 else Color("ff8d74"), .3)
	if got_.any(func(g): return g > 0): G.sfx("ding", 1.2)
	for i in bodies.size():
		bodies[i].p = Vector2(l[0][i][0], l[0][i][1])
		bodies[i].v = Vector2.ZERO
		bodies[i].gone = l[0][i][2]
	await wait(.9)
	turn_ = -1
	if k == n - 1 and who_.back() == 3: return
	# anybody who went down pops up again, and the table is never short of balls
	var short: bool = bodies.filter(func(b): return b.slot < 0 and not b.gone).size() < int(tu("balls"))
	for i in bodies.size():
		var b: Dictionary = bodies[i]
		if not b.gone or b.slot < 0 and not short: continue
		var want: Array = (SEATS + SPOTS) if b.slot >= 0 else (SPOTS + SEATS)
		if b.slot >= 0:
			want.erase(SEATS[b.slot])
			want.push_front(SEATS[b.slot])
		for p in want:
			if bodies.any(func(o): return not o.gone and o.p.distance_to(p) < o.r + b.r + .15): continue
			b.p = p
			b.gone = false
			b.fall = 0.0
			Fx.ring(W, Vector3(p.x, .06, p.y), "fff0d0", 1.4, .4)
			break
	for s in S: s.g.mood = "idle"
	G.sfx("splash", 1.3)
	await wait(.35)

# ---------- the table ----------
func _sim() -> void:
	var still_ := true
	for b in bodies:
		if b.gone: continue
		var f: float = b.v.length()
		if f > 0:
			b.v *= maxf(0, f - (2.6 + f * .34) * TICK) / f
			b.p += b.v * TICK
			if f > .05: still_ = false
		# over a pocket?
		for h in HOLES:
			if b.p.distance_to(h) < POCKET * tu("pockets"):
				b.gone = true
				b.fall = .001
				b.hole = h
				b.v = Vector2.ZERO
				sunk.append([bodies.find(b), b.by])
				G.sfx("gulp", 1.2 if b.slot < 0 else .8)
				Fx.ring(W, Vector3(h.x, .1, h.y), "ffd84a", 1.8, .4)
				var w: String = "In!" if b.slot < 0 else "%s is in!" % S[b.slot].p.name
				if b.slot >= 0: pop(w, clampf(h.x, -5.2, 5.2), clampf(h.y, -2.4, 4), G.loud(S[b.slot].p), .2)
				break
		if b.gone: continue
		# the cushions run from pocket to pocket, and their ends are as solid as their sides
		for w in walls:
			var c := Geometry2D.get_closest_point_to_segment(b.p, w[0], w[1])
			var d: Vector2 = b.p - c
			if d.length() >= b.r or d.length() < .0001: continue
			var n := d.normalized()
			b.p = c + n * b.r
			var into: float = -b.v.dot(n)
			if into <= 0: continue
			if into > 1: G.sfx("rim", randf_range(.7, .8))
			b.v += n * into * 1.82
	for i in bodies.size():
		var a: Dictionary = bodies[i]
		if a.gone: continue
		for j in range(i + 1, bodies.size()):
			var b: Dictionary = bodies[j]
			if b.gone: continue
			var d: Vector2 = b.p - a.p
			var gap: float = a.r + b.r - d.length()
			if gap <= 0: continue
			var n := d.normalized() if d.length() > .001 else Vector2.RIGHT
			# a swimmer is heavier than a ball
			var ma := 1.6 if a.slot >= 0 else 1.0
			var mb := 1.6 if b.slot >= 0 else 1.0
			a.p -= n * gap * mb / (ma + mb)
			b.p += n * gap * ma / (ma + mb)
			var into: float = (a.v - b.v).dot(n)
			if into <= 0: continue
			var hit := 1.92 * into / (ma + mb)
			# whoever was moving faster gets the credit
			var fa: float = a.v.length()
			var fb: float = b.v.length()
			a.v -= n * hit * mb
			b.v += n * hit * ma
			var ca: int = a.slot if a.slot >= 0 else a.by
			var cb: int = b.slot if b.slot >= 0 else b.by
			if a.slot >= 0 and b.slot >= 0 or fa >= fb and ca >= 0: b.by = ca
			if a.slot >= 0 and b.slot >= 0 or fb > fa and cb >= 0: a.by = cb
			if into > 1.5:
				G.sfx("pong" if a.slot < 0 and b.slot < 0 else "hit", clampf(.8 + into * .04, .8, 1.5))
				for q in [a, b]: if q.slot >= 0: S[q.slot].g.pop(-into * .6)
	if still_: rolling = false

## Where the cushions stop on either side of each hole.
func _cushions() -> void:
	var w: float = LIP * tu("pockets")
	var c := sqrt(w * w - .15 * .15)
	var m := sqrt(w * w - .15 * .15)
	walls = []
	for d in [-1, 1]:
		var z: float = HALF.y * d
		walls += [[Vector2(-8.15 + c, z), Vector2(-m, z)], [Vector2(m, z), Vector2(8.15 - c, z)]]
		walls.append([Vector2(HALF.x * d, -4.2 + c), Vector2(HALF.x * d, 4.2 - c)])

func spot(s: Dictionary) -> Vector3:
	if bodies.size() < 4: return super(s)
	return bodies[s.p.slot].n.position + Vector3(0, .04, 0)

func _process(dt: float) -> void:
	super(dt)
	if bodies.size() < 4 or not W: return
	_process_quiet()
	if rolling:
		spare = minf(.1, spare + dt)
		while spare >= TICK and rolling:
			spare -= TICK
			_sim()
	for i in bodies.size():
		var b: Dictionary = bodies[i]
		if b.gone:
			b.fall = minf(1, b.fall + dt * 2.6)
			if b.has("hole"): b.p = b.p.lerp(b.hole, minf(1, dt * 12))
		# over the lip, down the hole, and out of sight at the bottom
		var k: float = b.fall if b.gone else 0.0
		b.n.visible = k < 1
		b.n.position = Vector3(b.p.x, sin(now * 2.2 + i * 1.7) * .03 * (1 - k) - k * k * 1.7, b.p.y)
		b.n.scale = Vector3.ONE * (1 - .45 * k)
		# the shadow stays on the water while the ring bobs, and never dips under it
		var q: Node3D = b.n.get_meta("shade")
		q.position.y = (.03 - b.n.position.y) / b.n.scale.y
		q.visible = k == 0
		if b.slot >= 0:
			S[i].g.visible = k < 1
			S[i].big = 1 - .45 * k
	for s in locals(): if open_ and s.p.slot in up_now and not mine.has(s.p.slot) and not G.auto: _aim(s, dt)
	for i in cues.size():
		var s: Dictionary = S[i]
		var c: Node3D = cues[i]
		c.visible = shown_ and s.pow > 0 or open_ and i in up_now and N.drives(s.p) and s.p.human
		if not c.visible: continue
		var b: Dictionary = bodies[i]
		var back: float = .95 + 1.7 * s.pow
		var v := Vector2.from_angle(s.ang)
		c.position = Vector3(b.p.x - v.x * back, .8, b.p.y - v.y * back)
		c.rotation.y = -s.ang

## Hold an arrow and your aim keeps turning. Hold the button and the cue draws back.
func _aim(s: Dictionary, dt: float) -> void:
	s.ang = turn_aim(s, s.ang, 1.9 * tu("turn"), dt)
	if holds(s, "hop") and N.clock() - t0 > .25:
		if s.held_ < 0: s.held_ = 0.0
		s.held_ += dt * .95 * tu("draw")
		s.pow = clampf(1 - absf(fmod(s.held_, 2.0) - 1), .06, 1)

func heard(s: Dictionary) -> Variant:
	if s.held_ > 0 and not holds(s, "hop"): return [snappedf(s.ang, .0001), snappedf(s.pow, .001)]
	return null
func unsaid(s: Dictionary, _m) -> Variant: return [snappedf(s.ang, .0001), snappedf(maxf(.35, s.pow), .001)] if s.p.slot in up_now else [0.0, 0.0]

func _process_quiet() -> void:
	# everybody else has nothing to say while one of you shoots
	if open_ and solo: for s in S: if N.drives(s.p) and s.p.slot not in up_now and not mine.has(s.p.slot): say(s, [0.0, 0.0], true)

func _bot(s: Dictionary) -> void:
	if s.p.slot not in up_now: return
	await wait(randf_range(.8, 1.5) if solo else randf_range(1.0, 3.2))
	var me_: Dictionary = bodies[s.p.slot]
	var best := -9.0
	var ang := (-me_.p as Vector2).angle()
	var far := 6.0
	for b in bodies:
		if b.gone or b == me_: continue
		for h in HOLES:
			# where you must be when you touch it, for it to run into that pocket
			var line: Vector2 = (h - b.p).normalized()
			var hit: Vector2 = b.p - line * (b.r + ME)
			var go: Vector2 = hit - me_.p
			var cut_ := go.normalized().dot(line)
			if cut_ < .35: continue
			var open_way := bodies.all(func(o): return o.gone or o == me_ or o == b or Geometry2D.get_closest_point_to_segment(o.p, me_.p, hit).distance_to(o.p) > o.r + ME * .9)
			var worth: float = cut_ * 2 - go.length() * .06 - h.distance_to(b.p) * .16 + (.5 if b.slot >= 0 else 0.0) - (0.0 if open_way else 1.5) + randf() * .5
			if worth > best:
				best = worth
				ang = go.angle()
				far = go.length() + h.distance_to(b.p) * 1.5 / maxf(.4, cut_)
	ang += randfn(0, skill01(.16, .035))
	say(s, [snappedf(ang, .0001), snappedf(clampf(.22 + far * .055 + randf_range(-.08, .1), .2, 1), .001)])

func arrow(_s: Dictionary, _c: Color) -> void: pass
## Arrowheads run ahead of you, as far as the first thing in the way. They fill up as the power does.
const HEAD := [Vector2(-.3, -.3), Vector2(.0, -.3), Vector2(.3, 0), Vector2(.0, .3), Vector2(-.3, .3), Vector2(.0, 0)]
func draw_on() -> void:
	if not open_: return
	for s in locals():
		if said.has(s.p.slot) or s.p.slot not in up_now: continue
		var b: Dictionary = bodies[s.p.slot]
		var v := Vector2.from_angle(s.ang)
		var most := 7.4
		for o in bodies: if not o.gone and o != b:
			var d: Vector2 = o.p - b.p
			var along := d.dot(v)
			var off := absf(d.dot(v.orthogonal()))
			if along > 0 and off < o.r + ME: most = minf(most, along - sqrt(pow(o.r + ME, 2) - off * off))
		var l := []
		for i in 9:
			var u := 1.25 + i * .72
			var p: Vector2 = b.p + v * u
			if i and u > most - .1 or absf(p.x) > HALF.x - .2 or absf(p.y) > HALF.y - .2: break
			l.append(p)
		var full: float = s.pow * l.size() if s.held_ >= 0 else 0.0
		for i in l.size():
			var put_ := func(p: PackedVector2Array) -> PackedVector2Array:
				var o := PackedVector2Array()
				for q in p: o.append(at(Vector3(l[i].x + q.rotated(s.ang).x, .12, l[i].y + q.rotated(s.ang).y)))
				return o
			var shape := PackedVector2Array(HEAD)
			for q in Geometry2D.offset_polygon(shape, .085, Geometry2D.JOIN_MITER): ui.draw_colored_polygon(put_.call(q), UI.INK)
			ui.draw_colored_polygon(put_.call(shape), UI.CREAM)
			var f := clampf(full - i, 0, 1)
			if f <= .02: continue
			var x := lerpf(-.3, .3, f)
			var hot := Color("ffb81c").lerp(Color("f03a22"), i / maxf(1, l.size() - 1.0))
			for q in Geometry2D.intersect_polygons(shape, PackedVector2Array([Vector2(-1, -1), Vector2(x, -1), Vector2(x, 1), Vector2(-1, 1)])): ui.draw_colored_polygon(put_.call(q), hot)
		pointer(at(b.n.position + Vector3(0, 2.15, 0)) + Vector2(0, sin(now * 6) * 3), s, G.colour(s.p))

# ---------- things in the water ----------
## A rubber ring in your colour, round your middle.
func _tube(i: int) -> Node3D:
	var c := G.colour(S[i].p)
	var n := Kit.grp(W)
	var g := Kit.grp(n)
	var ring_ := []
	for k in 13:
		var a := -PI / 2 + k * TAU / 12
		ring_.append([.5 + cos(a) * .2, .33 + sin(a) * .2])
	Kit.add(g, Kit.lathe(ring_, 32), Kit.paint("fff0d0", "e2bf92"), Vector3.ZERO, 1.0, {line = .0036})
	for k in 6:
		var a := k * TAU / 6 + .25
		var p := PackedVector2Array()
		for e in 5: p.append(Vector2.from_angle(a + e * .13) * .66)
		for e in 5: p.append(Vector2.from_angle(a + (4 - e) * .13) * .34)
		Kit.add(g, Kit.extrude(p, 0), Kit.flat(c if c.get_luminance() < .72 else Color("f03a22")), Vector3(0, .535, 0), 1.0, {line = 0.0, rx = -PI / 2})
	Kit.bake(g)
	_shade(n, .74)
	return n

## The shadow it throws on the water.
func _shade(n: Node3D, r: float) -> void:
	var q: Node3D = Kit.add(n, Kit.extrude(Kit.ell(r, r, 28), 0), Kit.flat("0a5f66", .55), Vector3(.1, .03, .1), 1.0, {line = 0.0, rx = -PI / 2})
	n.set_meta("shade", q)

func _ball(i: int) -> Node3D:
	var n := Kit.grp(W)
	var b := Kit.grp(n)
	Kit.add(b, Kit.ball(), Kit.paint(COLS[i], Kit.col(COLS[i]).darkened(.3).to_html(false)), Vector3(0, .66, 0), BALL, {line = .0036})
	var f := Kit.grp(b, 0, .66, 0)
	f.rotation.x = -.62
	Kit.paper(f, Kit.ell(.27, .27, 24), "fff0d0", Vector3(0, 0, BALL + .005))
	Kit.text3(f, str(i + 1), .34, Kit.INK, Vector3(0, 0, BALL + .02))
	_shade(n, BALL * 1.05)
	return n

func _cue(i: int) -> Node3D:
	var n := Kit.grp(W)
	var c := G.colour(S[i].p)
	var g := Kit.grp(n)
	g.rotation.x = -PI / 2
	Props.cut(g, Kit.poly([[0, .055], [-4.2, .13], [-4.2, -.13], [0, -.055]]), ["f4c27a", "c8741c"], Vector3.ZERO, .1, {inset = .02})
	Kit.paper(g, Kit.poly([[-2.6, .1], [-4.2, .13], [-4.2, -.13], [-2.6, -.1]]), c, Vector3(0, 0, .07))
	Kit.paper(g, Kit.poly([[0, .055], [-.16, .058], [-.16, -.058], [0, -.055]]), "4a8bf0", Vector3(0, 0, .07))
	n.visible = false
	return n

## The table's edge, cut away where the holes are. Four pieces, so that each is one simple shape.
func _frame(out: float, in_: float, hole: float, y: float, deep: float, mat, line := 0.0) -> void:
	var o := Vector2(HALF.x + out, HALF.y + out)
	var i := Vector2(HALF.x + in_, HALF.y + in_)
	var whole := Kit.rrect(o.x * 2, o.y * 2, .9)
	for q in [Rect2(-20, i.y, 40, 20), Rect2(-20, -20 - i.y, 40, 20), Rect2(-20 - i.x, -i.y, 20, i.y * 2), Rect2(i.x, -i.y, 20, i.y * 2)]:
		for p in Geometry2D.intersect_polygons(whole, PackedVector2Array([q.position, Vector2(q.end.x, q.position.y), q.end, Vector2(q.position.x, q.end.y)])): _cut(p, hole, y - deep / 2, deep, mat, line)

## A flat shape with the holes taken out of it.
func _cut(p: PackedVector2Array, hole: float, y: float, deep: float, mat, line := 0.0) -> void:
	var l := [p]
	for h in HOLES:
		var next := []
		var c := PackedVector2Array()
		for q in Kit.ell(hole, hole, 40): c.append(q + Vector2(h.x, -h.y))
		for q in l: next += Geometry2D.clip_polygons(q, c)
		l = next
	for q in l: Kit.add(wood, Kit.extrude(q, deep), mat, Vector3(0, y, 0), 1.0, {line = line, rx = -PI / 2})

var wood: Node3D
func _room() -> void:
	Sets.motor_court(W, cam)
	var g := Kit.grp(W)
	wood = g
	var w: float = LIP * tu("pockets")
	var lay := func(p: PackedVector2Array, c, y: float, at_ := Vector2.ZERO) -> void: Kit.add(g, Kit.extrude(p, 0), Kit.flat(c), Vector3(at_.x, y, at_.y), 1.0, {line = 0.0, rx = -PI / 2})
	# a table as big as a pool: a deep wooden box, standing on the patio
	lay.call(Kit.rrect(HALF.x * 2 + 5.4, HALF.y * 2 + 4.6, 1.6), "c9743a", -1.98, Vector2(.5, .5))
	_frame(1.55, -.05, w - .05, RAIL - .012, .05, Kit.flat(Kit.INK))
	_frame(1.47, .0, w, RAIL, 2.2, Kit.paint("c8602a", "8a3a1a"))
	_frame(1.27, .5, w + .3, RAIL + .006, 0, Kit.flat("dd7a38"))
	# tiles down the inside, like any motel pool
	for i in 34:
		var x := (i - 16.5) * .488
		if HOLES.all(func(h): return absf(x - h.x) > w + .2): Kit.paper(g, Sets.slab(-.24, -.1, .24, RAIL - .06), "fff0d0" if i % 2 else "ff8a1f", Vector3(x, 0, -HALF.y + .03))
	for x in [-6.1, -4.1, -2.1, 2.1, 4.1, 6.1]: for d in [-1, 1]:
		lay.call(Kit.poly([[-.24, 0], [0, .24], [.24, 0], [0, -.24]]), Kit.INK, RAIL + .01, Vector2(x, d * (HALF.y + .86)))
		lay.call(Kit.poly([[-.16, 0], [0, .16], [.16, 0], [0, -.16]]), "ffe08a", RAIL + .015, Vector2(x, d * (HALF.y + .86)))
	for z in [-2.1, 0, 2.1]: for d in [-1, 1]:
		lay.call(Kit.poly([[-.24, 0], [0, .24], [.24, 0], [0, -.24]]), Kit.INK, RAIL + .01, Vector2(d * (HALF.x + .86), z))
		lay.call(Kit.poly([[-.16, 0], [0, .16], [.16, 0], [0, -.16]]), "ffe08a", RAIL + .015, Vector2(d * (HALF.x + .86), z))
	# water where the felt would be, and the shade of the rails on it
	_cut(Kit.rrect(HALF.x * 2 + .1, HALF.y * 2 + .1, .05), w, 0, 0, Kit.flat("0f8f89"))
	_cut(Sets.slab(-HALF.x + .3, -HALF.y - .05, HALF.x + .05, HALF.y - .5), w, .006, 0, Kit.flat("18a8a2"))
	var r := Sets.rng(8)
	for i in 15: lay.call(Kit.bez(-.7, 0, [[-.35, .2, .35, .2, .7, 0], [.35, .08, -.35, .08, -.7, 0]]), "4cc8c0", .012, Vector2(r.randf_range(-7, 7), r.randf_range(-3.0, 3.6)))
	for h in HOLES: _hole(g, h, w)
	Kit.bake(g)

## A real hole: brass round the edge, walls going down, and the water circling the bottom.
func _hole(g: Node3D, h: Vector2, w: float) -> void:
	var n := Kit.grp(g, h.x, 0, h.y)
	Kit.add(n, Kit.lathe([[w, .0], [w * .96, -.5], [w * .86, -1.3], [0, -1.3]], 40), Kit.flat("0a4a58"), Vector3.ZERO, 1.0, {line = 0.0})
	var flat_ := func(p: PackedVector2Array, c, y: float) -> void: Kit.add(n, Kit.extrude(p, 0), Kit.flat(c), Vector3(0, y, 0), 1.0, {line = 0.0, rx = -PI / 2})
	# darker the deeper it goes, with the near side of the wall in shade
	for q in [[.93, -.55, "0b5563"], [.88, -.95, "083a48"], [.86, -1.28, "052833"]]:
		Kit.add(n, Kit.lathe([[w * q[0] - .012, q[1]], [w * .86 - .012, -1.29]], 40), Kit.flat(q[2]), Vector3.ZERO, 1.0, {line = 0.0})
	flat_.call(Kit.ell(w * .86, w * .86, 36), "052833", -1.27)
	for q in [[.62, .1, .3], [.4, .08, 2.4], [.2, .06, 4.6]]: flat_.call(Kit.arc(w * q[0], q[1], q[2], q[2] + 3.6), "18a8a2", -1.26)
	# the brass stands on the wood, round the part of the hole that is cut into it
	var a0 := 0.0
	var a1 := PI
	if h.x == 0:
		a0 = -asin(.15 / w) if h.y > 0 else PI - asin(.15 / w)
		a1 = PI + asin(.15 / w) if h.y > 0 else TAU + asin(.15 / w)
	else:
		# three quarters of the way round, starting and ending where the cushions do
		var e := asin(.15 / w)
		a0 = {Vector2(1, 1): -PI / 2, Vector2(-1, 1): 0.0, Vector2(-1, -1): PI / 2, Vector2(1, -1): PI}[h.sign()] - e
		a1 = a0 + PI * 1.5 + e * 2
	for q in [[w - .05, w + .3, Kit.INK, RAIL + .02], [w + .0, w + .23, "ffb81c", RAIL + .03], [w + .13, w + .2, "ffe08a", RAIL + .035]]:
		var p := PackedVector2Array()
		for i in 33: p.append(_down(Vector2.from_angle(lerpf(a0, a1, i / 32.0)) * q[0]))
		for i in 33: p.append(_down(Vector2.from_angle(lerpf(a1, a0, i / 32.0)) * q[1]))
		flat_.call(p, q[2], q[3])
static func _down(p: Vector2) -> Vector2: return Vector2(p.x, -p.y)
