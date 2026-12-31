class_name Rooms
## Where the games happen, third set: the duels, the tower, the bill, the dance floor and the diner.
## Each is a floor, a wall or a painted sheet, one big thing you remember it by, and something that moves.

## Wall lights with a fan of light over them.
static func sconce(g: Node3D, x: float, y: float, z: float, c := "ffb81c", lit := "ffe08a") -> void:
	Kit.paper(g, Kit.poly([[-.16, .1], [.16, .1], [.95, 1.9], [-.95, 1.9]]), lit, Vector3(x, y, z), {a = .28})
	Kit.paper(g, Kit.bez(-.36, .16, [[.36, .16], [.3, -.3, .1, -.42, 0, -.5], [-.1, -.42, -.3, -.3, -.36, .16]]), Kit.INK, Vector3(x, y, z + .02), {s = 1.2})
	Kit.paper(g, Kit.bez(-.36, .16, [[.36, .16], [.3, -.3, .1, -.42, 0, -.5], [-.1, -.42, -.3, -.3, -.36, .16]]), c, Vector3(x, y, z + .03))

## A post you could lean on, square to the floor.
static func post(g: Node3D, x: float, z: float, h: float, r: float, c: String) -> void:
	Kit.add(g, Kit.lathe([[0, 0], [r, 0], [r, h], [0, h]], 24), Kit.flat(c), Vector3(x, 0, z), 1.0, {line = .003})

