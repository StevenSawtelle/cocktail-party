extends Table
## King's Cup. Pick a card, turn it over, read it, and then everybody does what it says. It counts the moment the card is face up.
## Every king fills the big cup, and whoever turns the last one has to finish it. Then the game goes on:
## it ends when somebody runs out of drinks, or the cards do.
## What it is called, what to do, the key that does it, and the same on a pad.
const RULES := {
	0: ["Two is you", "%s picks who drinks", "", ""], 1: ["Three is me", "%s drinks", "", ""],
	2: ["Four is floor", "Last to point down drinks", "Down", "Down"],
	3: ["Five is drive", "Last to point left drinks", "Left", "Left"], 4: ["Six is stick", "Last to point right drinks", "Right", "Right"], 5: ["Seven is heaven", "Last to point up drinks", "Up", "Up"],
	6: ["Eight is mate", "%s picks a mate, who drinks when they do", "", ""],
	8: ["Ten. Cheers!", "Last to raise a glass drinks", "Space", "A"], 10: ["Queen. Freeze!", "Touch nothing. Move and you drink", "", ""],
	11: ["King", "Into the King's Cup", "", ""], 12: ["Ace. Waterfall", "Get ready to hold", "Hold Space", "Hold A"]}
const KEYS := {2: "down", 3: "left", 4: "right", 5: "up", 8: "ok"}
## The house rules, a few words a card. On the postcard, and up on the wall while you play.
const GUIDE := [[0, "Send a drink"], [1, "You drink"], [2, "Point down"], [3, "Point left"], [4, "Point right"], [5, "Point up"], [6, "Pick a mate"], [8, "Cheers"], [10, "Freeze"], [11, "Fill the cup"], [12, "Waterfall"]]
const READY_ := 1.7      ## to read the ace before anybody has to do anything
const LIFT := 1.5        ## then this long to get your glass up
var LIVES: int:
	get: return int(tu("lives"))
const DECK := 12
var mate := {}           ## seat: the seat that drinks along with them
var pile := []           ## the card in each place round the ring, or -1 once it has gone
var picking := false     ## choosing a card from the ring
var act_ := ""          ## "" or "go"
var ring_ := []          ## the cards round the cup
var card_n: Node3D
var card := -1
var open_ := false       ## we may answer
var t0 := 0.0
var mine := {}           ## this screen's answers, by seat, so nobody answers twice
var got := {}            ## host: seat to [right, seconds]
var res := []
var kings := 0
var cup: Node3D
var ale: Node3D
var level_ := 0.0
var show_ := ""
var sub_ := ""
var dry := 0.0           ## when the waterfall ends
var holding := {}
var wet_ := []           ## who is drinking right now, and why
var why_ := ""
var wet_t := 0.0

func _ready() -> void:
	shoves = false
	jumps = false
	scene(24, 13.8, 13, 17, Vector3(0, 1.2, .2))
	tags = false
	_begin()

