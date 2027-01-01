extends Parlor
## Fake ID. You are all on the door tonight. Somebody hands over a card: check it against the board and let them in or
## turn them away. Being right scores, being right first scores more, and being wrong costs you. The board keeps growing.
const TODAY := [1962, 7, 14]
const MONTHS := ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]
const NAMES := ["Walter", "Dolores", "Frankie", "Marge", "Stan", "Yvonne", "Earl", "Betty", "Lou", "Ginger", "Hank", "Rita", "Clyde", "Pearl", "Vince", "Dot", "Murray", "Wanda", "Gus", "Opal"]
const STATES := ["Nevada", "Arizona", "Utah", "Texas", "Oregon", "Idaho"]
const PAY := [4, 3, 2, 1]
var rules := []           ## what is on the board, in the order it went up
var order_ := []          ## the rules this game will use
var guest := {}
var barred := 0
var banned := ""
var g_: Garnish           ## who is at the rope
var card_n: Node3D
var chalk: Node3D
var marks := {}           ## where on the card each thing is, to be circled
var shown := false        ## the answer is out
var used := []
var lines := {}           ## each rule on the board
var bag := []             ## guests to come, so nobody turns up twice running
const DOOR := Vector3(-8.3, 0, -1.2)
const CARD := Vector3(-.6, 4.3, 0)
const WALL := Vector3(8.0, 4.7, -1)

func _ready() -> void:
	shoves = false
	jumps = false
	scene(24.6, 13.8, 7.6, 21, Vector3(0, 2.9, 0))
	tags = false
	_begin()

func _play() -> void:
	await deal()
	level()
	_street()
	rules = []
	lines = {}
	used = []
	bag = []
	shown = false
	g_ = null
	card_n = null
	barred = randi() % 12
	banned = STATES.pick_random()
	var later := ["name", "state", "barred"]
	later.shuffle()
	order_ = ["age", "exp", "face"] + later
	for i in S.size():
		put(S[i], .1 + across(i, 3.4, 15.4), 6.2)
		S[i].merge({score = 0, card = "0 right", right = 0, still = true, big = .95 if S.size() < 5 else .8, dx = 0.0, dz = -.4, sip_ = 0.0}, true)
		S[i].g.mood = "idle"
	# the card says until when it is good, so that counts from the start
	_rule_up("age")
	_rule_up("exp")
	await countdown("Real card, or fake?")
	live = true
	var n := int(tu("guests"))
	for k in n:
		if k in [2, 4, 6, 8] and rules.size() < order_.size():
			_rule_up(order_[rules.size()])
			Dress.say(top, "New rule!")
			G.sfx("ding", .8)
			await wait(1.5)
		stands(k + 1, n, "Guest")
		await _guest(k, n)
	live = false
	Dress.say(top, "Closing time!")
	await wait(.8)
	rank()

# ---------- who turns up ----------
func _date(y0: int, y1: int) -> Array: return [randi_range(y0, y1), randi_range(1, 12), randi_range(1, 28)]
static func _before(a: Array, b: Array) -> bool: return a[0] < b[0] if a[0] != b[0] else a[1] < b[1] if a[1] != b[1] else a[2] <= b[2]

func _make(k: int) -> Dictionary:
	if bag.is_empty():
		bag = range(12)
		bag.shuffle()
	var c: int = bag.pop_back()
	if c == barred and "barred" in rules: c = bag.pop_back() if bag else (c + 1) % 12
	var nm: String = NAMES.filter(func(q): return q not in used).pick_random()
	used.append(nm)
	if used.size() > 14: used.clear()
	var late := k > 3
	var o := {ch = c, face = c, name = nm, said = nm, born = _date(1905, 1939), exp = _date(1963, 1967), state = STATES.filter(func(q): return q != banned or "state" not in rules).pick_random(), flaw = ""}
	# old enough, but only just
	if late and randf() < .4: o.born = [1941, randi_range(1, 6), randi_range(1, 28)]
	if randf() < .55:
		# the newest rule is the one people forget, so it comes up most
		o.flaw = rules[-1] if randf() < .45 else rules.pick_random()
		match o.flaw:
			"age": o.born = [1941, randi_range(8, 12), randi_range(1, 28)] if late and randf() < .7 else _date(1942, 1946)
			"face": o.face = (c + randi_range(1, 11)) % 12
			"exp": o.exp = [1962, randi_range(1, 6), randi_range(1, 28)] if late else _date(1957, 1961)
			"name": o.said = NAMES.filter(func(q): return q != nm).pick_random()
			"state": o.state = banned
			"barred":
				o.ch = barred
				o.face = barred
	return o

