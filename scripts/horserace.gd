extends Parlor
## Horse Race. The four aces run. Every card that turns over moves the ace of its suit one step. Once they have all passed
## a side card it turns over too, and sends its ace back one. Everybody has two pushes and a pull to spend when it hurts.
const X0 := -8.4
const LANES := [-3.1, -1.35, .4, 2.15]
const PAY := [4, 2, 1, 0]
var long := 8
var pos := [0, 0, 0, 0]
var horses := []
var riders := []           ## the little ones in the saddles
var deck := []
var sides := []
var side_n := []
var turned := 0
var shown: Node3D
var heap: Node3D
var used := 0
var picks := [-1, -1, -1, -1]
var ended := []
var racing := false

func _ready() -> void:
	shoves = false
	jumps = false
	scene(23.4, 13.2, 11.5, 17.5, Vector3(0, 1.5, .7))
	tags = false
	_begin()

func _play() -> void:
	await deal()
	level()
	long = int(tu("long"))
	horses.clear()
	side_n.clear()
	_room()
	for i in 4:
		put(S[i], (i - 1.5) * 4.6, 4.75)
		S[i].merge({score = 0, card = "", still = true, big = .95, dx = .2, dz = -.6, sip_ = 0.0, sel = 0, push = 0, pull = 0, cool = 0.0, hot = false}, true)
		S[i].g.mood = "idle"
	board = {}
	await countdown("Back the winner")
	var n := int(tu("races"))
	for k in n:
		stands(k + 1, n, "Race")
		await _race(k, n)
	Dress.say(top, "All bets are in!")
	await wait(.8)
	rank()

func _race(k: int, n: int) -> void:
	seed(await N.agree("race", randi()))
	live = false
	racing = false
	ended = []
	pos = [0, 0, 0, 0]
	picks = [-1, -1, -1, -1]
	turned = 0
	used = 0
	deck = range(52).filter(func(c): return Cards.rank(c) != 12)
	deck.shuffle()
	for q in side_n: if is_instance_valid(q): q.queue_free()
	side_n.clear()
	sides.clear()
	for i in long - 2:
		sides.append(deck.pop_back())
		var c := Cards.make(W, sides[i], Vector3(_x(i + 1), 1.0, -5.3), .62)
		c.rotation.y = PI
		side_n.append(c)
	for s in S:
		s.push = int(tu("push"))
		s.pull = int(tu("pull"))
		s.sel = (s.p.slot + k) % 4
	live = true
	Dress.say(top, "Pick your ace" if k == 0 else "Double points. Pick again" if k == n - 1 else "Pick again")
	var r := await gather(tu("think"), _bot_pick)
	picks = range(4).map(func(i): return int(r[i][0]) if r[i][0] != null else i)
	_mount()
	G.sfx("ding")
	await wait(.5)
	for w in ["Ready", "Steady"]:
		Dress.say(top, w)
		G.sfx("tick")
		await wait(.6)
	Dress.say(top, "They're off!")
	G.sfx("go")
	await N.meet("off")
	racing = true
	var next := now + .3
	while ended.is_empty():
		await get_tree().process_frame
		if not N.boss or now < next: continue
		if used >= deck.size(): N.tell("won", [pos.duplicate()])
		else: N.tell("card", [used])
		next = now + tu("pace") * lerpf(1.0, .72, minf(1, used / 24.0))
	racing = false
	# places, and level horses share one
	var order := range(4)
	order.sort_custom(func(a, b): return pos[a] > pos[b])
	var place_ := {}
	for i in 4: place_[order[i]] = place_[order[i - 1]] if i and pos[order[i]] == pos[order[i - 1]] else i
	Dress.say(top, "%s win!" % Cards.SUITS[order[0]].capitalize())
	G.sfx("win", 1.1)
	kick(.15)
	Fx.burst(W, horses[order[0]].position + Vector3(0, 2, 0), ["ffd84a", "fff0d0", "f03a22"], 22, 6, .15, 0)
	var x := 2 if k == n - 1 and n > 1 else 1
	for s in S:
		var got_: int = PAY[place_[picks[s.p.slot]]] * x
		s.score += got_
		s.g.mood = "happy" if place_[picks[s.p.slot]] == 0 else "idle"
		s.g.pop(8 if got_ else -6)
		pop("+%d" % got_ if got_ else "Nothing", s.x, s.z, G.loud(s.p) if got_ else Color("c9b0b0"), .2)
	await wait(2.2)
	for s in S: s.g.mood = "idle"
	if is_instance_valid(shown): shown.queue_free()
	for q in riders: if is_instance_valid(q): q.queue_free()
	riders.clear()
	for h in horses: create_tween().tween_property(h, "position:x", _x(0), .4)
	await wait(.4)

