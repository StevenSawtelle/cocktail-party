class_name Train
## Board four: the Sleeper Train, crossing the desert all night. You walk forward through the cars, climb up at the engine
## and run back along the roof. The four cars in the middle change places, so the short ways are never where you left them,
## and whoever is on the roof when a tunnel comes is not on the roof any more.
const NAME := "Sleeper Train"
const ABOUT := "The cars swap places. Get off the roof before the tunnel."

const PITCH := 20.0       ## from the middle of one car to the middle of the next
const WIDTH := 18.6
const HIGH := 8.0         ## the roof
const LOW := -6.0         ## the desert
const LANE := 27.0        ## how far a car swings out to the other track
enum {BAR, SLEEPER, DINING, BAGGAGE}
const NAMES := ["Bar car", "Sleeper", "Dining car", "Baggage"]

static var order := [0, 1, 2, 3]      ## which car is where, from the back
static var off := [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]   ## how far each is from where it was built

## id: [x, z, height, kind, next...]. A car's spaces are its number and one: 10 to 17 is the first of them.
static var MAP := _map()
static func _map() -> Dictionary:
	var m := {0: [-55.6, 7.4, 0, "S"], 1: [-49.2, 8.8, 0, "T"], 2: [-43.4, 9.4, 0, "L"], 3: [-43.6, -5.6, HIGH, "M"], 4: [-49.6, -6.2, HIGH, "T"],
		5: [43.6, 9.4, 0, "T"], 6: [50.2, 8.8, 0, "G"], 7: [50.2, -6.2, HIGH, "M"], 8: [43.8, -5.6, HIGH, "T"]}
	for c in 4:
		var x := home(c)
		var k: String = ["TEHMVT", "TLBTET", "TBETBM", "TMVLGE"][c]
		for i in 3:
			m[10 + c * 10 + i] = [x + (i - 1) * 6.4, 8.6 if i == 1 else 9.4, 0, k[i]]
			m[13 + c * 10 + i] = [x + (1 - i) * 6.4, -6.4 if i == 1 else -5.6, HIGH, k[3 + i]]
	m[26] = [home(SLEEPER) - .6, 1.5, 4, "M"]
	m[36] = [home(DINING) - 3.4, 3.2, 0, "M"]
	m[37] = [home(DINING) + 3.4, 3.2, 0, "H"]
	for a in m: m[a].append_array(_next(a, [0, 1, 2, 3]))
	return m

static func home(c: int) -> float: return -30.0 + c * PITCH
static func car_of(id: int) -> int: return id / 10 - 1

static func _next(a: int, o: Array) -> Array:
	match a:
		0, 1, 3, 5, 6, 7: return [a + 1]
		2: return [10 + o[0] * 10]
		4: return [0]
		8: return [13 + o[3] * 10]
		21: return [22, 26]
		26: return [24]
		30: return [31, 36]
		36: return [37]
		37: return [32]
		44: return [45, 41]
	var c := car_of(a)
	var at := o.find(c)
	if a % 10 == 2: return [5] if at == 3 else [10 + o[at + 1] * 10]
	if a % 10 == 5: return [3] if at == 0 else [13 + o[at - 1] * 10]
	return [a + 1]

const PRIZES := [1, 8, 10, 13, 22, 23, 26, 31, 34, 35, 41, 43]
const FIRST := [[31, 13], [26, 8], [41, 15]]
const ROUTES := {22: "Along the train", 26: "Up through the bunks", 31: "Along the train", 36: "Through the kitchen", 45: "Along the roof", 41: "Down the baggage chute"}
const TOLLS := {36: 3}
const TOLL_NAMES := {36: "The kitchen"}
const TILL := "5-6"       ## the driver sells the tickets
const HELLO := ["train", Vector3(-20, 0, 4)]
const FORK := "train_fork"
const WIDE := [Vector3(6, 0, -2), 146.0]
const EVERY := 3          ## a tunnel every third round, and the cars change places after the first of each three
static var RIDES := _rides()
static func _rides() -> Dictionary:
	var r := {"6-7": "ladder", "4-0": "slide", "21-26": "ladder", "26-24": "ladder", "44-41": "slide"}
	for c in 4:
		r["2-%d" % (10 + c * 10)] = "hop"
		r["%d-5" % (12 + c * 10)] = "hop"
		r["8-%d" % (13 + c * 10)] = "hop"
		r["%d-3" % (15 + c * 10)] = "hop"
		for d in 4: if d != c:
			r["%d-%d" % [12 + c * 10, 10 + d * 10]] = "hop"
			r["%d-%d" % [15 + c * 10, 13 + d * 10]] = "hop"
	return r

static func pos(id: int) -> Vector3:
	var p := Vector3(MAP[id][0], MAP[id][2], MAP[id][1])
	return p if id < 10 else p + off[car_of(id)]
static func wet(_id: int) -> bool: return false
static func kind(id: int) -> String: return MAP[id][3]
static func next(id: int) -> Array: return _next(id, order)
static func steps(from: int, to: int) -> int: return Way.count(Train, from, to)
static func road_of(a: int, _b: int) -> Array: return ["fff0d0", "f03a22"] if MAP[a][2] < 1 else ["3a1a4e", "ffb81c"]
static func roof() -> Array: return MAP.keys().filter(func(q): return MAP[q][2] == HIGH)
## Straight down from a place on the roof.
static func below(id: int) -> int:
	if id < 10: return {3: 2, 4: 1, 7: 6, 8: 5}[id]
	return id - id % 10 + 5 - id % 10

const UP_CAB := [Vector3(50.2, .02, 1.7), Vector3(50.2, HIGH, -.75)]
const UP_BUNK := [Vector3(-10.6, .02, 5.5), Vector3(-10.6, 4.0, 4.05)]
const UP_ROOF := [Vector3(-6.4, 4.02, .75), Vector3(-6.4, HIGH, -.75)]
static func curl() -> Array: return Way.curve([Vector3(-53.0, HIGH + .34, -6.2), Vector3(-54.4, HIGH + .1, -6.2), Vector3(-57.0, 6.4, -5.2), Vector3(-57.9, 3.6, -2.4), Vector3(-56.4, 1.5, .4), Vector3(-56.2, .5, 2.3), Vector3(-56.2, .32, 3.3)], 6)
static func chute() -> Array: return Way.curve([Vector3(30, HIGH + .34, -2.2), Vector3(30, HIGH + .2, -.9), Vector3(30, 5.6, 1.4), Vector3(30, 2.0, 4.1), Vector3(30, .32, 6.0)], 6)