func _guest(k: int, n: int) -> void:
	guest = _make(k)
	shown = false
	board = {}
	Dress.say(top, "Last in line" if k == n - 1 else "Next!")
	g_ = Garnish.make(W, guest.ch, DOOR + Vector3(-6, 0, 0), 1.35)
	g_.walk = true
	g_.face = .5
	var tw := create_tween()
	tw.tween_property(g_, "position", DOOR, .55).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	_card()
	card_n.position = CARD + Vector3(0, -12, 3)
	card_n.rotation.z = .4
	tw.parallel().tween_property(card_n, "position", CARD, .5).set_delay(.25).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	tw.parallel().tween_property(card_n, "rotation:z", -.03, .5).set_delay(.25)
	G.sfx("whoosh", 1.3)
	await wait(.62)
	if g_: g_.walk = false
	notice("Let them in?", "", [])
	var secs := lerpf(tu("first"), tu("last"), float(k) / maxi(1, n - 1))
	var r := await gather(secs, _bot, -1)
	Dress.say(top, "And they are...")
	await wait(.35)
	shown = true
	board = {}
	var real: bool = guest.flaw == ""
	_stamp(real)
	Dress.say(top, "In you go!" if real else {age = "Too young!", face = "That is not them!", exp = "Out of date!", name = "Wrong name!", state = "Not from %s!" % banned, barred = "That face is barred!"}[guest.flaw])
	G.sfx("hit", 1.3)
	kick(.1)
	if g_: g_.mood = "happy" if real else "sad"
	var ok := S.filter(func(s): return r[s.p.slot][0] == (1 if real else 0))
	ok.sort_custom(func(a, b): return r[a.p.slot][1] < r[b.p.slot][1])
	for s in S:
		s.pick = r[s.p.slot][0]
		if s in ok:
			var p: int = PAY[mini(ok.find(s), PAY.size() - 1)]
			s.score += p
			s.right += 1
			s.g.pop(7)
			s.told = "+%d" % p
		else:
			s.score -= int(tu("wrong"))
			s.g.pop(-8)
			s.told = "Too slow" if r[s.p.slot][0] == -1 else "-%d" % int(tu("wrong"))
		s.card = "%d right" % s.right
	G.sfx("ding" if me in ok else "lose")
	await wait(2.1)
	tw = create_tween()
	if g_:
		g_.walk = true
		g_.face = .55 if real else -.55
		tw.tween_property(g_, "position", DOOR + (Vector3(3.4, 0, -3.5) if real else Vector3(-7, 0, 0)), .5).set_ease(Tween.EASE_IN)
		if real: tw.parallel().tween_property(g_, "scale", Vector3.ONE * .9, .5)
	tw.parallel().tween_property(card_n, "position", CARD + Vector3(0, 11, 2), .4).set_ease(Tween.EASE_IN)
	await wait(.5)
	if is_instance_valid(g_): g_.queue_free()
	if is_instance_valid(card_n): card_n.queue_free()
	g_ = null

## Up lets them in, down turns them away.
func heard(s: Dictionary) -> Variant:
	var w := way(s)
	return 1 if w == 2 else 0 if w == 3 else null

func _unhandled_input(e: InputEvent) -> void:
	# with a mouse: click one of the two big words
	if open_ and e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		for s in locals(): if G.mouse(s.p): for i in 2: if _side(i).has_point(e.position): say(s, i)

func _bot(s: Dictionary) -> void:
	var real: bool = guest.flaw == ""
	var u := randf_range(2.6, 5.2) - skill() * 1.1 + rules.size() * .18
	var right := randf() < skill01(.62, .9)
	await wait(minf(u, most_ - .3))
	say(s, int(real == right))