func _play() -> void:
	await deal()
	level()
	Sets.lodge(W)
	kings = 0
	level_ = 0
	card_n = null
	show_ = ""
	_table()
	mate.clear()
	wet_ = []
	for s in S: s.hot = false
	# a few kings, and two of most of the others. Face down, so pick any
	pile = []
	for i in int(tu("kings")): pile.append(11 + 13 * i)
	for r in [0, 1, 2, 3, 4, 5, 6, 8, 10, 12, 3, 4, 12, 2, 5, 8]:
		if pile.size() == DECK: break
		var su := randi() % 4
		while r + 13 * su in pile: su = (su + 1) % 4
		pile.append(r + 13 * su)
	pile.shuffle()
	act_ = ""
	card = -1
	for i in 4:
		var a := [-2.6, -.95, .95, 2.6][i] as float
		# the front two stand wide, clear of the cards
		put(S[i], sin(a) * 6.4 if i in [1, 2] else signf(a) * 5.3, -cos(a) * 3.2 + .8)
		S[i].merge({still = true, sip_ = 0.0, score = LIVES, glasses = LIVES, card = "Sober", mug_ = 0.0, quick = 0.0, wins_ = 0, big = 1.35, dx = -signf(S[i].x) * .5, dz = .6}, true)
		S[i].g.mood = "idle"
	var who := randi() % 4
	await countdown("Do what the card says")
	live = true
	for n in DECK:
		stands(mini(kings + 1, int(tu("kings"))), int(tu("kings")), "King")
		await _turn(S[who], n)
		who = (who + 1) % 4
		if S.any(func(s): return s.score <= 0): break
	live = false
	# say why it is over, and let it sink in
	var dry_ := S.filter(func(s): return s.score <= 0)
	Dress.say(top, "%s has had enough!" % dry_[0].p.name if dry_.size() == 1 else "They have had enough!")
	if dry_.is_empty(): Dress.say(top, "That's the last card!")
	G.sfx("drum")
	for s in dry_: s.g.mood = "sad"
	await wait(1.7)
	turn_ = -1
	var o := S.duplicate()
	o.sort_custom(func(a, b): return a.score > b.score if a.score != b.score else a.quick < b.quick if a.quick != b.quick else a.p.slot < b.p.slot)
	finish(o)

func _table() -> void:
	Kit.add(W, Kit.lathe([[0, 0], [4.9, 0], [5.0, .2], [4.9, .4], [0, .4]], 56), Kit.flat("8a3a1a"), Vector3(0, 0, .4), Vector3(1, 1, .62), {line = .003})
	Kit.add(W, Kit.lathe([[0, .41], [4.6, .41]], 56), Kit.flat("0fa39a"), Vector3(0, 0, .4), Vector3(1, 1, .62), {line = 0.0})
	ring_.clear()
	for i in DECK:
		var a := i * TAU / DECK - PI / 2
		var n := Kit.grp(W, cos(a) * 3.8, .43, .4 + sin(a) * 2.3)
		n.rotation = Vector3(-PI / 2, 0, 0)
		n.scale = Vector3.ONE * .55
		var c := Kit.grp(n)
		c.rotation.z = -a + PI / 2
		Kit.paper(c, Kit.rrect(1.62, 2.22, .2), Kit.INK)
		Kit.paper(c, Kit.rrect(1.5, 2.1, .16), "fff0d0", Vector3(0, 0, .02))
		Kit.paper(c, Kit.rrect(1.28, 1.88, .12), "f03a22", Vector3(0, 0, .04))
		Kit.paper(c, Sets.spark(.72, .2, 8), "ffb81c", Vector3(0, 0, .06))
		Kit.bake(n)
		ring_.append(n)
	cup = Kit.grp(W, 0, .42, .4)
	ale = Kit.add(cup, Kit.lathe([[0, 0], [.7, 0]], 30), Kit.flat("ffb81c"), Vector3(0, .5, 0), 1.0, {line = 0.0})
	var g := Kit.grp(cup)
	Kit.add(g, Kit.lathe([[0, 0], [.62, 0], [.5, .12], [.16, .22], [.16, .4], [.5, .5], [.82, .9], [.86, 1.55], [.76, 1.55], [.72, .95], [.4, .62], [0, .6]], 34), "mustard", Vector3.ZERO, 1.0, {line = .003})
	for d in [-1, 1]: Kit.add(g, Kit.extrude(Kit.arc(.34, .1, -PI / 2 + (0.0 if d > 0 else PI), PI / 2 + (0.0 if d > 0 else PI)), .12), "mustard", Vector3(d * .8, 1.1, 0), 1.0, {line = .003})
	Kit.bake(g)
	# low enough that the cards behind it can be seen
	cup.scale = Vector3.ONE * .78

func spot(s: Dictionary) -> Vector3: return Vector3(s.x, s.y, s.z)

