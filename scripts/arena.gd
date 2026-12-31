class_name Arena extends Mini
## Shared by games where you walk around a room. The camera never moves.
## You move at once on your own screen; rivals glide between the places we hear about.
const STEP := 1.0 / 90
const TALL := 1.5
const SIZE := .6

var run := 6.0           ## walking speed
var grip := 60.0         ## how fast you get up to speed
var rub := 46.0          ## how fast you stop
var jumps := true
var steps := false       ## the floor has levels
var shoves := true
var tags := true
var bumps := true        ## do characters push each other apart
var W: Node3D
var now := 0.0
var live := false
var pops := []
var rocks := []          ## round things you walk around: {x, z, r}
var half := Vector2(10, 5.4)
var ground := .04         ## where shadows lie, just above the floor
var disc := 0.0          ## a round floor, when more than zero
var reach := 25.0
var keep := true         ## make sure everywhere you can walk or jump is inside the picture
var _part := 0.0        ## how far we are between two steps, so motion is smooth on any screen

func scene(w: float, h: float, high := 15.0, back := 17.0, aim_ := Vector3(0, .6, 0)) -> void:
	view = Vector2(w, h)
	reach = Vector2(high - aim_.y, back - aim_.z).length()
	aim = aim_
	cam = Camera3D.new()
	cam.near = 1.0
	cam.far = 200.0
	cam.position = Vector3(aim_.x, high, back)
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("5e1530")
	cam.environment = e
	add_child(cam)
	cam.look_at(aim_)
	cam.make_current()
	frame()
	get_viewport().size_changed.connect(frame)
	set_meta("pausable", true)
	ui = UI.layer(self)
	var hidden := Kit.grp(self)
	hidden.visible = false
	top = {label = Kit.text3(hidden, "", 1, "cream"), under = Kit.text3(hidden, "", 1, "cream")}
	ui.draw.connect(_paint)
	Garnish.shade = false
	for p in G.players:
		var s := {p = p, g = Garnish.make(self, look_of(p), Vector3.ZERO, SIZE), score = 0, card = "", x = 0.0, y = 0.0, z = 0.0, vx = 0.0, vy = 0.0, vz = 0.0, dx = 0.0, dz = 1.0,
			on = true, buf = 0.0, coy = 0.0, stun = 0.0, safe = 0.0, cd = 0.0, sbuf = 0.0, hits = [], qx = 0.0, qy = 0.0, qz = 0.0, punch = 0.0, out = 0.0, done = false, imm = -9.0, ref = -9.0, fast = 1.0, big = 1.0, mark = 0, T = Vector2.ZERO, lag = 0.0, still = false}
		s.shadow = Kit.add(self, Kit.lathe([[1, 0], [0, 0]], 24), Kit.flat(Kit.INK, .3, 1), Vector3.ZERO, Vector3(.56, 1, .34), {line = 0.0})
		if p.human and me.is_empty(): me = s
		S.append(s)
	Garnish.shade = true

func look_of(p: Dictionary) -> int: return p.ch

func frame() -> void:
	if not cam: return
	Dress.fit(cam, view.x, view.y, reach)
	if keep: _keep()

## Tilt and step back until every corner of the floor fits, heads and jumps included.
func _keep() -> void:
	cam.look_at(aim)
	var v := cam.get_viewport().get_visible_rect().size
	var h := Vector2(disc, disc) if disc > 0 else half
	var spots := [Vector2(-h.x, -h.y), Vector2(0, -h.y), Vector2(h.x, -h.y), Vector2(-h.x, 0), Vector2(h.x, 0), Vector2(-h.x, h.y), Vector2(0, h.y), Vector2(h.x, h.y)]
	if disc > 0:
		spots.clear()
		for i in 16: spots.append(Vector2.from_angle(i * TAU / 16) * disc)
	for turn in 40:
		var up_ := 9.0
		var low := -9.0
		var side_ := 9.0
		for q in spots:
			var foot := cam.unproject_position(Vector3(q.x, 0, q.y)) / v
			var head := cam.unproject_position(Vector3(q.x, TALL + .1, q.y)) / v
			var jump_ := cam.unproject_position(Vector3(q.x, TALL + (1.6 if jumps else .1), q.y)) / v
			# standing, you are clear of the sign. Jumping, you are at least on the screen
			up_ = minf(up_, minf(head.y - .125, jump_.y - .015))
			low = maxf(low, foot.y - .9)
			for e in [foot.x, jump_.x]: side_ = minf(side_, minf(e, 1 - e) - .03)
		if up_ >= 0 and low <= 0 and side_ >= 0: return
		if up_ < 0 and low < -.005 or low > 0 and up_ > .005:
			# room at one end: tip the camera rather than step back
			cam.rotation.x += deg_to_rad(cam.fov) * clampf((-up_ if up_ < 0 else -low) * .8, -.05, .05)
		if up_ < 0 and low > -.01 or low > 0 and up_ < .01 or side_ < 0: cam.fov *= 1.015