# ---------- the picture ----------
func _side(i: int) -> Rect2:
	# above the card to let them in, below it to turn them away
	var c := at(CARD + Vector3(0, 3.2 if i else -3.2, 0))
	return Rect2(c.x - 150, c.y - 24, 300, 48)

func draw_on() -> void:
	board = {}
	if not guest or phase != "play": return
	if open_:
		for i in 2:
			var r := _side(i)
			UI.cut(ui, r, Color(["ff7a5c", "7fe0a8"][i]), i, 5)
			var k: Array = caps([["Down", "Down"], ["Up", "Up"]][i])
			var t: String = ["Turn away", "Let in"][i]
			var tw := UI.display().get_string_size(Words.t(t), HORIZONTAL_ALIGNMENT_LEFT, -1, 25).x
			var kw := UI.capw(k[0], 18)
			var x := r.get_center().x - (tw + kw + 14) / 2
			UI.keycap(ui, k[0], Vector2(x, r.get_center().y), 18)
			UI.text(ui, t, Vector2(x + kw + 14, r.get_center().y), 25, UI.INK, null, 0)
	if g_ and (open_ or shown) and "name" in rules:
		# what they call themselves, once it matters
		var a := at(DOOR + Vector3(.2, 4.6, 0))
		var t := "Hi. I'm %s" % guest.said
		var w := UI.body().get_string_size(Words.t(t), HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x + 40
		a.x = maxf(a.x, w / 2 + 14)
		var bad: bool = shown and guest.flaw == "name"
		ui.draw_colored_polygon(PackedVector2Array([a + Vector2(-16, 18), a + Vector2(18, 18), a + Vector2(2, 46)]), UI.INK)
		UI.cut(ui, Rect2(a.x - w / 2, a.y - 26, w, 52), Color("ff8d74") if bad else UI.CREAM, 1, 5)
		ui.draw_colored_polygon(PackedVector2Array([a + Vector2(-9, 20), a + Vector2(11, 20), a + Vector2(2, 34)]), Color("ff8d74") if bad else UI.CREAM)
		UI.text(ui, t, a, 24, UI.INK, UI.body())
	for s in S:
		if open_ and said.has(s.p.slot): tag(s, "Decided", G.colour(s.p), 2.15)
		elif shown and s.has("told"): tag(s, s.told, Color("7fe0a8") if s.pick == int(guest.flaw == "") else Color("ff8d74"))

func arrow(s: Dictionary, c: Color) -> void:
	if not shown and not said.has(s.p.slot): super(s, c)

func _ring(p: Vector3, w: float, h: float, par: Node, c := "f03a22") -> void:
	var pts := Kit.ell(w, h, 40)
	var n := Kit.grp(par, p.x, p.y, p.z)
	for i in 40:
		var a := pts[i]
		var b := pts[(i + 1) % 40]
		Kit.stick(n, a, b + (b - a) * .1, .07, .07, c)
	n.scale = Vector3.ONE * 1.5
	create_tween().tween_property(n, "scale", Vector3.ONE, .22).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)

