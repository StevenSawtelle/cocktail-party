extends Duel
## High Noon. Two of you, face to face, and nothing happens for a while. Then the sign says Draw: pop your cork first. It
## says other things too, and anybody who falls for one of those is soaked for it. First to five.
const SLOW := 1.4         ## not popping at all
const FALSE := 9.0        ## popping when it did not say Draw
const TRICKS := ["Drums!", "Drapes!", "Drinks!", "Drizzle!", "Drawers!", "Dragons!", "Dream!"]
var rnd := 0
var state := "rest"       ## rest, wait, drawn
var strike := 0.0         ## when it says Draw, on everybody's clock
var rec := {}             ## host: seat to seconds
var out := []             ## the referee's answer: seconds for each side
var fired := {}           ## seats on this computer that have popped
var plan := {}            ## a bot's own idea of when to pop
var town := {}
var jug := {}             ## seat to bottle
var aimed := {}           ## seat to 0 upright, 1 pointed across the street
var shown := {}           ## seat to the time over their head
var fakes := []           ## words that are not Draw: [when, which]
var word := ""            ## what the sign is shouting
var said_t := -9.0
var bell_t := -9.0

func _ready() -> void:
	spots = [Vector2(-4.6, 2.0), Vector2(4.6, 2.0), Vector2(-8.6, -.9), Vector2(8.6, -.9)]
	opener = "Wait for the word"
	job = "First to %d"
	jeer_line = "Shout something. Anything"
	need = 5
	big_ = 1.75
	close_up(19.6, 11.6, Vector3(0, 1.75, .6))
	_begin()

func room_() -> void: town = Rooms.street(W, cam)

func reset_() -> void:
	rnd = 0
	state = "rest"
	shown = {}
	for i in jug: if is_instance_valid(jug[i]): jug[i].queue_free()
	jug = {}
	aimed = {}
	for k in 2:
		var n := Kit.grp(W)
		Props.bottle(n, Vector3(0, -.5, 0), [8, 6][k], .56)
		Kit.bake(n)
		jug[two[k].p.slot] = n
		aimed[two[k].p.slot] = 0.0

func bout() -> int:
	while pips.max() < need: await _draw_()
	return 0 if pips[0] > pips[1] else 1

func _draw_() -> void:
	rnd += 1
	rec = {}
	out = []
	fired = {}
	plan = {}
	shown = {}
	for s in two:
		aimed[s.p.slot] = 0.0
		s.g.mood = "idle"
	Dress.say(top, "Last draw" if pips[0] == need - 1 and pips[1] == need - 1 else "Steady...")
	# how long, and what else it shouts on the way there
	var secs := randf_range(tu("least"), tu("most"))
	var l := []
	var u := randf_range(.9, 1.8)
	while u < secs - .75 and l.size() < 3 and rnd > 1 and randf() < .6 * tu("tricks"):
		l.append([u, randi() % TRICKS.size()])
		u += randf_range(.95, 1.9)
	var d: Array = await N.agree("noon", [secs, l])
	var go_: float = await N.meet("draw")
	strike = go_ + d[0]
	fakes = d[1].map(func(q): return [go_ + q[0], TRICKS[q[1]]])
	state = "wait"
	for s in bots(): if s in two:
		var i: int = s.p.slot
		plan[i] = strike + skill01(.5, .27) + randf_range(-.06, .16)
		# now and then a bot falls for one too
		for q in fakes: if randf() < skill01(.16, .05): plan[i] = q[0] + skill01(.5, .3)
	while out.is_empty():
		await get_tree().process_frame
		var c := N.clock()
		if state == "wait" and fakes and c >= fakes[0][0]: _shout(fakes.pop_front()[1])
		if state == "wait" and c >= strike:
			state = "drawn"
			_shout("Draw!")
			kick(.08)
		for i in plan.keys():
			if c < plan[i]: continue
			plan.erase(i)
			_pull(i)
		if N.boss and out.is_empty():
			var a: float = rec.get(two[0].p.slot, SLOW)
			var b: float = rec.get(two[1].p.slot, SLOW)
			# somebody jumping the gun settles it there and then
			if rec.size() == 2 or maxf(a, b) == FALSE or c > strike + SLOW + (.35 if N.wired else 0.0): N.tell("pop", [rnd, [a, b]])
	state = "rest"
	await wait(.4)
	await _pay_off()

func _shout(s: String) -> void:
	word = s
	said_t = now
	Dress.say(top, s)
	G.sfx("go", 1.15)
	bell_t = now

func _pull(i: int) -> void:
	if fired.has(i) or state == "rest": return
	fired[i] = true
	N.req("pull", [rnd, i, snappedf(N.clock() - strike, .001)])

