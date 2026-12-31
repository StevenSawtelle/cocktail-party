extends Parlor
## Blind Bartender. Everybody gets one go in the middle: hide a shot under a cup, then shuffle the cups by hand. The rest
## follow it, and all pick at once. A point for finding it, and a point to whoever hid it for each one they fooled.
const X := [-2.6, 0.0, 2.6]
const Y := 1.18
const Z := 1.5
const SEATS := [Vector2(-6.4, 3.2), Vector2(6.0, 3.5), Vector2(8.0, -1.9)]
var hider := 0
var cups := []            ## the three cups
var seat_ := [0, 1, 2]    ## where each cup is
var under := 1            ## the cup with the shot
var shot_: Node3D
var queue := []           ## swaps still to come: 0 left pair, 1 right pair, 2 the ends, 3 a fake
var act_ := -1            ## the swap going on
var act_u := 0.0
var act_side := false
var secs := .4
var count := 0            ## swaps done in this turn
var shuffling := false
var picking := false
var until := 0.0
var dim := 0.0
var dimmed := false       ## the lights have been out once this turn
var raise := [0.0, 0.0, 0.0]
var lifted := [false, false, false]
var chosen := []          ## [seat, place] once everybody has picked

func _ready() -> void:
	close_up(17, 10.2, Vector3(0, 1.9, .9))
	_begin()

func _play() -> void:
	await deal()
	level()
	low = false
	for s in S: s.merge({score = 0, card = "", still = true, big = 1.5, sip_ = 0.0, hot = false, quick_ = 0.0, eye_ = 0}, true)
	_room()
	shuffling = false
	picking = false
	chosen = []
	dim = 0.0
	lifted = [false, false, false]
	var l: Array = range(S.size())
	l.shuffle()
	if practice:
		# you hide it first, and find it after
		l.erase(me.p.slot)
		l = [me.p.slot, l[0]]
	l = await N.agree("order", l)
	_stand(l[0])
	await countdown("Watch the cups")
	live = true
	for k in l.size():
		stands(k + 1, l.size())
		await _turn(l[k])
	live = false
	rank()

func _room() -> void:
	Rooms.theatre(W)
	cups = []
	for i in 3:
		var n := Kit.grp(W)
		# a magician's cup, mouth down: straight sides, a thick rolled lip, two gold bands and a star on the front
		Kit.add(n, Kit.lathe([[0, 0], [.66, 0], [.72, .05], [.72, .15], [.65, .2], [0, .2]], 40), Kit.flat("ffb81c"), Vector3.ZERO, 1.0, {line = .0034})
		Kit.add(n, Kit.lathe([[0, .2], [.625, .2], [.44, 1.42], [.38, 1.5], [0, 1.5]], 40), Kit.paint("f03a22", "a81f2a"), Vector3.ZERO, 1.0, {line = .0034})
		Kit.add(n, Kit.lathe([[.505, 1.03], [.525, 1.05], [.505, 1.17], [.482, 1.17]], 40), Kit.flat("ffb81c"), Vector3.ZERO, 1.0, {line = .0022})
		var star_ := Kit.grp(n, 0, .62, .6)
		star_.rotation.x = -.15
		Kit.paper(star_, Kit.star(5, .27, .12), Kit.INK, Vector3.ZERO, {rz = PI / 2})
		Kit.paper(star_, Kit.star(5, .21, .09), "fff0d0", Vector3(0, 0, .012), {rz = PI / 2})
		Kit.bake(n)
		cups.append(n)
	shot_ = Kit.grp(W)
	var q := Props.shot(shot_, "ffb81c", .24, .33, .66)
	q.position = Vector3.ZERO

## Whoever hides it is up on the box, and the rest stand round.
func _stand(h: int) -> void:
	hider = h
	put(S[h], 0, -1.7, .9)
	S[h].merge({on = true, dx = 0.0, dz = .6}, true)
	var k := 0
	for s in S:
		s.g.mood = "idle"
		if s == S[h]: continue
		put(s, SEATS[k].x, SEATS[k].y)
		s.merge({dx = -signf(s.x), dz = .4}, true)
		k += 1

func _turn(k: int) -> void:
	var h: Dictionary = S[k]
	if hider != k:
		await sweep()
		_stand(k)
		unsweep()
	h.g.pop(8)
	seat_ = [0, 1, 2]
	queue = []
	act_ = -1
	count = 0
	chosen = []
	dimmed = false
	secs = tu("slow")
	under = await N.agree("under", randi() % 3)
	Dress.say(top, "%s hide%s it" % [name_(h), "" if you(h) else "s"])
	lifted = [true, true, true]
	G.sfx("glass")
	await wait(1.1)
	lifted = [false, false, false]
	await wait(.3)
	G.sfx("land", 1.4)
	until = await N.meet("shuffle") + tu("shuffle")
	shuffling = true
	h.lag = .2
	Dress.say(top, "Shuffle them!" if you(h) else "Follow the shot")
	while N.clock() < until:
		await get_tree().process_frame
		drain(until - N.clock(), tu("shuffle"))
		if N.drives(h.p) and (not h.p.human or G.auto): _bot_hide(h)
	shuffling = false
	while queue.size() or act_ >= 0: await get_tree().process_frame
	# the cups stand still on every screen before anybody may choose
	seat_ = await N.agree("place", seat_)
	await wait(.2)
	Dress.say(top, "Which cup?" if not you(h) else "Keep a straight face")
	picking = true
	var r := await gather(tu("pick"), _bot)
	picking = false
	most_ = 0.0
	board = {}
	await _reveal(r)
	if N.wired: await N.meet("next")

