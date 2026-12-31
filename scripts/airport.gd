class_name Airport
## Board three: Cocktail Party International. In through check-in, up the escalator, through the tunnel, onto the plane,
## and down the slide. The plane does not wait: three calls and it leaves with whoever is aboard.
## id: [x, z, height, kind, next...]. Every kind is in way.gd.
const NAME := "Cocktail Party International"
const ABOUT := "Check in, climb aboard, and slide out before the plane takes off. Or don't."
static var MAP := _map()
static func _map() -> Dictionary:
	var m := {}
	# check-in, along the front of the hall
	Way.run(m, range(0, 11), "STVTLTHTBTE", 4.0, -50.6, 0, 12.4)
	m[11] = [-53.8, 6.4, 0, "T", 12]
	m[12] = [-55.0, -.6, 0, "G", 13]
	m[10].append(11)
	# the departures lounge, upstairs
	Way.run(m, range(13, 22), "TLTVETHBT", -39.2, 3.4, 5, -8.0)
	m[21].append(22)
	m[21].append(90)
	m[13].append(80)
	# down the tunnel and along the aisle
	m[22] = [10.6, -8.6, 5, "T", 23]
	Way.run(m, range(23, 29), "MLTEHM", 18.6, 45.8, 5, -8.6, .0)
	m[28].append(29)
	# across the tarmac and home
	m[29] = [54.4, 5.6, -1.6, "T", 30]
	Way.run(m, range(30, 37), "BTLTEVT", 50.0, 17.6, -1.6, 12.2)
	m[36].append(37)
	m[37] = [10.8, 12.6, 0, "G", 0]
	# the baggage belt, the control tower and the back stairs
	Way.run(m, range(70, 74), "TEMT", -21.6, -44.4, .7, 5.4, .0)
	m[4].append(70)
	m[73].append(11)
	m[80] = [-51.6, -13.2, 12, "E", 81]
	m[81] = [-46.0, -12.2, 12, "M", 72]
	m[90] = [5.0, 4.4, 0, "V", 0]
	return m
const PRIZES := [3, 7, 9, 15, 18, 19, 31, 33, 36, 71, 81]
const FIRST := [[7, 18], [5, 15], [9, 19]]
const ROUTES := {5: "Through the hall", 70: "Baggage belt", 14: "Departures", 80: "Control tower", 22: "Board the plane", 90: "Back stairs"}
const TOLLS := {22: 3}
const TOLL_NAMES := {22: "A plane ticket"}
const TILL := ""
const HELLO := ["air", Vector3(-10, 0, 8)]
const FORK := "air_fork"
const WIDE := [Vector3(-1, 0, -3), 134.0]
## how you get from one space to another where there is no road
const RIDES := {"12-13": "escalator", "13-80": "ladder", "81-72": "zip", "28-29": "slide", "21-90": "stairs", "70-71": "belt", "71-72": "belt", "72-73": "belt", "4-70": "hop", "73-11": "hop", "21-22": "walk", "22-23": "walk", "36-37": "hop", "23-24": "walk", "24-25": "walk", "25-26": "walk", "26-27": "walk", "27-28": "walk"}
const PLANE := [23, 24, 25, 26, 27, 28]
const BELT := [70, 71, 72, 73]
const FIELD := [29, 30, 31, 32, 33, 34, 35, 36]
const CALLS := 3

static func pos(id: int) -> Vector3: return Vector3(MAP[id][0], MAP[id][2], MAP[id][1])
static func wet(_id: int) -> bool: return false
static func kind(id: int) -> String: return MAP[id][3]
static func next(id: int) -> Array: return MAP[id].slice(4)
static func steps(from: int, to: int) -> int: return Way.count(Airport, from, to)
## Road and arrows: dark on the pale hall, pale everywhere else.
static func road_of(a: int, b: int) -> Array: return ["3a1a4e", "ffb81c"] if pos(a).y < 1 and pos(a).y > -.5 and pos(b).y < 1 else ["fff0d0", "e0480f"]

## The ladder up the tower, the wire down from it, the back stairs: built and ridden from the same numbers.
const LADDER := [Vector3(-41.65, 5.02, -9.45), Vector3(-42.75, 12.0, -10.13)]
const WIRE := [Vector3(-46.6, 16.3, -8.6), Vector3(-34.6, 4.2, .4)]
const HANG := 2.7
const STAIR := [Vector3(5, 5, -3.86), Vector3(5, 0, 2.0)]
static func slide() -> Array: return Way.curve([Vector3(48.5, 5.3, -5.0), Vector3(48.5, 5.0, -3.4), Vector3(48.5, 1.2, 1.4), Vector3(48.5, -1.1, 4.6), Vector3(48.5, -1.28, 6.0)], 5)

## The line you follow on a ride.
static func ride(a: int, b: int) -> Array:
	var p := pos(a)
	var q := pos(b)
	match "%d-%d" % [a, b]:
		"12-13": return [p, Vector3(-55.7, .1, -4.4), Vector3(-55.7, .1, -6.6), Vector3(-53.4, .5, -6.6), Vector3(-45.2, 5.3, -6.6), Vector3(-42.6, 5.2, -6.8), q]
		"13-80": return [p] + Way.climb(LADDER[0], LADDER[1]) + [Vector3(-46.0, 12.3, -9.8), Vector3(-50.0, 12.3, -10.4), q]
		"81-72": return [p] + Way.even(WIRE, 1.2).slice(1, -2).map(func(k): return k - Vector3(0, HANG, 0)) + [q]
		"28-29": return [p, Vector3(48.5, 5.1, -6.4)] + slide().map(func(k): return k + Vector3(0, .15, 0)) + [Vector3(48.7, -1.4, 7.6), Vector3(51.6, -1.4, 7.8), q]
		"21-90": return [p] + Way.tread(STAIR[0], STAIR[1], 8) + [q]
	return [p, q]

# ---------- each round ----------
static func fresh() -> Dictionary: return {calls = 0, gone = 0}

## Every plane has a number and a colour of its own.
const FLIGHTS := [[62, "f03a22"], [75, "0fa39a"], [18, "8a4cc4"], [40, "ff6f9c"], [99, "2f6fd8"]]
static func flight(st: Dictionary) -> int: return FLIGHTS[int(st.get("gone", 0)) % FLIGHTS.size()][0]

static func begin(_n: int, p: Dictionary, st: Dictionary) -> String:
	st.calls += 1
	show(p, st)
	var left: int = CALLS - st.calls
	return ("Flight %d leaves tonight" if left > 1 else "Flight %d leaves soon" if left == 1 else "Flight %d: final call") % flight(st)

## At the end of a round the third call means it goes.
static func after(b: Node, st: Dictionary) -> void: if st.calls >= CALLS: await _leave(b, st)

static func show(p: Dictionary, st: Dictionary) -> void:
	p.board.text = Words.t("Flight %d") % flight(st)
	var c: String = FLIGHTS[int(st.get("gone", 0)) % FLIGHTS.size()][1]
	for m in p.paint: m.material_override = Kit.flat(c)
	for i in p.lamps.size():
		p.lamps[i].visible = i % CALLS < st.calls

static func move(p: Dictionary, t: float, _dt: float) -> void:
	for i in p.stairs.size():
		var u := fposmod(i / float(p.stairs.size()) + t * .07, 1.0)
		# a step comes up out of the comb at the bottom and goes in under the one at the top
		var top: float = lerpf(.12, 4.94, u)
		var low := maxf(.03, top - .5)
		p.stairs[i].position = Vector3(lerpf(-53.7, -45.06, u), low, -6.6)
		p.stairs[i].scale.y = (top - low) / .5
	for i in p.arrows.size(): p.arrows[i].position.x = -19.3 - fposmod(i * 3.35 + t * 1.6, 26.8)
	for i in p.bags.size():
		var x := -16.1 - fposmod(i * 8.25 + 2.4 + t * 1.6, 33.0)
		p.bags[i].position = Vector3(x, .75, 2.6)
		p.bags[i].scale = Vector3.ONE * 1.25
	p.sock.rotation.y = sin(t * .7) * .3
	p.dish.rotation.y = t * .8
	for i in p.blink.size(): p.blink[i].visible = fmod(t + i * .5, 1.0) < .5

# ---------- what happens on the "!" spaces ----------
const EVENTS := {10: "Random search", 17: "Gate change", 26: "Wheels up", 34: "Runaway train", 71: "Baggage slide", 80: "Air traffic control"}
static func event(b: Node, i: int, id: int, st: Dictionary) -> void:
	match id:
		10: await _search(b, i)
		17: await _gates(b, i)
		26: await _leave(b, st)
		34: await _train(b, i)
		71: await _bags(b, i)
		80: await _tower(b, i)