## One turn: pick, lift, turn over, read, then act.
func _turn(s: Dictionary, n: int) -> void:
	turn_ = s.p.slot
	show_ = ""
	act_ = ""
	card = -1
	res = []
	got.clear()
	mine.clear()
	holding.clear()
	Dress.say(top, "Pick a card" if you(s) else "%s picks a card" % s.p.name)
	if s.p.human: G.sfx("pick")
	var i: int = await N.decide(s.p, "card", _bot_card if G.auto else _my_card, _bot_card)
	if i < 0 or pile[i] < 0: i = range(DECK).filter(func(q): return pile[q] >= 0)[0]
	var c: int = pile[i]
	pile[i] = -1
	var r: int = Cards.rank(c)
	# up off the table, still face down, and in front of everybody
	if card_n: card_n.queue_free()
	var from: Vector3 = ring_[i].position
	ring_[i].visible = false
	card_n = Kit.grp(W, from.x, from.y, from.z)
	card_n.scale = Vector3.ONE * .62
	card_n.rotation.x = -PI / 2
	var face := Cards.make(card_n, c)
	face.rotation.y = PI
	G.sfx("card", .9)
	var tw := create_tween()
	tw.tween_property(card_n, "position", Vector3(0, 4.35, 2.2), .5).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.parallel().tween_property(card_n, "scale", Vector3.ONE * 1.55, .5).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	tw.parallel().tween_property(card_n, "rotation:x", -.45, .5)
	Dress.say(top, "And it is...")
	await wait(.85)
	var t: float = await N.meet("flip")
	G.sfx("flip", .8)
	tw = create_tween()
	tw.tween_property(face, "rotation:y", PI / 2, .16).set_ease(Tween.EASE_IN)
	tw.tween_callback(func(): G.sfx("card"))
	tw.tween_property(face, "rotation:y", 0.0, .3).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	tw.parallel().tween_property(card_n, "scale", Vector3.ONE * 1.75, .3).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	await wait(.46)
	card = c
	show_ = RULES[r][0]
	sub_ = RULES[r][1].replace("%s", "You" if you(s) else s.p.name)
	if you(s): sub_ = sub_.replace("You picks", "You pick").replace("You drinks", "You drink")
	Dress.say(top, show_)
	match r:
		11: await _king(s)
		1:
			await wait(1.2)
			await _lose([s], "Three is me")
		0: await _you(s)
		6: await _mate(s)
		_: await _race(s, r, t + .46)
	# off to the side, done with
	act_ = ""
	show_ = ""
	if is_instance_valid(card_n):
		var old := card_n
		card_n = null
		tw = create_tween()
		tw.tween_property(old, "position", Vector3(-13, 4, 2), .28).set_ease(Tween.EASE_IN)
		tw.parallel().tween_property(old, "rotation:z", 1.2, .28)
		tw.tween_callback(old.queue_free)
		await wait(.2)

func _left_cards() -> Array: return range(DECK).filter(func(q): return pile[q] >= 0)

func _my_card() -> int:
	var l := _left_cards()
	picking = true
	spread = true
	var k: int = await choose(l.map(func(q): return {at = at(ring_[q].position + Vector3(0, .1, 0)), size = Vector2(66, 62), i = q}), l.size() / 2, tu("think"))
	picking = false
	spread = false
	return l[k]

func _bot_card() -> int:
	await wait(randf_range(.7, 1.3))
	return _left_cards().pick_random()

## Two is you: whoever turned it over sends the drink to somebody.
func _you(s: Dictionary) -> void:
	Dress.say(top, "Who drinks?" if you(s) else "%s is choosing" % s.p.name)
	var to: int = await N.decide(s.p, "you", _bot_you if G.auto else _my_you, _bot_you)
	await _lose([S[to]], "You!")

func _my_you() -> int:
	var l := S.filter(func(q): return q.p.slot != turn_)
	spread = true
	var k: int = await choose(l.map(func(q): return {at = at(spot(q) + Vector3(0, 1.4, 0)), size = Vector2(170, 210), who = q, say = "Send it to %s"}), 1, tu("think") + 1)
	spread = false
	return l[k].p.slot

