class_name Pool
## Board two: the motel pool, in broad daylight. The deck, the water a good step below it, the balcony, and the roof with
## a diving board on the edge of it. The pool fills a little every round until it comes over the side.
const NAME := "The Motel Pool"
const ABOUT := "Float, slide, or dive off the roof. The pool fills every round, then it floods."

## id: [x, z, height, kind, next...]
static var MAP := _map()
static func _map() -> Dictionary:
	var m := {}
	m[0] = [48.6, 16.6, 0, "S", 1]
	# along the front of the pool
	Way.run(m, range(1, 14), "TLTVTHETGLVBT", 41.0, -37.0, 0, 17.0)
	m[3].append(40)
	m[13].append(14)
	m[14] = [-45.4, 11.4, 0, "G", 15]
	m[15] = [-50.0, 4.4, 0, "T", 16]
	# the balcony, past everybody's door
	Way.run(m, range(16, 29), "TVTLMEBTHTVLM", -43.0, 42.4, 6.5, -10.6, .4)
	m[17].append(80)
	m[25].append(41)
	m[28].append(29)
	m[29] = [49.4, 2.6, 0, "T", 30]
	m[30] = [50.4, 9.6, 0, "E", 0]
	# in the water
	Way.run(m, range(40, 47), "TMTETLT", 27.0, -25.0, FLOAT, 5.4, .5)
	m[46].append(14)
	# the roof
	Way.run(m, range(80, 84), "LTEM", -29.0, -10.4, 13, -16.6, .0)
	m[83].append(44)
	return m

const FLOAT := -1.15
const PRIZES := [2, 5, 8, 12, 18, 22, 27, 41, 45, 81]
const FIRST := [[8, 22], [5, 18], [12, 27]]
const ROUTES := {4: "Along the deck", 40: "Into the pool", 18: "Along the balcony", 80: "Up on the roof", 26: "Past the last doors", 41: "Water slide"}
const TOLLS := {80: 3}
const TOLL_NAMES := {80: "The roof"}
const TILL := ""
const HELLO := ["pool", Vector3(10, 0, 6)]
const FORK := "pool_ways"
const WIDE := [Vector3(0, 0, 0), 134.0]
const RIDES := {"3-40": "ladder", "46-14": "ladder", "15-16": "stairs", "28-29": "stairs", "17-80": "ladder", "25-41": "slide", "83-44": "dive"}
const DECK := [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13]
const WATER := [40, 41, 42, 43, 44, 45, 46]
const FULL := 3           ## rounds until it comes over the side

static func pos(id: int) -> Vector3: return Vector3(MAP[id][0], MAP[id][2], MAP[id][1])
static func wet(id: int) -> bool: return id in WATER
static func kind(id: int) -> String: return MAP[id][3]
static func next(id: int) -> Array: return MAP[id].slice(4)
static func steps(from: int, to: int) -> int: return Way.count(Pool, from, to)
static func road_of(a: int, _b: int) -> Array: return ["fff0d0", "f03a22"] if a in WATER or (a >= 16 and a <= 28) else ["0b4a58", "ffb81c"]

static func ride(a: int, b: int) -> Array:
	var p := pos(a)
	var q := pos(b)
	match "%d-%d" % [a, b]:
		"3-40": return [p, Vector3(27.0, .5, 13.8), Vector3(27.0, .9, 12.4), Vector3(27.0, .8, 9.5), Vector3(27.0, -1.8, 9.3), q]
		"46-14": return [p, Vector3(-32.8, -1.8, 7.1), Vector3(-32.9, .8, 7.2), Vector3(-36.0, .9, 9.4), Vector3(-37.4, .5, 10.4), q]
		"15-16":
			var up := Way.tread(Vector3(-50, 6.5, -5.8), Vector3(-50, 0, 1.4), 9)
			up.reverse()
			return [p] + up + [Vector3(-49.0, 6.6, -8.4), q]
		"28-29": return [p, Vector3(48.6, 6.6, -8.4)] + Way.tread(Vector3(49.6, 6.5, -5.8), Vector3(49.6, 0, .6), 9) + [q]
		"17-80": return [p] + Way.climb(LADDER[0], LADDER[1]) + [q]
		"25-41": return slide().map(func(k): return k + Vector3(0, .15, 0))
		"83-44": return [p, Vector3(-7.0, 14.6, -16.6)] + Way.curve([Vector3(-7.0, 14.5, -14.8), Vector3(-7.0, 14.6, -8.6), Vector3(-7.0, 17.6, -5.0), Vector3(-7.2, 9.0, 1.6), q], 8)
	return [p, q]
const LADDER := [Vector3(-32.35, 6.52, -12.0), Vector3(-32.35, 13.0, -13.2)]
static func slide() -> Array: return Way.curve([pos(25) + Vector3(0, .1, .6), Vector3(21.2, 7.0, -7.6), Vector3(21.5, 6.95, -5.7), Vector3(23.8, 4.4, -2.7), Vector3(22.4, 1.9, .4), Vector3(18.8, .1, 3.0), pos(41)], 7)

# ---------- each round ----------
static func fresh() -> Dictionary: return {fill = 0}

static func begin(_n: int, p: Dictionary, st: Dictionary) -> String:
	st.fill += 1
	show(p, st)
	var left: int = FULL - st.fill
	return "Somebody left the water running" if left > 1 else "The pool is nearly full" if left == 1 else "The pool is about to flood"

static func after(b: Node, st: Dictionary) -> void: if st.fill >= FULL: await _flood(b, -1, st)

static func show(p: Dictionary, st: Dictionary) -> void:
	p.water.position.y = lerpf(-2.0, -1.32, clampf(st.fill / float(FULL), 0, 1))
	for i in p.lamps.size(): p.lamps[i].visible = i < st.fill

static func move(p: Dictionary, t: float, _dt: float) -> void:
	p.flamingo.position = Vector3(34.0 + sin(t * .5) * .7, p.water.position.y + .2 + sin(t * 2.2) * .06, 4.4 + cos(t * .4) * .4)
	p.flamingo.rotation = Vector3(0, cos(t * .5) * .35, sin(t * 2.2) * .04)
	p.ball.position = Vector3(5.3 + sin(t * .43) * .8, p.water.position.y + .9 + sin(t * 1.9) * .07, 8.55 + cos(t * .37) * .3)
	p.ball.rotation = Vector3(sin(t * .7) * .4, t * .2, cos(t * .6) * .4)
	for i in p.rings.size():
		var u := fmod(t * .16 + i / float(p.rings.size()), 1.0)
		p.rings[i].scale = Vector3.ONE * (.4 + u * 1.3)
		p.rings[i].visible = u < .92
	p.pour.position.y = sin(t * 2.4) * .03