## High Noon: the main street of a town that is mostly fronts.
static func street(W: Node3D, cam: Camera3D) -> Dictionary:
	var g := Sets.hall(W, 23, 12.6, {floor = "f0a552", alt = "e4934a", style = "boom", trim = "ffd08a", rim = "a84a22", carpet = "d97f3e", carpet2 = "cb7036", open = 1.2})
	var h := Places.line(cam, -7.5, -.09)
	var q := Sets.back(W, cam, ["0f8f98", "ffd890", 3.8], h)
	var b: Node3D = q[0]
	var m: Sets.Mover = q[1]
	Kit.paper(b, Kit.ell(1.5, 1.5, 48), "fff3c4", Vector3(4.6, h + 4.0, .02))
	Sets.rise(b, [[-24, h + 1.6], [-14, h + 1.7], [-12.6, h + .9], [-7, h + .8], [-5.4, h + 1.8], [-1.6, h + 1.9], [-.6, h + .7], [6.4, h + .7], [7.6, h + 2.1], [12, h + 2.2], [24, h + 1.8]], "e07a4a", .05)
	Sets.cloud(m, Vector3(-6, h + 4.2, .04), .8, "fff0d0", 16, .2)
	# the shop fronts, tall and flat, each with its porch
	var fronts := [[-10.6, 3.9, 2.9, "f03a22", "b3261f", "martini"], [-6.5, 3.4, 2.2, "ffb81c", "d98a2c", "star"], [6.5, 3.4, 2.4, "0fa39a", "0b7f7d", "note"], [10.6, 3.9, 3.0, "8a4cc4", "5f3492", "cactus"]]
	for f in fronts:
		var n := Kit.grp(b, f[0], h - .1, .2)
		var w: float = f[1] / 2
		Kit.paper(n, Sets.slab(-w - .06, -3, w + .06, f[2] + .06), Kit.INK)
		Kit.paper(n, Sets.slab(-w, -3, w, f[2]), f[3], Vector3(0, 0, .01))
		for i in 6: Kit.paper(n, Sets.slab(-w, .3 + i * .5, w, .34 + i * .5), f[4], Vector3(0, 0, .015))
		Kit.paper(n, Kit.poly([[-w * .7, f[2]], [w * .7, f[2]], [w * .5, f[2] + .62], [-w * .5, f[2] + .62]]), Kit.INK, Vector3(0, 0, .02))
		Kit.paper(n, Kit.poly([[-w * .64, f[2] - .02], [w * .64, f[2] - .02], [w * .45, f[2] + .55], [-w * .45, f[2] + .55]]), "fff0d0", Vector3(0, 0, .03))
		Sets.icon(n, f[5], f[4], Vector3(0, f[2] + .25, .04), .26, f[3])
		for d in [-1, 1]: Places.pane(n, d * w * .55, 1.35, .62, .7, "ffe08a", "fff0d0", .03)
		Kit.paper(n, Sets.slab(-.42, -1, .42, .92), Kit.INK, Vector3(0, 0, .03))
		for d in [-1, 1]: Kit.paper(n, Places.arch(.17, .5), "e8a45c", Vector3(d * .19, .12, .04))
		# the porch roof
		Kit.paper(n, Kit.poly([[-w - .3, .98], [w + .3, .98], [w + .1, 1.26], [-w - .1, 1.26]]), "7a2f1a", Vector3(0, 0, .05))
		for d in [-1, 1]: Kit.paper(n, Sets.slab(d * (w + .1) - .05, -1, d * (w + .1) + .05, .98), "7a2f1a", Vector3(0, 0, .05))
	# the clock tower at the end of the street
	var t := Kit.grp(b, 0, h, .3)
	Kit.paper(t, Kit.poly([[-1.5, -3], [1.5, -3], [1.3, 3.3], [-1.3, 3.3]]), Kit.INK)
	Kit.paper(t, Kit.poly([[-1.42, -3], [1.42, -3], [1.22, 3.24], [-1.22, 3.24]]), "fff0d0", Vector3(0, 0, .01))
	Kit.paper(t, Kit.poly([[.7, -3], [1.42, -3], [1.22, 3.24], [.62, 3.24]]), "e2bf92", Vector3(0, 0, .015))
	Kit.paper(t, Places.arch(.5, 1.0), "7a2f1a", Vector3(0, -.1, .02))
	Kit.paper(t, Kit.ell(1.16, 1.16, 44), Kit.INK, Vector3(0, 2.05, .03))
	Kit.paper(t, Kit.ell(1.06, 1.06, 44), "ffb81c", Vector3(0, 2.05, .035))
	Kit.paper(t, Kit.ell(.88, .88, 44), "fff8e4", Vector3(0, 2.05, .04))
	for i in 12:
		var v := Vector2.from_angle(PI / 2 - i * TAU / 12)
		Kit.stick(t, v * (.62 if i % 3 else .54) + Vector2(0, 2.05), v * .8 + Vector2(0, 2.05), .03 if i else .06, .03 if i else .06, "f03a22" if i == 0 else Kit.INK, .045)
	Kit.bake(b, [m])
	var hands := []
	for e in [[.42, .065, Kit.INK], [.68, .045, "f03a22"]]:
		var n := Kit.grp(b, 0, h + 2.05, .36 + hands.size() * .01)
		Kit.paper(n, Kit.poly([[-e[1], -.1], [e[1], -.1], [e[1] * .5, e[0]], [-e[1] * .5, e[0]]]), e[2])
		hands.append(n)
	# barrels and a cactus to stand behind, if you are nervous
	Sets.barrel_up(g, Vector3(-6.0, 0, -5.0), .8)
	Sets.barrel_up(g, Vector3(6.0, 0, -5.0), .8)
	Sets.cactus(g, Vector3(-11.9, 0, 3.6), .85)
	Sets.cactus(g, Vector3(11.9, 0, 3.9), .75)
	Kit.bake(g)
	return {hands = hands, m = m}