static func ride(a: int, b: int) -> Array:
	var p := pos(a)
	var q := pos(b)
	var o: Vector3 = Vector3.ZERO if a < 10 else off[car_of(a)]
	var go := func(l: Array) -> Array: return [p] + l.map(func(k): return k + o) + [q]
	match "%d-%d" % [a, b]:
		"6-7": return go.call(Way.climb(UP_CAB[0], UP_CAB[1]))
		"21-26": return go.call(Way.climb(UP_BUNK[0], UP_BUNK[1]))
		"26-24": return go.call(Way.climb(UP_ROOF[0], UP_ROOF[1]))
		"4-0": return go.call(curl().map(func(k): return k + Vector3(0, .15, 0)))
		"44-41": return go.call(chute().map(func(k): return k + Vector3(0, .5, .12)))
	return [p, q]

# ---------- each round ----------
static func fresh() -> Dictionary: return {order = [0, 1, 2, 3], last = -1}

static func begin(n: int, p: Dictionary, _st: Dictionary) -> String:
	var left := (EVERY - n % EVERY) % EVERY
	for i in p.lamps.size(): p.lamps[i].visible = i < EVERY - left
	return ["Tunnel after this round. Get off the roof!", "A tunnel comes next round", "The cars swap after this round"][left]

static func after(b: Node, st: Dictionary) -> void:
	if b.round_no % EVERY == 0: await _tunnel(b, -1)
	elif b.round_no % EVERY == 1: await _swap(b, st)

## Everything back where the board remembers it.
static func show(p: Dictionary, st: Dictionary) -> void:
	order = st.order.duplicate()
	for c in 4: _put(p, c, Vector3((order.find(c) - c) * PITCH, 0, 0))

## Move a car, with everything that is on it.
static func _put(p: Dictionary, c: int, to: Vector3) -> void:
	off[c] = to
	p.cars[c].position = to

const FAST := 17.0
const LAP := 100.0
static func move(p: Dictionary, t: float, _dt: float) -> void:
	p.land.position.x = -fposmod(t * FAST, LAP)
	for w in p.wheels: w.rotation.z = -t * FAST / 1.5
	for i in p.puffs.size():
		var u := fmod(t * .42 + i / float(p.puffs.size()), 1.0)
		p.puffs[i].visible = not p.dark      # no smoke inside a tunnel
		p.puffs[i].position = Vector3(61.4 - u * 34, 10.6 + u * 9 + sin(u * 5 + i) * .5, -5.0 - u * 3)
		p.puffs[i].scale = Vector3.ONE * (.5 + u * 1.7) * smoothstep(1, .8, u) * smoothstep(0, .06, u)
	p.moon.rotation.z = sin(t * .3) * .04

# ---------- the cars change places ----------
static func _swap(b: Node, st: Dictionary) -> void:
	var pick: Array = range(3).filter(func(k): return k != st.last)
	var j: int = await N.agree("swap", pick.pick_random())
	st.last = j
	var a: int = order[j]
	var c: int = order[j + 1]
	b._say("All change!", "The %s and the %s swap places" % [NAMES[a].to_lower(), NAMES[c].to_lower()])
	var mid := (home(j) + home(j + 1)) / 2
	b._look(Vector3(mid, 0, 10), 88.0)
	await b.wait(1.0)
	G.sfx("creak", .7)
	var from: Array = [off[a], off[c]]
	var stuck := func():
		# whoever and whatever is on board comes too
		for q in b.prizes: if q.at >= 0 and not q.fly: q.node.position = pos(q.at)
		for k in b.traps: b.traps[k].node.position = pos(k) + Vector3(0, b.TOP + .16, .2)
		for k in G.players.size(): if car_of(G.players[k].pos) in [a, c]: b.g[k].position = b._stand(k)
	for k in G.players.size(): if car_of(G.players[k].pos) in [a, c]: b.g[k].mood = "happy"
	var tw := b.create_tween()
	tw.tween_method(func(u: float):
		# straight out, along, and straight back in, so it never touches its neighbours
		_put(b.parts, a, from[0] + Vector3(PITCH * smoothstep(.3, .72, u), 0, LANE * smoothstep(0, .3, u) * smoothstep(1, .72, u)))
		_put(b.parts, c, from[1] - Vector3(PITCH * smoothstep(.36, .68, u), 0, 0))
		# the bellows fold up while they are apart
		for q in [a, c]: b.parts.joins[q].scale.x = clampf(maxf(1 - u / .1, (u - .9) / .1), .04, 1)
		stuck.call(), 0.0, 1.0, 2.9)
	tw.parallel().tween_callback(G.sfx.bind("whoosh", .6)).set_delay(.7)
	await tw.finished
	order[j] = c
	order[j + 1] = a
	st.order = order.duplicate()
	show(b.parts, st)
	stuck.call()
	G.sfx("land", .7)
	for q in [a, c]: Fx.ring(b.world, Vector3(home(order.find(q)), LOW + .2, 12), "ffd84a", 9.0, .5)
	for k in G.players.size(): b.g[k].mood = "idle"
	b._settle()
	await b.wait(.8)

# ---------- the tunnel ----------
static func _tunnel(b: Node, i: int) -> void:
	var on: Array = b.on(roof()).filter(func(k): return k != i and not b.spared(k))
	b._say("Tunnel!", "Everyone on the roof is knocked off" if on else "Nobody was on the roof")
	G.say("tunnel")
	b._look(Vector3(2, 2, 0), 112.0)
	G.sfx("gulp", .5)
	await b.wait(1.0)
	var n := _arch(b.world)
	b.parts.dark = true
	var left := on.duplicate()
	G.sfx("whoosh", .5)
	var tw := b.create_tween()
	tw.tween_method(func(x: float):
		n.position.x = x
		for k in left.duplicate():
			if b.g[k].position.x > x - 3.4:
				left.erase(k)
				G.sfx("hit", .8)
				b.g[k].mood = "sad"
				Fx.burst(b.world, b.g[k].position + Vector3(0, 1.4, 0), ["ffd84a", "fff0d0", "f03a22"], 14, 7.0, .25)
				G.players[k].pos = below(G.players[k].pos)
				b._hop(b.g[k], b._stand(k), .8, 2.2), 104.0, -230.0, 3.6)
	await tw.finished
	n.queue_free()
	b.parts.dark = false
	b._settle()
	if on: b._say("Mind your head", "3 tips lost each")
	for k in on: b.fine(k, 3)
	if on: b._look(b.g[on[0]].position, 44.0)
	await b.wait(1.2 if on else .4)