# ---------- the "!" spaces ----------
const EVENTS := {7: "Flood", 21: "Pick a door", 30: "Vending machine", 43: "Cannonball", 82: "Water balloon"}
static func event(b: Node, i: int, id: int, st: Dictionary) -> void:
	match id:
		7: await _flood(b, i, st)
		21: await _doors(b, i)
		30: await _vend(b, i)
		43: await _bomb(b, i)
		82: await _balloon(b, i)

## The whole pool comes over the side and takes the front row with it.
static func _flood(b: Node, i: int, st: Dictionary) -> void:
	b._say("Flood", "Everyone on the front deck is washed back to Go")
	G.say("spill")
	b._look(Vector3(0, 0, 11), 92.0)
	show(b.parts, {fill = FULL})
	G.sfx("creak", .6)
	await b.wait(1.4)
	var on: Array = b.on(DECK).filter(func(k): return k != i and not b.spared(k))
	Way.it("flood", ["air", "deck", "pool", "beach ball", "flamingo", "tap water", "pool ladder left", "pool ladder right"] + WATER.map(func(q): return "float %d" % q) + MAP.keys().map(func(q): return "space %d" % q))
	var n := Kit.grp(b.world)
	# one long roller, the length of the pool
	var u := Kit.grp(n)
	u.rotation.y = -PI / 2
	Kit.add(u, Kit.extrude(Kit.bez(-7.0, 0, [[-4.0, .4, -2.4, 1.6, -1.2, 3.4], [-.2, 5.2, 2.0, 5.6, 3.0, 4.0], [1.8, 4.2, 1.0, 3.2, 1.2, 1.8], [1.3, 1.0, 1.8, .3, 2.4, 0]]), 84.0), Kit.flat("1fa8bc"), Vector3.ZERO, 1.0, {line = .004})
	for q in 40: Kit.add(n, Kit.ball(), Kit.flat("ffffff"), Vector3(-41 + q * 2.1, 4.5 + sin(q * 1.9) * .4, 2.1 + sin(q * 2.7) * .5), 1.25 + sin(q * 3.1) * .25, {line = .003})
	for q in 14: Kit.add(n, Way.sweep(Way.curve([Vector3(-39 + q * 6, 3.2, -1.2), Vector3(-39 + q * 6, 1.4, -2.6), Vector3(-39 + q * 6, .3, -5.4)], 4), [[-.35, .06], [.35, .06], [.35, .1], [-.35, .1]]), Kit.flat("7fe0dc"), Vector3.ZERO, 1.0, {line = 0.0})
	Kit.bake(n)
	Way.made()
	var left := on.duplicate()
	G.sfx("splash", .5)
	G.sfx("whoosh", .5)
	var tw := b.create_tween()
	tw.tween_method(func(z: float):
		n.position = Vector3(0, -2.4 + minf(2.4, (z - 8.6) * .8), z)
		n.scale.y = 1.0 if z < 20 else maxf(.02, 1 - (z - 20) * .16)
		if i >= 0 and G.players[i].pos in DECK: b.g[i].position.y = b.TOP + maxf(0, 5.0 - absf(b.g[i].position.z - z) * 1.1)
		for k in left.duplicate():
			if b.g[k].position.z < z + 3:
				left.erase(k)
				G.sfx("splash", 1.1)
				b.g[k].mood = "sad"
				Fx.burst(b.world, b.g[k].position + Vector3(0, 1, 0), ["ffffff", "7fe0dc"], 14, 7.0, .25)
				G.players[k].pos = 0
				b._hop(b.g[k], b._stand(k), 1.3, 9.0), 8.6, 26.0, 1.6)
	await tw.finished
	n.queue_free()
	st.fill = 0
	show(b.parts, st)
	b._settle()
	if on: b._look(pos(0), 40.0)
	await b.wait(.6)
	b._say("Back to the start" if on else "Nobody got wet" if i < 0 else "%s rides it out" % G.players[i].name)
	if i >= 0:
		b._follow(i)
		b.give(i, 5)
	await b.wait(1.4)

## Three doors. One of them is somebody's tips.
static func _doors(b: Node, i: int) -> void:
	b._say("Pick a door", "Tips, a bucket of water, or the lift to the roof")
	var p: Dictionary = G.players[i]
	b._look(pos(21), 32.0)
	var mine := func(): return await b._ask(["Left", "Middle", "Right"], func(_k): pass)
	var bot := func():
		await b.wait(.8)
		return randi() % 3
	var k: int = await N.decide(p, "door", mine, bot)
	var what: int = await N.agree("doors", [0, 0, 1, 2].pick_random())
	var d: Node3D = b.parts.doors[k]
	G.sfx("creak")
	var tw := b.create_tween()
	tw.tween_property(d, "rotation:y", -1.9, .6).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	await tw.finished
	match what:
		0:
			b._say("Somebody's tip jar", "%s takes 8 tips" % p.name)
			Fx.burst(b.world, d.position + Vector3(1.2, 2.4, 1), ["ffd84a", "ffb81c", "fff0d0"], 26, 7.0, .22)
			b.give(i, 8)
			await b.wait(1.4)
		1:
			b._say("Housekeeping", "A bucket of cold water")
			G.sfx("splash")
			Fx.burst(b.world, b.g[i].position + Vector3(0, 2.4, 0), ["bff4f2", "7fe0dc", "ffffff"], 28, 7.0, .25)
			b._sip(i, 1)
			await b.wait(1.5)
		2:
			b._say("The lift", "%s goes up to the roof" % p.name)
			G.sfx("ding", 1.2)
			p.pos = 80
			b._look((pos(21) + pos(80)) / 2, 48.0)
			await b._hop(b.g[i], b._stand(i), 1.0, 7.0).finished
			G.sfx("land")
			await b.wait(.8)
	b.create_tween().tween_property(d, "rotation:y", 0.0, .4)

