extends Arena
## Flip Cup 2. The real thing: drink it, hang it off the edge, flick it, and it has to land on its feet.
## Two against two. First side to fifteen standing cups wins. The cup is really tumbling, corner by corner.
var GOAL: int:
	get: return int(tu("goal"))
var TIME: float:
	get: return tu("time")
const C := 1.45          ## how big a cup is
const D := 1.0 / 240     ## one step of the tumble
var PULL: float:
	get: return 20.0 * tu("grav")
var SPIN: float: ## how much a flick turns it, for how hard it throws it
	get: return .7 * tu("spin")
const HEFT := .15
const EDGE := -.95       ## where the board ends
var SIPS: float: ## seconds to finish one
	get: return tu("sip")
const PTS := [Vector2(-.33, -.5), Vector2(.33, -.5), Vector2(.52, .5), Vector2(-.52, .5)]
const CUPS := [{c = "tomato", spin = 1.0, name = "", s = 1.0}, {c = "berry", spin = .86, name = "Heavy cup", s = 1.12}, {c = "teal", spin = 1.16, name = "Light cup", s = .88}]
var clock := 0.0
var trailing := false   ## somebody with the mouse is holding
var trail := []          ## where the mouse has been lately
var done_n := [0, 0]

func _ready() -> void:
	shoves = false
	jumps = false
	keep = false
	scene(19.6, 11.0, 6.0, 17, Vector3(.2, 1.75, 0))
	_begin()

func _play() -> void:
	await deal()
	await draw_sides()
	level()
	clock = 0
	done_n = [0, 0]
	_room()
	var l := on_side(0) + on_side(1)
	for i in 4:
		var s: Dictionary = l[i]
		var x: float = [-7.7, -3.1, 1.9, 6.5][i]
		put(s, x, 0)
		s.merge({still = true, score = 0, card = "", big = 1.9, dx = .5, dz = 1.0, stage = "wait", full = 1.0, kind = 0, wait_ = 0.0, tries = 0, next = 0.0, base = Vector3(x + .25, .42, .6), body = {}, held = -1.0, last_k = -1.0, hint = "", hint_t = 0.0, cup = null, ale = null, sipping = false}, true)
		s.g.mood = "idle"
		_fresh(s)
	_count()
	await versus([TEAMS[0][0], TEAMS[1][0]], ["%d cups on their feet" % GOAL, "%d cups on their feet" % GOAL])
	await countdown("Drink it. Flick it. Land it")
	live = true
	for s in S: s.stage = "drink"
	while live: await get_tree().process_frame
	phase = "wait"
	G.sfx("go", .7)
	Dress.say(top, "Cups down!")
	await wait(1.3)
	var a := [0, 0]
	for s in S: a[side_of(s)] += s.score * 100 - s.tries
	finish_sides(0 if a[0] >= a[1] else 1)

func _count() -> void:
	for k in 2: tally[k] = "%d of %d" % [done_n[k], GOAL]

func spot(s: Dictionary) -> Vector3: return Vector3(s.x + .5, .1, -1.9)

func _room() -> void:
	Sets.brewery(W)
	var g := Kit.grp(W)
	# the bar, its rail, and a serving board for everyone
	Kit.add(g, Kit.extrude(Kit.rrect(40, 4.4, .3), .5), Kit.flat("8a3a1a"), Vector3(0, -.25, .6), 1.0, {line = .003, rx = -PI / 2})
	Kit.add(g, Kit.extrude(Kit.rrect(40, 4.0, .3), 0), Kit.flat("c4602a"), Vector3(0, .01, .6), 1.0, {line = 0.0, rx = -PI / 2})
	Kit.paper(g, Kit.poly([[-20, -9], [20, -9], [20, -.4], [-20, -.4]]), "7d2a1c", Vector3(0, 0, 2.6))
	for i in 13: Kit.paper(g, Kit.rrect(2.3, 6, .3), "8a3020", Vector3((i - 6) * 2.9, -3.8, 2.62))
	for s in S:
		var k := side_of(s)
		var x: float = [-7.7, -3.1, 1.9, 6.5][(on_side(0) + on_side(1)).find(s)] + .25
		Kit.add(g, Kit.extrude(Kit.rrect(3.9, 2.1, .25), .4), Kit.flat("ffb81c"), Vector3(x + (EDGE * C + 3.9 / 2), .2, .6), 1.0, {line = .003, rx = -PI / 2})
		Kit.add(g, Kit.extrude(Kit.rrect(3.5, 1.7, .2), 0), Kit.flat(tint(k)), Vector3(x + (EDGE * C + 3.9 / 2), .415, .6), 1.0, {line = 0.0, rx = -PI / 2})
		Kit.add(g, Kit.extrude(Kit.ell(.72, .6, 30), 0), Kit.flat("fff0d0"), Vector3(x, .43, .6), 1.0, {line = 0.0, rx = -PI / 2})
	Kit.bake(g)