## The scanner goes off for whoever is carrying the most.
static func _search(b: Node, i: int) -> void:
	b._say("Random search", "Whoever carries the most hands over half")
	var l := range(G.players.size())
	l.sort_custom(func(x, y): return G.players[x].tips > G.players[y].tips)
	var k: int = l[0]
	b._follow(k)
	G.sfx("ding", .6)
	await b.wait(.9)
	# a hoop of light goes down over them and up again
	Way.it("hoop", ["air"])
	var n := Kit.grp(b.world)
	Kit.add(n, Kit.lathe([[1.9, -.14], [2.15, -.14], [2.15, .14], [1.9, .14], [1.9, -.14]], 40), Kit.flat("ffd84a"), Vector3.ZERO, 1.0, {line = .0036})
	Way.made()
	var low: Vector3 = b.g[k].position + Vector3(0, .15, 0)
	n.position = low + Vector3(0, 3.4, 0)
	for q in 3:
		G.sfx("ding", .5 + q * .1)
		var tw := b.create_tween()
		tw.tween_property(n, "position:y", low.y + (0.0 if q % 2 == 0 else 3.4), .38).set_trans(Tween.TRANS_SINE)
		await tw.finished
	n.queue_free()
	Fx.burst(b.world, low + Vector3(0, 1.6, 0), ["ffd84a", "f03a22"], 14, 6.0, .2)
	G.sfx("hit")
	var lose: int = G.players[k].tips / 2
	if k == i:
		# caught red-handed: it goes to the others
		b.take(k, lose)
		b._say("%s sets it off" % G.players[k].name, "The others share %d tips" % lose)
		var each := ceili(lose / (G.players.size() - 1.0))
		for q in G.players.size(): if q != k: b.give(q, each)
	else:
		b.take(k, lose)
		await b.wait(.5)
		b._follow(i)
		b.give(i, lose)
		b._say("%s sets it off" % G.players[k].name, "%s pockets %d tips" % [G.players[i].name, lose])
	await b.wait(1.4)

## Everybody was at the wrong gate.
static func _gates(b: Node, _i: int) -> void:
	b._say("Gate change", "Everybody swaps places")
	var turn_: int = await N.agree("gates", 1 + randi() % 3)
	G.sfx("ding", 1.2)
	b._wide()
	await b.wait(1.2)
	var was := G.players.map(func(p): return p.pos)
	for k in G.players.size(): G.players[k].pos = was[(k + turn_) % G.players.size()]
	G.sfx("whoosh")
	var last: Tween
	for k in G.players.size(): last = b._hop(b.g[k], b._stand(k), 1.1, 9.0 + k)
	await last.finished
	G.sfx("land")
	b._settle()
	await b.wait(.9)

## Three calls, or somebody presses the button: it goes, with everybody who is on it.
static func _leave(b: Node, st: Dictionary) -> void:
	st.calls = 0
	var on: Array = b.on(PLANE)
	var plane: Node3D = b.parts.plane
	b._look(Vector3(34, 5, -5), 62.0)
	b._say("Flight %d is leaving" % flight(st), "Everyone aboard flies to a golden shaker" if on else "Nobody made it")
	G.say("wheels")
	G.sfx("ding", 1.1)
	show(b.parts, st.merged({calls = CALLS}, true))
	await b.wait(1.7)
	G.sfx("whoosh", .5)
	b.parts.slide.visible = false
	var from: Array = on.map(func(k): return b.g[k].position)
	var go := func(u: float) -> void:
		plane.position = Vector3(u * u * 110, maxf(0, u - .35) * 34, 0)
		plane.rotation.z = maxf(0, u - .3) * .3
		# its shade runs along the ground after it, and shrinks as it climbs
		b.parts.under.position.x = plane.position.x
		b.parts.under.visible = u < .85
		for q in on.size(): b.g[on[q]].position = plane.transform * from[q]
	var tw := b.create_tween()
	tw.tween_method(go, 0.0, 1.0, 2.3)
	await tw.finished
	plane.visible = false
	for k in on: b.g[k].visible = false
	st.gone = int(st.get("gone", 0)) + 1
	show(b.parts, st)
	if on:
		# out they go, three steps short of a shaker
		var goal: int = b.near(on[0])
		var spots := MAP.keys().filter(func(q): return steps(q, goal) == 3 and not q in PLANE)
		var to: int = await N.agree("drop", spots.pick_random())
		for k in on: G.players[k].pos = to
		b._look(pos(to), 34.0)
		await b.wait(.6)
		b._say("Mind your step", "%s from the golden shaker" % "3 steps")
		G.sfx("whoosh", .8)
		var last: Tween
		for k in on:
			var g: Garnish = b.g[k]
			var end: Vector3 = b._stand(k)
			var c := _chute(b.world, G.colour(G.players[k]))
			g.position = end + Vector3(0, 17, 0)
			g.visible = true
			g.air = true
			last = b.create_tween()
			last.tween_method(func(u: float):
				g.position = end + Vector3(sin(u * 9 + k) * 1.2 * (1 - u), 17 * (1 - u), 0)
				c.position = g.position + Vector3(0, 2.6, -.1)
				c.rotation.z = sin(u * 9 + k + 1) * .16 * (1 - u), 0.0, 1.0, 2.1)
			last.tween_callback(func():
				g.air = false
				g.pop(-10)
				G.sfx("land")
				var t2 := c.create_tween()
				t2.tween_property(c, "scale", Vector3(1.4, .05, 1), .25)
				t2.tween_callback(c.queue_free))
		await last.finished
		await b.wait(.8)
	# and back it comes for the next lot
	b._look(Vector3(30, 5, -5), 74.0)
	b._say("Flight %d is landing" % flight(st))
	G.sfx("whoosh", .7)
	plane.visible = true
	var down := func(u: float) -> void:
		# down from high on the left, already clear of the building by the time it is low
		var v := 1.0 - u
		var far := maxf(0, v - .3) / .7
		plane.position = Vector3(far * far * -74, v * 36, 0)
		plane.rotation.z = far * -.2
		b.parts.under.position.x = plane.position.x
		b.parts.under.visible = v < .42
	down.call(0.0)
	var t3 := b.create_tween()
	t3.tween_method(down, 0.0, 1.0, 2.2).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)
	await t3.finished
	b.parts.slide.visible = true
	G.sfx("land")
	b._settle()
	await b.wait(.4)

static func _chute(w: Node3D, c: Color) -> Node3D:
	var n := Kit.grp(w)
	for d in [-1.7, -.6, .6, 1.7]: Kit.stick(n, Vector2(0, -1.6), Vector2(d, 1.6), .04, .04, Kit.INK)
	Kit.add(n, Kit.extrude(Kit.bez(-2.4, 1.5, [[-2.3, 3.4, -1.1, 4.0, 0, 4.0], [1.1, 4.0, 2.3, 3.4, 2.4, 1.5], [2.0, 1.95, 1.6, 1.95, 1.2, 1.5], [.8, 1.95, .4, 1.95, 0, 1.5], [-.4, 1.95, -.8, 1.95, -1.2, 1.5], [-1.6, 1.95, -2.0, 1.95, -2.4, 1.5]]), .3), Kit.flat(c), Vector3.ZERO, 1.0, {line = .0036})
	Kit.paper(n, Kit.bez(-1.2, 1.55, [[-1.1, 3.0, -.5, 3.8, 0, 3.9], [.5, 3.8, 1.1, 3.0, 1.2, 1.55], [.8, 1.95, .4, 1.95, 0, 1.55], [-.4, 1.95, -.8, 1.95, -1.2, 1.55]]), "fff0d0", Vector3(0, 0, .17))
	return n