## It takes one good kick.
static func _vend(b: Node, i: int) -> void:
	b._say("Vending machine", "One kick, and something for everybody")
	var v: Node3D = b.parts.vend
	b._look(v.position + Vector3(-1, 2, 4), 34.0)
	await b.wait(.9)
	var get_: Array = await N.agree("vend", range(G.players.size()).map(func(_q): return b.ITEMS.keys().pick_random()))
	G.sfx("hit")
	for q in 6:
		v.rotation.z = .1 if q % 2 else -.1
		v.position.y = .02 + 1.5 * sin(.1)   # it rocks on its edge, not through the floor
		await b.wait(.06)
	v.rotation.z = 0
	v.position.y = .02
	G.sfx("ding", 1.2)
	Fx.burst(b.world, v.position + Vector3(0, 3, 1.4), ["ffd84a", "ff6f9c", "4fd0c2", "fff0d0"], 30, 9.0, .25)
	b._wide()
	await b.wait(.6)
	for k in G.players.size():
		var p: Dictionary = G.players[k]
		if p.items.size() < 2:
			p.items.append(get_[k])
			b.g[k].mood = "happy"
			b.g[k].pop(8)
			b._pop(k, b.ITEMS[get_[k]].name)
		else: b.give(k, 3)
		G.sfx("coin", 1 + k * .1)
		await b.wait(.3)
	await b.wait(1.0)
	for k in G.players.size(): b.g[k].mood = "idle"
	b._follow(i)

## Knees up, eyes shut. Everybody else in the water leaves it.
static func _bomb(b: Node, i: int) -> void:
	b._say("Cannonball", "Everyone else in the pool is thrown out")
	var on: Array = b.on(WATER).filter(func(k): return k != i and not b.spared(k))
	b._look(Vector3(0, 0, 6), 66.0)
	var g: Node3D = b.g[i]
	var home := g.position
	await b.wait(.7)
	G.sfx("whoosh")
	var tw := b.create_tween()
	tw.tween_method(func(u: float):
		g.position = home + Vector3(0, sin(u * PI) * 15, 0)
		g.rotation.z = -u * TAU * 3, 0.0, 1.0, 1.2)
	await tw.finished
	g.rotation.z = 0
	G.sfx("splash", .6)
	G.sfx("hit", .6)
	Fx.burst(b.world, home, ["ffffff", "7fe0dc", "bff4f2"], 60, 15.0, .4)
	for r in 3: Fx.ring(b.world, Vector3(home.x, b.parts.water.position.y + .1, home.z), "ffffff", 3.6 + r * 1.0, .5 + r * .2)
	var last: Tween
	for k in on:
		var x: float = pos(G.players[k].pos).x
		var l := DECK.duplicate()
		l.sort_custom(func(p, q): return absf(pos(p).x - x) < absf(pos(q).x - x))
		G.players[k].pos = l[0]
		b.g[k].mood = "sad"
		last = b._hop(b.g[k], b._stand(k), 1.0, 8.0)
	if last: await last.finished
	b._settle()
	var n := 0
	for k in on: n += b.fine(k, 4)
	await b.wait(.7)
	b._follow(i)
	b.give(i, n + 3)
	b._say("What a splash", "%s collects %d tips" % [G.players[i].name, n + 3])
	await b.wait(1.3)

## From the roof you can hit anybody.
static func _balloon(b: Node, i: int) -> void:
	b._say("Water balloon", "%s has a clear shot at everybody" % G.players[i].name)
	var k: int = await b.pick(i, "Soak who? You keep 5 of their tips", false, func(o):
		o.sort_custom(func(x, y): return G.players[x].tips > G.players[y].tips)
		return o)
	var a: Vector3 = b.g[i].position + Vector3(0, 1.6, .6)
	var e: Vector3 = b.g[k].position + Vector3(0, 1.4, 0)
	b._look((a + e) / 2, clampf(a.distance_to(e) * 1.5, 42, 100))
	await b.wait(.7)
	if b.spared(k):
		await b.wait(1.0)
		return
	Way.it("balloon", ["air"])
	var n := Kit.grp(b.world, a.x, a.y, a.z)
	Kit.add(n, Kit.ball(), Kit.paint("ff6f9c", "a81c55"), Vector3.ZERO, Vector3(.9, 1.05, .9), {line = .0036})
	Way.made()
	G.sfx("whoosh", 1.2)
	var tw := b.create_tween()
	tw.tween_method(func(u: float): n.position = a.lerp(e, u) + Vector3(0, sin(u * PI) * 6, 0), 0.0, 1.0, .9)
	await tw.finished
	n.queue_free()
	G.sfx("splash")
	Fx.burst(b.world, e, ["bff4f2", "7fe0dc", "ff6f9c", "ffffff"], 34, 9.0, .28)
	var got: int = b.fine(k, 5)
	await b.wait(.9)
	b._follow(i)
	b.give(i, got)
	b._say("Direct hit", "%s keeps %d tips" % [G.players[i].name, got])
	await b.wait(1.2)

# ---------- the motel ----------
## The outline of the water, seen from above. grow makes it wider.
static func _kidney(grow := 0.0) -> PackedVector2Array:
	var p := Kit.bez(0, -.2, [[10, -.6, 18, .7, 27, .3], [36, 0, 39.4, -1.0, 39.0, -5.0], [38.6, -10.0, 32, -12.2, 25, -11.8], [16, -11.2, 9, -10.2, 0, -10.6], [-10, -11.0, -18, -12.4, -27, -11.8], [-35, -11.2, -38.8, -8.0, -38.6, -4.0], [-38.4, -.6, -34, .5, -26, .3], [-17, .1, -9, .2, 0, -.2]])
	if p[0].distance_to(p[-1]) < .01: p.remove_at(p.size() - 1)
	if grow != 0: p = Geometry2D.offset_polygon(p, grow)[0]
	# no two corners on top of each other, or whatever runs along the edge gets a kink in it
	var out := PackedVector2Array()
	for q in p: if out.is_empty() or q.distance_to(out[-1]) > .35: out.append(q)
	if out[0].distance_to(out[-1]) < .35: out.remove_at(out.size() - 1)
	return out