## The next cup, full and the right way up, waiting to be drunk.
func _fresh(s: Dictionary) -> void:
	if is_instance_valid(s.cup): s.cup.queue_free()
	var k: Dictionary = CUPS[s.kind]
	s.cup = Kit.grp(W)
	s.cup.scale = Vector3.ONE * C * k.s
	s.shell = Kit.grp(s.cup, 0, 0, 0)
	var n := Props.party_cup(s.shell, Vector3(0, -.5, 0), 1.0, k.c, 0)
	n.name = "cup"
	s.ale = Kit.add(s.shell, Kit.lathe([[.42, 0], [0, 0]], 26), Kit.flat("ffb81c"), Vector3(0, .36, 0), 1.0, {line = 0.0})
	s.full = 1.0
	s.body = {}
	s.cup.position = s.base + Vector3(0, .5 * C * k.s, 0)
	s.shell.rotation = Vector3.ZERO

func _hang(s: Dictionary) -> void: s.body = {x = -1.05, y = .5, th = PI, vx = 0.0, vy = 0.0, w = 0.0, t = 0.0, calm = 0.0, acc = 0.0, go = false, tap = 0.0}

## The tumble. Every corner that touches something pushes back.
func _tumble(b: Dictionary) -> void:
	b.t += D
	b.vy -= PULL * D
	b.x += b.vx * D
	b.y += b.vy * D
	b.th += b.w * D
	b.tap = maxf(0, b.tap - D)
	var c := cos(b.th)
	var s := sin(b.th)
	var hit := false
	var feet := 0            # corners on the bar. One is still tipping; two is lying or standing
	for p in PTS:
		var rx: float = c * p.x - s * p.y
		var ry: float = s * p.x + c * p.y
		var pen: float = (0.0 if b.x + rx > -1.7 else -.3) - b.y - ry
		if pen > -.014: feet += 1
		if pen <= 0: continue
		hit = true
		var vn: float = b.vy + b.w * rx
		if vn < 0:
			var j: float = -(1 + (.2 if vn < -1.2 else 0.0)) * vn / (1 + rx * rx / HEFT)
			b.vy += j
			b.w += rx * j / HEFT
			var f: float = clampf(-(b.vx - b.w * ry) / (1 + ry * ry / HEFT), -.45 * j, .45 * j)
			b.vx += f
			b.w -= ry * f / HEFT
			if vn < -1.0 and b.tap <= 0:
				b.tap = .07
				G.sfx("rim", clampf(1.4 + vn * .06, .8, 1.4))
		b.y += pen * .4
	if hit:
		b.w *= .992
		b.vx *= .995
	b.calm = b.calm + D if feet > 1 and absf(b.w) < .25 and absf(b.vx) + absf(b.vy) < .35 else 0.0

func _flick(s: Dictionary, k: float) -> void:
	N.req("flick", [s.p.slot, snappedf(k, .001)])

func _start(s: Dictionary, k: float) -> void:
	if s.body.is_empty(): _hang(s)
	var vy := lerpf(3.4, 9.4, k)
	s.body.merge({vy = vy, vx = 1.35, w = -SPIN * vy * CUPS[s.kind].spin, go = true, k = k}, true)
	s.stage = "air"
	s.tries += 1
	s.g.pop(6)
	s.punch = .2
	G.sfx("flip", 1.1)

