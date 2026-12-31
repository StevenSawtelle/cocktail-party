extends Parlor
## Spoons. Four cards each, all face up. Eight more ride round the table on a belt. Swap one of yours for whatever is in
## front of you. Four of a kind and you may take a spoon, and then so may everybody else. There is always one spoon too few.
## Nothing says that a spoon has gone: the cards keep moving, and it is up to you to notice. A spoon is a point, and
## getting the four is another. Reach for one too early and your hands are tied for a moment.
const SEAT := [Vector2(-7.7, 3.5), Vector2(-7.4, -1.9), Vector2(7.4, -1.9), Vector2(7.7, 3.5)]
const HAND := [Vector2(-3.4, 4.35), Vector2(-3.4, -2.5), Vector2(3.4, -2.5), Vector2(3.4, 4.35)]
const LOOP := [Vector2(-3.4, 2.4), Vector2(-5.5, .9), Vector2(-3.4, -.6), Vector2(0, -.6), Vector2(3.4, -.6), Vector2(5.5, .9), Vector2(3.4, 2.4), Vector2(0, 2.4)]
const MOST := 40           ## steps of the belt before anybody may grab
var hands := [[], [], [], []]      ## {c, n} each
var belt := []             ## {c, n}, in the order they ride
var turns := 0             ## how far the belt has gone
var since := 0.0           ## when it last moved
var beat_ := 1.0
var spoons_ := []
var arrows_ := []
var took := []             ## who has a spoon, first one first
var made := []             ## who got a four this round
var on_ := false           ## the round is running
var free := false          ## it has gone round long enough: anybody may grab

func _ready() -> void:
	shoves = false
	jumps = false
	scene(20.6, 13.2, 14.5, 15.0, Vector3(0, .4, .9))
	tags = false
	_begin()

func _play() -> void:
	await deal()
	level()
	hands = [[], [], [], []]
	belt = []
	on_ = false
	took.clear()
	_room()
	board = {}
	for i in 4:
		put(S[i], SEAT[i].x, SEAT[i].y)
		S[i].merge({still = true, big = 1.3, dx = -signf(SEAT[i].x) * .5, dz = .5, score = 0, few = false, card = "", quick_ = 0.0, fours = 0, sip_ = 0.0, hot = false, sel = 0, wait = 0.0}, true)
		S[i].g.mood = "idle"
	await countdown("Four of one number, any suit")
	live = true
	var n := int(tu("rounds"))
	for k in n: await _go(k, n)
	await wrap_up("That's the last spoon!")

static func four(h: Array) -> bool: return h.size() == 4 and h.all(func(q): return Cards.rank(q.c) == Cards.rank(h[0].c))