## A floor with a hole in it: cut in along a line too thin to see, round the hole, and back out.
static func _holed(r: Rect2, corner: float, hole: PackedVector2Array) -> PackedVector2Array:
	var out := Way.rect(r.position.x, r.position.y, r.end.x, r.end.y, corner)
	if Geometry2D.is_polygon_clockwise(out): out.reverse()
	var inn := hole.duplicate()
	if not Geometry2D.is_polygon_clockwise(inn): inn.reverse()
	var top := -r.position.y
	var a := 0
	for i in out.size(): if absf(out[i].y - top) < .01 and absf(out[(i + 1) % out.size()].y - top) < .01: a = i
	var b := 0
	for i in inn.size(): if inn[i].y > 0 and (absf(inn[i].x) < absf(inn[b].x) or inn[b].y < 0): b = i
	var p := PackedVector2Array()
	for i in out.size(): p.append(out[(a + 1 + i) % out.size()])
	var x := inn[b].x
	p.append(Vector2(x + .004, top))
	for i in inn.size(): p.append(inn[(b + i) % inn.size()] + (Vector2(.004, 0) if i == 0 else Vector2.ZERO))
	p.append(inn[b] - Vector2(.004, 0))
	p.append(Vector2(x - .004, top))
	return p

static func build(w: Node3D) -> Dictionary:
	Way.fresh_()
	var g := Kit.grp(w)
	var m := Sets.mover(w)
	var out := {lamps = []}
	_grounds(g, m)
	_deck(g, out, w)
	_motel(g, out, w, m)
	_things(g, out, w)
	Way.roads(g, Pool)
	Way.settle(w)
	Kit.bake(g)
	var spaces := {}
	for id in MAP:
		Way.it("space %d" % id)
		spaces[id] = Way.space(w, pos(id), kind(id))
	out.spaces = spaces
	Kit.done()
	return out

const LAWN := -3.3
static func _grounds(g: Node3D, m: Sets.Mover) -> void:
	# mown lawn in broad stripes, a road behind, a car park in front
	Way.it("~lawn")
	Way.lay(g, Way.rect(-190, -140, 190, 90, 1), "ef8a3c", LAWN - .06)
	Way.lay(g, Way.rect(-190, -34, 190, 29, 2), "2c9a62", LAWN)
	Way.mark(LAWN, Way.rect(-190, -34, 190, 29, 2))
	Way.mark(LAWN + .05, Way.rect(-190, 29.4, 190, 60, .5))
	for i in 24: Way.lay(g, Way.rect(-184 + i * 16, -33.4, -176 + i * 16, 28.4, .3), "35a86c", LAWN + .02)
	Way.lay(g, Way.rect(-190, -48, 190, -34, .5), Kit.INK, LAWN + .01)
	Way.lay(g, Way.rect(-190, -47.4, 190, -34.6, .5), "4a2a5e", LAWN + .03)
	for i in 26: Way.lay(g, Kit.rrect(5, .5, .1), "ffb81c", LAWN + .05, Vector2(-150 + i * 12, -41))
	Way.lay(g, Way.rect(-190, 28, 190, 60, .5), Kit.INK, LAWN + .03)
	Way.lay(g, Way.rect(-190, 28.6, 190, 60, .5), "fff0d0", LAWN + .04)
	Way.lay(g, Way.rect(-190, 29.4, 190, 60, .5), "4a2a5e", LAWN + .05)
	for i in 24: Way.lay(g, Kit.rrect(.4, 9, .1), "fff0d0", LAWN + .07, Vector2(-110 + i * 9.6, 35))
	for q in [[-66, "f03a22"], [-46.8, "0fa39a"], [-18, "ffb81c"], [10.8, "ff6f9c"], [20.4, "fff0d0"], [49, "ff8a1f"], [68, "0fa39a"]]:
		Way.it("parked car %d" % q[0], ["rolls"])
		var c := Kit.grp(g, q[0] + .8, LAWN + .06, 35)
		Airport._car(c, q[1])
	for q in [[-60, -44, "ff6f9c", 1], [20, -38, "0fa39a", -1], [70, -44, "ffb81c", 1]]:
		Way.it("car %d" % q[0], ["air"])
		var c := Kit.grp(m, q[0], LAWN + .06, q[1])
		Airport._car(c, q[2])
		c.scale = Vector3(-1 if q[3] < 0 else 1, 1, 1)
		m.add(c, "drift", 110, 8.0 * q[3])
	for q in [[-66, 4, 1.9], [-72, -14, 1.6], [-64, 20, 1.4], [66, -4, 1.9], [72, 12, 1.5], [64, 23, 1.3], [-30, -29, 1.6], [6, -30, 1.8], [38, -29, 1.6], [66, -24, 1.7], [-62, -28, 1.7]]:
		Way.it("palm %d" % q[0])
		Airport.palm(g, Vector3(q[0], LAWN + .03, q[1]), q[2], "1f7a4e")
	for q in [[-70, 12, 2.6], [-78, -4, 3.2], [70, 4, 2.6], [78, 20, 3.2], [-54, -30, 2.4], [22, -30, 2.4], [54, -30, 2.8]]:
		Way.it("bush %d" % q[0])
		Way.shade(g, q[0], LAWN + .02, q[1], q[2] * 1.3, q[2] * .7, "1f7a4e")
		Way.dome(g, Vector3(q[0], LAWN + .03, q[1]), q[2], q[2] * .9, "8fd04a", "3a8a3a")