func level() -> void:
	if W: W.free()
	W = Kit.grp(self)
	rocks.clear()
	pops.clear()
	now = 0
	zero = N.clock()
	asked.clear()
	for s in S: s.merge({stun = 0.0, safe = 0.0, cd = 0.0, out = 0.0, done = false, fast = 1.0, big = 1.0, mark = 0, vx = 0.0, vy = 0.0, vz = 0.0, y = 0.0, on = true, imm = -9.0, ref = -9.0, lag = 0.0, still = false}, true)

func put(s: Dictionary, x: float, z: float, y := 0.0) -> void:
	s.merge({x = x, z = z, y = y, qx = x, qy = y, qz = z, vx = 0.0, vy = 0.0, vz = 0.0, on = y <= 0, T = Vector2(x, z)}, true)
	s.g.visible = true

# ---------- the room ----------
## A bar room: tiled floor, a long back wall and a few things leaning on it.
func room(w: float, d: float, a := "f7c777", b := "f2b860", wall := "a83a1a") -> Node3D:
	var g := Kit.grp(W)
	Kit.add(g, Kit.extrude(Kit.rrect(w + 40, d + 30, 1), 0), Kit.flat("5e1530"), Vector3(0, -.05, 0), 1.0, {line = 0.0, rx = -PI / 2})
	Kit.add(g, Kit.extrude(Kit.rrect(w + .5, d + .5, .3), .4), Kit.flat("8a3a1a"), Vector3(0, -.22, 0), 1.0, {line = .003, rx = -PI / 2})
	var nx := int(w / 2)
	var nz := int(d / 2)
	for x in nx: for z in nz: Kit.add(g, Kit.extrude(Kit.poly([[-.5, -.5], [.5, -.5], [.5, .5], [-.5, .5]]), 0), Kit.flat(a if (x + z) % 2 else b), Vector3((x - (nx - 1) / 2.0) * w / nx, 0, (z - (nz - 1) / 2.0) * d / nz), Vector3(w / nx, d / nz, 1), {line = 0.0, rx = -PI / 2})
	Kit.paper(g, Kit.poly([[-w, 0], [w, 0], [w, 14], [-w, 14]]), wall, Vector3(0, 0, -d / 2 - .8))
	for i in 15: Kit.paper(g, Kit.poly([[-.6, 0], [.6, 0], [.6, 14], [-.6, 14]]), Kit.col(wall).lightened(.05), Vector3((i - 7) * 2.6, 0, -d / 2 - .78))
	Kit.add(g, Kit.extrude(Kit.poly([[-w, 0], [w, 0], [w, .5], [-w, .5]]), .3), "wood", Vector3(0, 0, -d / 2 - .6), 1.0, {line = .003})
	Kit.bake(g)
	return g

# ---------- moving ----------
func think(_s: Dictionary) -> Dictionary: return {}
func tick() -> void: pass
func on_hit(_by: Dictionary, _s: Dictionary, _how: String) -> void: pass

## The X button. By default a shove.
func act(s: Dictionary) -> void:
	if not shoves or s.cd > 0: return
	s.cd = tv("wait", .5)
	s.hits = []
	s.punch = .2
	if s.p.human: G.sfx("swish")
	_reach(s)

## The shove stays live while the arm is out, and lands once on each rival.
func _reach(s: Dictionary) -> void:
	for o in S:
		if o == s or o in s.hits or not o.g.visible or o.out > 0 or o.done or o.safe > 0 or absf(o.y - s.y) > 1: continue
		var d := Vector2(o.x - s.x, o.z - s.z)
		if d.length() < 1.75 and d.normalized().dot(Vector2(s.dx, s.dz)) > .15:
			s.hits.append(o)
			hurt(s, o, s.dx * 10 * tv("push"), s.dz * 10 * tv("push"), 4.5 * minf(1, tv("push")), tv("daze", .4), "shove")

