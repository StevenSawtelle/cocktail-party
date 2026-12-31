extends Parlor
## Cheers, Governor. Count to 21 round the table, one number each. Some numbers have an arrow instead, shown once and then
## only marked with a question mark. A mistake counts one and starts the count again. Whoever says 21 makes a new rule.
const DO := ["Turn it around", "Skip the next one", "Hands up", "Under the table"]
const KEYS := [["Left", "Left"], ["Right", "Right"], ["Up", "Up"], ["Down", "Down"]]
const TOP := 21
const HUB := Vector3(0, 3.1, .2)     ## the middle of the number wheel
var beads := []
var wheel: Node3D
var face_: Label3D
var spot_: Node3D
var where := Vector3.ZERO  ## the big arrow, gliding from one of you to the next
var teach_ := []           ## rules on show right now: [number, what]
var rules := {}            ## number: what to do instead
var n_ := 1
var dir := 1
var govs := 0
var gone_ := 0       ## counts that are over: somebody got one wrong, or it reached 21
var ends := 0.0
var wait_ := 1.0
var asking := false
var picking := false
var order_ := [0, 1, 2, 3]
var shout := ""
var shout_t := 0.0
var l_num := []
var taught := []           ## numbers that got a rule by themselves
var arrows_ := []          ## what the first four do
var fresh_ := false        ## this rule has never come up: it still says what to do
var seen_ := {}            ## rules that have come up once already
var said_n := 0             ## counted, not timed, so every copy stops on the same number

func _ready() -> void:
	close_up()
	ground = .075      # clear of the light that follows the turn
	_begin()

func _play() -> void:
	await deal()
	level()
	_room()
	sit()
	for i in 4: put(S[i], [-7.3, -5.4, 5.4, 7.3][i], [3.0, -2.2, -2.2, 3.0][i])
	stock()
	turn_ = -1
	teach_ = []
	where = Vector3(0, 6, 0)
	rules.clear()
	board = {}
	n_ = 1
	dir = 1
	govs = 0
	gone_ = 0
	said_n = 0
	asking = false
	shout = ""
	var who: int = await N.agree("first", randi() % 4)
	await countdown("Count to 21. Mind the rules")
	live = true
	# one to begin with, and another every other time round the table. The first four are all different
	taught = []
	seen_ = {}
	arrows_ = range(4)
	arrows_.shuffle()
	arrows_ = await N.agree("arrows", arrows_)
	await _new_rule()
	while gone_ < int(tu("most")):
		stands(gone_ + 1, int(tu("most")), "Count")
		who = await _say(who)
		if said_n % 8 == 0 and rules.size() < 7: await _new_rule()
	await wrap_up("That's enough counting!")

## It lands a few numbers ahead, so you get to use it while you still remember it.
func _new_rule() -> void:
	var l: Array = await N.agree("rule", [randi_range(2, 5), randi() % 4])
	var n := n_ + int(l[0])
	if n >= TOP: n -= TOP - 2
	while rules.has(n) or n < 2 or n >= TOP: n = n + 1 if n < TOP - 1 else 2
	var r: int = int(arrows_[taught.size()]) if taught.size() < 4 else int(l[1])
	taught.append(n)
	await _learn([[n, r]])

## New rules, large, once.
func _learn(l: Array) -> void:
	turn_ = -1
	Dress.say(top, "New rule for %d" % l[0][0])
	teach_ = []
	for q in l:
		rules[q[0]] = q[1]
		teach_.append(q)
		_bead(q[0], true)
		G.sfx("ding", .8 + teach_.size() * .1)
		await wait(.45)
	await wait(tu("read") * (1.0 if l.size() == 1 else 2.6))
	teach_ = []
	G.sfx("flip")
	await wait(.3)

