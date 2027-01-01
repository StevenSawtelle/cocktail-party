class_name Plat extends Mini
## Shared by the platform games: running, jumping, shoving, moving ledges and bot steering.
## Everyone shares one view. Each character is driven by a small "pad" of inputs,
## which comes from this player's controls, a bot, or later a friend online.

var RUN: float:
	get: return 7.2 * tv("run")
var JUMP: float:
	get: return 12.4 * sqrt(tv("hop") * tv("pull"))
var UP: float: ## pull while rising
	get: return 26.0 * tv("pull")
var DOWN: float: ## pull while falling, so jumps feel snappy
	get: return 37.0 * tv("pull")
const STEP := 1.0 / 90
const TALL := 1.42      ## character height
const HALF := .42       ## half a character's width
const SIDE := .34        ## the part of that width that bumps into things
const BOTTLE := .42      ## size of a bottle you can knock over

var plats := []
var W: Node3D           ## everything in the current level
var rig: Node3D         ## follows the camera: sign and backdrop
var eye := Vector2(0, 2)
var wide := 24.0
var high := 13.5
var now := 0.0
var acc := 0.0
var live := false       ## players may move
var pops := []
var edge := 11.5
var tags := true
var touch := true        ## can characters bump, bounce on and shove each other
var zoom := 1.0
var want_zoom := 1.0
var scrolls := false     ## the view climbs after you, so there is no fixed ceiling
var bits := []          ## scraps of paper: dust, broken glass
var home_y := 2.0       ## where the camera rests
var loose := []         ## things falling or flying: {x, y, vx, vy, r, node, by}
var _part := 0.0        ## how far we are between two steps, so motion is smooth on any screen
var _eye0 := Vector2.ZERO

var full_jump := false    ## every jump goes all the way up, however short the press
func scene(w: float, h: float) -> void:
	wide = w
	high = h
	cam = Camera3D.new()
	cam.near = 1.0
	cam.far = 260.0
	cam.keep_aspect = Camera3D.KEEP_HEIGHT
	add_child(cam)
	cam.make_current()
	rig = Kit.grp(self)
	ui = UI.layer(self)
	view = Vector2(w, h)
	frame()
	get_viewport().size_changed.connect(frame)
	set_meta("pausable", true)
	top = Dress.canopy(rig, h / 2 - 1.42 * h / 13.5)
	top.node.position.z = 2.5
	top.node.scale = Vector3.ONE * h / 13.5 * .66
	top.node.visible = false      # only its words are used, on the same sign as every other game
	ui.draw.connect(_paint)
	# seen from the side, a shadow would only be a line that follows your feet through the air
	Garnish.shade = false
	for p in G.players:
		var g := Garnish.make(self, p.ch, Vector3.ZERO, .53)
		var s := {p = p, g = g, score = 0, card = "", x = 0.0, y = 0.0, py = 0.0, vx = 0.0, vy = 0.0, face = 1.0, on = {}, coy = 0.0, buf = 0.0,
			stun = 0.0, safe = 0.0, cd = 0.0, sbuf = 0.0, hits = [], qx = 0.0, qy = 0.0, drop = 0.0, jmp = false, out = 0.0, done = false, T = {}, lag = 0.0, stuck = 0.0, punch = 0.0, wise = true, imm = -9.0, ref = -9.0, gx = false}
		g.visible = false     # until they are put somewhere
		if p.human and me.is_empty(): me = s
		S.append(s)
	Garnish.shade = true

func frame() -> void:
	if cam: Dress.fit(cam, wide * zoom, high * zoom, 40)

## How far above and below the middle of the view is clear of the sign and the score cards.
func room_up() -> float: return high * zoom * .5 - high * zoom * .135
func room_down() -> float: return high * zoom * .5 - high * zoom * .16

## Move the view toward a height, but never let this player leave it. With more than one of you it steps back to fit everyone.
func follow(y: float) -> void:
	scrolls = true
	var l := locals().filter(func(s): return s.g.visible and s.out <= 0 and not s.done)
	if l.size() > 1:
		var hi: float = l.map(func(s): return s.y).max()
		var lo: float = l.map(func(s): return s.y).min()
		want_zoom = clampf(maxf(want_zoom, (hi - lo + TALL + 2.2) / (high * .705)), 1.0, 2.2)
		y = minf(y, lo + room_down() - .8)
	for s in l: y = maxf(y, s.y + TALL + 1.0 + maxf(0, s.vy) * .06 - room_up())
	eye.y = lerpf(eye.y, y, STEP * (7.0 if y > eye.y else 3.5))
	for s in l: eye.y = maxf(eye.y, s.y + TALL + .2 - room_up())
	if absf(zoom - want_zoom) > .002:
		zoom = lerpf(zoom, want_zoom, STEP * 2.2)
		frame()