## A mountain with a hole in it. The hole is just too low for anybody on the roof.
static func _arch(w: Node3D) -> Node3D:
	Way.it("tunnel", ["air"])
	var n := Kit.grp(w, 104, 0, 0)
	for x in [0.0, 126.0]:
		Kit.add(n, Kit.extrude(Kit.poly([[-20.0, LOW], [-20.0, 15.5], [-15, 21.5], [6, 21.5], [12.6, 17], [16.9, 10], [16.9, LOW], [14.6, LOW], [14.6, 9.4], [12.4, 11.6], [-12.6, 11.6], [-14.6, 9.4], [-14.6, LOW]]), 5.0), Kit.flat("a8452a"), Vector3(x, 0, 0), 1.0, {line = .004, ry = -PI / 2})
		# cut stones round the mouth
		for d in [-1, 1]: Kit.add(n, Kit.extrude(Kit.poly([[-16.8, LOW], [-16.8, 10.2], [-13.6, 13.6], [13.4, 13.6], [16.5, 10.2], [16.5, LOW], [14.6, LOW], [14.6, 9.4], [12.4, 11.6], [-12.6, 11.6], [-14.6, 9.4], [-14.6, LOW]]), .5), Kit.flat("ffb81c"), Vector3(x + d * 2.76, 0, 0), 1.0, {line = .0036, ry = -PI / 2})
	for x in [0.0, 126.0]: for i in 5: Kit.paper(n, Kit.rrect([1.7, 1.2, 1.5][i % 3], 1.1, .3), "c4572e", Vector3(x + [-1.1, 1.2, -.3][i % 3], -4.4 + i * 3.0, 16.93))
	# the rock behind you all the way through, with a lamp every so often
	Kit.add(n, Kit.extrude(Kit.rrect(120.0, 27, .6), 3.6), Kit.flat("6a2440"), Vector3(63, 7.6, -17.6), 1.0, {line = .004})
	for i in 9:
		Kit.paper(n, Kit.ell(2.6, 2.6, 30), "a8452a", Vector3(10 + i * 13, 13.4, -15.76))
		Kit.add(n, Kit.ball(), Kit.flat("ffe08a"), Vector3(10 + i * 13, 13.4, -15.3), .8, {line = .0034})
	Way.made()
	Kit.bake(n)
	return n

# ---------- the "!" spaces ----------
const EVENTS := {11: "Emergency brake", 24: "Folding bunk", 32: "Soup of the day", 45: "Pull the lever"}
static func event(b: Node, i: int, id: int, st: Dictionary) -> void:
	match id:
		11: await _brake(b, i)
		99: await _tunnel(b, -1)   # only for the checks
		24: await _spring(b, i)
		32: await _soup(b, i)
		45:
			await _swap(b, st)
			b._follow(i)
			b.give(i, 4)
			b._say("Right on time", "%s earns 4 tips" % G.players[i].name)
			await b.wait(1.1)

## Everybody else is thrown two spaces on, and their change rolls to whoever pulled the cord.
static func _brake(b: Node, i: int) -> void:
	b._say("Emergency brake", "Everyone else tumbles forward 2 and drops 2 tips")
	b._wide()
	await b.wait(1.1)
	G.sfx("creak", .5)
	G.sfx("crack", .7)
	var on := range(G.players.size()).filter(func(k): return k != i and not b.spared(k))
	var sum := 0
	for n in 2:
		var last: Tween
		for k in on:
			G.players[k].pos = next(G.players[k].pos)[0]
			b.g[k].mood = "sad"
		for k in on: last = b._hop(b.g[k], b._stand(k), .45, 2.4)
		if last: await last.finished
		G.sfx("land", 1 + n * .1)
	for k in on: sum += b.take(k, 2)
	await b.wait(.5)
	b._settle()
	b._follow(i)
	if sum: b.give(i, sum)
	b._say("Lost property", "%s finds %d tips" % [G.players[i].name, sum])
	await b.wait(1.2)

## The mattress folds up with you on it.
static func _spring(b: Node, i: int) -> void:
	b._say("Folding bunk", "%s is launched towards a golden shaker" % G.players[i].name)
	var goal: int = b.near(i)
	var spots := MAP.keys().filter(func(q): return steps(q, goal) in [2, 3, 4] and q != G.players[i].pos)
	var to: int = await N.agree("bunk", spots.pick_random())
	var g: Node3D = b.g[i]
	var from := g.position
	for q in 10:
		g.position.y = from.y + (.25 if q % 2 else 0.0)
		G.sfx("creak", .8 + q * .06)
		await b.wait(.07)
	G.sfx("jump", .7)
	G.sfx("whoosh", .8)
	Fx.burst(b.world, from, ["fff6da", "8a4cc4", "ffffff"], 26, 9.0, .3)
	G.players[i].pos = to
	var e: Vector3 = b._stand(i)
	b._look((from + e) / 2, clampf(from.distance_to(e) * 1.5, 46, 104))
	var tw := b.create_tween()
	tw.tween_method(func(u: float):
		g.rotation.z = -smoothstep(.04, .96, u) * TAU * 2
		g.position = from.lerp(e, u) + Vector3(0, sin(u * PI) * 13, 0), 0.0, 1.0, 1.2)
	await tw.finished
	g.rotation.z = 0
	G.sfx("land")
	Fx.ring(b.world, e, "ffd84a", 4.0, .5)
	b._follow(i)
	b._say(b._far_off(b.gap(i)))
	b._settle()
	await b.wait(1.1)

## A bowl of it, for somebody else.
static func _soup(b: Node, i: int) -> void:
	b._say("Soup of the day", "%s can send it to anyone" % G.players[i].name)
	var k: int = await b.pick(i, "Who ordered the soup?", false, func(o):
		o.sort_custom(func(x, y): return G.players[x].shakers * 100 + G.players[x].tips > G.players[y].shakers * 100 + G.players[y].tips)
		return o)
	b._follow(k)
	await b.wait(.6)
	if b.spared(k):
		await b.wait(1.0)
		return
	Way.it("falling soup", ["air"])
	var n := Kit.grp(b.world)
	Kit.add(n, Kit.lathe([[0, 0], [.8, 0], [.9, .25], [1.7, .8], [1.95, 1.6], [1.7, 1.6], [0, 1.45]], 34), Kit.flat("fff0d0"), Vector3.ZERO, 1.0, {line = .0036})
	Kit.add(n, Kit.lathe([[1.68, 1.5], [0, 1.52]], 34), Kit.flat("f03a22"), Vector3.ZERO, 1.0, {line = 0.0})
	Way.made()
	var e: Vector3 = b.g[k].position
	G.sfx("whoosh", .7)
	var tw := b.create_tween()
	tw.tween_method(func(u: float):
		n.position = e + Vector3(0, 3.4 + (1 - u * u) * 26, 0)
		n.rotation.z = PI * smoothstep(.2, 1, u), 0.0, 1.0, .75)
	await tw.finished
	n.queue_free()
	G.sfx("splash")
	Fx.burst(b.world, e + Vector3(0, 2.6, 0), ["f03a22", "ff8a1f", "fff0d0"], 26, 9.0, .35)
	b._sip(k, 1)
	b.take(k, 4)
	await b.wait(1.5)

