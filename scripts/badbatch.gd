extends Parlor
## Bad Batch. Four waters. Everyone secretly swaps one for tequila, all at once, with an arrow for each glass, so nobody on
## the same screen can tell. Then drink one, or slide it to somebody and hope they fall for it.
const WAY := [0, 2, 3, 1]                  ## the arrow for each glass, left to right: left, up, down, right
const TURN := [PI, -PI / 2, PI / 2, 0.0]   ## and how it is drawn
var LIVES: int:
	get: return int(tu("lives"))
var TURNS: int:
	get: return int(tu("turns"))
const BEHIND := -2.7
var SPIKE_TIME: float:
	get: return tu("spike")
var shots := []          ## {x, n, gone}
var bad := {}            ## which ones are tequila
var outs := []
var picking_ := false      ## whose turn it is is choosing a glass
var click_ := -1

func _ready() -> void:
	shoves = false
	jumps = false
	scene(21.5, 12.4, 6.6, 17, Vector3(0, 1.25, 0))
	tags = false
	_begin()

func _play() -> void:
	await deal()
	level()
	shots.clear()
	outs.clear()
	turn_ = -1
	_room()
	for i in 4:
		put(S[i], (i - 1.5) * 4.7, BEHIND)
		S[i].merge({still = true, lives = LIVES, score = LIVES, card = "", sink = 0.0, woozy = 0.0, know = -1, nerve = 0, big = 1.35, dx = .1, dz = 1.0}, true)
		S[i].g.mood = "idle"
	var who := randi() % 4
	await countdown("Swap one. Then bluff")
	live = true
	var fresh := true
	var n := 0
	while _in().size() > 1 and n < TURNS:
		if fresh: await _batch()
		while S[who].lives <= 0: who = (who + 1) % 4
		var before := _in().size()
		await _turn(S[who])
		who = (who + 1) % 4
		n += 1
		fresh = await N.agree("fresh", bad.is_empty() or _left().size() < 2) or _in().size() < before
	live = false
	turn_ = -1
	var o := _in()
	o.sort_custom(func(a, b): return a.lives > b.lives if a.lives != b.lives else a.nerve > b.nerve)
	var l := outs.duplicate()
	l.reverse()
	finish(o + l)

func _in() -> Array: return S.filter(func(s): return s.lives > 0)
func _left() -> Array: return range(shots.size()).filter(func(i): return not shots[i].gone)

func _room() -> void:
	var g := Kit.grp(W)
	Places.still(Sets.vista(W, cam, 34, Sets.DUSK))
	# the counter hides their feet
	Kit.add(g, Kit.extrude(Kit.poly([[-14, -7], [14, -7], [14, -.4], [-14, -.4]]), .3), Kit.flat("ff6a13"), Vector3(0, 0, 2.5), 1.0, {line = .003})
	# a carved front: a panel for each of you, an agave in every one, and a brass rail along the bottom
	for i in 6:
		var x := (i - 2.5) * 3.3
		Kit.paper(g, Kit.rrect(2.9, 2.3, .22), "c8500c", Vector3(x, -1.95, 2.66))
		Kit.paper(g, Kit.rrect(2.72, 2.12, .18), "f07f2c", Vector3(x, -1.98, 2.67))
		Places.agave(g, Vector3(x, -2.55, 2.69), .78, "d9601c", "c8500c")
	Kit.paper(g, Sets.slab(-14, -.78, 14, -.62), "ffb81c", Vector3(0, 0, 2.67))
	Kit.paper(g, Sets.slab(-14, -3.5, 14, -3.32), "ffb81c", Vector3(0, 0, 2.68))
	Kit.add(g, Kit.extrude(Kit.rrect(28, 4.6, .2), .4), Kit.flat("c22a3e"), Vector3(0, -.2, .6), 1.0, {line = .003, rx = -PI / 2})
	Kit.bake(g)

func spot(s: Dictionary) -> Vector3: return Vector3(s.x, s.y - .55 - s.get("sink", 0.0), s.z)

func _pose(s: Dictionary, dt: float) -> void:
	super(s, dt)
	s.woozy = maxf(0, s.woozy - dt)
	s.g.dizzy = s.woozy > 0 or s.lives <= 0
	s.g.alert = 0.0
	s.shadow.visible = false

func _shot() -> Node3D: return Props.shot(W, "58bfe6", .5, .64, 1.3)

## Four fresh waters, and one secret each. Whoever is out still gets to swap one.
func _batch() -> void:
	turn_ = -1
	for q in shots: q.n.queue_free()
	shots.clear()
	bad.clear()
	for i in 4:
		var q := {x = (i - 1.5) * 3.3, n = _shot(), gone = false}
		q.n.position = Vector3(q.x, 0, 1.0)
		shots.append(q)
		var tw := create_tween()
		tw.tween_property(q.n, "position:y", 0.0, .3).from(7.0).set_delay(i * .05).set_ease(Tween.EASE_IN)
	for s in S: s.know = -1
	await wait(.5)
	G.sfx("step", 1.3)
	Dress.say(top, "Swap one for tequila")
	var a := await gather(tu("spike"), _bot_swap)
	for s in S:
		s.know = int(a[s.p.slot][0])
		bad[s.know] = true
	Dress.say(top, "All done")
	await wait(.8)

