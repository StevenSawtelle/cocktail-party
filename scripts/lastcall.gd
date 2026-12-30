extends Mini
## Last Call. One tap, a short time, and glasses that never stop coming.
## Clean pours score a point, mistakes lose one. Some rings fade before the glass gets to you, and some will not sit still.
var TIME: float:
	get: return tu("time")
const GAP := 3.6
var NEAR: float: ## a perfect stop
	get: return .055 * tu("near")
var OK: float: ## still a clean pour
	get: return .115 * tu("ok")

var clock := 0.0
var dice := RandomNumberGenerator.new()   ## everyone is dealt the same glasses
var line := []          ## glasses, next one first
var gone := []          ## finished glasses sliding away
var slide := 0.0        ## 1 to 0 while the next glass arrives
var on := false
var ready_ := false
var tap: Node3D
var flow: MeshInstance3D
var fx: CPUParticles3D
var pops := []
var streak := 0
var tap_y := 5.35
var bag := []            ## what kind of ring comes next
var dealt := 0           ## how many glasses have come down the line
var fresh := true       ## the key must be released between glasses

func _ready() -> void:
	view = Vector2(17.2, 9.7)
	aim = Vector3(0, 3.05, .9)
	stage(true, "night")
	set_meta("pausable", true)
	top = Dress.canopy(self, 6.75)
	top.node.scale = Vector3.ONE * .74
	tap = Kit.grp(self, 0, tap_y, .9)
	Kit.add(tap, Kit.cyl(.1, .1, 2.4, 12), "brass", Vector3(0, 1.3, 0))
	Kit.add(tap, Kit.ball(), "tomato", Vector3(0, .05, 0), Vector3(.62, .5, .62))
	Kit.add(tap, Kit.ring(.64, .09), "cream", Vector3(0, .05, 0))
	Kit.add(tap, Kit.lathe([[0, -1.1], [.17, -1.1], [.14, -.95], [.18, -.75], [.36, -.35], [.42, -.25], [0, -.25]]), "cream")
	Kit.bake(tap)
	flow = Kit.add(self, Kit.cyl(.09, .075, 1, 16), Kit.flat("d3ec4f"), Vector3(0, 3, .9), 1.0, {line = .0012})
	fx = CPUParticles3D.new()
	fx.mesh = Kit.ball()
	fx.emitting = false
	fx.amount = 12
	fx.lifetime = .5
	fx.direction = Vector3.UP
	fx.spread = 40
	fx.initial_velocity_min = 2
	fx.initial_velocity_max = 4
	fx.gravity = Vector3(0, -12, 0)
	fx.scale_amount_min = .03
	fx.scale_amount_max = .08
	add_child(fx)
	var r := 0
	for p in G.players:
		var s := {p = p, score = 0, clean = 0, bad = 0, card = "", next = 0.0}
		if p.human:
			me = s
			s.g = Garnish.make(self, p.ch, Vector3(-6.3, 0, -1.2), 1.25)
		else:
			s.g = Garnish.make(self, p.ch, Vector3(3.4 + r * 2.15, 0, -2.0), .82)
			r += 1
		S.append(s)
	ui.draw.connect(_paint)
	_begin()

func _play() -> void:
	await deal()
	dice.seed = randi()
	clock = 0
	streak = 0
	dealt = 0
	bag.clear()
	for g in line + gone: g.queue_free()
	line.clear()
	gone.clear()
	for s in S:
		s.merge({score = 0, extra = 0, clean = 0, bad = 0, next = randf_range(1.6, 3)}, true)
		s.g.mood = "idle"
		_card(s)
	for i in 4: _add()
	slide = 0
	ready_ = true
	await countdown("Pour to each ring")

func _add() -> void:
	var hard := clock / TIME
	var g := Glass.make(self, dice.randi_range(0, 3), Vector3(20, 0, .9), 1.34)
	var d: Array = Garnish.CAST[dice.randi() % Garnish.CAST.size()].drink
	g.set_drink(d)
	g.set_meta("d", d)
	dealt += 1
	g.set_meta("gold", dealt % int(tu("gold")) == 0)
	var start := dice.randf_range(.1, .42) if dice.randf() < .3 + .3 * hard else 0.0
	g.set_goal(dice.randf_range(maxf(start + .22, .36), .92))
	g.fill(start)
	# a few plain ones to warm up, then a mix: 0 plain, 1 fades, 2 moves
	var k := 0
	if dealt > int(tu("warm")):
		if bag.is_empty():
			bag = [1, 1, 1, 0, 2]
			if hard > .5: bag = [1, 1, 1, 1, 2]
			for i in range(bag.size() - 1, 0, -1):
				var j := dice.randi_range(0, i)
				var t: int = bag[i]
				bag[i] = bag[j]
				bag[j] = t
		k = bag.pop_back()
	if k == 2: g.goal = clampf(g.goal, maxf(start + .34, .5), .74)
	g.set_meta("kind", k)
	g.set_meta("mid", g.goal)
	g.set_meta("wide", g.ring.position.y)
	line.append(g)