func _say(who: int) -> int:
	var s: Dictionary = S[who]
	said_n += 1
	turn_ = who
	asking = true
	fresh_ = rules.has(n_) and not seen_.has(n_)
	wait_ = (1.5 if fresh_ else 1.0) * maxf(.7, tu("beat") * (1 - .13 * govs * tu("ramp")) * (1.25 if n_ == 1 else 1.0))
	ends = N.clock() + wait_
	Dress.say(top, "Count to 21")
	var a: int = await N.decide(s.p, "say", _bot_say if G.auto else _my_say, _bot_say)
	asking = false
	if rules.has(n_): seen_[n_] = true
	# how fast they are on average settles a tie
	s.turns_ = s.get("turns_", 0) + 1
	s.quick_ += (minf(wait_, wait_ - ends + N.clock()) - s.quick_) / s.turns_
	var want: int = rules.get(n_, 4)
	if a != want:
		gone_ += 1
		_show("Too slow!" if a < 0 else "No!")
		G.sfx("lose")
		s.g.mood = "sad"
		await lose([s], "%d: %s" % [n_, DO[want]] if want < 4 else "Too slow" if a < 0 else "Just say %d" % n_)
		s.g.mood = "idle"
		n_ = 1
		dir = 1
		return who
	s.g.pop(6)
	G.sfx("blip", .8 + n_ * .04)
	if a < 4: _show(DO[a] + "!")
	if a == 0: dir = -dir
	if n_ == TOP:
		await _cheers(s)
		return posmod(who + dir, 4)
	n_ += 1
	await wait(.16 if a == 4 else .5)
	return posmod(who + dir * (2 if a == 1 else 1), 4)

func _show(t: String) -> void:
	shout = t
	shout_t = now

func _my_say() -> int:
	var s: Dictionary = S[turn_]
	while N.clock() < ends:
		await get_tree().process_frame
		if swept() or G._pause: continue
		var w := way(s)
		if w >= 0: return w
		if tapped(s): return 4
	return -1

func _bot_say() -> int:
	await wait(minf(wait_ - .1, randf_range(.35, .75) + (.3 if rules.has(n_) else 0.0)))
	if rules.has(n_): return rules[n_] if randf() < skill01(.62, .9) else [4, 4, 0, 1, 2, 3].pick_random()
	return 4 if randf() < .985 else [2, 3].pick_random()

## Twenty one. Everybody drinks to it, and whoever got there adds a rule.
func _cheers(s: Dictionary) -> void:
	govs += 1
	gone_ += 1
	Dress.say(top, "Cheers, Governor!")
	_show("21!")
	G.sfx("win", 1.1)
	kick(.15)
	for q in S:
		q.g.pop(9)
		q.sip_ = 1.2
	Fx.burst(W, Vector3(0, 2, .4), ["ffd84a", "fff0d0", "0fa39a"], 22, 6, .15, .45)
	await wait(1.4)
	n_ = 1
	dir = 1
	if gone_ >= int(tu("most")): return
	Dress.say(top, "Make a rule. Which number?" if you(s) else "%s makes a rule" % s.p.name)
	var n: int = await N.decide(s.p, "num", _bot_num if G.auto else _my_num, _bot_num)
	if rules.has(n) or n < 1 or n > TOP: n = range(2, TOP).filter(func(q): return not rules.has(q))[0]
	Dress.say(top, "%d. And what do you do?" % n if you(s) else "Number %d..." % n)
	var r: int = await N.decide(s.p, "do", _bot_do if G.auto else _my_do, _bot_do)
	await _learn([[n, r]])

func _my_num() -> int:
	var l := range(2, TOP).filter(func(q): return not rules.has(q))
	spread = true
	l_num = l
	picking = true
	var k: int = await choose(l.map(func(q): return {at = at(beads[q - 1].global_position), size = Vector2(52, 46), i = q}), l.size() / 2, tu("think"))
	spread = false
	picking = false
	return l[k]
func _bot_num() -> int:
	await wait(randf_range(.7, 1.2))
	return range(2, TOP).filter(func(q): return not rules.has(q)).pick_random()
func _my_do() -> int:
	var c := Vector2(ui.size.x / 2, ui.size.y * .785)
	return await choose(range(4).map(func(i): return {at = c + Vector2((i - 1.5) * 286, 0), size = Vector2(272, 72), text = DO[i]}), 0, tu("think"))
func _bot_do() -> int:
	await wait(randf_range(.6, 1.0))
	return randi() % 4

