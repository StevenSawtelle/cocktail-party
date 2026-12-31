extends Arena
## Ride the Bus. Four questions about the next card. Answer with your feet: stand on the side you believe in.
## All four right, from red or black to the suit, and you are off the bus. One wrong answer and you wait for the next ride.
const ASK := [["Red", "Black"], ["Lower", "Higher"], ["Inside", "Outside"], ["Hearts", "Diamonds", "Clubs", "Spades"]]
const SAY := ["Red or black?", "Higher or lower?", "Inside or outside the two?", "Which suit?"]
const TINT := [["f03a22", "1b1722"], ["0fa39a", "ffb81c"], ["8a4cc4", "ff8a1f"], ["f03a22", "ff7a5c", "1f5a50", "1b1722"]]
const WIDE := 20.0
const DEEP := 8.4
var deck := []
var ride := 0
var q_ := -1
var ends := 0.0
var zones := []          ## the coloured floor
var shown := []          ## cards on the wall this ride
var card_n: Node3D
var ans := []            ## where everyone stood, once the referee says
var locked := {}
var tiles: Node3D
var cards := 0           ## left in the pile
var heap: Node3D
const PILE := Vector3(8.3, 2.55, -4.2)
var off_ := []           ## who has got off, first one first

func _ready() -> void:
	half = Vector2(WIDE / 2 - .5, DEEP / 2 - .5)
	scene(24, 14.4, 13.5, 17.5, Vector3(0, 1.5, .2))
	ground = .075      # clear of the squares and the words painted on them
	_begin()

func _play() -> void:
	await deal()
	level()
	Sets.bus(W)
	deck = range(52)
	deck.shuffle()
	q_ = -1
	tiles = null
	off_.clear()
	shown.clear()
	cards = int(tu("rounds")) * 4
	heap = null
	_heap()
	for i in S.size():
		S[i].merge({score = 0, card = "Row of 0", row = 0, off = 0, best = 0, on_bus = true}, true)
		S[i].g.mood = "idle"
		put(S[i], across(i, 3.2, 16.0), 1.0)
	await countdown("Stand on your answer")
	live = true
	for k in int(tu("rounds")):
		ride = k
		stands(k + 1, int(tu("rounds")), "Ride")
		await _ride(k)
		if off_.size() > S.size() - 2: break
	live = false
	phase = "wait"
	Dress.say(top, "Last stop!")
	G.sfx("go", .7)
	await wait(1.2)
	var o := S.duplicate()
	o.sort_custom(func(a, b): return off_.find(a) < off_.find(b) if a in off_ and b in off_ else a in off_ if a in off_ or b in off_ else a.score > b.score if a.score != b.score else a.best > b.best if a.best != b.best else a.p.slot < b.p.slot)
	finish(o)

## What is left of the deck, so everyone can see the end coming.
func _heap() -> void:
	if is_instance_valid(heap): heap.queue_free()
	heap = Kit.grp(W, PILE.x, PILE.y, PILE.z)
	for i in cards:
		var x := (i - cards + 1) * .055
		var y := (i - cards + 1) * .05
		Kit.paper(heap, Kit.rrect(1.62, 2.22, .2), Kit.INK, Vector3(x, y, i * .001))
		Kit.paper(heap, Kit.rrect(1.5, 2.1, .16), "fff0d0" if (cards - i) % 2 else "c98d4e", Vector3(x, y, .05 + i * .01))
	if cards:
		Kit.paper(heap, Kit.rrect(1.28, 1.88, .12), "f03a22", Vector3(0, 0, .06 + cards * .01))
		Kit.paper(heap, Sets.spark(.72, .2, 8), "ffb81c", Vector3(0, 0, .07 + cards * .01))
	var n := Kit.grp(heap, -.35, -1.75, .5)
	Kit.paper(n, Kit.rrect(2.5, .78, .16), Kit.INK)
	Kit.paper(n, Kit.rrect(2.36, .64, .12), "fff0d0", Vector3(0, 0, .01))
	Kit.text3(n, "%d left" % cards if cards else "Empty", .5, "f03a22" if cards <= 4 else "2a1024", Vector3(0, 0, .03))