func heard(s: Dictionary) -> Variant:
	var w := way(s)
	return WAY.find(w) if w >= 0 else null
func unsaid(_s: Dictionary, _m) -> Variant: return randi() % 4
func _bot_swap(s: Dictionary) -> void:
	await wait(randf_range(.5, 1.6))
	say(s, randi() % 4)

func _unhandled_input(e: InputEvent) -> void:
	super(e)
	if not e is InputEventMouseButton or not e.pressed or e.button_index != MOUSE_BUTTON_LEFT or swept(): return
	for i in _left():
		if at(Vector3(shots[i].x, .6, 1.0)).distance_to(e.position) > 74: continue
		if open_:
			for s in locals(): if G.mouse(s.p): say(s, i)
		elif picking_ and G.mouse(asker().p): click_ = i

func _turn(s: Dictionary) -> void:
	turn_ = s.p.slot
	Dress.say(top, "Your turn. Pick a glass" if you(s) else "%s is choosing" % s.p.name)
	var a: Array = await N.decide(s.p, "pick", _bot_pick.bind(s) if G.auto else _my_pick, _bot_pick.bind(s))
	var q: Dictionary = shots[a[0]]
	var t: Dictionary = S[a[1]]
	var called := false
	if t != s:
		Dress.say(top, "%s slides you one" % s.p.name if you(t) else "%s slides one to %s" % [s.p.name, t.p.name])
		s.g.pop(6)
		await _slide(q, t)
		turn_ = t.p.slot
		called = await N.decide(t.p, "call", _bot_call.bind(t, a[0]) if G.auto else _my_call, _bot_call.bind(t, a[0]))
		pop("Back to you!" if called else "Cheers", t.x, BEHIND, Color("ffc53d"))
		t.g.pop(7)
		G.sfx("whoosh" if called else "pick", 1.2)
		await wait(.6)
		turn_ = s.p.slot
		if called: await _slide(q, s)
	var who: Dictionary = s if called or t == s else t
	var poison: bool = bad.has(int(a[0]))
	bad.erase(a[0])
	q.gone = true
	Dress.say(top, "Bottoms up" if you(who) else "%s drinks" % who.p.name)
	await _drink(q, who)
	if poison:
		who.woozy = 1.6
		pop("Tequila!", who.x, BEHIND, Color("ffb81c"))
		Fx.burst(W, Vector3(who.x, 1.6, BEHIND + .8), ["ffb81c", "ff8a1f", "ffe07a"], 16, 4.6, .15, .4)
		G.sfx("lose", .8)
		await _lose(who, "%s got the tequila" % who.p.name)
		if who != t or not called:
			if who != s: s.nerve += 1
		if called: t.nerve += 1
	else:
		pop("Just water", who.x, BEHIND, Color("9ff0c8"))
		G.sfx("ding")
		if called:
			await wait(.45)
			pop("Wrong call", t.x, BEHIND, Color("ff8d74"))
			await _lose(t, "%s called it wrong" % t.p.name)
		elif t == s and s.lives < int(tu("cap")):
			s.lives += 1
			_tell_card(s)
			Dress.say(top, "Brave. Win a life")
			await wait(.9)
		else: await wait(tu("read"))

func _tell_card(s: Dictionary) -> void:
	s.score = s.lives
	s.card = ["Under the bar", "Wobbly", "Sober", "Untouchable"][mini(3, s.lives)]

func _lose(s: Dictionary, why: String) -> void:
	s.lives -= 1
	_tell_card(s)
	Dress.say(top, why)
	s.g.pop(-9)
	if s.lives <= 0:
		outs.append(s)
		s.g.mood = "sad"
		await wait(.5)
		G.sfx("step", .5)
		var tw := create_tween()
		tw.tween_method(func(v): s.sink = v, 0.0, 2.1, .4).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_BACK)
	await wait(1.0)

func _slide(q: Dictionary, s: Dictionary) -> void:
	G.sfx("whoosh")
	var tw := create_tween()
	tw.tween_property(q.n, "position", Vector3(s.x, 0, -.7), .45).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	await tw.finished

func _drink(q: Dictionary, s: Dictionary) -> void:
	var tw := create_tween()
	tw.tween_property(q.n, "position", Vector3(s.x + .95, 1.0, BEHIND + .9), .3).set_ease(Tween.EASE_OUT)
	tw.tween_property(q.n, "rotation:z", 1.5, .25)
	await tw.finished
	G.sfx("splash", 1.6)
	# let them sweat
	await wait(.65)
	q.n.visible = false

