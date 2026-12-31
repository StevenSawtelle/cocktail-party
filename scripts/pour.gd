extends Mini
## Perfect Pour. Hold to fill the glass, let go at the red ring. The worst pour drinks.
## Runs alone for a mini game match, or inside the board game, which waits for `over`.
const K := 1.88
const SPILL := 9.0
var target := .7
var clock := 0.0
var limit: float:
	get: return tu("limit")
var zoom := 0.0
var foc := 0.0
var tags := false
var glass := 0          ## three each. The ring hides on the last

static func sx(i: int) -> float: return (i - 1.5) * 5.15

func _ready() -> void:
	stage(true, "pool")
	set_meta("pausable", true)
	top = Dress.canopy(self, 8.75)
	for i in 4: S.append(_station(i))
	ui.draw.connect(_paint)
	_begin()

func _station(i: int) -> Dictionary:
	var p: Dictionary = G.players[i]
	var d: Array = Garnish.CAST[p.ch].drink
	var c: String = Garnish.CAST[p.ch].c
	var x := sx(i) + .6
	var tap := Kit.grp(self, x, 7.05, .9)
	Kit.add(tap, Kit.cyl(.1, .1, 2.4, 12), "brass", Vector3(0, 1.4, 0))
	Kit.add(tap, Kit.ball(), c, Vector3(0, .05, 0), Vector3(.72, .6, .72))
	Kit.add(tap, Kit.ring(.74, .1), "cream", Vector3(0, .05, 0))
	Kit.add(tap, Kit.lathe([[0, -1.36], [.2, -1.36], [.16, -1.2], [.2, -.95], [.42, -.45], [.5, -.3], [0, -.3]]), "cream")
	Kit.add(tap, Kit.ring(.4, .07), "orange", Vector3(0, -.62, 0))
	Kit.bake(tap)
	var g := Kit.grp(self, x, 0, .9)
	Kit.add(g, Kit.lathe([[1, 0], [0, 0]], 32), Kit.flat(Kit.INK, .3), Vector3(.7, .012, -.3), Vector3(1.6, 1, .5), {line = 0.0})
	Kit.add(g, Kit.lathe([[0, 0], [1.2, 0], [1.2, .1], [1.08, .16], [0, .16]]), "orange")
	var w := Kit.grp(g, 0, .16, 0)
	w.scale = Vector3.ONE * K
	Kit.add(w, Kit.lathe([[0, 0], [.64, 0], [.66, .035], [.2, .075], [.06, .16], [.045, .55], [.05, 1], [.09, 1.03], [0, 1.04]]), "cream")
	Kit.add(w, Kit.ring(.92, .03), "white", Vector3(0, 2.35, 0), 1.0, {line = .0016})
	Kit.bake(g)
	# the back of the glass is tinted; the front only carries an edge and one streak
	var cone := Kit.extrude(Kit.poly([[-.03, 1], [.03, 1], [.92, 2.35], [-.92, 2.35]]), 0)
	Kit.add(w, cone, Kit.flat("5a1c33", .42, 1), Vector3(0, 0, -.3), 1.0, {line = 0.0})
	for s in [-1, 1]: Kit.stick(w, Vector2(s * .04, 1.0), Vector2(s * .93, 2.35), .012, .012, Kit.INK, .02)
	Kit.add(w, Kit.extrude(Kit.poly([[-.2, 1.34], [-.15, 1.34], [-.6, 2.2], [-.7, 2.2]]), 0), Kit.flat("ffffff", .5, 6), Vector3(.02 - x * .031, 0, .75), 1.0, {line = 0.0})
	var liq := Kit.grp(w, 0, 1.03, 0)
	Kit.add(liq, Kit.lathe([[.02, 0], [.86, 1.3]], 48), Kit.paint(d[0], d[1]), Vector3.ZERO, 1.0, {line = 0.0})
	Kit.add(liq, Kit.lathe([[.86, 1.3], [0, 1.3]], 48), Kit.flat(d[2]), Vector3.ZERO, 1.0, {line = 0.0})
	liq.visible = false
	var flow := Kit.add(self, Kit.cyl(.1, .085, 1, 16), Kit.flat(d[0]), Vector3(x, 3, .9), 1.0, {line = .0012})
	flow.visible = false
	var mark := Kit.add(self, Kit.ring(1, .05), Kit.flat("f03a22"), Vector3(x, 2, .9), 1.0, {line = .0026})
	var pud := Kit.add(self, Kit.lathe([[1.04, 0], [1, .05], [0, .05]], 40), Kit.flat(d[0]), Vector3(x, .02, 1.1), .01, {line = .0016})
	pud.visible = false
	var burst := Kit.grp(self, sx(i) - .2, 3.5, -3.1)
	Kit.add(burst, Kit.extrude(Kit.star(14, 3.3, 2.3), .1), Kit.flat("cream"))
	burst.visible = false
	var fx := CPUParticles3D.new()
	fx.mesh = Kit.ball()
	fx.material_override = Kit.flat(d[0])
	fx.emitting = false
	fx.amount = 14
	fx.lifetime = .7
	fx.direction = Vector3.UP
	fx.spread = 40
	fx.initial_velocity_min = 2.5
	fx.initial_velocity_max = 5.0
	fx.gravity = Vector3(0, -12, 0)
	fx.scale_amount_min = .04
	fx.scale_amount_max = .1
	fx.position = Vector3(x, 2, 1)
	add_child(fx)
	return {p = p, x = x, g = Garnish.make(self, p.ch, Vector3(sx(i) - 1.72, 0, 1.5)), tap = tap, liq = liq, flow = flow, mark = mark, pud = pud, burst = burst, fx = fx,
		score = 0, card = "", fill = 0.0, held = 0.0, on = false, lock = false, aim = 0.0, delay = 0.0, spill = 0.0, tag = ["", ""], tc = UI.CREAM}

