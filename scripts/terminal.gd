class_name Terminal extends Arena
## The waiting room for online games: a small desert airport, open to the evening. Everyone walks about as their own
## garnish. Stand at a gate together and it boards: gate 1 is the board game, gate 2 the mini games.
## It lives inside the online screen. Seats follow the roster, so people can turn up and leave at any moment.
const GATES := [{x = -8.2, z = -3.75, mode = "board", name = "Board game", c = "tomato"}, {x = 8.2, z = -3.75, mode = "mini", name = "Mini games", c = "aqua"}]
const MAT := 2.2
const DESK := Vector2(-11.5, 2.3)
const BELT := Vector2(11.3, 2.5)
const BELT_R := Vector2(2.35, 1.69)          ## the baggage belt: big enough to stand on
const BELT_Y := .52
const COUCH := [-3.3, 3.3]                    ## two sofas, both bouncy
const COUCH_Z := 1.5
const LOOP := Vector2(7.9, 2.7)              ## the moving walkway goes all the way round the lounge: half its size, from the middle
const LOOP_C := Vector2(0, 1.4)
const LOOP_R := 1.8                           ## how round its corners are
const LOOP_W := .72                           ## half as wide as it is
const PACE := 3.4
var gate_ := -1          ## which gate is boarding, or -1
var goes := 0.0          ## when it leaves, on everybody's clock
var lead_ := 3.4         ## how long that was when it was called
var forced := false      ## the host is not waiting for the stragglers
var away := false        ## you are at check-in, picking a character
var bags := []           ## pictures
var cases := []          ## where each one really is: {a, x, z, y, vx, vz, off, r}
var arrows_ := []
var ball: Node3D
var b := [0.0, 3.0, 0.0, 0.0]    ## the beach ball: x, z and how fast
var b_at := [0.0, 3.0]
var props_: Array[MeshInstance3D] = []
var plane: Node3D
signal leave_for(mode: String)
signal checkin
signal copy_code

func _ready() -> void:
	G.duo = false
	G.players = range(N.MOST).map(func(i): return {ch = i, name = "", human = false, owner = 0, slot = i, hand = 0, items = [], sips = 0, tips = 5, shakers = 0, pos = 0, pts = 0, wins = 0})
	half = Vector2(13, 5.2)
	steps = true
	run = 6.6
	ground = .062      # above the rug and the arrows on the walkway
	scene(28.5, 16.0, 13.0, 19.5, Vector3(0, 2.85, -.8))
	tags = false
	level()
	_build()
	for s in S: s.g.visible = false
	phase = "play"
	live = true
	N.changed.connect(seats)
	seats()

func _exit_tree() -> void:
	if N.game == self: N.game = null

# ---------- who is here ----------
func seats() -> void:
	if not N.on: return
	for s in S:
		var r := N.roster.filter(func(q): return q.get("seat", 0) == s.p.slot)
		if r.is_empty():
			if s.p.owner: Fx.burst(W, Vector3(s.x, 1, s.z), ["fff0d0", "ffb81c"], 10, 5.0, .16)
			s.p.merge({owner = 0, human = false}, true)
			s.g.visible = false
			continue
		var q: Dictionary = r[0]
		if s.p.owner != q.id:
			s.p.merge({owner = q.id, human = q.id == N.id}, true)
			put(s, -4.8 + s.p.slot % 4 * 3.2 + (1.6 if s.p.slot > 3 else 0.0), 3.0 if s.p.slot < 4 else 4.3)
			s.g.visible = s.p.human and not away
			if s.p.human: me = s
		s.p.name = q.name if q.get("name", "") != "" else Garnish.CAST[q.ch].n
		if s.p.ch != q.ch or s.g.ch != q.ch:
			s.p.ch = q.ch
			var seen: bool = s.g.visible
			s.g.queue_free()
			s.g = Garnish.make(self, q.ch, Vector3(s.x, 0, s.z), SIZE)
			s.g.visible = seen
			s.shadow.visible = seen

func here() -> Array: return S.filter(func(s): return s.p.owner and s.g.visible)

## Off to check-in to change character, or back again.
func step_out(v: bool) -> void:
	away = v
	visible = not v
	ui.get_parent().visible = not v
	if me: me.g.visible = not v
	if not v:
		cam.make_current()
		me.g.pop(8)
		G.sfx("join")

func gate_at(s: Dictionary) -> int:
	if not s.g.visible: return -1
	for i in 2: if Vector2(s.x - GATES[i].x, s.z - GATES[i].z).length() < MAT: return i
	return -1

# ---------- boarding ----------
func tick() -> void:
	# the walkway carries you, and so does the baggage belt
	for s in S:
		if not N.drives(s.p) or not s.g.visible or not s.on: continue
		var v := Vector2(s.x, s.z)
		if s.y < .1: v += _loop(v) * PACE * STEP
		elif _on_belt(v) and s.y < .7: v = _ride(v, STEP)
		s.x = v.x
		s.z = v.y
	_bags_go()
	_roll_ball()
	if not N.host or G.busy: return
	var l := here()
	var all: bool = l.size() == N.roster.size()
	var g := gate_at(S[0]) if S[0].p.owner == 1 else -1
	if gate_ >= 0:
		if G.busy or left_: return
		if g != gate_ or not forced and not (all and l.all(func(s): return gate_at(s) == gate_)): N.tell("call", [-1, 0.0, false])
		elif N.clock() >= goes:
			left_ = true
			leave_for.emit(GATES[gate_].mode)
	elif g >= 0 and all and l.all(func(s): return gate_at(s) == g): N.tell("call", [g, N.clock() + 3.4, false])
var left_ := false

## Which way the walkway moves here, or nowhere if this is not on it. The front goes right, so it runs round the lounge.
static func _loop(p: Vector2) -> Vector2:
	var q := p - LOOP_C
	var c := Vector2(clampf(q.x, -LOOP.x + LOOP_R, LOOP.x - LOOP_R), clampf(q.y, -LOOP.y + LOOP_R, LOOP.y - LOOP_R))
	# inside the straight part, the nearest edge decides
	var n := q - c
	if n.length() < .01:
		if LOOP.y - absf(q.y) < LOOP.x - absf(q.x): n = Vector2(0, signf(q.y) * .01)
		else: n = Vector2(signf(q.x) * .01, 0)
		c = q - n
		n = Vector2(n.x * 100, n.y * 100) * (LOOP_R - minf(LOOP.y - absf(q.y), LOOP.x - absf(q.x)))
	if absf(n.length() - LOOP_R) > LOOP_W: return Vector2.ZERO
	n = n.normalized()
	return Vector2(n.y, -n.x)

## A place on the walkway, u from 0 to 1 all the way round, and which way it is going there.
static func _along(u: float) -> Array:
	var a := LOOP - Vector2(LOOP_R, LOOP_R)
	var arc_ := PI / 2 * LOOP_R
	var l := [a.x * 2, arc_, a.y * 2, arc_, a.x * 2, arc_, a.y * 2, arc_]
	var d := fposmod(u, 1.0) * (a.x * 4 + a.y * 4 + arc_ * 4)
	var k := 0
	while k < 7 and d > l[k]:
		d -= l[k]
		k += 1
	var f: float = d / l[k]
	var p: Vector2
	var t: float         # the angle it is heading
	match k:
		0: p = Vector2(lerpf(-a.x, a.x, f), LOOP.y); t = 0.0
		2: p = Vector2(LOOP.x, lerpf(a.y, -a.y, f)); t = PI / 2
		4: p = Vector2(lerpf(a.x, -a.x, f), -LOOP.y); t = PI
		6: p = Vector2(-LOOP.x, lerpf(-a.y, a.y, f)); t = PI * 1.5
		_:
			t = (k - 1) * PI / 4 + f * PI / 2
			var c: Vector2 = [Vector2(a.x, a.y), Vector2(a.x, -a.y), Vector2(-a.x, -a.y), Vector2(-a.x, a.y)][(k - 1) / 2]
			p = c + Vector2(sin(t), cos(t)) * LOOP_R
	return [p + LOOP_C, t]