## One number on the wheel. Once it has a rule it only says that it has one.
func _bead(n: int, rule: bool) -> void:
	var b: Node3D = beads[n - 1]
	for c in b.get_children(): c.queue_free()
	var a := PI / 2 - (n - 1) * TAU / TOP
	var h := PI / TOP
	var p := PackedVector2Array()
	for i in 5: p.append(Vector2.from_angle(a - h + i * h / 2) * 3.0)
	for i in 5: p.append(Vector2.from_angle(a + h - i * h / 2) * 1.86)
	for i in p.size(): p[i] -= Vector2(b.position.x, b.position.y)
	var col := "f03a22" if rule else "ffb81c" if n == TOP else "fff0d0" if n % 2 else "1f7a55"
	Kit.add(b, Kit.extrude(p, .2), Kit.flat(col), Vector3.ZERO, 1.0, {line = .0022})
	# two figures are set a little smaller and closer, so neighbours never touch
	var t := Kit.text3(b, "?" if rule else str(n), .66 if rule or n < 10 else .54, "fff0d0" if rule or n % 2 == 0 and n != TOP else Kit.INK, Vector3(-.02, 0, .13))
	if not rule and n > 9: t.scale.x = .86
	if rule:
		b.scale = Vector3.ONE * 1.5
		create_tween().tween_property(b, "scale", Vector3.ONE, .4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _process(dt: float) -> void:
	super(dt)
	if not is_instance_valid(wheel): return
	for i in beads.size():
		var on_: bool = asking and i == n_ - 1 or picking and opts and l_num[cur] == i + 1
		beads[i].position.z = lerpf(beads[i].position.z, .5 if on_ else .2, minf(1, dt * 18))
		var k := 1.28 if on_ else 1.0
		beads[i].scale = beads[i].scale.lerp(Vector3(k, k, 1), minf(1, dt * 18))
	face_.text = "?" if picking else str(n_)
	var to := Vector3(0, 7, 0)
	if turn_ >= 0: to = spot(S[turn_])
	where = where.lerp(to, minf(1, dt * 13)) if where.y < 5 or turn_ < 0 else to
	spot_.visible = turn_ >= 0
	spot_.position = Vector3(where.x, .03, where.z)

func arrow(s: Dictionary, c: Color) -> void: if turn_ < 0: super(s, c)

## Whose turn it is: one enormous arrow that travels from person to person.
func _big_arrow() -> void:
	var s: Dictionary = S[turn_]
	var a := at(where + Vector3(0, 2.0 * s.big, 0)) + Vector2(0, sin(now * 8) * 6)
	a.y = maxf(a.y, 190)
	var c := G.colour(s.p)
	var p := PackedVector2Array([a + Vector2(-26, -96), a + Vector2(26, -96), a + Vector2(26, -52), a + Vector2(56, -52), a + Vector2(0, 0), a + Vector2(-56, -52), a + Vector2(-26, -52)])
	var o := PackedVector2Array([a + Vector2(-34, -104), a + Vector2(34, -104), a + Vector2(34, -60), a + Vector2(76, -60), a + Vector2(0, 12), a + Vector2(-76, -60), a + Vector2(-34, -60)])
	ui.draw_colored_polygon(o, UI.INK)
	ui.draw_colored_polygon(p, Color("ffd84a"))
	var t: String = "Your turn" if you(s) else s.p.name
	var w := UI.display().get_string_size(Words.t(t), HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x + 36
	UI.cut(ui, Rect2(a.x - w / 2, a.y - 116, w, 48), c, s.p.slot, 5)
	UI.text(ui, t, a + Vector2(0, -92), 30, UI.INK)

func draw_on() -> void:
	# what every arrow does, always. Which numbers want one is for you to remember
	UI.pad(ui, ["Turn around", "Skip one", "Hands up", "Duck"], 104)
	if turn_ >= 0 and wet_.is_empty() and teach_.is_empty(): _big_arrow()
	if asking:
		if not practice: Dress.time(top, ends - N.clock(), wait_)
		if said_n <= 4 and S[turn_] in locals(): tip("Press to say %d" % n_)
	# the rules to learn: a number, an arrow, and what it does
	var n := teach_.size()
	for i in n:
		var w := 270.0
		var c := Vector2(ui.size.x / 2 + (i - (n - 1) / 2.0) * (w + 16), ui.size.y * .47)
		UI.cut(ui, Rect2(c - Vector2(w / 2, 122), Vector2(w, 250)), UI.CREAM, i, 6)
		UI.text(ui, str(teach_[i][0]), c + Vector2(0, -52), 104, Color("f03a22"))
		# the arrow to press, drawn as an arrow
		var k := c + Vector2(0, 28)
		ui.draw_style_box(UI._box(UI.INK, 16), Rect2(k - Vector2(42, 42), Vector2(84, 88)))
		ui.draw_style_box(UI._box(Color("ffb81c"), 12), Rect2(k - Vector2(37, 37), Vector2(74, 72)))
		ui.draw_set_transform(k - Vector2(0, 1), [PI, 0.0, -PI / 2, PI / 2][teach_[i][1]])
		ui.draw_colored_polygon(PackedVector2Array([Vector2(-26, -9), Vector2(0, -9), Vector2(0, -25), Vector2(27, 0), Vector2(0, 25), Vector2(0, 9), Vector2(-26, 9)]), UI.INK)
		ui.draw_set_transform(Vector2.ZERO)
		UI.text(ui, DO[teach_[i][1]], c + Vector2(0, 94), UI.fit(DO[teach_[i][1]], 26, w - 30), UI.INK)
	var u := now - shout_t
	if shout != "" and u < 1.0 and wet_.is_empty() and teach_.is_empty(): UI.big(ui, shout, at(Vector3(0, .5, 3.1)), int((92 if shout.length() < 4 else 62) * (1 + .4 * exp(-u * 14))), Color("ffd84a"), Color("8f1030"))

func _room() -> void:
	Sets.hall(W, 23, 12.6, {floor = "8f2f2a", alt = "9a382f", style = "mat", wall = "1f4a3a", glow = "2f6a4a", wall2 = "25533f", paper = "none", trim = "ffb81c", rim = "4a1f1a", skirt = "6a2f1a", carpet = "2a1434", carpet2 = "33193e"})
	var g := Kit.grp(W)
	var m := Sets.mover(W)
	_pub(g, m)
	table("6a2f1a", "8a4a1a", 4.6, .62, .5)
	# the spotlight that follows the turn
	spot_ = Kit.grp(W)
	for q in [[1.75, Kit.INK, 0.0], [1.62, "ffd84a", .01]]: Kit.add(spot_, Kit.extrude(Kit.ell(q[0], q[0], 44), 0), Kit.flat(q[1]), Vector3(0, q[2], 0), 1.0, {line = 0.0, rx = -PI / 2})
	# the number wheel, on a stand in the middle of the table
	for e in [[4.0, "ffb81c", .425], [3.86, "1f7a55", .43], [2.9, "196848", .435]]: Kit.add(g, Kit.extrude(Kit.ell(e[0], e[0] * .6, 56), 0), Kit.flat(e[1]), Vector3(0, e[2], .5), 1.0, {line = 0.0, rx = -PI / 2})
	Kit.add(g, Kit.extrude(Kit.rrect(3.4, .16, .06), 1.5), Kit.flat("6a2f1a"), Vector3(0, .5, .55), 1.0, {line = .003})
	Kit.add(g, Kit.extrude(Kit.bez(-1.5, 0, [[1.5, 0], [1.44, .3, 1.5, .45, 1.6, .56], [.8, .16, -.8, .16, -1.6, .56], [-1.5, .45, -1.44, .3, -1.5, 0]]), .3), Kit.flat("a85a28"), Vector3(0, .56, 1.1), 1.0, {line = .003})
	Kit.bake(g)
	wheel = Kit.grp(W, HUB.x, HUB.y, HUB.z)
	wheel.rotation.x = -.2
	wheel.scale = Vector3.ONE * .8
	var b := Kit.grp(wheel)
	# a thick wooden drum, a rounded brass rim, and a brass pin between every two numbers
	Kit.add(b, Kit.extrude(Kit.ell(3.34, 3.34, 63), .8), Kit.paint("8a3f1c", "5a2416"), Vector3(0, 0, -.42), 1.0, {line = .004})
	Kit.add(b, Kit.lathe([[3.42, -.1], [3.42, .12], [3.36, .3], [3.24, .38], [3.12, .36], [3.04, .24], [3.02, -.1]], 63), Kit.paint("ffb81c", "d97a12"), Vector3.ZERO, 1.0, {line = .004, rx = PI / 2})
	Kit.paper(b, Kit.ell(3.04, 3.04, 63), Kit.INK, Vector3(0, 0, .04))
	for i in TOP:
		var e := Vector2.from_angle(PI / 2 - (i + .5) * TAU / TOP) * 3.22
		Kit.add(b, Kit.lathe([[.09, 0], [.09, .06], [.06, .14], [.0, .16]], 12), Kit.flat("fff0d0"), Vector3(e.x, e.y, .36), 1.0, {line = .0016, rx = PI / 2})
	Kit.bake(b)
	beads.clear()
	for i in TOP:
		var a := PI / 2 - i * TAU / TOP
		beads.append(Kit.grp(wheel, cos(a) * 2.45, sin(a) * 2.45, .2))
		_bead(i + 1, false)
	var h := Kit.grp(wheel, 0, 0, .1)
	Kit.add(h, Kit.lathe([[1.82, 0], [1.8, .4], [1.7, .5], [1.6, .5], [1.52, .42], [1.5, .1]], 48), Kit.paint("ffb81c", "d97a12"), Vector3.ZERO, 1.0, {line = .003, rx = PI / 2})
	Kit.paper(h, Kit.ell(1.53, 1.53, 48), "6a1430", Vector3(0, 0, .3))
	Kit.paper(h, Kit.ell(1.42, 1.42, 48), "a3244a", Vector3(.0, -.06, .31))
	face_ = Kit.text3(h, "1", 2.1, "fff0d0", Vector3(-.05, .02, .36))

## A proper British pub: panelling, bottles behind the bar, beer pumps, a dartboard and the sign with the hat on it.
func _pub(g: Node3D, m: Sets.Mover) -> void:
	# panelling below, a shelf along the top of it
	for i in 13:
		Kit.add(g, Kit.extrude(Kit.rrect(1.66, 2.3, .06), .12), Kit.flat("7a3a1c"), Vector3((i - 6) * 1.76, 1.35, -6.6), 1.0, {line = .002})
		Kit.paper(g, Kit.rrect(1.2, 1.8, .06), "8f4722", Vector3((i - 6) * 1.76, 1.35, -6.5))
	Kit.add(g, Kit.extrude(Kit.rrect(23.4, .22, .05), .5), Kit.flat("a85a28"), Vector3(0, 2.62, -6.5), 1.0, {line = .003})
	# the bar in the middle, with three pumps on it
	Kit.add(g, Kit.extrude(Kit.rrect(6.6, 2.2, .1), .8), Kit.flat("5a2416"), Vector3(0, 1.1, -5.7), 1.0, {line = .003})
	Kit.add(g, Kit.extrude(Kit.rrect(7.1, .26, .1), 1.1), Kit.flat("ffb81c"), Vector3(0, 2.3, -5.7), 1.0, {line = .003})
	# shelves of bottles
	for r in 2:
		Kit.add(g, Kit.extrude(Kit.rrect(6.2, .14, .04), .4), Kit.flat("a85a28"), Vector3(0, 4.2 + r * 1.45, -6.6), 1.0, {line = .002})
		for i in 9:
			var c: String = ["ffb81c", "f03a22", "0fa39a", "ff8a1f", "fff0d0"][(i * 2 + r) % 5]
			Props.cut(g, Kit.bez(-.2, 0, [[.2, 0], [.2, .62], [.18, .74, .08, .76, .08, .86], [.08, 1.08], [-.08, 1.08], [-.08, .86], [-.08, .76, -.18, .74, -.2, .62]]), c, Vector3((i - 4) * .66, 4.28 + r * 1.45, -6.5), .1, {inset = .035})
	# a dartboard on one side
	var d := Kit.grp(g, -6.25, 4.25, -6.6)
	d.scale = Vector3.ONE * .86
	Props.cut(d, Kit.ell(1.35, 1.35, 48), "2a1024", Vector3.ZERO, .16, {inset = .06})
	for i in 20:
		var a := i * TAU / 20
		var p := PackedVector2Array([Vector2.from_angle(a) * .16])
		for k in 4: p.append(Vector2.from_angle(a + k * TAU / 60) * 1.12)
		Kit.paper(d, p, "fff0d0" if i % 2 else "2a1024", Vector3(0, 0, .1))
	for q in [.68, 1.08]: Kit.paper(d, Kit.arc(q, .09, 0, TAU - .001), "f03a22", Vector3(0, 0, .12))
	Kit.paper(d, Kit.ell(.2, .2, 20), "1f7a55", Vector3(0, 0, .13))
	Kit.paper(d, Kit.ell(.09, .09, 14), "f03a22", Vector3(0, 0, .14))
	for q in [[.2, .3, .5], [-.35, -.2, .9]]: Kit.stick(d, Vector2(q[0], q[1]), Vector2(q[0] + .22, q[1] + .3), .03, .07, "ffb81c", .3)
	# and the pub sign on the other: a bowler hat and a moustache
	for x in [-9.9, 9.9]: Sets.pendant(m, Vector3(x, 11.4, -5.0), 4.2, "mustard", .9)
	Sets.plant(g, Vector3(-10.9, 0, -5.6), .9, 1)
	Sets.plant(g, Vector3(13.4, 0, -2.6), .9, 1)
