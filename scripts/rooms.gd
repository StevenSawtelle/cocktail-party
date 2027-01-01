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
		for i in 6: if .5 + i * .5 < f[2]: Kit.paper(n, Sets.slab(-w, .3 + i * .5, w, .34 + i * .5), f[4], Vector3(0, 0, .015))
		Kit.paper(n, Kit.poly([[-w * .7, f[2]], [w * .7, f[2]], [w * .5, f[2] + .62], [-w * .5, f[2] + .62]]), Kit.INK, Vector3(0, 0, .02))
		Kit.paper(n, Kit.poly([[-w * .64, f[2] - .02], [w * .64, f[2] - .02], [w * .45, f[2] + .55], [-w * .45, f[2] + .55]]), "fff0d0", Vector3(0, 0, .03))
		Sets.icon(n, f[5], f[4], Vector3(0, f[2] + .25, .04), .26, f[3])
		for d in [-1, 1]: Places.pane(n, d * w * .55, 1.35, .62, .7, "ffe08a", "fff0d0", .03)
		Kit.paper(n, Sets.slab(-.42, -1, .42, .92), Kit.INK, Vector3(0, 0, .03))
		for d in [-1, 1]: Kit.paper(n, Places.arch(.17, .5), "e8a45c", Vector3(d * .19, .12, .04))
		# the porch roof
		Kit.paper(n, Kit.poly([[-w - .3, .98], [w + .3, .98], [w + .1, 1.26], [-w - .1, 1.26]]), "7a2f1a", Vector3(0, 0, .05))
		for d in [-1, 1]: Kit.paper(n, Sets.slab(d * (w + .1) - .05, -1, d * (w + .1) + .05, .98), "7a2f1a", Vector3(0, 0, .05))
	# the bell tower at the end of the street. It rings when they may draw
	var t := Kit.grp(b, 0, h, .3)
	Kit.paper(t, Kit.poly([[-1.5, -3], [1.5, -3], [1.3, 3.3], [-1.3, 3.3]]), Kit.INK)
	Kit.paper(t, Kit.poly([[-1.42, -3], [1.42, -3], [1.22, 3.24], [-1.22, 3.24]]), "fff0d0", Vector3(0, 0, .01))
	Kit.paper(t, Kit.poly([[.7, -3], [1.42, -3], [1.22, 3.24], [.62, 3.24]]), "e2bf92", Vector3(0, 0, .015))
	Kit.paper(t, Places.arch(.5, 1.0), "7a2f1a", Vector3(0, -.1, .02))
	Kit.paper(t, Places.arch(.92, 2.0), Kit.INK, Vector3(0, 1.0, .02))
	Kit.paper(t, Places.arch(.84, 1.92), "3a1530", Vector3(0, 1.04, .03))
	Kit.paper(t, Sets.slab(-1.06, .86, 1.06, 1.06), "f03a22", Vector3(0, 0, .035))
	Kit.bake(b, [m])
	var bell := Kit.grp(b, 0, h + 2.62, .36)
	Kit.paper(bell, Kit.bez(-.16, 0, [[.16, 0], [.42, -.12, .36, -.62, .6, -.94], [-.6, -.94], [-.36, -.62, -.42, -.12, -.16, 0]]), Kit.INK, Vector3.ZERO, {s = 1.0})
	Kit.paper(bell, Kit.ell(.16, .16, 20), Kit.INK, Vector3(0, -.98, 0))
	Kit.paper(bell, Kit.ell(.11, .11, 20), "f03a22", Vector3(0, -1.0, .003))
	Kit.paper(bell, Kit.bez(-.12, -.05, [[.12, -.05], [.34, -.16, .29, -.6, .5, -.88], [-.5, -.88], [-.29, -.6, -.34, -.16, -.12, -.05]]), "ffb81c", Vector3(0, 0, .006))
	Kit.paper(bell, Kit.poly([[-.42, -.76], [.42, -.76], [.5, -.88], [-.5, -.88]]), "d98a2c", Vector3(0, 0, .009))
	# barrels and a cactus to stand behind, if you are nervous
	Sets.barrel_up(g, Vector3(-3.4, 0, -5.0), .8)
	Sets.barrel_up(g, Vector3(3.4, 0, -5.0), .8)
	Sets.cactus(g, Vector3(-11.9, 0, 3.6), .85)
	Sets.cactus(g, Vector3(11.9, 0, 3.9), .75)
	Kit.bake(g)
	return {bell = bell, m = m}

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
	# the counter: a wooden front in panels, a brass rail along its foot, and a thick polished top
	Kit.add(g, Kit.extrude(Kit.rrect(13.6, 2.7, .5), 1.1), Kit.flat("7a2f1a"), Vector3(0, .55, 1.6), 1.0, {line = .0036, rx = -PI / 2})
	for i in 7:
		var x := -5.52 + i * 1.84
		Kit.paper(g, Kit.rrect(1.6, .84, .06), "4a1a14", Vector3(x, .6, 2.962))
		Kit.paper(g, Kit.rrect(1.44, .68, .04), "a8442a", Vector3(x, .6, 2.968))
		Kit.paper(g, Kit.poly([[-.34, 0], [0, .24], [.34, 0], [0, -.24]]), "ffb81c", Vector3(x, .6, 2.974))
	# the top and its brass edge are one thing, so there is one line round both
	Kit.one(Kit.add(g, Kit.extrude(Kit.rrect(14.4, 3.3, .7), .3), Kit.flat("c25a24"), Vector3(0, 1.22, 1.6), 1.0, {line = .0036, rx = -PI / 2}), 9, 17.8)
	Kit.one(Kit.add(g, Kit.extrude(Kit.rrect(14.5, 3.4, .75), .08), Kit.flat("ffc53d"), Vector3(0, 1.16, 1.6), 1.0, {line = .0036, rx = -PI / 2}), 9, 17.8)
	Places.lay(g, Kit.rrect(13.9, 2.8, .55), "e07a34", 0, 1.376, 1.6)
	# the grain, in long soft strokes
	for q in [[-5.0, .72, 2.6], [-4.2, 2.5, 3.2], [4.6, .8, 3.0], [5.2, 2.4, 2.2], [-5.6, 1.7, 1.4], [5.9, 1.6, 1.2]]: Places.lay(g, Kit.rrect(q[2], .09, .045), "c9642a", q[0], 1.382, q[1])
	# a bar towel along the middle, and the cork mat comes with the glass
	Places.lay(g, Kit.rrect(4.3, 2.3, .1), "2a1024", 0, 1.384, 1.62)
	Places.lay(g, Kit.rrect(4.14, 2.16, .06), "0fa39a", 0, 1.39, 1.62)
	for d in [-1, 1]: for k in 2: Places.lay(g, Kit.rrect(.1, 2.16, .02), "fff0d0", d * (1.8 + k * .17), 1.396, 1.62)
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
	for x in [-10.5, -6.0, 6.0, 10.5]:
		Kit.paper(g, Places.arch(1.25, 5.1), "ffd84a", Vector3(x, .6, -7.1))
		Kit.paper(g, Places.arch(1.12, 4.9), "1a1040", Vector3(x, .7, -7.08))
		Kit.paper(g, Places.arch(1.12, 2.0), "3a1a5e", Vector3(x, .7, -7.07))
		Kit.paper(g, Sets.slab(-.05, .72, .05, 5.56), "ffd84a", Vector3(x, 0, -7.05))
		for y in [2.4, 4.1]: Kit.paper(g, Sets.slab(-1.12, y, 1.12, y + .1), "ffd84a", Vector3(x, 0, -7.05))
	Sets.stars(m, Rect2(-11.3, 2.9, 1.6, 1.9), -7.06, 9)
	Sets.stars(m, Rect2(9.7, 2.9, 1.6, 1.9), -7.06, 9, "ffe9a8", 1.0, 9)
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
	for i in 9: Kit.add(g, Kit.extrude(Kit.bez(-.78, 0, [[.78, 0], [.7, -.62, -.7, -.62, -.78, 0]]), .06), Kit.flat("ffb81c"), Vector3(-6.4 + i * 1.6, .95, 2.4), 1.0, {line = .0026})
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
	# the mirror ball: rows of panes that narrow and squash toward its edges, so it reads as round
	var R_ := 1.25
	var ball_ := Kit.grp(W, 0, 3.55, -6.0)
	Kit.stick(ball_, Vector2(0, R_ - .05), Vector2(0, 7), .03, .03)
	Kit.paper(ball_, Kit.ell(R_ + .07, R_ + .07, 64), Kit.INK)
	Kit.paper(ball_, Kit.ell(R_, R_, 64), "5a6fb8", Vector3(0, 0, .02))
	Kit.paper(ball_, Kit.rrect(.5, .3, .06), Kit.INK, Vector3(0, R_ + .06, .01))
	Kit.paper(ball_, Kit.rrect(.38, .2, .04), "ffb81c", Vector3(0, R_ + .06, .03))
	var ROW := 7
	for r in ROW:
		var a0 := -PI / 2 + PI * (r + .1) / ROW
		var a1 := -PI / 2 + PI * (r + .9) / ROW
		var many: int = maxi(3, roundi(8 * cos((a0 + a1) / 2)))
		for k in many:
			var b0 := -PI / 2 + PI * (k + .08) / many
			var b1 := -PI / 2 + PI * (k + .92) / many
			var p := PackedVector2Array()
			for e in [[a0, b0], [a0, b1], [a1, b1], [a1, b0]]: p.append(Vector2(sin(e[1]) * cos(e[0]), sin(e[0])) * R_ * .985)
			# lit from the upper left
			var lit := (-sin((b0 + b1) / 2) * cos((a0 + a1) / 2) + sin((a0 + a1) / 2)) * .5
			var c: String = "ffffff" if lit > .38 else "dff4f2" if lit > .1 else "a9bdf0" if lit > -.3 else "7f95da"
			if (r * 5 + k * 3) % 11 == 0: c = "ff8ac0" if lit > -.1 else "c85a9a"
			elif (r * 3 + k * 7) % 13 == 0: c = "ffe08a" if lit > -.1 else "d9a84a"
			Kit.paper(ball_, p, c, Vector3(0, 0, .04))
	Kit.paper(ball_, Sets.spark(.52, .1, 4), "ffffff", Vector3(-.62, .66, .06))
	Kit.paper(ball_, Sets.spark(.28, .06, 4), "ffffff", Vector3(-.05, 1.0, .06))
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