# ---------- the couches and the baggage belt ----------
func _on_belt(p: Vector2) -> bool: return ((p - BELT) / BELT_R).length() < 1
## Round with the belt, whatever ring of it you are standing on.
func _ride(p: Vector2, dt: float) -> Vector2: return BELT + ((p - BELT) / BELT_R).rotated(.11 * TAU * dt) * BELT_R
## A sofa is one solid thing you jump on. From the floor it is in the way; land on it and it throws you back up.
func _couch(x: float, z: float) -> bool: return z > COUCH_Z - .6 and z < COUCH_Z + .86 and COUCH.any(func(c): return absf(x - c) < 2.45)
func _seat_x(x: float) -> float: return COUCH[0] if x < 0 else COUCH[1]

func floor_at(x: float, z: float) -> float:
	# the seat, an arm at each end and a back behind
	if _couch(x, z): return 2.05 if z < COUCH_Z + .06 else 1.46 if absf(x - _seat_x(x)) > 1.8 else 1.06
	if _on_belt(Vector2(x, z)): return BELT_Y
	return 0.0

## The cushions throw you back up, a little lower each time. Hold jump and you keep going. Nobody balances on the back.
func grounded(s: Dictionary) -> bool:
	if _couch(s.x, s.z):
		if s.z < COUCH_Z + .06: s.vz = -4.0 if s.vz < -1 else 4.0
		elif s.vy < -5 and s.stun <= 0:
			var again_: bool = s.p.human and not G._pause and holds(s, "hop")
			s.vy = 11.6 if again_ else -s.vy * .74
			s.y = floor_at(s.x, s.z)
			s.on = false
			s.g.pop(9)
			G.sfx("jump", .8 if s.p.human else .7)
			return false
	return true

## Walk into the belt and you hop up, and from a seat onto an arm. A sofa you have to jump on.
func climbs(f: float) -> bool: return f < 1.9
func _onto(s: Dictionary) -> void: if s.y > .9 or not _couch(s.x, s.z): super(s)

## Off the cushions a jump goes higher. So does one from right behind, enough to come over the back.
func spring(s: Dictionary) -> float: return 1.35 if _couch(s.x, s.z) or s.z < COUCH_Z and _couch(s.x, s.z + 1.0) else 1.0

## Suitcases go round for ever, until somebody pushes them off. Left on the floor, they find their own way back.
func _bags_go() -> void:
	if not N.host: return
	for q in cases:
		var p := Vector2(q.x, q.z)
		if q.off <= 0:
			p = _ride(p, STEP)
			q.r = -((p - BELT) / BELT_R).angle() + PI / 2
		for s in here():
			var d := p - Vector2(s.x, s.z)
			if d.length() > .98 or absf(s.y - q.y) > .9 or q.off <= 0 and s.y < .3 and s.punch <= 0: continue
			d = d.normalized() if d.length() > .01 else Vector2.RIGHT
			var hard := 2.6 + maxf(0, Vector2(s.vx, s.vz).dot(d)) + (6.0 if s.punch > 0 else 0.0)
			if q.off <= 0:
				# off the edge it goes, away from the cactus
				d = (d + (p - BELT).normalized() * .8).normalized()
				hard = maxf(hard, 4.4)
				N.tell("bag", [])
			q.off = 16.0
			if Vector2(q.vx, q.vz).dot(d) < hard:
				q.vx = d.x * hard
				q.vz = d.y * hard
		if q.off > 0:
			q.off -= STEP
			var on_belt := _on_belt(p)
			if not on_belt: p += _loop(p) * PACE * STEP
			var to := p + Vector2(q.vx, q.vz) * STEP
			# sofas and the desk are in the way
			if _couch(to.x, to.y) or Vector2(clampf(to.x, DESK.x - 1.7, DESK.x + 1.7), clampf(to.y, DESK.y - .6, DESK.y + .6)).distance_to(to) < .5:
				q.vx *= -.5
				q.vz *= -.5
			else: p = to
			for w in [[half.x - .2, "vx", p.x], [half.y - .2, "vz", p.y]]: if absf(w[2]) > w[0]: q[w[1]] *= -.6
			p = p.clamp(-half + Vector2(.2, .2), half - Vector2(.2, .2))
			q.y = maxf(BELT_Y if on_belt else 0.0, q.y - 5.0 * STEP)
			q.vx *= pow(.05, STEP)
			q.vz *= pow(.05, STEP)
			if q.off <= 0 or on_belt and q.off < 15 and Vector2(q.vx, q.vz).length() < 1:
				# back on the belt
				if not on_belt:
					p = BELT + Vector2.from_angle(randf() * TAU) * BELT_R * .76
					N.tell("back", [snappedf(p.x, .01), snappedf(p.y, .01)])
				q.off = 0.0
				q.y = BELT_Y
				var e := (p - BELT) / BELT_R
				p = BELT + e.normalized() * .76 * BELT_R
		q.x = p.x
		q.z = p.y

func allow(n: String, a: Array) -> bool:
	if n == "call": return false
	if n == "bell":
		# the host picks what happens, never the same thing twice running
		var k := -1
		if N.clock() > quiet_:
			if tricks.is_empty():
				tricks = range(5)
				tricks.shuffle()
				if tricks[-1] == trick_: tricks.reverse()
			k = tricks.pop_back()
			trick_ = k
			quiet_ = N.clock() + [2.6, 3.2, 5.4, 2.4, 6.4][k]
		N.tell("ring", [k, randi() % 100000, a[0]])
		return false
	return super(n, a)
var tricks := []          ## what the bell has not done lately
var trick_ := -1
var quiet_ := 0.0         ## it only dings until this is over

func on_ev(n: String, a: Array) -> void:
	if n == "call":
		gate_ = a[0]
		goes = a[1]
		lead_ = maxf(1, goes - N.clock())
		forced = a[2]
		if gate_ >= 0:
			G.sfx("ding", 1.2)
			G.say("late" if forced else "gate%d" % (gate_ + 1))
		else: G.sfx("sad", 1.4)
	elif n == "bag": G.sfx("land", .8)
	elif n == "back":
		G.sfx("join", 1.3)
		Fx.burst(W, Vector3(a[0], 1, a[1]), ["fff0d0", "ffb81c"], 8, 4.0, .13)
	elif n == "ring":
		G.sfx("ding", 1.5)
		bell.scale = Vector3(1.3, .7, 1.3)
		var r := RandomNumberGenerator.new()
		r.seed = a[1]
		match a[0]:
			0: _special_delivery(S[a[2]])
			1: _rain(r)
			2: _disco()
			3: _launch()
			4: _sizes(r)
	else: super(n, a)