## Arm wrestling: a ring, ropes and all, with the whole town in the dark round it.
static func ring(W: Node3D) -> Dictionary:
	var g := Sets.hall(W, 21, 12.6, {floor = "f7c98a", alt = "efb870", style = "mat", trim = "f03a22", rim = "8a1f2a", carpet = "1c1440", carpet2 = "261a52", wall = "1d1446", glow = "5a2a7a", glowh = 6.0, wall2 = "241a52", paper = "none"})
	var m := Sets.mover(W)
	Sets.crowd(m, -12, 12, 1.5, -6.7, "2f2060", .95, 4.2, 5)
	Sets.crowd(m, -12, 12, .7, -6.6, "3d2a78", 1.1, 5.0, 8)
	# lamps over the ring
	for x in [-7.4, 7.4]:
		Kit.paper(g, Kit.poly([[-.6, 0], [.6, 0], [2.9, -6.2], [-2.9, -6.2]]), "ffe08a", Vector3(x, 6.2, -6.5), {a = .16})
		Sets.pendant(m, Vector3(x, 8.4, -6.3), 1.8, "tomato", 1.25, .7)
	# four posts and three ropes round the back and sides
	for x in [-9.7, 9.7]: for z in [-5.2, 4.9]:
		post(g, x, z, 2.7, .3, "f03a22" if x < 0 else "0fa39a")
		Kit.add(g, Kit.lathe([[0, 0], [.42, 0], [.42, .3], [0, .3]], 24), Kit.flat("ffd84a"), Vector3(x, 2.7, z), 1.0, {line = .003})
	for i in 3:
		var y := .85 + i * .72
		var c := ["fff0d0", "ffb81c", "f03a22"][i] as String
		Kit.add(g, Way.sweep([Vector3(-9.36, y, -5.2), Vector3(9.36, y, -5.2)], Way.box(.13, .13)), Kit.flat(c), Vector3.ZERO, 1.0, {line = .0028})
		for x in [-9.7, 9.7]: Kit.add(g, Way.sweep([Vector3(x, y, -4.86), Vector3(x, y, 4.56)], Way.box(.13, .13)), Kit.flat(c), Vector3.ZERO, 1.0, {line = .0028})
	# a star in the middle of the canvas
	Places.lay(g, Lounge._burst(16, 3.9, 3.4), "ffb81c", 0, .006, .6)
	Places.lay(g, Kit.ell(3.5, 3.5, 48), "f7c98a", 0, .012, .6)
	# the barrel they lean on
	var t := Vector3(0, 0, 1.0)
	Kit.add(g, Kit.lathe([[0, 0], [1.25, 0], [1.5, .7], [1.42, 1.3], [0, 1.3]], 40), Kit.paint("a84a1c", "6a2814"), t, 1.0, {line = .0036})
	for y in [.24, 1.02]: Kit.add(g, Kit.lathe([[1.37 if y < .5 else 1.5, y], [1.46 if y < .5 else 1.52, y + .02], [1.5 if y < .5 else 1.49, y + .16], [1.38, y + .16]], 40), Kit.flat("ffb81c"), t, 1.0, {line = 0.0})
	Kit.add(g, Kit.lathe([[0, 1.3], [1.95, 1.3], [1.95, 1.5], [0, 1.5]], 44), Kit.flat("0b4a58"), t, 1.0, {line = .0034})
	Kit.add(g, Kit.lathe([[0, 1.506], [1.75, 1.506]], 44), Kit.flat("0fa39a"), t, 1.0, {line = 0.0})
	Kit.bake(g)
	return {m = m}

## Bar Top Sumo: a round table in the lounge, seen from the ceiling fan. The floor is a long way down.
static func aloft(W: Node3D) -> void:
	var y := -3.4
	var g := Kit.grp(W)
	var lay := func(p: PackedVector2Array, c, x: float, up: float, z: float): Places.lay(g, p, c, x, up, z)
	lay.call(Sets.slab(-60, -40, 60, 40), "5a1a50", 0, y - .1, 0)
	Sets.scatter(g, Rect2(-15, -7, 30, 15), 34, ["681f5c"], func(p): return Vector3(p.x, y - .08, p.y), true, 1.5, 17)
	lay.call(Kit.ell(9.4, 9.4, 64), "ffb81c", 0, y - .05, 0)
	lay.call(Kit.ell(9.0, 9.0, 64), "8a2450", 0, y - .035, 0)
	lay.call(Lounge._burst(20, 8.2, 6.9), "a8306a", 0, y - .02, 0)
	Kit.paper(g, Sets.slab(-40, 0, 40, 22), "0c5a62", Vector3(0, y, -9.4))
	for i in 17: Kit.paper(g, Kit.rrect(2.2, 26, .3), "0f6a70", Vector3(-24 + i * 3.0, y + 6, -9.37))
	Kit.add(g, Kit.extrude(Sets.slab(-30, 0, 30, .7), .3), "wood", Vector3(0, y, -9.2), 1.0, {line = .003})
	var m := Sets.mover(W)
	Sets.sofa(g, Vector3(-9.2, y, -7.2), "orange", 1.35)
	Sets.sofa(g, Vector3(9.2, y, -7.2), "orange", 1.35)
	Sets.plant(g, Vector3(-14.2, y, -6.4), 1.4, 0)
	Sets.plant(g, Vector3(14.2, y, -6.4), 1.4, 1)
	Sets.art(g, Vector3(-9.2, y + 5.6, -9.3), 1.25, 0)
	Sets.art(g, Vector3(9.2, y + 5.6, -9.3), 1.25, 1)
	Sets.clock(m, g, Vector3(0, y + 6.2, -9.3), 1.3)
	Kit.bake(g)

