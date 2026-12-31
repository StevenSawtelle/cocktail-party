extends Duel
## Blind Bartender. One hides a shot under a cup and shuffles the cups by hand. The other follows it and picks one. Then
## they change places. Fool them or find it: a point either way.
const X := [-2.6, 0.0, 2.6]
const Y := 1.18
const Z := 1.5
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
var taken := 0            ## swaps the referee has let through
var moves := [0, 0]
var dim := 0.0
var due := [false, false]
var raise := [0.0, 0.0, 0.0]
var lifted := [false, false, false]

func _ready() -> void:
	spots = [Vector2(-6.1, 2.7), Vector2(6.1, 2.7), Vector2(-5.4, -4.4), Vector2(5.4, -4.4)]
	opener = "Watch the cups"
	jeer_line = ["Dim the lights", "Blind whoever you did not back"]
	big_ = 1.5
	close_up(17, 10.2, Vector3(0, 1.9, .9))
	_begin()

func room_() -> void:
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

func reset_() -> void:
	shuffling = false
	picking = false
	queue = []
	act_ = -1
	moves = [0, 0]
	due = [false, false]
	dim = 0.0
	seat_ = [0, 1, 2]
	lifted = [false, false, false]

func bout() -> int:
	var won := [0, 0]
	var quick := [99.0, 99.0]
	pips = [0, 0]
	need = 2
	for k in 2:
		hider = k
		var f := 1 - k
		var a := await _turn()
		var right: bool = a[0] == seat_[under]
		won[f if right else k] += 1
		pips = won.duplicate()
		if right: quick[f] = a[1]
		await _reveal(a[0], right)
	if won[0] != won[1]: return 0 if won[0] > won[1] else 1
	# one each: a quicker eye settles it, and if nobody found it, busier hands
	if quick.min() < 99:
		var w := 0 if quick[0] <= quick[1] else 1
		Dress.say(top, "%s had the quicker eye" % name_(two[w]))
		await wait(1.1)
		return w
	var b := 0 if moves[0] >= moves[1] else 1
	Dress.say(top, "%s had the busier hands" % name_(two[b]))
	await wait(1.1)
	return b

func _turn() -> Array:
	var h: Dictionary = two[hider]
	var f: Dictionary = two[1 - hider]
	var from: Array = [h.x, h.z]
	put(f, spots[1 - hider].x, spots[1 - hider].y)
	put(h, 0, -1.7, .9)
	h.on = true
	h.dx = 0.0
	f.dx = -signf(f.x)
	h.g.pop(8)
	seat_ = [0, 1, 2]
	queue = []
	act_ = -1
	count = 0
	taken = 0
	secs = tu("slow")
	under = await N.agree("under", randi() % 3)
	Dress.say(top, "%s hide%s it" % [name_(h), "" if you(h) else "s"])
	lifted = [true, true, true]
	G.sfx("glass")
	await wait(1.0)
	lifted = [false, false, false]
	await wait(.3)
	G.sfx("land", 1.4)
	var at_: float = await N.meet("shuffle")
	shuffling = true
	until = at_ + tu("shuffle")
	h.lag = .2
	Dress.say(top, "Shuffle them!" if you(h) else "Follow the shot")
	while N.clock() < until:
		await get_tree().process_frame
		drain(until - N.clock(), tu("shuffle"))
		if due[1 - hider]:
			due[1 - hider] = false
			_lights()
		if N.drives(h.p) and (not h.p.human or G.auto):
			h.lag -= get_process_delta_time()
			if h.lag <= 0 and queue.is_empty():
				h.lag = secs * randf_range(.7, 1.3)
				N.req("swap", [hider, [0, 0, 1, 1, 2, 3].pick_random()])
	shuffling = false
	while queue.size() or act_ >= 0: await get_tree().process_frame
	# the cups stand still on every screen before anybody may choose
	seat_ = await N.agree("place", seat_)
	moves[hider] = count
	await wait(.2)
	Dress.say(top, "Which cup?")
	picking = true
	var r := await gather(tu("pick"), _bot, 1)
	picking = false
	most_ = 0.0
	board = {}
	var got_: Array = r[f.p.slot]
	return [int(got_[0]) if got_[0] != null else 1, got_[1]]

func _bot(s: Dictionary) -> void:
	if side_in(s) != 1 - hider:
		say(s, -1)
		return
	await wait(randf_range(.5, 1.5))
	if not picking: return
	# the more there was to follow, the easier it is to lose
	var ok := randf() < clampf(skill01(.62, .95) - count * .008, .3, 1)
	say(s, seat_[under] if ok else (seat_[under] + 1 + randi() % 2) % 3)

func heard(s: Dictionary) -> Variant:
	if betting: return super(s)
	if side_in(s) != 1 - hider: return -1
	if G.mouse(s.p) and pressed(s, "shove") and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		for i in 3: if mouse_().distance_to(at(Vector3(X[i], Y + .7, Z))) < 78: return i
		return null
	if pressed(s, "left"): return 0
	if pressed(s, "right"): return 2
	if pressed(s, "fwd") or pressed(s, "back"): return 1
	return null