## The deck, the hole in it, and the water at the bottom of the hole.
static func _deck(g: Node3D, out: Dictionary, w: Node3D) -> void:
	Way.it("deck", ["~lawn"])
	var F := "ffd2bd"
	var r := Rect2(-57, -9, 114, 31.4)
	Way.shade(g, 2, LAWN + .02, 21.0, 60, 4, "1f7a4e")
	Kit.add(g, Kit.extrude(_holed(r, 3.0, _kidney()), 3.3), Kit.flat("d9502f"), Vector3(0, -1.65, 0), 1.0, {line = .004, rx = -PI / 2})
	Way.lay(g, _holed(r, 3.0, _kidney()), "fff0d0", .006)
	Way.lay(g, _holed(r.grow(-.5), 2.6, _kidney(1.0)), Kit.INK, .012)
	Way.lay(g, _holed(r.grow(-.6), 2.5, _kidney(1.26)), F, .02)
	Way.lay(g, Way.rect(-1.0, r.position.y + .7, 1.0, -1.3, .01), F, .021)
	Way.mark(0, Way.rect(r.position.x + .6, r.position.y + .6, r.end.x - .6, r.end.y - .6, 2.5), _kidney(1.4))
	var k := _kidney(4.4)
	Way.it("~pattern")
	Sets.scatter(g, Rect2(-54, -5, 108, 25), 84, ["ffbfa4", "ffe4d4", "f7a98e"], func(p): return Vector3(p.x, .03 if not Geometry2D.is_point_in_polygon(Vector2(p.x, -p.y), k) else -2.5, p.y), true, 1.0, 17)
	# the bottom, the tiles round the inside, a bright kerb
	Way.it("deck", ["~lawn"])
	Way.lay(g, _kidney(.1), "0d7f96", -2.5)
	Way.mark(-2.5, _kidney(.1))
	var ring := []
	for p in _kidney(-.06): ring.append(Vector3(p.x, 0, -p.y))
	Kit.add(g, Way.sweep(ring, [[-.04, -2.5], [.04, -2.5], [.04, -.1], [-.04, -.1]], true), Kit.flat("fff0d0"), Vector3.ZERO, 1.0, {line = 0.0})
	ring = []
	for p in _kidney(-.14): ring.append(Vector3(p.x, 0, -p.y))
	Kit.add(g, Way.sweep(ring, [[-.04, -.95], [.04, -.95], [.04, -.45], [-.04, -.45]], true), Kit.flat("f03a22"), Vector3.ZERO, 1.0, {line = 0.0})
	ring = []
	for p in _kidney(.5): ring.append(Vector3(p.x, 0, -p.y))
	Kit.add(g, Way.sweep(ring, Way.box(1.3, .34, -.02), true), Kit.flat("ffffff"), Vector3.ZERO, 1.0, {line = .0034})
	# the water rises and falls as one sheet, ripples and all
	Way.it("~water")
	var wa := Kit.grp(w, 0, -2.0, 0)
	Way.lay(wa, _kidney(-.02), "22b4c6", 0)
	Way.lay(wa, _kidney(-1.6), "2cc4d2", .02)
	for q in [[-33, 8.6, 1.2], [-20, 9.0, 1.4], [-12, 2.0, 1.3], [0, 9.0, 1.4], [14, 8.8, 1.2], [16, 1.8, 1.0], [33, 6.6, 1.3], [33, 2.4, 1.2], [-22, 1.8, 1.2], [-2, 2.0, 1.0]]:
		Kit.add(wa, Kit.extrude(Kit.bez(-1.5, 0, [[-1.0, .5, -.5, .5, 0, .1], [.5, -.3, 1.0, -.3, 1.5, .1], [1.0, 0, .5, .06, 0, .4], [-.5, .8, -1.0, .76, -1.5, 0]]), 0), Kit.flat("8feae6"), Vector3(q[0], .04, q[1]), q[2], {line = 0.0, rx = -PI / 2})
	Kit.trim(wa)
	# every float has its shade in the water
	for id in WATER:
		var p := pos(id)
		Way.lay(wa, Kit.ell(2.9, 2.6, 40), "128a9e", .03, Vector2(p.x + .5, p.z + .4))
	# the way from float to float is painted on the water, and rises with it
	for i in WATER.size() - 1:
		var a := pos(WATER[i])
		var b := pos(WATER[i + 1])
		a.y = .0
		b.y = .0
		var d := (b - a).normalized() * 2.95
		Way.road(wa, a + d, b - d, "fff0d0", "f03a22", 1.1, true)
	Kit.bake(wa)
	out.water = wa
	out.rings = []
	for q in [[-16.6, 2.4], [2.4, 2.6], [30.4, 8.0], [-6.4, 9.0]]: out.rings.append(Kit.add(wa, Kit.lathe([[1.42, 0], [1.58, 0]], 44), Kit.flat("8feae6"), Vector3(q[0], .05, q[1]), 1.0, {line = 0.0}))
	# floats: striped rings, one under every space
	for i in WATER.size():
		Way.it("float %d" % WATER[i], ["air", "space %d" % WATER[i]])
		var p := pos(WATER[i])
		var c: String = ["f03a22", "ffb81c", "8a4cc4", "f03a22", "ff6f9c", "ffb81c", "f03a22"][i]
		Kit.add(g, Kit.ring(2.24, .5), Kit.flat("fff0d0"), p + Vector3(0, -.28, 0), Vector3.ONE, {line = .0036})
		var tube := range(14).map(func(k): return [cos(k * TAU / 14) * .53, sin(k * TAU / 14) * .53])
		for a in 4: Kit.add(g, Way.sweep(range(9).map(func(k): return Vector3(cos(a * PI / 2 + .3 + k * .1) * 2.24, 0, sin(a * PI / 2 + .3 + k * .1) * 2.24)), tube), Kit.flat(c), p + Vector3(0, -.28, 0), 1.0, {line = 0.0})
		Kit.add(g, Kit.lathe([[0, 0], [1.6, 0], [1.6, .3], [0, .3]], 36), Kit.flat(c), p + Vector3(0, -.32, 0), 1.0, {line = 0.0})

