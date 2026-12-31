extends Parlor
## Dance Floor Freeze. One of them secretly leads and the rest copy. The lights keep cutting out, and anybody may change in
## the dark. When the music stops everybody votes. Every wrong vote pays whoever it lands on, so it is worth looking like
## the lead when you are not. Each of them leads once.
const KEYS := [["Left", "Left", ""], ["Up", "Up", ""], ["Down", "Down", ""], ["Right", "Right", ""]]
var lead := 0             ## the seat that leads
var step_ := 0            ## how many moves the lead has made
var dancing := false
var voting := false
var dark := []            ## when the lights go out, and for how long: [start, length]
var was_dark := false
var last := 0.0           ## when the lead last moved
var tiles := []
var beam: Node3D
var order_ := []
var plan := {}            ## bots: seat to [when, which move]
var shown := -1           ## who led, once it is out

func _ready() -> void:
	close_up(18.5, 11.0, Vector3(0, 1.75, .5))
	_begin()

func _play() -> void:
	await deal()
	level()
	Rooms.disco(W)
	tiles = []
	for i in 4:
		var x := -5.85 + i * 3.9
		var n := Kit.grp(W, x, 0, 1.2)
		Kit.add(n, Kit.extrude(Kit.rrect(3.3, 3.0, .25), .14), Kit.flat("fff0d0"), Vector3(0, .07, 0), 1.0, {line = .0034, rx = -PI / 2})
		var off := Kit.add(n, Kit.extrude(Kit.rrect(2.9, 2.6, .18), 0), Kit.flat("4a2f9a"), Vector3(0, .15, 0), 1.0, {line = 0.0, rx = -PI / 2})
		var on_ := Kit.add(n, Kit.extrude(Kit.rrect(2.9, 2.6, .18), 0), Kit.flat("ffd84a"), Vector3(0, .156, 0), 1.0, {line = 0.0, rx = -PI / 2})
		on_.visible = false
		tiles.append([on_, off])
	beam = Kit.grp(W, 0, 0, 1.0)
	Kit.paper(beam, Kit.poly([[-1.75, 0], [1.75, 0], [.5, 11], [-.5, 11]]), "ffe08a", Vector3(0, .2, -1.2), {a = .42})
	beam.visible = false
	for i in 4:
		var s: Dictionary = S[i]
		s.merge({score = 0, card = "", spot_ = 0, still = true, big = 1.6, dx = 0.0, dz = .6, move_ = 0, lit = 99.0, since = 0.0}, true)
		put(s, -5.85 + i * 3.9, 1.1, .15)
		s.on = true
		s.g.mood = "idle"
	order_ = await N.agree("order", _order())
	await countdown("Copy the lead dancer")
	var rounds := 1 if practice else 4
	for k in rounds:
		stands(k + 1, rounds)
		await _song(k)
	live = false
	low = false
	rank()

func _order() -> Array:
	var l := [0, 1, 2, 3]
	l.shuffle()
	return l