func _bot_you() -> int:
	await wait(randf_range(1.0, 1.6))
	var l := S.filter(func(q): return q.p.slot != turn_)
	l.sort_custom(func(a, b): return a.score > b.score)
	return (l[0] if randf() < .3 + .4 * skill() else l.pick_random()).p.slot

## Eight is mate: from now on that player drinks whenever you do.
func _mate(s: Dictionary) -> void:
	Dress.say(top, "Pick a mate" if you(s) else "%s picks a mate" % s.p.name)
	var to: int = await N.decide(s.p, "mate", _bot_you if G.auto else _my_mate, _bot_you)
	mate[s.p.slot] = to
	S[to].g.pop(7)
	s.g.pop(7)
	pop("Mates!", S[to].x, S[to].z, G.loud(s.p), .4)
	G.sfx("ding")
	Dress.say(top, "%s drinks when %s does" % ["You" if you(S[to]) else S[to].p.name, "you" if you(s) else s.p.name])
	if you(S[to]): Dress.say(top, "You drink when %s does" % s.p.name)
	elif you(s): Dress.say(top, "%s drinks when you do" % S[to].p.name)
	await wait(1.6)

func _my_mate() -> int:
	var l := S.filter(func(q): return q.p.slot != turn_)
	spread = true
	var k: int = await choose(l.map(func(q): return {at = at(spot(q) + Vector3(0, 1.4, 0)), size = Vector2(170, 210), who = q, say = "Make %s your mate"}), 1, tu("think") + 1)
	spread = false
	return l[k].p.slot

## Everybody at once, from the moment the rule is up.
func _race(_s: Dictionary, r: int, go: float) -> void:
	t0 = go
	if r == 12:
		# the ace needs a moment: out of the way of the big glass, then a clear start
		t0 = go + READY_
		level_ = 1.0
		var tw := create_tween().set_parallel()
		tw.tween_property(card_n, "position", Vector3(-2.7, 4.35, 2.2), .4).set_delay(.35).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	dry = t0 + LIFT + _gulp_time() * 5.2 * tu("fall") if r == 12 else 0.0
	var most := dry - t0 + .4 if r == 12 else tu("freeze") if r == 10 else tu("race")
	while N.clock() < t0: await get_tree().process_frame
	act_ = "go"
	open_ = true
	wk = 0
	G.sfx("go")
	for q in S: if N.drives(q.p) and (not q.p.human or G.auto): _bot(q, r)
	while N.clock() < t0 + most:
		await get_tree().process_frame
		if r == 12:
			var was := level_
			level_ = _gulps(maxf(0, N.clock() - t0 - LIFT) / (5.2 * tu("fall")))
			if was - level_ > .004 and fmod(wk, .32) < get_process_delta_time(): G.sfx("gulp", 1.3)
			# not drinking by the time it starts to go down
			if N.clock() > t0 + LIFT: for q in S: if N.drives(q.p) and not holding.has(q.p.slot): _say(q, false, 0.0)
		if not res.is_empty(): break
	open_ = false
	# whoever has said nothing by now has their answer: nothing
	for q in S: if N.drives(q.p) and not mine.has(q.p.slot): _say(q, r == 10, most)
	var u := 0.0
	while res.is_empty():
		await get_tree().process_frame
		u += get_process_delta_time()
		if N.boss and u > .8 and res.is_empty(): _judge()
	await _score(r)

## They drink, and you can see them do it.
func _lose(l: Array, why: String, n := 1) -> void:
	# their mates have one too. Only one, and nobody drinks twice for one card
	var pals := []
	for s in l:
		var m_: int = mate.get(s.p.slot, -1)
		if m_ >= 0 and S[m_] not in l and S[m_] not in pals: pals.append(S[m_])
	for s in l + pals:
		s.score -= n if s in l else 1
		s.g.pop(-9)
		s.g.pouring = true
		s.sip_ = 1.0
		s.hot = true
		_note(s)
	wet_ = (l + pals).map(func(s): return [s, why if s in l else "Mate!", n if s in l else 1])
	wet_t = now
	if l.is_empty(): Dress.say(top, "Nobody moved")
	elif l.size() == 1: Dress.say(top, "You drink" if you(l[0]) else "%s drinks" % l[0].p.name)
	elif l.size() == 2: Dress.say(top, "%s and %s drink" % [l[0].p.name, l[1].p.name])
	else: Dress.say(top, "Everybody drinks" if l.size() == 4 else "Three of you drink")
	G.sfx("gulp" if l else "ding")
	if (l + pals).any(func(s): return s.p.human):
		G.sfx("lose")
		kick(.12)
	await wait(2.0 if wet_ else 1.3)
	wet_ = []
	for s in S: s.hot = false