## Two floors of rooms and a flat white roof.
static func _motel(g: Node3D, out: Dictionary, w: Node3D, m: Sets.Mover) -> void:
	Way.it("balcony", ["deck"])
	var F := "8f1f4a"
	var D := "5e1234"
	Way.shade(g, 0, 0, -5.6, 46, 1.6, "e8a58c")
	Way.floor_(g, Way.rect(-54.0, -19, 54.0, -6.0, .8), 6.5, 6.5, F, "fff0d0", "2fb8b0", .45)
	# downstairs: a door and a window for every room, and a zigzag under the balcony
	for i in 9:
		var x := -41.0 + i * 10.0
		if absf(x - 19) < .1: continue
		Way.it("front %d" % i, ["balcony", "fixed"])
		Kit.add(g, Kit.extrude(Way.block(2.7, 4.8, .12), .24), Kit.flat(["ff8a1f", "8a4cc4", "f03a22", "ffb81c", "ff6f9c"][i % 5]), Vector3(x - 2.0, 2.4, -5.94), 1.0, {line = .0034})
		Kit.paper(g, Kit.ell(.2, .2, 14), "fff0d0", Vector3(x - 1.1, 2.3, -5.8))
		Kit.add(g, Kit.extrude(Kit.rrect(3.9, 2.8, .2), .24), Kit.flat("fff0d0"), Vector3(x + 2.2, 3.2, -5.94), 1.0, {line = .0034})
		Kit.paper(g, Kit.rrect(3.3, 2.2, .1), "0b4a58", Vector3(x + 2.2, 3.2, -5.8))
		for d in [-1, 1]: Kit.paper(g, Kit.poly([[d * 1.65, 1.1], [d * .5, 1.1], [d * .95, -.2], [d * .85, -1.1], [d * 1.65, -1.1]]), "ffb81c", Vector3(x + 2.2, 3.2, -5.79))
	Way.it("~zigzag")
	var zig := [[-53.6, 6.5]]
	for i in 55: zig.append([-53.6 + i * 1.985, 5.5 if i % 2 else 6.0])
	zig.append([53.6, 6.5])
	Kit.paper(g, Kit.poly(zig), "f03a22", Vector3(0, 0, -5.96))
	Way.it("balcony rail", ["balcony"])
	for q in [[-46.6, -31.0], [-24.6, 18.6], [24.8, 46.0]]: Way.rail(g, Vector3(q[0], 6.5, -6.5), Vector3(q[1], 6.5, -6.5), "fff0d0", .9, 4.6)
	Way.rail(g, Vector3(-31.0, 6.5, -6.5), Vector3(-24.6, 6.5, -6.5), "fff0d0", .9, 3.2)
	# upstairs: the wall, and more doors
	Way.it("~edge")
	Way.lay(g, Way.rect(-50, -14.6, 50.6, -13.2, .5), D, 6.532)
	Way.it("rooms", ["balcony"])
	Kit.add(g, Kit.extrude(Way.block(100, 5.66, .04), 3.9), Kit.flat("ff8a1f"), Vector3(0, 9.36, -16.45), 1.0, {line = .004})
	Kit.paper(g, Kit.rrect(99.6, 1.1, .05), "e8641c", Vector3(0, 7.1, -14.48))
	out.doors = []
	for i in 10:
		var x := -44.0 + i * 9.8
		var c: String = ["0fa39a", "8a4cc4", "f03a22", "ff6f9c", "0fa39a", "f03a22"][i % 6]
		if absf(x + 34.2) < 1: continue
		Way.it("room door %d" % i, ["rooms", "balcony"])
		Kit.paper(g, Kit.rrect(2.9, 4.6, .1), Kit.INK, Vector3(x - 1.8, 8.84, -14.46))
		Kit.paper(g, Kit.rrect(2.5, 4.3, .1), "2a1034", Vector3(x - 1.8, 8.7, -14.45))
		# three of these open, the ones by space 21
		var n := Kit.grp(w if x > -16 and x < 8 and out.doors.size() < 3 else g, x - 3.0, 6.5, -14.38)
		Kit.add(n, Kit.extrude(Kit.rrect(2.5, 4.4, .1), .2), Kit.flat(c), Vector3(1.25, 2.25, 0), 1.0, {line = .0034})
		Kit.paper(n, Kit.star(5, .5, .22), "fff0d0", Vector3(1.25, 3.2, .12))
		Kit.paper(n, Kit.ell(.18, .18, 14), "ffd84a", Vector3(2.1, 2.1, .13))
		if n.get_parent() == w: out.doors.append(n)
		Way.it("room window %d" % i, ["rooms", "fixed"])
		Kit.add(g, Kit.extrude(Kit.rrect(3.7, 2.7, .2), .24), Kit.flat("fff0d0"), Vector3(x + 2.4, 9.6, -14.4), 1.0, {line = .0034})
		Kit.paper(g, Kit.rrect(3.1, 2.1, .1), "0b4a58", Vector3(x + 2.4, 9.6, -14.26))
		for d in [-1, 1]: Kit.paper(g, Kit.poly([[d * 1.55, 1.05], [d * .5, 1.05], [d * .9, -.2], [d * .8, -1.05], [d * 1.55, -1.05]]), "ffd2bd", Vector3(x + 2.4, 9.6, -14.25))
	# the roof, and the board off the edge of it
	Way.it("roof", ["rooms"])
	Way.floor_(g, Way.rect(-53.0, -26, 53.0, -13.4, .8), 13, .8, "fff0d0", "f03a22", "a81c55", .4)
	Way.it("~pattern")
	Sets.scatter(g, Rect2(-50, -24.6, 100, 10), 60, ["f7d9a8", "ffffff"], func(p): return Vector3(p.x, 13.03, p.y), true, 1.1, 41)
	Way.it("roof ladder", ["roof"])
	Way.ladder(g, LADDER[0], LADDER[1], 1.9, "ffd84a", "fff0d0")
	Way.it("diving board")
	Way.shade(g, -7.0, 13, -15.9, 1.6, 2.6, "e0b98a")
	Kit.add(g, Kit.extrude(Way.block(2.6, 1.0, .2), 2.4), Kit.flat("0fa39a"), Vector3(-7.0, 13.52, -15.5), 1.0, {line = .0036})
	Kit.add(g, Kit.extrude(Kit.rrect(2.2, .24, .1), 9.4), Kit.flat("4fd0c2"), Vector3(-7.0, 14.1, -12.6), 1.0, {line = .0036})
	Kit.add(g, Kit.extrude(Kit.rrect(1.5, .02, .01), 5.4), Kit.flat("fff0d0"), Vector3(-7.0, 14.23, -10.9), 1.0, {line = 0.0})
	# air conditioners and a water tank, up where nobody stands
	for q in [[10, -20.6], [20, -19.6]]:
		Way.it("cooler %d" % q[0])
		Way.shade(g, q[0], 13, q[1] + .8, 3.0, 1.2, "e0b98a")
		Kit.add(g, Kit.extrude(Way.block(4.4, 2.2, .3), 2.6), Kit.flat("0fa39a"), Vector3(q[0], 14.1, q[1]), 1.0, {line = .0036})
		Kit.paper(g, Kit.ell(.85, .85, 24), "0b4a58", Vector3(q[0] - .9, 14.1, q[1] + 1.32))
		for k in 3: Kit.paper(g, Kit.rrect(1.3, .16, .05), "0b4a58", Vector3(q[0] + 1.1, 13.6 + k * .5, q[1] + 1.32))
	# the sign on the roof
	Way.it("motel sign")
	var s := Vector3(39.0, 18.6, -18.4)
	Way.shade(g, s.x, 13, s.z + .6, 6.4, 1.2, "e0b98a")
	for x in [-4.4, 4.4]: Kit.add(g, Kit.extrude(Way.block(.6, 5.0, .1), .6), Kit.flat("0b4a58"), s + Vector3(x, -3.08, -.75), 1.0, {line = .0036})
	Kit.add(g, Kit.extrude(Kit.poly([[-8.2, -2.2], [7.0, -2.8], [9.0, .3], [7.2, 2.8], [-7.8, 2.3]]), .8), Kit.flat("f03a22"), s, 1.0, {line = .004})
	Letters.write(g, "Motel", "western", 13.4, 3.7, "fff0d0", s + Vector3(-.2, .1, .42), {drop = "8f1b14", by = .02, step = .02, bend = {flare = .12}})
	Kit.add(g, Kit.extrude(Lounge._burst(12, 2.2, .9), .4), Kit.flat("ffd84a"), s + Vector3(8.6, 3.0, .3), 1.0, {line = .0036})
	# two flights of stairs down to the deck
	for q in [[-50.0, 1.4], [49.6, .6]]:
		Way.it("stairs %d" % q[0], ["balcony"])
		Way.shade(g, q[0] + 1.0, 0, -2.6, 3.0, 4.2, "e8a58c")
		Way.steps(g, Vector3(q[0], 6.5, -5.8), Vector3(q[0], 0, q[1] - .4), 3.8, "fff0d0", "2fb8b0", 9, "f03a22", "ffb81c")