# ---------- the train ----------
static func build(w: Node3D) -> Dictionary:
	order = [0, 1, 2, 3]
	off = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
	Way.fresh_()
	var out := {wheels = [], puffs = [], lamps = [], cars = [], joins = [], spaces = {}, dark = false}
	_desert(w, out)
	var gs := []
	for c in 4:
		out.cars.append(Kit.grp(w))
		gs.append(Kit.grp(out.cars[c]))
		_car(gs[c], out, c)
	var ends := Kit.grp(w)
	_caboose(ends, out, w)
	_engine(ends, out, w)
	for a in MAP: for b in MAP[a].slice(4):
		if RIDES.has("%d-%d" % [a, b]): continue
		Way.it("road %d-%d" % [a, b])
		var c := road_of(a, b)
		Way.road(ends if a < 10 else gs[car_of(a)], pos(a), pos(b), c[0], c[1])
	Way.settle(w)
	for n in gs + [ends]: Kit.bake(n)
	for id in MAP:
		Way.it("space %d" % id)
		out.spaces[id] = Way.space(w if id < 10 else out.cars[car_of(id)], pos(id), kind(id))
	Kit.done()
	return out

## The night going by. One stretch of desert, over and over, so it never runs out.
static func _desert(w: Node3D, out: Dictionary) -> void:
	var s := Kit.grp(w)
	Way.it("~sand")
	Way.lay(s, Way.rect(-300, -84, 300, 110, 1), "7a2c5a", LOW)
	Way.mark(LOW, Way.rect(-300, -84, 300, 110, 1))
	Way.it("sky", ["fixed"])
	for q in [["2a1450", 60.0], ["57246e", 26.0], ["a83a5e", 14.0], ["f0641c", 5.0]]: Kit.paper(s, Kit.poly([[-300, LOW], [300, LOW], [300, LOW + q[1]], [-300, LOW + q[1]]]), q[0], Vector3(0, 0, -86 + (60 - q[1]) * .02))
	var r := Sets.rng(9)
	for i in 60: Kit.paper(s, Sets.spark(r.randf_range(.5, 1.2), .16), "ffe9a8", Vector3(r.randf_range(-130, 130), r.randf_range(23, 50), -84.6))
	for i in 7: Kit.paper(s, Kit.poly([[-17, 0], [-14, 9], [-8, 10], [-6, 14], [7, 14.6], [9, 8], [15, 7], [19, 0]]), ["8a2f5c", "6a2454"][i % 2], Vector3(-132 + i * 44, LOW, -84.4 + (i % 2) * .1))
	Kit.bake(s)
	out.moon = Kit.grp(w, 52, 34, -84)
	Kit.paper(out.moon, Kit.ell(8, 8, 48), "ffe08a")
	for q in [[-2.6, 2, 1.6], [2.8, -1, 2.1], [-1.4, -3.6, 1.1]]: Kit.paper(out.moon, Kit.ell(q[2], q[2] * .9, 24), "ffc53d", Vector3(q[0], q[1], .02))
	Kit.bake(out.moon)
	out.land = Kit.grp(w)
	var g := Kit.grp(out.land)
	# both tracks: a sleeper every four steps, and the rails, which look the same wherever they are
	for z0 in [0.5, .5 + LANE]:
		Way.it("~track")
		Way.lay(g, Way.rect(-190, z0 - 12.6, 290, z0 + 12.6, 1), "5a1f48", LOW + .02)
		for i in 120: Way.lay(g, Kit.rrect(1.5, 24, .2), "74344a", LOW + .04, Vector2(-188 + i * 4, z0))
		for d in [-1, 1]:
			Way.it("rail %d %d" % [z0, d], ["fixed", "car 0", "car 1", "car 2", "car 3", "caboose", "engine", "boiler"])   # the wheels stand on it
			Kit.add(g, Way.sweep([Vector3(-190, LOW + .05, z0 + d * 10), Vector3(290, LOW + .05, z0 + d * 10)], Way.box(.6, .5)), Kit.flat("e8a45c"), Vector3.ZERO, 1.0, {line = .0034})
	for k in range(-1, 3):
		var x: float = k * LAP
		Way.it("~sand")
		var q := Sets.rng(4)
		for i in 26:
			var z := q.randf_range(-78, -18) if i % 3 else q.randf_range(46, 90)
			Way.lay(g, Kit.ell(q.randf_range(2, 5), q.randf_range(.5, 1.1), 20), ["8f3a62", "69244f"][i % 2], LOW + .02, Vector2(x + q.randf_range(-50, 50), z))
		# telegraph poles, and what grows out here
		for i in 4:
			Way.it("pole %d %d" % [k, i])
			var px := x - 40 + i * 25
			Way.shade(g, px, LOW, -23, 1.4, .6, "4a1a40")
			Kit.add(g, Kit.cyl(.28, .36, 13, 12), Kit.flat("4a1f38"), Vector3(px, LOW + 6.5, -24), 1.0, {line = .0034})
			for y in [11.0, 12.2]: Kit.add(g, Kit.extrude(Kit.rrect(4.2, .4, .1), .36), Kit.flat("4a1f38"), Vector3(px, LOW + y, -23.7), 1.0, {line = .003})
		for e in [[-46, -38, 2.6], [-14, -46, 3.2], [12, -34, 2.3], [37, -52, 3.4], [-30, 52, 2.4], [22, 56, 2.8]]:
			Way.it("cactus %d %d" % [k, e[0]])
			Way.shade(g, x + e[0] + .6, LOW, e[1] + .6, e[2] * 1.2, e[2] * .5, "4a1a40")
			Sets.cactus(g, Vector3(x + e[0], LOW + .02, e[1]), e[2])
		for e in [[-2, -58, 5.0], [30, -40, 3.6], [-38, -66, 6.0], [-4, 50, 3.4]]:
			Way.it("boulder %d %d" % [k, e[0]])
			Way.shade(g, x + e[0] + .8, LOW, e[1] + .6, e[2] * 1.3, e[2] * .7, "4a1a40")
			var n := Kit.grp(g, x + e[0], LOW, e[1])
			n.scale = Vector3.ONE * e[2]
			Kit.add(n, Kit.extrude(Kit.bez(-1.1, 0, [[-1.2, .5, -.8, 1.0, -.3, 1.0], [.1, 1.0, .3, .7, .6, .72], [1.0, .7, 1.2, .3, 1.15, 0]]), 1.0), Kit.flat("b8452e"), Vector3.ZERO, 1.0, {line = .0036})
			Kit.paper(n, Kit.bez(-.86, .14, [[-.9, .5, -.62, .84, -.3, .84], [-.05, .84, -.36, .4, -.3, .14]]), "e0643a", Vector3(0, 0, .505))
	Kit.bake(g)