## Last Olive: a velvet booth with one enormous martini in it.
static func velvet(W: Node3D) -> Dictionary:
	var g := Sets.hall(W, 22, 12.4, {floor = "3a1a5e", alt = "4a2474", style = "boom", trim = "ffb81c", rim = "7a1240", carpet = "1a0f36", carpet2 = "231546", wall = "8f1444", wall2 = "a81c55", paper = "curtain"})
	var m := Sets.mover(W)
	Sets.glow(m, Vector3(-6.4, 4.3, -6.9), "martini", "7fe8d8", 1.0)
	Sets.glow(m, Vector3(6.4, 4.3, -6.9), "star", "ffd84a", 1.0)
	for d in [-1, 1]:
		Sets.sofa(g, Vector3(d * 8.0, 0, -5.4), "teal", .95)
		sconce(g, d * 3.4, 3.2, -7.0)
	Kit.bake(g)
	return {m = m}

## Pour Decisions: the long end of the bar, late, with every bottle they own behind it.
static func backbar(W: Node3D) -> Dictionary:
	var g := Sets.hall(W, 23, 12.6, {floor = "a8442a", alt = "983a26", style = "planks", trim = "ffb81c", rim = "5a1f1a", carpet = "3a1530", carpet2 = "451a3a", wall = "0b4a58", glow = "17807f", glowh = 5.0, wall2 = "0f5866", paper = "none"})
	var m := Sets.mover(W)
	# two shelves of bottles, lit from under
	for k in 2:
		var y := 1.7 + k * 2.3
		Kit.paper(g, Sets.slab(-10.6, 0, 10.6, 1.95), ["17807f", "1f9490"][k], Vector3(0, y + .12, -7.15))
		Kit.add(g, Kit.extrude(Sets.slab(-10.9, -.22, 10.9, 0), .7), Kit.flat("ffb81c"), Vector3(0, y + .1, -6.75), 1.0, {line = .003})
		for i in 15:
			if k == 1 and absi(i - 7) < 3: continue
			Props.bottle(g, Vector3(-9.8 + i * 1.4, y + .1, -6.75), (i * 3 + k * 5) % 10, .52)
	for d in [-1, 1]: Sets.pendant(m, Vector3(d * 5.4, 8.8, -5.9), 1.9, "tomato", 1.0, .8)
	# the counter
	Kit.add(g, Kit.extrude(Kit.rrect(13.6, 2.7, .5), 1.1), Kit.flat("f0641c"), Vector3(0, .55, 1.6), 1.0, {line = .0036, rx = -PI / 2})
	for i in 8: Kit.add(g, Kit.extrude(Kit.rrect(1.42, .8, .14), .1), Kit.flat("ff8a1f"), Vector3(-5.6 + i * 1.6, .52, 2.98), 1.0, {line = .0028})
	Kit.add(g, Kit.extrude(Kit.rrect(14.4, 3.3, .7), .26), Kit.flat("ffd84a"), Vector3(0, 1.24, 1.6), 1.0, {line = .0036, rx = -PI / 2})
	Places.lay(g, Kit.rrect(13.7, 2.6, .5), "0fa39a", 0, 1.376, 1.6)
	# a coaster in the middle, where the glass stands
	Places.lay(g, Kit.ell(1.42, 1.1, 44), "fff0d0", 0, 1.384, 1.6)
	Places.lay(g, Kit.ell(1.24, .94, 44), "f03a22", 0, 1.391, 1.6)
	Kit.bake(g)
	return {m = m}