func _my_pad(s: Dictionary) -> Dictionary:
	if G.auto: return think(s)
	var o := {}
	if not G._pause:
		var v := Vector2(lean(s, "left", "right"), lean(s, "fwd", "back"))
		if v.length() < .3: v = Vector2.ZERO
		v = v.limit_length(1)
		if steers(s) and not _keyed(s): v = _round_it(s, v)
		o = {x = v.x, z = v.y, jump = s.get("j_", false), held = holds(s, "hop"), act = s.get("a_", false)}
	s.j_ = false
	s.a_ = false
	return o

## Following the pointer: something solid is in the way, so bear off to one side of it, then the other.
func _round_it(s: Dictionary, v: Vector2) -> Vector2:
	var went := Vector2(s.x, s.z).distance_to(s.get("mw_was", Vector2.INF)) / STEP
	s.mw_was = Vector2(s.x, s.z)
	s.mw_bent = maxf(0, s.get("mw_bent", 0.0) - STEP)
	s.mw_held = s.get("mw_held", 0.0) + STEP if v.length() > .7 and went < 1.2 and s.stun <= 0 else 0.0
	if s.mw_held > .12:
		s.mw_held = 0.0
		s.mw_side = -s.get("mw_side", -1.0) if s.mw_bent > 0 or not s.has("mw_side") else s.mw_side
		s.mw_bent = .5
	return v.rotated(s.mw_side * 1.25) if s.mw_bent > 0 else v

func _process(dt: float) -> void:
	super(dt)
	if not W: return
	for s in locals():
		s.j_ = live and (s.get("j_", false) or pressed(s, "hop"))
		s.a_ = live and (s.get("a_", false) or pressed(s, "shove"))
	var goal_: float = N.clock() - zero
	if goal_ - now > .6 or goal_ < now - .3: now = goal_ - STEP
	while now + STEP <= goal_:
		now += STEP
		for s in S:
			s.qx = s.x
			s.qy = s.y
			s.qz = s.z
		for s in S: if N.drives(s.p) and s.g.visible and s.out <= 0: _move(s, (_my_pad(s) if s.p.human else think(s)) if live and not s.done and not s.still else {})
		tick()
	_part = clampf((goal_ - now) / STEP, 0, 1)
	for s in S:
		if not N.drives(s.p): _ghost(s, dt)
		_pose(s, dt)
	share(dt)
	for p in pops: p.t += dt
	pops = pops.filter(func(p): return p.t < 1.1)

func _move(s: Dictionary, i: Dictionary) -> void:
	for k in ["stun", "safe", "cd", "coy", "buf", "sbuf", "punch", "lag"]: s[k] = maxf(0, s[k] - STEP)
	var m := Vector2(i.get("x", 0.0), i.get("z", 0.0)) if s.stun <= 0 else Vector2.ZERO
	var v := Vector2(s.vx, s.vz)
	var push: float = (grip if s.on else grip * .45) if m else (rub if s.on else 4.0)
	if s.stun > 0: push = minf(rub, 8.0)
	v = v.move_toward(m * run * tv("run") * s.fast, push * STEP)
	s.vx = v.x
	s.vz = v.y
	if m.length() > .1:
		s.dx = m.normalized().x
		s.dz = m.normalized().y
	if i.get("jump", false) and jumps: s.buf = .12
	if s.on: s.coy = .1
	if s.buf > 0 and s.coy > 0 and s.stun <= 0:
		s.vy = 8.6 * sqrt(tv("hop")) * spring(s)
		s.on = false
		s.buf = 0.0
		s.coy = 0.0
		s.g.pop(5)
		if s.p.human: G.sfx("jump")
	if i.get("act", false): s.sbuf = .14
	if s.sbuf > 0 and s.stun <= 0 and (s.cd <= 0 or not shoves):
		s.sbuf = 0.0
		act(s)
	if shoves and s.punch > .08 and s.stun <= 0 and s.cd > 0: _reach(s)
	s.vy = maxf(s.vy - (24.0 if s.vy > 0 and i.get("held", true) else 34.0) * STEP, -18)
	var ox: float = s.x
	var oz: float = s.z
	s.x += s.vx * STEP
	if steps and floor_at(s.x, s.z) > s.y + .3:
		_onto(s)
		s.x = ox
		s.vx = 0.0
	s.z += s.vz * STEP
	if steps and floor_at(s.x, s.z) > s.y + .3:
		_onto(s)
		s.z = oz
		s.vz = 0.0
	s.y += s.vy * STEP
	# thrown high? Never out of the picture
	if keep and s.vy > 0 and cam.unproject_position(Vector3(s.x, s.y + TALL * s.big, s.z)).y < cam.get_viewport().get_visible_rect().size.y * .012: s.vy = 0.0
	for r in rocks: _round(s, r.x, r.z, r.r)
	if bumps: for o in S:
		if o == s or not o.g.visible or o.out > 0 or o.done or absf(o.y - s.y) > .9 or o.still: continue
		var d := Vector2(s.x - o.x, s.z - o.z)
		if d.length() < .8 * maxf(s.big, o.big):
			d = d.normalized() if d.length() > .01 else Vector2(1 if s.p.slot % 2 else -1, 0)
			s.x += d.x * STEP * 2.2
			s.z += d.y * STEP * 2.2
	if steps and floor_at(s.x, s.z) > s.y + .3:
		s.x = ox
		s.z = oz
	if disc == 0:
		s.x = clampf(s.x, -half.x, half.x)
		s.z = clampf(s.z, -half.y, half.y)
	var f := floor_at(s.x, s.z) if steps else 0.0
	if steps and s.y > f + .08: s.on = false
	if s.y <= f and grounded(s):
		if s.vy < -6:
			s.g.pop(-5)
			if s.p.human: G.sfx("land")
		s.y = f
		s.vy = 0.0
		s.on = true