func _card(s: Dictionary) -> void:
	s.score = s.clean - s.bad + s.extra
	s.card = "%d poured, %d missed" % [s.clean, s.bad]

func _process(dt: float) -> void:
	super(dt)
	if line.is_empty(): return
	if phase == "play":
		clock += dt
		_mine(dt)
		_rivals()
		var left := maxf(0, TIME - clock)
		Dress.say(top, "Last call!" if left <= 10 else "")
		drain(left, TIME)
		if clock >= TIME:
			on = false
			_end()
	for i in 30:
		var lit := clock < TIME * (1 - i / 30.0) if phase in ["play", "done"] else true
		top.bulbs[i].material_override = Kit.flat("fff3b0" if lit else "5c1830")
	slide = maxf(0, slide - dt / tu("slide"))
	var e := slide * slide * GAP
	for i in line.size(): line[i].position.x = i * GAP + e
	for i in gone.size(): gone[i].position.x = lerpf(gone[i].position.x, -(gone.size() - i) * GAP, minf(1, dt * 11))
	_rings(dt)
	while gone.size() > 3: gone.pop_front().queue_free()
	var g: Glass = line[0]
	var y := g.at_y(g.level) * 1.34
	flow.visible = on
	flow.position.y = (tap_y - 1.1 + y) / 2
	flow.scale = Vector3(1 + sin(clock * 40) * .06, tap_y - 1.1 - y, 1)
	fx.emitting = on
	fx.position = Vector3(0, y, 1)
	tap.scale = Vector3(1.05, .95, 1.05) if on else tap.scale.lerp(Vector3.ONE, minf(1, dt * 10))
	G.pour_sound(on, .8 + g.level * .7)
	me.g.pouring = on
	me.g.alert = 1.0 if phase in ["count", "play"] else 0.0
	for p in pops: p.t += dt
	pops = pops.filter(func(p): return p.t < .9)

## Rings that fade do it while the glass slides up to the tap. They come back once you have poured.
func _rings(dt: float) -> void:
	for i in line.size():
		var g: Glass = line[i]
		var k: int = g.get_meta("kind")
		if k == 1:
			var want := 0.0 if i == 0 and slide < .5 and phase == "play" else 1.0
			g.ring.scale = g.ring.scale.lerp(Vector3.ONE * maxf(want, .01), minf(1, dt * (16 if want < .5 else 9)))
			g.ring.visible = g.ring.scale.x > .06
		elif k == 2:
			g.goal = g.get_meta("mid") + sin(clock * 2.3 + g.get_meta("mid") * 20) * .15
			var y := g.at_y(g.goal)
			g.ring.position.y = y
			g.ring.scale = Vector3.ONE * (g.rad(y) + .06) / (g.rad(g.get_meta("wide")) + .06)
	for g in gone:
		if g.get_meta("kind") != 1: continue
		g.ring.visible = true
		g.ring.scale = g.ring.scale.lerp(Vector3.ONE, minf(1, dt * 14))

func _mine(dt: float) -> void:
	var held := G.held(me.p)
	if not held: fresh = true
	if slide > .15: return
	var g: Glass = line[0]
	if held and fresh and not on:
		on = true
		flow.material_override = Kit.flat(g.get_meta("d")[0])
		fx.material_override = flow.material_override
	if on:
		g.fill(g.level + dt * tu("flow") * (.52 + .26 * tu("ramp") * clock / TIME))
		if g.level >= 1.0 or not held: _judge(g)