## One answer from one player. Sent once.
func _say(s: Dictionary, right: bool, secs: float) -> void:
	if mine.has(s.p.slot): return
	mine[s.p.slot] = true
	s.g.pop(7 if right else -8)
	if s.p.human: G.sfx("pick" if right else "lose", 1.2)
	N.req("did", [s.p.slot, right, snappedf(secs, .001)])

func allow(n: String, a: Array) -> bool:
	if n != "did": return super(n, a)
	if got.has(int(a[0])) or not res.is_empty(): return false
	got[int(a[0])] = [a[1], a[2]]
	if got.size() == 4: _judge()
	return false

func _judge() -> void: N.tell("res", [range(4).map(func(i): return got.get(i, [false, 9.0]))])

func on_ev(n: String, a: Array) -> void:
	super(n, a)
	if n == "res": res = a[0]

func _score(r: int) -> void:
	var l := S.duplicate()
	var bad := func(s): return not res[s.p.slot][0]
	var secs := func(s) -> float: return res[s.p.slot][1]
	var losers := l.filter(bad)
	if r == 12:
		await _fall(l, bad, secs)
		return
	if losers.is_empty() and r != 10:
		# everyone got it right, so the last one drinks
		l.sort_custom(func(a, b): return secs.call(a) < secs.call(b))
		losers = [l[3]]
	for s in S:
		if r != 10: s.quick += secs.call(s)
		if s in losers: continue
		if r != 10: pop("%.2f" % secs.call(s), s.x, s.z, Color("ffc53d"), .4)
		else: pop("Safe", s.x, s.z, Color("9ff0c8"), .4)
	var wrong: bool = losers.any(bad)
	await _lose(losers, "Moved!" if r == 10 else "Wrong!" if wrong and secs.call(losers[0]) < 2 else "Too slow!")

## The waterfall. Letting go is always safe. Whoever holds on longest without running dry sends a drink to anybody they like,
## and whoever is still holding when it runs dry has one.
func _fall(l: Array, bad: Callable, secs: Callable) -> void:
	var dry_ := l.filter(bad)
	var safe_ := l.filter(func(s): return not bad.call(s))
	safe_.sort_custom(func(a, b): return secs.call(a) > secs.call(b) if secs.call(a) != secs.call(b) else a.p.slot < b.p.slot)
	for s in safe_: pop("Last to let go!" if s == safe_[0] else "Safe", s.x, s.z, G.loud(s.p) if s == safe_[0] else Color("9ff0c8"), .4)
	act_ = ""
	show_ = ""
	if dry_: await _lose(dry_, "Never started!" if secs.call(dry_[0]) < .1 else "Ran dry!")
	else: await wait(.9)
	if safe_.is_empty() or S.any(func(s): return s.score <= 0): return
	var was := turn_
	turn_ = safe_[0].p.slot
	G.sfx("ding", 1.2)
	await _you(safe_[0])
	turn_ = was

## How full the big glass is, from 1 to 0. It goes down in gulps of different sizes, so you can never be sure of the last one.
func _gulps(u: float) -> float:
	var r := Sets.rng(card * 31 + pile.count(-1) * 7)
	var at_ := 0.0
	var left := 1.0
	while left > .001:
		var size := minf(left, r.randf_range(.1, .34))
		if left - size < .08: size = left
		var secs := size * r.randf_range(.6, 1.35)
		# each gulp is quick, with a breath after it
		if u < at_ + secs: return left - size * smoothstep(0, .45, (u - at_) / secs)
		at_ += secs
		left -= size
	return 0.0