func _x(i: float) -> float: return X0 + i * (16.4 / (long + 1))

## Everybody climbs on the one they backed.
func _mount() -> void:
	for i in 4:
		var l := S.filter(func(s): return picks[s.p.slot] == i)
		for k in l.size():
			var o := Garnish.make(horses[i].get_child(0), l[k].p.ch, Vector3((k - (l.size() - 1) / 2.0) * .62 - .1, 1.52, .12 - k * .05), .52)
			o.pop(8)
			riders.append(o)

func heard(s: Dictionary) -> Variant:
	if racing: return null
	if G.mouse(s.p) and pressed(s, "shove") and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		# click a horse to back it
		var m := mouse_()
		for i in 4: if m.distance_to(at(horses[i].global_position + Vector3(0, .8, 0))) < 80:
			s.sel = i
			return i
		return null
	var w := way(s)
	if w >= 0:
		s.sel = posmod(s.sel + (1 if w in [1, 3] else -1), 4)
		G.sfx("blip")
	return s.sel if tapped(s) else null
func unsaid(s: Dictionary, _m) -> Variant: return s.sel

func _bot_pick(s: Dictionary) -> void:
	await wait(randf_range(.8, 2.4))
	var free := range(4).filter(func(i): return not S.any(func(o): return o != s and said.has(o.p.slot) and o.sel == i))
	s.sel = free.pick_random() if free else randi() % 4
	say(s, s.sel)

func _lead() -> int:
	var b := 0
	for i in 4: if pos[i] > pos[b]: b = i
	return b

func tick() -> void:
	if not racing or ended: return
	for s in bots():
		if s.cool > now: continue
		s.cool = now + randf_range(.5, 1.3)
		var h: int = picks[s.p.slot]
		var l := _lead()
		if s.push and (pos[h] >= long - 1 or pos[h] >= long - 3 and randf() < .3 or pos[l] >= long and l != h): N.req("push", [s.p.slot])
		elif s.pull and l != h and pos[l] >= long - 2 and randf() < .6: N.req("pull", [s.p.slot])

func _process(dt: float) -> void:
	super(dt)
	if racing and not swept() and not G.auto: for s in locals():
		if tapped(s) and s.push > 0: N.req("push", [s.p.slot])
		elif pressed(s, "back") and s.pull > 0: N.req("pull", [s.p.slot])
	for i in horses.size():
		if not is_instance_valid(horses[i]): continue
		var h: Node3D = horses[i]
		var to := _x(pos[i])
		var far := absf(h.position.x - to)
		if live: h.position.x = lerpf(h.position.x, to, minf(1, dt * 7))
		var k := minf(1, far * 2) if racing else 0.0
		h.position.y = absf(sin(now * 11 + i)) * .34 * k + absf(sin(now * 3 + i * 1.7)) * .03
		h.get_child(0).rotation.z = sin(now * 11 + i) * .1 * k
		for q in riders: if is_instance_valid(q) and k > .1: q.walk = false
		for l in 4: h.get_meta("legs")[l].rotation.z = sin(now * 14 + l * 1.9) * .6 * k