func _judge(g: Glass) -> void:
	on = false
	fresh = false
	var off := g.level - g.goal
	var k: int = g.get_meta("kind")
	# from memory you get a little more room, and a bonus
	var slack := 1.3 if k == 1 else 1.1 if k == 2 else 1.0
	var good := absf(off) <= OK * slack and g.level < 1
	if good:
		me.clean += 1
		streak += 1
		var perfect := absf(off) <= NEAR
		if g.get_meta("gold"):
			me.extra += int(tu("goldx"))
			G.sfx("coin")
		G.sfx("ding", 1.0 + minf(streak, 10) * .05)
		if k: me.extra += 1
		_say("Golden! +%d" % (4 if k else 3) if g.get_meta("gold") else "From memory! +2" if k == 1 else "Got it! +2" if k == 2 else "Perfect" if perfect else "Good", Color("ffc53d") if perfect else UI.CREAM)
		me.g.pop(5)
	else:
		me.bad += 1
		streak = 0
		G.sfx("splash" if g.level >= 1 else "lose")
		_say("Spilled!" if g.level >= 1 else "Too much" if off > 0 else "Too short", Color("ff8d74"))
		me.g.pop(-4)
	_card(me)
	if N.wired: N.req("pour", [me.p.slot, me.clean, me.bad, me.extra])
	gone.append(line.pop_front())
	_add()
	slide = 1.0

func _say(s: String, c: Color) -> void: pops.append({s = s, c = c, t = 0.0})

func _rivals() -> void:
	for s in S:
		s.g.pouring = false if s != me else s.g.pouring
		if s == me or not N.drives(s.p): continue
		s.g.pouring = s.next - clock < .8
		if clock < s.next: continue
		if randf() < [.3, .18, .08][G.opt.bots]: s.bad += 1
		else:
			s.clean += 1
			if randf() < .16: s.extra += int(tu("goldx"))
			if clock > 6 and randf() < .6: s.extra += 1
		s.next = clock + [3.4, 2.7, 2.15][G.opt.bots] * randf_range(.75, 1.3) * (1 - .15 * clock / TIME)
		s.g.pop(4)
		_card(s)
		if N.wired: N.req("pour", [s.p.slot, s.clean, s.bad, s.extra])

func on_ev(_n: String, a: Array) -> void:
	var s: Dictionary = S[a[0]]
	if N.drives(s.p): return
	s.clean = a[1]
	s.bad = a[2]
	s.extra = a[3]
	s.g.pop(4)
	_card(s)

func _end() -> void:
	phase = "wait"
	Dress.say(top, "Bar is closed!")
	G.sfx("go", .7)
	await wait(1.1)
	await N.meet("closed")
	var o := S.duplicate()
	o.sort_custom(func(a, b):
		if a.score != b.score: return a.score > b.score
		return a.bad < b.bad if a.bad != b.bad else a.p.slot < b.p.slot)
	finish(o)

func _paint() -> void:
	for g in line:
		if not g.get_meta("gold") or g.position.x > 9: continue
		var c := at(g.position + Vector3(0, 4.0, 0))
		var star := PackedVector2Array()
		for i in 20: star.append(c + Vector2.from_angle(i * TAU / 20 + clock * .6) * (36 if i % 2 else 28))
		ui.draw_colored_polygon(star, UI.INK)
		ui.draw_circle(c, 25, Color("ffc53d"))
		UI.text(ui, "x3", c, 26, UI.INK)
	# a word of warning over the ones to watch
	if phase in ["count", "play"]:
		for i in range(line.size() - 1, -1, -1):
			var g: Glass = line[i]
			var k: int = g.get_meta("kind")
			if k == 0 or g.position.x > 9 or g.get_meta("gold"): continue
			if i == 0 and k == 1 and slide < .4: continue
			var c := at(g.position + Vector3(0, 3.95, 0))
			var s := "Remember" if k == 1 else "Moving"
			UI.cut(ui, Rect2(c - Vector2(56, 17), Vector2(112, 34)), Color("9ff0c8") if k == 1 else Color("ff9fc0"), i, 3)
			UI.text(ui, s, c, 18, UI.INK, UI.body())
	for p in pops:
		UI.big(ui, p.s, at(Vector3(-2.3, 4.3 + minf(p.t * 3, 1) * .7, .9)), int(58 * minf(1, .5 + p.t * 5)), p.c, Color("8f1030"))
	if streak >= 3 and phase == "play": UI.text(ui, "%d in a row" % streak, at(Vector3(-6.3, 4.6, -1.2)), 34, UI.CREAM)
	paint_cards()
	paint_words()
