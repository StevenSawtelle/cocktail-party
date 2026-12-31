extends Arena
## Tray Chic. Four garnishes on one wobbling tray. It tips toward wherever you all stand.
const R := 6.4
const MOST := .56         ## the furthest it can lean
var tray: Node3D
var behind := []         ## painted sheets that stay square to the camera
var tip_ := Vector2.ZERO      ## which way it leans, and how far
var tip_v := Vector2.ZERO
var tip_to := Vector2.ZERO
var gust := Vector2.ZERO
var gust_t := 3.0
var lurch := Vector2.ZERO    ## where the next one goes
var lurch_t := 0.0
var stuff := []               ## bottles and limes sliding about: {x, z, vx, vz, r, n, tx, tz}
var fell := []
var clock := 0.0
var turn := 0

func _ready() -> void:
	scene(22, 12.8, 14, 17, Vector3(0, .2, 1.3))
	disc = R
	grip = 24.0
	rub = 3.2
	run = 5.6
	_begin()

func _play() -> void:
	for s in S: s.merge({score = 0, card = ""}, true)
	for k in int(tu("rounds")):
		turn = k
		stands(k + 1, int(tu("rounds")), "Tray")
		await deal()
		_build(k)
		if k == 0: await countdown("Stay on the tray")
		else:
			unsweep()
			await countdown("Last tray" if k == int(tu("rounds")) - 1 else "Next tray")
		live = true
		while live: await get_tree().process_frame
		await wait(1.7)
		await N.meet("next tray")
		if k < int(tu("rounds")) - 1: await sweep()
	var o := S.duplicate()
	o.sort_custom(func(a, b): return a.score > b.score if a.score != b.score else fell.find(a) > fell.find(b))
	for s in S: s.late_ = fell.find(s) if s in fell else 9
	finish(o)

func _build(k: int) -> void:
	level()
	tip_ = Vector2.ZERO
	tip_v = Vector2.ZERO
	gust = Vector2.ZERO
	gust_t = 3
	lurch_t = 0
	clock = 0
	fell.clear()
	stuff.clear()
	behind = Sets.waiter(W, cam, reach)
	tray = Kit.grp(W)
	Kit.add(tray, Kit.lathe([[0, -.42], [R - .3, -.42], [R + .55, .1], [R + .42, .16], [R - .1, -.06], [0, -.06]], 56), "brass", Vector3.ZERO, 1.0, {line = .003})
	for q in [[R - .3, "ffc53d", -.04], [R - 1.2, "f0a51e", -.03], [2.4, "ffc53d", -.02]]: Kit.add(tray, Kit.extrude(Kit.ell(q[0], q[0], 56), 0), Kit.flat(q[1]), Vector3(0, q[2] + .03, 0), 1.0, {line = 0.0, rx = -PI / 2})
	Kit.add(tray, Kit.extrude(Kit.star(12, 1.7, .9), 0), Kit.flat("ff8a1f"), Vector3(0, .02, 0), 1.0, {line = 0.0, rx = -PI / 2})
	Kit.bake(tray)
	for i in int(tu("stuff")) + k:
		var a := i * TAU / (3 + k) + .4
		var n := Kit.grp(W)
		if i % 2:
			Kit.add(n, Kit.ball(), "leaf", Vector3(0, .5, 0), .5, {line = .003})
			Kit.paper(n, Kit.ell(.12, .08, 12), "zest", Vector3(.1, .7, .46))
		else: Props.shot(n, ["ff8a1f", "ff2f4a", "0fa39a"][i / 2 % 3], .4, .5, .95)
		Kit.bake(n)
		stuff.append({x = cos(a) * 2.6, z = sin(a) * 2.6, vx = 0.0, vz = 0.0, r = .5, n = n, gone = false, tx = cos(a) * 2.6, tz = sin(a) * 2.6})
	for i in S.size():
		S[i].g.mood = "idle"
		S[i].ang = randf_range(-2, 2)
		var a: float = i * TAU / S.size() + .785
		put(S[i], cos(a) * 3.6, sin(a) * 3.6)

