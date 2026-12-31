class_name Lounge
## Board one: the Starlite Lounge after dark. The players are garnish-sized. The bar top is one country, the stools below it
## another, and the shelves behind it go up and up. A ladder on a bottle is the way to the top.
const NAME := "Starlite Lounge"
const ABOUT := "Climb a bottle to the top shelf. Get off the bar before the pitcher tips over."

## id: [x, z, height, kind, next...]
static var MAP := _map()
static func _map() -> Dictionary:
	var m := {}
	m[0] = [-50.0, 12.6, 0, "S", 1]
	# along the front of the bar
	Way.run(m, range(1, 15), "TLTVTBETHTVTLT", -43.4, 42.6, 0, 12.4)
	m[4].append(70)
	m[10].append(40)
	m[14].append(15)
	m[15] = [49.4, 7.6, 0, "G", 16]
	# up the bottle, and back along the shelf
	Way.run(m, range(16, 30), "MTHVTLETBTVLTM", 40.4, -39.6, 7, -8.0)
	m[19].append(80)
	m[29].append(30)
	m[30] = [-53.0, 5.4, 0, "G", 0]
	# the bar stools, one space each
	Way.run(m, range(40, 49), "MTLETBTVT", 30.0, -40.4, -4.2, 23.4, .0)
	m[48].append(0)
	# across the tray
	Way.run(m, range(70, 74), "TEMT", -17.4, 3.6, .5, 3.4, .0)
	m[73].append(9)
	# the top shelf
	Way.run(m, range(80, 85), "LTEHM", 12.0, -14.4, 14, -14.6, .0)
	m[84].append(72)
	return m

const PRIZES := [2, 5, 8, 12, 17, 21, 27, 42, 46, 73, 83]
const FIRST := [[8, 21], [12, 27], [5, 17]]
const ROUTES := {5: "Along the bar", 70: "Across the tray", 11: "Stay on the bar", 40: "Down to the stools", 20: "Along the shelf", 80: "The top shelf"}
const TOLLS := {80: 3}
const TOLL_NAMES := {80: "The top shelf"}
const TILL := "26-27"     ## everyone who walks this stretch pays into the register
const HELLO := ["star", Vector3(-20, 0, 8)]
const FORK := "star_fork"
const WIDE := [Vector3(-1, 0, 1), 134.0]
## Ways that are not a road.
const RIDES := {"15-16": "ladder", "29-30": "slide", "48-0": "ladder", "19-80": "ladder", "84-72": "zip", "10-40": "hop", "4-70": "walk", "73-9": "walk", "40-41": "hop", "41-42": "hop", "42-43": "hop", "43-44": "hop", "44-45": "hop", "45-46": "hop", "46-47": "hop", "47-48": "hop"}
const STOOLS := [40, 41, 42, 43, 44, 45, 46, 47, 48]
const RAIL := [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14]
const FULL := 3           ## rounds it takes to fill the pitcher

static func pos(id: int) -> Vector3: return Vector3(MAP[id][0], MAP[id][2], MAP[id][1])
static func wet(_id: int) -> bool: return false
static func kind(id: int) -> String: return MAP[id][3]
static func next(id: int) -> Array: return MAP[id].slice(4)
static func steps(from: int, to: int) -> int: return Way.count(Lounge, from, to)
static func road_of(a: int, _b: int) -> Array: return ["fff0d0", "f03a22"] if pos(a).y < 1 else ["3a1a4e", "ffb81c"] if pos(a).y < 10 else ["fff0d0", "e0480f"]

## The ladders, the wire and the lemon peel: built and ridden from the same numbers.
const UP_SHELF := [Vector3(43.3, .02, -1.3), Vector3(43.3, 7.0, -3.8)]
const UP_BAR := [Vector3(-46.2, -10.98, 21.9), Vector3(-46.2, 0, 18.02)]
const UP_TOP := [Vector3(18.85, 7.02, -9.6), Vector3(18.85, 14.0, -11.4)]
const WIRE := [Vector3(-16.8, 18.3, -12.4), Vector3(-7.4, 6.9, -1.0)]
static func peel() -> Array: return Way.curve([Vector3(-44.9, 7.34, -7.8), Vector3(-46.2, 7.2, -7.7), Vector3(-50.4, 5.4, -5.6), Vector3(-52.8, 2.6, -2.2), Vector3(-53.2, .5, 1.6), Vector3(-53.2, .34, 2.8)], 6)

static func ride(a: int, b: int) -> Array:
	var p := pos(a)
	var q := pos(b)
	match "%d-%d" % [a, b]:
		"15-16": return [p] + Way.climb(UP_SHELF[0], UP_SHELF[1]) + [q]
		"29-30": return [p, Vector3(-43.0, 7.1, -7.8)] + peel().map(func(k): return k + Vector3(0, .15, 0)) + [q]
		"48-0": return [p, Vector3(-44.2, -4.0, 23.4)] + Way.climb(UP_BAR[0].lerp(UP_BAR[1], .55), UP_BAR[1]) + [q]
		"19-80": return [p] + Way.climb(UP_TOP[0], UP_TOP[1]) + [q]
		"84-72": return [p] + Way.even(WIRE, 1.2).slice(1, -2).map(func(k): return k - Vector3(0, Airport.HANG, 0)) + [Vector3(-6.0, 3.9, -2.0), q]
	return [p, q]

# ---------- each round ----------
static func fresh() -> Dictionary: return {fill = 0}