func _play() -> void:
	phase = "intro"
	glass = 0
	for s in S: s.merge({sum = 0.0, long = 0.0}, true)
	await _fresh()
	await countdown("Stop at the ring")
	stands(1, _many(), "Glass")
	Dress.say(top, "Stop at the ring")

func _many() -> int: return int(tu("glasses"))

func _fresh() -> void:
	tags = false
	await deal()
	target = randf_range(.4, .88)
	clock = 0
	for s in S:
		s.merge({fill = 0.0, held = 0.0, on = false, lock = false, spill = 0.0, delay = randf_range(.3, 1.4), aim = target + randfn(0, [.13, .075, .035][G.opt.bots])}, true)
		s.aim = clampf(s.aim, .2, 1.04)
		s.g.mood = "idle"
		s.burst.visible = false
		s.pud.visible = false
	foc = 0
	zoom = 0

func _process(dt: float) -> void:
	super(dt)
	if phase == "play":
		clock += dt
		for s in S:
			if s.lock: continue
			if not N.drives(s.p):
				if s.on:
					s.held += dt
					s.fill = minf(.999, s.fill + dt * tu("flow") * (.2 + .17 * tu("rush") * s.held))
				continue
			var want := false
			if s.p.human: want = G.held(s.p)
			else: want = clock > s.delay and s.fill < s.aim
			if want and not s.on:
				s.on = true
				s.g.pop(-3)
				if N.wired: N.req("on", [s.p.slot])
			if s.on and not want: _stop(s)
			if s.on:
				s.held += dt
				s.fill += dt * tu("flow") * (.2 + .17 * tu("rush") * s.held)
				if s.fill >= 1:
					s.fill = 1.0
					s.spill = .01
					G.sfx("splash")
					_stop(s)
		if clock > limit: for s in S: if not s.lock and N.drives(s.p): _stop(s)
		if S.all(func(s): return s.lock):
			phase = "wait"
			_reveal()
	var any := false
	var most := 0.0
	for s in S:
		if s.on:
			any = true
			most = maxf(most, s.fill)
		_show(s, dt)
	G.pour_sound(any, .8 + most * .7)
	for i in 30:
		var lit := clock < limit * (1 - i / 30.0) if phase == "play" else int(clock * 0 + Time.get_ticks_msec() / 260) % 2 == i % 2 if phase in ["done", "press"] else true
		top.bulbs[i].material_override = Kit.flat("fff3b0" if lit else "5c1830")
	var k := minf(1, dt * 4)
	cam.position.x = lerpf(cam.position.x, foc * .1, k)
	view = view.lerp(Vector2(23.9, 13.4) * (1 - zoom), k)
	frame()