func _look() -> void:
	rig.scale = Vector3.ONE * zoom
	var e := eye + (eye - _eye0).limit_length(.5) * _part
	cam.position = Vector3(e.x, e.y + 1.4, 40)
	cam.rotation.x = -atan2(1.4, 40)
	rig.position = Vector3(e.x, e.y, 0)

func level() -> void:
	if W: W.free()
	W = Kit.grp(self)
	zero = N.clock()
	now = 0
	asked.clear()
	plats.clear()
	loose.clear()
	bits.clear()
	for s in S: s.merge({on = {}, T = {}, stun = 0.0, safe = 0.0, out = 0.0, done = false, vx = 0.0, vy = 0.0, stuck = 0.0, lag = 0.0, cd = 0.0, drop = 0.0}, true)

func put(s: Dictionary, x: float, y: float) -> void:
	s.merge({x = x, y = y, py = y, qx = x, qy = y, vx = 0.0, vy = 0.0, on = {}, T = {}, stuck = 0.0}, true)
	s.g.visible = true

# ---------- ledges ----------
## x, y is the middle of the top edge, w is half the width.
## kinds: wood, ice, stool (launches you), coaster (gives way), tray, wine, keg, bar
func ledge(x: float, y: float, w: float, kind := "wood", o := {}) -> Dictionary:
	var p := {x = x, y = y, w = w, kind = kind, solid = false, h = .5, bx = x, by = y, ox = x, oy = y, dx = 0.0, dy = 0.0, sway = 0.0, rise = 0.0, rate = 1.0, off = 0.0, dip = 0.0, t = -1.0, gone = 0.0, away = 2.6, falls = kind == "coaster", r = 0.0, i = plats.size()}
	p.merge(o, true)
	p.node = Kit.grp(W, x, y, 0)
	_skin(p)
	plats.append(p)
	return p