func _process(dt: float) -> void:
	super(dt)
	if state != "rest" and not G.auto and not swept() and phase == "play":
		for s in locals(): if s in two and tapped(s): _pull(s.p.slot)
	if town.has("bell") and is_instance_valid(town.bell):
		var u := now - bell_t
		town.bell.rotation.z = sin(u * 17) * .5 * exp(-u * 1.6) if u >= 0 and u < 4 else 0.0
	for i in jug:
		if not is_instance_valid(jug[i]): continue
		var s: Dictionary = S[i]
		var d := 1.0 if side_of(s) == 0 else -1.0
		if two.size() < 2: continue
		var shake_: float = sin(now * 34 + i * 2) * .1 if state == "wait" and not shown.has(i) else 0.0
		var a: float = aimed[i]
		jug[i].position = spot(s) + Vector3(d * lerpf(1.3, 1.6, a), 1.4 + shake_ + s.g.hop, .45)
		jug[i].rotation.z = -d * a * PI / 2

func allow(n: String, a: Array) -> bool:
	if n == "pull":
		if a[0] != rnd or not out.is_empty() or rec.has(int(a[1])) or in_two(a[1]) < 0: return false
		rec[int(a[1])] = FALSE if a[2] < .04 else minf(a[2], SLOW)
		N.tell("shot", [rnd, int(a[1]), rec[int(a[1])], a[2] < .04])
		return false
	return super(n, a)

func in_two(slot: int) -> int: return two.find(S[slot])

func on_ev(n: String, a: Array) -> void:
	super(n, a)
	if a.is_empty() or a[0] is not int or a[0] != rnd: return
	if n == "pop" and out.is_empty(): out = a[1]
	elif n == "shot": _shot(S[a[1]], a[2], a[3])

func _shot(s: Dictionary, t: float, early: bool) -> void:
	var i: int = s.p.slot
	shown[i] = "Too soon!" if early else "%.2f" % t
	G.sfx("pop", 1.0 + randf_range(-.08, .08))
	if early:
		# all over themselves
		var p: Vector3 = jug[i].position + Vector3(0, .9, 0)
		Fx.burst(W, p, ["fff6da", "ffb81c", "ffffff"], 20, 6.5, .18, .05)
		G.sfx("fizz")
		s.g.pop(-9)
		s.g.mood = "sad"
		G.buzz(s.p)
		return
	aimed[i] = 1.0
	s.g.pop(7)
	await get_tree().process_frame
	var o: Dictionary = two[1 - side_of(s)]
	var from: Vector3 = jug[i].position + Vector3((1.0 if side_of(s) == 0 else -1.0) * .95, .1, 0)
	var to: Vector3 = spot(o) + Vector3(0, 1.2, .2)
	for k in 16:
		var b := Kit.add(W, Kit.ball(), Kit.flat(["fff6da", "ffb81c", "ffd84a", "ffffff"][k % 4]), from, randf_range(.12, .22), {line = .002})
		b.visible = false
		var e := to + Vector3(randf_range(-.3, .3), randf_range(-.4, .4), randf_range(-.2, .2))
		var tw := b.create_tween()
		tw.tween_interval(k * .012)
		tw.tween_callback(func(): b.visible = true)
		tw.tween_method(func(u: float): b.position = from.lerp(e, u) + Vector3(0, sin(u * PI) * .5, 0), 0.0, 1.0, .26)
		tw.tween_callback(b.queue_free)

func _pay_off() -> void:
	for i in 2: if not shown.has(two[i].p.slot) and out[i] == SLOW and out[1 - i] != FALSE: shown[two[i].p.slot] = "Asleep"
	var w := 0 if out[0] < out[1] or out[0] == out[1] and rnd % 2 == 0 else 1
	var gap_: float = out[1 - w] - out[w]
	point(w)
	Dress.say(top, "%s draws first, by %.2f" % [two[w].p.name, gap_] if out[1 - w] < SLOW else "%s takes it" % two[w].p.name)
	G.sfx("splash")
	kick(.16)
	var s: Dictionary = two[1 - w]
	Fx.burst(W, spot(s) + Vector3(0, 1.5, .2), ["fff6da", "ffb81c", "ffffff"], 20, 6.5, .18, .05)
	s.g.pop(-10)
	s.g.mood = "sad"
	if s in locals(): G.buzz(s.p)
	two[w].g.mood = "happy"
	two[w].g.pop(9)
	G.sfx("ding", 1 + pips[w] * .07)
	await wait(1.7)

# somebody watching can shout as well
func may_jeer() -> bool: return state == "wait" and now - said_t > .8
func heckle(by: Dictionary, _side: int) -> void:
	_shout(TRICKS[(rnd * 3 + by.p.slot) % TRICKS.size()])

func extra() -> void:
	super()
	if phase != "play": return
	for s in two: if shown.has(s.p.slot): tag(s, shown[s.p.slot], Color("ff8d74") if shown[s.p.slot] in ["Too soon!", "Asleep"] else UI.CREAM, 2.75)
	var u := now - said_t
	if u < 0 or u > (.7 if word == "Draw!" else .55): return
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
	ui.draw_colored_polygon(q, Color("f03a22"))    # the same red for a trick, or it would not be one
	UI.big(ui, word, c, maxi(8, int(UI.fit(word, 96, 430) * k)))