func frame() -> void:
	super()
	for q in behind: if is_instance_valid(q[0]): Sets.face(q[0], cam, q[1])

func grounded(s: Dictionary) -> bool: return s.y > -.6 and Vector2(s.x, s.z).length() < R + .25

func tick() -> void:
	rub = 3.2 * tu("grip")
	grip = 24.0 * maxf(1, tu("grip"))
	if N.boss:
		var sum := Vector2.ZERO
		for s in S: if s.g.visible and s.y > -.5: sum += Vector2(s.x, s.z) * (1.6 if s.on else .7)
		for q in stuff: if not q.gone: sum += Vector2(q.x, q.z) * .55
		if live:
			clock += STEP
			if clock > tu("last"): N.tell("end", [fell.map(func(s): return s.p.slot)])
			gust_t -= STEP
			if gust_t < 0:
				# the waiter dodges someone
				gust_t = maxf(.5, randf_range(.74, 1.26) * tu("gusts") - minf(1.2, clock * .04 * tu("ramp")))
				var g_ := Vector2.from_angle(randf() * TAU) * randf_range(.16, .26) * tu("gust") * (1 + clock / 11 * tu("ramp"))
				N.tell("lurch", [g_])
			if lurch_t > 0 and lurch_t <= STEP: gust = lurch
			gust = gust.move_toward(Vector2.ZERO, STEP * .09)
		var goal := (sum * .0115 * 4 / S.size() * tu("tilt") * (1 + turn * .15 + clock / 13 * tu("ramp")) + gust).limit_length(minf(.5, .3 + clock * .01)) if live else Vector2.ZERO
		tip_v += ((goal - tip_) * 14 - tip_v * 4.2) * STEP
		tip_ = (tip_ + tip_v * STEP).limit_length(MOST)     # any further and the rim would go through the table
		for q in stuff:
			if q.gone: continue
			var v := Vector2(q.vx, q.vz) + tip_ * 13 * STEP
			v = v.move_toward(Vector2.ZERO, 1.5 * STEP)
			for s in S:
				if not s.g.visible or absf(s.y) > .6: continue
				var d := Vector2(q.x - s.x, q.z - s.z)
				if d.length() < q.r + .45 and d.length() > .01:
					var into := (v - Vector2(s.vx, s.vz)).dot(d.normalized())
					if into < 0: v -= d.normalized() * into * 1.3
			q.vx = v.x
			q.vz = v.y
			q.x += v.x * STEP
			q.z += v.y * STEP
			if Vector2(q.x, q.z).length() > R + .3: q.gone = true
	else: tip_ = tip_.lerp(tip_to, minf(1, STEP * 14))
	for s in S:
		if not N.drives(s.p) or not s.g.visible: continue
		if s.on:
			s.vx += tip_.x * 21 * tu("slide") * STEP
			s.vz += tip_.y * 21 * tu("slide") * STEP
			# running off the lip counts as falling
			if Vector2(s.x, s.z).length() > R + .25: s.on = false
		for q in stuff:
			if q.gone or absf(s.y) > .7: continue
			var d := Vector2(s.x - q.x, s.z - q.z)
			if d.length() < q.r + .42 and d.length() > .01:
				d = d.normalized()
				s.x += d.x * STEP * 6
				s.z += d.y * STEP * 6
				s.vx += d.x * maxf(0, Vector2(q.vx, q.vz).dot(d)) * .12
				s.vz += d.y * maxf(0, Vector2(q.vx, q.vz).dot(d)) * .12
		if live and s.y < -1.6 and s not in fell: ask("fall%d" % s.p.slot, "fall", [s.p.slot])
		if s.y < -9: s.g.visible = false
	lurch_t = maxf(0, lurch_t - STEP)
	if live: Dress.say(top, "Hold on!" if lurch_t > 0 else "%d left" % (S.size() - fell.size()))
	if N.boss and live and fell.size() >= S.size() - 1: N.tell("end", [fell.map(func(s): return s.p.slot)])