func _bot_hide(h: Dictionary) -> void:
	h.lag -= get_process_delta_time()
	if h.lag > 0 or queue.size(): return
	h.lag = secs * randf_range(.7, 1.3)
	if not dimmed and until - N.clock() < tu("shuffle") * .5 and randf() < .3: N.req("dark", [hider])
	else: N.req("swap", [hider, [0, 0, 1, 1, 2, 3].pick_random()])

func _bot(s: Dictionary) -> void:
	if s.p.slot == hider:
		say(s, -1)
		return
	await wait(randf_range(.5, 2.0))
	if not picking: return
	# the more there was to follow, the easier it is to lose
	var ok := randf() < clampf(skill01(.62, .92) - count * .012 - (.14 if dimmed else 0.0), .3, 1)
	say(s, seat_[under] if ok else (seat_[under] + 1 + randi() % 2) % 3)

func heard(s: Dictionary) -> Variant:
	if s.p.slot == hider: return -1
	if G.mouse(s.p) and pressed(s, "shove") and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		for i in 3: if mouse_().distance_to(at(Vector3(X[i], Y + .7, Z))) < 78: return i
		return null
	if pressed(s, "left"): return 0
	if pressed(s, "right"): return 2
	if pressed(s, "fwd") or pressed(s, "back"): return 1
	return null

func _reveal(r: Array) -> void:
	# first everybody's choice, all together, and then the truth
	for s in S:
		var v = r[s.p.slot][0]
		if s.p.slot != hider and v != null and int(v) >= 0: chosen.append([s.p.slot, int(v)])
	G.sfx("card")
	Dress.say(top, "And it is under...")
	await wait(.9)
	var h: Dictionary = S[hider]
	for i in 3: if i != under and chosen.any(func(q): return q[1] == seat_[i]): lifted[i] = true
	G.sfx("whoosh")
	await wait(.5)
	lifted[under] = true
	Fx.burst(W, Vector3(X[seat_[under]], Y + .9, Z + .4), ["ffb81c", "ffd84a", "fff0d0"], 12, 5.0, .12, Y)
	var fooled := 0
	for s in S:
		if s == h: continue
		var found := chosen.any(func(q): return q[0] == s.p.slot and q[1] == seat_[under])
		if found:
			s.score += 1
			s.eye_ += 1
			s.g.mood = "happy"
			s.g.pop(9)
			pop("+1", s.x, s.z, G.loud(s.p), 1.0)
		else:
			fooled += 1
			s.g.mood = "sad"
	h.score += fooled
	h.g.mood = "happy" if fooled else "sad"
	if fooled:
		h.g.pop(9)
		pop("+%d" % fooled, h.x, h.z, G.loud(h.p), 1.6)
	Dress.say(top, "Fooled everybody!" if fooled == S.size() - 1 else "Nobody was fooled" if fooled == 0 else "%d of you were fooled" % fooled if fooled > 1 else "One of you was fooled")
	G.sfx("ding" if fooled < S.size() - 1 else "cheer")
	await wait(1.7)
	chosen = []
	lifted = [false, false, false]
	await wait(.2)

## Whoever hides it stays up on the box.
func _move(s: Dictionary, i: Dictionary) -> void:
	super(s, i)
	if s.p.slot == hider: s.merge({y = .9, vy = 0.0, on = true}, true)

func allow(n: String, a: Array) -> bool:
	if n == "swap": return shuffling and a[0] == hider and queue.size() < 2
	if n == "dark": return shuffling and a[0] == hider and not dimmed
	return super(n, a)

func on_ev(n: String, a: Array) -> void:
	super(n, a)
	if n == "swap" and a[0] == hider: queue.append(a[1])
	elif n == "dark" and a[0] == hider:
		dimmed = true
		dim = tu("dark")
		G.sfx("tick", .6)