## Everything you use, or lie on.
static func _things(g: Node3D, out: Dictionary, w: Node3D) -> void:
	var D := "e8a58c"
	# the slide off the balcony
	Way.it("water slide", ["balcony"])
	var line := slide()
	var go := line.filter(func(p): return p.z > -7.4 and p.z < 2.4)
	Way.chute(g, go, 2.6, "ff8a1f", "fff0d0")
	# held up by two posts: one on the deck, one on the bottom of the pool
	for q in [[-2.9, .02], [1.0, -2.48]]:
		var p: Vector3 = go.reduce(func(a, b): return a if absf(a.z - q[0]) < absf(b.z - q[0]) else b)
		Kit.add(g, Kit.cyl(.24, .24, p.y - .15 - q[1], 14), Kit.flat("f03a22"), Vector3(p.x, (p.y - .15 + q[1]) / 2, p.z), 1.0, {line = .0034})
	# two ladders that really go down into the water: rails over the kerb, rungs under it
	Way.it("pool ladder right")
	_ladder(g, Vector3(27.0, 0, 11.9), 0.0)
	Way.it("pool ladder left")
	_ladder(g, Vector3(-36.0, 0, 9.4), -.95)
	# sun loungers along the back, parasols, towels
	for q in [[-30, "0fa39a"], [-24.6, "f03a22"], [-8, "ffb81c"], [-2.6, "ff6f9c"], [6, "0fa39a"], [32, "f03a22"], [37.4, "ffb81c"]]: _lounger(g, Vector3(q[0], .03, -3.7), q[1], D)
	# who is on duty: a tall chair, with a lamp for every round the tap has been running
	Way.it("lifeguard chair")
	Way.shade(g, -52.4, 0, 17.6, 2.6, 1.4, D)
	for x in [-1.5, 1.5]: for z in [-1.0, 1.0]: Way.post(g, Vector3(-52.4 + x * 1.25, 0, 17.0 + z * 1.2), Vector3(-52.4 + x * .8, 5.0, 17.0 + z * .7), .32, "fff0d0")
	Kit.add(g, Kit.extrude(Kit.rrect(3.2, .4, .1), 2.2), Kit.flat("f03a22"), Vector3(-52.4, 5.0, 17.0), 1.0, {line = .0036})
	Kit.add(g, Kit.extrude(Kit.rrect(3.2, 3.0, .4), .3), Kit.flat("f03a22"), Vector3(-52.4, 6.6, 16.1), 1.0, {line = .0036})
	for i in FULL:
		var p := Vector3(-53.4 + i, 6.9, 16.27)
		Kit.paper(g, Kit.ell(.44, .44, 20), Kit.INK, p)
		Kit.paper(g, Kit.ell(.36, .36, 20), "8f1030", p + Vector3(0, 0, .01))
		out.lamps.append(Kit.paper(w, Kit.ell(.36, .36, 20), ["4fd86a", "ffd84a", "ffffff"][i], p + Vector3(0, 0, .02)))
	# the tap somebody left on
	Way.it("tap")
	var tap := Vector3(14.0, 0, -2.4)
	Way.shade(g, tap.x, 0, tap.z, 1.4, .7, D)
	Kit.add(g, Kit.cyl(.34, .42, 3.0, 18), Kit.flat("f03a22"), tap + Vector3(0, 1.5, 0), 1.0, {line = .0036})
	Kit.add(g, Kit.extrude(Kit.rrect(.6, .6, .2), 2.0), Kit.flat("f03a22"), tap + Vector3(0, 2.8, .8), 1.0, {line = .0036})
	Kit.add(g, Kit.extrude(Lounge._burst(6, .9, .6), .3), Kit.flat("ffd84a"), tap + Vector3(0, 3.5, 0), 1.0, {line = .0034, rx = -PI / 2})
	Way.it("tap water", ["tap", "~water"])
	out.pour = Kit.add(w, Way.sweep(Way.curve([tap + Vector3(0, 2.5, 1.7), tap + Vector3(0, 1.8, 2.8), tap + Vector3(0, -2.5, 3.66)], 5), Way.box(.44, .3, -.15)), Kit.flat("8feae6"), Vector3.ZERO, 1.0, {line = .0026})
	# a vending machine by the stairs
	Way.it("vending machine")
	Way.shade(g, 54.4, 0, 9.4, 1.8, 1.2, D)
	var v := Kit.grp(w, 54.4, .02, 9.4)
	Kit.add(v, Kit.extrude(Way.block(3.0, 5.4, .3), 2.2), Kit.flat("8a4cc4"), Vector3(0, 2.7, 0), 1.0, {line = .004})
	Kit.paper(v, Kit.rrect(2.4, 3.0, .2), "fff0d0", Vector3(0, 3.4, 1.12))
	for i in 9: Kit.paper(v, Kit.rrect(.5, .7, .1), ["f03a22", "ffb81c", "0fa39a", "ff6f9c"][i % 4], Vector3(-.75 + (i % 3) * .75, 2.5 + int(i / 3) * .92, 1.14))
	Kit.paper(v, Kit.rrect(1.8, .7, .1), "2a1034", Vector3(0, 1.0, 1.12))
	Kit.bake(v)
	out.vend = v
	# parasols where nobody walks
	for q in [[-43.4, -2.2, "f03a22"], [42.2, -2.2, "0fa39a"]]: _parasol(g, Vector3(q[0], .03, q[1]), q[2], D)
	# things on the water
	Way.it("flamingo", ["air"])
	var f := Kit.grp(w)
	Kit.add(f, Kit.ring(1.5, .52), Kit.flat("ff6f9c"), Vector3(0, .1, 0), Vector3(1, 1, 1), {line = .003})
	Props.cut(f, Kit.bez(.5, .3, [[1.9, .4, 2.2, 1.5, 1.5, 2.3], [.9, 3.0, 1.1, 3.5, 1.7, 3.5], [2.1, 3.5, 2.3, 3.2, 2.7, 2.9], [2.8, 3.7, 2.3, 4.2, 1.7, 4.2], [.6, 4.2, .1, 3.1, .7, 2.1], [1.1, 1.5, .9, 1.2, .2, 1.1]]), "ff6f9c", Vector3(-.2, 0, 0), .5, {inset = .06})
	Kit.paper(f, Kit.poly([[2.22, 3.3], [2.78, 2.9], [2.5, 2.5], [2.3, 2.8]]), "2a1024", Vector3(-.2, 0, .3))
	Kit.paper(f, Kit.ell(.13, .13, 12), "2a1024", Vector3(1.6, 3.75, .3))
	Kit.bake(f)
	out.flamingo = f
	Way.it("beach ball", ["air"])
	var ball := Kit.grp(w)
	Kit.add(ball, Kit.ball(), Kit.flat("fff0d0"), Vector3.ZERO, 1.1, {line = .0034})
	for a in 3: Kit.add(ball, Kit.ring(1.08, .12), Kit.flat(["f03a22", "0fa39a", "ffb81c"][a]), Vector3.ZERO, 1.0, {rz = a * PI / 3, line = 0.0})
	Kit.bake(ball)
	out.ball = ball