func world() -> Array: return [tip_, stuff.map(func(q): return [snappedf(q.x, .01), snappedf(q.z, .01), q.gone, snappedf(q.vx, .01), snappedf(q.vz, .01)])]
func on_world(_t: float, a: Array) -> void:
	tip_to = a[0]
	for i in mini(stuff.size(), a[1].size()):
		var b: Array = a[1][i]
		stuff[i].merge({tx = b[0], tz = b[1], gone = b[2], vx = b[3], vz = b[4]}, true)

func allow(n: String, a: Array) -> bool:
	if n == "fall": return live and S[a[0]] not in fell and fell.size() < S.size() - 1
	return super(n, a)

func on_ev(n: String, a: Array) -> void:
	super(n, a)
	match n:
		"lurch":
			lurch = a[0]
			lurch_t = .75
			G.sfx("tick", .7)
		"fall":
			var s: Dictionary = S[a[0]]
			fell.append(s)
			s.score += fell.size() - 1
			G.sfx("sad", 1.3)
			pop("Oops!", s.x, s.z, Color("ff8d74"))
		"end":
			if not live: return
			live = false
			fell = a[0].map(func(i): return S[i])
			for s in S: if s not in fell:
				s.score += S.size() - 1
				s.g.mood = "happy"
				Dress.say(top, "%s stays dry" % s.p.name)
				pop("+3", s.x, s.z, G.loud(s.p))
			G.sfx("ding")

func finish(order: Array) -> void:
	for s in S:
		s.g.visible = true
		s.out = 0.0
	_build(2)
	super(order)

func spot(s: Dictionary) -> Vector3:
	if not tray: return super(s)
	return tray.basis * Vector3(s.x, 0, s.z) + Vector3(0, s.y, 0)

func _process(dt: float) -> void:
	if tray and is_instance_valid(tray): tray.rotation = Vector3(tip_.y, 0, -tip_.x)
	super(dt)
	if not W: return
	for q in stuff:
		if not N.boss:
			q.x = lerpf(q.x, q.tx, minf(1, dt * 12))
			q.z = lerpf(q.z, q.tz, minf(1, dt * 12))
		if q.gone: q.n.position += Vector3(q.vx, -9, q.vz) * dt
		else:
			q.n.position = tray.basis * Vector3(q.x, 0, q.z)
			q.n.rotation.z = -tip_.x

func think(s: Dictionary) -> Dictionary:
	if s.lag <= 0:
		s.lag = randf_range(.12, .35) * (1.5 - skill() * .7)
		s.T = -tip_ * (10 + 8 * skill()) + Vector2(randf_range(-1.5, 1.5), randf_range(-1.5, 1.5)) * (1.6 - skill())
		var o := close(s, 2.4)
		# push someone who is already near the edge
		if o and Vector2(o.x, o.z).length() > 4 and randf() < .3 + .3 * skill(): s.T = Vector2(o.x, o.z) * .85
	var r := toward(s, s.T.x, s.T.y, .4)
	r.act = shove_near(s, .02 + .03 * skill())
	return r

func extra() -> void:
	if lurch_t <= 0 or phase != "play": return
	# an arrow on the rim: it will tip this way
	var d := lurch.normalized()
	var a := at(Vector3(d.x * (R + .7), .2, d.y * (R + .7)))
	var b := (a - at(Vector3(d.x * (R - 1.0), .2, d.y * (R - 1.0)))).normalized()
	var n := b.orthogonal()
	var k := 1 + .2 * sin(now * 30)
	for q in [[1.35, UI.INK], [1.0, Color("ffc53d")]]: ui.draw_colored_polygon(PackedVector2Array([a - b * 14 * q[0] - n * 34 * k * q[0], a - b * 14 * q[0] + n * 34 * k * q[0], a + b * 34 * k * q[0]]), q[1])