func _skin(p: Dictionary) -> void:
	var n: Node3D = p.node
	var w: float = p.w
	match p.kind:
		"wood":
			Props.cut(n, Kit.poly([[-w, -.46], [w + .06, -.42], [w, .02], [-w - .05, 0]]), "wood", Vector3(0, 0, 0), 1.5, {inset = .05})
			Kit.paper(n, Kit.poly([[-w + .02, -.14], [w - .02, -.12], [w - .02, -.01], [-w + .02, -.02]]), "orange", Vector3(0, 0, .78))
			for d in [-1, 1]: Kit.paper(n, Kit.ell(.07, .07, 14), "ffb81c", Vector3(d * (w - .22), -.285, .79))
		"ice":
			var k := maxi(1, int(round(w / .62)))
			for i in k:
				var q := Props.cut(n, Kit.poly([[-w / k, -.95], [w / k - .03, -.92], [w / k, .02], [-w / k + .02, 0]]), "ice", Vector3((i - (k - 1) / 2.0) * w * 2 / k, 0, 0), 1.2, {inset = .05})
				Kit.paper(q, Kit.poly([[-w / k + .14, -.14], [w / k * .2, -.14], [-w / k + .16, -.52]]), "ffffff", Vector3(0, 0, .63))
		"stool":
			Kit.stick(n, Vector2(0, -1.5), Vector2(0, -.4), .1, .1, "cream", 0)
			Props.cut(n, Kit.poly([[-.5, -1.62], [.52, -1.64], [.3, -1.44], [-.3, -1.42]]), "cream", Vector3.ZERO, .7, {inset = .02})
			Props.cut(n, Kit.poly([[-w - .12, -.5], [w + .14, -.52], [w + .1, -.32], [-w - .08, -.3]]), "mustard", Vector3.ZERO, 1.1, {inset = .02})
			Props.cut(n, Kit.bez(-w - .05, -.34, [[w + .06, -.35], [w + .22, .06, w * .4, .06, 0, .06], [-w * .4, .06, -w - .2, .04, -w - .05, -.34]]), "cherry", Vector3.ZERO, 1.2, {inset = .05})
		"coaster":
			Props.cut(n, Kit.poly([[-w, -.2], [w, -.17], [w + .03, .02], [-w - .03, 0]]), "cream", Vector3.ZERO, 1.3, {inset = .02})
			for i in 5: Kit.paper(n, Kit.poly([[-.1, -.17], [.06, -.17], [.12, 0], [-.04, 0]]), "tomato", Vector3((i - 2) * w * .38, 0, .67))
		"tray":
			_rail(p)
			for d in [-1, 1]: Kit.stick(n, Vector2(d * (w - .2), -.1), Vector2(d * .16, 1.86), .045, .045, "ffa92e", -.5)
			# the little wheel that runs along the line
			Kit.paper(n, Kit.ell(.17, .17, 18), Kit.INK, Vector3(0, 1.98, -.6))
			Kit.paper(n, Kit.ell(.1, .1, 16), "ffa92e", Vector3(0, 1.98, -.59))
			Props.cut(n, Kit.poly([[-w - .12, .12], [-w + .1, -.28], [w - .1, -.3], [w + .14, .12], [w - .1, .0], [-w + .1, .0]]), "brass", Vector3.ZERO, 1.3, {inset = .03})
		"wine":
			var b := Props.cut(n, Props.shape(Props.WINE), Props.BRANDS[Props.WINE].c, Vector3(w, -.53, 0), .8, {rz = PI / 2, inset = .07})
			Kit.paper(b, Kit.poly([[-.36, .4], [.38, .4], [.38, 1.6], [-.36, 1.6]]), "cream", Vector3(0, 0, .42))
			Kit.paper(b, Kit.arc(.22, .16, PI * .1, PI * 1.4), "mustard", Vector3(0, 1.0, .43))
			Kit.paper(b, Kit.poly([[-.17, 2.5], [.17, 2.5], [.16, 3.44], [-.16, 3.44]]), "cherry", Vector3(0, 0, .42))
		"bar":
			var h: float = p.h
			Props.cut(n, Kit.poly([[-w + .15, -h], [w - .12, -h], [w - .1, -.3], [-w + .1, -.3]]), "orange", Vector3(0, 0, -.1), 1.4, {inset = .07})
			var k := maxi(1, int(w / .8))
			for i in k: Kit.paper(n, Kit.bez(-w / k * .62, -h + .2, [[w / k * .6, -h + .2], [w / k * .62, -.9], [w / k * .6, -.55, -w / k * .6, -.55, -w / k * .62, -.9]]), "ff8a2a", Vector3((i - (k - 1) / 2.0) * w * 1.8 / k, 0, .63))
			Props.cut(n, Kit.poly([[-w - .06, -.4], [w + .08, -.36], [w + .04, .02], [-w - .04, 0]]), "teal", Vector3.ZERO, 1.9, {inset = .05})
	Kit.bake(n)

## What a hanging tray slides along: a faint line behind everything. Never anything you could mistake for a ledge.
func _rail(p: Dictionary) -> void:
	var r := Kit.grp(W, p.bx, p.by + 1.98, -1.1)
	var l: float = 40.0 if p.has("cable") else p.sway + .6
	Kit.paper(r, Kit.rrect(l * 2, .07, .03), Kit.INK, Vector3.ZERO)
	if not p.has("cable"): for d in [-1, 1]: Kit.paper(r, Kit.ell(.09, .09, 14), Kit.INK, Vector3(d * l, 0, .01))
	Kit.bake(r)

func top_at(p: Dictionary, x: float) -> float:
	if p.r == 0: return p.y
	return p.y - p.r + sqrt(maxf(0, p.r * p.r - (x - p.x) * (x - p.x)))

func _ledges() -> void:
	for p in plats:
		p.ox = p.x
		p.oy = p.y
		if p.sway or p.rise:
			p.x = p.bx + sin(now * p.rate + p.off) * p.sway
			p.y = p.by + sin(now * p.rate + p.off) * p.rise
		if p.t > 0:
			p.t -= STEP
			p.node.rotation.z = sin(now * 45) * .05
			if p.t <= 0:
				p.gone = p.away
				G.sfx("step", .5)
		if p.gone > 0:
			p.gone -= STEP
			p.node.position.y -= STEP * 9
			if p.gone <= 0:
				p.t = -1.0
				p.node.rotation.z = 0
				p.node.scale = Vector3.ONE
				if p.falls: create_tween().tween_property(p.node, "scale", Vector3.ONE, .3).from(Vector3.ONE * .05).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		p.dx = p.x - p.ox
		p.dy = p.y - p.oy
		p.dip = move_toward(p.dip, 0, STEP * .9)
		if p.gone <= 0: p.node.position = Vector3(p.x, p.y - p.dip, 0)