## What every car shares: a floor you walk through, a wall behind it, the roof on top, and wheels.
static func _shell(g: Node3D, out: Dictionary, par: Node3D, x0: float, x1: float, c: Dictionary, rx0 := 0.0, rx1 := 0.0) -> void:
	if rx1 <= rx0:
		rx0 = x0
		rx1 = x1
	Way.floor_(g, Way.rect(x0, -11, x1, 12, .8), 0, 1.0, c.floor, c.rim, c.side, .4)
	Way.floor_(g, Way.rect(rx0, -11, rx1, -1, .8), HIGH, HIGH - .02, c.roof, c.rim, c.wall, .4)
	# a skirt under the floor, a gold line along it
	Kit.add(g, Kit.extrude(Kit.rrect(x1 - x0 - .4, 2.5, .3), 23.0), Kit.flat(c.side), Vector3((x0 + x1) / 2, -2.27, 1.0), 1.0, {line = .0036})
	Kit.paper(g, Kit.rrect(x1 - x0 - 1.4, .22, .08), "ffd84a", Vector3((x0 + x1) / 2, -3.2, 12.52))
	# buffers, short enough that two never touch
	for e in [[x0 - .24, -1], [x1 + .24, 1]]:
		for z in [5.5, -4.5]: Kit.add(g, Kit.lathe([[0, -.24], [.5, -.24], [.5, .24], [0, .24]], 18), Kit.flat("ffb81c"), Vector3(e[0], -2.0, z), 1.0, {line = .003, rz = PI / 2})
	for x in [x0 + 3.0, x0 + 6.4, x1 - 6.4, x1 - 3.0]:
		var n := Kit.grp(par, x, LOW + 2.06, 11.2)
		_wheel(n, 1.5)
		out.wheels.append(n)

## What holds a car to the next one: a plate to walk over, folding bellows round the way through, and a bar with a pin in it
## under the floor. It belongs to the car on the left, and goes along when that car changes places.
const JOIN := PITCH - WIDTH
## On a car it is a piece of its own, so it can fold away while the cars change places.
static func _coupling(par: Node3D, x: float, c: int) -> Node3D:
	Way.it("coupling %d" % c, ["caboose", "engine", "car 0", "car 1", "car 2", "car 3"])
	var g := Kit.grp(par, x)
	x = 0.0
	# it belongs to the car on its left, and stops a hair short of the next one
	var w := JOIN - .12
	var mid := x + .02 + w / 2
	# the plate, with a gold edge and treads
	Kit.add(g, Kit.extrude(Kit.rrect(w, .5, .06), 11.6), Kit.flat("3a1c4e"), Vector3(mid, -.29, 5.4), 1.0, {line = .003})
	for i in 7: Kit.add(g, Kit.extrude(Kit.rrect(w - .34, .3, .08), 0), Kit.flat("7a4a98"), Vector3(mid, -.032, .9 + i * 1.5), 1.0, {line = 0.0, rx = -PI / 2})
	Kit.paper(g, Kit.rrect(w - .1, .16, .05), "ffb81c", Vector3(mid, -.29, 11.215))
	# the bellows, as tall as the wall
	Kit.add(g, Kit.extrude(Kit.rrect(w, HIGH - .5, .1), 8.6), Kit.flat("2a1240"), Vector3(mid, (HIGH - .5) / 2 - .02, -5.7), 1.0, {line = .003})
	for i in 3: Kit.paper(g, Kit.rrect(.2, HIGH - .9, .08), "5c3478", Vector3(mid + (i - 1) * .4, (HIGH - .5) / 2 - .02, -1.385))
	# the bar and its pin
	Kit.add(g, Kit.extrude(Kit.rrect(w, .8, .14), 1.5), Kit.flat("ffb81c"), Vector3(mid, -2.0, 10.2), 1.0, {line = .0032})
	Kit.paper(g, Kit.ell(.27, .27, 20), Kit.INK, Vector3(mid, -2.0, 10.96))
	Kit.paper(g, Kit.ell(.19, .19, 20), "f03a22", Vector3(mid, -2.0, 10.97))
	Kit.bake(g)
	return g

static func _wheel(n: Node3D, r: float) -> void:
	Kit.add(n, Kit.lathe([[0, -.5], [r, -.5], [r, .5], [0, .5]], 32), Kit.flat("2a1024"), Vector3.ZERO, 1.0, {line = .0034, rx = PI / 2})
	Kit.paper(n, Kit.ell(r * .78, r * .78, 30), "f0641c", Vector3(0, 0, .51))
	for k in 3: Kit.paper(n, Kit.rrect(r * 1.5, r * .2, .05), "2a1024", Vector3(0, 0, .52 + k * .002), {rz = k * PI / 3})
	Kit.paper(n, Kit.ell(r * .24, r * .24, 18), "ffd84a", Vector3(0, 0, .54))
	Kit.bake(n)

## A window in the wall, with the night in it.
static func _window(g: Node3D, x: float, y: float, w: float, h: float, frame: String, z := -.96) -> void:
	Kit.paper(g, Kit.rrect(w + .24, h + .24, .4), Kit.INK, Vector3(x, y, z))
	Kit.paper(g, Kit.rrect(w, h, .34), frame, Vector3(x, y, z + .012))
	Kit.paper(g, Kit.rrect(w - .5, h - .5, .22), Kit.INK, Vector3(x, y, z + .024))
	Kit.paper(g, Kit.rrect(w - .7, h - .7, .18), "2a1a5e", Vector3(x, y, z + .036))
	Kit.paper(g, Kit.poly([[-(w - .9) / 2, -(h - .9) / 2], [(w - .9) / 2, -(h - .9) / 2], [(w - .9) / 2, -h * .12], [w * .1, -h * .2], [-w * .12, 0], [-(w - .9) / 2, -h * .06]]), "a83a5e", Vector3(x, y, z + .048))
	Kit.paper(g, Sets.spark(.3, .1), "ffe9a8", Vector3(x + w * .2, y + h * .2, z + .048))

const LOOK := [
	{floor = "18a09a", rim = "ffd84a", side = "0b6f72", roof = "0fc3b4", wall = "0a5a62"},
	{floor = "a678dc", rim = "ffb81c", side = "4a2080", roof = "8a4cc4", wall = "57279a"},
	{floor = "ffc9a0", rim = "fff0d0", side = "a81c2c", roof = "f03a22", wall = "c42a2c"},
	{floor = "e0a058", rim = "7d1f44", side = "c4560a", roof = "ffb81c", wall = "e8821c"}]