func _reveal(p: int, right: bool) -> void:
	var c: int = seat_.find(p)
	lifted[c] = true
	G.sfx("whoosh")
	G.sfx("drum")
	await wait(.55)
	var f: Dictionary = two[1 - hider]
	var h: Dictionary = two[hider]
	lifted[under] = true
	Dress.say(top, "Found it!" if right else "Fooled!")
	G.sfx("ding" if right else "lose")
	(f if right else h).g.mood = "happy"
	(h if right else f).g.mood = "sad"
	(f if right else h).g.pop(9)
	Fx.burst(W, Vector3(X[seat_[under]], Y + .9, Z + .4), ["ffb81c", "ffd84a", "fff0d0"], 12, 5.0, .12, Y)
	await wait(1.3)
	lifted = [false, false, false]
	f.g.mood = "idle"
	h.g.mood = "idle"
	await wait(.25)

## Whoever hides it stays up on the box.
func _move(s: Dictionary, i: Dictionary) -> void:
	super(s, i)
	if two.size() == 2 and s == two[hider] and absf(s.x) < .1: s.merge({y = .9, vy = 0.0, on = true}, true)

func allow(n: String, a: Array) -> bool:
	if n == "swap": return shuffling and a[0] == hider and queue.size() < 2
	return super(n, a)

func on_ev(n: String, a: Array) -> void:
	super(n, a)
	if n == "swap" and a[0] == hider: queue.append(a[1])

func may_jeer() -> bool: return shuffling or picking
func heckle(_by: Dictionary, side: int) -> void:
	if side == 1 - hider and shuffling: _lights()
	else: due[side] = true

func _lights() -> void:
	dim = tu("dark")
	G.sfx("tick", .6)

func _process(dt: float) -> void:
	super(dt)
	dim = maxf(0, dim - dt)
	if cups.size() < 3 or shot_ == null or not is_instance_valid(cups[0]): return
	if shuffling and not G.auto and two.size() == 2:
		var h: Dictionary = two[hider]
		if h in locals() and queue.size() < 2:
			var k := 9
			if G.mouse(h.p) and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and pressed(h, "shove"): for i in 4: if _panel(i).has_point(mouse_()): k = i
			if k == 9: k = 0 if pressed(h, "left") else 1 if pressed(h, "right") else 2 if pressed(h, "fwd") or pressed(h, "back") else 3 if pressed(h, "hop") else -1
			if k >= 0: N.req("swap", [hider, k])
	if act_ < 0 and queue.size():
		act_ = queue.pop_front()
		act_u = 0.0
		act_side = not act_side
		count += 1
		G.sfx("swish", 1 + count * .015)
		if two.size() == 2: two[hider].g.pop(4)
		if two.size() == 2: two[hider].punch = secs * .8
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
			secs = maxf(tu("fast"), secs * .95)
			G.sfx("land", 1.6)
	if two.size() == 2 and two[hider].y > .5: two[hider].shadow.position.y = .92
	for i in 3:
		raise[i] = lerpf(raise[i], 1.0 if lifted[i] else 0.0, 1 - exp(-dt * 13))
		cups[i].position = Vector3(X[seat_[i]], Y, Z) + off[i] + Vector3(0, raise[i] * 1.25, -raise[i] * .2)
		cups[i].rotation.x = -raise[i] * .35
	shot_.position = Vector3(X[seat_[under]], Y, Z) + off[under]
	shot_.visible = raise[under] > .04

func _panel(i: int) -> Rect2: return Rect2(ui.size.x / 2 - 520 + i * 262, ui.size.y - 168, 252, 52)

func draw_on() -> void:
	if dim > 0:
		var a := minf(1, minf(dim, tu("dark") - dim) * 9)
		ui.draw_rect(Rect2(Vector2.ZERO, ui.size), Color(Color("120a24"), .97 * a))
		UI.big(ui, "Lights out!", ui.size / 2, 74)
	if two.is_empty() or G.auto: return
	var h: Dictionary = two[hider]
	if shuffling and h in locals():
		var l := [[["Left", "Left", ""], "Left pair"], [["Right", "Right", ""], "Right pair"], [["Up", "Up", ""], "Both ends"], [["Space", "A", ""], "Fake it"]]
		for i in 4:
			var r := _panel(i)
			UI.cut(ui, r, UI.CREAM, i, 4)
			var w := UI.keycap(ui, G.cap(h.p, l[i][0]), r.position + Vector2(12, 26), 24)
			UI.text(ui, l[i][1], r.position + Vector2(22 + w, 26), 24, UI.INK, null, 0)
	if picking:
		var f: Dictionary = two[1 - hider]
		if f in locals() and not mine.has(f.p.slot):
			for i in 3:
				var c := at(Vector3(X[i], Y, Z + 1.0)) + Vector2(0, 34)
				UI.keycap(ui, G.cap(f.p, [["Left", "Left", ""], ["Up", "Up", ""], ["Right", "Right", ""]][i]), c - Vector2(UI.capw(G.cap(f.p, [["Left", "Left", ""], ["Up", "Up", ""], ["Right", "Right", ""]][i]), 34) / 2, 0), 34)