func _gulp_time() -> float:
	var u := 0.0
	while _gulps(u) > .001: u += .02
	return u

func _note(s: Dictionary) -> void:
	s.mug_ = clampf(1 - s.score / float(LIVES), 0, 1)
	s.card = ["Sober", "Tipsy", "Merry", "Wobbly", "Hammered", "Out"][5 if s.score <= 0 else clampi(roundi(s.mug_ * 5), 0, 4)]

## The drunker they are, the more they sway. One more and they are done.
func _pose(s: Dictionary, dt: float) -> void:
	super(s, dt)
	var u: float = s.get("mug_", 0.0)
	s.g.rotation.z = sin(now * (1.7 + u) + s.p.slot * 1.9) * .16 * u
	s.g.dizzy = u > 0 and s.get("score", 9) <= 1

func _king(s: Dictionary) -> void:
	await wait(.8)
	kings += 1
	# they pour some of theirs in
	Fx.burst(W, Vector3(0, 2.6, .4), ["ffb81c", "fff0d0", "ffd86a"], 16, 4.4, .13, .5)
	G.sfx("sink", .8)
	s.g.pop(-6)
	await wait(.4)
	if kings < int(tu("kings")):
		sub_ = "%d of %d in the cup" % [kings, int(tu("kings"))]
		pop("Glug", s.x, s.z, Color("ffc53d"), .4)
		await wait(1.1)
		return
	sub_ = "The last king. %s the whole cup" % ("You drink" if you(s) else s.p.name + " drinks")
	Dress.say(top, "The last king!")
	G.sfx("drum")
	kick(.3)
	await wait(1.1)
	await _lose([s], "-%d" % int(tu("king")), int(tu("king")))
	kings = 0
	await wait(.5)

func _unhandled_input(e: InputEvent) -> void:
	if opts:
		super(e)
		return
	if not live or card < 0 or G._pause or G.auto or swept(): return
	var r: int = Cards.rank(card)
	for s in locals(): _heard(s, e, r)

## One key press, from whoever it belongs to.
func _heard(s: Dictionary, e: InputEvent, r: int) -> void:
	if not open_ or mine.has(s.p.slot): return
	var hop := G.k(s.p, "hop")
	var shove := G.k(s.p, "shove")
	if r == 12: return   # that one is about holding, and is watched on every frame
	if e.is_echo(): return
	# a finger already on its way down when the queen turned over is forgiven
	if r == 10 and N.clock() - t0 < tu("grace"): return
	var hit := ""
	for q in [["ui_up", "up"], ["ui_down", "down"], ["ui_left", "left"], ["ui_right", "right"]]: if hit == "" and G.did(s.p, e, q[0]): hit = q[1]
	if hit == "" and (e.is_action_pressed(hop) or e.is_action_pressed(shove)): hit = "ok"
	if hit != "": _say(s, KEYS.get(r, "none") == hit, N.clock() - t0)

func _bot(s: Dictionary, r: int) -> void:
	var u := randf_range(.75, 1.35) + .45 * (1 - skill()) * randf()
	var right := randf() > .14 - .1 * skill()
	if r == 12:
		# some let go early, some push their luck
		var stop := LIFT + (dry - t0 - LIFT) * randf_range(.3, 1.02 - .1 * skill())
		await wait(randf_range(.6, .9))
		holding[s.p.slot] = true
		await wait(maxf(0, stop - (N.clock() - t0)))
		if open_: _say(s, N.clock() < dry, N.clock() - t0)
		return
	if r == 10:
		if right: return
		await wait(u)
		if open_: _say(s, false, u)
		return
	await wait(u)
	if open_: _say(s, right, u)