# ---------- moving ----------
func _me_pad(s: Dictionary) -> Dictionary:
	if G.auto: return think(s)
	if G._pause: return {}
	var x := lean(s, "left", "right")
	var o := {x = signf(x) if absf(x) > .3 else 0.0, jump = s.get("j_", false), held = holds(s, "jump"), shove = s.get("a_", false), down = holds(s, "down")}
	s.j_ = false
	s.a_ = false
	return o

func think(_s: Dictionary) -> Dictionary: return {}
## How long something that gives way holds first.
func firm(_p: Dictionary) -> float: return .55
func on_land(_s: Dictionary, _p: Dictionary) -> void: pass
func on_hit(_by: Dictionary, _s: Dictionary, _how: String) -> void: pass
func tick() -> void: pass

func _process(dt: float) -> void:
	super(dt)
	if not W: return
	for s in locals():
		s.j_ = live and (s.get("j_", false) or pressed(s, "jump"))
		s.a_ = live and (s.get("a_", false) or pressed(s, "shove"))
	# everyone's level runs on the shared clock, so ledges and traps line up on every screen
	var goal_: float = N.clock() - zero
	if goal_ - now > .6 or goal_ < now - .3: now = goal_ - STEP
	while now + STEP <= goal_:
		now += STEP
		_eye0 = eye
		_ledges()
		for s in S:
			s.qx = s.x
			s.qy = s.y
			if N.drives(s.p) and s.g.visible and s.out <= 0: _move(s, (_me_pad(s) if s.p.human else think(s)) if live and not s.done else {})
		_bump()
		_fly()
		_scraps()
		tick()
	_part = clampf((goal_ - now) / STEP, 0, 1)
	for p in plats: if p.gone <= 0 and (p.dx or p.dy): p.node.position = Vector3(p.x + p.dx * _part, p.y + p.dy * _part - p.dip, 0)
	for s in S:
		if not N.drives(s.p): _ghost(s, dt)
		_pose(s)
	share(dt)
	_look()
	for p in pops: p.t += dt
	pops = pops.filter(func(p): return p.t < 1.0)