func _ride(k: int) -> void:
	# every ride starts over at red or black, so everybody's row does too
	for s in S:
		if s in off_: continue
		s.row = 0
		s.on_bus = true
		s.card = ""
	if k == int(tu("rounds")) - 1 and k:
		Dress.say(top, "Last ride!")
		G.sfx("drum")
		await wait(1.2)
	for c in shown: c[1].queue_free()
	shown.clear()
	for q in 4:
		# no two cards of the same rank in one ride, so there is never a tie
		var c: int = deck.pop_back()
		while shown.any(func(e): return Cards.rank(e[0]) == Cards.rank(c)): c = deck.pop_back()
		card_n = Cards.make(W, c, Vector3(-3.6 + q * 2.4, 2.75, -4.2), 1.2)
		card_n.rotation.y = PI
		shown.append([c, card_n])
		# off the top of the pile and into its place
		cards -= 1
		_heap()
		var home: Vector3 = card_n.position
		card_n.position = PILE + Vector3(0, 0, .4)
		create_tween().tween_property(card_n, "position", home, .32).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
		q_ = q
		ans = []
		locked.clear()
		_floor(q)
		G.sfx("step", 1.3)
		var t: float = await N.meet("ask")
		ends = t + [4.4, 3.5, 2.7][mini(k, 2)] * tu("time") + (.5 if q == 3 else 0.0)
		for s in S: s.want = _guess(s, q)
		var said := 9
		while N.clock() < ends:
			await get_tree().process_frame
			var left := ceili(ends - N.clock())
			if left < said and left <= 3 and left > 0: G.sfx("tick", 1.4 - left * .1)
			said = mini(said, left)
			Dress.say(top, SAY[q])
			drain(ends - N.clock(), ends - t)
		for s in S: if N.drives(s.p): N.req("lock", [s.p.slot, zone(s)])
		var u := 0.0
		while ans.is_empty():
			await get_tree().process_frame
			u += get_process_delta_time()
			if N.boss and u > .8 and ans.is_empty(): N.tell("flip", [S.map(func(s): return locked.get(s.p.slot, zone(s)))])
		await _flip(c, q)
		if off_.size() > S.size() - 2: return

func _right(c: int, q: int) -> int:
	var r := Cards.rank(c)
	match q:
		0: return 0 if Cards.red(c) else 1
		1: return 1 if r > Cards.rank(shown[0][0]) else 0
		2:
			var a := Cards.rank(shown[0][0])
			var b := Cards.rank(shown[1][0])
			return 0 if r > mini(a, b) and r < maxi(a, b) else 1
	return Cards.suit(c)

func zone(s: Dictionary) -> int:
	var n: int = ASK[q_].size()
	return clampi(int((s.x + WIDE / 2) / WIDE * n), 0, n - 1)