static func begin(_n: int, p: Dictionary, st: Dictionary) -> String:
	st.fill += 1
	show(p, st)
	var left: int = FULL - st.fill
	return "The pitcher is filling up" if left > 1 else "The pitcher is nearly full" if left == 1 else "The pitcher is about to tip"

static func after(b: Node, st: Dictionary) -> void: if st.fill >= FULL: await _spill(b, -1, st)

static func show(p: Dictionary, st: Dictionary) -> void:
	var u := lerpf(.12, 1.0, clampf(st.fill / float(FULL), 0, 1))
	p.beer.scale.y = u
	p.head.position.y = 5.7 * u + .5

static func move(p: Dictionary, t: float, _dt: float) -> void:
	p.pour.scale.x = 1 + sin(t * 9) * .05
	p.head.scale = Vector3(1, 1 + sin(t * 3) * .12, 1)
	for i in p.blink.size(): p.blink[i].visible = fmod(t * .8 + i * .37, 1.0) < .7
	for i in p.notes.size():
		var u := fmod(t * .3 + i / float(p.notes.size()), 1.0)
		p.notes[i].position = Vector3(-75 + i * 3.0 + sin(t * 2 + i) * .6, 15 + u * 7, -11)
		p.notes[i].scale = Vector3.ONE * sin(u * PI) * 1.8

# ---------- the "!" spaces ----------
const EVENTS := {7: "Big spill", 22: "Pop the cork", 43: "Spin cycle", 71: "Conga line", 82: "Look out below"}
static func event(b: Node, i: int, id: int, st: Dictionary) -> void:
	match id:
		7: await _spill(b, i, st)
		22: await _cork(b, i)
		43: await _spin(b, i)
		71: await _conga(b, i)
		82: await _drop(b, i)

