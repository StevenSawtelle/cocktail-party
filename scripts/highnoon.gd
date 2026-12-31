extends Parlor
## High Noon. Two against two, everybody at once. Nothing happens for a while, and then the sign says Draw. Pop your cork
## as fast as you can. Both times on a side are added up and the quickest pair wins the round. Pop early and it costs you.
const FALSE := 1.0        ## what popping too soon counts as
const SLOW := 1.4         ## and not popping at all
const AT := [[Vector2(-3.9, 2.7), Vector2(-7.4, -.3)], [Vector2(3.9, 2.7), Vector2(7.4, -.3)]]
var rnd := 0
var state := "rest"       ## rest, wait, drawn
var strike := 0.0         ## when it says Draw, on everybody's clock
var rec := {}             ## host: seat to seconds
var out := []             ## the referee's answer: seconds for each seat
var fired := {}           ## seats on this computer that have popped
var plan := {}            ## a bot's own idea of when to pop
var town := {}
var jug := {}             ## seat to bottle
var aimed := {}           ## seat to 0 upright, 1 pointed across the street
var shown := {}           ## seat to the time over their head
var wins := [0, 0]
var need := 5
var said_t := -9.0
var bell_t := -9.0

func _ready() -> void:
	close_up(20.4, 12.0, Vector3(0, 1.75, .6))
	_begin()

func _play() -> void:
	await deal()
	level()
	await draw_sides()
	town = Rooms.street(W, cam)
	need = int(tu("wins"))
	wins = [0, 0]
	rnd = 0
	state = "rest"
	shown = {}
	jug = {}
	for k in 2:
		var l := on_side(k)
		for i in l.size():
			var s: Dictionary = l[i]
			put(s, AT[k][i].x, AT[k][i].y)
			s.merge({score = 0, card = "", still = true, big = 1.55 if i == 0 else 1.4, dx = 1.0 if k == 0 else -1.0, dz = .45, sip_ = 0.0, hot = false, quick_ = 0.0}, true)
			s.g.mood = "idle"
			s.g.rotation = Vector3.ZERO
			var n := Kit.grp(W)
			Props.bottle(n, Vector3(0, -.5, 0), [8, 6][k], .5)
			Kit.bake(n)
			jug[s.p.slot] = n
			aimed[s.p.slot] = 0.0
	_tally()
	await versus([TEAMS[0][0], TEAMS[1][0]], ["Quickest pair wins", "Quickest pair wins"])
	await countdown("Wait for the bell")
	live = true
	while wins.max() < need: await _draw_()
	live = false
	finish_sides(0 if wins[0] > wins[1] else 1)

func _tally() -> void: for k in 2: tally[k] = "%d of %d" % [wins[k], need]

func _draw_() -> void:
	rnd += 1
	rec = {}
	out = []
	fired = {}
	plan = {}
	shown = {}
	for i in S.size():
		aimed[i] = 0.0
		S[i].g.mood = "idle"
	Dress.say(top, "Last draw" if wins[0] == need - 1 and wins[1] == need - 1 else "Steady...")
	var secs: float = await N.agree("noon", randf_range(tu("least"), tu("most")))
	strike = await N.meet("draw") + secs
	state = "wait"
	for s in bots(): plan[s.p.slot] = strike + (skill01(.5, .26) + randf_range(-.06, .16) if randf() > .05 else -randf_range(.1, .8))
	while out.is_empty():
		await get_tree().process_frame
		var c := N.clock()
		if state == "wait" and c >= strike:
			state = "drawn"
			said_t = now
			bell_t = now
			Dress.say(top, "Draw!")
			kick(.08)
			G.sfx("go", 1.15)
		for i in plan.keys():
			if c < plan[i]: continue
			plan.erase(i)
			_pull(i)
		if N.boss and (rec.size() == S.size() or c > strike + SLOW + (.35 if N.wired else 0.0)) and out.is_empty():
			N.tell("pop", [rnd, range(S.size()).map(func(i): return rec.get(i, SLOW))])
	state = "rest"
	await wait(.45)
	await _pay_off()