func _go(k: int, rounds_: int) -> void:
	seed(await N.agree("deal", randi()))
	took.clear()
	made.clear()
	for s in S: s.merge({seen = false, tied = 0.0}, true)
	on_ = false
	free = false
	turns = 0
	for h in hands: for q in h: q.n.queue_free()
	for q in belt: q.n.queue_free()
	hands = [[], [], [], []]
	belt = []
	var ranks := range(13)
	ranks.shuffle()
	var d := []
	for r in 6: for su in 4: d.append(ranks[r] + 13 * su)
	d.shuffle()
	# nobody starts with it done
	while range(4).any(func(i): return range(4).all(func(j): return Cards.rank(d[i * 4 + j]) == Cards.rank(d[i * 4]))): d.shuffle()
	for i in 24:
		var n := Cards.make(W, d[i], Vector3(0, 1.4, .85), .6)
		n.rotation.x = -1.05
		if i < 16: hands[i / 4].append({c = d[i], n = n})
		else: belt.append({c = d[i], n = n})
	for i in 4:
		S[i].sel = 0
		S[i].wait = randf_range(.5, 1.0)
		_sort(i)
	for q in spoons_.size(): spoons_[q].to = Vector3((q - 1) * .75, .56, 1.0)
	stands(k + 1, rounds_)
	Dress.say(top, "Last round" if k == rounds_ - 1 and k else "New cards" if k else "Four of a kind")
	G.sfx("card", .8)
	await wait(1.1)
	await N.meet("belt")
	Dress.say(top, "Swap for what you need")
	on_ = true
	beat_ = 1.0
	since = now
	var last := now
	var gone := -1.0
	while on_:
		await get_tree().process_frame
		if not N.boss: continue
		if gone < 0 and took: gone = now
		if gone > 0 and now - gone > tu("wake") or turns >= MOST + 14:
			N.tell("over")
			while on_: await get_tree().process_frame
			break
		if now - last > maxf(.5, tu("beat") * (1 - .006 * turns * tu("ramp"))):
			last = now
			# every third step one card drops off the end and a new one comes: something somebody is collecting
			var j := -1
			var c := 0
			if turns >= 5 and turns % 3 == 2:
				j = posmod([1, 5].pick_random() - turns - 1, 8)
				var want := []
				for h in hands: for q in h:
					var same: int = h.filter(func(o): return Cards.rank(o.c) == Cards.rank(q.c)).size()
					if same > 1: for x_ in same: want.append(Cards.rank(q.c))
				c = (want.pick_random() if want else randi() % 13) + 13 * (randi() % 4)
			N.tell("step", [turns + 1, j, c])
	# only now does anybody say what happened
	kick(.12)
	G.sfx("ding")
	Dress.say(top, "Spoons!")
	for s in S:
		# first to a spoon, second, third: it settles a tie
		s.quick_ += took.find(s.p.slot) if s.p.slot in took else 3
		var n := (1 if s.p.slot in took else 0) + (1 if s.p.slot in made else 0)
		s.score += n
		if s.p.slot in made: s.fours += 1
		s.hot = n == 0
		s.g.mood = "happy" if n else "sad"
		s.g.pop(9 if n else -9)
		pop(["No spoon", "Four! +1" if s.p.slot in made else "Spoon! +1", "Four and a spoon! +2"][n], s.x, s.z, G.loud(s.p) if n else Color("ff8d74"), .3)
		if s.p.human and n == 0: G.sfx("lose")
		G.buzz(s.p)
	await wait(2.4)
	for s in S:
		s.hot = false
		s.g.mood = "idle"

## Which card on the belt is in front of this seat.
func _front(i: int) -> int: return posmod(i * 2 - turns, 8)

func _sort(i: int) -> void:
	hands[i].sort_custom(func(a, b): return Cards.rank(a.c) < Cards.rank(b.c) if Cards.rank(a.c) != Cards.rank(b.c) else a.c < b.c)

func _can_grab(i: int) -> bool: return on_ and i not in took and took.size() < 3 and (free or not took.is_empty() or four(hands[i]))

func _use(s: Dictionary) -> void:
	var i: int = s.p.slot
	if on_ and now > s.tied: N.req("swap", [i, hands[i][s.sel].c, belt[_front(i)].c])

func _reach_(s: Dictionary) -> void:
	var i: int = s.p.slot
	if not on_ or i in took or now < s.tied: return
	if _can_grab(i): N.req("grab", [i])
	else:
		s.tied = now + 2.0
		s.g.pop(-6)
		G.sfx("lose", 1.5)
		pop("Not yet!", s.x, s.z, Color("ff8d74"))

func tick() -> void:
	if not on_: return
	for s in bots():
		if s.wait > now: continue
		var i: int = s.p.slot
		if _can_grab(i):
			# their own four they know about. Somebody else's spoon takes a while to notice
			if not s.get("seen", false):
				s.seen = true
				s.wait = now + (randf_range(.6, 1.3) if four(hands[i]) else randf_range(1.4, skill01(5.5, 3.2)))
			else:
				s.seen = false
				s.wait = now + .6
				N.req("grab", [i])
			continue
		s.seen = false
		if i in took and randf() < .7:
			s.wait = now + 1.0
			continue
		s.wait = now + randf_range(.25, skill01(1.1, .55))
		var h: Array = hands[i]
		var n := h.map(func(q): return h.filter(func(o): return Cards.rank(o.c) == Cards.rank(q.c)).size())
		var most: int = n.max()
		var goal := Cards.rank(h[n.find(most)].c)
		var least: int = range(4).filter(func(j): return Cards.rank(h[j].c) != goal).pick_random() if most < 4 else 0
		s.sel = least
		var f: int = Cards.rank(belt[_front(i)].c)
		# the right card, most of the time; now and then a bad one just to move things on
		if f == goal and randf() < skill01(.6, .93) or f != goal and randf() < .06:
			_use(s)
			s.wait = now + .5