## Blind Bartender: a very small theatre.
static func theatre(W: Node3D) -> Dictionary:
	var g := Sets.hall(W, 22, 12.4, {floor = "e8863a", alt = "da7630", style = "planks", trim = "ffd84a", rim = "7a2f1a", carpet = "2a1024", carpet2 = "361630", wall = "b01c34", wall2 = "c82a3e", paper = "curtain"})
	var m := Sets.mover(W)
	# the proscenium: swags along the top and a gathered curtain down each side
	for i in 7: Kit.add(g, Kit.extrude(Kit.bez(-1.75, 0, [[1.75, 0], [1.6, -1.5, .7, -2.1, 0, -2.1], [-.7, -2.1, -1.6, -1.5, -1.75, 0]]), .2), Kit.flat("8f1030"), Vector3(-9.9 + i * 3.3, 7.4, -6.5), 1.0, {line = .003})
	for d in [-1, 1]:
		Kit.add(g, Kit.extrude(Kit.bez(-1.5, 0, [[1.3, 0], [.9, 2.4, .2, 3.0, 0, 3.4], [.7, 4.6, 1.2, 6, 1.4, 8], [-1.5, 8]]), .3), Kit.flat("d8344a"), Vector3(d * 10.3, 0, -5.9), Vector3(-d, 1, 1), {line = .0034})
		Kit.add(g, Kit.extrude(Kit.rrect(1.3, .34, .12), .2), Kit.flat("ffd84a"), Vector3(d * 10.7, 3.3, -5.62), 1.0, {line = .003})
	# stars hung on strings
	for i in 6:
		var x := [-7.2, -4.9, -2.9, 2.9, 4.9, 7.2][i] as float
		var n := Kit.grp(m, x, 8.0, -6.2)
		Kit.stick(n, Vector2.ZERO, Vector2(0, -2.7 - (i * 7 % 3) * .55), .02, .02, "2a1024")
		Kit.add(n, Kit.extrude(Kit.star(5, .44, .2), .1), Kit.flat("ffd84a"), Vector3(0, -3.0 - (i * 7 % 3) * .55, 0), 1.0, {line = .0028, rz = PI / 2})
		m.add(n, "swing", .05, 1.0 + i * .1, i)
	# the table, with a cloth of moons
	Kit.add(g, Kit.extrude(Kit.rrect(8.6, 2.9, .5), 1.0), Kit.flat("3a1a6e"), Vector3(0, .5, 1.5), 1.0, {line = .0036, rx = -PI / 2})
	for i in 7: Kit.paper(g, Kit.star(5, .24, .1), "ffd84a", Vector3(-3.3 + i * 1.1, .52, 2.97), {rz = PI / 2})
	Kit.add(g, Kit.extrude(Kit.rrect(9.1, 3.3, .6), .16), Kit.flat("ffb81c"), Vector3(0, 1.08, 1.5), 1.0, {line = .0036, rx = -PI / 2})
	Places.lay(g, Kit.rrect(8.6, 2.8, .45), "4a2486", 0, 1.168, 1.5)
	# a box to stand on behind it, so everybody can see their face
	Kit.add(g, Kit.extrude(Kit.rrect(2.6, 1.3, .2), .9), Kit.flat("0fa39a"), Vector3(0, .45, -1.7), 1.0, {line = .0034, rx = -PI / 2})
	Kit.bake(g)
	return {m = m}