func _pull(i: int) -> void:
	if fired.has(i) or state == "rest": return
	fired[i] = true
	N.req("pull", [rnd, i, snappedf(N.clock() - strike, .001)])

func _process(dt: float) -> void:
	super(dt)
	if state != "rest" and not G.auto and not swept() and phase == "play":
		for s in locals(): if tapped(s): _pull(s.p.slot)
	if town.has("bell") and is_instance_valid(town.bell):
		var u := now - bell_t
		town.bell.rotation.z = sin(u * 17) * .5 * exp(-u * 1.6) if u >= 0 and u < 4 else 0.0
	for i in jug:
		if not is_instance_valid(jug[i]): continue
		var s: Dictionary = S[i]
		var d := 1.0 if side_of(s) == 0 else -1.0
		var shake_: float = sin(now * 34 + i * 2) * .1 if state == "wait" and not shown.has(i) else 0.0
		var a: float = aimed[i]
		jug[i].position = spot(s) + Vector3(d * lerpf(1.15, 1.45, a), 1.25 + shake_ + s.g.hop, .45)
		jug[i].rotation.z = -d * a * PI / 2

func allow(n: String, a: Array) -> bool:
	if n == "pull":
		if a[0] != rnd or not out.is_empty() or rec.has(int(a[1])): return false
		rec[int(a[1])] = FALSE if a[2] < .04 else minf(a[2], SLOW)
		N.tell("shot", [rnd, int(a[1]), rec[int(a[1])], a[2] < .04])
		return false
	return super(n, a)

func on_ev(n: String, a: Array) -> void:
	super(n, a)
	if a.is_empty() or a[0] is not int or a[0] != rnd: return
	if n == "pop" and out.is_empty(): out = a[1]
	elif n == "shot": _shot(S[a[1]], a[2], a[3])

## Whoever stands across from them.
func _across(s: Dictionary) -> Dictionary: return on_side(1 - side_of(s))[on_side(side_of(s)).find(s)]

func _shot(s: Dictionary, t: float, early: bool) -> void:
	var i: int = s.p.slot
	shown[i] = "Too soon!" if early else "%.2f" % t
	s.quick_ = s.get("quick_", 0.0) + t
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
	var o := _across(s)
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
	var sum := [0.0, 0.0]
	for i in S.size(): sum[side_of(S[i])] += out[i]
	for i in S.size(): if not shown.has(i):
		shown[i] = "Asleep"
		S[i].quick_ = S[i].get("quick_", 0.0) + SLOW
	var w := 0 if sum[0] < sum[1] or sum[0] == sum[1] and rnd % 2 == 0 else 1
	wins[w] += 1
	_tally()
	var best: int = out.find(out.min())
	S[best].score += 1
	Dress.say(top, "%s, by %.2f" % [TEAMS[w][0], absf(sum[0] - sum[1])])
	G.sfx("splash")
	kick(.16)
	for s in on_side(1 - w):
		Fx.burst(W, spot(s) + Vector3(0, 1.3, .2), ["fff6da", "ffb81c", "ffffff"], 18, 6.0, .17, .05)
		s.g.pop(-10)
		s.g.mood = "sad"
		if s in locals(): G.buzz(s.p)
	for s in on_side(w):
		s.g.mood = "happy"
		s.g.pop(9)
	pop("Fastest!", S[best].x, S[best].z, Color("ffd84a"), 2.2)
	G.sfx("ding", 1 + wins[w] * .07)
	await wait(2.0)

func extra() -> void:
	if phase != "play": return
	for s in locals(): arrow(s, G.colour(s.p))
	for s in S: if shown.has(s.p.slot): tag(s, shown[s.p.slot], Color("ff8d74") if shown[s.p.slot] in ["Too soon!", "Asleep"] else UI.CREAM, 2.3)
	var u := now - said_t
	if u < 0 or u > .7: return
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
	UI.big(ui, "Draw!", c, maxi(8, int(96 * k)))