func _song(k: int) -> void:
	lead = order_[k]
	shown = -1
	step_ = 0
	plan = {}
	beam.visible = false
	for s in S:
		s.move_ = 0
		s.solo_ = 0
		s.lit = INF
		s.g.mood = "idle"
	Dress.say(top, "You lead this one" if S[lead] == me else "One of them is leading")
	notice("Strike a pose" if S[lead] == me else "Copy the lead dancer", "Keep changing. Don't get caught" if S[lead] == me else "Fool somebody and score. Watch who moves first", ["Arrows", "Stick", ""], true)
	G.sfx("ding" if S[lead] == me else "blip")
	await wait(1.7)
	if S[lead] != me: board = {}
	var cuts := []
	var u := randf_range(1.5, 2.4)
	while u < tu("dance") - .9:
		cuts.append([u, tu("dark") * randf_range(.85, 1.2)])
		u += randf_range(1.9, 3.0) / maxf(.2, tu("cuts"))
	cuts = await N.agree("dark", cuts)
	var t: float = await N.meet("dance")
	G.sfx("go")
	dark = cuts.map(func(q): return [t + q[0], q[1]])
	was_dark = false
	last = t - .8
	dancing = true
	live = true
	Dress.say(top, "Dance!")
	while N.clock() < t + tu("dance"):
		drain(t + tu("dance") - N.clock(), tu("dance"))
		await get_tree().process_frame
	dancing = false
	dark = []
	board = {}
	plan = {}
	Dress.say(top, "Freeze!")
	G.sfx("lose", 1.4)
	kick(.15)
	await wait(.8)
	# who was it?
	Dress.say(top, "Who was leading?")
	voting = true
	var r := await gather(tu("vote"), _vote)
	voting = false
	most_ = 0.0
	board = {}
	Dress.say(top, "It was...")
	G.sfx("drum")
	await wait(.9)
	shown = lead
	beam.position.x = S[lead].x
	beam.visible = true
	var l: Dictionary = S[lead]
	Dress.say(top, "%s!" % name_(l))
	G.sfx("ding")
	G.sfx("cheer")
	l.g.pop(12)
	var fooled := 0
	for s in S:
		if s == l: continue
		var v = r[s.p.slot][0]
		if v != null and int(v) == lead:
			s.score += 2
			s.spot_ += 1
			s.g.mood = "happy"
			pop("Spotted! +2", s.x, s.z, G.loud(s.p), .4)
		else:
			fooled += 1
			s.g.mood = "sad"
			pop("Fooled", s.x, s.z, Color("ff8d74"), .4)
	# a wrong finger pays whoever it is pointing at
	for o in S:
		if o == l: continue
		var n: int = S.filter(func(s): return s != l and s != o and r[s.p.slot][0] != null and int(r[s.p.slot][0]) == o.p.slot).size()
		if n == 0: continue
		o.score += n
		o.g.mood = "happy"
		pop("Looked guilty +%d" % n, o.x, o.z, G.loud(o.p), 1.3)
	if fooled:
		l.score += fooled
		l.g.mood = "happy"
		pop("+%d" % fooled, l.x, l.z, G.loud(l.p), .9)
	for s in S: s.move_ = 0
	await wait(1.9)
	if N.wired: await N.meet("next")

func _vote(s: Dictionary) -> void:
	if s.p.slot == lead:
		say(s, -1)
		return
	await wait(randf_range(.6, 2.2))
	if not voting: return
	# whoever moved about the most on their own looks guilty to a bot as well
	var l := range(4).filter(func(i): return i != s.p.slot and i != lead)
	l.sort_custom(func(a, b): return S[a].get("solo_", 0) > S[b].get("solo_", 0))
	l.append(l[0])
	say(s, lead if randf() < skill01(.12, .42) else l.pick_random())

const SPOT := [0, 3, 1, 2]    ## left, right, up, down: which place in the row
func heard(s: Dictionary) -> Variant:
	if not voting: return null
	if s.p.slot == lead: return -1
	if poked(s) >= 0: return poked(s)
	var w := way(s)
	return null if w < 0 or SPOT[w] == s.p.slot else SPOT[w]