func _stamp(real: bool) -> void:
	if guest.flaw in marks:
		var m: Array = marks[guest.flaw]
		_ring(m[0], m[1], m[2], card_n)
	elif guest.flaw == "barred": _ring(marks.face[0], marks.face[1], marks.face[2], card_n)
	# the rule it breaks, lit up on the board
	if guest.flaw in lines:
		var l: Node3D = lines[guest.flaw]
		var b := Kit.grp(l, 0, 0, -.02)
		Kit.paper(b, Kit.rrect(5.3, .84, .12), "fff0d0")
		Kit.paper(b, Kit.rrect(5.16, .7, .08), "d42a1a", Vector3(0, 0, .005))
		var tw_ := create_tween()
		tw_.tween_property(l, "scale", Vector3.ONE * 1.1, .12)
		tw_.tween_property(l, "scale", Vector3.ONE, .25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw_.tween_interval(1.7)
		tw_.tween_callback(b.queue_free)
	var n := Kit.grp(card_n, 2.75, 2.2, .4)
	n.rotation.z = .1
	var c := "0f8f5a" if real else "d42a1a"
	Kit.paper(n, Kit.rrect(3.5, 1.16, .2), c)
	Kit.paper(n, Kit.rrect(3.26, .92, .14), "fff0d0", Vector3(0, 0, .02))
	Kit.text3(n, "Real" if real else "Fake" if guest.flaw != "barred" else "Barred", .82, c, Vector3(0, .02, .04))
	n.scale = Vector3.ONE * 2.4
	create_tween().tween_property(n, "scale", Vector3.ONE, .16).set_ease(Tween.EASE_IN)

func _day(d: Array) -> String: return "%d %s %d" % [d[2], Words.t(MONTHS[d[1] - 1]), d[0]]

func _card() -> void:
	card_n = Kit.grp(W)
	card_n.scale = Vector3.ONE * .93
	var tone_: Array = [["ffb81c", "8a3a1a"], ["7fd6c8", "0b5a58"], ["ff9a6a", "8f1f3a"], ["b9a1ec", "3a1a6a"], ["f2d28a", "6a4a1a"], ["9fd6ea", "1a4a6a"]][STATES.find(guest.state)]
	Props.cut(card_n, Kit.rrect(9.2, 6.0, .4), "cream", Vector3.ZERO, .16, {inset = .1})
	var f := Kit.grp(card_n, 0, 0, .12)
	Kit.paper(f, Kit.bez(-4.45, 1.75, [[4.45, 1.75], [4.45, 2.5], [4.45, 2.85, 4.4, 2.85, 4.1, 2.85], [-4.1, 2.85], [-4.4, 2.85, -4.45, 2.85, -4.45, 2.5]]), tone_[0])
	marks = {}
	var head := Kit.text3(f, "Driver's license", .74, tone_[1], Vector3(-4.1, 2.29, .03))
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	# the photo
	Kit.paper(f, Kit.rrect(3.3, 3.5, .14), Kit.INK, Vector3(-2.55, -.42, .01))
	Kit.paper(f, Kit.rrect(3.1, 3.3, .1), tone_[0], Vector3(-2.55, -.42, .02))
	var p := Garnish.make(f, guest.face, Vector3(-2.55, -1.95, .5), .98)
	p.process_mode = Node.PROCESS_MODE_DISABLED
	marks.face = [Vector3(-2.55, -.42, 1.4), 1.95, 1.9]
	var y := 1.32
	for q in [["Name", guest.name, "name"], ["State", guest.state, "state"], ["Born", _day(guest.born), "age"], ["Valid until", _day(guest.exp), "exp"]]:
		var a := Kit.text3(f, q[0], .3, tone_[1], Vector3(-.55, y, .03))
		a.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		var b := Kit.text3(f, q[1], .6, Kit.INK, Vector3(-.55, y - .44, .03))
		b.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		marks[q[2]] = [Vector3(1.55, y - .38, .3), 2.35, .42]
		y -= 1.02

## One more line on the board.
func _rule_up(r: String) -> void:
	rules.append(r)
	var i := rules.size() - 1
	var n := Kit.grp(chalk, 0, 1.45 - i * .84, .2)
	lines[r] = n
	var t: String = {age = "Born by 14 Jul 1941", face = "Photo must match", exp = "Not out of date", name = "Name must match", state = "Nobody from %s" % banned, barred = "Barred face:"}[r]
	Kit.paper(n, Kit.ell(.24, .24, 20), "ffb81c", Vector3(-2.35, 0, 0))
	Kit.text3(n, str(i + 1), .34, Kit.INK, Vector3(-2.35, .01, .02))
	var l := Kit.text3(n, t, .37, "fff0d0", Vector3(-1.95, 0, .02))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	if r == "barred":
		# a wanted picture, and no name: the name on a card is never the character's own
		var w := Kit.grp(n, 1.55, -.34, .03)
		w.rotation.z = -.06
		Kit.paper(w, Kit.rrect(1.62, 1.62, .1), Kit.INK)
		Kit.paper(w, Kit.rrect(1.5, 1.5, .07), "ff8d74", Vector3(0, 0, .01))
		var p := Garnish.make(w, barred, Vector3(0, -.66, .12), .42)
		p.process_mode = Node.PROCESS_MODE_DISABLED
	n.scale = Vector3(1, .05, 1)
	create_tween().tween_property(n, "scale", Vector3.ONE, .35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

## The front of the club, just after dark.
func _street() -> void:
	var g := Kit.grp(W)
	var m := Sets.mover(W)
	Kit.add(g, Kit.extrude(Kit.rrect(80, 30, 1), 0), Kit.flat("4a1d4a"), Vector3(0, -.02, 8), 1.0, {line = 0.0, rx = -PI / 2})
	Sets.scatter(g, Rect2(-13, 2, 26, 6), 16, ["562456"], func(p): return Vector3(p.x, .0, p.y), true, 1.1, 8)
	Kit.add(g, Kit.extrude(Kit.rrect(80, .5, .1), .3), Kit.flat("ffb81c"), Vector3(0, .05, -3.0), 1.0, {line = .003})
	Sets.downtown(W, cam)
	# the club itself: painted brick, with a striped awning
	Kit.add(g, Kit.extrude(Sets.slab(-22, 0, -2.6, 8.6), .5), Kit.flat("6a1f5a"), Vector3(0, 0, -4.3), 1.0, {line = .003})
	for y in 11: for i in 8: if (y * 5 + i * 3) % 4 < 2: Kit.paper(g, Kit.rrect(1.1, .34, .06), "7c2868", Vector3(-13.4 + i * 1.4 + (y % 2) * .7, .8 + y * .72, -4.02))
	Kit.trim(g)
	Kit.add(g, Kit.extrude(Sets.slab(-22.3, 0, -2.3, .5), .9), Kit.flat("ffb81c"), Vector3(0, 8.4, -4.2), 1.0, {line = .003})
	# the door they are all queueing for
	Kit.add(g, Kit.extrude(Kit.bez(-2.2, 0, [[2.2, 0], [2.2, 4.4], [2.2, 7.0, -2.2, 7.0, -2.2, 4.4]]), .4), Kit.flat("ff8a1f"), Vector3(-6.0, 0, -3.8), 1.0, {line = .004})
	Kit.paper(g, Kit.bez(-1.8, 0, [[1.8, 0], [1.8, 4.3], [1.8, 6.4, -1.8, 6.4, -1.8, 4.3]]), "ffd35c", Vector3(-6.0, 0, -3.55))
	Kit.paper(g, Kit.bez(-1.3, 0, [[1.3, 0], [1.3, 4.0], [1.3, 5.6, -1.3, 5.6, -1.3, 4.0]]), "8f1030", Vector3(-6.0, 0, -3.5))
	Sets.road_sign(m, Vector3(-6.6, 7.9, -3.0), .8, "martini", "tomato", false)
	# velvet ropes
	for x in [-10.6, -5.2]:
		Kit.add(g, Kit.lathe([[0, 0], [.42, 0], [.42, .12], [.1, .2], [.1, 2.0], [.24, 2.1], [.24, 2.3], [0, 2.42]], 18), "mustard", Vector3(x, 0, .8), 1.0, {line = .003})
	Kit.add(g, Kit.extrude(Kit.bez(-10.6, 2.0, [[-9.0, .7, -6.8, .7, -5.2, 2.0], [-5.2, 1.72], [-6.8, .36, -9.0, .36, -10.6, 1.72]]), .16), "tomato", Vector3(0, 0, .8), 1.0, {line = .003})
	for x in [-11.6, 12.0]: Sets.plant(g, Vector3(x, 0, -2.4), 1.0, 2)
	# tonight's board
	chalk = Kit.grp(W, WALL.x, WALL.y, WALL.z)
	Props.cut(chalk, Kit.rrect(6.0, 7.5, .24), "wood", Vector3(0, -.1, 0), .24, {inset = .1})
	Kit.paper(chalk, Kit.rrect(5.4, 6.9, .14), "17343a", Vector3(0, -.1, .15))
	Kit.text3(chalk, "Tonight", .8, "ffd84a", Vector3(0, 2.85, .2))
	Kit.text3(chalk, "14 Jul 1962", .44, "fff0d0", Vector3(0, 2.18, .2))
	for x in [-1.9, 1.9]: Kit.stick(g, Vector2(WALL.x + x, 0), Vector2(WALL.x + x * .8, 2.0), .1, .1, "6a2f1a", WALL.z - .2)
	Kit.bake(g)
