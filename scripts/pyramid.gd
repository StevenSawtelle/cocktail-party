extends Parlor
## Pyramid. Three cards each, face down: remember your own. A card in the pyramid turns over. Got one the same? Pick it, and
## send the points to somebody. Be quick and it is one point more. Pick wrong and you take them. A card you use is swapped for a new one, so it keeps changing.
const SEAT := [Vector2(-7.7, 3.7), Vector2(-7.2, -.7), Vector2(7.2, -.7), Vector2(7.7, 3.7)]
const HAND := [Vector2(-3.55, 3.5), Vector2(-3.55, .35), Vector2(3.55, .35), Vector2(3.55, 3.5)]
const ROWS := [3, 2, 1]
const WORTH := [1, 2, 4]
const GAP := 1.45
var hands := [[], [], [], []]     ## {c, n, sure}: sure is whether a bot has it in its head
var stack := []            ## {n, row, at, scale}
var aims := []             ## who is giving points away right now, or nobody
var worth_ := 1
var need := -1             ## the rank everybody is looking for

func _ready() -> void:
	close_up(21.0, 12.8, Vector3(0, 1.9, .9))
	_begin()

func _play() -> void:
	await deal()
	level()
	_room()
	stock()
	board = {}
	aims = []
	need = -1
	hands = [[], [], [], []]
	stack.clear()
	for i in 4:
		put(S[i], SEAT[i].x, SEAT[i].y)
		S[i].merge({still = true, big = 1.25, dx = -signf(SEAT[i].x) * .5, dz = .3, sip_ = 0.0, hot = false, pick = -1, picks = []}, true)
		S[i].g.mood = "idle"
	for r in 3: for i in ROWS[r]:
		var n := Cards.make(W, 0, Vector3((i - (ROWS[r] - 1) / 2.0) * 1.1, 1.0 + r * 1.14, -4.6 + r * .02), .49)
		n.rotation.y = PI
		stack.append({n = n, row = r})
	# nines and up, three different ones each
	for i in 4:
		var l := range(7, 13)
		l.shuffle()
		for j in 3: _give(i, j, l[j] + 13 * (randi() % 4))
	await countdown("Learn your own three")
	live = true
	for i in 4: for q in hands[i]: _turn_up(q.n, true)
	G.sfx("card")
	var t := now
	while now < t + tu("learn"):
		await get_tree().process_frame
		Dress.say(top, "Remember your own")
		drain(t + tu("learn") - now, tu("learn"))
	for i in 4: for q in hands[i]: _turn_up(q.n, false)
	G.sfx("flip", .8)
	await wait(.7)
	var last := -1
	for k in stack.size():
		stands(k + 1, stack.size(), "Card")
		last = await _card_up(k, last)
	await wrap_up("That's the pyramid!")

## A card face down on the table in front of somebody.
func _give(i: int, j: int, c: int) -> void:
	var n := Cards.make(W, c, _place_of(i, j), .8)
	n.rotation = Vector3(1.0, PI, 0)
	n.set_meta("flat", true)
	var q := {c = c, n = n, sure = randf() < skill01(.62, .93)}
	if j < hands[i].size(): hands[i][j] = q
	else: hands[i].append(q)

func _place_of(i: int, j: int) -> Vector3: return Vector3(HAND[i].x + (j - 1) * GAP, .9, HAND[i].y)