## Champagne Tower: the ballroom at midnight.
static func ballroom(W: Node3D) -> Dictionary:
	var g := Sets.hall(W, 24, 12.6, {floor = "0f6a70", alt = "137a7e", style = "star", alt2 = "ffb81c", trim = "ffd84a", rim = "0b4a58", carpet = "0d3040", carpet2 = "0d3040", wall = "123a5a", glow = "1f7a80", glowh = 6.0, wall2 = "184a6a", paper = "none"})
	var m := Sets.mover(W)
	# tall arched windows with the night in them
	for x in [-9.3, -6.0, 6.0, 9.3]:
		Kit.paper(g, Places.arch(1.25, 5.1), "ffd84a", Vector3(x, .6, -7.1))
		Kit.paper(g, Places.arch(1.12, 4.9), "1a1040", Vector3(x, .7, -7.08))
		Kit.paper(g, Places.arch(1.12, 2.0), "3a1a5e", Vector3(x, .7, -7.07))
		Kit.paper(g, Sets.slab(-.05, .72, .05, 5.56), "ffd84a", Vector3(x, 0, -7.05))
		for y in [2.4, 4.1]: Kit.paper(g, Sets.slab(-1.12, y, 1.12, y + .1), "ffd84a", Vector3(x, 0, -7.05))
	Sets.stars(m, Rect2(-10.1, 2.9, 1.6, 1.9), -7.06, 9)
	Sets.stars(m, Rect2(8.5, 2.9, 1.6, 1.9), -7.06, 9, "ffe9a8", 1.0, 9)
	# balloons in the corners
	for d in [-1, 1]:
		for q in [[10.9, 2.2, .72, "f03a22"], [10.0, 2.9, .62, "ffb81c"], [11.4, 3.5, .66, "ff6f9c"], [10.5, 4.2, .56, "fff0d0"]]:
			var n := Kit.grp(m, d * q[0], q[1], -4.9 - q[2])
			Kit.stick(n, Vector2(0, -q[2]), Vector2(d * (10.7 - q[0]), .16 - q[1]), .018, .018, Kit.INK)
			Kit.add(n, Kit.ball(), Kit.flat(q[3]), Vector3.ZERO, Vector3(q[2], q[2] * 1.15, q[2]), {line = .003})
			Kit.paper(n, Kit.ell(.12, .2, 14), "ffffff", Vector3(-q[2] * .4, q[2] * .45, q[2] * .86), {a = .55, rz = -.5})
			m.add(n, "bob", .07, 1.2, q[0] + q[1])
	# the long table it stands on
	Kit.add(g, Kit.extrude(Kit.rrect(14.6, 2.7, .3), 1.0), Kit.flat("fff0d0"), Vector3(0, .5, 1.0), 1.0, {line = .0036, rx = -PI / 2})
	for i in 9: Kit.add(g, Kit.extrude(Kit.bez(-.78, 0, [[.78, 0], [.7, -.62, -.7, -.62, -.78, 0]]), .06), Kit.flat("ffb81c"), Vector3(-6.4 + i * 1.6, .98, 2.4), 1.0, {line = .0026})
	Kit.add(g, Kit.extrude(Kit.rrect(15.0, 3.0, .4), .14), Kit.flat("fff8e4"), Vector3(0, 1.07, 1.0), 1.0, {line = .0034, rx = -PI / 2})
	Kit.bake(g)
	return {m = m}

## Last One Paying: a smart restaurant, with the kitchen doors at the back.
static func supper(W: Node3D) -> Dictionary:
	var g := Sets.hall(W, 23, 12.6, {floor = "7a1a34", alt = "8c2240", style = "check", tile = 1.6, trim = "ffb81c", rim = "3a0f24", carpet = "2a0f26", carpet2 = "361432", wall = "e8632a", glow = "ffa24a", glowh = 5.0, wall2 = "f07a38", paper = "atomic"})
	var m := Sets.mover(W)
	# the kitchen doors: light behind them, and they swing
	Kit.paper(g, Sets.slab(-2.5, 0, 2.5, 5.3), Kit.INK, Vector3(0, 0, -7.14))
	Kit.paper(g, Sets.slab(-2.35, 0, 2.35, 5.15), "fff3c4", Vector3(0, 0, -7.12))
	Kit.add(g, Kit.extrude(Sets.slab(-2.8, 5.2, 2.8, 5.7), .3), Kit.flat("ffb81c"), Vector3(0, 0, -7.0), 1.0, {line = .003})
	var doors := []
	for d in [-1, 1]:
		var n := Kit.grp(W, d * 2.32, 0, -6.95)
		var x: float = -d * 1.13
		Kit.add(n, Kit.extrude(Kit.rrect(2.2, 5.0, .1), .1), Kit.flat("0fa39a"), Vector3(x, 2.52, 0), 1.0, {line = .003})
		Kit.paper(n, Kit.ell(.62, .62, 32), Kit.INK, Vector3(x, 3.6, .06))
		Kit.paper(n, Kit.ell(.53, .53, 32), "ffe9a8", Vector3(x, 3.6, .07))
		Kit.paper(n, Kit.rrect(1.9, .7, .08), "ffd84a", Vector3(x, .5, .06))
		Kit.bake(n)
		doors.append(n)
	for d in [-1, 1]:
		Sets.sofa(g, Vector3(d * 7.9, 0, -5.6), "teal", 1.1)
		Sets.art(g, Vector3(d * 7.9, 4.9, -7.0), 1.0, 2 + (d + 1) / 2)
		Sets.plant(g, Vector3(d * 4.6, 0, -6.0), .95, 1)
		sconce(g, d * 4.6, 4.3, -7.05)
	Kit.bake(g)
	return {m = m, doors = doors}