func _floor(q: int) -> void:
	if tiles: tiles.queue_free()
	tiles = Kit.grp(W)
	zones.clear()
	var n: int = ASK[q].size()
	var w := WIDE / n
	for i in n:
		var g := Kit.grp(tiles, -WIDE / 2 + w * (i + .5), .02, 0)
		Kit.add(g, Kit.extrude(Kit.rrect(w - .24, DEEP - .2, .5), 0), Kit.flat(TINT[q][i]), Vector3.ZERO, 1.0, {line = .003, rx = -PI / 2})
		var l := Kit.text3(g, ASK[q][i], minf(1.75, (w - 1.1) / (Kit.sign_font().get_string_size(Words.t(ASK[q][i]), HORIZONTAL_ALIGNMENT_LEFT, -1, 100).x / 100)), "fff0d0", Vector3(0, .02, 2.2))
		l.rotation.x = -PI / 2
		if q == 3:
			var p := Kit.grp(g, 0, .02, -.4)
			p.rotation.x = -PI / 2
			Kit.paper(p, Kit.ell(1.35, 1.35, 36), "fff0d0")
			Cards.pip(p, i, Vector3(0, 0, .01), 1.7)
		zones.append(g)
		create_tween().tween_property(g, "scale", Vector3.ONE, .25).from(Vector3(.2, 1, .2)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _flip(c: int, q: int) -> void:
	var n: Node3D = shown[-1][1]
	var tw := create_tween()
	# it swings out over the seats, or its edge goes through them
	var out := n.create_tween()
	out.tween_property(n, "position:z", n.position.z + 1.3, .08)
	out.tween_interval(.24)
	out.tween_property(n, "position:z", n.position.z, .16)
	tw.tween_property(n, "rotation:y", 0.0, .32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	G.sfx("card")
	await wait(.32)
	var right := _right(c, q)
	Dress.say(top, "%s!" % ASK[q][right])
	for i in zones.size(): if i != right: create_tween().tween_property(zones[i], "position:y", -.6, .3).set_ease(Tween.EASE_IN)
	var out_ := []
	for s in S:
		if s in off_: continue
		if ans[s.p.slot] == right:
			if s.on_bus:
				s.row += 1
				s.best = maxi(s.best, s.row)
			# a right answer after a wrong one still scores, but it cannot get you off
			var got: int = s.row if s.on_bus else 1
			s.score += got
			s.g.pop(6)
			pop("+%d" % got, s.x, s.z, G.loud(s.p))
			if s.on_bus and s.row == 4:
				s.off += 1
				s.score += int(tu("prize"))
				out_.append(s)
		else:
			if s.row > 1: pop("%d streak lost" % s.row, s.x, s.z, Color("ff8d74"))
			s.row = 0
			s.on_bus = false
			if N.drives(s.p): s.merge({vy = 7.5, on = false, stun = tu("fall"), vx = 0.0, vz = 0.0}, true)
		s.card = "%d streak" % s.row if s.on_bus and s.row else ""
	# two at once: whoever had the better ride so far goes first
	out_.sort_custom(func(a, b): return a.score > b.score if a.score != b.score else a.p.slot < b.p.slot)
	for s in out_: _get_off(s)
	if out_: pass
	elif locals().any(func(s): return s not in off_ and ans[s.p.slot] == right): G.sfx("ding", 1 + me.row * .08)
	else: G.sfx("lose")
	await wait(1.25)

## Four in a row. They hop down beside the bus and watch the others.
func _get_off(s: Dictionary) -> void:
	off_.append(s)
	s.card = ["First off!", "Second off", "Third off", "Off the bus"][mini(3, off_.size() - 1)]
	Dress.say(top, "%s off the bus!" % ("You are" if you(s) else s.p.name + " is"))
	pop("Off the bus!", s.x, s.z - 1, Color("9ff0c8"))
	G.sfx("join")
	s.g.mood = "happy"
	s.g.pop(12)
	Fx.burst(W, Vector3(s.x, 1.4, s.z), ["ffb81c", "fff0d0", "9ff0c8"], 16, 4.6, .12, .05)
	await wait(.75)
	if not live: return
	s.done = true
	s.out = 1.0
	put(s, -11.0 if off_.find(s) % 2 == 0 else 11.0, -1.2 + off_.find(s) / 2 * 1.8)

func finish(o: Array) -> void:
	for i in S.size():
		S[i].done = false
		S[i].out = 0.0
		put(S[i], across(i, 3.2, 16.0), 1.0)
	super(o)

func allow(n: String, a: Array) -> bool:
	if n == "lock":
		locked[int(a[0])] = a[1]
		if locked.size() == S.size() and ans.is_empty(): N.tell("flip", [range(S.size()).map(func(i): return locked[i])])
		return false
	return super(n, a)

func on_ev(n: String, a: Array) -> void:
	super(n, a)
	if n == "flip": ans = a[0]

func _process(dt: float) -> void:
	super(dt)
	if q_ < 0 or not live: return
	# the zone you are standing in lifts a little, so you always know your answer
	for i in zones.size():
		if not is_instance_valid(zones[i]) or not ans.is_empty(): continue
		zones[i].position.y = lerpf(zones[i].position.y, .1 if locals().any(func(s): return not s.done and zone(s) == i) else .02, minf(1, dt * 14))

func spot(s: Dictionary) -> Vector3: return Vector3(s.x, s.y + .08, s.z)

## What a sensible guest would say, now and then wrong.
func _guess(s: Dictionary, q: int) -> int:
	var n: int = ASK[q].size()
	var pick := randi() % n
	if q == 1: pick = 1 if Cards.rank(shown[0][0]) < 6 else 0
	elif q == 2: pick = 0 if absi(Cards.rank(shown[0][0]) - Cards.rank(shown[1][0])) > 6 else 1
	if q in [1, 2] and randf() < .3 - .25 * skill(): pick = 1 - pick
	s.lane = randf_range(-2.5, 2.5)
	return pick

func think(s: Dictionary) -> Dictionary:
	if q_ < 0 or not s.has("want") or not ans.is_empty(): return {}
	var n: int = ASK[q_].size()
	var w := WIDE / n
	if s.lag <= 0:
		s.lag = randf_range(.3, .8)
		s.T = Vector2(-WIDE / 2 + w * (mini(s.want, n - 1) + .5) + randf_range(-.3, .3) * w, clampf(s.get("lane", 0.0) + randf_range(-1, 1), -3.2, 3.2))
	var r := toward(s, s.T.x, s.T.y, .4)
	r.act = shove_near(s, .015 + .03 * skill() if ends - N.clock() < 1.6 else .004)
	return r

## Whoever got off is placed by when. The rest by points.
func tied(a: Dictionary, b: Dictionary) -> bool: return a.score == b.score and a not in off_ and b not in off_