## The luggage train goes home without its driver, and takes the whole row with it.
static func _train(b: Node, i: int) -> void:
	var n: Node3D = b.parts.train
	var home: Vector3 = n.position
	b._say("Runaway train", "Everyone on the tarmac is swept to check-in")
	b._look(Vector3(34, -1, 9), 58.0)
	G.sfx("whoosh", .6)
	await b.wait(1.3)
	var on: Array = b.on(FIELD).filter(func(k): return not b.spared(k))
	var tw := b.create_tween()
	var left := on.duplicate()
	var safe: Array = b.on(FIELD).filter(func(k): return not k in on)
	# out of its bay and along the row, up on top of the spaces. It stops at the pavement, and then rolls back
	var roll := func(x: float):
		n.position = Vector3(x, lerpf(-1.6, -.77, smoothstep(60, 57, x)), lerpf(12.2, 9.0, smoothstep(53, 60, x)))
		for k in safe:
			var q: Vector3 = b._stand(k)
			b.g[k].position = q + Vector3(0, 5.0 * smoothstep(9.5, 7.0, absf(q.x - x - 3.4)), 0)
	tw.tween_method(func(x: float):
		roll.call(x)
		for k in left.duplicate():
			if b.g[k].position.x > x - 3:
				left.erase(k)
				G.sfx("hit", .9)
				G.sfx("step")
				b.g[k].mood = "sad"
				Fx.burst(b.world, b.g[k].position + Vector3(0, 1, 0), ["ffd84a", "fff0d0"], 12, 6.0, .2)
				b._hop(b.g[k], pos(37) + Vector3(randf() * 2 - 1, .6, randf() * 1.4), 1.0, 8.0), 60.0, 19.4, 2.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await tw.finished
	G.sfx("hit", .6)
	for k in on: G.players[k].pos = 37
	b._look(pos(37), 36.0)
	await b.wait(.5)
	var back := b.create_tween()
	back.tween_method(roll, 19.4, 60.0, 1.7).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await b.wait(.4)
	b._settle()
	for k in on:
		if k == i: b.give(k, 5)
		else: b.fine(k, 3)
	if on: b._say("All off at check-in", "%s was driving, and earns 5 tips" % G.players[i].name)
	await b.wait(1.4)
	n.position = home

## The chute opens and does not stop.
static func _bags(b: Node, i: int) -> void:
	b._say("Baggage slide", "Suitcases sweep the belt clear")
	b._look(Vector3(-34, 1, 4), 48.0)
	G.sfx("ding", .7)
	await b.wait(1.1)
	var on: Array = b.on(BELT).filter(func(k): return k == i or not b.spared(k))
	var heap := []
	Way.it("loose suitcases", ["belt", "curtain", "air"])
	for k in 16:
		var n := _case(b.world, k)
		n.visible = false
		heap.append(n)
	Way.made()
	var left := on.duplicate()
	var tw := b.create_tween()
	tw.tween_method(func(x: float):
		# two rows, bounding along. Each one comes out through the curtain and is gone by the end of the belt
		for k in heap.size():
			var row: int = k % 2
			var u := x + (k / 2) * 3.1 + row * 1.4
			var out_ := smoothstep(-19.4, -22.0, u)
			heap[k].visible = u < -16.4 and u > -46.3
			heap[k].scale = Vector3.ONE * maxf(.01, 1.36 * smoothstep(-46.3, -44.6, u))
			heap[k].position = Vector3(u, 1.46 + out_ * absf(sin(u * .42 + row * 1.3)) * 1.4, 4.5 + row * 1.7)
			heap[k].rotation.z = out_ * sin(u * .42 + row) * .16
		for k in left.duplicate():
			if b.g[k].position.x > x:
				left.erase(k)
				G.sfx("hit")
				b._hop(b.g[k], pos(11) + Vector3(randf() * 2 - 1, .6, randf()), .9, 6.0), -16.0, -70.0, 2.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await tw.finished
	for n in heap: n.queue_free()
	for k in on: G.players[k].pos = 11
	b._look(pos(11), 34.0)
	b._settle()
	await b.wait(.6)
	b._say("Finders keepers", "%s keeps what falls out" % G.players[i].name)
	for k in on: if k != i: b.fine(k, 3)
	b.give(i, 6)
	await b.wait(1.3)

## Up here, you say who goes where.
static func _tower(b: Node, i: int) -> void:
	b._say("Air traffic control", "%s can swap places with anybody" % G.players[i].name)
	var k: int = await b.pick(i, "Swap with who?", true, func(o): return o.filter(func(q): return b.gap(q) < b.gap(i)))
	if k < 0:
		b._say("%s stays put" % G.players[i].name)
		await b.wait(.8)
		return
	await b.trade(i, k)

# ---------- the building ----------
static func _case(w: Node3D, i: int) -> Node3D:
	var n := Kit.grp(w)
	var c: Array = [["f03a22", "fff0d0"], ["ffb81c", "8f1030"], ["0fa39a", "fff0d0"], ["ff6f9c", "7d0f2c"], ["4a7bf0", "ffd84a"]][i % 5]
	Kit.add(n, Kit.extrude(Way.block(1.5, 1.06, .2), .6), Kit.flat(c[0]), Vector3(0, .53, 0), 1.0, {line = .0034})
	for x in [-.42, .42]: Kit.add(n, Kit.extrude(Kit.rrect(.16, 1.07, .03), .63), Kit.flat(c[1]), Vector3(x, .53, 0), 1.0, {line = 0.0})
	Kit.add(n, Kit.extrude(Kit.arc(.3, .1, 0, PI), .14), Kit.flat(Kit.INK), Vector3(0, 1.05, 0), 1.0, {line = 0.0})
	Kit.bake(n)
	return n

static func build(w: Node3D) -> Dictionary:
	Way.fresh_()
	var g := Kit.grp(w)
	var m := Sets.mover(w)
	var out := {lamps = []}
	_ground(g, m)
	_hall(g, out, w)
	_lounge(g, out, w, m)
	_tower_up(g, out, w)
	_field(g, out, w)
	Way.roads(g, Airport)
	Way.settle(w)
	Kit.bake(g)
	_plane(w, out)
	var spaces := {}
	for id in MAP:
		Way.it("space %d" % id)
		spaces[id] = Way.space(out.plane if id in PLANE else w, pos(id), kind(id))
	out.spaces = spaces
	Kit.done()
	out.paint = out.hull.get_children().filter(func(q): return q is MeshInstance3D and q.material_override == Kit.flat("f03a22"))
	return out

## Everything round the outside: desert, a road with cars on it, a runway, a car park.
static func _ground(g: Node3D, m: Sets.Mover) -> void:
	Way.it("~sand")
	Way.lay(g, Way.rect(-190, -130, 190, 90, 1), "ef8a3c", -1.75)
	Way.mark(-1.75, Way.rect(-190, -130, 190, 90, 1))
	# dunes painted on the sand, wide and quiet
	for q in [[-95, -30, 34, 9], [92, 30, 30, 8], [-20, -62, 46, 8], [84, -44, 30, 9], [-92, 22, 22, 7], [36, -74, 40, 7]]: Way.lay(g, Kit.ell(q[2], q[3], 48), "f49a4c", -1.73, Vector2(q[0], q[1]))
	# the runway goes by at the back
	Way.lay(g, Way.rect(-190, -52, 190, -36, .5), Kit.INK, -1.70)
	Way.lay(g, Way.rect(-190, -51.4, 190, -36.6, .5), "5a3a70", -1.68)
	for i in 24: Way.lay(g, Kit.rrect(7, .8, .1), "fff0d0", -1.66, Vector2(-138 + i * 12, -44))
	# a road along the front, with a kerb
	Way.lay(g, Way.rect(-190, 21, 190, 35, .5), Kit.INK, -1.70)
	Way.lay(g, Way.rect(-190, 21.6, 190, 34.4, .5), "4a2a5e", -1.68)
	for i in 26: Way.lay(g, Kit.rrect(5, .5, .1), "ffb81c", -1.66, Vector2(-150 + i * 12, 28))
	for q in [[-66, 25, "f03a22", 1], [-8, 25, "0fa39a", 1], [30, 31, "ff6f9c", -1], [70, 25, "ffb81c", 1], [-40, 31, "fff0d0", -1]]:
		Way.it("car %d" % q[0], ["air"])
		var c := Kit.grp(m, q[0], -1.6, q[1])
		_car(c, q[2])
		c.scale = Vector3(-1 if q[3] < 0 else 1, 1, 1)
		m.add(c, "drift", 100, 7.0 * q[3])
	# planting: palms, cacti and rocks, with their shade on the sand
	for q in [[-68, -4, 1.7], [-72, 8, 1.3], [-66, -24, 1.9], [-30, -29, 1.6], [-8, -30, 1.8], [78, 10, 1.6], [82, -21, 1.8], [70, -31.5, 1.5], [18, -31, 1.5], [44, -31, 1.7], [-64, 16, 1.1]]:
		Way.it("palm %d" % q[0])
		palm(g, Vector3(q[0], -1.74, q[1]), q[2], "d4702a")
	for q in [[-76, -16, 1.6], [84, 0, 1.5], [-60, -31, 1.4], [30, -30, 1.3], [78, 18.4, 1.2], [58, -31.5, 1.4]]:
		Way.it("cactus %d" % q[0])
		Way.shade(g, q[0], -1.74, q[1], 2.0 * q[2], .8 * q[2], "d4702a")
		Sets.cactus(g, Vector3(q[0], -1.74, q[1]), q[2] * 1.3)
	for q in [[-70, 2, 2.0], [77, 4, 1.7], [-58, -26, 1.5], [78, -22, 2.4], [-20, -32, 1.6]]:
		Way.it("rock %d" % q[0])
		Way.shade(g, q[0], -1.74, q[1], q[2] * 1.3, q[2] * .8, "d4702a")
		Way.dome(g, Vector3(q[0], -1.74, q[1]), q[2], q[2] * .7, "c4402a", "7a1f2c")

static func palm(g: Node3D, p: Vector3, s: float, dark: String) -> void:
	Way.shade(g, p.x + 1.0, p.y, p.z, 2.6 * s, 1.0 * s, dark)
	var n := Kit.grp(g, p.x, p.y, p.z)
	n.scale = Vector3.ONE * s
	Props.cut(n, Kit.bez(-.3, 0, [[.34, 0], [.3, 2, .5, 3.6, .9, 5.2], [.56, 5.3], [.1, 3.6, -.1, 2, -.3, 0]]), ["b0602a", "5e2418"], Vector3.ZERO, .3, {inset = .07})
	for i in 7:
		var a: float = [-.5, .1, .7, 1.57, 2.4, 3.05, 3.6][i]
		var f := 1.0 if a < 1.6 else -1.0
		Props.cut(n, Kit.bez(0, f * -.16, [[.8, f * .55, 1.7, f * .3, 2.7, f * -.75], [1.7, f * -.32, .8, f * -.2, 0, f * -.24]]), ["2f9a5a", "0f5a48"] if i % 2 else ["4fb84a", "1f6a3a"], Vector3(.72, 5.2, .1 + i * .07), .06, {rz = a, inset = .05})

static func _car(n: Node3D, c: String) -> void:
	Way.lay(n, Kit.ell(3.4, 1.3, 30), "2f1840", .05, Vector2(.4, .3))
	Props.cut(n, Kit.bez(-3.2, .5, [[-3.4, 1.4, -3.0, 1.6, -2.0, 1.6], [-1.4, 2.6, -1.0, 2.8, .1, 2.8], [1.1, 2.8, 1.4, 2.5, 1.9, 1.6], [3.0, 1.55, 3.4, 1.3, 3.3, .5]]), c, Vector3.ZERO, 2.0, {inset = .1})
	Kit.paper(n, Kit.poly([[-1.5, 1.65], [-1.0, 2.45], [-.1, 2.5], [-.1, 1.65]]), "0b4a58", Vector3(0, 0, 1.03))
	Kit.paper(n, Kit.poly([[.14, 1.65], [.14, 2.5], [.95, 2.45], [1.4, 1.65]]), "0b4a58", Vector3(0, 0, 1.03))
	Kit.paper(n, Kit.rrect(5.6, .16, .06), "fff0d0", Vector3(0, 1.1, 1.04))
	for x in [-2.0, 2.0]:
		Kit.add(n, Kit.extrude(Kit.ell(.6, .6, 22), .3), Kit.flat(Kit.INK), Vector3(x, .55, .95), 1.0, {line = 0.0})
		Kit.paper(n, Kit.ell(.27, .27, 18), "fff0d0", Vector3(x, .55, 1.12))
	Kit.bake(n)

## A floor with a step back at its far left corner.
static func _ell(x0: float, back: float, z0: float, x1: float, z1: float, r: float) -> PackedVector2Array:
	return Geometry2D.merge_polygons(Way.rect(x0, z0, x1, z1, r), Way.rect(x0, back, -38.0, z0 + 6, r))[0]

## Downstairs: a pale terrazzo floor, the belt, the scanner, and the shops along the back wall.
static func _hall(g: Node3D, out: Dictionary, w: Node3D) -> void:
	var F := "ffe6bd"
	var D := "dcae7c"
	# pavement, then the floor of the hall
	Way.it("hall", ["~sand"])
	Way.floor_(g, _ell(-60.4, -10.3, -6, 15.0, 20.4, 1.6), -.8, .95, "c9563a", "ffb81c", "7d1f34", .4)
	Way.floor_(g, _ell(-59, -9.1, -5, 13.8, 18.0, 1.2), 0, .8, F, "0fa39a", "0b5f66", .5)
	Way.it("~pattern")
	Sets.scatter(g, Rect2(-55, -1.5, 65, 15.5), 66, ["f6cf98", "fff6df", "f7bf8e"], func(p): return Vector3(p.x, .03, p.y), true, 1.1, 21)
	# a bed of plants along the kerb, low enough to see over
	for x in [-54, -43, -32, -21, -10]:
		Way.it("planter %d" % x)
		Way.shade(g, x, 0, 17.0, 3.2, .6, D)
		for k in 9:
			var a := (k - 4) * .1
			Kit.add(g, Kit.extrude(Kit.bez(-.2, 0, [[-.34, .7, -.2, 1.2, 0, 1.5], [.2, 1.2, .34, .7, .2, 0]]), .1), Kit.flat(["4fb84a", "1f7a4a", "8fd04a"][k % 3]), Vector3(x + (k - 4) * .56, .7, 16.6 + (k % 2) * .24), .8 + .2 * (k % 3), {line = .003, rz = -a})
		Kit.add(g, Kit.extrude(Way.block(5.6, .84, .15), 1.0), Kit.flat("f03a22"), Vector3(x, .42, 16.8), 1.0, {line = .0036})
		Kit.paper(g, Kit.rrect(5.2, .18, .05), "ffb81c", Vector3(x, .56, 17.32))
	# the wall under the lounge, with a counter for every airline
	var z := -4.0
	for i in 5:
		var x := -33.5 + i * 7.6
		var c: Array = [["f03a22", "sun"], ["8a4cc4", "star"], ["0fa39a", "martini"], ["ff6f9c", "note"], ["ff8a1f", "cactus"]][i]
		Way.it("counter %d" % i, ["lounge"])
		Kit.add(g, Kit.extrude(Kit.bez(-3.0, 0, [[3.0, 0], [3.0, 2.6], [2.9, 4.1, -2.9, 4.1, -3.0, 2.6]]), .3), Kit.flat(c[0]), Vector3(x, 0, z + .1), 1.0, {line = .0036})
		Kit.paper(g, Kit.bez(-2.6, 0, [[2.6, 0], [2.6, 2.5], [2.5, 3.7, -2.5, 3.7, -2.6, 2.5]]), "fff0d0", Vector3(x, 0, z + .28))
		Sets.icon(g, c[1], c[0], Vector3(x, 2.4, z + .32), .85, "ffb81c")
		Way.shade(g, x, 0, z + 1.6, 2.6, 1.0, D)
		Kit.add(g, Kit.extrude(Way.block(4.4, 1.36, .1), 1.0), Kit.flat(c[0]), Vector3(x, .68, z + 1.3), 1.0, {line = .0036})
		for k in 5: Kit.paper(g, Kit.rrect(.3, .9, .08), Kit.col(c[0]).lightened(.22), Vector3(x - 1.5 + k * .75, .66, z + 1.82))
		Kit.add(g, Kit.extrude(Kit.rrect(4.8, .24, .1), 1.3), Kit.flat("fff0d0"), Vector3(x, 1.42, z + 1.3), 1.0, {line = .0036})
	# the belt itself, raised, with a bright kerb and dark rubber
	Way.it("belt")
	Way.shade(g, -33, 0, 6.2, 16.2, 3.2, D)
	var belt := Way.rect(-47.0, 1.6, -18.4, 7.9, .7)
	Way.floor_(g, belt, .7, .7, "4a2f66", "ffb81c", "f03a22", .3)
	for i in 19: Way.lay(g, Kit.rrect(.1, 5.4, .02), "5c3f7c", .73, Vector2(-19.6 - i * 1.44, 4.75))
	# a little house at each end of it, hollow, for the suitcases to come out of and go back into
	Way.it("hatch")
	Way.shade(g, -15.6, 0, 5.4, 3.6, 3.4, D)
	_house(g, -18.1, -13.4, 1.5, 8.0, 3.5, -1)
	Kit.paper(g, Kit.rrect(3.4, 2.4, .3), "fff0d0", Vector3(-15.75, 1.75, 8.03))
	Kit.paper(g, Kit.rrect(1.7, 1.1, .2), "f03a22", Vector3(-15.75, 1.6, 8.05))
	Kit.paper(g, Kit.arc(.36, .13, 0, PI), "f03a22", Vector3(-15.75, 2.14, 8.05))
	for x in [-.45, .45]: Kit.paper(g, Kit.rrect(.16, 1.1, .02), "fff0d0", Vector3(-15.75 + x, 1.6, 8.07))
	Way.it("machine")
	Way.shade(g, -48.8, 0, 2.7, 1.8, 1.8, D)
	_house(g, -50.7, -47.3, 1.0, 4.3, 3.2, 1)
	Kit.paper(g, Kit.arc(.62, .2, .5, TAU - .6), "ffb81c", Vector3(-49.0, 1.75, 4.33))
	Kit.paper(g, Kit.poly([[0, .42], [.62, 0], [0, -.42]]), "ffb81c", Vector3(-48.62, 2.2, 4.34), {rz = -.9})
	out.arrows = []
	for i in 8:
		Way.it("~belt arrow")
		var n := Kit.grp(w, 0, .742, 2.4)
		Way.lay(n, Kit.poly([[.3, -.5], [0, -.5], [-.4, 0], [0, .5], [.3, .5], [-.06, 0]]), "ffb81c", 0)
		out.arrows.append(n)
	out.bags = []
	for i in 4:
		Way.it("suitcase %d" % i, ["belt", "curtain", "air"])
		out.bags.append(_case(w, i))
	# the scanner you walk through
	Way.it("scanner")
	var ar := Kit.grp(w, -52.9, 0, 9.3)
	# two posts with lights in them. Nothing over the top, so it never hides who is going through
	for x in [-3.0, 3.0]:
		Kit.add(ar, Kit.extrude(Way.block(1.0, 3.6, .2), 1.0), Kit.flat("0fa39a"), Vector3(x, 1.8, 0), 1.0, {line = .0036})
		Kit.add(ar, Kit.extrude(Kit.rrect(1.3, .4, .15), 1.3), Kit.flat("fff0d0"), Vector3(x, 3.7, 0), 1.0, {line = .0036})
		for k in 3: Kit.paper(ar, Kit.ell(.27, .27, 20), ["f03a22", "ffb81c", "f03a22"][k], Vector3(x, 2.9 - k * .85, .52))
	Kit.bake(ar)
	for x in [-55.8, -49.8]: Way.shade(g, x, 0, 9.6, .8, .6, D)
	# the escalator: it runs straight along the back, solid down to the floor, flat at both ends
	Way.it("escalator", ["lounge"])
	Way.shade(g, -49.2, 0, -6.6, 5.4, 1.8, D)
	var ez := -6.6
	Kit.add(g, Kit.extrude(Kit.poly([[-54.2, 0], [-44.64, 0], [-44.64, 4.4], [-45.2, 4.4], [-53.2, .03], [-54.2, .03]]), 2.36), Kit.flat("2a1434"), Vector3(0, 0, ez), 1.0, {line = 0.0})
	for s in [-1, 1]:
		var o: float = ez + s * 1.35
		Kit.add(g, Kit.extrude(Kit.poly([[-54.6, 0], [-44.64, 0], [-44.64, 5.04], [-44.3, 5.04], [-44.3, 6.0], [-45.1, 6.0], [-53.2, 1.0], [-54.6, 1.0]]), .32), Kit.flat("f03a22" if s > 0 else "b0223a"), Vector3(0, 0, o), 1.0, {line = .0036})
		Kit.add(g, Way.sweep([Vector3(-54.8, 1.0, o), Vector3(-53.2, 1.0, o), Vector3(-45.1, 6.0, o), Vector3(-43.5, 6.0, o)], Way.box(.52, .3)), Kit.flat("ffd84a"), Vector3.ZERO, 1.0, {line = .0036})
	# the comb at each end, where the steps come out and go in
	Kit.add(g, Kit.extrude(Kit.rrect(1.5, .22, .05), 2.36), Kit.flat("ffd84a"), Vector3(-53.95, .13, ez), 1.0, {line = .002})
	Kit.add(g, Kit.extrude(Kit.rrect(1.9, .1, .04), 2.36), Kit.flat("ffd84a"), Vector3(-44.65, 5.08, ez), 1.0, {line = .002})
	out.stairs = []
	Way.it("escalator steps", ["escalator", "lounge", "air"])
	for i in 13:
		var n := Kit.grp(w)
		Kit.add(n, Kit.extrude(Kit.poly([[-.33, 0], [.33, 0], [.33, .42], [-.33, .42]]), 2.3), Kit.flat("6a4a8a"), Vector3.ZERO, 1.0, {line = 0.0})
		Kit.add(n, Kit.extrude(Kit.poly([[-.35, .4], [.35, .4], [.35, .5], [-.35, .5]]), 2.3), Kit.flat("ffd84a"), Vector3.ZERO, 1.0, {line = 0.0})
		Kit.bake(n)
		out.stairs.append(n)
	# the back stairs, under a red carpet
	Way.it("back stairs", ["lounge"])
	Way.steps(g, STAIR[0], STAIR[1], 3.4, "fff0d0", "0b5f66", 8, "d42a4a", "ffb81c")
	# a taxi rank sign and a trolley, on the pavement
	for q in [[-2.0, 7.6, 0], [-9.0, 6.6, 3]]:
		Way.it("trolley %d" % q[0], ["rolls"])
		Way.shade(g, q[0], 0, q[1], 1.7, .8, D)
		Kit.add(g, Kit.extrude(Kit.rrect(2.6, .2, .08), 1.2), Kit.flat("6a4a8a"), Vector3(q[0], .5, q[1]), 1.0, {line = .0034})
		# a handle you would push it by: two posts and a bar across the top
		for zz in [-.42, .42]: Kit.add(g, Kit.cyl(.1, .1, 1.9, 12), Kit.flat("ffb81c"), Vector3(q[0] + 1.42, 1.45, q[1] + zz), 1.0, {line = .003, rz = -.2})
		Kit.add(g, Kit.extrude(Kit.rrect(.3, .3, .12), 1.2), Kit.flat("ffb81c"), Vector3(q[0] + 1.62, 2.42, q[1]), 1.0, {line = .003})
		for x in [-.9, .9]: Kit.add(g, Kit.extrude(Kit.ell(.24, .24, 16), .9), Kit.flat(Kit.INK), Vector3(q[0] + x, .24, q[1]), 1.0, {line = 0.0})
		var c1 := _case(g, q[2])
		c1.position = Vector3(q[0] - .2, .6, q[1])
		c1.scale = Vector3.ONE * 1.3
		var c2 := _case(g, q[2] + 1)
		c2.position = Vector3(q[0] - .1, 1.95, q[1])

## Four walls less one, and a lid. The side that is open has a curtain of strips.
static func _house(g: Node3D, x0: float, x1: float, z0: float, z1: float, h: float, open_: int) -> void:
	var m := (x0 + x1) / 2
	var c := (z0 + z1) / 2
	var W := .24
	for z in [z0 + W / 2, z1 - W / 2]: Kit.add(g, Kit.extrude(Way.block(x1 - x0, h, .04), W), Kit.flat("0fa39a"), Vector3(m, h / 2, z), 1.0, {line = .004})
	Kit.add(g, Kit.extrude(Way.block(z1 - z0 - W * 2, h, .04), W), Kit.flat("0b5f66"), Vector3((x0 + W / 2) if open_ > 0 else (x1 - W / 2), h / 2, c), 1.0, {line = .003, ry = PI / 2})
	Kit.add(g, Kit.extrude(Kit.rrect(x1 - x0 + .5, .5, .2), z1 - z0 + .5), Kit.flat("fff0d0"), Vector3(m, h + .22, c), 1.0, {line = .004})
	Way.lay(g, Way.rect(x0 + W, z0 + W, x1 - W, z1 - W, .02), "2a1434", .04)
	var was := Kit.thing
	Way.it("curtain", [was, "air"])
	var n := int((z1 - z0 - W * 2) / .5)
	for k in n: Kit.add(g, Kit.extrude(Kit.rrect((z1 - z0 - W * 2) / n - .05, 1.7, .03), 0), Kit.flat("f03a22" if k % 2 else "fff0d0"), Vector3((x1 - .1) if open_ > 0 else (x0 + .1), h - .87, z0 + W + (z1 - z0 - W * 2) * (k + .5) / n), 1.0, {line = 0.0, ry = PI / 2})
	Way.it(was)

## Upstairs: a teal carpet, sofas, a bar, and the big board that says when it leaves.
static func _lounge(g: Node3D, out: Dictionary, w: Node3D, m: Sets.Mover) -> void:
	var F := "0f8a88"
	var D := "0a5f66"
	Way.it("lounge", ["hall"])
	Way.floor_(g, Way.rect(-44.6, -20.6, 8.4, -4.0, 1.0), 5, 5.0, F, "fff0d0", "ff8a1f", .5)
	Way.it("~pattern")
	Sets.scatter(g, Rect2(-41, -17, 46, 9.5), 34, ["17a09a", "0c7478"], func(p): return Vector3(p.x, 5.03, p.y), true, 1.4, 9)
	# a folded band along the front edge, so the two floors never run together
	Way.it("~zigzag")
	var zig := [[-44.2, 5.0]]
	for i in 27: zig.append([-44.2 + i * 2.0, 3.9 if i % 2 else 4.5])
	zig.append([8.0, 5.0])
	Kit.paper(g, Kit.poly(zig), "f03a22", Vector3(0, 0, -3.96))
	# the wall at the back: pierced blocks between fins, and a view of nothing but sky colour
	Way.it("back wall", ["lounge"])
	Kit.add(g, Kit.extrude(Way.block(51.0, 5.6, .1), .5), Kit.flat("ffcf8a"), Vector3(-18.1, 7.82, -19.6), 1.0, {line = .0036})
	for i in 9:
		var x := -41.4 + i * 5.8
		Kit.add(g, Kit.extrude(Way.block(.7, 6.5, .1), .9), Kit.flat("f03a22"), Vector3(x, 8.27, -19.5), 1.0, {line = .0036})
		if i == 8: continue
		for k in 6: Kit.paper(g, Kit.ell(.6, .75, 22), "e07a3a", Vector3(x + 1.65 + (k % 3) * 1.28, 6.9 + int(k / 3) * 1.9, -19.33))
		for k in 6: Kit.paper(g, Sets.spark(.56, .16), "fff0d0", Vector3(x + 1.65 + (k % 3) * 1.28, 6.9 + int(k / 3) * 1.9, -19.3))
	# the departures board: three lamps, and the last one means go
	Way.it("departures board")
	var p := Vector3(-18.4, 9.6, -17.4)
	Way.shade(g, p.x, 5, p.z + .3, 6.2, 1.0, D)
	for x in [-4.6, 4.6]: Kit.add(g, Kit.extrude(Way.block(.5, 5.4, .1), .5), Kit.flat("fff0d0"), Vector3(p.x + x, 7.73, p.z - .7), 1.0, {line = .0036})
	Kit.add(g, Kit.extrude(Kit.rrect(12.4, 5.4, .5), .8), Kit.flat("ff8a1f"), p, 1.0, {line = .004})
	Kit.paper(g, Kit.rrect(11.4, 4.5, .3), "20123a", p + Vector3(0, 0, .42))
	out.board = Kit.text3(w, "Flight 62", 1.7, "ffd84a", p + Vector3(0, .95, .46))
	_calls(g, w, out, p + Vector3(0, -1.0, .45), 1.0)
	# sofas and a table, a bar with a view, plants in the corners
	for q in [[-37.3, "orange"], [-28.1, "pink"]]:
		Way.it("sofa %d" % q[0])
		Way.shade(g, q[0], 5, -13.4, 3.4, 1.4, D)
		Sets.sofa(g, Vector3(q[0], 5.03, -14.2), q[1], 1.05)
	Way.it("side table")
	Way.shade(g, -32.7, 5, -12.8, 1.4, .7, D)
	Kit.add(g, Kit.lathe([[0, 0], [.7, 0], [.18, .3], [.18, .9], [1.15, 1.0], [1.15, 1.14], [0, 1.14]], 30), Kit.flat("ffd84a"), Vector3(-32.7, 5.03, -13.0), 1.0, {line = .0034})
	Way.it("lounge bar")
	var bx := -4.0
	Way.shade(g, bx, 5, -13.6, 5.6, 1.6, D)
	Kit.add(g, Kit.extrude(Way.block(9.6, 2.0, .2), 1.8), Kit.flat("8a4cc4"), Vector3(bx, 6.0, -14.4), 1.0, {line = .004})
	for i in 9: Kit.paper(g, Kit.rrect(.5, 1.5, .15), "a86ae0", Vector3(bx - 4 + i, 5.95, -13.48))
	Kit.add(g, Kit.extrude(Kit.rrect(10.4, .36, .15), 2.3), Kit.flat("fff0d0"), Vector3(bx, 7.1, -14.4), 1.0, {line = .004})
	Way.ledge(7.28, Way.rect(bx - 5.2, -15.55, bx + 5.2, -13.25, .1))
	Props.shaker(g, Vector3(bx - 3.0, 7.28, -14.4), 1.0)
	Props.martini(g, Vector3(bx + .2, 7.28, -14.4), .8)
	Props.bottle(g, Vector3(bx + 2.3, 7.28, -14.6), 6, .9)
	Props.bottle(g, Vector3(bx + 4.1, 7.28, -14.6), 3, .9)
	Way.it("plant right")
	Way.shade(g, 5.6, 5, -17.0, 1.6, .8, D)
	Sets.plant(g, Vector3(5.6, 5.03, -17.4), 1.5, 1)
	Way.it("plant left")
	Way.shade(g, -42.0, 5, -17.0, 1.6, .8, D)
	Sets.plant(g, Vector3(-42.0, 5.03, -17.4), 1.4, 0)
	# the gate: a sign over the way into the tunnel
	Way.it("gate sign")
	var q_ := Vector3(7.4, 5, -11.6)
	for z_ in [-11.4, -5.2]: Kit.add(g, Kit.cyl(.22, .22, 5.0, 14), Kit.flat("f03a22"), Vector3(7.4, 7.52, z_), 1.0, {line = .0036})
	Kit.add(g, Kit.extrude(Kit.rrect(6.4, 2.5, .3), .6), Kit.flat("f03a22"), q_ + Vector3(0, 6.2, 0), 1.0, {line = .004})
	Kit.paper(g, Kit.rrect(5.9, 2.0, .2), "fff0d0", q_ + Vector3(0, 6.2, .32))
	Letters.write(g, "Gate 1", "tall", 5.2, .86, "f03a22", q_ + Vector3(0, 6.62, .34))
	_calls(g, w, out, q_ + Vector3(0, 5.72, .35), .52)
	# a rail along the drop, open where the ways down are
	Way.it("lounge rail", ["lounge"])
	Way.rail(g, Vector3(-43.8, 5, -4.4), Vector3(2.4, 5, -4.4), "fff0d0", .9, 5.3)

## Three lamps in a row, dark until the calls go out.
static func _calls(g: Node3D, w: Node3D, out: Dictionary, p: Vector3, s: float) -> void:
	for i in CALLS:
		var at_ := p + Vector3((i - 1) * 2.3 * s, 0, 0)
		Kit.paper(g, Kit.ell(.82 * s, .82 * s, 26), Kit.INK, at_)
		Kit.paper(g, Kit.ell(.66 * s, .66 * s, 26), "5a4a6a", at_ + Vector3(0, 0, .015))
		out.lamps.append(Kit.paper(w, Kit.ell(.66 * s, .66 * s, 26), ["4fd86a", "ffd84a", "ff3a22"][i], at_ + Vector3(0, 0, .03)))

## The control tower: a stem that flares into a dish, the way they built them in 1962.
static func _tower_up(g: Node3D, out: Dictionary, w: Node3D) -> void:
	Way.it("tower", ["~sand"])
	var c := Vector3(-49.6, 0, -14.4)
	Way.shade(g, c.x + 1, -1.74, c.z + 1, 6, 3.4, "d4702a")
	Kit.add(g, Kit.lathe([[0, -1.7], [3.8, -1.7], [3.0, -.6], [1.9, 2.0], [1.5, 5.5], [1.9, 8.4], [3.6, 10.4], [7.0, 11.4], [7.4, 11.5], [0, 11.5]], 56), "teal", c, 1.0, {line = .004})
	for y in [2.6, 3.8, 5.0, 6.2]: Kit.add(g, Kit.lathe([[1.78, y], [2.0, y + .06], [2.0, y + .34], [1.78, y + .4]], 40), Kit.flat("ffb81c"), c, 1.0, {line = .003})
	Kit.add(g, Kit.lathe([[0, 11.4], [7.6, 11.4], [7.8, 11.7], [7.6, 12], [0, 12]], 64), Kit.flat("ff6f9c"), c, 1.0, {line = .004})
	Kit.add(g, Kit.lathe([[0, 12.02], [7.4, 12.02]], 64), Kit.flat("fff0d0"), c, 1.0, {line = 0.0})
	Kit.add(g, Kit.lathe([[0, 12.03], [7.0, 12.03]], 64), Kit.flat("b0225a"), c, 1.0, {line = 0.0})
	Way.mark(12.0, Geometry2D.offset_polygon(Kit.ell(7.0, 7.0, 48), 0)[0] * Transform2D(0, Vector2(-c.x, c.z)))
	# the glass cabin, behind where you stand
	var k := c + Vector3(0, 12.03, -4.0)
	Way.shade(g, k.x, 12.02, k.z + .6, 3.2, 1.9, "7d1440")
	Kit.add(g, Kit.lathe([[0, 0], [2.6, 0], [3.0, 2.4], [0, 2.4]], 12), Kit.flat("7fe3d4"), k, 1.0, {line = .004})
	for i in 6:
		var a := .2 + i * .55
		Kit.add(g, Way.sweep([k + Vector3(cos(a) * 2.62, 0, sin(a) * 2.62), k + Vector3(cos(a) * 3.04, 2.4, sin(a) * 3.04)], Way.box(.2, .2, -.1)), Kit.flat("fff0d0"), Vector3.ZERO, 1.0, {line = .002})
	Kit.add(g, Kit.lathe([[0, 2.4], [3.4, 2.4], [3.5, 2.7], [1.6, 3.6], [0, 3.7]], 40), Kit.paint("ffb81c", "e0720a"), k, 1.0, {line = .004})
	Kit.add(g, Kit.cyl(.08, .14, 3.0, 10), Kit.flat("fff0d0"), k + Vector3(-1.4, 5, 0), 1.0, {line = .003})
	out.dish = Kit.grp(w, k.x + .6, 15.9, k.z)
	Kit.add(out.dish, Kit.extrude(Kit.rrect(3.0, .8, .3), .3), Kit.flat("f03a22"), Vector3(0, .6, 0), 1.0, {line = .0034})
	Kit.add(out.dish, Kit.cyl(.12, .12, 1.0, 10), Kit.flat("fff0d0"), Vector3.ZERO, 1.0, {line = .003})
	out.blink = [Kit.add(w, Kit.ball(), Kit.flat("ff3a22"), k + Vector3(-1.4, 6.6, 0), .3, {line = .003})]
	# up by ladder, down by wire
	Way.it("tower ladder", ["tower"])
	Way.ladder(g, LADDER[0], LADDER[1], 1.7, "ffd84a", "fff0d0")
	Way.it("zip line", ["tower"])
	Way.shade(g, WIRE[1].x, 0, WIRE[1].z, .8, .4, "dcae7c")
	Kit.add(g, Kit.lathe([[0, 0], [.6, 0], [.6, .2], [0, .2]], 24), Kit.flat("ffb81c"), Vector3(WIRE[1].x, .02, WIRE[1].z), 1.0, {line = .0034})
	for q in [[WIRE[0], 12.02], [WIRE[1], .02]]: Kit.add(g, Kit.cyl(.14, .2, q[0].y + .1 - q[1], 12), Kit.flat("ffb81c"), Vector3(q[0].x, (q[0].y + .1 + q[1]) / 2, q[0].z), 1.0, {line = .0034})
	Kit.add(g, Way.sweep(WIRE, Way.box(.12, .12)), Kit.flat(Kit.INK), Vector3.ZERO, 1.0, {line = 0.0})

## Outside: dark tarmac, painted lines, and everything that drives about on it.
static func _field(g: Node3D, out: Dictionary, w: Node3D) -> void:
	var F := "46285e"
	var D := "2c1640"
	Way.it("tarmac", ["~sand", "hall"])
	Way.floor_(g, Geometry2D.clip_polygons(Way.rect(9.0, -27.4, 72.4, 17.6, 2.0), Geometry2D.offset_polygon(_ell(-60.4, -10.3, -6, 15.0, 20.4, 1.6), .06)[0])[0], -1.6, .14, F, "ffb81c", "2c1640", .4)
	# where the plane stops, and lanes for the trucks
	Way.it("~lines")
	for e in [[Way.rect(13, -4.2, 57, -3.9, .1), "ffb81c"], [Way.rect(13, 8.0, 48, 8.3, .1), "fff0d0"], [Way.rect(13, 16.0, 69, 16.3, .1), "fff0d0"]]: Way.lay(g, e[0], e[1], -1.565)
	for i in 5: Way.lay(g, Kit.poly([[0, 0], [1.0, 0], [2.4, 2.0], [1.4, 2.0]]), "ffb81c", -1.565, Vector2(33.4 + i * 2.2, 7.4))
	Kit.trim(g)
	# the shade under the plane and its wing
	out.under = Kit.grp(w)
	Way.lay(out.under, _hull(.8), D, -1.56, Vector2(1.0, 1.0))
	Way.lay(out.under, Kit.poly([[25, 4], [37, 4], [30, -8.6], [23, -8.6]]), D, -1.555, Vector2(1.6, 1.4))
	# a fuel truck
	Way.it("fuel truck", ["rolls"])
	var t := Kit.grp(g, 20.6, -1.6, 6.4)
	Way.shade(g, 20.8, -1.6, 6.8, 4.4, 1.4, D)
	Kit.add(t, Kit.lathe([[0, -2.6], [1.0, -2.6], [1.3, -2.3], [1.3, 2.3], [1.0, 2.6], [0, 2.6]], 28), Kit.paint("ff8a1f", "c4420a"), Vector3(-.9, 2.0, 0), 1.0, {line = .004, rz = PI / 2})
	for x in [-2.2, .4]: Kit.add(t, Kit.lathe([[1.32, -.16], [1.38, -.1], [1.38, .1], [1.32, .16]], 28), Kit.flat("fff0d0"), Vector3(x, 2.0, 0), 1.0, {line = 0.0, rz = PI / 2})
	Props.cut(t, Kit.bez(2.0, .5, [[4.0, .5], [4.0, 1.7], [3.4, 1.9, 3.3, 2.9, 2.9, 3.0], [2.0, 3.0]]), "teal", Vector3.ZERO, 2.2, {inset = .08})
	Kit.paper(t, Kit.poly([[2.4, 1.8], [3.2, 1.8], [2.9, 2.7], [2.4, 2.7]]), "fff0d0", Vector3(0, 0, 1.13))
	Kit.add(t, Kit.extrude(Kit.rrect(7.2, .4, .1), 2.2), Kit.flat("fff0d0"), Vector3(.3, .72, 0), 1.0, {line = .0034})
	for x in [-2.4, -.6, 3.0]: Kit.add(t, Kit.extrude(Kit.ell(.56, .56, 22), 2.4), Kit.flat(Kit.INK), Vector3(x, .56, 0), 1.0, {line = 0.0})
	for x in [-2.4, -.6, 3.0]: Kit.paper(t, Kit.ell(.24, .24, 18), "fff0d0", Vector3(x, .56, 1.22))
	# cones, and a windsock on its pole
	for q in [[41, 8.4], [43, 9.6], [31.6, 7.0], [58.6, 14.9]]:
		Way.it("cone %d" % q[0])
		Way.shade(g, q[0], -1.6, q[1], .7, .4, D)
		Kit.add(g, Kit.lathe([[0, 0], [.55, 0], [.55, .12], [.36, .14], [.24, .55]], 20), Kit.flat("f03a22"), Vector3(q[0], -1.58, q[1]), 1.0, {line = .0034})
		Kit.add(g, Kit.lathe([[.24, .55], [.16, .85]], 20), Kit.flat("fff0d0"), Vector3(q[0], -1.58, q[1]), 1.0, {line = .0034})
		Kit.add(g, Kit.lathe([[.16, .85], [.06, 1.25], [0, 1.25]], 20), Kit.flat("f03a22"), Vector3(q[0], -1.58, q[1]), 1.0, {line = .0034})
	Way.it("windsock")
	Way.shade(g, 60, -1.6, -22, 1.0, .5, D)
	Kit.add(g, Kit.cyl(.12, .2, 8, 12), Kit.flat("fff0d0"), Vector3(60, 2.42, -22), 1.0, {line = .0034})
	out.sock = Kit.grp(w, 60, 6.0, -22)
	for i in 4: Kit.add(out.sock, Kit.lathe([[.62 - i * .1, 0], [.52 - i * .1, .9]], 20), Kit.flat(["f03a22", "fff0d0"][i % 2]), Vector3(-.2 - i * .9, 0, 0), 1.0, {line = .0034, rz = PI / 2})
	# the luggage train, parked until somebody lets go of the brake
	Way.it("luggage train", ["rolls"])
	var n := Kit.grp(w, 60.0, -1.6, 9.0)
	Way.lay(n, Kit.ell(6.6, 1.5, 36), D, .05, Vector2(4.4, .3))
	Props.cut(n, Kit.bez(-2.2, .5, [[2.0, .5], [2.0, 2.0], [.6, 2.0], [.5, 1.6], [-.8, 1.5], [-2.0, 1.4, -2.3, 1.0, -2.2, .5]]), "tomato", Vector3.ZERO, 1.7, {inset = .08})
	Kit.add(n, Kit.ring(.36, .07), Kit.flat(Kit.INK), Vector3(-.3, 1.95, 0), 1.0, {line = 0.0, rz = .5})
	for x in [-1.3, 1.3]: Kit.add(n, Kit.extrude(Kit.ell(.5, .5, 20), 1.9), Kit.flat(Kit.INK), Vector3(x, .5, 0), 1.0, {line = 0.0})
	for x in [-1.3, 1.3]: Kit.paper(n, Kit.ell(.2, .2, 16), "ffd84a", Vector3(x, .5, .97))
	for k in 2:
		Kit.add(n, Kit.extrude(Kit.rrect(3.6, .36, .1), 1.8), Kit.flat("ffb81c"), Vector3(4.4 + k * 4.2, .84, 0), 1.0, {line = .0036})
		for x in [-1.1, 1.1]: Kit.add(n, Kit.extrude(Kit.ell(.36, .36, 18), 1.9), Kit.flat(Kit.INK), Vector3(4.4 + k * 4.2 + x, .36, 0), 1.0, {line = 0.0})
		for j in 3:
			var c := _case(n, j + k * 2)
			c.position = Vector3(4.4 + k * 4.2 + [-.85, .85, 0][j], 1.02 if j < 2 else 2.1, 0)
	Kit.bake(n)
	out.train = n

## The plane seen from above, x and z, a little bigger or smaller all round.
static func _hull(k: float) -> PackedVector2Array:
	return Kit.bez(14.4 - k, 8.6, [[14.4 - k, 11.6 + k, 16, 13.0 + k, 19, 13.2 + k], [44, 13.2 + k], [51.5 + k, 13.2 + k, 56.4 + k, 10.6, 56.6 + k, 8.6], [56.4 + k, 6.6, 51.5 + k, 4.0 - k, 44, 4.0 - k], [19, 4.0 - k], [16, 4.2 - k, 14.4 - k, 5.6 - k, 14.4 - k, 8.6]])

## A real one, with the roof off: hull, wing, engines, tail, two rows of seats and somewhere to fall out.
static func _plane(w: Node3D, out: Dictionary) -> void:
	Way.it("plane", ["air"])
	var g := Kit.grp(w)
	var n := Kit.grp(g)
	# the belly, a stripe all the way round, and the hull above it
	Kit.add(n, Kit.extrude(_hull(-1.6), 1.4), Kit.flat("c9b6a0"), Vector3(0, .6, 0), 1.0, {line = .004, rx = -PI / 2})
	Kit.add(n, Kit.extrude(_hull(0), 3.9), Kit.flat("fff0d0"), Vector3(0, 3.0, 0), 1.0, {line = .004, rx = -PI / 2})
	Kit.add(n, Kit.extrude(_hull(.03), .9), Kit.flat("f03a22"), Vector3(0, 2.4, 0), 1.0, {line = 0.0, rx = -PI / 2})
	Kit.add(n, Kit.extrude(_hull(.035), .24), Kit.flat("ffb81c"), Vector3(0, 1.72, 0), 1.0, {line = 0.0, rx = -PI / 2})
	for i in 15: Kit.paper(n, Kit.rrect(.8, 1.0, .3), "0b4a58", Vector3(20.6 + i * 1.65, 3.85, -3.97))
	# the cabin floor, and the wall round it: low at the front so you can see in, tall behind
	Way.lay(n, _hull(-.01), Kit.INK, 4.965)
	Way.lay(n, _hull(-.34), "ffcf6a", 4.975)
	Way.lay(n, _hull(-.8), "e0447a", 4.985)
	Way.mark(4.98, _hull(-.8))
	for i in 22: Way.lay(n, Kit.rrect(.5, 7.2, .1), "ec5c8c", 4.99, Vector2(19 + i * 1.3, -8.6))
	Kit.trim(n)
	var edge: Array = Array(_hull(-.16)).map(func(q): return Vector3(q.x, 5, -q.y))
	var back: Array = edge.filter(func(q): return q.z < -11.2 and q.x > 16)
	back.sort_custom(func(a, b): return a.x < b.x)
	# it begins where the tail fin ends. Through the fin, the two cut each other's lines to pieces
	back = back.filter(func(q): return q.x > 22.4)
	back.push_front(Vector3(21.75, 5, back[0].z))
	Kit.add(n, Way.sweep(back, Way.box(.36, 3.2)), Kit.flat("ffe0b0"), Vector3.ZERO, 1.0, {line = .004})
	Kit.add(n, Way.sweep(back.map(func(q): return q + Vector3(0, 3.2, 0)), Way.box(.7, .3)), Kit.flat("f03a22"), Vector3.ZERO, 1.0, {line = .004})
	for i in 12:
		Kit.paper(n, Kit.rrect(1.0, 1.24, .4), Kit.INK, Vector3(20.8 + i * 2.0, 7.0, -12.76))
		Kit.paper(n, Kit.rrect(.8, 1.04, .32), "6fd6e6", Vector3(20.8 + i * 2.0, 7.0, -12.74))
	var low: Array = edge.filter(func(q): return q.z > -5.8 and (q.x < 46 and q.x > 16.4))
	low.sort_custom(func(a, b): return a.x < b.x)
	Kit.add(n, Way.sweep(low, Way.box(.4, .8)), Kit.flat("fff0d0"), Vector3.ZERO, 1.0, {line = .004})
	# seats, all facing forward, in pairs either side of the aisle
	for i in 5:
		for s in [-1, 1]:
			var p := Vector3(21.6 + i * 5.4, 5, -8.6 + s * 2.85)
			if s > 0 and i == 4: continue
			Way.shade(n, p.x, 4.98, p.z, 1.2, 1.0, "a81f55")
			for k in 2:
				var c: Array = [["0fa39a", "07555f"], ["ff8a1f", "a83a08"]][(i + k) % 2]
				var q := p + Vector3(0, 0, (k - .5) * 1.5 * 1.0)
				Kit.add(n, Kit.extrude(Kit.bez(-.75, .3, [[.8, .3], [.95, .95], [-.1, 1.0], [-.3, 1.4, -.42, 2.0, -.5, 2.5], [-.65, 2.75, -1.05, 2.7, -1.0, 2.35], [-.9, 1.6, -.85, .9, -.75, .3]]), 1.25), Kit.paint(c[0], c[1]), q, .92, {line = .0036})
				Kit.add(n, Kit.extrude(Kit.rrect(.98, .7, .2), 1.26), Kit.flat("fff0d0"), q + Vector3(-.7, 2.32, 0), 1.0, {line = .0036})
	# the cockpit: a windscreen, two dials and a wheel
	Kit.add(n, Way.sweep([Vector3(51.0, 5, -12.1), Vector3(53.8, 5, -10.8), Vector3(55.4, 5, -8.6), Vector3(53.8, 5, -6.4), Vector3(51.0, 5, -5.1)], Way.box(.24, 1.9)), Kit.flat("7fe3d4"), Vector3.ZERO, 1.0, {line = .004})
	Kit.add(n, Way.sweep([Vector3(51.0, 6.9, -12.1), Vector3(53.8, 6.9, -10.8), Vector3(55.4, 6.9, -8.6), Vector3(53.8, 6.9, -6.4), Vector3(51.0, 6.9, -5.1)], Way.box(.4, .24)), Kit.flat("fff0d0"), Vector3.ZERO, 1.0, {line = .004})
	Kit.add(n, Kit.extrude(Way.block(1.0, 1.3, .3), 3.8), Kit.flat("6b2a8c"), Vector3(53.0, 5.65, -8.8), 1.0, {line = .0036})
	for z in [-10.2, -9.2, -8.2, -7.4]: Way.lay(n, Kit.ell(.32, .32, 18), "ffd84a", 6.32, Vector2(53.0, z))
	Kit.add(n, Kit.ring(.6, .1), Kit.flat(Kit.INK), Vector3(52.2, 6.5, -8.6), 1.0, {line = 0.0, rz = PI / 2 - .4})
	# wings: one towards you, one behind
	for s in [1, -1]:
		var wing := Kit.poly([[26.5, 0], [38, 0], [30.6, -12.4], [25.0, -12.4]]) if s > 0 else Kit.poly([[26.5, 0], [38, 0], [30.6, 13.4], [25.0, 13.4]])
		var z := -5.2 if s > 0 else -12.4
		Kit.add(n, Kit.extrude(wing, .6), Kit.flat("ff8a1f"), Vector3(0, 1.0, z), 1.0, {line = .004, rx = -PI / 2})
		Way.lay(n, Kit.poly([[27.1, -.4 * s], [37.2, -.4 * s], [30.3, (-11.9 if s > 0 else 12.9)], [25.6, (-11.9 if s > 0 else 12.9)]]), "ffa63e", 1.32, Vector2(0, z))
		Way.lay(n, Kit.poly([[25.9, -9.6 * s], [32.3, -9.6 * s], [31.2, -11.2 * s], [25.6, -11.2 * s]]), "fff0d0", 1.33, Vector2(0, z))
		Kit.add(n, Kit.lathe([[0, -2.4], [.6, -2.2], [1.0, -.8], [1.15, 1.6], [.95, 2.2], [0, 2.2]], 28), Kit.paint("fff0d0", "e0a870"), Vector3(33.2, .1, z + 4.6 * s), 1.0, {line = .004, rz = -PI / 2})
		Kit.add(n, Kit.lathe([[0, 2.24], [.8, 2.24]], 28), Kit.flat("6b1a3a"), Vector3(33.2, .1, z + 4.6 * s), 1.0, {line = 0.0, rz = -PI / 2})
	Kit.trim(n)
	# the tail: a fin with the house badge on it
	Kit.add(n, Kit.extrude(Kit.bez(13.4, 5.0, [[21.6, 5.0], [19.4, 6.4, 17.6, 10.0, 16.2, 13.4], [16.0, 14.0, 12.2, 14.0, 12.1, 13.4], [12.0, 10.0, 12.6, 7.0, 13.4, 5.0]]), .7), Kit.flat("f03a22"), Vector3(0, 0, -13.0), 1.0, {line = .0044})
	Kit.paper(n, Kit.poly([[12.2, 11.0], [17.2, 11.0], [16.6, 12.4], [12.1, 12.4]]), "ffb81c", Vector3(0, 0, -12.63))
	Kit.paper(n, Kit.ell(1.5, 1.5, 36), "fff0d0", Vector3(15.2, 8.8, -12.62))
	Sets.icon(n, "martini", "f03a22", Vector3(15.2, 8.8, -12.6), 1.1, "ffb81c")
	# wheels
	for q in [[48, -8.6], [27, -6.4], [27, -10.8]]:
		Kit.add(n, Kit.cyl(.2, .2, 1.4, 12), Kit.flat("fff0d0"), Vector3(q[0], -.3, q[1]), 1.0, {line = .003})
		Kit.add(n, Kit.extrude(Kit.ell(.66, .66, 22), .8), Kit.flat(Kit.INK), Vector3(q[0], -.92, q[1]), 1.0, {line = 0.0})
	Way.it("road")
	for i in range(23, 28): Way.road(n, pos(i), pos(i + 1), "fff0d0", "e0480f", 1.3)
	Way.road(n, Vector3(14.42, 5, -8.6), pos(23), "fff0d0", "e0480f", 1.3, false, false)
	Way.road(n, pos(28), Vector3(48.5, 5, -6.2), "fff0d0", "e0480f", 1.3, true)
	Way.settle(n)
	Kit.bake(n)
	out.plane = g
	out.hull = n
	# the slide out of the front door
	Way.it("plane slide", ["plane"])
	var s := Kit.grp(w)
	Way.chute(s, slide(), 2.8, "ffd84a", "f03a22")
	Way.settle(s)
	Kit.bake(s)
	out.slide = s
	# the tunnel: ribs round a covered way, cut open along the top
	Way.it("tunnel", ["lounge"])
	var u := Kit.grp(w)
	# its floor starts at the lounge and is cut to the curve of the plane, with a rubber lip between
	var hole: PackedVector2Array = Geometry2D.offset_polygon(_hull(0), .16)[0]
	for q in [["0b5f66", .7, 4.6, 0.0], ["ffb81c", 0.0, 4.96, .1]]:
		var deck: PackedVector2Array = Geometry2D.clip_polygons(Way.rect(8.46 + q[3], -11.0 + q[3], 16.0, -5.6 - q[3], .02), hole)[0]
		Kit.add(u, Kit.extrude(deck, q[1]), Kit.flat(q[0]), Vector3(0, q[2], 0), 1.0, {line = .004 if q[1] else 0.0, rx = -PI / 2})
		if not q[1]: Way.mark(4.96, deck)
	Kit.add(u, Kit.extrude(Way.block(5.6, 3.6, .1), .4), Kit.flat("7fe3d4"), Vector3(11.7, 6.77, -10.75), 1.0, {line = .004})
	for i in 5: Kit.add(u, Kit.extrude(Way.block(.5, 3.9, .15), .8), Kit.flat("fff0d0" if i % 2 else "0fa39a"), Vector3(9.2 + i * 1.25, 6.92, -10.75), 1.0, {line = .0036})
	Kit.add(u, Kit.extrude(Way.block(5.6, 1.0, .1), .4), Kit.flat("0fa39a"), Vector3(11.4, 5.47, -5.85), 1.0, {line = .004})
	for i in 4: Kit.paper(u, Kit.rrect(.5, .7, .1), "fff0d0", Vector3(9.4 + i * 1.3, 5.46, -5.64))
	for z in [-9.6, -7.0]: Kit.add(u, Kit.cyl(.3, .3, 5.86, 14), Kit.flat("ffb81c"), Vector3(11.6, 1.35, z), 1.0, {line = .0036})
	Way.it("road")
	Way.road(u, pos(21), pos(22), "fff0d0", "e0480f", 1.3)
	Way.road(u, pos(22), Vector3(14.3, 5, -8.6), "fff0d0", "e0480f", 1.3)
	Way.settle(u)
	Kit.bake(u)