## Dance Floor Freeze: lights, mirrors, and four squares to stand on.
static func disco(W: Node3D) -> Dictionary:
	var g := Sets.hall(W, 23, 12.6, {floor = "231552", alt = "2c1b64", style = "check", tile = 1.6, trim = "ff4f9a", rim = "10082c", carpet = "120a30", carpet2 = "1a1040", wall = "1a0f46", glow = "8a2a7a", glowh = 5.4, wall2 = "231658", paper = "none"})
	var m := Sets.mover(W)
	Sets.bars(m, -7.6, .5, -6.9, 9, .5, 3.0, ["ff4f9a", "ffb81c", "20c0b4"], 6.0)
	Sets.bars(m, 7.6, .5, -6.9, 9, .5, 3.0, ["20c0b4", "ffb81c", "ff4f9a"], 6.0)
	for d in [-1, 1]: Sets.speaker(m, g, Vector3(d * 10.5, 0, -4.8), .92, "berry")
	# beams from the ceiling
	for i in 4:
		var n := Kit.grp(m, -5.4 + i * 3.6, 9.6, -6.6)
		Kit.paper(n, Kit.poly([[-.12, 0], [.12, 0], [1.5, -10], [-1.5, -10]]), ["ff4f9a", "ffb81c", "20c0b4", "a86aff"][i], Vector3.ZERO, {a = .2})
		m.add(n, "swing", .32, .9 + i * .13, i * 1.6)
	# the mirror ball, in panes
	var ball_ := Kit.grp(W, 0, 4.1, -6.0)
	Kit.stick(ball_, Vector2(0, 1.1), Vector2(0, 6), .03, .03)
	Kit.add(ball_, Kit.ball(), Kit.flat("8fa8d8"), Vector3.ZERO, 1.15, {line = .0034})
	for r in 5:
		var y := -.76 + r * .38
		var w := sqrt(1.15 * 1.15 - y * y)
		for k in 5: Kit.paper(ball_, Kit.rrect(w * .33, .3, .03), ["dff4f2", "b8c8ee", "fff0d0", "ff9ac4"][(r * 3 + k * 5) % 4], Vector3((k - 2) * w * .37, y, 1.16))
	Kit.bake(ball_)
	Kit.bake(g)
	return {m = m}

