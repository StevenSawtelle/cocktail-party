extends Duel
## High Noon. Two shaken bottles, one clock. When the sign says Draw, pop your cork first. Every other word is a trick,
## and popping on a trick covers you in your own beer. First to two.
const TRICKS := ["Drum!", "Drain!", "Drapes!", "Drip!", "Drool!", "Dream!", "Dry!", "Drag!"]
var rnd := 0
var state := "rest"       ## rest, wait, drawn
var strike := 0.0         ## when it says Draw, on everybody's clock
var rec := {}             ## host: side to how long they took
var out := []             ## the referee's answer: [who won, early, seconds]
var fakes := []           ## [when, word, shown]
var fired := {}           ## sides on this computer that have popped
var plan := {}            ## a bot's own idea of when to pop
var said_ := ""
var said_t := -9.0
var town := {}
var jug := []             ## their two bottles
var aimed := [0.0, 0.0]   ## 0 upright, 1 pointed at the other one
var hand := 0.0           ## the big hand, in minutes before twelve

func _ready() -> void:
	spots = [Vector2(-4.0, 2.1), Vector2(4.0, 2.1), Vector2(-8.6, -.9), Vector2(8.6, -.9)]
	opener = "Wait for it"
	jeer_line = ["Shout a trick word", "Make them pop too soon"]
	big_ = 1.75
	close_up(19, 11.2, Vector3(0, 1.7, .6))
	_begin()

func room_() -> void:
	town = Rooms.street(W, cam)
	jug = []

func reset_() -> void:
	need = 2
	state = "rest"
	hand = 9.0
	for q in jug: if is_instance_valid(q): q.queue_free()
	jug = []
	for i in 2:
		var n := Kit.grp(W)
		Props.bottle(n, Vector3(0, -.5, 0), [8, 6][i], .5)
		Kit.bake(n)
		jug.append(n)
	aimed = [0.0, 0.0]

func bout() -> int:
	while pips.max() < 2: await _draw_()
	return 0 if pips[0] > pips[1] else 1

func _draw_() -> void:
	rnd += 1
	rec = {}
	out = []
	fired = {}
	plan = {}
	fakes = []
	aimed = [0.0, 0.0]
	for s in two: s.g.mood = "idle"
	Dress.say(top, "Steady" if pips[0] + pips[1] < 2 else "Last draw")
	var secs := randf_range(tu("least"), tu("most"))
	var l := []
	var t_ := randf_range(.9, 1.5)
	while t_ < secs - .75:
		if randf() < tu("trick"): l.append([t_, randi() % TRICKS.size()])
		t_ += randf_range(.95, 1.6)
	var d: Array = await N.agree("noon", [secs, l])
	var at_: float = await N.meet("draw")
	strike = at_ + d[0]
	for q in d[1]: fakes.append([at_ + q[0], TRICKS[q[1]], false])
	hand = 9.0
	state = "wait"
	for i in 2:
		var s: Dictionary = two[i]
		if N.drives(s.p) and (not s.p.human or G.auto): plan[i] = strike + skill01(.52, .27) + randf_range(-.07, .14)
	while out.is_empty():
		await get_tree().process_frame
		var c := N.clock()
		if state == "wait":
			hand = lerpf(9.0, 1.0, clampf(1 - (strike - c) / d[0], 0, 1))
			for q in fakes: if not q[2] and c >= q[0]:
				q[2] = true
				_shout(q[1])
			if c >= strike:
				state = "drawn"
				hand = 0.0
				_shout("Draw!")
				G.sfx("go", 1.15)
		for i in plan.keys():
			if c < plan[i]: continue
			plan.erase(i)
			_pull(i)
		if N.boss and rec.size() and out.is_empty():
			var first: float = rec.values().min()
			if rec.size() == 2 or c > strike + first + (.35 if N.wired else .05):
				var w: int = rec.keys()[0] if rec.size() == 1 else 0 if rec[0] <= rec[1] else 1
				N.tell("pop", [rnd, w, false, rec[w]])
		if c > strike + 3.0 and N.boss and out.is_empty(): N.tell("pop", [rnd, -1, false, 0.0])
	state = "rest"
	await _pay_off()

## A word on the sign. The trick ones look just the same.
func _shout(w: String) -> void:
	said_ = w
	said_t = now
	kick(.06)
	if w != "Draw!":
		G.sfx("go", .95)
		# somebody always falls for it, now and then
		for i in plan.keys(): if randf() < skill01(.2, .05): plan[i] = N.clock() + randf_range(.25, .45)

func _pull(i: int) -> void:
	if fired.has(i) or state == "rest": return
	fired[i] = true
	N.req("pull", [rnd, i, snappedf(N.clock() - strike, .001)])