func _process(dt: float) -> void:
	super(dt)
	if not W: return
	if live: for s in locals(): _mine(s, dt)
	for s in S: s.hint_t = s.get("hint_t", 0.0) - dt
	for s in S:
		if not s.has("cup") or not is_instance_valid(s.cup): continue
		s.punch = maxf(0, s.punch - dt)
		var k: Dictionary = CUPS[s.kind]
		if s.sipping:
			s.full = maxf(0, s.full - dt / SIPS)
			s.cup.position = s.cup.position.lerp(s.g.position + Vector3(.35, 2.3, 1.1), minf(1, dt * 16))
			s.shell.rotation.z = lerpf(s.shell.rotation.z, .9 + .5 * (1 - s.full), minf(1, dt * 12))
			if s.full <= 0:
				s.sipping = false
				if N.drives(s.p): s.stage = "flick"
				_hang(s)
				s.g.pop(6)
				G.sfx("join", 1.3)
		elif s.body:
			var b: Dictionary = s.body
			if b.go:
				b.acc = minf(b.acc + dt, .1)
				while b.acc >= D and b.calm < .12:
					b.acc -= D
					_tumble(b)
				if (b.calm >= .12 or b.t > 8.0) and N.drives(s.p) and s.stage == "air":
					s.stage = "wait"
					N.req("stood", [s.p.slot, absf(wrapf(b.th, -PI, PI)) < .2 * tu("stand")])
			var to: Vector3 = s.base + Vector3(b.x * C, b.y * C * k.s, 0)
			s.cup.position = to if b.go else s.cup.position.lerp(to, minf(1, dt * 18))
			s.shell.rotation.z = b.th if b.go else lerp_angle(s.shell.rotation.z, PI, minf(1, dt * 18))
		s.g.pouring = s.sipping
		s.ale.visible = s.full > .04
		s.ale.position.y = lerpf(-.3, .36, s.full)
		s.ale.scale = Vector3.ONE * lerpf(.8, 1.0, s.full)
		if live and N.drives(s.p) and (not s.p.human or G.auto): _bot(s, dt)
	if live:
		clock += dt
		Dress.say(top, "First to %d" % GOAL)
		drain(TIME - clock, TIME)
		if N.boss and clock > TIME: N.tell("end")

func _power(s: Dictionary) -> float: return 1 - absf(fmod(s.held * tu("meter"), 2.0) - 1)

func _mine(s: Dictionary, dt: float) -> void:
	if G.auto: return
	var down := holding_(s)
	if s.stage == "drink":
		if down and not s.sipping: _sip(s, true)
		elif not down and s.sipping: _sip(s, false)
		return
	if s.stage != "flick":
		s.held = -1.0
		return
	var mouse_ := G.mouse(s.p)
	if s.held < 0 and tapped(s):
		s.held = 0.0
		if mouse_:
			trail.clear()
			trailing = true
	if s.held < 0: return
	s.held += dt
	if down or G._pause: return
	# let go. A quick upward swipe of the mouse is a flick in itself
	var k := _power(s)
	if mouse_:
		trailing = false
		var now_ := Time.get_ticks_msec()
		trail = trail.filter(func(q): return now_ - q[0] < 110)
		if trail.size() > 1:
			var up_: float = (trail[0][1] - trail[-1][1]) / maxf(ui.size.y, 1)
			if up_ > .07: k = clampf(inverse_lerp(.6, 6.0, up_ / maxf(.02, (trail[-1][0] - trail[0][0]) / 1000.0)), 0, 1)
	s.last_k = k
	s.held = -1.0
	s.stage = "sent"
	_flick(s, k)

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion and trailing: trail.append([Time.get_ticks_msec(), e.position.y])

func _sip(s: Dictionary, on_: bool) -> void:
	s.sipping = on_
	if on_: G.sfx("gulp")
	N.req("sip", [s.p.slot, on_, snappedf(s.full, .01)])

func _bot(s: Dictionary, dt: float) -> void:
	s.next -= dt
	if s.next > 0: return
	if s.stage == "drink" and not s.sipping:
		_sip(s, true)
		s.next = SIPS + randf_range(.5, .9)
	elif s.stage == "flick":
		s.next = randf_range(1.0, 1.5) - .25 * skill()
		s.stage = "sent"
		_flick(s, clampf([.46, .56, .36][s.kind] + randfn(0, .13 - .035 * skill()), 0, 1))