func _names() -> Array:
	var l := _in()
	l.sort_custom(func(a, b): return a.x < b.x)
	return l

## One press picks the glass, with the arrow painted under it.
func _my_pick() -> Array:
	var s := asker()
	var l := _left()
	var i: int = l[0]
	picking_ = true
	click_ = -1
	var u := 0.0
	while u < tu("think"):
		await get_tree().process_frame
		if G._pause or swept(): continue
		u += get_process_delta_time()
		var w := way(s)
		if w >= 0 and WAY.find(w) in l or click_ >= 0:
			i = click_ if click_ >= 0 else WAY.find(w)
			break
	picking_ = false
	G.sfx("pick")
	turn_pick = i
	Dress.say(top, "Who gets it?")
	var inn := _names()
	var o := inn.map(func(q): return {at = at(Vector3(q.x, 3.75, BEHIND)), size = Vector2(196, 62), text = "Drink it" if q == s else "Give to %s" % q.p.name, sub = "Water wins a life" if q == s else ""})
	var r := await choose(o, posmod(inn.find(s) + 1, inn.size()), tu("think"))
	turn_pick = -1
	return [i, inn[r].p.slot]

func _my_call() -> bool:
	Dress.say(top, "Drink it, or send it back?")
	var c := Vector2(ui.size.x / 2, 178)
	return await choose([{at = c - Vector2(170, 0), size = Vector2(300, 84), text = "Drink it", sub = "Safe if it's water"}, {at = c + Vector2(170, 0), size = Vector2(300, 84), text = "Send it back", sub = "Safe if it's tequila"}]) == 1

var turn_pick := -1

func _bot_pick(s: Dictionary) -> Array:
	await wait(randf_range(.6, 1.1))
	var l := _left()
	var other := l.filter(func(i): return i != s.know)
	var foes := _in().filter(func(q): return q != s)
	var t: Dictionary = foes.pick_random()
	var r := randf()
	if s.know in l and (r < .45 or other.is_empty()): return [s.know, t.p.slot]
	if other.is_empty(): return [l[0], t.p.slot]
	if r > .85 and s.lives < int(tu("cap")): return [other.pick_random(), s.p.slot]
	return [other.pick_random(), t.p.slot]

func _bot_call(t: Dictionary, i: int) -> bool:
	await wait(randf_range(.6, 1.2))
	return t.know == i or randf() < tu("call")

func _process(dt: float) -> void:
	super(dt)
	for i in shots.size():
		var q: Dictionary = shots[i]
		if q.gone or not is_instance_valid(q.n): continue
		var lit: bool = i == turn_pick
		q.n.scale = q.n.scale.lerp(Vector3.ONE * (1.0 if lit else .78), minf(1, dt * 14))

## The arrow for each glass, painted on the front of the bar. They light up when somebody may press one.
func draw_on() -> void:
	if phase in ["done", "press"]: return
	var lit: bool = picking_ or open_ and locals().any(func(s): return not mine.has(s.p.slot))
	for i in shots.size():
		if shots[i].gone or not is_instance_valid(shots[i].n) or shots[i].n.position.z < .9: continue
		var c := at(Vector3(shots[i].x, 0, 1.0)) + Vector2(0, 44)
		var k := 1 + (.07 * sin(now * 6) if lit else 0.0)
		ui.draw_circle(c, 25 * k, UI.INK, true, -1, true)
		ui.draw_circle(c, 20 * k, Color("ffd84a") if lit else Color("e0a07a"), true, -1, true)
		ui.draw_set_transform(c, TURN[i], Vector2.ONE * k)
		ui.draw_colored_polygon(PackedVector2Array([Vector2(12, 0), Vector2(-1, -11), Vector2(-1, -4.5), Vector2(-11, -4.5), Vector2(-11, 4.5), Vector2(-1, 4.5), Vector2(-1, 11)]), UI.INK)
		ui.draw_set_transform(Vector2.ZERO)
	if open_: for s in S: if said.has(s.p.slot): tag(s, "Swapped", UI.CREAM, 2.3)
	# only when nobody else can see this screen does it remind you which one is yours
	if locals().size() == 1 and not open_:
		var s: Dictionary = locals()[0]
		var i: int = s.get("know", -1)
		if i >= 0 and i < shots.size() and not shots[i].gone and shots[i].n.position.z > .9:
			var p := at(Vector3(shots[i].x, 0, 1.0)) + Vector2(0, 86)
			UI.cut(ui, Rect2(p - Vector2(38, 14), Vector2(76, 28)), Color("f03a22"), 1, 3)
			UI.text(ui, "Yours", p, 18, UI.CREAM)

## Level only while both are still in it. The rest went out one at a time.
func tied(a: Dictionary, b: Dictionary) -> bool: return a.lives == b.lives and a.lives > 0