func _process(dt: float) -> void:
	super(dt)
	dim = maxf(0, dim - dt)
	if cups.size() < 3 or shot_ == null or not is_instance_valid(cups[0]): return
	var h: Dictionary = S[hider]
	if shuffling and not G.auto and h in locals():
		var k := 9
		var click: bool = G.mouse(h.p) and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and pressed(h, "shove")
		if click: for i in 5: if _panel(i).has_point(mouse_()): k = i
		if k == 9 and not click: k = 0 if pressed(h, "left") else 1 if pressed(h, "right") else 2 if pressed(h, "fwd") or pressed(h, "back") else 3 if pressed(h, "hop") else 4 if pressed(h, "shove") else 9
		if k == 4: ask("dark", "dark", [hider])
		elif k < 4 and queue.size() < 2: N.req("swap", [hider, k])
	if act_ < 0 and queue.size():
		act_ = queue.pop_front()
		act_u = 0.0
		act_side = not act_side
		count += 1
		G.sfx("swish", 1 + count * .015)
		h.g.pop(4)
		h.punch = secs * .8
	var off := [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
	if act_ >= 0:
		act_u += dt / secs
		var u := smoothstep(0, 1, minf(1, act_u))
		var pair: Array = [[0, 1], [1, 2], [0, 2], [0, 1] if count % 2 else [1, 2]][act_]
		var a: int = seat_.find(pair[0])
		var b: int = seat_.find(pair[1])
		var gap_: float = X[pair[1]] - X[pair[0]]
		# a fake sets off just the same and comes back
		var go_ := u if act_ != 3 else sin(u * PI) * .42
		var arc_ := sin(u * PI)
		var d := 1.0 if act_side else -1.0
		if act_ == 2:
			# the ends change over: one along the front, one over the top, and the middle one leans back out of the way
			off[a] = Vector3(gap_ * go_, 0, .78 * minf(1, arc_ * 2.2))
			off[b] = Vector3(-gap_ * go_, 2.0 * minf(1, arc_ * 1.5), 0)
			off[seat_.find(1)] = Vector3(0, 0, -.78 * minf(1, arc_ * 2.2))
		else:
			off[a] = Vector3(gap_ * go_, 0, .8 * d * arc_)
			off[b] = Vector3(-gap_ * go_, 0, -.8 * d * arc_)
		if act_u >= 1:
			if act_ != 3:
				seat_[a] = pair[1]
				seat_[b] = pair[0]
			off = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
			act_ = -1
			secs = maxf(tu("fast"), secs * .965)
			G.sfx("land", 1.6)
	if h.y > .5: h.shadow.position.y = .92
	for i in 3:
		raise[i] = lerpf(raise[i], 1.0 if lifted[i] else 0.0, 1 - exp(-dt * 13))
		cups[i].position = Vector3(X[seat_[i]], Y, Z) + off[i] + Vector3(0, raise[i] * 1.25, -raise[i] * .2)
		cups[i].rotation.x = -raise[i] * .35
	shot_.position = Vector3(X[seat_[under]], Y, Z) + off[under]
	shot_.visible = raise[under] > .04

func _panel(i: int) -> Rect2: return Rect2(ui.size.x / 2 - 605 + i * 244, ui.size.y - 168, 234, 52)

func draw_on() -> void:
	if dim > 0:
		var a := minf(1, minf(dim, tu("dark") - dim) * 9)
		ui.draw_rect(Rect2(Vector2.ZERO, ui.size), Color(Color("120a24"), .97 * a))
		UI.big(ui, "Lights out!", ui.size / 2, 74)
	# what each of them picked, on the front of the bar under that cup
	for i in 3:
		var l := chosen.filter(func(q): return q[1] == i)
		for k in l.size():
			var p: Dictionary = S[l[k][0]].p
			var c := at(Vector3(X[i], Y, Z + 1.0)) + Vector2((k - (l.size() - 1) / 2.0) * 58, 40)
			ui.draw_circle(c + Vector2(3, 4), 25, UI.INK, true, -1, true)
			ui.draw_circle(c, 25, UI.INK, true, -1, true)
			ui.draw_circle(c, 21, G.colour(p), true, -1, true)
			UI.text(ui, Words.t(p.name).left(1), c, 26, UI.INK)
	if G.auto: return
	var h: Dictionary = S[hider]
	if shuffling and h in locals():
		var l := [[["Left", "Left", ""], "Left pair"], [["Right", "Right", ""], "Right pair"], [["Up", "Up", ""], "Both ends"], [["Space", "A", ""], "Fake it"], [["X", "X", ""], "Lights out"]]
		for i in 5:
			var r := _panel(i)
			var gone_ := i == 4 and dimmed
			UI.cut(ui, r, UI.CREAM if not gone_ else Color("8a7a9a"), i, 4)
			var w := UI.keycap(ui, G.cap(h.p, l[i][0]), r.position + Vector2(12, 26), 24)
			UI.text(ui, l[i][1], r.position + Vector2(20 + w, 26), 22, UI.INK, null, 0)
	if picking:
		for f in locals():
			if f == h or mine.has(f.p.slot): continue
			for i in 3:
				var key: Variant = G.cap(f.p, [["Left", "Left", ""], ["Up", "Up", ""], ["Right", "Right", ""]][i])
				UI.keycap(ui, key, at(Vector3(X[i], Y, Z + 1.0)) + Vector2(-UI.capw(key, 34) / 2, 34), 34)
			break