func _process(dt: float) -> void:
	super(dt)
	if not W or not is_instance_valid(ale): return
	if open_ and card >= 0 and Cards.rank(card) == 12 and not G.auto and not swept(): for s in locals():
		if mine.has(s.p.slot): continue
		if holding_(s): holding[s.p.slot] = true
		elif holding.has(s.p.slot): _say(s, N.clock() < dry, N.clock() - t0)
	var full := level_ if live and card >= 0 and Cards.rank(card) == 12 and open_ else kings / tu("kings")
	ale.visible = full > .02
	ale.position.y = lerpf(ale.position.y, lerpf(.7, 1.45, full), minf(1, dt * 8))
	ale.scale = Vector3.ONE * lerpf(.82, 1.08, full)
	for s in S:
		s.sip_ = maxf(0, s.get("sip_", 0.0) - dt)
		s.g.pouring = s.sip_ > .2 or open_ and holding.has(s.p.slot) and not mine.has(s.p.slot)
	# the card you are about to take lifts off the table
	var on_: int = opts[cur].i if picking and opts else -1
	for i in ring_.size():
		if not is_instance_valid(ring_[i]): continue
		var up_: float = 1.0 if i == on_ else 0.0
		ring_[i].position.y = lerpf(ring_[i].position.y, .43 + .8 * up_, minf(1, dt * 14))
		ring_[i].scale = Vector3.ONE * lerpf(ring_[i].scale.x, .55 + .2 * up_, minf(1, dt * 14))

func help() -> Dictionary: return super().merged({table = GUIDE.size()})

static func _row(ci: CanvasItem, p: Vector2, q: Array, k: float, lit: bool, w: float) -> void:
	if lit: UI.cut(ci, Rect2(p + Vector2(-5, -15) * k, Vector2(w, 30 * k)), Color("ffb81c"), 1, 3)
	var b := Rect2(p + Vector2(0, -12.5) * k, Vector2(24, 25) * k)
	ci.draw_style_box(UI._box(UI.INK, 5 * k), b.grow(2 * k))
	ci.draw_style_box(UI._box(Color.WHITE, 4 * k), b)
	UI.text(ci, Cards.RANKS[q[0]], b.get_center(), roundi(18 * k), UI.INK, UI.body())
	UI.text(ci, q[1], p + Vector2(34, 0) * k, roundi(18 * k), UI.INK, UI.body(), 0)

## Every card on the postcard, in two columns.
func page(ci: CanvasItem, p: Vector2, k: float) -> float:
	var rows := ceili(GUIDE.size() / 2.0)
	for i in GUIDE.size(): _row(ci, p + Vector2(i / rows * 166 * minf(1, k * 1.04), (i % rows * 31 + 15) * k), GUIDE[i], k, false, 0)
	return rows * 31 * k + 6

func _house_rules() -> void:
	# a plain sheet of paper, pinned up
	var r := Rect2(16, 146, 170, GUIDE.size() * 30 + 52)
	ui.draw_rect(Rect2(r.position + Vector2(5, 6), r.size), UI.INK)
	ui.draw_rect(r.grow(4), UI.INK)
	ui.draw_rect(r, UI.CREAM)
	UI.text(ui, "House rules", r.position + Vector2(r.size.x / 2, 23), 22, Color("f03a22"))
	for i in GUIDE.size(): _row(ui, r.position + Vector2(14, 60 + i * 30), GUIDE[i], 1.0, card >= 0 and show_ != "" and Cards.rank(card) == GUIDE[i][0], 152)