## How high the floor is here, for games with more than one level.
func floor_at(_x: float, _z: float) -> float: return 0.0

func grounded(_s: Dictionary) -> bool: return true

## How much further a jump goes from here.
func spring(_s: Dictionary) -> float: return 1.0

## Walk into something low and you hop up onto it, if this place allows that.
func climbs(_f: float) -> bool: return false
func _onto(s: Dictionary) -> void:
	var f := floor_at(s.x, s.z)
	if s.on and s.stun <= 0 and climbs(f):
		s.vy = sqrt(68.0 * (f - s.y + .2))
		s.on = false
		s.coy = 0.0

func _round(s: Dictionary, x: float, z: float, r: float) -> bool:
	var d := Vector2(s.x - x, s.z - z)
	var gap: float = r + .4 * s.big - d.length()
	if gap <= 0: return false
	d = d.normalized() if d.length() > .01 else Vector2(1, 0)
	s.x += d.x * gap
	s.z += d.y * gap
	var into: float = s.vx * d.x + s.vz * d.y
	if into < 0:
		s.vx -= d.x * into
		s.vz -= d.y * into
	return true

# ---------- playing together ----------
func pack(s: Dictionary) -> Array: return walk_pack(s)
func _ghost(s: Dictionary, dt: float) -> void: walk_ghost(s, dt)
func walk_pack(s: Dictionary) -> Array:
	var f := int(s.g.visible) | int(s.out > 0) << 1 | int(s.stun > .05) << 2 | int(s.punch > 0) << 3 | int(s.on) << 4
	return [snappedf(s.x, .001), snappedf(s.z, .001), snappedf(s.y, .001), snappedf(s.vx, .01), snappedf(s.vz, .01), snappedf(s.dx, .01), snappedf(s.dz, .01), f, s.mark]

func walk_ghost(s: Dictionary, dt: float) -> void:
	s.safe = maxf(0, s.safe - dt)
	var r := N.read(s.p.slot, dt)
	if r.is_empty(): return
	var a: Array = r[0]
	var b: Array = r[1]
	var k: float = r[2]
	if absf(a[0] - b[0]) + absf(a[1] - b[1]) > 4: k = 1.0
	s.x = lerpf(a[0], b[0], k) + b[3] * r[3]
	s.z = lerpf(a[1], b[1], k) + b[4] * r[3]
	s.y = lerpf(a[2], b[2], k)
	s.vx = lerpf(a[3], b[3], k)
	s.vz = lerpf(a[4], b[4], k)
	s.dx = b[5]
	s.dz = b[6]
	s.qx = s.x
	s.qy = s.y
	s.qz = s.z
	var f: int = b[7]
	s.g.visible = f & 1
	s.out = .5 if f & 2 else 0.0
	s.stun = .1 if f & 4 else 0.0
	s.punch = .1 if f & 8 else 0.0
	s.on = f & 16
	s.mark = b[8]

func hurt(by: Dictionary, s: Dictionary, vx: float, vz: float, vy: float, stun: float, how: String) -> void:
	if s.imm > N.clock(): return
	s.imm = N.clock() + .35
	if not N.drives(s.p): s.g.pop(-8)
	N.req("hurt", [s.p.slot, vx, vz, vy, stun, by.p.slot if by else -1, how])