## Hangover Kitchen: the diner, far too early.
static func diner(W: Node3D) -> Dictionary:
	var g := Sets.hall(W, 23, 12.6, {floor = "f6d9a2", alt = "2a9a96", style = "check", tile = 1.6, trim = "f03a22", rim = "8a2a1a", carpet = "a83a22", carpet2 = "983220", wall = "fff0d0", wall2 = "f7dcae", paper = "none"})
	var m := Sets.mover(W)
	# tiles, a red line, and a long window with the sun just up
	for i in 20: Kit.paper(g, Sets.slab(-.03, 0, .03, 2.3), "ecc896", Vector3(-14 + i * 1.47, 0, -7.17))
	for y in [.8, 1.55]: Kit.paper(g, Sets.slab(-16, y, 16, y + .05), "ecc896", Vector3(0, 0, -7.165))
	Kit.paper(g, Sets.slab(-18, 2.3, 18, 2.62), "f03a22", Vector3(0, 0, -7.16))
	Kit.paper(g, Kit.rrect(15.4, 3.6, .7), Kit.INK, Vector3(0, 4.75, -7.15))
	Kit.paper(g, Kit.rrect(15.1, 3.3, .6), "f03a22", Vector3(0, 4.75, -7.14))
	Sets.tone(g, Kit.rrect(14.5, 2.8, .45), "ff8a5a", "ffe9a8", 3.4, 6.0, Vector3(0, 4.75, -7.13))
	Kit.paper(g, Kit.bez(-1.7, 0, [[-1.7, 2.2, 1.7, 2.2, 1.7, 0]]), "fff8e0", Vector3(-3.4, 3.8, -7.12))
	Kit.paper(g, Kit.poly([[-7.1, 3.37], [-6.4, 4.5], [-4.4, 4.6], [-3.8, 3.8], [1.4, 3.75], [2.2, 4.8], [4.6, 4.9], [5.4, 4.0], [7.1, 4.1], [7.1, 3.37]]), "e2703a", Vector3(0, 0, -7.11))
	for x in [-2.4, 2.4]: Kit.paper(g, Sets.slab(-.09, 3.3, .09, 6.2), "f03a22", Vector3(x, 0, -7.09))
	Sets.clock(m, g, Vector3(-9.6, 4.7, -7.1), .8)
	# the menu
	Kit.add(g, Kit.extrude(Kit.rrect(2.7, 2.5, .2), .12), Kit.flat("0b4a58"), Vector3(9.7, 4.7, -7.08), 1.0, {line = .0034})
	for i in 3:
		var n := load("res://scripts/hangover.gd").food(g, i, .6) as Node3D
		n.position = Vector3(8.95, 5.4 - i * .72, -6.98)
		Kit.paper(g, Kit.rrect([1.1, .8, 1.2][i], .14, .05), "fff0d0", Vector3([10.1, 9.95, 10.15][i], 5.4 - i * .72, -7.01))
	Kit.bake(g)
	return {m = m}

## Shopping Cart Derby: the sky over the shop at the bottom of the hill.
static func hill(W: Node3D, cam: Camera3D, z: float) -> Array:
	var h := Places.line(cam, z, 0)
	var q := Sets.back(W, cam, ["2a1a6a", "ff8a6a", 5.0], h)
	var b: Node3D = q[0]
	var m: Sets.Mover = q[1]
	Sets.stars(m, Rect2(-12, h + 2.8, 24, 2.2), .03, 18)
	Sets.moon(b, Vector3(-7.4, h + 3.2, .04), .8)
	Sets.blocks(b, -13, 13, h - .4, .5, 1.5, "6a2a78", "ffc56a", .1, 13)
	# the shop, lit up like a ship
	var n := Kit.grp(b, 0, h - .2, .3)
	Kit.paper(n, Sets.slab(-5.3, -1, 5.3, 1.9), Kit.INK)
	Kit.paper(n, Sets.slab(-5.2, -1, 5.2, 1.8), "f03a22", Vector3(0, 0, .01))
	Kit.paper(n, Sets.slab(-4.9, -1, 4.9, .56), "ffe9a8", Vector3(0, 0, .02))
	for i in 9: Kit.paper(n, Sets.slab(-.04, -1, .04, .56), "f03a22", Vector3(-4.4 + i * 1.1, 0, .03))
	for i in 14: Kit.paper(n, Kit.poly([[-.36, 0], [.36, 0], [.4, -.34], [0, -.46], [-.4, -.34]]), "fff0d0" if i % 2 else "0fa39a", Vector3(-4.75 + i * .7308, 1.12, .04))
	Kit.paper(n, Kit.poly([[-1.9, 1.7], [1.9, 1.7], [2.3, 3.0], [-2.3, 3.0]]), Kit.INK, Vector3(0, 0, .05))
	Kit.paper(n, Kit.poly([[-1.78, 1.78], [1.78, 1.78], [2.15, 2.9], [-2.15, 2.9]]), "ffb81c", Vector3(0, 0, .06))
	Sets.icon(n, "martini", "f03a22", Vector3(-1.1, 2.35, .07), .42, "fff0d0")
	Sets.icon(n, "star", "f03a22", Vector3(0, 2.35, .07), .4, "fff0d0")
	Sets.icon(n, "martini", "f03a22", Vector3(1.1, 2.35, .07), .42, "fff0d0")
	Kit.bake(b, [m])
	return q