func _move(s: Dictionary, i: Dictionary) -> void:
	for k in ["stun", "safe", "cd", "drop", "coy", "buf", "sbuf", "punch"]: s[k] = maxf(0, s[k] - STEP)
	var x: float = i.get("x", 0.0) if s.stun <= 0 else 0.0
	var grounded: bool = not s.on.is_empty()
	var ice: bool = grounded and s.on.kind == "ice"
	if x:
		s.vx = move_toward(s.vx, x * RUN, (13.0 if ice else (64.0 if grounded else 44.0) * (1.75 if s.vx * x < 0 else 1.0)) * STEP)
		s.face = x
	else: s.vx = move_toward(s.vx, 0, (2.5 if ice else 52.0 if grounded and s.stun <= 0 else 7.0) * STEP)
	if i.get("jump", false): s.buf = .12
	if grounded:
		s.coy = .1
		s.x += s.on.dx
		if s.on.r > 0:
			# a rolling barrel carries you round, and the sides are steep
			var lean: float = (s.x - s.on.x) / s.on.r
			s.x += (s.on.spin * (1 - lean * lean) + signf(lean) * maxf(0, absf(lean) - .58) * 13) * STEP
	if s.buf > 0 and s.coy > 0 and s.stun <= 0:
		s.vy = JUMP
		s.merge({buf = 0.0, coy = 0.0, on = {}, jmp = true}, true)
		s.g.pop(5)
		if s.p.human: G.sfx("jump")
	if s.jmp and s.vy > 0 and not i.get("held", false) and not full_jump:
		s.vy *= .5
		s.jmp = false
	if i.get("down", false) and grounded and s.on and not s.on.solid and s.on.r == 0:
		s.drop = .22
		s.on = {}
	if i.get("shove", false) and touch: s.sbuf = .14
	if s.sbuf > 0 and s.cd <= 0 and s.stun <= 0:
		s.sbuf = 0.0
		s.hits = []
		s.cd = tv("wait", .5)
		s.punch = .2
		s.vx += s.face * 3
		if s.p.human: G.sfx("swish")
	# the shove stays live while the arm is out, and lands once on each rival
	if s.punch > .08 and s.stun <= 0:
		for o in S:
			if o != s and o not in s.hits and o.g.visible and o.out <= 0 and not o.done and o.safe <= 0 and absf(o.y - s.y) < 1.0 and (o.x - s.x) * s.face > -.25 and (o.x - s.x) * s.face < 1.55:
				s.hits.append(o)
				hurt(s, o, s.face * 11.5 * tv("push"), 5.5 * minf(1, tv("push")), tv("daze", .38), "shove")
	# a touch of hang time at the top of a jump, for steering
	var pull := UP if s.vy > 0 else DOWN
	if absf(s.vy) < 1.8 and (full_jump or i.get("held", false)): pull = UP * .62
	s.vy = maxf(s.vy - pull * STEP, -19)
	s.py = s.y
	s.x += s.vx * STEP
	for p in plats:
		if p.solid and p.gone <= 0 and p.r == 0 and s.y < p.y - .1 and s.y + TALL > p.y - p.h + .06 and absf(s.x - p.x) < p.w + SIDE:
			s.x = p.x + (p.w + SIDE) * (1 if s.x > p.x else -1)
			s.vx = 0.0
	if absf(s.x) > edge:
		s.x = clampf(s.x, -edge, edge)
		s.vx = 0.0
	s.y += s.vy * STEP
	if s.vy > 0:
		for p in plats:
			if not p.solid or p.gone > 0 or p.r > 0: continue
			var under: float = p.y - p.h
			var over: float = p.w + SIDE - absf(s.x - p.x)
			if over > .02 and s.py + TALL <= under + .08 and s.y + TALL > under:
				# clip a corner and you slip round it; hit it square and you bonk
				if over < .26: s.x += signf(s.x - p.x) * over
				else:
					s.y = under - TALL
					s.vy = -1.0
					s.jmp = false
					s.g.pop(-7)
					p.dip = -.06
					dust(s.x, under - .1, 3)
					if s.p.human: G.sfx("step", .7)
	# the awning over the bar is a real ceiling: jump into it and you bump your head
	if not scrolls and s.y + TALL > eye.y + room_up():
		s.y = eye.y + room_up() - TALL
		if s.vy > 0:
			if s.vy > 5: s.g.pop(-6)
			s.vy = 0.0
			s.jmp = false
	var was: bool = grounded
	s.on = {}
	if not was and s.vy < 2.5 and s.vy > -5 and s.drop <= 0 and s.stun <= 0 and x:
		for p in plats:
			if p.gone > 0 or p.r > 0 or p.kind == "stool": continue
			var miss: float = p.y - s.y
			if miss > 0 and miss < .3 and absf(s.x - p.x) < p.w + SIDE + .05 and ((p.x - s.x) * x > 0 or absf(s.x - p.x) < p.w):
				s.y = p.y + .001
				s.py = s.y
				s.vy = 0.0
				break
	if s.vy <= 0.5:
		for p in plats:
			if p.gone > 0 or (s.drop > 0 and not p.solid): continue
			if absf(s.x - p.x) > (p.r * .82 if p.r > 0 else p.w + (SIDE - .02 if p.solid else HALF * .6)): continue
			var y := top_at(p, s.x)
			var old: float = y - p.dy
			if s.py >= old - (.14 if p.r > 0 else .07) and s.y <= y + .001 or (was and p.r > 0 and absf(s.y - y) < .25):
				s.y = y
				if p.kind == "stool":
					s.vy = 19.0
					s.jmp = false
					s.g.pop(9)
					G.sfx("pick", .7)
					break
				if not was and s.vy < -6:
					s.g.pop(-5)
					p.dip = minf(.16, -s.vy * .011)
					dust(s.x, s.y, 4)
					if s.p.human: G.sfx("land")
				s.vy = 0.0
				s.on = p
				s.jmp = false
				if p.falls and p.t < 0 and p.gone <= 0:
					p.t = firm(p)
					if N.wired: N.req("ledge", [p.i])
				if not was: on_land(s, p)
				break
	# round things push you out from any side
	for p in plats:
		if p.r == 0 or s.on == p: continue
		var c := Vector2(s.x - p.x, s.y + .5 - (p.y - p.r))
		var gap: float = p.r + .44 - c.length()
		if gap <= 0 or (absf(c.x) < p.r * .82 and s.y > top_at(p, s.x) - .1): continue
		var n := c.normalized()
		s.x += n.x * gap
		s.y += n.y * gap
		var v := Vector2(s.vx, s.vy)
		if v.dot(n) < 0:
			v -= n * v.dot(n)
			s.vx = v.x
			s.vy = v.y