func allow(n: String, a: Array) -> bool:
	if n == "push": return racing and ended.is_empty() and S[a[0]].push > 0
	if n == "pull":
		if not racing or ended or S[a[0]].pull <= 0: return false
		# the host says who was in front just then
		N.tell("pulled", [a[0], _lead()])
		return false
	return super(n, a)

func on_ev(n: String, a: Array) -> void:
	super(n, a)
	match n:
		"card":
			var c: int = deck[a[0]]
			used = a[0] + 1
			if is_instance_valid(shown):
				var old := shown
				create_tween().tween_property(old, "position:y", -2.5, .2)
				get_tree().create_timer(.25).timeout.connect(old.queue_free)
			shown = Cards.make(W, c, Vector3(-6.3, 5.0, -4.5), .9)   # it turns over in front of the last one, not through it
			shown.rotation.y = PI
			var tw := create_tween()
			tw.tween_property(shown, "rotation:y", 0.0, .2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			tw.tween_property(shown, "position:z", -5.6, .1)
			G.sfx("card", randf_range(.95, 1.05))
			_step(Cards.suit(c), 1)
		"push":
			var s: Dictionary = S[a[0]]
			s.push -= 1
			s.g.pop(9)
			pop("Go on!", s.x, s.z, G.loud(s.p), .1)
			G.sfx("whoosh", 1.3)
			_step(picks[a[0]], 1)
		"pulled":
			var s: Dictionary = S[a[0]]
			s.pull -= 1
			s.g.pop(-7)
			pop("Whoa!", s.x, s.z, G.loud(s.p), .1)
			G.sfx("whoosh", .7)
			_step(a[1], -1)
		"side":
			var i: int = a[0]
			turned = i + 1
			var c: Node3D = side_n[i]
			create_tween().tween_property(c, "rotation:y", 0.0, .25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			G.sfx("flip", .9)
			pop("Back one!", c.position.x, c.position.z, Color("ff8d74"), .2)
			_step(Cards.suit(sides[i]), -1)
		"won":
			pos = a[0]
			ended = [true]

func _step(h: int, d: int) -> void:
	if ended: return
	pos[h] = maxi(0, pos[h] + d)
	if not N.boss: return
	if pos[h] > long: N.tell("won", [pos.duplicate()])
	elif turned < sides.size() and pos.min() >= turned + 1: N.tell("side", [turned])

func draw_on() -> void:
	for i in 4:
		if picks[0] >= 0 or not open_: break
		# who is thinking of whom, in their own colours
		var l := S.filter(func(s): return s.sel == i and (s.p.human or said.has(s.p.slot)))
		var a := at(horses[i].position + Vector3(2.3, .95, 0))
		for k in l.size():
			var s: Dictionary = l[k]
			var p := a + Vector2(k * 40, 0)
			ui.draw_circle(p, 18, UI.INK, true, -1, true)
			ui.draw_circle(p, 14, G.colour(s.p), true, -1, true)
			if not said.has(s.p.slot): ui.draw_colored_polygon(PackedVector2Array([p + Vector2(-12, 19), p + Vector2(12, 19), p + Vector2(0, 31 + sin(now * 7) * 3)]), UI.INK)
	if picks[0] >= 0: for s in S: _left(s)
	if open_: tip("Which ace is yours?")

## What each of you still has to spend: arrows forward to push, one back to pull. Spent ones go dark.
func _left(s: Dictionary) -> void:
	var n := int(tu("push")) + int(tu("pull"))
	if n == 0: return
	var w := n * 31 + 14.0
	var a := at(Vector3(s.x, 0, s.z)) + Vector2(4 - w / 2, 36)
	UI.cut(ui, Rect2(a.x - 4, a.y - 21, w, 42), UI.CREAM, s.p.slot, 4)
	for i in n:
		var push_: bool = i < int(tu("push"))
		var ok: bool = i < s.push if push_ else i - int(tu("push")) < s.pull
		var c := Color("1f9a55") if push_ else Color("f03a22")
		var d := 1.0 if push_ else -1.0
		var p := a + Vector2(18 + i * 31, 0)
		ui.draw_colored_polygon(PackedVector2Array([p + Vector2(-11 * d, -5), p + Vector2(0, -5), p + Vector2(0, -13), p + Vector2(13 * d, 0), p + Vector2(0, 13), p + Vector2(0, 5), p + Vector2(-11 * d, 5)]), c if ok else Color("d9c6a4"))

func _room() -> void:
	var g := Kit.grp(W)
	var m := Sets.mover(W)
	Kit.add(g, Kit.extrude(Kit.rrect(80, 50, 1), 0), Kit.flat("2f7a4a"), Vector3(0, -.06, 0), 1.0, {line = 0.0, rx = -PI / 2})
	Sets.scatter(g, Rect2(-13, 3.8, 26, 6), 18, ["368655"], func(p): return Vector3(p.x, -.04, p.y), true, 1.1, 9)
	# the dirt, and the rails either side
	Kit.add(g, Kit.extrude(Kit.rrect(23.6, 7.8, .8), .2), Kit.flat("c9743a"), Vector3(0, -.1, -.45), 1.0, {line = .003, rx = -PI / 2})
	for i in 4:
		Kit.add(g, Kit.extrude(Kit.rrect(22.6, 1.45, .4), 0), Kit.flat("dd8a48" if i % 2 else "d67f40"), Vector3(0, .02, LANES[i] + .1), 1.0, {line = 0.0, rx = -PI / 2})
	for i in range(1, long + 1): Kit.add(g, Kit.extrude(Kit.rrect(.09, 7.0, .04), 0), Kit.flat("f2b27a"), Vector3(_x(i) + .7, .03, -.4), 1.0, {line = 0.0, rx = -PI / 2})
	for z in 10: for q in 2: Kit.add(g, Kit.extrude(Kit.poly([[-.17, -.35], [.17, -.35], [.17, .35], [-.17, .35]]), 0), Kit.flat("fff0d0" if (z + q) % 2 else "2a1024"), Vector3(_x(long + 1) + .35 + q * .34, .04, -3.65 + z * .72), 1.0, {line = 0.0, rx = -PI / 2})
	for z in [-4.45, 3.5]:
		Kit.add(g, Kit.extrude(Kit.rrect(24, .16, .06), .12), Kit.flat("fff0d0"), Vector3(0, .8, z), 1.0, {line = .003})
		for i in 13: Kit.add(g, Kit.extrude(Kit.rrect(.14, .8, .04), .1), Kit.flat("fff0d0"), Vector3((i - 6) * 1.95, .4, z - .05), 1.0, {line = .002})
	# hills, a grandstand and the winning post
	Sets.tone(g, Sets.slab(-40, 0, 40, 30), "f2743a", "ffc56a", 2, 9, Vector3(0, 0, -12))
	Kit.paper(g, Kit.poly([[-30, 0], [-30, 4.6], [-13, 5.0], [-11.6, 3.6], [-8, 3.5], [-6, 2.2], [5, 2.1], [7, 3.4], [12, 3.7], [13.4, 5.0], [30, 4.8], [30, 0]]), "b8412c", Vector3(0, 0, -11))
	Kit.paper(g, Kit.poly([[-30, 0], [-30, 2.0], [0, 1.6], [30, 2.1], [30, 0]]), "8a2f3a", Vector3(0, 0, -10.6))
	Places.grandstand(g, m)
	Kit.stick(g, Vector2(_x(long + 1) + .5, 0), Vector2(_x(long + 1) + .5, 4.2), .1, .1, "fff0d0", -4.7)
	Kit.add(g, Kit.extrude(Kit.ell(.62, .62, 28), .2), Kit.flat("f03a22"), Vector3(_x(long + 1) + .5, 4.5, -4.7), 1.0, {line = .003})
	Kit.paper(g, Kit.star(5, .4, .18), "fff0d0", Vector3(_x(long + 1) + .5, 4.5, -4.55), {rz = PI / 2})
	for q in [[-11.6, .9], [11.9, .7]]: Sets.cactus(g, Vector3(q[0], .2, -7.2), q[1])
	Kit.bake(g)
	heap = Kit.grp(W, -6.3, 5.0, -5.75)
	for i in 4: Kit.paper(heap, Kit.rrect(1.62, 2.22, .2), Kit.INK if i % 2 == 0 else "fff0d0", Vector3(-.1 + i * .02, -.08 + i * .02, -i * .01 - .02), {s = .9})
	# the one on top, face down like the rest
	Kit.paper(heap, Kit.rrect(1.5, 2.1, .16), "fff0d0", Vector3(-.04, -.02, .0), {s = .9})
	Kit.paper(heap, Kit.rrect(1.28, 1.88, .12), "f03a22", Vector3(-.04, -.02, .01), {s = .9})
	Kit.paper(heap, Sets.spark(.72, .2, 8), "ffb81c", Vector3(-.04, -.02, .02), {s = .9})
	for i in 4: horses.append(_horse(i))

## A cartoon horse: two-tone coat, a face like everybody else's, and a saddlecloth with its suit on.
const COATS := [["d9552a", "8f2a14", "7a1f12"], ["ffe2b8", "e0a868", "c4602a"], ["8fa8c8", "56708f", "2a3a5a"], ["5a3f86", "36225a", "1f1440"]]
func _horse(i: int) -> Node3D:
	var h := Kit.grp(W, _x(0), 0, LANES[i] + .15)
	h.scale = Vector3.ONE * .78
	var c: Array = COATS[i]
	var b := Kit.grp(h)
	var legs_ := []
	for k in 4:
		var far := k % 2 == 1
		var l := Kit.grp(h, [-.78, -.5, .52, .8][k], .92, -.16 if far else .14)
		Props.cut(l, Kit.bez(-.17, .1, [[.17, .1], [.17, -.3, .1, -.5, .1, -.74], [-.1, -.74], [-.1, -.5, -.17, -.3, -.17, .1]]), c[1] if far else c[0], Vector3.ZERO, .12, {inset = .035})
		Props.cut(l, Kit.poly([[-.13, -.7], [.13, -.7], [.18, -.92], [-.13, -.92]]), "2a1024", Vector3(0, 0, .01), .13, {inset = .02})
		legs_.append(l)
	# tail
	var t := Kit.grp(b, -1.12, 1.42, -.1)
	Props.cut(t, Kit.bez(.1, .1, [[-.3, .3, -.62, .1, -.7, -.3], [-.76, -.62, -.6, -.8, -.72, -1.0], [-.36, -.9, -.2, -.62, -.24, -.3], [-.24, -.14, -.1, -.1, .1, -.12]]), c[2], Vector3.ZERO, .1, {inset = .04})
	# body, neck and head in one line
	Props.cut(b, Kit.bez(-1.2, 1.15, [[-1.24, 1.62, -.8, 1.72, -.3, 1.6], [.1, 1.52, .42, 1.62, .62, 1.9], [.72, 2.12, .8, 2.36, 1.02, 2.5], [1.2, 2.6, 1.42, 2.52, 1.56, 2.36], [1.82, 2.12, 2.02, 1.98, 2.02, 1.8], [2.0, 1.6, 1.72, 1.56, 1.52, 1.68], [1.4, 1.74, 1.3, 1.76, 1.24, 1.7], [1.22, 1.3, 1.12, .86, .7, .78], [.2, .7, -.4, .7, -.8, .76], [-1.1, .8, -1.2, .94, -1.2, 1.15]]), [c[0], c[1]], Vector3.ZERO, .3, {inset = .07})
	# muzzle, nostril and a bit of a smile
	Kit.paper(b, Kit.bez(1.66, 2.2, [[1.88, 2.02, 1.97, 1.94, 1.97, 1.8], [1.94, 1.64, 1.74, 1.62, 1.6, 1.7], [1.56, 1.86, 1.58, 2.04, 1.66, 2.2]]), "fff0d0" if i != 1 else "e0a868", Vector3(0, 0, .17))
	Kit.paper(b, Kit.ell(.045, .06, 12), Kit.INK, Vector3(1.86, 1.93, .18))
	Kit.paper(b, Kit.bez(1.62, 1.8, [[1.7, 1.74, 1.8, 1.74, 1.9, 1.78], [1.8, 1.7, 1.7, 1.69, 1.62, 1.8]]), Kit.INK, Vector3(0, 0, .18))
	# ears, and a mane that falls down the back of the neck
	for q in [[.98, 2.46, -.05, .16], [1.16, 2.5, .1, .02]]: Props.cut(b, Kit.bez(-.1, 0, [[-.14, .24, -.04, .38, .04, .46], [.14, .32, .16, .16, .12, 0]]), c[0], Vector3(q[0], q[1], q[2]), .08, {inset = .03})
	Props.cut(b, Kit.bez(1.1, 2.62, [[.8, 2.72, .62, 2.5, .62, 2.34], [.44, 2.3, .4, 2.12, .44, 2.0], [.26, 1.94, .22, 1.76, .3, 1.62], [.46, 1.66, .62, 1.78, .72, 1.96], [.8, 2.16, .9, 2.34, 1.08, 2.44], [1.3, 2.34, 1.36, 2.24, 1.38, 2.1], [1.52, 2.34, 1.38, 2.58, 1.1, 2.62]]), c[2], Vector3(0, 0, .16), .06, {inset = .035})
	# seen from the side, so one good big eye with a lid on it
	Kit.paper(b, Kit.ell(.2, .235, 26), Kit.INK, Vector3(1.32, 2.15, .2))
	Kit.paper(b, Kit.ell(.155, .19, 26), "fff8e8", Vector3(1.32, 2.15, .21))
	Kit.paper(b, Kit.ell(.09, .115, 18), Kit.INK, Vector3(1.37, 2.13, .22))
	Kit.paper(b, Kit.ell(.032, .036, 10), "fff8e8", Vector3(1.4, 2.18, .23))
	Kit.paper(b, Kit.bez(1.1, 2.22, [[1.14, 2.42, 1.48, 2.44, 1.54, 2.22], [1.4, 2.27, 1.24, 2.27, 1.1, 2.22]]), c[1], Vector3(0, 0, .235))
	# a flag behind the saddle with its suit on, high enough to see over whoever runs in front
	Kit.stick(b, Vector2(-.98, 1.4), Vector2(-1.1, 3.2), .045, .045, "2a1024", -.02)
	Props.cut(b, Kit.poly([[-1.08, 3.2], [-2.2, 3.12], [-2.02, 2.7], [-2.16, 2.26], [-1.03, 2.24]]), "fff0d0", Vector3(0, 0, .0), .07, {inset = .03})
	Cards.pip(b, i, Vector3(-1.56, 2.72, .07), .62)
	# the saddlecloth
	var red := i < 2
	Props.cut(b, Kit.bez(-.62, 1.62, [[-.2, 1.56, .1, 1.54, .3, 1.6], [.34, 1.0], [.1, .9, -.4, .9, -.66, 1.0]]), "fff0d0", Vector3(0, 0, .2), .06, {inset = .03})
	for e in [[-.66, .98, .35, .98]]: Kit.paper(b, Kit.poly([[e[0], e[1]], [e[2], e[3]], [e[2], e[3] + .1], [e[0], e[1] + .1]]), "f03a22" if red else "2a1024", Vector3(0, -.0, .245))
	Cards.pip(b, i, Vector3(-.16, 1.31, .25), .46)
	Kit.bake(b)
	for l in legs_: Kit.bake(l)
	h.set_meta("legs", legs_)
	return h