func extra() -> void:
	if not practice: _house_rules()
	# how far gone everybody is: a mug by each head. When it is full, that is it
	if phase == "play" and not picking: for s in S:
		UI.mug(ui, at(spot(s) + Vector3(0, 1.3 * s.big, 0)) + Vector2(signf(s.x) * 82, 0), s.mug_, LIVES, 1.0)
	if act_ == "go" and wet_.is_empty() and card >= 0 and Cards.rank(card) == 12 or show_ != "" and wet_.is_empty() and card >= 0 and Cards.rank(card) == 12 and dry > N.clock():
		UI.pint(ui, Vector2(ui.size.x / 2 + 168, ui.size.y * .37), level_, level_ < .3, 3.7)
	if wet_: wet(wet_, wet_t)
	if picking and opts:
		var a: Vector2 = opts[cur].at + Vector2(0, -78 + sin(now * 7) * 5)
		ui.draw_colored_polygon(PackedVector2Array([a + Vector2(-24, -24), a + Vector2(24, -24), a + Vector2(0, 12)]), UI.INK)
		ui.draw_colored_polygon(PackedVector2Array([a + Vector2(-15, -18), a + Vector2(15, -18), a + Vector2(0, 4)]), Color("ffc53d"))
		tip("Pick any card")
	elif opts:
		var o: Dictionary = opts[cur]
		ui.draw_arc(o.at, 92, 0, TAU, 56, UI.INK, 17, true)
		ui.draw_arc(o.at, 92, 0, TAU, 56, Color("ffc53d"), 9, true)
		tip(o.say % o.who.p.name)
	if show_ != "" and phase == "play" and not opts and wet_.is_empty(): _rule()
	if phase == "play" or phase == "wait":
		# whose mate they are, on a tag at their feet in that player's colour
		var row_ := {}
		for k in mate:
			var to: Dictionary = S[mate[k]]
			var a := at(spot(to) + Vector3(0, -.1, .3)) + Vector2(0, 12 + 30 * row_.get(mate[k], 0))
			row_[mate[k]] = row_.get(mate[k], 0) + 1
			var say_ := "%s's mate" % S[k].p.name
			var w_ := UI.body().get_string_size(Words.t(say_), HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x + 26
			a.x = clampf(a.x, w_ / 2 + 8, ui.size.x - w_ / 2 - 8)
			UI.cut(ui, Rect2(a.x - w_ / 2, a.y - 13, w_, 27), G.colour(S[k].p), k, 3)
			UI.text(ui, say_, a, 17, UI.INK, UI.body())
	if turn_ >= 0 and phase == "play" and wet_.is_empty(): arrow(S[turn_], G.colour(S[turn_].p))

## The rule, big, right under the card, with the key it wants.
func _rule() -> void:
	var r: int = Cards.rank(card) if card >= 0 else -1
	var keys_: Array = caps([RULES[r][2], RULES[r][3]]) if r >= 0 and RULES[r][2] != "" else []
	var going := act_ == "go"
	if r == 12 and going:
		var in_ := locals().filter(func(s): return not mine.has(s.p.slot))
		if in_.is_empty():
			show_ = "You stopped"
			sub_ = "Safe! Now see who else does"
		elif in_.any(func(s): return not holding.has(s.p.slot)):
			show_ = "Hold it now!"
			sub_ = "Everybody drinks together"
		else:
			show_ = "Keep holding"
			sub_ = "Last to let go picks who drinks. Run dry and you drink"
	var kw := 0.0
	for q in keys_: kw += UI.capw(q, 38) + (14 if kw else 0)
	var tw := maxf(UI.display().get_string_size(Words.t(show_), HORIZONTAL_ALIGNMENT_LEFT, -1, 44).x, UI.body().get_string_size(Words.t(sub_), HORIZONTAL_ALIGNMENT_LEFT, -1, 23).x)
	var w := tw + 70 + (kw + 34 if keys_ else 0.0)
	var c := Vector2(ui.size.x / 2, ui.size.y * .645)
	UI.cut(ui, Rect2(c - Vector2(w / 2, 54), Vector2(w, 108)), Color("ffc53d") if going else UI.CREAM, 1, 7)
	var x := c.x - w / 2 + 34
	UI.text(ui, show_, Vector2(x, c.y - 16), 44, UI.INK, null, 0)
	UI.text(ui, sub_, Vector2(x, c.y + 26), 23, UI.INK, UI.body(), 0)
	if keys_:
		var on_ := going and fmod(wk, .3) < .15 and locals().any(func(s): return not mine.has(s.p.slot))
		var kx := c.x + w / 2 - kw - 30
		for q in keys_: kx += UI.keycap(ui, q, Vector2(kx, c.y + (4 if on_ else 0)), 38) + 14