# ---------- playing together ----------
## Where our own characters are, for the other screens.
func pack(s: Dictionary) -> Array:
	var f := int(s.g.visible) | int(s.out > 0) << 1 | int(s.stun > .05) << 2 | int(s.punch > 0) << 3 | int(s.get("float", 0.0) > 0) << 4 | int(s.face > 0) << 5
	return [snappedf(s.x, .001), snappedf(s.y, .001), snappedf(s.vx, .01), snappedf(s.vy, .01), f, s.on.i if s.on else -1]

## Show a rival gliding between the last places we heard about.
func _ghost(s: Dictionary, dt: float) -> void:
	s.safe = maxf(0, s.safe - dt)
	var r := N.read(s.p.slot, dt)
	if r.is_empty(): return
	var a: Array = r[0]
	var b: Array = r[1]
	var k: float = r[2]
	if absf(a[0] - b[0]) + absf(a[1] - b[1]) > 4: k = 1.0
	s.x = lerpf(a[0], b[0], k) + b[2] * r[3]
	s.y = lerpf(a[1], b[1], k) + b[3] * r[3] * .6
	s.py = s.y
	s.vx = lerpf(a[2], b[2], k)
	s.vy = lerpf(a[3], b[3], k)
	s.qx = s.x
	s.qy = s.y
	var f: int = b[4]
	s.g.visible = f & 1
	s.out = .5 if f & 2 else 0.0
	s.stun = .1 if f & 4 else 0.0
	s.punch = .1 if f & 8 else 0.0
	s.gx = f & 16
	s.face = 1.0 if f & 32 else -1.0
	s.on = plats[b[5]] if b[5] >= 0 and b[5] < plats.size() else {}
	if s.on and s.on.r == 0: s.y = s.on.y

## Someone gets hit. The referee checks it, then their own screen moves them.
func hurt(by: Dictionary, s: Dictionary, vx: float, vy: float, stun: float, how: String, extra := -1) -> void:
	if s.imm > N.clock(): return
	s.imm = N.clock() + .35
	if not N.drives(s.p): s.g.pop(-8)
	N.req("hurt", [s.p.slot, vx, vy, stun, by.p.slot if by else -1, how, extra])

func allow(n: String, a: Array) -> bool:
	if n == "hurt":
		var s: Dictionary = S[a[0]]
		if s.done or s.ref > N.clock() or not live: return false
		s.ref = N.clock() + .6
	return true

func on_ev(n: String, a: Array) -> void:
	match n:
		"hurt":
			var s: Dictionary = S[a[0]]
			if N.drives(s.p):
				if a[5] == "stomp":
					s.merge({vy = a[2], stun = a[3], safe = .7}, true)
					s.g.pop(-12)
				else: knock(s, a[1], a[2], a[3])
			else: s.safe = .7
			if a[4] >= 0: on_hit(S[a[4]], s, a[5])
		"ledge":
			var p: Dictionary = plats[a[0]]
			if p.t < 0 and p.gone <= 0: p.t = firm(p)

func knock(s: Dictionary, vx: float, vy: float, stun: float) -> void:
	s.merge({vx = vx, vy = vy, stun = stun, safe = .7, on = {}, jmp = false, coy = 0.0}, true)
	s.g.pop(-8)
	kick(.22 if s.p.human else .1)
	if not practice: G.buzz(s.p)
	G.sfx("hit")

func dust(x: float, y: float, n: int, c := "fff0d0", speed := 2.2) -> void:
	if bits.size() > 60: return
	for i in n:
		var m := Kit.paper(W, Kit.poly([[-.12, -.08], [.1, -.12], [.13, .08], [-.08, .12]]), c, Vector3(x, y + .08, 1.5), {s = randf_range(.7, 1.3)})
		bits.append({n = m, vx = (i - (n - 1) / 2.0) / maxf(1, n) * speed * 2.4, vy = randf_range(.6, 1.4) * speed * .7, t = .45, k = m.scale.x})

func _scraps() -> void:
	for b in bits:
		b.t -= STEP
		b.vy -= 7 * STEP
		b.n.position += Vector3(b.vx, b.vy, 0) * STEP
		b.n.rotation.z += b.vx * STEP * 4
		b.n.scale = Vector3.ONE * maxf(.05, b.k * minf(1, b.t * 4))
		if b.t <= 0: b.n.queue_free()
	bits = bits.filter(func(b): return b.t > 0)