## Hoops over the kerb, and the ladder carrying on down below the water line.
static func _ladder(g: Node3D, p: Vector3, turn: float) -> void:
	var u := Kit.grp(g, p.x, p.y, p.z)
	u.rotation.y = turn
	for d in [-1.0, 1.0]:
		Kit.add(u, Way.sweep(Way.curve([Vector3(d, 0, 1.6), Vector3(d, 1.9, 1.3), Vector3(d, 2.5, -.5), Vector3(d, 1.6, -1.5), Vector3(d, -2.48, -1.7)], 6), Way.box(.28, .28, -.14)), Kit.flat("ffd84a"), Vector3.ZERO, 1.0, {line = .0034})
	for d in [-1.0, 1.0]: Kit.add(u, Kit.lathe([[0, 0], [.34, 0], [.34, .12], [.22, .24], [0, .24]], 18), Kit.flat("ffd84a"), Vector3(d, .02, 1.6), 1.0, {line = .003})
	for i in 3: Kit.add(u, Kit.extrude(Kit.rrect(2.0, .24, .08), .4), Kit.flat("fff0d0"), Vector3(0, .1 - i * .75, -1.62), 1.0, {line = .003})

static func _lounger(g: Node3D, p: Vector3, c: String, dark: String) -> void:
	Way.it("lounger %d" % p.x)
	Way.shade(g, p.x, 0, p.z + .2, 1.6, 2.0, dark)
	var u := Kit.grp(g, p.x, p.y, p.z)
	u.scale = Vector3.ONE * .82
	var side := Kit.grp(u)
	side.rotation.y = PI / 2
	var pad := Kit.bez(-2.1, .62, [[-1.5, .5, -1.0, .95, -.3, .78], [.4, .6, .9, .8, 1.35, 1.5], [1.7, 2.05, 1.95, 2.3, 2.25, 2.35], [2.4, 2.4, 2.35, 2.65, 2.15, 2.66], [1.7, 2.66, 1.35, 2.25, 1.0, 1.7], [.7, 1.2, .3, 1.02, -.2, 1.14], [-.9, 1.32, -1.5, .9, -2.1, .98], [-2.3, .95, -2.3, .66, -2.1, .62]])
	Kit.add(side, Kit.extrude(pad, 2.1), Kit.flat(c), Vector3.ZERO, 1.0, {line = .0034})
	for z in [-.86, .86]:
		Kit.add(side, Kit.extrude(Kit.poly([[-1.5, .7], [-1.36, .7], [-1.75, 0], [-1.87, 0]]), .1), Kit.flat("fff0d0"), Vector3(0, 0, z), 1.0, {line = .0026})
		Kit.add(side, Kit.extrude(Kit.poly([[.7, .95], [.86, .95], [1.3, 0], [1.16, 0]]), .1), Kit.flat("fff0d0"), Vector3(0, 0, z), 1.0, {line = .0026})
	Kit.add(side, Kit.lathe([[0, -.8], [.24, -.8], [.3, -.7], [.3, .7], [.24, .8], [0, .8]], 18), Kit.flat("fff0d0"), Vector3(1.72, 2.62, 0), 1.0, {line = .003, rx = PI / 2})

static func _parasol(g: Node3D, p: Vector3, c: String, dark: String) -> void:
	Way.it("parasol %d" % p.x)
	Way.shade(g, p.x, 0, p.z, 3.2, 1.6, dark)
	Kit.add(g, Kit.cyl(.17, .17, 5.0, 12), Kit.flat("fff0d0"), p + Vector3(0, 2.5, 0), 1.0, {line = .0034})
	# one solid top with a line round it, and the stripes painted on
	Kit.add(g, Kit.lathe([[0, 5.7], [2.9, 4.36], [3.0, 4.5], [0, 6.0]], 10), Kit.flat("fff0d0"), p, 1.0, {line = .0034})
	Kit.add(g, Kit.ball(), Kit.flat(c), p + Vector3(0, 6.15, 0), .26, {line = .003})
	for i in range(0, 10, 2):
		var a := i * TAU / 10
		var b := (i + 1) * TAU / 10
		var top := p + Vector3(0, 6.0, 0)
		var u := p + Vector3(cos(a) * 3.0, 4.5, sin(a) * 3.0)
		var v := p + Vector3(cos(b) * 3.0, 4.5, sin(b) * 3.0)
		var n := (v - top).cross(u - top).normalized()
		Kit.add(g, Kit._mesh(PackedVector3Array([top, u, v]), PackedVector3Array([n, n, n]), PackedInt32Array([0, 1, 2])), Kit.flat(c), n * .02, 1.0, {line = 0.0})