func _process(dt: float) -> void:
	super(dt)
	if state != "rest" and not G.auto and not swept() and fight:
		for s in locals(): if s in two and tapped(s): _pull(side_in(s))
	if town.has("hands") and is_instance_valid(town.hands[0]):
		town.hands[1].rotation.z = lerp_angle(town.hands[1].rotation.z, hand / 60.0 * TAU, minf(1, dt * 20))
		town.hands[0].rotation.z = hand / 720.0 * TAU
	for i in jug.size():
		if two.is_empty() or not is_instance_valid(jug[i]): continue
		var s: Dictionary = two[i]
		var d := 1.0 if i == 0 else -1.0
		var shake_ := sin(now * 34 + i) * .1 if state == "wait" else 0.0
		var a: float = aimed[i]
		jug[i].position = spot(s) + Vector3(d * lerpf(1.3, 1.6, a), 1.45 + shake_ + s.g.hop, .45)
		jug[i].rotation.z = -d * a * PI / 2

func may_jeer() -> bool: return state == "wait" and N.clock() < strike - .1
func heckle(_by: Dictionary, k: int) -> void: _shout(TRICKS[(k * 3 + rnd * 5 + match_) % TRICKS.size()])

func allow(n: String, a: Array) -> bool:
	if n == "pull":
		if a[0] != rnd or not out.is_empty() or rec.has(int(a[1])): return false
		if a[2] < 0: N.tell("pop", [rnd, 1 - int(a[1]), true, 0.0])
		else: rec[int(a[1])] = a[2]
		return false
	return super(n, a)

func on_ev(n: String, a: Array) -> void:
	super(n, a)
	if n == "pop" and a[0] == rnd and out.is_empty(): out = a.slice(1)

func _pay_off() -> void:
	if out[0] < 0:
		Dress.say(top, "Nobody? Again")
		await wait(.9)
		return
	var w: int = out[0]
	var a: Dictionary = two[w]
	var b: Dictionary = two[1 - w]
	var tip_ := func(i: int) -> Vector3: return jug[i].position + Vector3((1.0 if i == 0 else -1.0) * .95, .1, 0)
	G.sfx("pop")
	kick(.2)
	if out[1]:
		# all over themselves
		Dress.say(top, "Too soon!")
		var p: Vector3 = jug[1 - w].position + Vector3(0, .9, 0)
		for k in 3:
			Fx.burst(W, p, ["fff6da", "ffb81c", "ffffff"], 14, 7.5 - k, .18, .05)
			G.sfx("fizz", 1 + k * .1)
			await wait(.12)
		b.g.pop(-9)
		G.sfx("splash", 1.2)
	else:
		Dress.say(top, "%s, in %.2f" % [name_(a), out[2]])
		aimed[w] = 1.0
		await get_tree().process_frame
		var from: Vector3 = tip_.call(w)
		var to: Vector3 = spot(b) + Vector3(0, 1.3, .2)
		G.sfx("fizz")
		spray(from, to, ["fff6da", "ffb81c", "ffd84a", "ffffff"], 26, .28)
		await wait(.28)
		G.sfx("splash")
		Fx.burst(W, to, ["fff6da", "ffb81c", "ffffff"], 24, 7.0, .18, .05)
		b.g.pop(-11)
		b.stun = 1.0
		var x: float = b.x
		var tw := create_tween()
		tw.tween_method(func(u: float):
			b.x = x + signf(x) * sin(u * PI / 2) * .8
			b.g.rotation.z = -signf(x) * sin(u * PI) * .5, 0.0, 1.0, .45)
	a.g.mood = "happy"
	b.g.mood = "sad"
	pips[w] += 1
	G.sfx("ding", 1 + pips[w] * .1)
	for s in locals(): if s == b: G.buzz(s.p)
	await wait(1.5)
	var i := 1 - w
	b.x = spots[i].x
	b.g.rotation.z = 0
	aimed = [0.0, 0.0]

func draw_on() -> void:
	var u := now - said_t
	if u >= 0 and u < .62 and state != "rest" and said_ != "":
		var k := 1 + .5 * exp(-u * 16)
		var c := Vector2(ui.size.x / 2, ui.size.y * .5)
		var p := PackedVector2Array()
		var q := PackedVector2Array()
		for i in 32:
			var v := Vector2.from_angle(i * TAU / 32)
			var r := (1.0 if i % 2 else .8) * k
			p.append(c + v * Vector2(300, 128) * r)
			q.append(c + v * Vector2(286, 116) * r)
		ui.draw_colored_polygon(p, UI.INK)
		ui.draw_colored_polygon(q, Color("f03a22"))
		UI.big(ui, said_, c, maxi(8, int(96 * k)))