var last_m := Vector2.ZERO
func _process(dt: float) -> void:
	super(dt)
	if on_ and not swept() and not G.auto: for s in locals():
		# the pointer picks a card up just by being over it
		var m := mouse_()
		if G.mouse(s.p) and m != last_m:
			last_m = m
			for j in 4: if m.distance_to(at(Vector3(HAND[s.p.slot].x + (j - 1.5) * 1.12, 1.1, HAND[s.p.slot].y))) < 42 and s.sel != j:
				s.sel = j
				G.sfx("blip")
		var w := way(s)
		if w in [0, 1]:
			s.sel = posmod(s.sel + (1 if w else -1), 4)
			G.sfx("blip")
		elif pressed(s, "power"): _reach_(s)
		elif tapped(s): _use(s)
	for i in 4:
		for j in hands[i].size():
			var q: Dictionary = hands[i][j]
			if not is_instance_valid(q.n): continue
			var up_: bool = on_ and j == S[i].sel and S[i].p.human
			var to := Vector3(HAND[i].x + (j - 1.5) * 1.12, .84 + (.55 if up_ else 0.0) + j * .004, HAND[i].y)
			q.n.position = q.n.position.lerp(to, minf(1, dt * 13))
			q.n.scale = q.n.scale.lerp(Vector3.ONE * .6, minf(1, dt * 13))
	for j in belt.size():
		var q: Dictionary = belt[j]
		if not is_instance_valid(q.n): continue
		var p: Vector2 = LOOP[posmod(j + turns, 8)]
		q.n.position = q.n.position.lerp(Vector3(p.x, .86, p.y), minf(1, dt * 9))
		q.n.scale = q.n.scale.lerp(Vector3.ONE * .58, minf(1, dt * 13))
	for q in spoons_: if is_instance_valid(q.n): q.n.position = q.n.position.lerp(q.to, minf(1, dt * 14))
	for i in arrows_.size(): if is_instance_valid(arrows_[i]): arrows_[i].visible = on_

func allow(n: String, a: Array) -> bool:
	if n == "grab": 
		if _can_grab(a[0]): N.tell("spoon", [a[0]])
		return false
	if n == "swap":
		# only if both cards are still where they were when you pressed
		return on_ and belt[_front(a[0])].c == a[2] and hands[a[0]].any(func(q): return q.c == a[1])
	return super(n, a)

func on_ev(n: String, a: Array) -> void:
	super(n, a)
	match n:
		"step":
			if not on_: return
			turns = a[0]
			since = now
			G.sfx("tick", .8)
			if a[1] >= 0:
				var old: Node3D = belt[a[1]].n
				var tw := create_tween()
				tw.tween_property(old, "position", old.position + Vector3(signf(old.position.x) * 3, -2.5, 0), .3).set_ease(Tween.EASE_IN)
				tw.tween_callback(old.queue_free)
				var side_: float = signf(LOOP[posmod(int(a[1]) + turns, 8)].x)
				var n_new := Cards.make(W, int(a[2]), Vector3(side_ * 5.5, 5.0, .9), .6)
				n_new.rotation.x = -1.05
				belt[a[1]] = {c = int(a[2]), n = n_new}
				G.sfx("card", 1.3)
			if turns >= MOST and not free:
				free = true
				Dress.say(top, "Just grab one!")
				G.sfx("ding", .8)
		"swap":
			var i: int = a[0]
			var f := _front(i)
			var h: Array = hands[i]
			for j in 4: if h[j].c == a[1]:
				var was: Dictionary = h[j]
				h[j] = belt[f]
				belt[f] = was
				break
			_sort(i)
			S[i].g.pop(5)
			G.sfx("card", 1.2)
			if four(h) and i not in made: made.append(i)
		"over": on_ = false
		"spoon":
			if a[0] in took or took.size() >= 3: return
			var s: Dictionary = S[a[0]]
			var q: Dictionary = spoons_[took.size()]
			took.append(a[0])
			q.to = Vector3(s.x - signf(s.x) * 1.0, 1.9, s.z + .5)
			# no cheer, no sound: only the hands of whoever took it know
			if s in locals(): G.buzz(s.p)
			if took.size() >= 3: on_ = false