## The name on the side of a car. Every car was painted by somebody else, in its own colours.
const PAINT := [["Cocktail Express", "script", 13.6, 1.95, "ffe9a8", "3f0a22", {}], ["Bar car", "deco", 9.0, 1.4, "ffe9a8", "", {}],
	["Sleeper", "brush", 8.4, 1.9, "ffd84a", "2a1152", {wave = .1}], ["Dining car", "western", 11.0, 1.4, "fff0d0", "5c0f1a", {flare = .12}],
	["Baggage", "stencil", 9.6, 1.4, "fff0d0", "", {}]]
static func _painted(g: Node3D, i: int, x: float) -> void:
	var q: Array = PAINT[i]
	var o := {bend = q[6], step = .012}
	if q[5]: o.merge({drop = q[5], by = .025})
	Letters.write(g, q[0], q[1], q[2], q[3], q[4], Vector3(x, -2.1, 12.52), o)
	# a painted flourish at each end of the name
	for d in [-1, 1]:
		var e: float = x + d * minf(8.2, q[2] / 2 + 1.2)
		if i == 0: Kit.paper(g, Kit.star(5, .55, .24), q[4], Vector3(e, -2.1, 12.53), {rz = PI / 2})
		elif i == 1: for k in 3: Kit.paper(g, Kit.rrect(1.5 - k * .4, .14, .05), q[4], Vector3(e + d * .2 * k, -1.75 - k * .35, 12.53))
		elif i == 2: Kit.paper(g, Kit.arc(.62, .42, PI * .6, PI * 1.95), q[4], Vector3(e, -2.1, 12.53))
		elif i == 3: Kit.paper(g, Kit.poly([[-.75, 0], [0, .42], [.75, 0], [0, -.42]]), "ffb81c", Vector3(e, -2.1, 12.53))
		else: Kit.paper(g, Kit.poly([[-.6, -.5], [.6, -.5], [0, .6]]), q[4], Vector3(e, -2.1, 12.53))

static func _car(g: Node3D, out: Dictionary, c: int) -> void:
	var X := home(c)
	var L: Dictionary = LOOK[c]
	Way.it("car %d" % c)
	_shell(g, out, out.cars[c], X - WIDTH / 2, X + WIDTH / 2, L)
	_painted(g, c + 1, X)
	out.joins.append(_coupling(out.cars[c], X + WIDTH / 2, c))
	# up on the roof: two vents at the back, out of the way
	for x in [-3.2, 3.2]:
		Way.it("vent %d %d" % [c, x], ["car %d" % c])
		Way.shade(g, X + x + .2, HIGH, -9.4, 1.0, .6, L.wall)
		Kit.add(g, Kit.lathe([[0, 0], [.5, 0], [.5, .7], [.95, .8], [.8, 1.2], [0, 1.3]], 22), Kit.flat("fff0d0"), Vector3(X + x, HIGH + .02, -9.5), 1.0, {line = .0034})
	match c:
		BAR: _bar(g, X, L)
		SLEEPER: _sleeper(g, X, L)
		DINING: _dining(g, X, L)
		BAGGAGE: _baggage(g, X, L)

static func _bar(g: Node3D, X: float, L: Dictionary) -> void:
	Way.it("~wall bar")
	# lit shelves of bottles, cut from paper
	Kit.paper(g, Kit.rrect(12.4, 5.2, .5), Kit.INK, Vector3(X, 4.6, -.96))
	Kit.paper(g, Kit.rrect(12.1, 4.9, .4), "ffb81c", Vector3(X, 4.6, -.95))
	for y in [2.5, 4.9]: Kit.paper(g, Kit.rrect(12.1, .22, .04), "8f1f4a", Vector3(X, y, -.93))
	for i in 14:
		var y: float = 2.61 if i < 7 else 5.01
		var h: float = [1.0, .84, .95, .78][i % 4]
		Kit.paper(g, Kit.bez(-.46, 0, [[.46, 0], [.46, 1.1 * h], [.44, 1.4 * h, .17, 1.4 * h, .17, 1.6 * h], [.17, 2.1 * h], [-.17, 2.1 * h], [-.17, 1.6 * h], [-.17, 1.4 * h, -.44, 1.4 * h, -.46, 1.1 * h]]), ["f03a22", "0fa39a", "8a4cc4", "fff0d0", "ff6f9c"][i % 5], Vector3(X - 5.1 + (i % 7) * 1.7, y, -.92))
		Kit.paper(g, Kit.rrect(.62, .5, .06), "fff8e4" if i % 5 != 3 else "f03a22", Vector3(X - 5.1 + (i % 7) * 1.7, y + .55 * h, -.91))
	for d in [-1, 1]: _window(g, X + d * 7.7, 4.6, 2.2, 3.6, "fff0d0")
	# the counter, with three things on it
	Way.it("bar counter")
	Way.shade(g, X + .4, 0, 2.6, 7.2, 1.5, L.side)
	Kit.add(g, Kit.extrude(Way.block(12.6, 2.2, .05), 1.8), Kit.flat("f0641c"), Vector3(X, 1.12, 2.0), 1.0, {line = .0036})
	for i in 7: Kit.paper(g, Kit.rrect(1.4, 1.5, .16), "ff8a1f", Vector3(X - 5.1 + i * 1.7, 1.1, 2.915))
	Kit.add(g, Kit.extrude(Way.rect(X - 6.7, .7, X + 6.7, 3.3, .4), .3), Kit.flat("fff0d0"), Vector3(0, 2.38, 0), 1.0, {line = .0036, rx = -PI / 2})
	Props.martini(g, Vector3(X - 4.4, 2.54, 2.0), .82)
	Props.ice_bucket(g, Vector3(X + .2, 2.54, 1.9), .72)
	Props.bottle(g, Vector3(X + 4.6, 2.54, 1.9), 3, .72)

static func _sleeper(g: Node3D, X: float, L: Dictionary) -> void:
	Way.it("~wall sleeper")
	for d in [-1, 1]: _window(g, X + d * 6.6, 5.4, 3.4, 3.0, "ffd84a")
	# the upper bunk is a place to stand, on four legs
	Way.it("bunk", ["car 1"])
	Way.shade(g, X + .6, 0, 1.6, 5.2, 2.4, L.side)
	Way.floor_(g, Way.rect(X - 3.6, -.8, X + 4.8, 3.9, .5), 4, .7, "ff9fc0", "fff0d0", "ff6f9c", .3)
	for x in [-3.2, 4.4]: Kit.add(g, Kit.extrude(Way.block(.5, 3.28, .02), .5), Kit.flat("ffb81c"), Vector3(X + x, 1.66, 3.4), 1.0, {line = .0034})
	# somebody is asleep in the lower one
	Kit.add(g, Kit.extrude(Way.block(6.4, 1.0, .1), 2.4), Kit.flat("fff0d0"), Vector3(X + .6, .52, 1.6), 1.0, {line = .0036})
	Kit.add(g, Kit.extrude(Kit.bez(-1.5, 0, [[-1.5, .8, -1.0, 1.0, 0, 1.0], [1.6, 1.0, 2.4, .8, 2.5, 0]]), 2.0), Kit.flat("0fa39a"), Vector3(X + 1.2, 1.04, 1.6), 1.0, {line = .0034})
	for d in [-1, 1]: Way.it("sleeper lamp %d" % d); _lamp(g, X + d * 7.6, 2.2, L)
	Way.it("bunk ladder", ["bunk"])
	Way.ladder(g, UP_BUNK[0], UP_BUNK[1], 1.7, "ffd84a", "fff0d0")
	Way.it("roof ladder", ["bunk", "car 1"])
	Way.ladder(g, UP_ROOF[0], UP_ROOF[1], 1.3, "ffd84a", "fff0d0")