func _turn_up(n: Node3D, up: bool) -> void:
	# lying down it has to lean the other way when it is face down
	if n.has_meta("flat"): create_tween().tween_property(n, "rotation:x", -1.0 if up else 1.0, .28)
	create_tween().tween_property(n, "rotation:y", 0.0 if up else PI, .28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _has(i: int, r: int) -> int:
	for j in 3: if Cards.rank(hands[i][j].c) == r: return j
	return -1
func _name(r: int) -> String: return {9: "a jack", 10: "a queen", 11: "a king", 12: "an ace"}.get(r, "a %s" % Cards.RANKS[r])

func _card_up(k: int, last: int) -> int:
	board = {}
	turn_ = -1
	aims = []
	need = -1
	var q: Dictionary = stack[k]
	worth_ = WORTH[q.row]
	Dress.say(top, "The top card! Worth %d" % worth_ if q.row == 2 else "Row %d. Worth %d" % [q.row + 1, worth_])
	if q.row == 2: G.sfx("drum")
	create_tween().tween_property(q.n, "scale", Vector3.ONE * .7, .2)
	await wait(.8 if q.row == 2 else .35)
	# nearly always one that somebody is holding, and never the same twice running
	var l := []
	for i in 4: for h in hands[i]: if Cards.rank(h.c) != last: l.append(Cards.rank(h.c))
	var c: int = await N.agree("up", (l.pick_random() if l and randf() < .92 else range(7, 13).pick_random()) + 13 * (randi() % 4))
	var n := Cards.make(W, c, q.n.position + Vector3(0, 0, .1), .7)
	n.rotation.y = PI
	q.n.queue_free()
	q.n = n
	_turn_up(n, true)
	G.sfx("card", 1.1)
	await wait(.35)
	var r := Cards.rank(c)
	need = r
	for s in S: s.pick = -1
	Dress.say(top, "Got %s?" % _name(r))
	var a := await gather(tu("think"), _bot_pick.bind(r), -1)
	board = {}
	need = -1
	for s in S: s.pick = int(a[s.p.slot][0]) if a[s.p.slot][0] != null else -1
	var right := S.filter(func(s): return s.pick >= 0 and Cards.rank(hands[s.p.slot][s.pick].c) == r)
	var wrong := S.filter(func(s): return s.pick >= 0 and s not in right)
	for s in S: s.snap_ = s in right and float(a[s.p.slot][1]) < tu("fast")
	if right.is_empty() and wrong.is_empty():
		Dress.say(top, "Nobody says a word")
		G.sfx("blip", .7)
		await wait(.8)
	else:
		for s in right + wrong: _turn_up(hands[s.p.slot][s.pick].n, true)
		G.sfx("flip")
		await wait(.55)
		if right: G.sfx("ding", 1.2)
		for s in right:
			pop("Quick! +1" if s.snap_ else "Got it!", s.x, s.z, G.loud(s.p), .3)
			s.g.mood = "happy"
			s.g.pop(8)
		await wait(.6)
		if wrong: await lose(wrong, "Wrong card", worth_, 1.5)
		if right: await _send(right)
		await _fresh(right + wrong)
	create_tween().tween_property(q.n, "scale", Vector3.ONE * .49, .2)
	return r

## Everybody who had it picks who takes the points, all at the same time.
func _send(l: Array) -> void:
	aims = l
	var give := l.map(func(s): return worth_ + (1 if s.snap_ else 0))
	Dress.say(top, "Give away %s" % (str(give[0]) if give.min() == give.max() else "%d or %d" % [give.min(), give.max()]))
	var a := await gather(tu("think") * .8, _bot_aim, -1)
	board = {}
	aims = []
	var from := {}
	var sum := {}
	for s in l:
		s.g.mood = "idle"
		var to: int = int(a[s.p.slot][0]) if a[s.p.slot][0] != null else -1
		if to >= 0:
			from[to] = from.get(to, []) + [s.p.name]
			sum[to] = sum.get(to, 0) + worth_ + (1 if s.snap_ else 0)
	# together, unless somebody gets more than somebody else
	var sizes := []
	for v in sum.values(): if v not in sizes: sizes.append(v)
	sizes.sort()
	for many in sizes:
		var hit := S.filter(func(s): return sum.get(s.p.slot, 0) == many)
		if hit: await lose(hit, "From " + " and ".join(PackedStringArray(from[hit[0].p.slot])) if hit.size() == 1 else "", many, 1.6)

## Used cards go, new ones come, and you get one look.
func _fresh(l: Array) -> void:
	var c: Array = await N.agree("new", range(4).map(func(i):
		var had: Array = hands[i].map(func(h): return Cards.rank(h.c))
		return range(7, 13).filter(func(x): return x not in had).pick_random() + 13 * (randi() % 4)))
	for s in l:
		var i: int = s.p.slot
		hands[i][s.pick].n.queue_free()
		_give(i, s.pick, int(c[i]))
		var n: Node3D = hands[i][s.pick].n
		create_tween().tween_property(n, "position", n.position, .3).from(n.position + Vector3(0, 5, -2)).set_ease(Tween.EASE_OUT)
		_turn_up(n, true)
	Dress.say(top, "A new card. Remember it")
	G.sfx("card", .9)
	await wait(tu("peek"))
	for s in l: _turn_up(hands[s.p.slot][s.pick].n, false)
	G.sfx("flip", .8)
	await wait(.35)

## The other three, as they lie on the screen from left to right: left, up and right pick them.
func _rest(s: Dictionary) -> Array:
	var l := [0, 1, 2, 3].filter(func(i): return i != s.p.slot)
	l.sort_custom(func(a, b): return SEAT[a].x < SEAT[b].x)
	return l

func heard(s: Dictionary) -> Variant:
	if aims and s not in aims:
		mine[s.p.slot] = true
		N.req("did", [ask_, s.p.slot, -1, 0.0])
		return null
	var w := way(s)
	if w < 0: return null
	if w == 3: return null if aims else -1
	var j: int = [0, 2, 1][w]
	return _rest(s)[j] if aims else j
func unsaid(_s: Dictionary, _m) -> Variant: return -1

func _unhandled_input(e: InputEvent) -> void:
	super(e)
	if not open_ or not e is InputEventMouseButton or not e.pressed or e.button_index != MOUSE_BUTTON_LEFT: return
	for s in locals():
		if not G.mouse(s.p) or mine.has(s.p.slot): continue
		for j in 3:
			var c := _mark(s, j)
			if c.distance_to(e.position) < 70: say(s, _rest(s)[j] if aims else j)

func _bot_pick(s: Dictionary, r: int) -> void:
	await wait(randf_range(1.2, 3.0))
	var j := _has(s.p.slot, r)
	if j >= 0 and hands[s.p.slot][j].sure: say(s, j)
	elif randf() < skill01(.16, .05): say(s, randi() % 3)
	else: say(s, -1)

func _bot_aim(s: Dictionary) -> void:
	if s not in aims:
		mine[s.p.slot] = true
		N.req("did", [ask_, s.p.slot, -1, 0.0])
		return
	await wait(randf_range(.6, 1.4))
	var l := _rest(s)
	l.sort_custom(func(a, b): return S[a].score < S[b].score)
	say(s, l[0] if randf() < .55 else l.pick_random())

## Where the arrow for a choice sits: on one of your cards, or over somebody's head.
func _mark(s: Dictionary, j: int) -> Vector2:
	if aims.is_empty(): return at(_place_of(s.p.slot, j) + Vector3(0, .25, 0))
	# above the head, and above the P1 or P2 marker when there is one
	var o: Dictionary = S[_rest(s)[j]]
	return at(spot(o) + Vector3(0, 1.95 * o.big, 0)) - Vector2(0, (84 if G.duo and o.p.human else 40) + 50 * locals().find(s))

func draw_on() -> void:
	if not wet_.is_empty(): return
	if open_: for s in locals():
		if said.has(s.p.slot) or mine.has(s.p.slot) or aims and s not in aims: continue
		for j in 3:
			var c := _mark(s, j)
			var k := 1 + .07 * sin(now * 6)
			ui.draw_circle(c, 27 * k, UI.INK, true, -1, true)
			ui.draw_circle(c, 21 * k, Color("ffd84a") if not G.duo else G.colour(s.p), true, -1, true)
			ui.draw_set_transform(c, [PI, -PI / 2, 0.0][j], Vector2.ONE * k)
			ui.draw_colored_polygon(PackedVector2Array([Vector2(13, 0), Vector2(-1, -12), Vector2(-1, -5), Vector2(-12, -5), Vector2(-12, 5), Vector2(-1, 5), Vector2(-1, 12)]), UI.INK)
			ui.draw_set_transform(Vector2.ZERO)
	if open_ and locals().any(func(s): return not mine.has(s.p.slot) and (aims.is_empty() or s in aims)): tip("Pick who takes it" if aims else "Pick it. Down if you don't have it")
	if open_: for s in S: if said.has(s.p.slot) and (aims.is_empty() or s in aims): tag(s, "Decided", UI.CREAM, -.32)

func _room() -> void:
	Places.oasis(W, cam)
	var g := Kit.grp(W)
	# the big one, right behind the small one
	Props.cut(g, Kit.poly([[-8.6, 0], [8.6, 0], [0, 9.0]]), ["d9822f", "b8622a"], Vector3(0, .2, -6.6), .2, {inset = .12})
	for r in 5:
		var y := 1.3 + r * 1.35
		var half_ := 8.6 * (1 - y / 9.0) - .3
		Kit.paper(g, Kit.poly([[-half_, y], [half_, y], [half_ - .06, y + .1], [-half_ + .06, y + .1]]), "a8541f", Vector3(0, .2, -6.4))
	# what each row is worth, beside it
	for r in 3:
		var a := Vector3(-ROWS[r] * .55 - .75, 1.0 + r * 1.14, -4.5)
		Kit.paper(g, Kit.ell(.43, .43, 30), Kit.INK, a)
		Kit.paper(g, Kit.ell(.36, .36, 30), ["fff0d0", "ffb81c", "f03a22"][r], a + Vector3(0, 0, .01))
		Kit.text3(g, str(WORTH[r]), .56, Kit.INK if r < 2 else "fff0d0", a + Vector3(-.02, .01, .02))
	for d in [-1, 1]: Dress.palm(g, Vector3(d * 10.4, .8, -6.2), .95, -.4 * d, "0b4a3a")
	table("8a2f5a", "8a4a1a", 6.6, .52, 1.9)
	Kit.bake(g)