func pack(s: Dictionary) -> Array: return [s.get("sel", 0)]
func _ghost(s: Dictionary, dt: float) -> void:
	var r := N.read(s.p.slot, dt)
	if r: s.sel = int(r[1][0])

func arrow(_s: Dictionary, _c: Color) -> void: pass

func draw_on() -> void:
	if not on_ or wet_: return
	for s in locals():
		var i: int = s.p.slot
		var a := at(Vector3(HAND[i].x + (s.sel - 1.5) * 1.12, 1.4, HAND[i].y - .95)) + Vector2(0, sin(now * 7) * 3)
		ui.draw_colored_polygon(PackedVector2Array([a + Vector2(-18, -18), a + Vector2(18, -18), a + Vector2(0, 9)]), UI.INK)
		ui.draw_colored_polygon(PackedVector2Array([a + Vector2(-11, -14), a + Vector2(11, -14), a + Vector2(0, 2)]), G.colour(s.p))

func _room() -> void:
	Places.cookhouse(W, cam)
	var g := Kit.grp(W)
	table("0f7f7a", "8a3a1a", 7.0, .72, .9)
	# the belt: a track, with a tray in front of each of you
	for q in [[1.0, Kit.INK, .425], [.92, "5a2a74", .43], [.12, Kit.INK, .435], [.04, "0f7f7a", .44]]:
		var deep: float = lerpf(1.1, 4.5, q[0])
		Kit.add(g, Kit.extrude(Kit.rrect(lerpf(8.4, 12.3, q[0]), deep, deep * .49), 0), Kit.flat(q[1]), Vector3(0, q[2], .9), 1.0, {line = 0.0, rx = -PI / 2})
	for i in 4:
		var c := G.colour(S[i].p)
		var p: Vector2 = LOOP[i * 2]
		for q in [[1.5, 1.72, Kit.INK, .45], [1.36, 1.58, c, .455]]: Kit.add(g, Kit.extrude(Kit.rrect(q[0], q[1], .2), 0), Kit.flat(q[2]), Vector3(p.x, q[3], p.y), 1.0, {line = 0.0, rx = -PI / 2})
	Kit.trim(g)
	Kit.bake(g)
	arrows_.clear()
	for q in [[-1.7, -.6, 0.0], [1.7, -.6, 0.0], [1.7, 2.4, PI], [-1.7, 2.4, PI]]:
		var n := Kit.grp(W, q[0], .46, q[1])
		n.rotation.y = q[2]
		Kit.add(n, Kit.extrude(Kit.poly([[-.25, -.32], [.0, -.32], [.32, 0], [.0, .32], [-.25, .32], [.07, 0]]), 0), Kit.flat("ffb81c"), Vector3.ZERO, 1.0, {line = 0.0, rx = -PI / 2})
		arrows_.append(n)
	spoons_.clear()
	for i in 3:
		var n := Kit.grp(W, (i - 1) * .75, .56, 1.0)
		var b := Kit.grp(n)
		b.rotation.x = -1.35
		Kit.add(b, Kit.extrude(Kit.bez(-.07, -1.05, [[.07, -1.05], [.05, .2], [.36, .3, .36, 1.0, 0, 1.05], [-.36, 1.0, -.36, .3, -.05, .2]]), .12), Kit.flat("ffd84a"), Vector3(0, 0, .1), .66, {line = .0034})
		Kit.paper(b, Kit.ell(.17, .27, 20), "d98a2c", Vector3(0, .49, .17), {s = .66})
		spoons_.append({n = n, to = Vector3((i - 1) * .75, .56, 1.0)})