static func _lamp(g: Node3D, x: float, z: float, L: Dictionary) -> void:
	Way.shade(g, x + .2, 0, z, 1.2, .7, L.side)
	Kit.add(g, Kit.lathe([[0, 0], [.7, 0], [.7, .2], [.14, .35], [.14, 2.6], [1.05, 2.6], [.55, 3.7], [0, 3.7]], 24), Kit.flat("ffd84a"), Vector3(x, .02, z), 1.0, {line = .0034})

static func _dining(g: Node3D, X: float, L: Dictionary) -> void:
	Way.it("~wall dining")
	# kitchen tiles behind, with pans hung on them
	Kit.paper(g, Kit.rrect(12.4, 4.4, .4), Kit.INK, Vector3(X, 5.0, -.96))
	Kit.paper(g, Kit.rrect(12.1, 4.1, .3), "fff0d0", Vector3(X, 5.0, -.95))
	for i in 8: for k in 3: if (i + k) % 2: Kit.paper(g, Kit.rrect(1.4, 1.25, .08), "ffd9b0", Vector3(X - 5.2 + i * 1.485, 3.68 + k * 1.32, -.94))
	Kit.paper(g, Kit.rrect(11.0, .2, .05), Kit.INK, Vector3(X, 6.7, -.92))
	for i in 5:
		var r: float = [.72, .56, .8, .6, .7][i]
		Kit.paper(g, Kit.rrect(.18, 1.5, .05), Kit.INK, Vector3(X - 4.6 + i * 2.3, 6.0, -.91))
		Kit.paper(g, Kit.ell(r, r, 28), Kit.INK, Vector3(X - 4.6 + i * 2.3, 4.8, -.90))
		Kit.paper(g, Kit.ell(r - .1, r - .1, 28), ["0fa39a", "f03a22", "ffb81c"][i % 3], Vector3(X - 4.6 + i * 2.3, 4.8, -.89))
	for d in [-1, 1]: _window(g, X + d * 7.7, 5.0, 2.2, 3.4, "ffd84a")
	Way.it("stove")
	Way.shade(g, X - 7.1, 0, 1.6, 1.8, 1.3, "e08a5c")
	Kit.add(g, Kit.extrude(Way.block(2.4, 2.3, .05), 2.2), Kit.flat("fff0d0"), Vector3(X - 7.3, 1.17, 1.0), 1.0, {line = .0036})
	Kit.paper(g, Kit.rrect(1.9, 1.0, .14), "0b4a58", Vector3(X - 7.3, 1.0, 2.115))
	Kit.add(g, Kit.lathe([[0, 0], [.8, 0], [.85, .9], [.95, 1.0], [0, 1.1]], 26), Kit.flat("0fa39a"), Vector3(X - 7.3, 2.34, 1.0), 1.0, {line = .0034})
	Way.it("dining table")
	Way.shade(g, X + 7.4, 0, 1.6, 1.7, 1.2, "e08a5c")
	Kit.add(g, Kit.lathe([[0, 0], [.9, 0], [.25, .4], [.25, 1.9], [1.35, 2.0], [1.35, 2.3], [0, 2.3]], 32), Kit.flat("0fa39a"), Vector3(X + 7.6, .02, 1.2), 1.0, {line = .0036})
	Kit.add(g, Kit.lathe([[0, 0], [.42, 0], [.3, .3], [.3, .9], [0, .9]], 18), Kit.flat("ffd84a"), Vector3(X + 7.6, 2.34, 1.2), 1.0, {line = .0034})

static func _baggage(g: Node3D, X: float, L: Dictionary) -> void:
	Way.it("~wall baggage")
	for d in [-1, 1]:
		Kit.paper(g, Kit.rrect(5.4, 5.4, .3), Kit.INK, Vector3(X + d * 5.6, 4.2, -.96))
		Kit.paper(g, Kit.rrect(5.1, 5.1, .22), "ffb81c", Vector3(X + d * 5.6, 4.2, -.95))
		for a in [-1, 1]: Kit.paper(g, Kit.rrect(6.2, .5, .06), "c4560a", Vector3(X + d * 5.6, 4.2, -.94 + a * .004), {rz = a * PI / 4})
	# cases, piled either side of the chute
	for q in [[-7.0, 1.4, 3.2, 2.2, "f03a22"], [7.0, 1.4, 3.2, 1.9, "8a4cc4"]]:
		Way.it("cases %d" % q[0])
		Way.shade(g, X + q[0] + .3, 0, q[1] + .3, 2.0, 1.1, L.side)
		_case(g, X + q[0], .02, q[1], q[2], q[3], q[4])
		_case(g, X + q[0] - .2, q[3] + .06, q[1], q[2] - .8, 1.5, "0fa39a")
	Way.it("slide chute", ["car 3"])
	Way.chute(g, chute(), 2.3, "f03a22", "fff0d0")

static func _case(g: Node3D, x: float, y: float, z: float, w: float, h: float, c: String) -> void:
	Kit.add(g, Kit.extrude(Way.block(w, h, .2), 1.7), Kit.flat(c), Vector3(x, y + h / 2, z), 1.0, {line = .0036})
	for d in [-1, 1]: Kit.paper(g, Kit.rrect(.26, h - .1, .03), "ffd84a", Vector3(x + d * w * .3, y + h / 2, z + .865))
	Kit.paper(g, Kit.star(5, h * .22, h * .1), "fff0d0", Vector3(x, y + h / 2, z + .865), {rz = PI / 2})