func _show(s: Dictionary, dt: float) -> void:
	var v: float = s.fill
	s.liq.visible = v > .01
	s.liq.scale = Vector3.ONE * maxf(v, .01)
	var y := .16 + K * (1.03 + 1.3 * v)
	s.flow.visible = s.on
	s.flow.position.y = (5.75 + y) / 2
	s.flow.scale = Vector3(1 + sin(clock * 40) * .06, 5.75 - y, 1)
	s.fx.position.y = y
	s.fx.emitting = s.on
	s.tap.scale = Vector3(1.05, .95, 1.05) if s.on else s.tap.scale.lerp(Vector3.ONE, minf(1, dt * 10))
	s.mark.position.y = .16 + K * (1.03 + 1.3 * target)
	s.mark.scale = Vector3.ONE * (K * .86 * target + .16)
	s.mark.visible = phase != "intro" and not (glass >= _many() - 1 and phase == "play" and clock > tu("hide"))
	if s.spill > 0:
		s.spill = minf(1, s.spill + dt * 1.5)
		s.pud.visible = true
		s.pud.scale = Vector3(2.15 * s.spill, 1, 1.35 * s.spill)
	s.g.pouring = s.on
	s.g.fill = v
	s.g.alert = 1.0 if phase in ["count", "play", "wait"] else 0.0
	if s.burst.visible: s.burst.rotation.z += dt * .25

func _stop(s: Dictionary) -> void:
	s.on = false
	s.lock = true
	s.g.pop(4)
	if N.wired and N.drives(s.p): N.req("off", [s.p.slot, s.fill, s.held, s.spill])
	if s.spill == 0: G.sfx("ding", .8 + s.fill * .4)

func on_ev(n: String, a: Array) -> void:
	var s: Dictionary = S[a[0]]
	if N.drives(s.p) or s.lock: return
	if n == "on": s.on = true
	else:
		s.merge({fill = a[1], held = a[2], spill = a[3]}, true)
		if s.spill > 0: G.sfx("splash")
		_stop(s)

func _miss(s: Dictionary) -> float: return SPILL if s.spill > 0 else absf(s.fill - target)

func _reveal() -> void:
	await wait(.5)
	for s in S:
		s.sum += minf(tu("spill"), _miss(s))
		s.score = roundi(s.sum * 100)
		s.card = "% off. Lowest wins"
		s.long += s.held
	var order := S.duplicate()
	# Two spills are ordered by who held on longest, so there is always one loser.
	order.sort_custom(func(a, b): return a.sum < b.sum if a.sum != b.sum else a.long < b.long)
	for s in S:
		var m := _miss(s)
		var off := int(round(m * 100))
		s.tag = ["Spilled!", "over the rim"] if m == SPILL else ["Perfect!" if off <= 1 else "So close" if off <= 5 else "Not bad" if off <= 12 else "Too short" if s.fill < target else "Too much", "right on it" if off == 0 else "%d%% off" % off]
		s.tc = Color("ff8d74") if m == SPILL else Color("ffc53d") if m < .055 else UI.CREAM
		if glass >= _many() - 1: s.tag[1] = "%d%% off in all" % roundi(s.sum * 100)
	tags = true
	if glass < _many() - 1:
		var best := S.duplicate()
		best.sort_custom(func(a, b): return _miss(a) < _miss(b))
		G.sfx("ding")
		best[0].g.pop(7)
		await wait(1.5)
		glass += 1
		phase = "intro"
		await _fresh()
		await N.meet("glass%d" % glass)
		phase = "play"
		G.sfx("go")
		stands(glass + 1, _many(), "Glass")
		Dress.say(top, "Stop at the ring" if glass < _many() - 1 else "Last glass. The ring hides!")
		return
	order[0].burst.visible = true
	order[0].burst.scale = Vector3.ONE * .1
	create_tween().tween_property(order[0].burst, "scale", Vector3.ONE, .5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	foc = order[0].x
	# long enough to read how everybody did before the card covers it
	G.sfx("ding")
	order[0].g.pop(7)
	await wait(3.0)
	finish(order)

func _paint() -> void:
	paint_cards()
	if tags: for s in S:
		var q := at(Vector3(s.x, 5.45, .9))
		UI.cut(ui, Rect2(q - Vector2(76, 36), Vector2(152, 72)), s.tc, s.p.slot)
		UI.text(ui, s.tag[0], q - Vector2(0, 10), 26, UI.INK)
		UI.text(ui, s.tag[1], q + Vector2(0, 18), 16, UI.INK, UI.body())
	paint_words()

## Level when the sign says the same for both.
func tied(a: Dictionary, b: Dictionary) -> bool: return roundi(a.sum * 100) == roundi(b.sum * 100)