func _bump() -> void:
	if not touch: return
	for a in S:
		if not N.drives(a.p) or not a.g.visible or a.out > 0 or a.done: continue
		for b in S:
			if a == b or not b.g.visible or b.out > 0 or b.done: continue
			var dx: float = a.x - b.x
			if absf(dx) > HALF * 2: continue
			if a.vy < -2 and a.y > b.y + TALL * .55 and a.y < b.y + TALL and b.safe <= 0 and b.imm < N.clock():
				a.vy = 11.5
				a.g.pop(6)
				G.sfx("step", 1.6)
				hurt(a, b, b.vx, minf(b.vy, -4), .4, "stomp")
			elif absf(a.y - b.y) < TALL * .6: a.x += (signf(dx) if dx else (1.0 if a.p.slot > b.p.slot else -1.0)) * STEP * 1.6

## Falling bottles, flying corks
func throw(kind: String, x: float, y: float, vx: float, vy: float, by := {}, brand := 0) -> Dictionary:
	var n := Kit.grp(W, x, y, .5)
	var r := .5
	match kind:
		"cork":
			r = .3
			Props.cut(n, Kit.poly([[-.36, -.16], [.1, -.2], [.12, -.28], [.38, -.26], [.38, .26], [.12, .28], [.1, .2], [-.36, .18]]), "cork", Vector3.ZERO, .4, {inset = .03})
		"ice":
			r = .55
			Props.cut(n, Kit.poly([[-.55, -.5], [.5, -.56], [.56, .5], [-.5, .55]]), "ice", Vector3.ZERO, .8, {inset = .06})
		_:
			Props.bottle(n, Vector3(0, -.6, 0), brand, BOTTLE)
	Kit.bake(n)
	var q := {x = x, y = y, vx = vx, vy = vy, r = r, node = n, by = by, kind = kind, brand = brand, age = 0.0, skip = -1}
	loose.append(q)
	return q

func _fly() -> void:
	for q in loose:
		q.age += STEP
		q.x += q.vx * STEP
		if q.kind != "cork": q.vy = maxf(q.vy - 22 * STEP, -13)
		q.y += q.vy * STEP
		q.node.position = Vector3(q.x, q.y, .5)
		if q.kind != "cork": q.node.rotation.z += STEP * 5
		elif q.vx > 0: q.node.rotation.z = PI
		for s in S:
			if N.drives(s.p) and s.g.visible and s.out <= 0 and not s.done and s.safe <= 0 and s.p.slot != q.skip and absf(s.x - q.x) < q.r + HALF and s.y < q.y + q.r and s.y + TALL > q.y - q.r:
				hurt(q.by, s, signf(q.vx if q.vx else s.x - q.x) * 8, 4.5, .5, "trap")
				q.age = 99.0
				if q.kind == "bottle": dust(q.x, q.y, 8, Props.BRANDS[q.brand].c[0], 4.0)
				elif q.kind == "ice": dust(q.x, q.y, 7, "b8f1ff", 4.0)
				break
	for q in loose: if q.age > 5: q.node.queue_free()
	loose = loose.filter(func(q): return q.age <= 5)

func _pose(s: Dictionary) -> void:
	var g: Garnish = s.g
	var go := Vector2(s.x - s.qx, s.y - s.qy).limit_length(.6) * _part
	g.position = Vector3(s.x + go.x, s.y + go.y - s.on.get("dip", 0.0), .35 + s.p.slot * .24)
	g.scale = Vector3(.53 * s.face, .53, .53)
	g.walk = not s.on.is_empty() and absf(s.vx) > .8 and phase != "done"
	g.air = s.on.is_empty() and phase == "play" and not s.done
	g.punch = s.punch > 0
	g.aim = Vector2.RIGHT      # they are flipped over when they turn round
	g.dizzy = s.stun > .05
	g.alert = 0.0