# ---------- what the bell can do ----------
## Somebody's suitcase, from a great height, onto whoever rang.
func _special_delivery(s: Dictionary) -> void:
	var c: String = ["f03a22", "0fa39a", "ff6f9c", "ffb81c"][s.p.slot]
	var n := Kit.grp(W, s.x, 15.0, s.z)
	Kit.add(n, Kit.extrude(Kit.rrect(3.0, 1.9, .3), 1.1), Kit.flat(c), Vector3(0, .95, 0), 1.0, {line = .004})
	for x in [-.85, .85]: Kit.add(n, Kit.extrude(Kit.rrect(.26, 1.94, .06), 1.16), Kit.flat("fff0d0"), Vector3(x, .95, 0), 1.0, {line = .002})
	Kit.add(n, Kit.ring(.34, .08), Kit.flat("2a1024"), Vector3(0, 1.98, 0), 1.0, {line = 0.0, rx = PI / 2})
	Sets.icon(n, "martini", "fff0d0", Vector3(0, .95, .6), .5, c)
	G.sfx("whoosh", .6)
	var tw := n.create_tween()
	tw.tween_property(n, "position:y", 1.0, .5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func():
		G.sfx("hit")
		G.sfx("crack", .7)
		kick(.35)
		s.g.pop(-18)
		Fx.burst(W, Vector3(n.position.x, .6, n.position.z), ["fff0d0", "ffb81c", c], 22, 7.0, .16)
		if N.drives(s.p): s.merge({stun = 1.1, vx = 0.0, vz = 5.0, vy = 3.0, on = false}, true))
	# it topples off and is gone
	tw.tween_property(n, "position", Vector3(s.x + 2.0, 2.3, s.z - .3), .22).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(n, "rotation:z", -.9, .22)
	tw.tween_property(n, "position:y", .1, .22).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(n, "rotation:z", -PI / 2, .22)
	tw.tween_callback(G.sfx.bind("land"))
	tw.tween_interval(.8)
	tw.tween_property(n, "scale", Vector3.ONE * .02, .2)
	tw.tween_callback(n.queue_free)

## It rains garnish.
var drops_ := []
func _rain(r: RandomNumberGenerator) -> void:
	G.sfx("splash", 1.2)
	for i in 34:
		var n := Kit.grp(W, r.randf_range(-12, 12), 13 + r.randf_range(0, 11), r.randf_range(-3.5, 4.6))
		match i % 3:
			0:
				Kit.add(n, Kit.ball(), Kit.paint("a8c92f", "467a22"), Vector3.ZERO, Vector3(.42, .36, .36), {line = .003})
				Kit.add(n, Kit.ball(), Kit.flat("f03a22"), Vector3(.36, 0, 0), .13, {line = 0.0})
			1:
				Kit.add(n, Kit.ball(), Kit.paint("ff2f4a", "980a3c"), Vector3.ZERO, .36, {line = .003})
				Kit.stick(n, Vector2(0, .3), Vector2(.22, .95), .04, .04, "3a7a2a")
			2:
				Kit.add(n, Kit.extrude(Kit.ell(.46, .46, 24), .14), Kit.flat("ff8a1f"), Vector3.ZERO, 1.0, {line = .003})
				Kit.paper(n, Kit.ell(.36, .36, 24), "ffd08a", Vector3(0, 0, .08))
		drops_.append({n = n, v = Vector3(r.randf_range(-1.5, 1.5), 0, 0), hop = 0, t = 0.0, spin = r.randf_range(-6, 6)})

func _fall(dt: float) -> void:
	for q in drops_:
		q.v.y -= 26 * dt
		q.n.position += q.v * dt
		q.n.rotation.z += q.spin * dt
		var f := floor_at(q.n.position.x, q.n.position.z) + .36
		if q.n.position.y < f and q.v.y < 0:
			q.n.position.y = f
			q.v = Vector3(q.v.x * 1.1, 7.5 - q.hop * 2.6, 0)
			q.hop += 1
			if q.hop == 1 and randf() < .3: G.sfx("blip", randf_range(.8, 1.6))
		if q.hop > 2:
			q.t += dt
			q.n.scale = Vector3.ONE * maxf(.02, 1 - q.t * 5)
	for q in drops_: if q.t > .2: q.n.queue_free()
	drops_ = drops_.filter(func(q): return q.t <= .2)