## The pitcher goes over, and a wave of beer runs the whole length of the bar.
static func _spill(b: Node, i: int, st: Dictionary) -> void:
	var on: Array = b.on(RAIL).filter(func(k): return k != i and not b.spared(k))
	b._say("Big spill", "Everyone on the front of the bar is washed off")
	G.say("spill")
	var jug: Node3D = b.parts.jug
	b._look(jug.position + Vector3(-8, 2, 6), 46.0)
	show(b.parts, {fill = FULL})
	await b.wait(1.2)
	G.sfx("creak", .7)
	var tw := b.create_tween()
	# clear of the tap first, then over: it turns on the edge of its own foot, so it never goes through the bar
	var home := jug.position
	var out_ := Vector3(32.8, .03, 6.4)
	var tip := func(a: float):
		jug.rotation.z = a
		jug.position = out_ + Vector3(2.3 * (cos(a) - 1), 2.3 * sin(a), 0)
	b.parts.pour.visible = false
	tw.tween_property(jug, "position", out_, .4).set_trans(Tween.TRANS_SINE)
	tw.tween_method(tip, 0.0, 1.32, .5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await tw.finished
	G.sfx("splash", .7)
	b._look(Vector3(-2, 0, 14), 84.0)
	var n := _wave(b.world)
	var left := on.duplicate()
	var seat := {}
	for k in on:
		# whichever stool is nearest
		var l := STOOLS.duplicate()
		var x: float = pos(G.players[k].pos).x
		l.sort_custom(func(p, q): return absf(pos(p).x - x) < absf(pos(q).x - x))
		seat[k] = l[0]
	tw = b.create_tween()
	tw.tween_method(func(x: float):
		n.position = Vector3(x, .05, 13.2)
		n.scale.y = minf(1, (52 - x) * .12) * (1 + sin(x * .5) * .06) * clampf((x + 66) * .1, .01, 1)
		if i >= 0 and absf(b.g[i].position.x - x) < 5 and G.players[i].pos in RAIL: b.g[i].position.y = b.TOP + 3.6
		elif i >= 0: b.g[i].position.y = move_toward(b.g[i].position.y, pos(G.players[i].pos).y + b.TOP, .5)
		for k in left.duplicate():
			if b.g[k].position.x > x - 1:
				left.erase(k)
				G.sfx("splash", 1.2)
				b.g[k].mood = "sad"
				Fx.burst(b.world, b.g[k].position + Vector3(0, 1, 0), ["ffb81c", "fff6da"], 14, 7.0, .25)
				G.players[k].pos = seat[k]
				b._hop(b.g[k], b._stand(k), 1.0, 6.0), 50.0, -66.0, 2.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	await tw.finished
	n.queue_free()
	var up := b.create_tween()
	up.tween_method(tip, 1.32, 0.0, .45).set_trans(Tween.TRANS_SINE)
	up.tween_property(jug, "position", home, .35).set_trans(Tween.TRANS_SINE)
	up.tween_callback(func(): b.parts.pour.visible = true)
	st.fill = 0
	show(b.parts, st)
	b._settle()
	await b.wait(.5)
	if on.is_empty(): b._say("Nobody was there" if i < 0 else "%s surfs it" % G.players[i].name)
	else: b._say("Washed down to the stools", "3 tips lost each")
	for k in on: b.fine(k, 3)
	if i >= 0:
		b._follow(i)
		b.give(i, 5)
	elif on: b._look(b.g[on[0]].position, 40.0)
	await b.wait(1.3)

static func _wave(w: Node3D) -> Node3D:
	# it washes over the spaces, the tray and whatever golden shaker is out: that is what a wave does
	Way.it("beer wave", ["bar", "tray", "road", "air"] + MAP.keys().map(func(q): return "space %d" % q))
	var n := Kit.grp(w)
	Kit.add(n, Kit.extrude(Kit.bez(-3.0, 0, [[-3.6, 1.6, -3.4, 4.2, -1.0, 4.6], [1.6, 4.8, 3.0, 3.0, 5.0, 2.0], [8, .9, 12, .7, 16.4, .55], [17.2, .5, 17.4, .3, 17.4, 0]]), 6.6), Kit.flat("ffb81c"), Vector3.ZERO, 1.0, {line = .004})
	Kit.paper(n, Kit.bez(-2.2, .3, [[-2.6, 1.6, -2.2, 3.2, -.6, 3.5], [1.2, 3.6, 2.4, 2.2, 4.4, 1.3], [2.0, 1.6, .8, 2.2, 0, 1.7], [-.8, 1.2, -.6, .6, 0, .3]]), "e8821c", Vector3(0, 0, 3.34))
	for i in 11:
		var x: float = [-3.0, -2.2, -1.0, .4, 1.8, 3.2][i % 6]
		var y: float = [2.6, 4.0, 4.7, 4.7, 4.0, 3.1][i % 6]
		Kit.add(n, Kit.ball(), Kit.flat("fff6da"), Vector3(x, y, 2.5 - (i % 4) * 1.65), 1.15, {line = .003})
	Way.made()
	Kit.bake(n)
	return n

## The big bottle goes off underneath you.
static func _cork(b: Node, i: int) -> void:
	b._say("Pop the cork", "%s rides it towards a golden shaker" % G.players[i].name)
	var goal: int = b.near(i)
	var spots := MAP.keys().filter(func(q): return steps(q, goal) in [2, 3, 4] and q != G.players[i].pos)
	# a flight that would go through the zip line is left out, unless there is no other
	var a: Vector3 = b.g[i].position
	var free := spots.filter(func(q): return range(41).all(func(k):
		var u: float = k / 40.0
		var p: Vector3 = a.lerp(pos(q), u) + Vector3(0, sin(u * PI) * 13 + 1.6, 0)
		return p.distance_to(Geometry3D.get_closest_point_to_segment(p, WIRE[0], WIRE[1])) > 2.6))
	if free: spots = free
	var to: int = await N.agree("cork", spots.pick_random())
	Way.it("cork", ["air"])
	var n := Kit.grp(b.world)
	Kit.add(n, Kit.extrude(Kit.bez(-.7, 0, [[.7, 0], [.8, 1.2], [1.2, 1.6, .9, 2.2, 0, 2.2], [-.9, 2.2, -1.2, 1.6, -.8, 1.2]]), 1.3), Kit.flat("e8a45a"), Vector3.ZERO, 1.0, {line = .0036})
	n.visible = false
	var g: Node3D = b.g[i]
	var from := g.position
	for q in 10:
		g.position.x = from.x + (.12 if q % 2 else -.12)
		G.sfx("creak", .8 + q * .06)
		await b.wait(.07)
	Way.made()
	G.sfx("pop", .7)
	G.sfx("whoosh", .8)
	Fx.burst(b.world, from, ["fff6da", "ffd84a", "ffffff"], 34, 11.0, .3)
	G.players[i].pos = to
	var e: Vector3 = b._stand(i)
	b._look((from + e) / 2, clampf(from.distance_to(e) * 1.5, 46, 100))
	var tw := b.create_tween()
	tw.tween_method(func(u: float):
		# it comes up out of nothing under their feet, and is gone again as they land
		var s := smoothstep(0, .08, u) * smoothstep(1, .92, u)
		var p := from.lerp(e, u) + Vector3(0, sin(u * PI) * 13 + s * 2.2, 0)
		n.visible = s > .02
		n.scale = Vector3.ONE * maxf(.01, s)
		n.rotation.z = -smoothstep(.06, .94, u) * TAU * 2
		n.position = p - Vector3(0, 1.1 * s, 0) - n.basis * Vector3(0, 1.1, 0)
		g.position = p, 0.0, 1.0, 1.3)
	await tw.finished
	n.queue_free()
	G.sfx("land")
	Fx.ring(b.world, e, "ffd84a", 4.0, .5)
	b._follow(i)
	b._say(b._far_off(b.gap(i)))
	b._settle()
	await b.wait(1.1)

## Every stool goes round, faster and faster, and lets go.
static func _spin(b: Node, i: int) -> void:
	b._say("Spin cycle", "Everyone on a stool is flung up to the shelf")
	var on: Array = b.on(STOOLS)
	b._look(Vector3(-6, 0, 16), 78.0)
	await b.wait(1.0)
	var from := on.map(func(k): return b.g[k].position)
	var tw := b.create_tween()
	var tick := [0]
	tw.tween_method(func(u: float):
		for s in b.parts.stools: s.rotation.y = u * u * TAU * 7
		if int(u * 12) != tick[0]:
			tick[0] = int(u * 12)
			G.sfx("swish", .7 + u)
		for q in on.size():
			b.g[on[q]].position = from[q] + Vector3(sin(u * u * 44) * .8, 0, cos(u * u * 44) * .3), 0.0, 1.0, 1.5)
	await tw.finished
	for s in b.parts.stools: s.rotation.y = 0
	G.sfx("whoosh")
	for k in on: G.players[k].pos = 24
	var last: Tween
	for k in on: last = b._hop(b.g[k], b._stand(k), 1.1, 9.0 + k)
	if last: await last.finished
	G.sfx("land")
	b._look(pos(24), 38.0)
	b._settle()
	b.give(i, 4)
	b._say("What a ride", "%s earns 4 tips" % G.players[i].name)
	await b.wait(1.3)

## The jukebox plays, and everybody dances on three spaces.
static func _conga(b: Node, i: int) -> void:
	b._say("Conga line", "Everybody dances forward 3")
	b._wide()
	await b.wait(1.0)
	for n in 3:
		var last: Tween
		for k in G.players.size():
			var ways: Array = next(G.players[k].pos).filter(func(q): return not TOLLS.has(q))
			G.players[k].pos = ways[0]
			b.g[k].mood = "happy"
		for k in G.players.size(): last = b._hop(b.g[k], b._stand(k), .5, 2.6)
		G.sfx("pluck", [1.0, 1.25, 1.5][n])
		await last.finished
		for k in G.players.size(): Fx.burst(b.world, b.g[k].position + Vector3(0, 2.6, 0), [G.colour(G.players[k]).to_html(false), "ffd84a"], 7, 4.0, .16)
		await b.wait(.16)
	for k in G.players.size(): b.g[k].mood = "idle"
	b._follow(i)
	b.give(i, 5)
	b._say("Nice moves", "%s led it, and earns 5 tips" % G.players[i].name)
	await b.wait(1.2)

## Something falls off the top shelf.
static func _drop(b: Node, i: int) -> void:
	b._say("Look out below", "%s can knock the ice off the shelf" % G.players[i].name)
	var k: int = await b.pick(i, "Drop the ice on who?", false, func(o):
		o.sort_custom(func(x, y): return G.players[x].shakers * 100 + G.players[x].tips > G.players[y].shakers * 100 + G.players[y].tips)
		return o)
	b._follow(k)
	await b.wait(.6)
	if b.spared(k):
		await b.wait(1.0)
		return
	Way.it("falling ice", ["air"])
	var n := Kit.grp(b.world)
	Kit.add(n, Kit.soft_cube(), Kit.paint("bff4f2", "5fc4d0"), Vector3.ZERO, 1.5, {line = .0036})
	var e: Vector3 = b.g[k].position
	Way.made()
	G.sfx("whoosh", .7)
	var tw := b.create_tween()
	tw.tween_method(func(u: float):
		n.position = e + Vector3(0, 3.2 + (1 - u * u) * 26, 0)
		n.rotation = Vector3(u * 5, u * 3, u * 4), 0.0, 1.0, .7)
	await tw.finished
	n.queue_free()
	G.sfx("smash")
	Fx.burst(b.world, e + Vector3(0, 2.6, 0), ["bff4f2", "ffffff", "7fe0dc"], 26, 9.0, .35)
	b._sip(k, 1)
	b.take(k, 4)
	await b.wait(1.5)

# ---------- the room ----------
static func build(w: Node3D) -> Dictionary:
	Way.fresh_()
	var g := Kit.grp(w)
	var m := Sets.mover(w)
	var out := {}
	_room(g, out, w, m)
	_bar(g, out, w)
	_stools(g, out, w)
	_shelf(g, out, w)
	Way.roads(g, Lounge)
	Way.settle(w)
	Kit.bake(g)
	var spaces := {}
	for id in MAP:
		Way.it("space %d" % id)
		spaces[id] = Way.space(out.seat[id] if id in STOOLS else w, Vector3(0, .02, 0) if id in STOOLS else pos(id), kind(id))
	out.spaces = spaces
	Kit.done()
	return out

const LOW := -11.0

## The rest of the lounge: a checked floor, booths, a stage of a jukebox, and the night outside.
static func _room(g: Node3D, out: Dictionary, w: Node3D, m: Sets.Mover) -> void:
	Way.it("~carpet")
	Way.lay(g, Way.rect(-190, -40, 190, 90, 1), "3d1f58", LOW)
	Way.mark(LOW, Way.rect(-190, -34, 190, 90, 1))
	for i in 34: for k in 12: if (i + k) % 2 == 0: Way.lay(g, Kit.rrect(7.9, 7.9, .3), "4d2a6c", LOW + .02, Vector2(-132 + i * 8, -26 + k * 8))
	# the wall: tall fins, a long window full of stars
	Way.it("room wall", ["fixed"])
	Kit.paper(g, Kit.poly([[-190, LOW], [190, LOW], [190, 90], [-190, 90]]), "d9482a", Vector3(0, 0, -36))
	for i in 48: Kit.paper(g, Kit.rrect(3.2, 90, .2), "e2562f", Vector3(-150 + i * 6.4, 38, -35.9))
	Kit.add(g, Kit.extrude(Kit.rrect(380, 2.6, .3), 1.2), Kit.flat("7d1f44"), Vector3(0, LOW + 1.3, -35.4), 1.0, {line = .0036})
	for q in [[-56, 30.0], [56, 30.0]]:
		Kit.add(g, Kit.extrude(Kit.rrect(q[1] + 3, 26, 3), .8), Kit.flat("ffb81c"), Vector3(q[0], 14, -35.4), 1.0, {line = .004})
		Kit.paper(g, Kit.rrect(q[1], 23, 2), "1d1440", Vector3(q[0], 14, -34.9))
		Kit.paper(g, Kit.rrect(q[1], 5, 1), "3a1a5e", Vector3(q[0], 5, -34.88))
		var r := Sets.rng(int(q[0]) + 80)
		for i in 16: Kit.paper(g, Sets.spark(r.randf_range(.5, 1.1), .16), "ffe9a8", Vector3(q[0] + r.randf_range(-13, 13), r.randf_range(9, 24), -34.86))
		Kit.paper(g, Kit.poly([[-15, 0], [-11, 3.4], [-7, 3.0], [-3, .6], [4, .5], [7, 4.2], [11, 4.4], [15, 1.2], [15, -3], [-15, -3]]), "57246e", Vector3(q[0], 5.4, -34.85))
	Kit.trim(g)
	Kit.paper(g, Kit.ell(3.2, 3.2, 40), "ffd84a", Vector3(63, 19, -34.8))
	# booths against the wall, each with a lamp
	for q in [[-78, "0fa39a"], [78, "f03a22"], [-100, "8a4cc4"], [100, "0fa39a"]]:
		Way.it("booth %d" % q[0])
		Way.shade(g, q[0], LOW, -24, 10, 3.4, "281040")
		Sets.sofa(g, Vector3(q[0], LOW + .03, -28), q[1], 3.0)
		Kit.add(g, Kit.lathe([[0, 0], [2.4, 0], [.5, .8], [.5, 4.0], [4.6, 4.2], [4.6, 4.8], [0, 4.8]], 36), Kit.flat("fff0d0"), Vector3(q[0], LOW, -20), 1.0, {line = .0036})
		Kit.add(g, Kit.lathe([[0, 0], [1.1, 0], [1.4, 2.0], [0, 2.0]], 24), Kit.flat("ffd84a"), Vector3(q[0], LOW + 4.8, -20), 1.0, {line = .0034})
	# round tables in front, out where the stools are
	for q in [[-76, 30, "f03a22"], [62, 32, "0fa39a"], [90, 14, "ffb81c"], [-98, 8, "ff6f9c"]]:
		Way.it("round table %d" % q[0])
		Way.shade(g, q[0], LOW, q[1], 7, 3.6, "281040")
		Kit.add(g, Kit.lathe([[0, 0], [3.0, 0], [.6, 1.0], [.6, 5.0], [6.2, 5.2], [6.2, 6.0], [0, 6.0]], 44), Kit.flat("fff0d0"), Vector3(q[0], LOW, q[1]), 1.0, {line = .0036})
		Way.lay(g, Kit.ell(5.6, 5.6, 44), q[2], LOW + 6.03, Vector2(q[0], q[1]))
		Props.martini(g, Vector3(q[0] - 1.6, LOW + 6.05, q[1] - 1), 1.6)
	# the jukebox stands on the floor at the end of the bar
	Way.it("jukebox")
	Way.shade(g, -72, LOW, -7, 8, 4, "281040")
	Props.jukebox(g, Vector3(-73.5, LOW + .03, -9), 6.4)
	out.notes = []
	for i in 3:
		var n := Kit.grp(w)
		Sets.icon(n, "note", ["ffd84a", "ff6f9c", "4fd0c2"][i], Vector3.ZERO, 1.0)
		out.notes.append(n)

## The bar: a deep teal top with a gold edge, a padded front, and the things a bar has on it.
static func _bar(g: Node3D, out: Dictionary, w: Node3D) -> void:
	Way.it("bar")
	var F := "0f8a88"
	var D := "0a5a62"
	Way.shade(g, 0, LOW, 20, 64, 5, "281040")
	Kit.add(g, Kit.extrude(Way.rect(-57.4, -6, 57.4, 16.6, 1.4), 10.4), Kit.flat("f0641c"), Vector3(0, LOW + 5.2, 0), 1.0, {line = .004, rx = -PI / 2})
	# the padded front, a button in every fold
	for i in 19:
		Kit.add(g, Kit.extrude(Kit.bez(-2.85, -7.6, [[2.85, -7.6], [2.85, -.9], [2.6, -.2, -2.6, -.2, -2.85, -.9]]), .5), Kit.flat("ff8a1f"), Vector3(-53.1 + i * 5.9, -1.0, 16.7), 1.0, {line = .0034})
		Kit.paper(g, Kit.ell(.34, .34, 18), "7d1f34", Vector3(-53.1 + i * 5.9, -5.4, 16.98))
	Kit.add(g, Way.sweep([Vector3(-57, LOW + 1.6, 18.4), Vector3(57, LOW + 1.6, 18.4)], Way.box(.7, .7)), Kit.flat("ffd84a"), Vector3.ZERO, 1.0, {line = .0036})
	Way.floor_(g, Way.rect(-58.4, -6, 58.4, 17.8, 2.0), 0, 1.0, F, "ffd84a", "c47a0a", .55)
	Way.it("~pattern")
	Sets.scatter(g, Rect2(-54, -2, 108, 17), 88, ["18a09a", "0c767a", "18a09a"], func(p): return Vector3(p.x, .03, p.y), true, 1.4, 12)
	# the tray
	Way.it("tray")
	Way.shade(g, -6.6, 0, 4.0, 15.4, 3.4, D)
	Kit.add(g, Kit.extrude(Kit.ell(14.6, 3.1, 64), .44), Kit.flat("ffb81c"), Vector3(-6.8, .24, 3.4), 1.0, {line = .004, rx = -PI / 2})
	Way.lay(g, Kit.ell(13.9, 2.6, 64), Kit.INK, .47, Vector2(-6.8, 3.4))
	Way.lay(g, Kit.ell(13.8, 2.5, 64), "a81c55", .48, Vector2(-6.8, 3.4))
	Way.mark(.47, Kit.ell(13.8, 2.5, 48) * Transform2D(0, Vector2(6.8, 3.4)))
	Way.it("road")
	for q in [[4, 70], [73, 9]]: Way.road(g, pos(q[0]), pos(q[1]), "fff0d0", "f03a22")
	# the tap and the pitcher under it: everything on the bar waits for this to go over
	Way.it("pitcher")
	Way.shade(g, 34.4, 0, 3.4, 5.2, 2.2, D)
	var jug := Kit.grp(w, 33.0, .03, 3.2)
	Kit.add(jug, Kit.lathe([[0, 0], [2.3, 0], [2.3, .5], [0, .5]], 36), Kit.flat("fff0d0"), Vector3.ZERO, 1.0, {line = .0036})
	var beer := Kit.grp(jug, 0, .5, 0)
	Kit.add(beer, Kit.lathe([[0, 0], [2.05, 0], [2.5, 5.6], [0, 5.6]], 36), Kit.flat("ffb81c"), Vector3.ZERO, 1.0, {line = 0.0})
	var head := Kit.grp(jug)
	Kit.add(head, Kit.lathe([[0, 0], [2.3, 0], [2.42, .3], [2.1, .7], [0, .8]], 30), Kit.flat("fff6da"), Vector3.ZERO, 1.0, {line = .003})
	# the glass is a pale shine down two sides and a lip, so the beer in it stays bright
	Kit.add(jug, Kit.lathe([[2.2, .5], [2.72, 6.5], [2.9, 6.5], [2.36, .4]], 40), Kit.flat("ffe08a", .12, 2), Vector3.ZERO, 1.0, {line = 0.0})
	Kit.add(jug, Kit.lathe([[2.62, 6.4], [2.98, 6.4], [2.98, 6.75], [2.62, 6.75], [2.62, 6.4]], 40), Kit.flat("fff0d0"), Vector3.ZERO, 1.0, {line = .0036})
	Kit.add(jug, Kit.extrude(Kit.bez(0, 5.4, [[2.6, 5.8, 2.8, 1.4, -.2, 1.6], [-.2, 2.3], [1.5, 2.2, 1.6, 4.7, 0, 4.7]]), .6), Kit.flat("fff0d0"), Vector3(2.4, 0, 0), 1.0, {line = .0036})
	out.jug = jug
	out.beer = beer
	out.head = head
	Way.it("beer tap")
	Way.shade(g, 32.6, 0, -2.6, 2.6, 1.0, D)
	Kit.add(g, Kit.cyl(1.0, 1.2, 9.4, 26), Kit.flat("f03a22"), Vector3(33.0, 4.7, -2.4), 1.0, {line = .004})
	Kit.add(g, Kit.lathe([[0, 0], [1.35, 0], [1.35, .7], [0, .7]], 30), Kit.flat("ffd84a"), Vector3(33.0, .02, -2.4), 1.0, {line = .0036})
	Kit.add(g, Kit.extrude(Kit.rrect(1.5, 1.5, .5), 5.0), Kit.flat("ffd84a"), Vector3(33.0, 9.0, -.6), 1.0, {line = .0036})
	Kit.add(g, Kit.cyl(.5, .42, 1.3, 18), Kit.flat("ffd84a"), Vector3(33.0, 8.0, 1.6), 1.0, {line = .0036})
	Props.cut(g, Kit.bez(-.7, 0, [[.7, 0], [1.0, 2.8], [.8, 3.6, -.8, 3.6, -1.0, 2.8]]), "fff0d0", Vector3(33.0, 9.7, -.4), .7, {inset = .1})
	Way.it("pour", ["beer tap", "pitcher", "air"])
	out.pour = Kit.add(w, Kit.cyl(.26, .26, 6.6, 14), Kit.flat("ffd76a"), Vector3(33.0, 4.2, 1.6), 1.0, {line = .0026})
	# a drink, some nuts, an ice bucket and a matchbook, each with room round it
	Way.it("martini")
	Way.shade(g, -39.4, 0, 2.6, 2.8, 1.1, D)
	Props.martini(g, Vector3(-39.8, .03, 2.0), 2.0)
	Way.it("ice bucket")
	Way.shade(g, 20.6, 0, 3.2, 3.0, 1.4, D)
	Props.ice_bucket(g, Vector3(20.4, .03, 2.4), 1.7)
	Way.it("matchbook")
	Way.shade(g, -29.6, 0, 3.4, 2.4, 1.6, D)
	var mb := _flat(g, Kit.poly([[-1.7, -1.2], [1.7, -1.25], [1.75, 1.2], [-1.65, 1.25]]), "tomato", Vector3(-29.8, .2, 3.2), .3, {spin = .3})
	Kit.paper(mb, _burst(8, .9, .4), "ffd21f", Vector3(0, .1, .18))
	# the giant bottle at the end, and the ladder up to the shelf beside it
	Way.it("giant bottle")
	Way.shade(g, 52.4, 0, -3.0, 5.4, 1.8, D)
	Props.bottle(g, Vector3(52.0, .03, -4.0), Props.GIN, 5.6)
	Way.it("ladder to the shelf", ["cabinet"])
	Way.ladder(g, UP_SHELF[0], UP_SHELF[1], 2.1, "f03a22", "fff0d0")
	# the ladder up from the last stool, off the floor of the room
	Way.it("ladder to the bar", ["bar"])
	Way.shade(g, UP_BAR[0].x, LOW, UP_BAR[0].z, 1.6, .5, "281040")
	Way.ladder(g, UP_BAR[0], UP_BAR[1], 2.0, "ff6f9c", "fff0d0")

## A row of stools, tall and round, close enough to hop between.
static func _stools(g: Node3D, out: Dictionary, w: Node3D) -> void:
	out.seat = {}
	out.stools = []
	for id in STOOLS:
		var p := pos(id)
		Way.it("stool %d" % id)
		Way.shade(g, p.x, LOW, p.z, 4.6, 2.2, "281040")
		Kit.add(g, Kit.lathe([[0, 0], [2.8, 0], [2.7, .4], [.9, .9], [0, .9]], 36), Kit.flat("e8901c"), Vector3(p.x, LOW, p.z), 1.0, {line = .0036})
		Kit.add(g, Kit.lathe([[0, .8], [1.0, .8], [.8, 1.1], [.66, 1.6], [.6, 2.4], [.6, 5.7], [1.2, 5.8], [1.2, 5.84], [0, 5.84]], 32), Kit.flat("ffd84a"), Vector3(p.x, LOW, p.z), 1.0, {line = .0036})
		Way.mark(p.y, Kit.ell(2.86, 2.86) * Transform2D(0, Vector2(-p.x, p.z)))
		var n := Kit.grp(w, p.x, p.y, p.z)
		Kit.add(n, Kit.lathe([[0, -.95], [2.9, -.95], [3.1, -.5], [2.95, 0], [0, 0]], 44), Kit.flat("a81c55"), Vector3.ZERO, 1.0, {line = .004})
		Kit.add(n, Kit.lathe([[3.08, -.72], [3.18, -.6], [3.18, -.36], [3.08, -.24]], 44), Kit.flat("fff0d0"), Vector3.ZERO, 1.0, {line = 0.0})
		Way.lay(n, Kit.ell(2.86, 2.86, 44), "ff6f9c", .015)
		for k in 8:
			var a := k * TAU / 8
			Way.lay(n, Kit.poly([[1.7, -.05], [2.8, -.05], [2.8, .05], [1.7, .05]]), "a81c55", .022, Vector2.ZERO, a)
		Kit.bake(n)
		out.seat[id] = n
		out.stools.append(n)

## The cabinet behind the bar: glasses in lit alcoves below, the shelf you walk on, and one more shelf above that.
static func _shelf(g: Node3D, out: Dictionary, w: Node3D) -> void:
	Way.it("cabinet", ["bar"])
	var F := "ffe0b0"
	var D := "d9a56a"
	Way.shade(g, 0, 0, -3.6, 46, 1.4, "0a5a62")
	Way.floor_(g, Way.rect(-45.0, -18, 45.4, -4.0, 1.0), 7, 7.0, F, "f03a22", "8f1f4a", .5)
	Way.it("~pattern")
	Sets.scatter(g, Rect2(-42, -16.6, 84, 11.4), 60, ["f7c98a", "fff2d6"], func(p): return Vector3(p.x, 7.03, p.y), true, 1.2, 31)
	for i in 11:
		var x := -40.0 + i * 8.05
		Way.it("~alcove")
		Kit.paper(g, Kit.bez(-3.3, .7, [[3.3, .7], [3.3, 3.8], [3.2, 6.3, -3.2, 6.3, -3.3, 3.8]]), Kit.INK, Vector3(x, 0, -3.97))
		Kit.paper(g, Kit.bez(-3.1, .85, [[3.1, .85], [3.1, 3.8], [3.0, 6.05, -3.0, 6.05, -3.1, 3.8]]), "ffb81c", Vector3(x, 0, -3.95))
		# a glass in each, cut from two colours
		var c: String = ["f03a22", "0fa39a", "8a4cc4"][i % 3]
		match i % 3:
			0:
				Kit.paper(g, Kit.poly([[-1.5, 4.6], [1.5, 4.6], [.2, 2.7], [.2, 1.3], [1.0, 1.0], [1.0, .86], [-1.0, .86], [-1.0, 1.0], [-.2, 1.3], [-.2, 2.7]]), "fff0d0", Vector3(x, 0, -3.93))
				Kit.paper(g, Kit.poly([[-1.05, 4.2], [1.05, 4.2], [0, 2.85]]), c, Vector3(x, 0, -3.91))
			1:
				Kit.paper(g, Kit.poly([[-1.0, .86], [1.0, .86], [1.3, 4.0], [-1.3, 4.0]]), "fff0d0", Vector3(x, 0, -3.93))
				Kit.paper(g, Kit.poly([[-.8, 1.1], [.8, 1.1], [1.0, 3.2], [-1.0, 3.2]]), c, Vector3(x, 0, -3.91))
			2:
				Kit.paper(g, Kit.bez(-.2, 1.2, [[-.2, 2.2], [-1.4, 2.6, -1.3, 4.0, -1.0, 4.9], [1.0, 4.9], [1.3, 4.0, 1.4, 2.6, .2, 2.2], [.2, 1.2], [.9, 1.0], [.9, .86], [-.9, .86], [-.9, 1.0]]), "fff0d0", Vector3(x, 0, -3.93))
				Kit.paper(g, Kit.bez(-.95, 3.9, [[-1.05, 3.0, -.7, 2.6, 0, 2.5], [.7, 2.6, 1.05, 3.0, .95, 3.9]]), c, Vector3(x, 0, -3.91))
	# the mirror behind the shelf, in the lounge's own purple, with a gold frame
	Way.it("mirror", ["cabinet", "fixed"])
	Kit.add(g, Kit.extrude(Kit.rrect(92, 13, 1.2), .8), Kit.flat("ffb81c"), Vector3(0, 13.4, -18.4), 1.0, {line = .004})
	Kit.paper(g, Kit.rrect(90.4, 11.6, .8), "5a2a80", Vector3(0, 13.4, -17.96))
	for i in 9: Kit.paper(g, Kit.poly([[0, 0], [2.4, 0], [6.4, 11.4], [4.0, 11.4]]), "6c3896", Vector3(-43 + i * 10, 7.7, -17.94))
	# bottles in families along it, with gaps where people land
	for q in [[36.6, 1, 1.5], [31.8, 4, 1.5], [26.2, 8, 1.6], [22.6, 9, 1.4], [-31.6, 7, 1.5], [-36.2, 2, 1.45]]:
		Way.it("bottle %d" % q[0])
		Way.shade(g, q[0], 7, -14.2, 1.7 * q[2] * .8, .6, D)
		Props.bottle(g, Vector3(q[0], 7.03, -14.8), q[1], q[2])
	Way.it("shelf plant")
	Way.shade(g, -41.4, 7, -13.8, 1.8, .7, D)
	Sets.plant(g, Vector3(-41.8, 7.03, -14.4), 1.3, 0)
	# the register, beside the stretch that feeds it
	Way.it("till")
	var at_ := (pos(26) + pos(27)) / 2
	Way.shade(g, at_.x, 7, -12.8, 3.4, 1.1, D)
	out.till = Props.till(w, Vector3(at_.x, 7.03, -13.6), 1.8)
	# the top shelf: a slab on two brackets, its own colour, its own ladder
	Way.it("top shelf", ["cabinet"])
	Way.shade(g, .5, 7, -14.6, 19.0, 1.7, D)
	for x in [-14.5, 12.0]: Kit.add(g, Kit.extrude(Way.block(1.2, 6.1, .04), 3.0), Kit.flat("ffb81c"), Vector3(x, 10.08, -15.8), 1.0, {line = .0036})
	Way.floor_(g, Way.rect(-19.4, -17.8, 20.4, -11.6, 1.4), 14, .9, "a81c55", "fff0d0", "ffb81c", .4)
	Way.it("shelf ladder", ["top shelf"])
	Way.ladder(g, UP_TOP[0], UP_TOP[1], 1.9, "0fa39a", "fff0d0")
	# the line down to the tray
	Way.it("zip line", ["top shelf"])
	Way.shade(g, WIRE[1].x, 0, WIRE[1].z + .1, .8, .4, "0a5a62")
	for q in [[WIRE[0], 14.02], [WIRE[1], .02]]: Kit.add(g, Kit.cyl(.14, .22, q[0].y + .1 - q[1], 12), Kit.flat("ffd84a"), Vector3(q[0].x, (q[0].y + .1 + q[1]) / 2, q[0].z), 1.0, {line = .0034})
	Kit.add(g, Way.sweep(WIRE, Way.box(.12, .12)), Kit.flat(Kit.INK), Vector3.ZERO, 1.0, {line = 0.0})
	# the name in lights over it all
	Way.it("neon sign", ["mirror", "fixed"])
	var s := Kit.grp(g, -31.0, 17.0, -17.4)
	s.scale = Vector3.ONE * .68
	Kit.add(s, Kit.extrude(Kit.poly([[-19, -2.8], [16, -3.6], [22, .4], [16.6, 3.8], [-18, 3.0]]), .8), Kit.flat("0b4a58"), Vector3.ZERO, 1.0, {line = .004})
	Letters.write(s, "Starlite Lounge", "script", 32, 5.6, "ffd84a", Vector3(-.6, .15, .42), {drop = "f0641c", by = .015, step = .02})
	out.blink = []
	for i in 18:
		var u := i / 17.0
		out.blink.append(Kit.paper(w, Kit.ell(.24, .24, 16), "ffe9a8", Vector3(-31 + lerpf(-11.8, 11.1, u), 17.0 + lerpf(-1.48, -1.95, u), -17.06)))
	# lemon peel, all the way down to the bar
	Way.it("lemon peel", ["cabinet"])
	Way.chute(g, peel(), 2.6, "ffd84a", "fff0d0")
	Way.shade(g, -51.6, 0, -1.4, 3.4, 3.0, "0a5a62")

## Lay a cut-out flat, like something dropped on the bar.
static func _flat(par: Node, p: PackedVector2Array, c, pos_: Vector3, d := .2, o := {}) -> Node3D:
	var g := Props.cut(par, p, c, pos_, d, o)
	g.rotation = Vector3(-PI / 2, 0, 0)
	g.rotate_object_local(Vector3(0, 0, 1), o.get("spin", 0.0))
	return g

static func _burst(n: int, a: float, b: float) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in n * 2: p.append(Vector2.from_angle(i * PI / n) * (a if i % 2 == 0 else b))
	return p