## The back of the train: an open platform, and a slide down from the roof to it.
static func _caboose(g: Node3D, out: Dictionary, w: Node3D) -> void:
	var L := {floor = "ff9a5c", rim = "fff0d0", side = "8f1f4a", roof = "ff6f9c", wall = "a81c55"}
	Way.it("caboose")
	_shell(g, out, w, -60.2, -40.7, L, -53.2, -40.7)
	_painted(g, 0, -50.4)
	_coupling(w, -40.7, 9)
	Way.it("~wall caboose")
	for x in [-50.4, -43.6]: _window(g, x, 4.9, 3.6, 3.2, "ffd84a")
	Kit.paper(g, Kit.rrect(2.3, 5.4, .3), Kit.INK, Vector3(-47.0, 2.9, -.96))
	Kit.paper(g, Kit.rrect(2.0, 5.1, .24), "ffb81c", Vector3(-47.0, 2.9, -.95))
	Kit.paper(g, Kit.ell(.18, .18, 14), Kit.INK, Vector3(-46.4, 2.7, -.94))
	Way.it("caboose sofa")
	Way.shade(g, -49.6, 0, 2.4, 3.4, 1.5, "c4562c")
	Sets.sofa(g, Vector3(-50.3, .03, 1.6), "0fa39a", 1.25)
	Way.it("caboose plant")
	Way.shade(g, -42.9, 0, 2.3, 1.2, .7, "c4562c")
	Sets.plant(g, Vector3(-43.3, .03, 1.8), .95, 1)
	Way.it("slide", ["caboose"])
	Way.shade(g, -56.6, 0, .6, 2.8, 3.2, "c4562c")
	Way.chute(g, curl(), 2.3, "ffd84a", "fff0d0")

## The front: the cab, where the tickets are, and the boiler.
static func _engine(g: Node3D, out: Dictionary, w: Node3D) -> void:
	var L := {floor = "f7b04a", rim = "f03a22", side = "3a1a4e", roof = "f0641c", wall = "57246e"}
	Way.it("engine")
	_shell(g, out, w, 40.7, 55.4, L)
	Way.it("~wall engine")
	_window(g, 44.4, 5.0, 4.0, 3.0, "ffd84a")
	# dials, and three lamps that say how close the tunnel is
	for q in [[51.9, 5.6, .8], [53.9, 5.2, .6]]:
		Kit.paper(g, Kit.ell(q[2], q[2], 28), Kit.INK, Vector3(q[0], q[1], -.96))
		Kit.paper(g, Kit.ell(q[2] - .1, q[2] - .1, 28), "ffd84a", Vector3(q[0], q[1], -.95))
		Kit.paper(g, Kit.ell(q[2] - .24, q[2] - .24, 28), "fff0d0", Vector3(q[0], q[1], -.94))
		Kit.paper(g, Kit.rrect(q[2] * .9, .1, .02), "f03a22", Vector3(q[0] + .1, q[1] + .1, -.93), {rz = .8})
	Way.it("ladder to the cab roof", ["engine"])
	Way.ladder(g, UP_CAB[0], UP_CAB[1], 1.9, "0fa39a", "fff0d0")
	Way.it("till")
	Way.shade(g, 46.4, 0, 3.0, 2.8, 1.0, "c4701c")
	out.till = Props.till(w, Vector3(45.8, .03, 2.4), 1.8)
	# the boiler
	Way.it("boiler", ["engine"])
	Kit.add(g, Kit.lathe([[0, 0], [4.6, 0], [4.6, 10.6], [3.9, 11.3], [0, 11.3]], 48), Kit.flat("4a2472"), Vector3(55.5, 1.4, -2.0), 1.0, {line = .004, rz = -PI / 2})
	for x in [57.6, 61.4, 65.0]: Kit.add(g, Kit.lathe([[4.5, -.3], [4.78, -.3], [4.78, .3], [4.5, .3], [4.5, -.3]], 48), Kit.flat("ffb81c"), Vector3(x, 1.4, -2.0), 1.0, {line = .0034, rz = -PI / 2})
	Kit.add(g, Kit.extrude(Kit.rrect(12.4, 1.6, .3), 20), Kit.flat("f03a22"), Vector3(61.8, -3.92, .5), 1.0, {line = .0036})
	Kit.paper(g, Kit.rrect(11.4, .24, .1), "ffd84a", Vector3(61.8, -3.5, 10.52))
	# a running board along the side of it, with a hand rail
	Way.floor_(g, Way.rect(55.9, 4.0, 67.6, 10.4, .8), -3.0, .1, "ff8a4a", "ffd84a", "f03a22", .3)
	for x in [57.0, 60.2, 63.4, 66.6]: Kit.add(g, Kit.cyl(.13, .13, 2.3, 12), Kit.flat("ffd84a"), Vector3(x, -1.84, 9.4), 1.0, {line = .003})
	Kit.add(g, Kit.extrude(Kit.rrect(10.4, .3, .12), .3), Kit.flat("ffd84a"), Vector3(61.8, -.6, 9.4), 1.0, {line = .0034})
	Kit.add(g, Kit.extrude(Kit.poly([[0, 0], [4.4, 0], [0, 3.0]]), 18), Kit.flat("ffb81c"), Vector3(68.1, LOW + .7, .5), 1.0, {line = .0036})
	Kit.add(g, Kit.lathe([[0, 0], [1.3, 0], [1.3, .9], [.8, 1.2], [.9, 3.0], [1.9, 4.6], [1.6, 5.0], [0, 5.0]], 32), Kit.flat("f03a22"), Vector3(62.0, 5.6, -2.0), 1.0, {line = .0038})
	Kit.add(g, Kit.lathe([[0, 0], [1.1, 0], [1.1, .9], [.6, 1.6], [0, 1.6]], 28), Kit.flat("ffd84a"), Vector3(58.6, 5.7, -2.0), 1.0, {line = .0036})
	Kit.add(g, Kit.lathe([[0, 0], [1.2, 0], [1.5, 1.2], [0, 1.2]], 28), Kit.flat("ffe08a"), Vector3(66.7, 3.4, -2.0), 1.0, {line = .0036, rz = -PI / 2})
	for x in [58.6, 63.6]:
		var n := Kit.grp(w, x, LOW + 2.86, 11.2)
		_wheel(n, 2.3)
		out.wheels.append(n)
	for i in 3:
		Way.it("~lamp %d" % i)
		Kit.paper(g, Kit.ell(.62, .62, 26), Kit.INK, Vector3(48.0, 6.8 - i * 1.5, -.96))
		Kit.paper(g, Kit.ell(.5, .5, 26), "2a1a3e", Vector3(48.0, 6.8 - i * 1.5, -.95))
		out.lamps.append(Kit.paper(w, Kit.ell(.5, .5, 26), ["3fd06a", "ffd84a", "ff4a2c"][i], Vector3(48.0, 6.8 - i * 1.5, -.93)))
	for i in 6:
		Way.it("smoke %d" % i, ["air"])
		var n := Kit.grp(w)
		for q in [[0, 0, 1.0], [-.9, -.2, .7], [.8, .1, .75]]: Kit.add(n, Kit.ball(), Kit.flat("fff0d0"), Vector3(q[0], q[1], 0), q[2], {line = .003})
		Kit.bake(n)
		out.puffs.append(n)