## A mirror ball comes down and nobody can help dancing.
func _disco() -> void:
	var n := Kit.grp(W, 0, 15, -1.5)
	Kit.stick(n, Vector2(0, .9), Vector2(0, 14), .05, .05, Kit.INK)
	var ball_ := Kit.grp(n)
	Kit.add(ball_, Kit.ball(), Kit.paint("6a8ab0", "3f5a86"), Vector3.ZERO, 1.05, {line = .004})
	# rows of little square mirrors, fewer toward the top and bottom
	for i in 7:
		var a := (i - 3) * .42
		var n_ := maxi(4, roundi(15 * cos(a)))
		for j in n_:
			var h := j * TAU / n_
			var m := Kit.grp(ball_)
			m.basis = Basis(Vector3.UP, h) * Basis(Vector3.RIGHT, -a)
			Kit.paper(m, Kit.poly([[-.17, -.17], [.17, -.17], [.17, .17], [-.17, .17]]), ["eafcff", "a9dbe6", "ffffff", "ffd84a", "a9dbe6", "ff9fc0"][(i * 2 + j) % 6], Vector3(0, 0, 1.07))
	Kit.bake(ball_)
	var spots := []
	for i in 9:
		var p := Kit.add(W, Kit.extrude(Kit.ell(1.0, .8, 24), 0), Kit.flat(["ff6f9c", "ffd84a", "7fe3d4"][i % 3], .5, 1), Vector3(0, .07 + i * .001, 0), .01, {line = 0.0, rx = -PI / 2})
		spots.append(p)
	n.create_tween().tween_property(n, "position:y", 6.1, .6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var t := 0.0
	var beat_ := -1
	while t < 5.0:
		await get_tree().process_frame
		t += get_process_delta_time()
		ball_.rotation.y = t * 2.4
		for i in spots.size():
			var a := t * .9 + i * TAU / 9
			spots[i].position = Vector3(cos(a) * (5.0 + (i % 3) * 3.0), spots[i].position.y, .4 + sin(a * 1.3) * 3.6)
			spots[i].scale = Vector3.ONE * minf(1, t * 3) * clampf((5.0 - t) * 3, .02, 1)
		var k := int(t / .3)
		if k != beat_:
			beat_ = k
			G.sfx("blip", [1.0, 1.25, 1.5, 1.25, 1.12, 1.4, 1.68, 1.4][k % 8])
			for s in here():
				s.g.mood = "happy"
				s.g.pop(6 if k % 2 else -5)
				if N.drives(s.p) and Vector2(s.vx, s.vz).length() < 1: s.dx = -1.0 if k % 4 < 2 else 1.0
	for s in S: s.g.mood = "idle"
	for p in spots: p.queue_free()
	var tw := n.create_tween()
	tw.tween_property(n, "position:y", 15.0, .5).set_ease(Tween.EASE_IN)
	tw.tween_callback(n.queue_free)

## The bell goes off like a cork, and comes back.
func _launch() -> void:
	var home := bell.position
	G.sfx("pong", .6)
	G.sfx("splash")
	kick(.15)
	Fx.burst(W, home + Vector3(0, .3, 0), ["fffaf0", "ffe9a8", "ffd84a"], 30, 9.0, .16)
	var tw := create_tween()
	tw.tween_property(bell, "position:y", 12.0, .55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(bell, "rotation:z", TAU * 3, 1.1)
	tw.tween_property(bell, "position:y", home.y, .55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func():
		bell.rotation.z = 0.0
		bell.position = home
		bell.scale = Vector3(1.6, .4, 1.6)
		G.sfx("ding", .7)
		kick(.12))

## Everybody comes out the wrong size.
func _sizes(r: RandomNumberGenerator) -> void:
	for s in S:
		s.big = [.5, .62, 1.35, 1.5][(r.randi() + s.p.slot) % 4]
		s.g.pop(14 if s.big > 1 else -14)
		Fx.burst(W, Vector3(s.x, 1, s.z), ["fff0d0", "ff6f9c", "ffb81c"], 12 if s.g.visible else 0, 5.0, .14)
	G.sfx("jump", .6)
	await wait(6.0)
	for s in S:
		s.big = 1.0
		s.g.pop(8)
	G.sfx("jump", 1.4)

## One button that does whatever makes sense where you are standing.
func use() -> Array:
	if not me or away: return []
	if N.host and gate_at(me) >= 0 and gate_ < 0: return ["Board now", func(): N.tell("call", [gate_at(me), N.clock() + 6.0, true])]
	if Vector2(me.x, me.z).distance_to(DESK) < 3.2: return ["Change character", func(): checkin.emit()]
	if N.host and N.code != "": return ["Copy the code", func(): copy_code.emit()]
	return []

## Over a sofa your shadow lies on the cushions, small enough never to hang off them.
func _pose(s: Dictionary, dt: float) -> void:
	super(s, dt)
	if not _couch(s.x, s.z): return
	var c := _seat_x(s.x)
	var arm := absf(s.x - c) > 1.8
	s.shadow.position = Vector3(c + 1.96 * signf(s.x - c) if arm else clampf(s.x, c - 1.4, c + 1.4), 1.49 if arm else 1.09, clampf(s.z, COUCH_Z + .24, COUCH_Z + .56))
	s.shadow.scale = Vector3(.24 if arm else .4, 1, .17) * clampf(1.2 - (s.y - 1.06) * .15, .5, 1)

func act(s: Dictionary) -> void:
	if s.p.human and Vector2(s.x, s.z).distance_to(DESK) < 3.2: N.req("bell", [s.p.slot])
	super(s)

func _process(dt: float) -> void:
	super(dt)
	if me and pressed(me, "ready") and not G.sheet:
		var u := use()
		if u: u[1].call()
	bell.scale = bell.scale.lerp(Vector3.ONE, minf(1, dt * 14))
	if drops_: _fall(dt)
	for i in bags.size():
		var q: Dictionary = cases[i]
		bags[i].position = bags[i].position.lerp(Vector3(q.x, q.y + .1, q.z), 1.0 if N.host or bags[i].position.distance_to(Vector3(q.x, q.y, q.z)) > 3 else minf(1, dt * 12))
		bags[i].rotation.y = lerp_angle(bags[i].rotation.y, q.r, minf(1, dt * 10))
	for i in arrows_.size():
		var q := _along(i / float(arrows_.size()) + N.clock() * PACE / _round_)
		arrows_[i].position = Vector3(q[0].x, .034, q[0].y)
		arrows_[i].rotation.y = q[1]
	b_at[0] = lerpf(b_at[0], b[0], minf(1, dt * (60 if N.host else 14)))
	b_at[1] = lerpf(b_at[1], b[1], minf(1, dt * (60 if N.host else 14)))
	var was := ball.position
	ball.position = Vector3(b_at[0], .74, b_at[1])
	var d := ball.position - was
	if d.length() > .0005: ball.rotate(Vector3(d.z, 0, -d.x).normalized(), d.length() / .7)
	b_shadow.position = Vector3(b_at[0], ground, b_at[1])

# ---------- the beach ball. The host keeps hold of where it really is ----------
func _roll_ball() -> void:
	if not N.host: return
	for s in here():
		var d := Vector2(b[0] - s.x, b[1] - s.z)
		if d.length() < 1.15 and s.y < 1.3:
			d = d.normalized() if d.length() > .01 else Vector2.RIGHT
			var v := Vector2(s.vx, s.vz)
			var hard := maxf(2.0, v.dot(d) * 1.35) + (7.0 if s.punch > 0 else 0.0)
			if Vector2(b[2], b[3]).dot(d) < hard:
				b[2] = d.x * hard
				b[3] = d.y * hard
			b[0] = s.x + d.x * 1.15
			b[1] = s.z + d.y * 1.15
	var w := _loop(Vector2(b[0], b[1])) * PACE
	if w: for k in 2: b[2 + k] = move_toward(b[2 + k], w[k], STEP * 14)
	for r in rocks:
		var d := Vector2(b[0] - r.x, b[1] - r.z)
		if d.length() < r.r + .7:
			d = d.normalized()
			b[0] = r.x + d.x * (r.r + .7)
			b[1] = r.z + d.y * (r.r + .7)
			var into: float = b[2] * d.x + b[3] * d.y
			if into < 0:
				b[2] -= d.x * into * 1.7
				b[3] -= d.y * into * 1.7
	for k in 2:
		b[k] += b[2 + k] * STEP
		# it bounces off anything it cannot roll over
		if floor_at(b[0], b[1]) > .3 or floor_at(b[0] + signf(b[2]) * .5 * (1 - k), b[1] + signf(b[3]) * .5 * k) > .3:
			b[k] -= b[2 + k] * STEP
			b[2 + k] *= -.75
	for q in [[0, 2, half.x - .3], [1, 3, half.y - .3]]:
		if absf(b[q[0]]) > q[2]:
			b[q[0]] = signf(b[q[0]]) * q[2]
			b[q[1]] *= -.7
	b[2] *= pow(.42, STEP)
	b[3] *= pow(.42, STEP)

func world() -> Array: return b.map(func(v): return snappedf(v, .01)) + cases.map(func(q): return [snappedf(q.x, .01), snappedf(q.z, .01), snappedf(q.y, .01), snappedf(q.r, .01)])
func on_world(_t2: float, a: Array) -> void:
	if a.size() != 4 + cases.size(): return
	b = a.slice(0, 4)
	for i in cases.size(): cases[i].merge({x = a[4 + i][0], z = a[4 + i][1], y = a[4 + i][2], r = a[4 + i][3]}, true)
var _round_ := 1.0        ## how far it is all the way round the walkway

# ---------- the building ----------
var bell: Node3D
var b_shadow: Node3D
var panel := Vector3(0, 4.25, -6.0)     ## the departures board

func _build() -> void:
	var g := Kit.grp(W)
	var m := Sets.mover(W)
	_view(m)
	# pavement, then a polished floor with chips of colour in it
	Kit.add(g, Kit.extrude(Kit.rrect(80, 40, 1), 0), Kit.flat("7a2c3c"), Vector3(0, -.3, 12), 1.0, {line = 0.0, rx = -PI / 2})
	# the street out front, where the taxis pull up
	Kit.add(g, Kit.extrude(Kit.rrect(90, 12, .1), 0), Kit.flat("4a1a34"), Vector3(0, -.28, 14.6), 1.0, {line = 0.0, rx = -PI / 2})
	Kit.add(g, Kit.extrude(Kit.rrect(90, .42, .1), .2), Kit.flat("fff0d0"), Vector3(0, -.22, 8.5), 1.0, {line = .003, rx = -PI / 2})
	for i in 11: Kit.add(g, Kit.extrude(Kit.rrect(1.9, .3, .08), 0), Kit.flat("ffb81c"), Vector3((i - 5) * 3.6, -.26, 10.3), 1.0, {line = 0.0, rx = -PI / 2})
	Kit.add(g, Kit.extrude(Kit.rrect(29.4, 12.6, 1.2), .4), Kit.flat("b8452a"), Vector3(0, -.24, 0), 1.0, {line = .003, rx = -PI / 2})
	Kit.add(g, Kit.extrude(Kit.rrect(28.8, 12.0, 1.0), 0), Kit.flat("ffb81c"), Vector3(0, -.03, 0), 1.0, {line = 0.0, rx = -PI / 2})
	Kit.add(g, Kit.extrude(Kit.rrect(28.3, 11.5, .9), 0), Kit.flat("f2b98c"), Vector3(0, -.018, 0), 1.0, {line = 0.0, rx = -PI / 2})
	Sets.scatter(g, Rect2(-12, -4.2, 24, 7.2), 30, ["eaa572", "f8cda4"], func(p): return Vector3(p.x, -.006, p.y), true, 1.0, 17)
	# a low wall of pierced blocks along the runway side, open where the gates are
	for x in range(-13, 14):
		if absf(absf(x * 1.05) - 8.2) < 2.4: continue
		Kit.add(g, Kit.extrude(Kit.rrect(1.02, 1.3, .06), .4), Kit.flat("fff0d0"), Vector3(x * 1.05, .65, -6.1), 1.0, {line = .003})
		Kit.paper(g, Kit.ell(.36, .5, 20), "d98a5c", Vector3(x * 1.05, .65, -5.88))
		Kit.paper(g, Sets.spark(.34, .1), "fff0d0", Vector3(x * 1.05, .65, -5.86))
	# thin columns, and a folded roof whose edge zigzags across the top
	for x in [-13.6, -4.75, 4.75, 13.6]: Kit.add(g, Kit.extrude(Kit.poly([[-.2, 0], [.2, 0], [.13, 8], [-.13, 8]]), .3), Kit.flat("fff0d0"), Vector3(x, 0, -6.2), 1.0, {line = .003})
	var z := [[-24, 26]]
	for i in 17: z.append([-24 + i * 3.0, 7.55 if i % 2 else 6.45])
	z.append([24, 26])
	Kit.add(g, Kit.extrude(Kit.poly(z), .5), Kit.flat("fff0d0"), Vector3(0, .25, -6.0), 1.0, {line = .004})
	var z2 := [[-24, 26]]
	for i in 17: z2.append([-24 + i * 3.0, 8.05 if i % 2 else 6.95])
	z2.append([24, 26])
	Kit.paper(g, Kit.poly(z2), "ff8a1f", Vector3(0, .25, -5.7))
	for i in 2: _gate(g, i)
	# departures
	Kit.add(g, Kit.extrude(Kit.rrect(9.7, 4.3, .2), .3), Kit.flat("ff8a1f"), panel, 1.0, {line = .004})
	Kit.paper(g, Kit.rrect(9.3, 3.9, .1), "20123a", panel + Vector3(0, 0, .17))
	for x in [-3.2, 3.2]: Kit.stick(g, Vector2(x, panel.y + 2.1), Vector2(x, 7.6), .06, .06, "2a1024", panel.z - .1)
	_desk(g, m)
	# baggage claim
	var c := Kit.grp(g, BELT.x, 0, BELT.y)
	Kit.add(c, Kit.extrude(Kit.ell(BELT_R.x + .12, BELT_R.y + .1, 48), 0), Kit.flat(Kit.INK), Vector3(0, .008, .03), 1.0, {line = 0.0, rx = -PI / 2})
	Kit.add(c, Kit.lathe([[0, 0], [2.35, 0], [2.35, .5], [0, .5]], 48), Kit.flat("8f1f3a"), Vector3.ZERO, Vector3(1, 1, .72), {line = .003})
	for i in 22:
		var a := i * TAU / 22
		if sin(a) > -.1: Kit.add(c, Kit.extrude(Kit.rrect(.1, .34, .04), 0), Kit.flat("ffb81c"), Vector3(cos(a) * 2.37, .25, sin(a) * 1.71), 1.0, {line = 0.0, ry = PI / 2 - a})
	Kit.add(c, Kit.lathe([[0, .5], [2.2, .5], [2.2, .52], [0, .52]], 48), Kit.flat("2a1434"), Vector3.ZERO, Vector3(1, 1, .72), {line = 0.0})
	Kit.add(c, Kit.lathe([[0, .5], [.95, .5], [.8, .9], [0, .9]], 40), Kit.flat("ff8a1f"), Vector3.ZERO, Vector3(1, 1, .66), {line = .003})
	Sets.cactus(c, Vector3(0, .9, 0), .55)
	rocks.append({x = BELT.x, z = BELT.y, r = .55})
	cases.clear()
	bags.clear()
	for i in 5:
		bags.append(_bag(i))
		var e := Vector2.from_angle(i * TAU / 5)
		cases.append({x = BELT.x + e.x * 1.75, z = BELT.y + e.y * 1.25, y = BELT_Y, vx = 0.0, vz = 0.0, off = 0.0, r = 0.0})
	# the moving walkway, all the way round the lounge
	var y := .004
	for q in [[LOOP_W + .2, Kit.INK], [LOOP_W + .1, "ffb81c"], [LOOP_W, "5a3a78"], [-LOOP_W, "ffb81c"], [-LOOP_W - .1, Kit.INK], [-LOOP_W - .2, "f2b98c"]]:
		Kit.add(g, Kit.extrude(Kit.rrect((LOOP.x + q[0]) * 2, (LOOP.y + q[0]) * 2, LOOP_R + q[0]), 0), Kit.flat(q[1]), Vector3(LOOP_C.x, y, LOOP_C.y), 1.0, {line = 0.0, rx = -PI / 2})
		y += .003
	_round_ = (LOOP.x + LOOP.y - LOOP_R * 2) * 4 + TAU * LOOP_R
	for i in 48:
		# thin joints between the plates
		var q := _along(i / 48.0)
		Kit.add(g, Kit.extrude(Kit.rrect(.05, LOOP_W * 2, .02), 0), Kit.flat("4a2d66"), Vector3(q[0].x, .013, q[0].y), 1.0, {line = 0.0, rx = -PI / 2, rz = q[1]})
	arrows_.clear()
	for i in 16:
		var n := Kit.grp(W)
		Kit.add(n, Kit.extrude(Kit.poly([[-.28, -.36], [.0, -.36], [.36, 0], [.0, .36], [-.28, .36], [.08, 0]]), 0), Kit.flat("ffb81c"), Vector3.ZERO, 1.0, {line = 0.0, rx = -PI / 2})
		arrows_.append(n)
	# the lounge: a rug, and two very bouncy sofas
	for q in [[6.3, 1.4, "8f2f5a", .022], [6.05, 1.22, "d9486a", .025], [5.6, .92, "8f2f5a", .028], [5.5, .84, "d9486a", .031]]: Kit.add(g, Kit.extrude(Kit.rrect(q[0] * 2, q[1] * 2, q[1] * .8), 0), Kit.flat(q[2]), Vector3(0, q[3], COUCH_Z + .35), 1.0, {line = 0.0, rx = -PI / 2})
	for k in 2: Sets.sofa(g, Vector3(COUCH[k], 0, COUCH_Z), ["orange", "aqua"][k], .8)
	Sets.plant(g, Vector3(-13.3, 0, -4.9), 1.0, 0)
	Sets.plant(g, Vector3(13.3, 0, -4.9), 1.0, 2)
	Kit.bake(g)
	# the beach ball
	ball = Kit.grp(W)
	Kit.add(ball, Kit.ball(), Kit.paint("fff0d0", "e8c79a"), Vector3.ZERO, .7, {line = .003})
	for k in 3: Kit.add(ball, Kit.ring(.69, .1), Kit.flat(["f03a22", "0fa39a", "ffb81c"][k]), Vector3.ZERO, 1.0, {line = 0.0, rz = PI / 2}).rotation.y = k * PI / 3
	b_shadow = Kit.add(W, Kit.lathe([[1, 0], [0, 0]], 24), Kit.flat(Kit.INK, .3), Vector3.ZERO, Vector3(.66, 1, .42), {line = 0.0})

## Check-in: a proper curved counter, with a set of scales, somebody's hat box, and a bell to annoy people with.
func _desk(g: Node3D, m: Sets.Mover) -> void:
	var d := Kit.grp(g, DESK.x, 0, DESK.y)
	# the wall behind it, with a big sign and a row of lights
	for x in [-1.5, 1.5]: Kit.add(d, Kit.extrude(Kit.rrect(.2, 3.3, .06), .2), Kit.flat("fff0d0"), Vector3(x, 1.65, -.75), 1.0, {line = .003})
	Kit.add(d, Kit.extrude(Kit.bez(-1.95, 2.85, [[1.95, 2.85], [2.1, 3.3, 2.0, 3.7, 1.7, 3.8], [.9, 4.15, -.9, 4.15, -1.7, 3.8], [-2.0, 3.7, -2.1, 3.3, -1.95, 2.85]]), .25), Kit.flat("ffb81c"), Vector3(0, 0, -.75), 1.0, {line = .0036})
	Kit.paper(d, Kit.bez(-1.75, 2.98, [[1.75, 2.98], [1.88, 3.3, 1.8, 3.58, 1.55, 3.66], [.8, 3.96, -.8, 3.96, -1.55, 3.66], [-1.8, 3.58, -1.88, 3.3, -1.75, 2.98]]), "f03a22", Vector3(0, 0, -.6))
	Letters.write(d, "Check-in", "brush", 3.0, .62, "fff0d0", Vector3(0, 3.4, -.59), {drop = "8f1b14", by = .02})
	# the counter: a rounded front in stripes, a gold kick rail and a pale top
	Kit.add(d, Kit.extrude(Kit.rrect(3.5, 1.3, .55), 1.0), Kit.flat("0b5f66"), Vector3(0, .66, 0), 1.0, {line = .0036})
	for i in 7: Kit.paper(d, Kit.rrect(.3, .98, .1), "0fa39a" if i % 2 == 0 else "14b3a8", Vector3((i - 3) * .42, .7, .52))
	Kit.add(d, Kit.extrude(Kit.rrect(3.1, .14, .06), 1.08), Kit.flat("ffb81c"), Vector3(0, .1, 0), 1.0, {line = .002})
	Kit.add(d, Kit.extrude(Kit.rrect(3.9, .22, .1), 1.3), Kit.flat("fff0d0"), Vector3(0, 1.4, 0), 1.0, {line = .0036})
	# a martini glass badge on the front
	Kit.paper(d, Kit.ell(.4, .4, 30), "ffb81c", Vector3(0, .72, .54))
	Kit.paper(d, Kit.ell(.33, .33, 30), "8f1f3a", Vector3(0, .72, .55))
	Sets.icon(d, "martini", "fff0d0", Vector3(0, .72, .56), .34, "ffb81c")
	# a rack of hats to change into
	Kit.add(d, Kit.extrude(Kit.rrect(.5, .34, .06), .4), Kit.flat("ff6f9c"), Vector3(-1.3, 1.69, .05), 1.0, {line = .003})
	Kit.paper(d, Kit.rrect(.5, .08, .02), "fff0d0", Vector3(-1.3, 1.72, .27))
	Kit.add(d, Kit.lathe([[0, 0], [.34, 0], [.34, .05], [.2, .06], [.17, .26], [0, .27]], 22), Kit.flat("ffb81c"), Vector3(-1.3, 1.88, .05), 1.0, {line = .003})
	# scales for the luggage, with a needle that never settles
	var c := Kit.grp(d, -.25, 1.52, -.05)
	Kit.add(c, Kit.extrude(Kit.rrect(.62, .16, .05), .4), Kit.flat("2a1024"), Vector3(0, .06, 0), 1.0, {line = 0.0})
	Kit.add(c, Kit.extrude(Kit.ell(.36, .36, 28), .16), Kit.flat("f03a22"), Vector3(0, .5, 0), 1.0, {line = .003})
	Kit.paper(c, Kit.ell(.28, .28, 28), "fffaf0", Vector3(0, .5, .09))
	var n := Kit.grp(m, DESK.x - .25, 2.02, DESK.y + .06)
	Kit.paper(n, Kit.poly([[-.03, 0], [.03, 0], [0, .24]]), Kit.INK)
	m.add(n, "swing", .5, 1.7)
	bell = Kit.grp(W, DESK.x + 1.05, 1.51, DESK.y + .12)
	Kit.add(bell, Kit.lathe([[0, 0], [.34, 0], [.34, .07], [.27, .09], [.24, .24], [.1, .34], [0, .35]], 22), Kit.flat("ffd84a"), Vector3.ZERO, 1.0, {line = .003})
	Kit.add(bell, Kit.lathe([[0, .34], [.05, .34], [.05, .42], [0, .43]], 12), Kit.flat("2a1024"), Vector3.ZERO, 1.0, {line = 0.0})
	# a rope to queue behind, and the red carpet up to it
	Kit.add(g, Kit.extrude(Kit.rrect(3.2, 1.35, .2), 0), Kit.flat("a8143a"), Vector3(DESK.x, .006, DESK.y + 1.35), 1.0, {line = 0.0, rx = -PI / 2})
	Kit.add(g, Kit.extrude(Kit.rrect(2.9, 1.1, .12), 0), Kit.flat("d42a4a"), Vector3(DESK.x, .009, DESK.y + 1.35), 1.0, {line = 0.0, rx = -PI / 2})
	for q in [-1.2, 0.0, 1.2]: rocks.append({x = DESK.x + q, z = DESK.y, r = .78})

func _gate(g: Node3D, i: int) -> void:
	var q: Dictionary = GATES[i]
	var n := Kit.grp(g, q.x, 0, -6.0)
	var a: String = ["f03a22", "0f8f89"][i]
	for x in [-1.95, 1.95]: Kit.add(n, Kit.extrude(Kit.rrect(.6, 3.6, .1), .5), Kit.flat(a), Vector3(x, 1.8, 0), 1.0, {line = .003})
	Kit.add(n, Kit.extrude(Kit.rrect(5.0, 1.9, .16), .6), Kit.flat(a), Vector3(0, 4.35, .1), 1.0, {line = .004})
	Kit.paper(n, Kit.rrect(4.66, 1.56, .1), "fff0d0", Vector3(0, 4.35, .42))
	Letters.write(n, "Gate %d" % (i + 1), "tall", 4.0, .66, a, Vector3(0, 4.66, .43))
	Letters.write(n, q.name, "block", 4.2, .36, Kit.INK, Vector3(0, 3.93, .43))
	# the way out to the plane
	Kit.add(n, Kit.extrude(Kit.rrect(3.4, 3.2, .05), 0), Kit.flat("d98a4c"), Vector3(0, -.01, -1.6), 1.0, {line = 0.0, rx = -PI / 2})
	# the mat you stand on
	var y := .006
	for k in [[MAT, Kit.INK], [MAT - .1, a], [MAT - .5, "fff0d0"], [MAT - .66, a]]:
		Kit.add(g, Kit.extrude(Kit.ell(k[0], k[0], 48), 0), Kit.flat(k[1]), Vector3(q.x, y, q.z), 1.0, {line = 0.0, rx = -PI / 2})
		y += .006
	Letters.write(g, str(i + 1), "western", 1.9, 1.9, "fff0d0", Vector3(q.x, y + .004, q.z + .1), {own = true}).rotation.x = -PI / 2

func _bag(i: int) -> Node3D:
	var n := Kit.grp(W)
	var c: String = ["f03a22", "ffb81c", "0f8f89", "6b2a8c", "ff8a1f"][i]
	Kit.add(n, Kit.extrude(Kit.rrect(.95, .66, .12), .34), Kit.flat(c), Vector3(0, .33, 0), 1.0, {line = .003})
	Kit.add(n, Kit.extrude(Kit.arc(.2, .07, 0, PI), .1), Kit.flat("2a1024"), Vector3(0, .66, 0), 1.0, {line = 0.0})
	for x in [-.27, .27]: Kit.add(n, Kit.extrude(Kit.rrect(.1, .67, .02), .37), Kit.flat("fff0d0"), Vector3(x, .33, 0), 1.0, {line = 0.0})
	return n

## Out past the wall: evening over the mountains, windmills, and a plane with its steps down.
func _view(m: Sets.Mover) -> void:
	var v := Kit.grp(W)
	Sets.face(v, cam, 44)
	var y := 1.3
	Sets.tone(v, Sets.slab(-24, -16, 24, 16), "f2743a", "ffc56a", y, y + 6.4)
	Kit.paper(v, Kit.ell(2.3, 2.3, 60), "fff0b8", Vector3(-3.6, y + 2.9, .1))
	var mv := Sets.mover(v)
	Sets.cloud(mv, Vector3(-8, y + 5.0, .16), .8, "ffd694", 16, .25)
	Sets.cloud(mv, Vector3(6, y + 4.2, .16), .65, "ffce86", 16, .34)
	Kit.paper(v, Kit.poly([[-24, -16], [-24, y + 2.2], [-11, y + 3.4], [-8.6, y + 2.3], [-6.2, y + 3.0], [-3, y + .9], [2, y + .7], [5.4, y + 2.6], [7.2, y + 2.0], [9.4, y + 3.7], [13, y + 2.4], [24, y + 3], [24, -16]]), "a8385a", Vector3(0, 0, .3))
	Kit.paper(v, Kit.poly([[-24, -16], [-24, y + 1.0], [-12, y + 1.7], [-7, y + .5], [0, y + .25], [7, y + .6], [11, y + 1.5], [24, y + .9], [24, -16]]), "7a2450", Vector3(0, 0, .4))
	for q in [[-10.6, 1.0, .8], [-8.6, .7, .62], [-6.9, .5, .48], [10.6, .9, .7], [8.9, .6, .5]]:
		Kit.stick(v, Vector2(q[0], y + q[1] - .6), Vector2(q[0], y + q[1] + 1.5 * q[2]), .06, .04, "fff0d0", .5)
		var f := Kit.grp(mv, q[0], y + q[1] + 1.5 * q[2], .52)
		for k in 3: Kit.paper(f, Kit.poly([[-.05, 0], [.05, 0], [.02, .95 * q[2]], [-.02, .95 * q[2]]]), "fff0d0", Vector3.ZERO, {rz = k * TAU / 3})
		mv.add(f, "spin", 0, 1.3, q[0])
	Kit.paper(v, Kit.poly([[-24, -16], [-24, y + .2], [24, y + .2], [24, -16]]), "d98a4c", Vector3(0, 0, .6))
	Kit.paper(v, Kit.poly([[-24, y - .35], [24, y - .35], [24, y - .55], [-24, y - .55]]), "ffd694", Vector3(0, 0, .62))
	# the plane
	plane = Kit.grp(mv, 6.4, y + .62, .8)
	plane.scale = Vector3.ONE * .92
	Props.cut(plane, Kit.poly([[3.3, .35], [4.7, 2.2], [5.6, 2.2], [5.1, .2]]), "tomato", Vector3(0, 0, -.1), .1, {inset = .05})
	Props.cut(plane, Kit.bez(-5.4, -.05, [[-5.0, .75, -4.2, .85, -3.4, .86], [3.2, .8], [4.6, .74, 5.2, .5, 5.7, .32], [4.6, -.3, 3.4, -.62, 1.6, -.66], [-3.8, -.66], [-4.8, -.62, -5.4, -.4, -5.4, -.05]]), "cream", Vector3.ZERO, .2, {inset = .07})
	Kit.paper(plane, Kit.poly([[-5.2, .1], [5.3, .24], [4.9, .06], [-5.3, -.08]]), "ff8a1f", Vector3(0, 0, .12))
	Kit.paper(plane, Kit.poly([[-5.0, .5], [-4.5, .72], [-4.0, .74], [-4.0, .42]]), "0b4a58", Vector3(0, 0, .13))
	for i in 9: Kit.paper(plane, Kit.ell(.14, .18, 14), "0b4a58", Vector3(-2.1 + i * .62, .46, .13))
	Kit.paper(plane, Kit.rrect(.5, .86, .1), "8f1f3a", Vector3(-3.1, .12, .13))
	Sets.icon(plane, "martini", "fff0d0", Vector3(4.95, 1.55, .1), .42, "ffb81c")
	Props.cut(plane, Kit.poly([[-1.0, -.2], [1.6, -.2], [3.0, -1.0], [1.9, -1.0]]), "orange", Vector3(0, 0, .2), .1, {inset = .05})
	for x in [-3.9, 1.0, 1.9]: Kit.paper(plane, Kit.ell(.2, .2, 16), Kit.INK, Vector3(x, -.86, .1))
	for i in 5: Kit.paper(plane, Kit.poly([[0, 0], [.34, 0], [.34, .1], [0, .1]]), "fff0d0", Vector3(-3.4 - i * .24, -.34 - i * .16, .2 + i * .01))
	Kit.bake(plane)
	mv.add(plane, "drift", 17, -.55)
	for d in [-1, 1]: Dress.palm(v, Vector3(d * 11.4, y - 1.2, .9), .78, -.35 * d, "4a1638")

# ---------- picture ----------
func _paint() -> void:
	UI.sign_(ui, "Boarding gate %d" % (gate_ + 1) if gate_ >= 0 else "Cocktail Party International Airport", "")
	if gate_ >= 0: _runway()
	elif N.code != "": _ticket()
	_board()
	# the furthest away first; a tag that would cover another moves up out of its way
	var taken: Array[Rect2] = []
	var l_ := here()
	l_.sort_custom(func(p, q): return p.z > q.z)
	for s in l_:
		var a := at(spot(s) + Vector3(0, 2.15, 0))
		var w := UI.body().get_string_size(Words.t(s.p.name), HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x + 28
		var r := Rect2(a.x - w / 2, a.y - 34, w, 32)
		for k in taken.size() + 1: for q in taken: if q.grow(2).intersects(r): r.position.y = q.position.y - r.size.y - 5
		taken.append(r)
		UI.cut(ui, r, G.colour(s.p), s.p.slot, 3)
		UI.text(ui, s.p.name, r.get_center(), 20, UI.INK, UI.body())
		if s == me and r.end.y > a.y - 8: ui.draw_colored_polygon(PackedVector2Array([a + Vector2(-9, 1), a + Vector2(9, 1), a + Vector2(0, 11)]), UI.INK)
	var keys := [["Arrows", "Stick", "Walk"], ["Space", "A", "Jump"], ["X or click", "X", "Shove"]]
	var u := use()
	if u: keys.append(["R", "Y", u[0]])
	UI.legend(ui, keys + [["Esc", "Start", "Menu"]])
	if G.pad_id < 0: return
	var g := gate_at(me) if me else -1
	var s := ""
	if gate_ >= 0: pass
	elif g >= 0:
		if here().filter(func(q): return gate_at(q) == g).size() < N.roster.size(): _seats_left(g)
	else: s = "Walk to a gate together to start" if N.host or N.roster.size() > 1 else "Wait for the others"
	if s: UI.strip(ui, s, ui.size.y - 40)

## The invite code, as large as it deserves: a boarding pass under the airport's name.
func _ticket() -> void:
	var c := Vector2(ui.size.x / 2, ui.size.y * .175)
	var code := "%s %s" % [N.code.left(3), N.code.substr(3)]
	var w := 430.0
	var h := 74.0
	var r := Rect2(c - Vector2(w, h) / 2, Vector2(w, h))
	ui.draw_style_box(UI._box(UI.INK, 16), r.grow(6))
	ui.draw_style_box(UI._box(Color("ffd84a"), 12), r)
	ui.draw_style_box(UI._box(UI.CREAM, 10), Rect2(r.position + Vector2(6, 6), Vector2(150, h - 12)))
	for i in 7: ui.draw_circle(Vector2(r.position.x + 166, r.position.y + 10 + i * 9), 2.2, UI.INK)
	for y in [r.position.y, r.end.y]: ui.draw_circle(Vector2(r.position.x + 166, y), 9, UI.INK, true, -1, true)
	UI.text(ui, "Invite", Vector2(r.position.x + 81, c.y - 13), 25, UI.INK)
	UI.text(ui, "code", Vector2(r.position.x + 81, c.y + 14), 25, UI.INK)
	UI.text(ui, code, Vector2(r.position.x + 298, c.y), 50, Color("a8143a"), UI.body())

## How long until it leaves: a little plane that runs along the runway while the lights go out behind it.
func _runway() -> void:
	var k := clampf((goes - N.clock()) / lead_, 0, 1)
	var c := Vector2(ui.size.x / 2, ui.size.y * .175)
	var w := 520.0
	var r := Rect2(c - Vector2(w / 2, 17), Vector2(w, 34))
	ui.draw_style_box(UI._box(UI.INK, 20), r.grow(6))
	ui.draw_style_box(UI._box(Color("4a3a6a"), 16), r)
	var n := 14
	for i in n:
		var u := (i + .5) / n
		ui.draw_circle(Vector2(r.position.x + 22 + u * (w - 44), c.y), 6.5, Color("ffd84a") if u > 1 - k else Color("2a1f48"), true, -1, true)
	var p := Vector2(r.position.x + 22 + (1 - k) * (w - 44), c.y - 8 - maxf(0, .25 - k) * 60)
	var t := -maxf(0, .25 - k) * 1.2
	for q in [[1.0, UI.INK, 8.0], [1.0, UI.CREAM, 0.0]]:
		ui.draw_set_transform(p, t)
		var o := Geometry2D.offset_polygon(PackedVector2Array([Vector2(-34, -22), Vector2(-24, -22), Vector2(-13, -8), Vector2(16, -8), Vector2(34, 1), Vector2(28, 8), Vector2(-26, 8)]), q[2] / 2.0)
		for e in o: ui.draw_colored_polygon(e, q[1])
	ui.draw_colored_polygon(PackedVector2Array([Vector2(-8, 1), Vector2(8, 1), Vector2(-8, 18), Vector2(-17, 18)]), Color("f03a22"))
	ui.draw_set_transform(Vector2.ZERO)

## Waiting at the gate: a seat for everybody who is coming, filled in as they turn up.
func _seats_left(g: int) -> void:
	var l := S.filter(func(s): return s.p.owner)
	var n := l.size()
	var y := ui.size.y - 52
	var t := "Gate %d" % (g + 1)
	var tw := UI.display().get_string_size(Words.t(t), HORIZONTAL_ALIGNMENT_LEFT, -1, 34).x
	var w := tw + n * 58 + 62
	var x := ui.size.x / 2 - w / 2
	UI.cut(ui, Rect2(x, y - 34, w, 68), UI.CREAM, 2, 5)
	UI.text(ui, t, Vector2(x + 24, y), 34, UI.INK, null, 0)
	for i in n:
		var s: Dictionary = l[i]
		var in_: bool = gate_at(s) == g
		var c := Vector2(x + tw + 72 + i * 58, y)
		ui.draw_circle(c, 23, UI.INK, true, -1, true)
		ui.draw_circle(c, 18.5, G.colour(s.p) if in_ else Color("d9c6a4"), true, -1, true)
		if in_: ui.draw_polyline(PackedVector2Array([c + Vector2(-8, 0), c + Vector2(-2, 7), c + Vector2(9, -7)]), UI.INK, 5, true)
		else: for k in 3: ui.draw_circle(c + Vector2((k - 1) * 9, -3 * maxf(0, sin(now * 5 - k * .8))), 3, UI.INK, true, -1, true)

## Lettering on the departures board, drawn flat so it stays sharp.
func _board() -> void:
	var o := at(panel + Vector3(-4.4, 1.72, .2))
	var e := at(panel + Vector3(4.4, -1.8, .2))
	var h := (e.y - o.y) / 5.7
	var f := int(h * .84)
	var gold := Color("ffd84a")
	UI.text(ui, "Departures", Vector2(o.x, o.y + h * .6), int(h * .95), UI.CREAM, null, 0)
	UI.text(ui, "Flight 62", Vector2(e.x, o.y + h * .6), int(h * .84), gold, UI.body(), 2)
	ui.draw_line(Vector2(o.x, o.y + h * 1.32), Vector2(e.x, o.y + h * 1.32), Color(UI.CREAM, .35), 2)
	# with more than four people the board goes to two columns
	var two := S.any(func(s): return s.p.owner and s.p.slot > 3)
	for i in 8 if two else 4:
		var y := o.y + h * (1.95 + i % 4 * 1.02)
		var x0 := o.x if i < 4 else lerpf(o.x, e.x, .52)
		var x1 := e.x if i > 3 or not two else lerpf(o.x, e.x, .48)
		var s: Dictionary = S[i]
		if not s.p.owner:
			UI.text(ui, "Open seat", Vector2(x0, y), f, Color(UI.CREAM, .42), UI.body(), 0)
			if not two: UI.text(ui, "Bot on standby", Vector2(x1, y), f, Color(UI.CREAM, .42), UI.body(), 2)
			continue
		var g := gate_at(s)
		var say := "Checking in" if not s.g.visible else "At gate %d" % (g + 1) if g >= 0 else "In the lounge"
		if gate_ >= 0 and g == gate_: say = "Boarding"
		if two: say = "Desk" if not s.g.visible else "Gate %d" % (g + 1) if g >= 0 else "Lounge"
		UI.text(ui, say, Vector2(x1, y), f, gold if g >= 0 else Color("7fe3d4"), UI.body(), 2)
		var room_ := x1 - x0 - UI.body().get_string_size(Words.t(say), HORIZONTAL_ALIGNMENT_LEFT, -1, f).x - 12
		UI.text(ui, s.p.name, Vector2(x0, y), UI.fit(s.p.name, f, room_, UI.body()), UI.CREAM, UI.body(), 0)