func allow(n: String, a: Array) -> bool:
	if n == "hurt":
		var s: Dictionary = S[a[0]]
		if s.done or s.still or s.ref > N.clock() or not live: return false
		s.ref = N.clock() + .6
	return true

func on_ev(n: String, a: Array) -> void:
	if n != "hurt": return
	var s: Dictionary = S[a[0]]
	s.safe = .7
	if N.drives(s.p):
		s.merge({vx = a[1], vz = a[2], vy = a[3], stun = a[4], on = false}, true)
		s.g.pop(-8)
		kick(.2 if s.p.human else .08)
		G.buzz(s.p)
	G.sfx("hit")
	if a[5] >= 0: on_hit(S[a[5]], s, a[6])

# ---------- picture ----------
func spot(s: Dictionary) -> Vector3: return Vector3(s.x, s.y, s.z)

func _pose(s: Dictionary, dt: float) -> void:
	var g: Garnish = s.g
	var p := spot(s) + Vector3(s.x - s.qx, s.y - s.qy, s.z - s.qz).limit_length(.6) * _part
	g.position = p
	g.face = lerpf(g.face, clampf(s.dx, -1, 1) * .55, minf(1, dt * 12))
	g.scale = g.scale.lerp(Vector3.ONE * SIZE * s.big, minf(1, dt * 10))
	g.walk = s.on and Vector2(s.vx, s.vz).length() > .8 and phase == "play" and not s.still
	g.air = not s.on and phase == "play"
	g.punch = s.punch > 0
	g.aim = Vector2(s.dx, s.dz)
	g.dizzy = s.stun > .05
	s.shadow.visible = g.visible and s.y > -.1
	var f := floor_at(s.x, s.z) if steps else 0.0
	s.shadow.position = Vector3(p.x, p.y - s.y + f + ground, p.z)
	s.shadow.scale = Vector3(.56, 1, .34) * s.big * clampf(1 - (s.y - f) * .15, .4, 1)

func pop(s: String, x: float, z: float, c := UI.CREAM, y := 0.0) -> void: pops.append({s = s, p = Vector3(x, y, z), c = c, t = 0.0})

func flat(p: PackedVector2Array, c, pos: Vector3, line := .003, d := .1) -> Node3D: return Kit.add(W, Kit.extrude(p, d), Kit.flat(c), pos, 1.0, {line = line, rx = -PI / 2})

func arrow(s: Dictionary, c: Color) -> void:
	var a := at(spot(s) + Vector3(0, 2.25 * s.big, 0)) + Vector2(0, sin(now * 6) * 3)
	pointer(a, s, c)

func _paint() -> void:
	extra()
	UI.sign_(ui, top.label.text, "", top)
	if tags and phase in ["intro", "count", "play"]: for s in locals(): if s.g.visible: arrow(s, G.colour(s.p))
	for p in pops: UI.big(ui, p.s, at(p.p + Vector3(0, 2.1 + p.t * 1.2, 0)), int(36 * minf(1, .5 + p.t * 5)), p.c, Color("8f1030"))
	paint_cards()
	paint_words()

func extra() -> void: pass

## In a team game it goes above the two team tabs.
func tip(s: String) -> void: UI.strip(ui, s, ui.size.y - (125 if tabs[0] == "" or practice else 156))

# ---------- bots ----------
func skill() -> float: return [.0, .5, 1.0][G.opt.bots]

func toward(s: Dictionary, x: float, z: float, near := .25) -> Dictionary:
	var d := Vector2(x - s.x, z - s.z)
	if d.length() < near: return {x = 0.0, z = 0.0}
	d = d.normalized()
	# step round anything in the way
	for r in rocks:
		var q := Vector2(r.x - s.x, r.z - s.z)
		if q.length() < r.r + 1.3 and q.normalized().dot(d) > .4:
			var side := Vector2(-q.y, q.x).normalized()
			d = (d * .3 + side * (1 if side.dot(d) >= 0 else -1)).normalized()
	return {x = d.x, z = d.y}

func close(s: Dictionary, far := 99.0) -> Dictionary:
	var best := {}
	for o in S:
		if o == s or not o.g.visible or o.out > 0 or o.done or o.still: continue
		var d := Vector2(o.x - s.x, o.z - s.z).length()
		if d < far:
			far = d
			best = o
	return best

func shove_near(s: Dictionary, chance: float) -> bool:
	if s.cd > 0 or randf() > chance: return false
	var o := close(s, 1.5)
	return not o.is_empty() and Vector2(o.x - s.x, o.z - s.z).normalized().dot(Vector2(s.dx, s.dz)) > .3