# ---------- bots ----------
## Walk and jump toward a ledge. Returns the pad to press.
func seek(s: Dictionary, T: Dictionary) -> Dictionary:
	var o := {x = 0.0, jump = false, held = true, shove = false, down = false}
	if T.is_empty(): return o
	var reach: float = maxf(.1, (T.w if T.r == 0 else T.r * .55) - .3)
	var goal := clampf(s.x, T.x - reach, T.x + reach)
	if s.on.is_empty():
		if absf(goal - s.x) > .12: o.x = signf(goal - s.x)
		elif s.vy < 0 and absf(s.vx) > 2 and absf(T.x - s.x) > .2: o.x = signf(T.x - s.x)
		return o
	var c: Dictionary = s.on
	var ty := top_at(T, goal)
	var under: bool = absf(goal - c.x) < c.w and not T.solid
	if under:
		if absf(goal - s.x) > .3: o.x = signf(goal - s.x)
		elif ty > s.y: o.jump = true
		elif ty < s.y - .4:
			# straight below: drop through, or step off the edge if this one is solid
			if not c.solid and c.r == 0: o.down = true
			else: o.x = 1.0 if s.x > c.x else -1.0
		return o
	var d := signf(T.x - s.x)
	o.x = d
	var room: float = (c.x + d * c.w - s.x) * d
	if T.solid: room = minf(room, (T.x - d * T.w - s.x) * d - .9)
	if room < .42: o.jump = true
	return o

func shove_near(s: Dictionary, chance: float) -> bool:
	if s.cd > 0: return false
	for o in S:
		if o != s and o.g.visible and o.out <= 0 and not o.done and o.safe <= 0 and absf(o.y - s.y) < .8 and (o.x - s.x) * s.face > 0 and absf(o.x - s.x) < 1.3 and randf() < chance: return true
	return false

func skill() -> float: return [.0, .5, 1.0][G.opt.bots]

# ---------- picture ----------
func pop(s: String, x: float, y: float, c := UI.CREAM) -> void: pops.append({s = s, x = x, y = y, c = c, t = 0.0})

## A long wave of spilled drink. Returns the node; slide it sideways to make it lap.
func wave(c: String, z := 1.6) -> Node3D:
	var n := Kit.grp(W, 0, 0, z)
	for k in 2:
		var p := PackedVector2Array([Vector2(34, -30), Vector2(34, 0)])
		for i in range(33, -34, -1):
			for q in [.75, .5, .25, 0.0]: p.append(Vector2(i + q, sin((i + q) * TAU / 4) * .22 + (.34 if k else 0.0)))
		p.append(Vector2(-34, -30))
		if k: Kit.add(n, Kit.extrude(p, .1), Kit.flat("fff0d0"), Vector3(0, 0, -.2), 1.0, {line = .003})
		else: Kit.paper(n, p, c, Vector3(0, 0, 0))
	return n

func crown(par: Node) -> Node3D:
	var n := Kit.grp(par)
	Props.cut(n, Kit.poly([[-.42, 0], [.44, -.02], [.56, .56], [.24, .3], [.02, .68], [-.22, .3], [-.54, .54]]), "mustard", Vector3.ZERO, .26, {inset = .03})
	for q in [[-.24, "tomato"], [.02, "aqua"], [.27, "tomato"]]: Kit.paper(n, Kit.ell(.07, .07, 12), q[1], Vector3(q[0], .12, .16))
	Kit.bake(n)
	return n

func _paint() -> void:
	if phase in ["intro", "count", "play"] and tags:
		for s in locals(): if s.g.visible: pointer(at(Vector3(s.x, s.y + 1.95, .5)) + Vector2(0, sin(now * 6) * 3), s, G.colour(s.p))
	for p in pops: UI.big(ui, p.s, at(Vector3(p.x, p.y + 1.6 + p.t * 1.2, .5)), int(34 * minf(1, .5 + p.t * 5)), p.c, Color("8f1030"))
	# anyone out of view gets a pointer at the edge
	if phase == "play":
		for s in S:
			if s == me and not G.duo or not s.g.visible or s.done: continue
			var a := at(Vector3(s.x, s.y + .7, .5))
			var up := a.y < ui.size.y * .11
			if not up and a.y < ui.size.y * .88: continue
			var b := Vector2(clampf(a.x, 60, ui.size.x - 60), ui.size.y * (.17 if up else .8))
			var d := -1.0 if up else 1.0
			ui.draw_colored_polygon(PackedVector2Array([b + Vector2(-19, 0), b + Vector2(19, 0), b + Vector2(0, 26 * d)]), UI.INK)
			ui.draw_colored_polygon(PackedVector2Array([b + Vector2(-12, 3 * d), b + Vector2(12, 3 * d), b + Vector2(0, 19 * d)]), G.colour(s.p))
	UI.sign_(ui, top.label.text, "", top)
	paint_cards()
	paint_words()