func _process(dt: float) -> void:
	super(dt)
	if tiles.size() < 4 or not is_instance_valid(tiles[0][0]): return
	var c := N.clock()
	for i in 4:
		var s: Dictionary = S[i]
		if not s.has("move_"): continue
		s.g.pose = s.move_
		s.shadow.position.y = .17
		tiles[i][0].visible = (dancing and c > s.lit) or shown == i
	if not dancing or phase != "play": return
	var off_ := out_now()
	if off_ != was_dark:
		was_dark = off_
		G.sfx("tick", .55 if off_ else 1.1)
	if not G.auto:
		for s in locals():
			var w := way(s)
			if w >= 0 and w + 1 != s.move_: _strike(s, w + 1)
	for s in bots():
		if s.p.slot == lead:
			# a good lead waits for the dark
			var next: Array = dark.filter(func(q): return q[0] > c - .1)
			if not plan.has(lead): plan[lead] = [next[0][0] + randf_range(.1, .4) if next and next[0][0] - c < tu("least_") - .3 and randf() < skill01(.35, .8) else last + randf_range(.85, 1.45), _other(s.move_)]
		elif not plan.has(s.p.slot) and randf() < dt * (1.6 if off_ else skill01(.05, .14)): plan[s.p.slot] = [c + .05, _other(s.move_)]     # shows off, and looks guilty
		if plan.has(s.p.slot) and c > plan[s.p.slot][0]:
			var m: int = plan[s.p.slot][1]
			plan.erase(s.p.slot)
			if m != s.move_: _strike(s, m)
	# somebody who only stands there gives the game away, so the music moves them on
	if N.boss and c > last + tu("least_"): ask("push%d" % step_, "move", [lead, _other(S[lead].move_), step_])

func out_now() -> bool:
	var c := N.clock()
	return dark.any(func(q): return c > q[0] and c < q[0] + q[1])

func _move(s: Dictionary, _i: Dictionary) -> void: s.punch = maxf(0, s.punch - STEP)

func _other(m: int) -> int: return ([1, 2, 3, 4].filter(func(i): return i != m)).pick_random()
func _strike(s: Dictionary, m: int) -> void: N.req("move", [s.p.slot, m, -1])

func allow(n: String, a: Array) -> bool:
	if n == "move": return dancing and (a[2] < 0 or a[2] == step_)
	return super(n, a)

func on_ev(n: String, a: Array) -> void:
	super(n, a)
	if n != "move" or not dancing: return
	var s: Dictionary = S[a[0]]
	var c := N.clock()
	s.move_ = a[1]
	s.g.pop(7)
	if not out_now() or s in locals(): G.sfx("blip", [0, .8, 1.0, 1.25, .65][a[1]])
	if a[0] == lead:
		step_ += 1
		last = c
		# the lead's own tile goes dark for a moment as well, or it would be the only one always lit
		s.lit = c + .35 + fposmod(step_ * .37 + lead * .21, .5)
		for o in S:
			if o == s: continue
			o.lit = c if o.move_ == s.move_ else INF
			if N.drives(o.p) and (not o.p.human or G.auto):
				plan[o.p.slot] = [c + tu("late") + randf_range(0, skill01(.7, .4)), a[1] if randf() < skill01(.8, .95) else _other(a[1])]
	else:
		s.lit = c + .05 if s.move_ == S[lead].move_ else INF
		if s.move_ != S[lead].move_: s.solo_ = s.get("solo_", 0) + 1

func draw_on() -> void:
	if dancing and out_now():
		# lights out: only their eyes, and you cannot tell what they are up to
		ui.draw_rect(Rect2(Vector2.ZERO, ui.size), Color("120a2c"))
		for s in S:
			var e := at(spot(s) + Vector3(0, 1.55, .3))
			var shut := fposmod(now * .9 + s.p.slot * .37, 1.0) < .08
			for d in [-1, 1]:
				if shut: continue
				ui.draw_circle(e + Vector2(d * 15, 0), 12, UI.CREAM, true, -1, true)
				ui.draw_circle(e + Vector2(d * 15 + 2, 1), 5, UI.INK, true, -1, true)
	if voting and not mine.has(me.p.slot) and S[lead] != me and not G.auto:
		for i in 4:
			if S[i] == me: continue
			var k: Array = KEYS[i]
			var c := at(Vector3(S[i].x, 0, 3.1)) + Vector2(0, 8)
			var w := UI.capw(G.cap(me.p, k), 34)
			UI.keycap(ui, G.cap(me.p, k), c - Vector2(w / 2, 0), 34)
	elif voting and S[lead] == me: tag(me, "Look innocent", Color("ffd84a"), 2.0)