func allow(n: String, a: Array) -> bool:
	match n:
		"flick", "sip", "stood": return live
	return super(n, a)

func on_ev(n: String, a: Array) -> void:
	super(n, a)
	match n:
		"sip":
			var s: Dictionary = S[a[0]]
			if N.drives(s.p): return
			s.sipping = a[1]
			s.full = a[2]
		"flick": _start(S[a[0]], a[1])
		"stood": _stood(S[a[0]], a[1])
		"end": live = false

func _stood(s: Dictionary, ok: bool) -> void:
	var b: Dictionary = s.body
	if not ok:
		s.g.pop(-6)
		if s.p.human and b:
			# say which way to change it
			s.hint = "Softer" if b.k > [.46, .56, .36][s.kind] else "Harder"
			s.hint_t = 1.6
			G.sfx("lose", 1.3)
		await wait(.28)
		if not live: return
		_hang(s)
		if N.drives(s.p): s.stage = "flick"
		return
	if b: b.merge({th = 0.0, y = .5, calm = 9.0}, true)
	s.score += 1
	done_n[side_of(s)] += 1
	s.card = "%d flick%s" % [s.tries, "" if s.tries == 1 else "s"]
	_count()
	s.g.pop(10)
	s.g.mood = "happy"
	G.sfx("ding", 1 + .05 * s.score)
	G.sfx("pong", .8)
	Fx.ring(W, s.cup.position - Vector3(0, .5 * C, 0) + Vector3(0, .05, 0), "fff0d0", 1.6)
	Fx.burst(W, s.cup.position, ["ffb81c", "fff0d0", CUPS[s.kind].c if s.kind == 0 else "ffd86a"], 10, 4.0, .1, .42)
	pop("Landed it!" if s.tries > 1 else "First try!", s.cup.position.x, .6, Color("ffc53d") if s.p.human else G.colour(s.p), .6)
	if s.p.human: kick(.12); G.buzz(s.p)
	if N.boss and done_n[side_of(s)] >= GOAL: N.tell("end")
	await wait(.38)
	if not live: return
	# it joins the stack beside you
	var old: Node3D = s.cup
	s.cup = null
	var i: int = s.score - 1
	var tw := create_tween()
	tw.tween_property(old, "position", s.base + Vector3(2.0, .5 * C * .62 + i * .26, -.5), .22).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(old, "scale", Vector3.ONE * C * .62, .22)
	s.kind = [0, 1, 0, 2][s.score % 4] if tu("kinds") else 0
	s.g.mood = "idle"
	_fresh(s)
	s.stage = "drink"
	if s.p.human:
		s.last_k = -1.0
		if s.kind:
			s.hint = CUPS[s.kind].name
			s.hint_t = 1.8

func extra() -> void:
	if phase != "play" or not live or G.auto: return
	for s in locals():
		if not s.has("held"): continue
		if s.stage in ["flick", "sent", "air", "wait"]:
			# yours at the bottom of the screen. With two of you, each over their own cup
			var r := Rect2(ui.size.x / 2 - 190, ui.size.y - 184, 380, 34)
			if G.duo: r = Rect2(at(s.base + Vector3(0, -1.0, 0)) - Vector2(100, 15), Vector2(200, 30))
			UI.cut(ui, r, UI.CREAM, 1, 4)
			var k: float = _power(s) if s.held >= 0 else 0.0
			ui.draw_rect(Rect2(r.position + Vector2(7, 7), Vector2((r.size.x - 14) * k, r.size.y - 14)), Color("ffb81c").lerp(Color("f03a22"), k))
			if s.last_k >= 0:
				var x: float = r.position.x + 7 + (r.size.x - 14) * s.last_k
				ui.draw_rect(Rect2(x - 3, r.position.y - 4, 6, r.size.y + 8), UI.INK)
		if s.hint_t > 0: UI.big(ui, s.hint, at(s.base + Vector3(0, 3.0, 0)), 40, Color("ffc53d"), Color("8f1030"))
	if locals().all(func(s): return s.get("stage", "") == "drink"): tip("Hold to drink")
