class_name Places
## Where the games happen, second set. Each one is a floor, a sheet painted in layers right at the back, and a few things
## standing between the two, so there is always something near, something further off and something far away.

## How high up the back sheet a spot on the ground shows. Everything painted there is measured from this line.
static func line(cam: Camera3D, z: float, y := 0.0) -> float:
	var p := cam.global_transform.affine_inverse() * Vector3(cam.position.x, y, z)
	var v := cam.get_viewport().get_visible_rect().size
	var half := tan(deg_to_rad(cam.fov / 2))
	return p.y / -p.z / half * 6.75 / maxf(1.0, (v.x / v.y) / (24.0 / 13.5))

static func lay(g: Node3D, p: PackedVector2Array, c, x: float, y: float, z: float, o := {}) -> Node3D:
	return Kit.add(g, Kit.extrude(p, 0), Kit.flat(c), Vector3(x, y, z), 1.0, o.merged({line = 0.0, rx = -PI / 2}, true))

static func arch(w: float, h: float) -> PackedVector2Array: return Kit.bez(-w, 0, [[w, 0], [w, h - w], [w * .98, h * 1.0 + w * .3, -w * .98, h * 1.0 + w * .3, -w, h - w]])

## Triangles of cloth on a string.
static func bunting(b: Node3D, x0: float, x1: float, y: float, dip: float, cols: Array, z: float, n := 12, s := .34) -> void:
	for i in n:
		var u := i / float(n)
		var v := (i + 1.0) / n
		var a := Vector2(lerpf(x0, x1, u), y - sin(u * PI) * dip)
		var c := Vector2(lerpf(x0, x1, v), y - sin(v * PI) * dip)
		Kit.stick(b, a, c, .018, .018, "2a1024", z)
		var m := (a + c) / 2
		Kit.paper(b, Kit.poly([[-s * .55, 0], [s * .55, 0], [0, -s * 1.3]]), cols[i % cols.size()], Vector3(m.x, m.y, z + .01), {rz = (c - a).angle()})

## A lit window with a cross in it.
static func pane(b: Node3D, x: float, y: float, w: float, h: float, lit: String, frame: String, z: float) -> void:
	Kit.paper(b, Sets.slab(-w / 2 - .07, -.07, w / 2 + .07, h + .07), frame, Vector3(x, y, z))
	Kit.paper(b, Sets.slab(-w / 2, 0, w / 2, h), lit, Vector3(x, y, z + .005))
	Kit.paper(b, Sets.slab(-.025, 0, .025, h), frame, Vector3(x, y, z + .01))
	Kit.paper(b, Sets.slab(-w / 2, h * .48, w / 2, h * .48 + .05), frame, Vector3(x, y, z + .01))

## Bouncer: on the pavement outside, with the queue going round the block.
static func door(W: Node3D, cam: Camera3D, dark: bool) -> Node3D:
	var g := Sets.hall(W, 23, 12.6, {floor = "221c42" if dark else "3a3466", alt = "1c1739" if dark else "342e5c", style = "stone", carpet = "120e24" if dark else "241c40", carpet2 = "181330" if dark else "2c2349", trim = "7a1240" if dark else "a8306a", rim = "2a1238", open = 1.2})
	var q := Sets.back(W, cam, ["1a1040", "c2447a", 5.0], line(cam, -7.5))
	var b: Node3D = q[0]
	var m: Sets.Mover = q[1]
	var h := line(cam, -7.5, -.09)
	Sets.stars(m, Rect2(-12, h + 2.2, 24, 1.6), .05, 20)
	Sets.blocks(b, -12.5, 1.5, h - .4, 1.6, 3.1, "5a2068", "ff9a8a", .2, 5)
	Sets.blocks(b, -12.5, 1.0, h - .6, .9, 1.9, "38164e", "ffc56a", .3, 9)
	# the club takes up the other half of the street
	Kit.paper(b, Sets.slab(.6, h - 1, 14, h + 2.7), "8a1f52", Vector3(0, 0, .4))
	Kit.paper(b, Sets.slab(.4, h + 2.7, 14, h + 2.95), "ffb81c", Vector3(0, 0, .42))
	for i in 9: Kit.paper(b, Sets.slab(-.05, h - 1, .05, h + 2.7), "741845", Vector3(1.4 + i * 1.5, 0, .41))
	for i in 2:
		var x := 3.0 + i * 2.5
		Kit.paper(b, Sets.slab(x - .82, h + .42, x + .82, h + 2.12), Kit.INK, Vector3(0, 0, .43))
		Kit.paper(b, Sets.slab(x - .74, h + .5, x + .74, h + 2.04), ["0fa39a", "ff8a1f"][i], Vector3(0, 0, .44))
		Sets.icon(b, ["note", "martini"][i], "fff0d0", Vector3(x, h + 1.28, .46), .62, "f03a22")
	# the way in: a lit doorway under a striped awning
	Kit.paper(b, Sets.slab(8.2, h - 1, 11.0, h + 1.7), Kit.INK, Vector3(0, 0, .43))
	Kit.paper(b, Sets.slab(8.35, h - 1, 10.85, h + 1.6), "ffb347", Vector3(0, 0, .44))
	Kit.paper(b, Sets.slab(9.56, h - 1, 9.64, h + 1.6), "8a3a1a", Vector3(0, 0, .45))
	for d in [-1, 1]: Kit.paper(b, Kit.ell(.36, .36, 24), "ffe08a", Vector3(9.6 + d * .62, h + .95, .45))
	for i in 8: Kit.paper(b, Kit.poly([[-.25, 0], [.25, 0], [.29, -.62], [0, -.76], [-.29, -.62]]), "f03a22" if i % 2 else "fff0d0", Vector3(7.85 + i * .5, h + 2.3, .5))
	Sets.bulbs(m, Vector3(7.5, h + 2.42, .55), Vector3(11.8, h + 2.42, .55), 11, 0, .07)
	Sets.glow(m, Vector3(-1.2, h + 2.0, .45), "star", "ffd84a", .55)
	Sets.glow(m, Vector3(-8.2, h + 1.6, .45), "cactus", "7fe8d8", .5)
	# lamp posts, and everybody still waiting
	for x in [-10.4, -4.6]:
		Kit.stick(b, Vector2(x, h - .4), Vector2(x, h + 1.9), .06, .04, "1c0f34", .5)
		Kit.paper(b, Kit.ell(.9, .8, 28), "ffe08a", Vector3(x, h + 2.0, .49), {a = .22})
		Kit.paper(b, Kit.ell(.2, .2, 18), "ffe9a8", Vector3(x, h + 2.0, .51))
	Sets.crowd(m, -12, 7.6, h - .1, .6, "1c0f34", .5, 3.0, 4)
	if dark: Kit.paper(b, Sets.slab(-24, -16, 24, 16), "0c0820", Vector3(0, 0, .9), {a = .5})
	Kit.bake(b, [m])
	return g

## Keg King: the great hall. Stone, coloured glass, long tables and a lot of subjects.
static func castle(W: Node3D, cam: Camera3D) -> Node3D:
	var g := Sets.hall(W, 21, 13.6, {floor = "b8693c", alt = "ae6036", alt2 = "a65832", style = "stone", trim = "ffb81c", rim = "5a1a2a", carpet = "5a1a34", carpet2 = "671f3c", open = 1.2})
	# a red carpet up to the keg
	for q in [[3.5, "ffb81c", .0], [3.2, "9c1f2c", .006]]: lay(g, Sets.slab(-q[0] / 2, -6.6, q[0] / 2, 6.6), q[1], 0, q[2], 0)
	var h := line(cam, -8.0, -.09)
	var q := Sets.back(W, cam, ["4a1430", "a8482e", 4.2], h - .4)
	var b: Node3D = q[0]
	var m: Sets.Mover = q[1]
	# big blocks of stone
	var r := Sets.rng(3)
	for y in 7: for i in 13:
		if r.randf() < .45: Kit.paper(b, Kit.rrect(1.7, .5, .08), "7a2a34", Vector3((i - 6) * 2.0 + (y % 2) * 1.0, h + .1 + y * .62, .05))
	# tall windows, each with its own picture in glass
	var pics := [["sun", "ffb81c", "c4402a", "ff8a1f"], ["star", "0fa39a", "0b6a78", "ffd84a"], ["martini", "ff8a1f", "8f1030", "fff0d0"], ["cactus", "ffd84a", "0b6a78", "2f9a55"]]
	for i in 4:
		var x: float = [-9.4, -4.0, 4.0, 9.4][i]
		var n := Kit.grp(b, x, h + .75, .1)
		Kit.paper(n, arch(1.22, 3.1), "3a1026", Vector3(0, -.12, 0))
		Kit.paper(n, arch(1.02, 2.9), pics[i][1], Vector3(0, 0, .01))
		Kit.paper(n, Kit.poly([[-1.02, 0], [1.02, 0], [1.02, .7], [0, 1.15], [-1.02, .7]]), pics[i][2], Vector3(0, 0, .02))
		for a in 5: Kit.stick(n, Vector2(0, 1.5), Vector2(0, 1.5) + Vector2.from_angle(a * TAU / 5 + .3) * 1.05, .022, .022, "3a1026", .025)
		Kit.paper(n, Kit.ell(.72, .72, 30), "3a1026", Vector3(0, 1.5, .03))
		Kit.paper(n, Kit.ell(.64, .64, 30), "5a1a4a", Vector3(0, 1.5, .035))
		Sets.icon(n, pics[i][0], pics[i][3], Vector3(0, 1.5, .05), .5)
		for x_ in [-.5, .5]: Kit.paper(n, Sets.slab(-.02, 0, .02, .8), "3a1026", Vector3(x_, 0, .03))
	# columns between them
	for x in [-6.7, 0, 6.7]:
		Kit.paper(b, Sets.slab(-.52, h - 1, .52, 9), "8a3a34", Vector3(x, 0, .2))
		Kit.paper(b, Sets.slab(.16, h - 1, .52, 9), "6a2430", Vector3(x, 0, .21))
		Kit.paper(b, Sets.slab(-.7, h + 3.2, .7, h + 3.45), "ffb81c", Vector3(x, 0, .22))
	# a long table with everybody at it
	Sets.crowd(m, -12, 12, h + .1, .3, "3a0f24", .56, 5.0, 2)
	Kit.paper(b, Sets.slab(-24, h - 1, 24, h + .3), "2a0c1e", Vector3(0, 0, .4))
	Kit.paper(b, Sets.slab(-24, h + .3, 24, h + .42), "c4602a", Vector3(0, 0, .41))
	Kit.bake(b, [m])
	return g

## Musical Stools: somebody's front room, very late, with the whole town in the window.
static func lounge(W: Node3D, cam: Camera3D, z: float) -> void:
	var h := line(cam, -z, -.09)
	var q := Sets.back(W, cam, ["3a1350", "7a2458", 4.0], h)
	var b: Node3D = q[0]
	var m: Sets.Mover = q[1]
	Sets.scatter(b, Rect2(-12, h + .6, 24, 3.6), 22, ["47195e"], func(p): return Vector3(p.x, p.y, .02), false, .6, 21)
	# the window
	Kit.paper(b, Sets.slab(-5.3, h + .5, 5.3, h + 4.6), "ffb81c", Vector3(0, 0, .1))
	Sets.tone(b, Sets.slab(-5.1, h + .7, 5.1, h + 4.5), "20124c", "e0587a", h + .7, h + 3.4, Vector3(0, 0, .11))
	Sets.stars(m, Rect2(-4.8, h + 2.2, 9.6, 1.4), .12, 12)
	Sets.blocks(b, -5.0, 3.6, h + .7, .7, 1.5, "7a2a68", "ffc56a", .13, 3)
	Sets.blocks(b, -5.0, 3.6, h + .7, .3, .8, "43185a", "ff9a8a", .15, 8)
	Kit.paper(b, Sets.slab(-24, h - 14, 24, h + .7), "5a1c50", Vector3(0, 0, .17))
	Kit.paper(b, Sets.slab(-5.5, h + .52, 5.5, h + .76), "ffb81c", Vector3(0, 0, .18))
	for d in [-1, 1]:
		Kit.paper(b, Kit.bez(d * 3.4, h + 4.7, [[d * 3.9, h + 3.2, d * 4.4, h + 2.2, d * 4.6, h + .3], [d * 6.0, h + .3], [d * 6.1, h + 4.7]]), "f0592a", Vector3(0, 0, .2))
		for i in 3: Kit.stick(b, Vector2(d * (4.4 + i * .5), h + 4.6), Vector2(d * (4.95 + i * .34), h + .35), .03, .05, "c43a1c", .21)
	# a lamp in one corner and a shelf of records in the other
	Kit.paper(b, Kit.ell(2.2, 2.2, 40), "ffb347", Vector3(-10.9, h + 2.6, .2), {a = .2})
	Kit.stick(b, Vector2(-10.9, h - .4), Vector2(-10.9, h + 2.2), .05, .05, "2a1024", .22)
	Kit.paper(b, Kit.poly([[-.95, 0], [.95, 0], [.55, 1.1], [-.55, 1.1]]), "ffd35c", Vector3(-10.9, h + 2.1, .23))
	var s := Kit.grp(b, 10.6, h - .2, .22)
	for y in 2:
		Kit.paper(s, Sets.slab(-1.7, y * 1.45 - .1, 1.7, y * 1.45 + .02), "ffb81c", Vector3(0, 0, .02))
		for i in 15: Kit.paper(s, Sets.slab(-.09, 0, .09, 1.05 + (i * 7 % 3) * .06), ["b8402c", "1a7a80", "c9a888", "c46a26", "6a3a88", "3f5fa0"][(i * 5 + y) % 6], Vector3(-1.52 + i * .215, y * 1.45 + .02, .01))
	Kit.bake(b, [m])

## Conga Line: a dance floor on the beach. The moon is out, and so is the whole motel.
static func beach(W: Node3D, cam: Camera3D) -> void:
	var g := Sets.hall(W, 28.6, 17.2, {floor = "7a2f4a", alt = "6e2843", style = "planks", trim = "ffb81c", rim = "4a1a30", carpet = "d98a52", carpet2 = "cf7f48", open = 1.0})
	Sets.scatter(g, Rect2(-19, -9, 4, 18), 9, ["fff0d0"], func(p): return Vector3(p.x, -.06, p.y), true, .5, 5)
	Sets.scatter(g, Rect2(15.5, -9, 4, 18), 9, ["fff0d0"], func(p): return Vector3(p.x, -.06, p.y), true, .5, 8)
	var h := line(cam, -9.6, -.09)
	var q := Sets.back(W, cam, ["24124c", "f0688a", 4.0], h + .9)
	var b: Node3D = q[0]
	var m: Sets.Mover = q[1]
	Sets.stars(m, Rect2(-12, h + 2.4, 24, 1.6), .05, 26)
	Kit.paper(b, Kit.ell(1.25, 1.25, 48), "fff0c0", Vector3(7.6, h + 2.3, .08))
	Sets.rise(b, [[-24, h + 1.2], [-11, h + 1.7], [-8.6, h + 2.0], [-6.6, h + 1.1], [-4.4, h + .9], [24, h + .85]], "8a3a72", .1)
	# the sea, with the moon lying on it
	Sets.rise(b, [[-24, h + .95], [24, h + .95]], "3a2a78", .12)
	for i in 6: Kit.paper(b, Kit.rrect(1.9 - i * .18 + (i % 2) * .5, .07, .03), "ffd9b0", Vector3(7.6 + (i % 3 - 1) * .18, h + .84 - i * .13, .13))
	for k in [[-9.5, .62], [-3.0, .5], [2.6, .66], [11.0, .35], [-6.0, .28]]: Kit.paper(b, Kit.rrect(1.3, .05, .02), "5a48a0", Vector3(k[0], h + k[1], .13))
	for k in [[-1.8, .8, .5], [4.4, .72, .4]]:
		var boat := Kit.grp(m, k[0], h + k[1], .15)
		boat.scale = Vector3.ONE * k[2]
		Kit.paper(boat, Kit.poly([[-1, .25], [1.1, .25], [.7, -.15], [-.7, -.15]]), "fff0d0")
		Kit.paper(boat, Kit.poly([[0, .35], [0, 2.1], [.95, .35]]), "ff8a1f")
		Kit.paper(boat, Kit.poly([[-.1, .35], [-.1, 1.7], [-.7, .35]]), "ffb81c")
		m.add(boat, "sway", .5, .3, k[0])
	Sets.rise(b, [[-24, h + .2], [-6, h + .12], [6, h + .2], [24, h + .1]], "c4704a", .2)
	for x in [[-11.4, 1.0, .5], [-9.3, .74, .2], [10.4, .9, -.5]]: Sets.far_palm(b, x[0], h - .2, x[1] * .72, x[2], "3a1040", .3)
	Kit.bake(b, [m])
	# the band plays under a thatched roof
	var o := Sets.mover(W)
	var k := Kit.grp(W, 0, 0, -9.0)
	for d in [-1, 1]: Kit.add(k, Kit.cyl(.14, .16, 3.4, 12), "wood", Vector3(d * 4.3, 1.7, 0), 1.0, {line = .003})
	Props.cut(k, Kit.bez(-4.6, 0, [[4.6, 0], [4.4, .75], [-4.4, .8]]), "tomato", Vector3(0, 0, 0), 1.2, {inset = .08})
	Kit.bake(k)
	for v in [[-3.0, 1.1, "mustard", 0.0], [-1.6, .85, "orange", 1.6], [1.7, .9, "teal", 3.1], [3.1, 1.15, "mustard", 4.0]]:
		var n := Kit.grp(o, v[0], .8, -8.6)
		n.scale = Vector3.ONE * v[1]
		Props.cut(n, Kit.bez(-.42, 0, [[.42, 0], [.5, .5, .6, .8, .56, 1.25], [-.56, 1.25], [-.6, .8, -.5, .5, -.42, 0]]), v[2], Vector3.ZERO, .4, {inset = .06})
		Kit.paper(n, Kit.rrect(1.2, .2, .1), "fff0d0", Vector3(0, 1.24, .22))
		Kit.bake(n)
		o.add(n, "pulse", .1, 7.0, v[3])
	for d in [-1, 1]:
		Sets.torch(o, W, Vector3(d * 7.2, 0, -9.0), 1.0)
		Sets.torch(o, W, Vector3(d * 13.2, 0, -8.9), 1.0)
		Sets.plant(W, Vector3(d * 17.2, 0, -2.6), 1.9, 1)
		Sets.lanterns(o, Vector3(d * 15.5, 5.6, -8.4), Vector3(d * 5.0, 5.6, -8.4), 6, 1.2, .9)
	Kit.bake(g)

## Cork Pop: under the vineyard. The middle arch looks out over the rows.
static func cellar(W: Node3D, cam: Camera3D) -> void:
	var g := Sets.hall(W, 23.4, 12.6, {floor = "dc9a5c", alt = "d49054", alt2 = "cb864b", style = "stone", trim = "ffb81c", rim = "5a2020", carpet = "431634", carpet2 = "4e1c3c", open = 1.2})
	var h := line(cam, -7.5, -.09)
	var q := Sets.back(W, cam, ["4a1c34", "9a4438", 4.0], h - .3)
	var b: Node3D = q[0]
	var m: Sets.Mover = q[1]
	var r := Sets.rng(6)
	for y in 7: for i in 14:
		if r.randf() < .42: Kit.paper(b, Kit.rrect(1.5, .44, .1), "7a3038", Vector3((i - 6.5) * 1.8 + (y % 2) * .9, h + .1 + y * .56, .03))
	# the middle one is open to the evening
	var n := Kit.grp(b, 0, h - .1, .1)
	Kit.paper(n, arch(3.5, 4.5), "c4705a", Vector3.ZERO)
	Kit.paper(n, arch(3.2, 4.25), "ffb45c", Vector3(0, 0, .01))
	Kit.paper(n, Kit.ell(.85, .85, 40), "fff0c0", Vector3(1.4, 2.25, .02))
	Kit.paper(n, Kit.poly([[-3.2, 0], [3.2, 0], [3.2, 1.9], [2.2, 2.0], [.8, 1.5], [-.8, 1.9], [-2.2, 1.7], [-3.2, 2.1]]), "e07a3e", Vector3(0, 0, .03))
	Kit.paper(n, Kit.poly([[-3.2, 0], [3.2, 0], [3.2, 1.3], [1.0, 1.45], [-1.2, 1.2], [-3.2, 1.4]]), "7a8a3a", Vector3(0, 0, .04))
	for i in 9: Kit.paper(n, Kit.poly([[(i - 4) * .22 - .05, 1.28], [(i - 4) * .22 + .05, 1.28], [(i - 4) * .85 + .2, 0], [(i - 4) * .85 - .2, 0]]), "4f6a34", Vector3(0, 0, .05))
	Kit.trim(n)
	# the other two go on and on, lamp after lamp
	for d in [-1, 1]:
		var t := Kit.grp(b, d * 8.6, h - .1, .1)
		Kit.paper(t, arch(2.9, 4.2), "c4705a", Vector3.ZERO)
		for i in 4:
			var u := 1.0 - i * .22
			Kit.paper(t, arch(2.62 * u, 3.95 * u), ["5a2030", "481a2c", "381428", "2a1024"][i], Vector3(-d * i * .3, 0, .01 + i * .01))
			if i:
				Kit.paper(t, Kit.ell(.42 * u, .42 * u, 20), "ffb347", Vector3(-d * (i - .5) * .3, 3.35 * u + .1, .015 + i * .01), {a = .35})
				Kit.paper(t, Kit.ell(.14 * u, .16 * u, 14), "ffe9a8", Vector3(-d * (i - .5) * .3, 3.35 * u + .1, .017 + i * .01))
		for i in 3: Sets.barrel(t, Vector3(d * (1.75 - i * .1) - d * i * 1.25, .62 - i * .06, .08), .72 - i * .13, ["b85a24", "a04a20", "7a3420"][i], "ffb81c")
		Sets.barrel(t, Vector3(d * 1.1, 1.62, .09), .6, "a04a20", "ffb81c")
	# vines hanging over the front
	for i in 15:
		var x := -11.6 + i * 1.66
		Kit.paper(b, Kit.ell(.52, .3, 14), ["2f7a4a", "3f8f4a"][i % 2], Vector3(x, 6.6 - (i * 5 % 3) * .16, .3), {rz = sin(i * 2.0) * .5})
	Kit.bake(b, [m])
	var o := Sets.mover(W)
	for d in [-1, 1]:
		for v in [[13.6, -4.6, 1.15], [13.9, -1.6, 1.0]]: Sets.barrel_up(W, Vector3(d * v[0], -.08, v[1]), v[2], 1.7)
		Sets.barrel_up(W, Vector3(d * 14.4, -.08, 1.6), 1.1, .9)
		Props.cut(g, Kit.poly([[-.42, 0], [.42, 0], [.2, -.4], [-.2, -.4]]), "brass", Vector3(d * 5.0, 1.9, -7.0), .2, {inset = .04})
		Kit.paper(g, Kit.rrect(.26, .8, .06), "fff0d0", Vector3(d * 5.0, 2.3, -6.88))
		Sets.flame(o, Vector3(d * 5.0, 2.7, -6.85), .55)
	Kit.bake(g)

## Shake It: a hut with no walls, and the island across the water grumbling to itself.
static func lagoon(W: Node3D, cam: Camera3D) -> void:
	var g := Sets.hall(W, 22, 12.4, {floor = "0f8f89", alt = "15827c", style = "weave", trim = "ffd35c", rim = "8a3a1a", carpet = "e2a05a", carpet2 = "d8934c", open = 1.2})
	var h := line(cam, -7.4, -.09)
	var q := Sets.back(W, cam, ["f0703a", "ffd07a", 3.4], h + .9)
	var b: Node3D = q[0]
	var m: Sets.Mover = q[1]
	Kit.paper(b, Kit.ell(1.5, 1.5, 48), "fff0c0", Vector3(-3.4, h + 1.9, .05))
	Sets.cloud(m, Vector3(-8.6, h + 2.7, .07), .6, "ffe0a6", 15, .25)
	Sets.cloud(m, Vector3(10.4, h + 2.2, .07), .5, "ffc88a", 15, .35)
	# the volcano
	Kit.paper(b, Kit.bez(1.2, h + .5, [[3.2, h + 1.0, 4.2, h + 2.6, 4.7, h + 3.0], [6.3, h + 3.0], [6.9, h + 2.4, 8.2, h + 1.0, 10.6, h + .5]]), "c4503a", Vector3(0, 0, .1))
	Kit.paper(b, Kit.bez(6.0, h + .5, [[5.8, h + 1.4, 6.0, h + 2.4, 6.3, h + 3.0], [6.9, h + 2.4, 8.2, h + 1.0, 10.6, h + .5]]), "a83a36", Vector3(0, 0, .11))
	Kit.paper(b, Kit.bez(4.7, h + 3.0, [[6.3, h + 3.0], [6.2, h + 2.5, 5.9, h + 2.6, 5.8, h + 2.0], [5.6, h + 2.6, 5.3, h + 2.3, 5.2, h + 2.65], [4.9, h + 2.6, 4.8, h + 2.8, 4.7, h + 3.0]]), "ffb81c", Vector3(0, 0, .12))
	for i in 5: Sets.puff(m, Vector3(5.5, h + 3.2, .09), .5, "e8a07a", 2.6, .16, i / 5.0)
	for x in [2.6, 3.4, 8.6, 9.5]: Sets.far_palm(b, x, h + .7, .2, .3, "7a2a3a", .13)
	# the lagoon
	Sets.rise(b, [[-24, h + .85], [24, h + .85]], "18a8a2", .15)
	Sets.rise(b, [[-24, h + .3], [-8, h + .22], [4, h + .34], [24, h + .24]], "5cd0c4", .16)
	Sets.rise(b, [[-24, h + .14], [-6, h + .1], [8, h + .18], [24, h + .1]], "f4c27a", .17)
	for k in [[-9.6, .6], [-4.6, .7], [-1.0, .5], [6.0, .62], [11.0, .55]]: Kit.paper(b, Kit.rrect(1.2, .05, .02), "8fe0d4", Vector3(k[0], h + k[1], .165))
	var c := Kit.grp(m, -8.0, h + .75, .17)
	Kit.paper(c, Kit.poly([[-.7, .1], [.8, .1], [.5, -.12], [-.5, -.12]]), "8a3a1a")
	Kit.paper(c, Kit.bez(-.1, .15, [[.2, .8, .2, 1.3, -.05, 1.75], [.8, 1.3, 1.0, .7, .9, .2]]), "f03a22")
	m.add(c, "sway", .7, .25)
	Kit.bake(b, [m])
	var o := Sets.mover(W)
	for d in [-1, 1]:
		Sets.tiki(W, Vector3(d * 8.6, 0, -6.9), .95, 0 if d < 0 else 1)
		for x in [6.0, 11.2]: Sets.torch(o, W, Vector3(d * x, 0, -6.7), .74)
		Sets.plant(W, Vector3(d * 13.2, 0, -.6), 1.7, 1)
	# thatch along the top
	for i in 21: Props.cut(g, Kit.poly([[-.95, 1.6], [.95, 1.6], [.7, .1], [.35, .35], [.05, -.15], [-.3, .3], [-.65, .0]]), "mustard", Vector3((i - 10) * 1.55, 4.7, -6.2 - (i % 2) * .12), .1, {inset = .08})
	Kit.bake(g)

## Mexico: the square, the night of the fiesta.
static func plaza(W: Node3D, cam: Camera3D) -> void:
	var g := Sets.hall(W, 23, 12.6, {floor = "e8713a", alt = "d95f2e", alt2 = "ffb347", style = "star", trim = "fff0d0", rim = "8a2a1a", carpet = "a8402c", carpet2 = "9c3828", open = 1.4})
	var h := line(cam, -7.7, -.09)
	var q := Sets.back(W, cam, ["123a6a", "f08a6a", 5.0], h)
	var b: Node3D = q[0]
	var m: Sets.Mover = q[1]
	Sets.stars(m, Rect2(-12, h + 2.6, 24, 2.0), .05, 26)
	# the church, with a bell in each tower
	for d in [-1, 1]:
		var t := Kit.grp(b, d * 5.9, h, .1)
		Kit.paper(t, Sets.slab(-.85, -2, .85, 3.0), "f4c27a")
		Kit.paper(t, Sets.slab(.35, -2, .85, 3.0), "dc9a5c", Vector3(0, 0, .01))
		Kit.paper(t, Kit.bez(-.95, 3.0, [[.95, 3.0], [.9, 3.7, .3, 3.9, 0, 4.2], [-.3, 3.9, -.9, 3.7, -.95, 3.0]]), "c4402a", Vector3(0, 0, .02))
		Kit.paper(t, arch(.42, 1.1), "5a2a4a", Vector3(0, 1.7, .03))
		var bell := Kit.grp(m, d * 5.9, h + 2.65, .15)
		Kit.paper(bell, Kit.bez(-.3, -.6, [[.3, -.6], [.2, -.4, .2, 0, 0, 0], [-.2, 0, -.2, -.4, -.3, -.6]]), "ffb81c")
		m.add(bell, "swing", .3, 2.2, d)
	# painted houses all the way round
	var cols := [["1a9aa0", "137a84"], ["f0587a", "cc4068"], ["ffb81c", "e0962a"], ["3f9a5a", "2f7c4a"]]
	for i in 8:
		var x := [-13.0, -10.6, -8.2, 6.9, 9.3, 11.7, -3.4, 3.4][i] as float
		var w := 2.4
		var hi: float = [1.9, 2.4, 1.7, 1.8, 2.3, 1.9, 1.4, 1.4][i]
		var c: Array = cols[i % 4]
		var n := Kit.grp(b, x, h - .1, .2 + i * .002)
		if i > 5: w = 4.0
		Kit.paper(n, Sets.slab(-w / 2, -2, w / 2, hi), c[0])
		Kit.paper(n, Sets.slab(-w / 2 - .08, hi, w / 2 + .08, hi + .16), "fff0d0", Vector3(0, 0, .02))
		Kit.paper(n, Sets.slab(-w / 2, -2, w / 2, .34), c[1], Vector3(0, 0, .01))
		for k in 2 if i < 6 else 3:
			var u: float = (k - (.5 if i < 6 else 1.0)) * (1.1 if i < 6 else 1.3)
			Kit.paper(n, arch(.34, 1.0), "fff0d0", Vector3(u, .02, .02))
			Kit.paper(n, arch(.26, .9), ["ffd98a", "7a2a3a"][(k + i) % 2], Vector3(u, .02, .03))
			if i < 6: pane(n, u, 1.28, .4, .46, "ffd98a", "fff0d0", .02)
	# cut paper strung across the square
	var flags := ["f03a22", "fff0d0", "1fa862", "ffb81c", "f0587a"]
	for k in [[-12.4, -4.9, 5.7], [4.9, 12.4, 5.7], [-12.4, -5.2, 4.8], [5.2, 12.4, 4.8]]:
		for i in 7:
			var u := (i + .5) / 7
			var p := Vector2(lerpf(k[0], k[1], u), k[2] - sin(u * PI) * .35)
			Kit.paper(b, Kit.poly([[-.4, 0], [.4, 0], [.4, -.5], [.27, -.62], [.13, -.5], [0, -.62], [-.13, -.5], [-.27, -.62], [-.4, -.5]]), flags[(i + int(k[2] * 10)) % 5], Vector3(p.x, p.y, .4))
			Kit.paper(b, Sets.spark(.17, .06), "8f2a3a" if (i + int(k[2] * 10)) % 5 == 1 else "fff0d0", Vector3(p.x, p.y - .26, .41))
		for i in 7: Kit.stick(b, Vector2(lerpf(k[0], k[1], i / 7.0), k[2] - sin(i / 7.0 * PI) * .35), Vector2(lerpf(k[0], k[1], (i + 1) / 7.0), k[2] - sin((i + 1) / 7.0 * PI) * .35), .02, .02, "2a1024", .42)
	Kit.bake(b, [m])
	Kit.bake(g)

## Spoons: the kitchen, where the good parties always end up.
static func cookhouse(W: Node3D, cam: Camera3D) -> void:
	var g := Sets.hall(W, 23, 12.6, {floor = "f4c070", alt = "eab05c", style = "check", tile = 1.5, trim = "fff0d0", rim = "8a2a1a", carpet = "8a2a2a", carpet2 = "962f2e", open = 1.0})
	var h := line(cam, -7.3, -.09)
	var q := Sets.back(W, cam, ["b8361f", "ec7440", 4.4], h)
	var b: Node3D = q[0]
	var m: Sets.Mover = q[1]
	# tiles halfway up
	Kit.paper(b, Sets.slab(-24, h - 14, 24, h + 1.95), "fff0d0", Vector3(0, 0, .05))
	for x in 28: Kit.paper(b, Sets.slab(-.025, h, .025, h + 1.95), "e8c090", Vector3(-12.2 + x * .9, 0, .06))
	for y in 3: Kit.paper(b, Sets.slab(-24, -.025, 24, .025), "e8c090", Vector3(0, h + .3 + y * .72, .06))
	Kit.paper(b, Sets.slab(-24, h + 1.95, 24, h + 2.12), "0f8f89", Vector3(0, 0, .07))
	# the window over the sink
	var n := Kit.grp(b, 0, h + .7, .1)
	Kit.paper(n, Sets.slab(-3.4, 0, 3.4, 3.4), "8a2a1a")
	Sets.tone(n, Sets.slab(-3.2, .2, 3.2, 3.3), "ff9a4a", "ffe0a0", .3, 2.6, Vector3(0, 0, .01))
	Kit.paper(n, Kit.ell(.6, .6, 32), "fff8e0", Vector3(-1.6, 1.5, .02))
	Kit.paper(n, Kit.poly([[-3.2, .2], [3.2, .2], [3.2, 1.2], [1.8, 1.3], [1.2, .8], [-1.4, .7], [-2.2, 1.1], [-3.2, 1.2]]), "d9603a", Vector3(0, 0, .03))
	Sets.cactus(n, Vector3(1.6, .3, .04), .32, ["2f7a4a", "1f5a3a"])
	Kit.paper(n, Sets.slab(-.05, .2, .05, 3.3), "8a2a1a", Vector3(0, 0, .05))
	Kit.paper(n, Sets.slab(-3.6, -.1, 3.6, .14), "8a2a1a", Vector3(0, 0, .06))
	# worktop, all the way along
	Kit.paper(b, Sets.slab(-24, h - 14, 24, h + .5), "0f7f7a", Vector3(0, 0, .2))
	Kit.paper(b, Sets.slab(-24, h + .5, 24, h + .66), "ffb81c", Vector3(0, 0, .21))
	for i in 12: Kit.paper(b, Kit.rrect(.5, .07, .03), "fff0d0", Vector3(-11.6 + i * 2.1, h + .28, .22))
	# a stove with something on, on the left
	var s := Kit.grp(b, -9.6, h - .4, .25)
	Kit.paper(s, Sets.slab(-1.35, -2, 1.35, 1.15), Kit.INK)
	Kit.paper(s, Sets.slab(-1.27, -2, 1.27, 1.07), "f03a22", Vector3(0, 0, .01))
	for i in 4: Kit.paper(s, Kit.ell(.11, .11, 14), "fff0d0", Vector3(-.75 + i * .5, .85, .02))
	Kit.paper(s, Kit.bez(-.7, 1.15, [[.7, 1.15], [.8, 1.9, .5, 2.2, 0, 2.2], [-.5, 2.2, -.8, 1.9, -.7, 1.15]]), "18a8a2", Vector3(.1, 0, .02))
	Kit.paper(s, Kit.arc(.55, .1, .25, PI - .25), Kit.INK, Vector3(.1, 1.95, .015))
	for i in 3: Sets.puff(m, Vector3(-8.7, h + 1.7, .24), .3, "fff0d0", 1.9, .3, i / 3.0)
	# a fridge on the right, round at the shoulders
	var f := Kit.grp(b, 9.7, h - .6, .25)
	Kit.paper(f, Kit.bez(-1.3, -2, [[1.3, -2], [1.3, 3.4], [1.25, 4.1, -1.25, 4.1, -1.3, 3.4]]), Kit.INK)
	Kit.paper(f, Kit.bez(-1.22, -2, [[1.22, -2], [1.22, 3.35], [1.17, 3.98, -1.17, 3.98, -1.22, 3.35]]), "8fe0d4", Vector3(0, 0, .01))
	Kit.paper(f, Sets.slab(-1.22, 2.5, 1.22, 2.57), "3a9a94", Vector3(0, 0, .02))
	for y in [1.4, 2.9]: Kit.paper(f, Kit.rrect(.1, .62, .04), "fff0d0", Vector3(-.92, y, .03))
	Kit.paper(f, Kit.rrect(.4, .46, .04), "ffd84a", Vector3(.3, 1.8, .03), {rz = .1})
	Kit.paper(f, Sets.spark(.22, .09, 8), "f03a22", Vector3(.62, 1.2, .03))
	# pans on hooks
	for d in [-1, 1]:
		Kit.stick(b, Vector2(d * 4.4, h + 3.0), Vector2(d * 7.4, h + 3.0), .04, .04, "8a2a1a", .1)
		for i in 3:
			var p := Kit.grp(m, d * (4.8 + i * 1.05), h + 3.0, .12)
			Kit.paper(p, Sets.slab(-.045, -.75, .045, 0), Kit.INK)
			Kit.paper(p, Kit.ell(.36, .36, 24), ["ffb81c", "3a2030", "ff8a1f"][i], Vector3(0, -.98, .01))
			Kit.paper(p, Kit.ell(.25, .25, 24), ["ffd35c", "4f2c40", "ffb347"][i], Vector3(0, -.98, .02))
			m.add(p, "swing", .05, 1.1, i + d)
	Kit.bake(b, [m])
	Kit.bake(g)

## Tap the Keg: the barn, with the doors open on the last of the sun.
static func barn(W: Node3D, cam: Camera3D) -> void:
	var g := Sets.hall(W, 26, 10.6, {floor = "e0a45a", alt = "d6984e", style = "planks", trim = "8a3a1a", rim = "5a2018", carpet = "8a3f22", carpet2 = "94472a", open = 1.2})
	Sets.scatter(g, Rect2(-12, -4.6, 24, 9), 12, ["f0c274"], func(p): return Vector3(p.x, .0, p.y), true, .7, 9)
	var h := line(cam, -6.5, -.09)
	var q := Sets.back(W, cam, ["6a2418", "a8482a", 6.0], h)
	var b: Node3D = q[0]
	var m: Sets.Mover = q[1]
	for i in 19: Kit.paper(b, Sets.slab(-.035, -16, .035, 16), "7a2c1c", Vector3((i - 9) * 1.35, 0, .02))
	# the open doors and what is outside them
	Kit.paper(b, Sets.slab(-5.3, h - 1, 5.3, h + 6.2), "3f1418", Vector3(0, 0, .05))
	Sets.tone(b, Sets.slab(-5.0, h - 1, 5.0, h + 5.95), "f0703a", "ffd98a", h + .8, h + 5.0, Vector3(0, 0, .06))
	Kit.paper(b, Kit.ell(1.7, 1.7, 48), "fff0c0", Vector3(-1.5, h + 2.6, .07))
	Kit.paper(b, Kit.poly([[-5, h - 1], [5, h - 1], [5, h + 2.0], [3.4, h + 2.1], [2.6, h + 1.5], [-1.8, h + 1.4], [-3.2, h + 1.8], [-5, h + 1.9]]), "e0783e", Vector3(0, 0, .08))
	Kit.paper(b, Kit.poly([[-5, h - 1], [5, h - 1], [5, h + 1.1], [-5, h + 1.25]]), "f0b04a", Vector3(0, 0, .09))
	for i in 11:
		var row := Kit.poly([[(i - 5) * .55 - .03, h + 1.15], [(i - 5) * .55 + .03, h + 1.15], [(i - 5) * 1.1 + .1, h - 1], [(i - 5) * 1.1 - .1, h - 1]])
		for bit in Geometry2D.intersect_polygons(row, Sets.slab(-5, h - 1, 5, h + 2)): Kit.paper(b, bit, "dc963a", Vector3(0, 0, .1))
	# a windpump on the rise
	for d in [-1, 1]: Kit.stick(b, Vector2(3.3, h + 3.3), Vector2(3.3 + d * .5, h + 1.0), .03, .05, "7a2a2a", .11)
	for k in 3: Kit.stick(b, Vector2(3.3 - .12 - k * .12, h + 2.8 - k * .6), Vector2(3.3 + .12 + k * .12, h + 2.8 - k * .6), .025, .025, "7a2a2a", .11)
	var v := Kit.grp(m, 3.3, h + 3.4, .12)
	for i in 8: Kit.paper(v, Kit.poly([[-.04, .1], [.04, .1], [.15, .72], [-.15, .72]]), "8f2a2a", Vector3.ZERO, {rz = i * TAU / 8})
	Kit.paper(v, Kit.ell(.1, .1, 12), "ffb81c", Vector3(0, 0, .01))
	m.add(v, "spin", 0, .7)
	for i in 7: Kit.paper(b, Sets.slab(-.07, 0, .07, .62), "8a3a22", Vector3((i - 3) * 1.55, h + .3, .13))
	for y in [.42, .7]: Kit.paper(b, Sets.slab(-5, y, 5, y + .08), "8a3a22", Vector3(0, h, .13))
	# the doors themselves, swung back against the wall
	for d in [-1, 1]:
		var n := Kit.grp(b, d * 7.5, h - .5, .2)
		Kit.paper(n, Sets.slab(-1.95, 0, 1.95, 6.3), "3f1418")
		Kit.paper(n, Sets.slab(-1.85, .1, 1.85, 6.2), "c43a22", Vector3(0, 0, .01))
		for i in 4: Kit.paper(n, Sets.slab(-.03, .1, .03, 6.2), "a82e1e", Vector3((i - 1.5) * .92, 0, .02))
		for y in [.1, 3.0, 5.9]: Kit.paper(n, Sets.slab(-1.85, y, 1.85, y + .3), "fff0d0", Vector3(0, 0, .03))
		for y in [.4, 3.3]: for e in [-1, 1]: Kit.stick(n, Vector2(-1.75 * e, y), Vector2(1.75 * e, y + 2.6), .14, .14, "fff0d0", .03)
	Kit.paper(b, Sets.slab(-24, h + 5.95, 24, h + 6.5), "5a1c18", Vector3(0, 0, .3))
	Kit.bake(b, [m])
	# bales, and lamps on long cords
	for v_ in [[-12.6, -6.2, 0.0], [12.6, -6.2, 0.0], [-13.2, -6.4, 1.5], [13.4, -6.4, 1.5]]:
		var n := Kit.grp(W, v_[0], v_[2], v_[1])
		Kit.add(n, Kit.extrude(Kit.rrect(3.3, 1.5, .2), 1.2), Kit.paint("ffc85a", "d9963a"), Vector3(0, .75, 0), 1.0, {line = .003})
		for x in [-.8, .8]: Kit.paper(n, Sets.slab(-.05, 0, .05, 1.5), "c4402a", Vector3(x, 0, .61))
		for i in 9: Kit.paper(n, Kit.rrect(.5, .05, .02), "e0a03e", Vector3(-1.3 + (i * 7 % 9) * .32, .25 + (i * 4 % 5) * .25, .605))
		Kit.bake(n)
	var o := Sets.mover(W)
	for x in [-3.9, 3.9]: Sets.pendant(o, Vector3(x, 11.4, -4.6), 3.6, "tomato", .9)
	Kit.bake(g)

## Rage Cage: the court behind the motel, lit for the big match.
static func yard(W: Node3D, cam: Camera3D) -> void:
	var g := Kit.grp(W)
	var m := Sets.mover(W)
	lay(g, Sets.slab(-60, -40, 60, 12.2), "3a2160", 0, -3.0, 0)
	# a court, painted on, with the light falling in the middle of it
	for q in [[15.4, 9.0, "ff8fb4"], [15.1, 8.75, "472a72"], [11.9, 6.9, "50307e"], [8.8, 5.1, "5a388a"]]: lay(g, Kit.ell(q[0], q[1], 64), q[2], 0, -2.99 + (15.4 - q[0]) * .002, 1.0)
	for d in [-1, 1]:
		lay(g, Sets.slab(-.09, -9, .09, 9), "ff8fb4", d * 17.6, -2.98, 1)
		for i in 3: lay(g, Sets.spark(.5, .2, 4), "5a388a", d * 16.4, -2.98, -4 + i * 5)
	var h := line(cam, -11.0, -3.0)
	var q := Sets.back(W, cam, ["1e1048", "e8587a", 4.6], h + .6)
	var b: Node3D = q[0]
	var s: Sets.Mover = q[1]
	Sets.stars(s, Rect2(-12, h + 3.0, 24, 2.0), .05, 24)
	Kit.paper(b, Kit.ell(.95, .95, 40), "ffe9a8", Vector3(9.4, h + 3.4, .08))
	Sets.rise(b, [[-24, h + 2.4], [-11, h + 2.5], [-10.2, h + 1.8], [-7.6, h + 1.7], [-6.8, h + 1.1], [6.6, h + 1.1], [7.6, h + 2.0], [11, h + 2.1], [24, h + 2.4]], "8a2f6a", .1)
	# the back of the motel, half the lights on
	var n := Kit.grp(b, 0, h, .2)
	Kit.paper(n, Sets.slab(-7.6, -1, 7.6, 2.7), "4a1a5c")
	Kit.paper(n, Kit.bez(-8.2, 2.9, [[-3, 2.55, 3, 2.55, 8.0, 3.1], [8.0, 2.75], [3, 2.25, -3, 2.25, -8.2, 2.55]]), "2c1248", Vector3(0, 0, .02))
	for i in 9: pane(n, -6.4 + i * 1.6, 1.62, .66, .6, "ffc56a" if i % 3 != 1 else "6a2a72", "2c1248", .01)
	Sets.glow(s, Vector3(-10.4, h + 3.4, .3), "cactus", "8fe04a", .5)
	for x in [-9.0, 11.6]: Sets.far_palm(b, x, h - .2, .8, .3, "2c1248", .25)
	Kit.bake(b, [s])
	# the crowd, the fence they are pressed up against, and two big lamps over it all
	Sets.crowd(m, -17, 17, -1.3, -11.6, "2a0f3c", 1.0, 6.0, 4)
	var net := Kit.grp(g, 0, -3, -11.0)
	for i in 42:
		var x: float = (i - 20.5) * .95
		for d in [-1, 1]: Kit.stick(net, Vector2(x - d * 1.6, 0), Vector2(x + d * 1.6, 3.2), .025, .025, "a08ab4")
	for x in [-15.6, -9.4, -3.1, 3.1, 9.4, 15.6]: Kit.add(net, Kit.cyl(.13, .13, 3.8, 12), "brass", Vector3(x, 1.7, .1), 1.0, {line = .003})
	Kit.stick(net, Vector2(-20, 3.2), Vector2(20, 3.2), .08, .08, "ffa92e", .1)
	for d in [-1, 1]:
		Sets.bulbs(m, Vector3(d * 17, 4.6, -10.8), Vector3(0, 4.6, -10.8), 16, 1.0, .18)
		# crates and an old keg in the corners
		Sets.barrel_up(W, Vector3(d * 14.6, -3, -7.4), 1.3, 1.6)
		for v in [[12.2, -8.2, 0.0], [12.4, -8.3, 1.3]]:
			Kit.add(g, Kit.extrude(Kit.rrect(1.8, 1.3, .08), 1.2), Kit.paint("d98a3a", "a85a28"), Vector3(d * v[0], -2.35 + v[2], v[1]), 1.0, {line = .003})
			Kit.paper(g, Kit.rrect(1.5, .1, .03), "8a4420", Vector3(d * v[0], -2.35 + v[2], v[1] + .62))
	Kit.bake(g)

# ---------- small things ----------
## A fan of thick, pointed leaves.
static func agave(par: Node, pos: Vector3, s: float, c, c2) -> void:
	var n := Kit.grp(par, pos.x, pos.y, pos.z)
	n.scale = Vector3.ONE * s
	for i in 9:
		var k: int = [0, 8, 1, 7, 2, 6, 3, 5, 4][i]
		var a := (k - 4) * -.33
		var l := 1.5 - absf(k - 4) * .08
		Kit.paper(n, Kit.bez(-.1, 0, [[-.26, l * .4, -.14, l * .8, 0, l], [.14, l * .8, .26, l * .4, .1, 0]]), c if i % 2 == 0 else c2, Vector3(0, 0, i * .002), {rz = a})

## A table under a striped parasol, seen from above.
static func parasol(g: Node3D, pos: Vector3, c: String, r := 1.5) -> void:
	lay(g, Kit.ell(r * 1.05, r * 1.05, 28), "c4602a", pos.x + .5, pos.y - .06, pos.z + .5)
	Kit.add(g, Kit.cyl(.07, .07, 2.2, 10), Kit.flat("fff0d0"), pos + Vector3(0, 1.1, 0), 1.0, {line = .0024})
	for i in 8:
		var a := i * TAU / 8
		var b := (i + 1) * TAU / 8
		var p := PackedVector2Array([Vector2.ZERO, Vector2.from_angle(a) * r, Vector2.from_angle((a + b) / 2) * r * 1.03, Vector2.from_angle(b) * r])
		Kit.add(g, Kit.extrude(p, .12), Kit.flat(c if i % 2 else "fff0d0"), pos + Vector3(0, 2.2, 0), 1.0, {line = .003, rx = -PI / 2})
	Kit.add(g, Kit.ball(), Kit.flat("ffb81c"), pos + Vector3(0, 2.32, 0), .14, {line = .002})

## A long box of flowers.
static func bed(g: Node3D, pos: Vector3, k := 0) -> void:
	Kit.add(g, Kit.extrude(Kit.rrect(.8, 1.9, .16), .3), Kit.flat("8a3a1a"), pos + Vector3(0, .15, 0), 1.0, {line = .003, rx = -PI / 2})
	for i in 5:
		lay(g, Kit.ell(.3, .3, 14), ["2f9a55", "1f7a44"][i % 2], pos.x + (i % 2 - .5) * .24, pos.y + .31 + i * .002, pos.z + (i - 2) * .34)
		lay(g, Kit.star(5, .15, .09), ["ffd84a", "ff8fb4", "fff0d0"][(i + k) % 3], pos.x + (i % 2 - .5) * .24, pos.y + .33, pos.z + (i - 2) * .34)

## A car from straight above.
static func top_car(g: Node3D, x: float, z: float, c: String, turn := 0.0) -> void:
	var n := Kit.grp(g, x, 0, z)
	n.rotation.y = turn
	lay(n, Kit.rrect(2.3, 4.5, .6), "8a3f22", .18, .0, .22)
	lay(n, Kit.rrect(2.16, 4.4, .55), Kit.INK, 0, .01, 0)
	lay(n, Kit.rrect(1.96, 4.2, .48), c, 0, .02, 0)
	lay(n, Kit.rrect(1.62, 2.2, .3), Kit.INK, 0, .03, .3)
	lay(n, Kit.rrect(1.42, 1.1, .2), "fff0d0", 0, .04, .35)
	for d in [-1, 1]: lay(n, Kit.ell(.2, .16, 12), "ffe08a", d * .66, .04, -1.95)

## A palm from straight above.
static func top_palm(g: Node3D, x: float, z: float, s := 1.0) -> void:
	lay(g, Sets.spark(2.0 * s, .7 * s, 9), "8f4a2a", x + .7, .0, z + .7)
	for i in 9:
		var a := i * TAU / 9
		lay(g, Kit.bez(0, -.12 * s, [[.8 * s, -.55 * s, 1.6 * s, -.3 * s, 2.1 * s, 0], [1.6 * s, .3 * s, .8 * s, .55 * s, 0, .12 * s]]), ["2f8f4e", "257a42"][i % 2], x, .1 + i * .004, z, {rz = a})
	lay(g, Kit.ell(.3 * s, .3 * s, 14), "8a3a1a", x, .16, z)

# ---------- the platform games ----------
## Bar Fight: the roof of the motel, with the town and the whole valley behind it.
static func sundown(W: Node3D) -> void:
	var b := Kit.grp(W, 0, 0, -11)
	Sets.tone(b, Sets.slab(-50, -25, 50, 40), "c23c34", "ffb45a", 1.0, 11.5)
	for q in [[7.4, "f08048", .30], [6.1, "f59850", .42], [4.9, "ffc85a", 1.0]]: Kit.paper(b, Kit.ell(q[0], q[0], 64), q[1], Vector3(0, 4.6, .02 + q[2] * .02), {a = q[2]})
	var m := Sets.mover(W)
	Sets.cloud(m, Vector3(-11, 9.4, -10.9), 1.3, "f7a65a", 20, .35)
	Sets.cloud(m, Vector3(5, 10.6, -10.9), 1.0, "f58f50", 20, .5)
	Sets.cloud(m, Vector3(12, 7.4, -10.9), .9, "f9b56a", 20, .28)
	# three lots of hills, each one closer and darker
	Kit.paper(b, Kit.poly([[-50, -25], [-50, 4.6], [-14.6, 4.8], [-13.2, 3.4], [-9.4, 3.2], [-8, 1.6], [7.2, 1.6], [8.6, 3.4], [12.4, 3.6], [14, 5.0], [50, 5.0], [50, -25]]), "e2703a", Vector3(0, 0, .1))
	Kit.paper(b, Kit.poly([[-50, -25], [-50, 2.4], [-15, 2.2], [-10, 1.0], [-3, .4], [5, .7], [11, 1.8], [17, 2.4], [50, 2.6], [50, -25]]), "c9532f", Vector3(0, 0, .14))
	Sets.blocks(b, -16.5, 17, -1.4, .7, 2.1, "a83e2e", "ffd07a", .18, 11)
	Kit.paper(b, Kit.poly([[-50, -25], [-50, -1.0], [50, -1.2], [50, -25]]), "8f2f2c", Vector3(0, 0, .22))
	Sets.car(m, Vector3(-6, -1.6, -10.7), .8, "5a1a2c", 20, 2.2)
	Sets.car(m, Vector3(9, -2.3, -10.65), 1.0, "4a1226", 20, -1.7)
	# the motel's own court, down below: a pool, and people round it
	Kit.paper(b, Kit.poly([[-50, -25], [-50, -3.2], [50, -3.3], [50, -25]]), "a8442f", Vector3(0, 0, .4))
	for d in [-1, 1]:
		Kit.paper(b, Kit.ell(3.8, .8, 40), "fff0d0", Vector3(d * 12.4, -4.6, .42))
		Kit.paper(b, Kit.ell(3.5, .64, 40), "18a8a2", Vector3(d * 12.4, -4.62, .43))
		if d < 0: Dress.palm(b, Vector3(-17.4, -4.2, .5), 1.7, .6, "5a162c")
		Dress.palm(b, Vector3(d * 9.8, -4.4, .45), 1.0, .3 * d, "72232c")
	Sets.road_sign(m, Vector3(-12.6, 4.4, -9.4), .88, "martini", "teal")
	# the water tower, with its hoops and ladder
	for x in [-1.0, 0, 1.0]: Kit.stick(b, Vector2(12.6 + x * 1.5, -5), Vector2(12.6 + x * .9, 3.6), .1, .1, "5a162c", .6)
	for y in [-.6, 1.6]: Kit.paper(b, Sets.slab(-1.3, y, 1.3, y + .12), "5a162c", Vector3(12.6, 0, .6))
	Kit.paper(b, Kit.poly([[-1.7, 3.6], [1.7, 3.6], [1.7, 6.4], [-1.7, 6.4]]), "8a2a2c", Vector3(12.6, 0, .62))
	Kit.paper(b, Kit.poly([[.7, 3.6], [1.7, 3.6], [1.7, 6.4], [.7, 6.4]]), "6b1f2a", Vector3(12.6, 0, .63))
	Kit.paper(b, Kit.bez(-2.0, 6.4, [[2.0, 6.4], [1.2, 7.3, .4, 7.8, 0, 7.9], [-.4, 7.8, -1.2, 7.3, -2.0, 6.4]]), "5a162c", Vector3(12.6, 0, .64))
	for y in [4.2, 5.6]: Kit.paper(b, Sets.slab(-1.7, y, 1.7, y + .1), "5a162c", Vector3(12.6, 0, .64))
	Sets.icon(b, "sun", "f7a65a", Vector3(12.4, 4.95, .66), .6)
	Kit.bake(b)

## Bar Fight 2: the same roof, moved to the big city, a long way past midnight.
static func uptown(W: Node3D) -> void:
	var b := Kit.grp(W, 0, 0, -11)
	Sets.tone(b, Sets.slab(-50, -25, 50, 40), "160f3e", "a83a78", 0, 11.0)
	var m := Sets.mover(W)
	Sets.stars(m, Rect2(-17, 7.0, 34, 5.5), -10.95, 34, "ffe9a8", 1.2)
	Kit.paper(b, Kit.ell(4.3, 4.3, 60), "7a3a86", Vector3(1.0, 6.6, .02), {a = .5})
	Kit.paper(b, Kit.ell(3.3, 3.3, 60), "f7dfa8", Vector3(1.0, 6.6, .04))
	for q in [[-1.1, .8, .55], [.8, 1.4, .3], [.6, -.9, .7], [-1.2, -1.2, .26]]: Kit.paper(b, Kit.ell(q[2], q[2] * .92, 24), "e8c98a", Vector3(1.0 + q[0], 6.6 + q[1], .05))
	# searchlights, slowly crossing
	for q in [[-9.5, .32, 0.0], [10.5, -.3, 2.0]]:
		var l := Kit.grp(m, q[0], -3, -10.92)
		Kit.paper(l, Kit.poly([[-.2, 0], [.2, 0], [1.7, 19], [-1.7, 19]]), "ff9ac0", Vector3.ZERO, {a = .13})
		m.add(l, "swing", q[1], .35, q[2])
	Sets.blocks(b, -18, 18, -2, 4.4, 7.8, "5f2a78", "d8709a", .1, 21)
	Sets.blocks(b, -18.4, 18, -3, 2.8, 5.6, "3f1c62", "b8687a", .2, 14)
	# the train goes over on its own bridge
	Kit.paper(b, Sets.slab(-40, .1, 40, .34), "241048", Vector3(0, 0, .3))
	for i in 13: Kit.paper(b, Sets.slab(-.13, -8, .13, .1), "241048", Vector3((i - 6) * 3.0, 0, .3))
	var t := Kit.grp(m, -8, .34, -10.66)
	for k in 4:
		Kit.paper(t, Kit.rrect(3.5, 1.05, .16), "8f2f5a", Vector3(k * 3.66, .56, 0))
		for i in 4: Kit.paper(t, Kit.rrect(.6, .42, .06), "ffd07a", Vector3(k * 3.66 + (i - 1.5) * .82, .66, .01))
	m.add(t, "drift", 30, 3.2)
	Sets.blocks(b, -18, -7.4, -4, 2.2, 4.0, "220f42", "ffc56a", .5, 33)
	Sets.blocks(b, 8.0, 18, -4, 2.2, 4.2, "220f42", "ffc56a", .5, 38)
	Kit.paper(b, Kit.poly([[-50, -25], [-50, -2.6], [50, -2.6], [50, -25]]), "180b34", Vector3(0, 0, .55))
	# a big lit glass on one roof, and a star on another
	for q in [[-12.9, 3.4, "martini", "7fe8d8", 1.25, 2.0], [13.2, 3.6, "star", "ffb84a", 1.3, 0.0]]:
		for d in [-.6, .6]: Kit.stick(b, Vector2(q[0] + d, -1), Vector2(q[0] + d, q[1]), .07, .07, "180b34", .56)
		Kit.paper(b, Kit.ell(1.75, 1.75, 40), "180b34", Vector3(q[0], q[1] + 1.2, .57))
		Kit.paper(b, Kit.ell(1.56, 1.56, 40), "4a1a5a", Vector3(q[0], q[1] + 1.2, .58))
		Sets.icon(b, q[2], q[3], Vector3(q[0], q[1] + 1.2, .6), q[4])
	Kit.bake(b)

## On the Rocks: the top of the world, where somebody has opened a bar made of ice.
static func icebox(W: Node3D) -> void:
	var b := Kit.grp(W, 0, 0, -8)
	Sets.tone(b, Sets.slab(-50, -25, 50, 40), "10194e", "2f9aa8", 1.0, 12.0)
	var m := Sets.mover(W)
	# northern lights, in curtains that breathe
	for q in [[10.6, "2a7a86", .75, 0.0], [9.4, "3fae8a", .55, 1.4], [8.4, "8a5ab8", .32, 2.6]]:
		var l := Kit.grp(m, 0, 0, -7.95 + q[3] * .01)
		var y: float = q[0]
		Kit.paper(l, Kit.bez(-26, y, [[-17, y + 2.4, -10, y - 1.8, -3, y + .3], [4, y + 2.4, 11, y - 2.0, 26, y + 1.2], [26, y - .5], [11, y - 4.2, 4, y + .3, -3, y - 1.7], [-10, y - 4.0, -17, y + .5, -26, y - 1.6]]), q[1], Vector3.ZERO, {a = q[2]})
		m.add(l, "bob", .3, .5, q[3])
	Sets.stars(m, Rect2(-18, 9.0, 36, 5.5), -7.9, 34, "d8f4f4", 1.3)
	Sets.moon(b, Vector3(11.4, 11.2, .1), 1.3, "e8f8f0")
	# mountains of ice, with the light on one side only
	for q in [[-15.0, 6.6, 5.4], [-7.6, 5.0, 4.8], [.6, 6.0, 5.6], [8.8, 5.4, 4.6], [16.2, 7.0, 5.6]]:
		Kit.paper(b, Kit.poly([[q[0] - q[2], -3], [q[0] - .5, q[1]], [q[0] + .3, q[1] - .3], [q[0] + q[2], -3]]), "2a7f98", Vector3(0, 0, .14))
		Kit.paper(b, Kit.poly([[q[0] - .5, q[1]], [q[0] + .3, q[1] - .3], [q[0] + q[2], -3], [q[0] + .8, -3], [q[0] + .1, q[1] - 2.6]]), "1c5f80", Vector3(0, 0, .15))
		Kit.paper(b, Kit.poly([[q[0] - 1.6, q[1] - 1.5], [q[0] - .5, q[1]], [q[0] + .3, q[1] - .3], [q[0] + 1.2, q[1] - 1.6], [q[0] + .4, q[1] - 1.1], [q[0] - .3, q[1] - 1.9], [q[0] - .9, q[1] - 1.2]]), "9fdce0", Vector3(0, 0, .16))
	Kit.paper(b, Kit.poly([[-50, -25], [-50, 1.0], [-14, 1.3], [-6, .5], [3, .9], [10, .4], [18, 1.1], [50, 1.0], [50, -25]]), "17567a", Vector3(0, 0, .2))
	# the bar itself, with its lamps on
	var n := Kit.grp(b, -12.8, .6, .3)
	Kit.paper(n, Kit.bez(-2.3, 0, [[-2.3, 3.1, 2.3, 3.1, 2.3, 0]]), "7cc4d4")
	Kit.paper(n, Kit.bez(.7, 2.12, [[1.9, 1.7, 2.3, .8, 2.3, 0], [1.2, 0], [1.3, .9, 1.1, 1.6, .7, 2.12]]), "4f9ab8", Vector3(0, 0, .01))
	for y in 3: for i in 5: Kit.paper(n, Kit.rrect(.7, .04, .015), "5aa8c0", Vector3((i - 2) * .84 + (y % 2) * .3, .5 + y * .55, .015), {a = 1.0 if absf(i - 2) + y * .7 < 2.4 else 0.0})
	Kit.paper(n, arch(.52, 1.0), "173a62", Vector3(0, 0, .02))
	Kit.paper(n, arch(.42, .9), "ffc56a", Vector3(0, 0, .03))
	Sets.icon(n, "martini", "f03a22", Vector3(0, 2.75, .03), .5)
	# floes, and the regulars
	for q in [[-5.6, -.5, 2.2], [6.0, -.3, 2.6], [13.6, .1, 2.2]]:
		var f := Kit.grp(m, q[0], q[1], -7.6)
		Kit.paper(f, Kit.poly([[-q[2], 0], [q[2], .1], [q[2] * .7, -.7], [-q[2] * .8, -.6]]), "3f93ae")
		Kit.paper(f, Kit.poly([[-q[2], 0], [q[2], .1], [q[2] * .8, .34], [-q[2] * .7, .3]]), "a8e0e6", Vector3(0, 0, .01))
		for i in 2 if q[0] > 0 else 1:
			var p := Kit.grp(f, (i - .5) * 1.4, 1.25, .02)
			p.scale = Vector3.ONE * (.9 - i * .2)
			Kit.paper(p, Kit.bez(-.7, -1, [[.7, -1], [1.0, .1, .7, 1.3, 0, 1.3], [-.7, 1.3, -1.0, .1, -.7, -1]]), "0f2048")
			Kit.paper(p, Kit.bez(-.42, -.95, [[.42, -.95], [.62, .0, .4, .7, 0, .62], [-.4, .7, -.62, .0, -.42, -.95]]), "d4eeee", Vector3(0, 0, .01))
			for d in [-1, 1]:
				Kit.paper(p, Kit.ell(.09, .1, 12), "fff0d0", Vector3(d * .24, .86, .02))
				Kit.paper(p, Kit.ell(.05, .05, 10), Kit.INK, Vector3(d * .24, .86, .03))
			Kit.paper(p, Kit.poly([[-.14, .72], [.14, .72], [0, .46]]), "ff9a2a", Vector3(0, 0, .03))
			Kit.paper(p, Kit.rrect(1.1, .22, .08), ["f03a22", "ffb81c"][i], Vector3(0, .34, .025))
		Kit.bake(f)
		m.add(f, "bob", .12, .8, q[0])
	for k in 2:
		var f := Kit.grp(m, 0, 14, -7.4 + k * .02)
		var r := Sets.rng(20 + k)
		for i in 18:
			var x := r.randf_range(-17, 17)
			var y := r.randf_range(0, 16)
			var z := r.randf_range(.05, .1)
			for u in 2: Kit.paper(f, Kit.ell(z, z, 8), "e4f8f8", Vector3(x, y - u * 16 + 2, 0))
		Kit.bake(f)
		m.add(f, "fall", 16.0, .9 + k * .5, k * 7.0)
	Kit.bake(b)

## Top Shelf: three different walls. The back bar, then the wine, then the still.
static func climb(W: Node3D, k: int, high: float) -> void:
	var bg := Kit.grp(W, 0, 0, -3)
	var c: Array = [["0b5560", "0f6470", "083f4a", "17747e"], ["571a3c", "68254a", "3a0f28", "7d2f55"], ["93321a", "a43d1e", "702413", "b85426"]][k]
	Kit.paper(bg, Kit.poly([[-40, -20], [40, -20], [40, 90], [-40, 90]]), c[0], Vector3(0, 0, -1))
	var m := Sets.mover(W)
	var r := Sets.rng(30 + k)
	for i in int(high / 7.0) + 3:
		var y := -2.0 + i * 7.0
		if i % 2:
			_view(bg, m, k, y, c, i)
			continue
		match k:
			0:
				# an alcove lit from above, full of bottles as big as houses
				Kit.paper(bg, Kit.rrect(20.8, 6.6, .5), c[2], Vector3(0, y + 3.2, -.98))
				for d in [-1, 0, 1]: Kit.paper(bg, Kit.poly([[-.6, 6.3], [.6, 6.3], [2.6, .2], [-2.6, .2]]), c[3], Vector3(d * 6.6, y, -.975), {a = .3})
				var tint := ["1d7f86", "8a5a38", "2f7a5a", "7f3a4c", "3a6a94"]
				for j in 6:
					var b := Kit.grp(bg, -8.6 + j * 3.45, y + .3, -.95)
					b.scale = Vector3.ONE * (1.5 + .2 * ((j + i) % 2))
					var col := Kit.col(tint[(j * 2 + i) % 5]).lerp(Kit.col(c[2]), .42)
					Kit.paper(b, Props.shape((i * 3 + j * 7) % 10), col)
					Kit.paper(b, Kit.poly([[-.36, .4], [.36, .38], [.36, 1.1], [-.36, 1.12]]), Kit.col("d9b98a").lerp(Kit.col(c[2]), .55), Vector3(0, 0, .02))
					Sets.icon(b, ["star", "sun", "cactus", "martini"][(j + i) % 4], col, Vector3(0, .75, .03), .24, col.to_html(false))
				Kit.paper(bg, Kit.rrect(20.8, .3, .1), c[0], Vector3(0, y + .1, -.9))
			1:
				# a rack, corner to corner, with the ends of the bottles looking out
				Kit.paper(bg, Kit.rrect(20.8, 6.6, .3), c[2], Vector3(0, y + 3.2, -.98))
				for u in 9: for v in 3:
					var p := Vector2((u - 4) * 2.2, y + 1.1 + v * 2.1)
					if r.randf() < .82:
						var col: String = ["7a2a4c", "4f5a3c", "8a4a3c"][r.randi() % 3]
						Kit.paper(bg, Kit.ell(.66, .66, 26), col, Vector3(p.x, p.y, -.95))
						Kit.paper(bg, Kit.ell(.42, .42, 22), c[0], Vector3(p.x, p.y, -.94))
						Kit.paper(bg, Kit.arc(.55, .07, 1.7, 2.9), "a8607a", Vector3(p.x, p.y, -.93))
				for u in range(-7, 8): for d in [-1, 1]: Kit.stick(bg, Vector2(clampf((u - 1.5 * d) * 2.2 + 1.1, -10.4, 10.4), y), Vector2(clampf((u + 1.5 * d) * 2.2 + 1.1, -10.4, 10.4), y + 6.4), .1, .1, c[1], -.9)
			2:
				# brick, and copper that goes somewhere
				for u in 10: for v in 8: if r.randf() < .4: Kit.paper(bg, Kit.rrect(1.7, .56, .1), c[1] if r.randf() < .7 else c[2], Vector3((u - 4.5) * 2.2 + (v % 2) * 1.1, y + .6 + v * .84, -.97))
				for d in [-1, 1]:
					Kit.paper(bg, Kit.bez(-1.9, 0, [[1.9, 0], [2.6, 1.4, 2.6, 3.4, .9, 4.6], [.6, 7.2], [-.6, 7.2], [-.9, 4.6], [-2.6, 3.4, -2.6, 1.4, -1.9, 0]]), "b0522a", Vector3(d * 5.4, y - .2, -.94))
					Kit.paper(bg, Kit.bez(.7, .1, [[1.9, 0], [2.6, 1.4, 2.6, 3.4, .9, 4.6], [.6, 7.2], [.2, 7.2], [.3, 4.6], [1.5, 3.4, 1.6, 1.4, .7, .1]]), "8a3a1e", Vector3(d * 5.4, y - .2, -.93))
					for v in [.5, 3.7]: Kit.paper(bg, Kit.rrect(4.1 if v < 1 else 3.3, .16, .06), "d98a4a", Vector3(d * 5.4, y + v, -.92))
					Kit.paper(bg, Kit.ell(.62, .62, 26), c[2], Vector3(d * 5.4, y + 2.2, -.91))
					Kit.paper(bg, Kit.ell(.5, .5, 26), "d9b07a", Vector3(d * 5.4, y + 2.2, -.9))
					var h := Kit.grp(m, d * 5.4, y + 2.2, -3.88)
					Kit.paper(h, Kit.poly([[-.05, -.08], [.05, -.08], [.02, .4], [-.02, .4]]), "8f2a1a")
					m.add(h, "swing", .8, 1.4 + d * .3, i)
	for d in [-1, 1]:
		Kit.add(bg, Kit.extrude(Kit.poly([[-.7, -20], [.7, -20], [.7, 90], [-.7, 90]]), .8), Kit.flat("8a3a1a"), Vector3(d * 11.2, 0, 2), 1.0, {line = .003})
		Kit.paper(bg, Kit.poly([[-.3, -20], [-.1, -20], [-.1, 90], [-.3, 90]]), "c4602a", Vector3(d * 11.2, 0, 2.45))
		for i in 12: Props.cut(bg, Sets.spark(.55, .4, 8), "mustard", Vector3(d * 11.2, 2 + i * 6.4, 2.55), .1, {inset = .05})
	Kit.bake(bg)

## Two tall windows, looking out at something different on every wall.
static func _view(bg: Node3D, m: Sets.Mover, k: int, y: float, c: Array, i: int) -> void:
	var sky_: Array = [["241350", "8a3a6a"], ["2a1548", "a8486a"], ["5a1f4a", "e8804a"]][k]
	for d in [-1, 1]:
		var n := Kit.grp(bg, d * 5.2, y + .3, -.93)
		Kit.paper(n, arch(3.0, 5.5), c[2], Vector3(0, -.3, 0))
		Kit.paper(n, arch(2.62, 5.1), Kit.col(c[3]), Vector3(0, -.1, .005))
		Kit.paper(n, arch(2.46, 4.95), sky_[0], Vector3(0, 0, .01))
		Kit.paper(n, Kit.poly([[-2.46, 0], [2.46, 0], [2.46, 1.9], [-2.46, 1.9]]), Kit.col(sky_[0]).lerp(Kit.col(sky_[1]), .55), Vector3(0, 0, .012))
		Kit.paper(n, Kit.poly([[-2.46, 0], [2.46, 0], [2.46, 1.35], [-2.46, 1.35]]), Kit.col(sky_[1]).lerp(Kit.col(sky_[0]), .25), Vector3(0, 0, .014))
		if (i / 2 + (d + 1) / 2) % 2: Sets.moon(n, Vector3(-.6, 3.4, .016), .75, "d8b48a")
		else: Kit.paper(n, Kit.ell(.5, .5, 28), "d8b48a", Vector3(.9, 3.3, .016))
		if d > 0: Sets.blocks(n, -2.4, 1.6, 0, .5, 1.5, Kit.col(sky_[0]).darkened(.1).to_html(false), "c88a5a", .02, i + 3, 0.0)
		else: Kit.paper(n, Kit.poly([[-2.46, 0], [2.46, 0], [2.46, 1.2], [1.5, 1.3], [1.1, 1.9], [-.5, 1.9], [-.9, 1.0], [-2.46, .9]]), Kit.col(sky_[0]).darkened(.1), Vector3(0, 0, .02))
		Kit.paper(n, Sets.slab(-.08, 0, .08, 5.2), c[2], Vector3(0, 0, .03))
		Kit.paper(n, Sets.slab(-2.46, 2.3, 2.46, 2.42), c[2], Vector3(0, 0, .03))
		Kit.trim(n)
		Sets.stars(m, Rect2(d * 5.2 - 2.0, y + 2.9, 4.0, 1.8), -3.9, 7, "c8a890", .9, 5 + i * 2 + d)

## Tray Chic: the motel's garden party, seen from under the waiter's tray. On the same sheet as the desert.
static func garden_party(b: Node3D) -> void:
	var m := Sets.mover(b)
	Sets.blocks(b, 5.6, 12.6, -1.7, .5, 1.5, "4a1650", "ffb06a", .38, 6)
	# the motel, two floors, most of the lights on
	var n := Kit.grp(b, -5.8, -1.9, .42)
	Kit.paper(n, Sets.slab(-6.6, -1, 5.4, 2.7), "8f2f5c")
	Kit.paper(n, Sets.slab(-6.6, -1, 5.4, 1.1), "742450", Vector3(0, 0, .01))
	Kit.paper(n, Kit.bez(-7.4, 3.0, [[-3, 2.6, 3, 2.6, 6.2, 3.3], [6.2, 2.9], [3, 2.3, -3, 2.3, -7.4, 2.6]]), "32103c", Vector3(0, 0, .03))
	for f in 2: for i in 6: pane(n, -5.7 + i * 2.0, .12 + f * 1.4, .8, .66, "ffc56a" if (i * 2 + f) % 3 else "5a1a50", "32103c", .02)
	Kit.paper(n, Sets.slab(-6.9, 1.12, 5.7, 1.26), "32103c", Vector3(0, 0, .04))
	# lawn, pool, and everybody on it
	Kit.paper(b, Kit.poly([[-24, -16], [-24, -2.3], [-8, -2.5], [6, -2.3], [24, -2.5], [24, -16]]), "2f1240", Vector3(0, 0, .5))
	Kit.paper(b, Kit.ell(5.6, .8, 48), "ff8fb4", Vector3(6.8, -3.9, .51))
	Kit.paper(b, Kit.ell(5.35, .68, 48), "1a7f96", Vector3(6.8, -3.92, .52))
	for q in [[5.0, -3.8], [8.2, -4.05], [9.6, -3.75]]: Kit.paper(b, Kit.rrect(1.1, .05, .02), "5cc4cc", Vector3(q[0], q[1], .53))
	Sets.crowd(m, -12, 12, -2.7, .54, "200a30", .5, 3.0, 9)
	for q in [[-9.8, -4.6, 1.0], [-6.2, -5.4, 1.2], [10.6, -5.6, 1.2]]:
		var t := Kit.grp(b, q[0], q[1], .6)
		t.scale = Vector3.ONE * q[2]
		Kit.paper(t, Kit.poly([[-1.0, 0], [1.0, 0], [1.25, -1.5], [-1.25, -1.5]]), "d9b8a8")
		Kit.paper(t, Kit.ell(1.02, .2, 30), "fff0d0", Vector3(0, 0, .01))
		Sets.flame(m, Vector3(q[0], q[1] + .1 * q[2], .62), .3 * q[2])
	Sets.far_palm(b, -11.6, -3.0, .95, .5, "260c34", .58)
	Sets.far_palm(b, 11.7, -3.2, 1.05, -.5, "260c34", .58)
	Sets.bulbs(m, Vector3(-12.4, 3.0, .7), Vector3(-4.0, 3.6, .7), 12, .9, .1)
	Sets.bulbs(m, Vector3(4.0, 3.6, .7), Vector3(12.4, 3.0, .7), 12, .9, .1)
	Kit.bake(b, [m] + b.get_children().filter(func(q): return q is Sets.Mover))

## Bad Batch: rows of agave under the green moon, and the still they all end up in.
static func still(b: Node3D) -> void:
	var m := Sets.mover(b)
	var n := Kit.grp(b, 8.0, .9, .45)
	Kit.paper(n, Sets.slab(-3.0, -1, 2.6, 1.5), "0f4a50")
	Kit.paper(n, Kit.poly([[-3.3, 1.5], [2.9, 1.5], [2.3, 2.2], [-2.7, 2.2]]), "0a3540", Vector3(0, 0, .01))
	Kit.paper(n, Sets.slab(1.2, 2.0, 1.8, 4.0), "0a3540", Vector3(0, 0, .01))
	for i in 4: Kit.paper(n, arch(.36, .95), "ffd07a", Vector3(-2.2 + i * 1.3, .05, .02))
	for i in 3: Sets.puff(m, Vector3(9.5, 5.0, .4), .4, "7ac4a0", 2.2, .14, i / 3.0)
	for row in 3:
		var y := .1 - row * .75
		Kit.paper(b, Kit.poly([[-24, -16], [-24, y + .35], [24, y + .35], [24, -16]]), ["0d4450", "0b3b48", "093240"][row], Vector3(0, 0, .5 + row * .04))
		for i in 13:
			var x: float = (i - 6) * (1.7 + row * .35) + (row % 2) * .8
			agave(b, Vector3(x, y + .1, .51 + row * .04), .5 + row * .16, ["1f7a68", "268a70", "2f9a78"][row], ["17645c", "1c7262", "237f68"][row])
	Kit.bake(b, [m] + b.get_children().filter(func(q): return q is Sets.Mover))

## Last Call: the motel at closing time, sign still lit.
static func last_light(root: Node, cam: Vector3) -> void:
	Sets._sky(root, cam, "24104a", "b03a72")
	var s := Dress.sheet(root, cam, -56)
	Sets.stars(Sets.mover(s), Rect2(-11, 4.0, 22, 4), .05, 26)
	Kit.paper(s, Kit.ell(1.15, 1.15, 48), "ffe9a8", Vector3(4.6, 5.0, 0))
	for q in [[-.35, .3, .24], [.4, -.2, .3], [.1, .55, .13]]: Kit.paper(s, Kit.ell(q[2], q[2], 20), "f0cd86", Vector3(4.6 + q[0], 5.0 + q[1], .02))
	var b := Dress.sheet(root, cam, -48)
	Kit.paper(b, Kit.poly([[-30, -4], [-30, 3.9], [-10.4, 3.9], [-9.6, 3.0], [-7, 2.9], [-6, 2.0], [6.4, 2.0], [7.6, 3.1], [9.6, 3.2], [10.4, 4.2], [30, 4.2], [30, -4]]), "6a2060")
	var g := Dress.sheet(root, cam, -36)
	var m := Sets.mover(g)
	# the motel in an L, doors and lit windows, with a walkway along the top floor
	Kit.paper(g, Sets.slab(-4.6, -4, 30, 3.5), "8f2f5c")
	Kit.paper(g, Sets.slab(-4.6, -4, 30, 2.05), "74244e", Vector3(0, 0, .01))
	Kit.paper(g, Kit.poly([[-5.3, 3.5], [30, 3.5], [30, 3.9], [-5.3, 3.85]]), "32103c", Vector3(0, 0, .03))
	for f in 2: for i in 7:
		var x := -3.6 + i * 2.35
		Kit.paper(g, Sets.slab(-.33, 0, .33, 1.08), "32103c" if (i + f) % 3 else "0f8f89", Vector3(x, .8 + f * 1.42, .02))
		pane(g, x + 1.12, 1.12 + f * 1.42, .74, .56, "ffc56a" if (i * 2 + f) % 3 else "4f1a4a", "32103c", .02)
	Kit.paper(g, Sets.slab(-4.9, 1.98, 30, 2.14), "32103c", Vector3(0, 0, .04))
	for i in 40: Kit.paper(g, Sets.slab(-.025, 2.1, .025, 2.6), "32103c", Vector3(-4.8 + i * .5, 0, .04))
	Kit.paper(g, Sets.slab(-4.9, 2.56, 30, 2.64), "32103c", Vector3(0, 0, .05))
	# the sign, up on the roof
	var n_ := Kit.grp(g, -2.9, 3.7, .1)
	n_.scale = Vector3.ONE * .62
	for d in [-.8, .8]: Kit.stick(n_, Vector2(d, -.2), Vector2(d, 1.0), .08, .08, "260c34")
	Kit.paper(n_, Kit.bez(-2.0, .7, [[2.0, .5], [2.3, 1.4, 2.1, 2.8, 1.6, 3.4], [.5, 3.7, -.9, 3.7, -1.8, 3.2], [-2.3, 2.6, -2.3, 1.4, -2.0, .7]]), "260c34", Vector3(0, 0, .02))
	Kit.paper(n_, Kit.bez(-1.82, .86, [[1.82, .68], [2.08, 1.5, 1.9, 2.6, 1.45, 3.22], [.4, 3.5, -.8, 3.5, -1.62, 3.06], [-2.08, 2.5, -2.08, 1.5, -1.82, .86]]), "0f8f89", Vector3(0, 0, .03))
	Sets.icon(n_, "martini", "fff0d0", Vector3(0, 2.1, .05), 1.0)
	Kit.paper(g, Kit.poly([[-32, -6], [-32, .95], [32, .9], [32, -6]]), "32103c", Vector3(0, 0, .3))
	# two cars left outside, and the palms
	for q in [[-1.6, "c4402a", 1.0], [8.4, "0f8f89", -1.0]]:
		var c := Kit.grp(g, q[0], .55, .4)
		c.scale = Vector3(q[2], 1, 1) * .82
		Kit.paper(c, Kit.bez(-1.9, .2, [[-2.0, .85], [-1.3, .85], [-.9, 1.5, .5, 1.5, .9, .85], [1.9, .8], [2.1, .2]]), q[1])
		Kit.paper(c, Kit.bez(-.75, .87, [[-.5, 1.32, .3, 1.32, .62, .87]]), "f7c98a", Vector3(0, 0, .01))
		for x in [-1.15, 1.2]: Kit.paper(c, Kit.ell(.36, .36, 20), "1c0a28", Vector3(x, .2, .02))
	var n := Dress.sheet(root, cam, -26)
	for q in [[-11.3, 1.15, .5], [11.4, 1.25, -.5]]: Dress.palm(n, Vector3(q[0], -.4, 0), q[1], q[2], "260c34")

## The Usual: the diner at breakfast time, everything polished, the cook at work behind the hatch.
static func diner_back(root: Node, cam: Vector3) -> void:
	Sets.kitchen(root, cam)
	var g := Dress.sheet(root, cam, -11.7)
	var m := Sets.mover(g)
	for d in [-1, 1]:
		# shelves with the crockery on
		for y in [2.75]:
			Kit.paper(g, Kit.rrect(4.3, .16, .05), "ffb81c", Vector3(d * 7.9, y, .02))
			for i in 5:
				var x: float = d * 7.9 + (i - 2) * .8
				match (i + int(y)) % 3:
					0:
						Kit.paper(g, Sets.slab(-.24, .08, .24, .6), ["f03a22", "fff0d0"][i % 2], Vector3(x, y, .02))
						Kit.paper(g, Kit.arc(.17, .07, -PI / 2, PI / 2), ["f03a22", "fff0d0"][i % 2], Vector3(x + .22, y + .34, .01))
					1: for k in 4: Kit.paper(g, Kit.rrect(.62 - k * .02, .1, .04), ["fff0d0", "e8c090"][k % 2], Vector3(x, y + .14 + k * .11, .02))
					2:
						Kit.paper(g, Kit.bez(-.24, .08, [[.24, .08], [.28, .6], [.1, .72], [-.1, .72], [-.28, .6]]), "ffb347", Vector3(x, y, .02))
						Kit.paper(g, Kit.rrect(.26, .14, .04), Kit.INK, Vector3(x, y + .78, .03))
	# a pie under glass on one side, the coffee on the other
	var p := Kit.grp(g, -5.9, 1.0, .2)
	Kit.paper(p, Kit.poly([[-.16, 0], [.16, 0], [.1, .42], [-.1, .42]]), "fff0d0")
	Kit.paper(p, Kit.rrect(1.7, .13, .05), "fff0d0", Vector3(0, .46, .01))
	Kit.paper(p, Kit.bez(-.66, .52, [[.66, .52], [.62, .86, .3, 1.02, 0, 1.02], [-.3, 1.02, -.62, .86, -.66, .52]]), "d98a3a", Vector3(0, 0, .02))
	Kit.paper(p, Kit.bez(-.76, .52, [[.76, .52], [.8, 1.5, -.8, 1.5, -.76, .52]]), "d8f6ff", Vector3(0, 0, .03), {a = .32})
	Kit.paper(p, Kit.ell(.09, .09, 12), "ffb81c", Vector3(0, 1.3, .04))
	var q := Kit.grp(g, 5.9, 1.0, .2)
	Kit.paper(q, Kit.rrect(1.5, 1.7, .16), Kit.INK, Vector3(0, .85, 0))
	Kit.paper(q, Kit.rrect(1.38, 1.58, .12), "f03a22", Vector3(0, .85, .01))
	Kit.paper(q, Sets.slab(-.52, .2, .52, 1.05), "3a1220", Vector3(0, 0, .02))
	Kit.paper(q, Kit.bez(-.32, .22, [[.32, .22], [.42, .55, .3, .72, .2, .82], [-.2, .82], [-.3, .72, -.42, .55, -.32, .22]]), "c4e8e4", Vector3(0, 0, .03))
	Kit.paper(q, Kit.bez(-.32, .22, [[.32, .22], [.37, .4, .35, .5, .33, .54], [-.33, .54], [-.35, .5, -.37, .4, -.32, .22]]), "5a2418", Vector3(0, 0, .04))
	for i in 3: Kit.paper(q, Kit.ell(.07, .07, 10), "fff0d0", Vector3((i - 1) * .3, 1.36, .03))
	for i in 2: Sets.puff(m, Vector3(5.9, 1.9, .25), .22, "fff0d0", 1.3, .25, i * .5)
	Kit.bake(g, [m])

## Flip Cup: the games hall, machines going back as far as you can see.
static func arcade(W: Node3D) -> void:
	var b := Kit.grp(W, 0, 0, -8)
	Sets.tone(b, Sets.slab(-50, -25, 50, 40), "2a1450", "9a3a78", 1.0, 12.0)
	var m := Sets.mover(W)
	# the back rows, small and dim
	for row in 2:
		var s := .62 + row * .24
		for i in 11:
			var x: float = (i - 5) * (2.1 + row * 1.1)
			if row and absf(x) < 6.6: continue
			var c := Kit.grp(b, x, -1.4 - row * 1.0, .04 + row * .03)
			c.scale = Vector3.ONE * s
			Kit.paper(c, Kit.poly([[-1.4, -6], [1.4, -6], [1.4, 6.0], [1.1, 6.8], [-1.1, 6.8], [-1.4, 6.0]]), ["5f2a72", "6d2f7c"][row])
			Kit.paper(c, Sets.slab(-1.15, 5.4, 1.15, 6.4), ["a8486a", "c4603a", "2a8a92"][i % 3], Vector3(0, 0, .005))
			Kit.paper(c, Sets.slab(-1.1, 2.6, 1.1, 4.9), ["3f8a96", "8a4a8a", "b07a3a"][i % 3], Vector3(0, 0, .005))
	# the near ones down each wall, somebody at every one
	for d in [-1, 1]: for i in 2:
		var c := Kit.grp(b, d * (9.6 + i * 4.5), -1.4, .2 + i * .02)
		Kit.paper(c, Kit.poly([[-1.95, -8], [1.95, -8], [1.95, 7.4], [1.5, 8.5], [-1.5, 8.5], [-1.95, 7.4]]), "241040")
		Kit.paper(c, Kit.poly([[-1.8, -8], [1.8, -8], [1.8, 7.35], [1.4, 8.34], [-1.4, 8.34], [-1.8, 7.35]]), ["a83a62", "2a6a86"][i], Vector3(0, 0, .005))
		Kit.paper(c, Sets.slab(-1.5, 6.7, 1.5, 8.0), ["e8803a", "d9a83a"][i], Vector3(0, 0, .01))
		for k in 5: Kit.paper(c, Kit.ell(.1, .1, 10), "ffe9a8", Vector3((k - 2) * .6, 7.8, .02))
		Kit.paper(c, Sets.slab(-1.45, 3.2, 1.45, 6.2), "241040", Vector3(0, 0, .01))
		Kit.paper(c, Kit.rrect(2.6, 2.7, .3), "3a1a66", Vector3(0, 4.7, .015))
		Kit.paper(c, Sets.slab(-1.8, 1.9, 1.8, 2.7), "4a1a50", Vector3(0, 0, .02))
		for k in 3: Kit.paper(c, Kit.ell(.17, .17, 12), ["f0803a", "e8b83a", "3aa8a0"][k], Vector3((k - 1) * .6, 2.32, .03))
		var g := Kit.grp(m, d * (9.6 + i * 4.5), 3.3, -7.75)
		Sets.icon(g, ["star", "sun", "martini", "note"][(1 + d) + i], ["ff8fb4", "e8b83a", "5cd0c4", "f0803a"][(1 + d) + i], Vector3.ZERO, .75, "3a1a66")
		m.add(g, "bob", .3, 2.0, d + i * 1.4)
	# the big pin table in the middle, lit up like a chapel
	Kit.paper(b, Kit.bez(-6.6, -8, [[6.6, -8], [6.6, 6.4], [6.2, 11.6, -6.2, 11.6, -6.6, 6.4]]), "c4602a", Vector3(0, 0, .3))
	Kit.paper(b, Kit.bez(-6.0, -8, [[6.0, -8], [6.0, 6.4], [5.6, 10.8, -5.6, 10.8, -6.0, 6.4]]), "35174f", Vector3(0, 0, .31))
	var inside := Kit.bez(-5.9, -8, [[5.9, -8], [5.9, 6.4], [5.5, 10.7, -5.5, 10.7, -5.9, 6.4]])
	for i in 9:
		var a := PI / 2 + (i - 4) * .3
		var ray := PackedVector2Array([Vector2(0, -1.6), Vector2(0, -1.6) + Vector2.from_angle(a - .05) * 18, Vector2(0, -1.6) + Vector2.from_angle(a + .05) * 18])
		for q in Geometry2D.intersect_polygons(ray, inside): Kit.paper(b, q, "3f1d5e", Vector3(0, 0, .315))
	for q in [[-2.7, 6.9, 1.15, 0.0, "a8406f"], [2.7, 6.9, 1.15, 2.0, "2a7a86"], [0, 4.2, 1.35, 4.0, "b0702a"]]:
		var n := Kit.grp(m, q[0], q[1], -7.6)
		Kit.paper(n, Kit.ell(q[2], q[2], 36), "6a3a86")
		Kit.paper(n, Kit.ell(q[2] * .78, q[2] * .78, 36), q[4], Vector3(0, 0, .01))
		Kit.paper(n, Kit.star(5, q[2] * .5, q[2] * .22), "f0c890", Vector3(0, 0, .02), {a = .7})
		m.add(n, "pulse", .12, 2.4, q[3])
	for k in 2:
		var l := Kit.grp(m, 0, 0, -7.62)
		for i in 26:
			if i % 2 != k: continue
			var a := PI * (i + .5) / 26
			Kit.paper(l, Kit.ell(.13, .13, 12), "ffc56a", Vector3(cos(a) * 6.3, 6.4 + sin(a) * 3.85, 0))
		Kit.bake(l)
		m.add(l, "blink", 0, 1.3, k)
	Kit.bake(b)

# ---------- more tables ----------
## Pyramid: a rug by the water, with the real ones behind.
static func oasis(W: Node3D, cam: Camera3D) -> void:
	var g := Sets.hall(W, 23, 12.6, {floor = "e8a04a", alt = "de933e", style = "boom", trim = "fff0d0", rim = "8a4a1a", carpet = "c47a3a", carpet2 = "b86e32", open = 1.6})
	var h := line(cam, -7.9, -.09)
	var q := Sets.back(W, cam, ["12345e", "ffa870", 4.6], h)
	var b: Node3D = q[0]
	var m: Sets.Mover = q[1]
	Sets.stars(m, Rect2(-12, h + 2.4, 24, 3), .05, 26)
	Kit.paper(b, Kit.ell(1.0, 1.0, 44), "fff0c0", Vector3(-8.6, h + 2.7, .06))
	for k in [[7.8, 2.6, 2.6], [11.4, 1.7, 1.8], [-6.0, 1.5, 1.7]]:
		Kit.paper(b, Kit.poly([[k[0] - k[2], h - 1], [k[0], h + k[1]], [k[0] + k[2], h - 1]]), "d98348", Vector3(0, 0, .1))
		Kit.paper(b, Kit.poly([[k[0] + k[2] * .3, h - 1], [k[0], h + k[1]], [k[0] + k[2], h - 1]]), "b8643a", Vector3(0, 0, .11))
	Sets.rise(b, [[-24, h + .9], [-11, h + 1.0], [-7, h + .5], [-2, h + .4], [4, h + .3], [9, h + .7], [24, h + .8]], "c87440", .14)
	# camels on their way somewhere
	var c := Kit.grp(m, -8, h + .72, .16)
	for i in 3:
		var n := Kit.grp(c, i * 1.5, 0, 0)
		n.scale = Vector3.ONE * (.46 - i * .03)
		Kit.paper(n, Kit.bez(-1.0, .7, [[-1.0, 1.3, -.6, 1.4, -.35, 1.75], [-.1, 1.4, .1, 1.4, .35, 1.75], [.6, 1.3, .9, 1.3, 1.0, 1.0], [1.4, .9, 1.5, 1.5, 1.45, 1.9], [1.9, 1.95], [1.9, 1.7], [1.7, 1.6], [1.75, .8, 1.3, .5, .9, .6], [-.9, .55]]), "7a3a2a")
		for x in [-.8, -.55, .55, .8]: Kit.paper(n, Sets.slab(-.07, -.35, .07, .7), "7a3a2a", Vector3(x, 0, 0))
	Kit.bake(c)
	m.add(c, "drift", 15, .35)
	Sets.rise(b, [[-24, h + .4], [-9, h + .3], [-3, h + .14], [5, h + .1], [12, h + .3], [24, h + .4]], "b0602f", .2)
	Kit.bake(b, [m])
	# a pool on either side, with reeds
	for d in [-1, 1]:
		lay(g, Kit.ell(3.0, 2.2, 36), "8a4a26", d * 14.8, -.05, -3.4)
		lay(g, Kit.ell(2.75, 1.95, 36), "18a8a2", d * 14.8, -.035, -3.4)
		lay(g, Kit.rrect(1.6, .1, .04), "7fdcd4", d * 14.4, -.02, -3.7)
		agave(W, Vector3(d * 12.9, -.1, -5.0), 1.1, "2f8f5a", "1f6f48")
	Kit.bake(g)

## Pub Golf: over the fence are the motel and the hills, and the course has collected some odd neighbours.
static func fairway(W: Node3D, cam: Camera3D, k: int) -> void:
	var h := line(cam, -7.9, -.09)
	var q := Sets.back(W, cam, ["f0703a", "ffd07a", 2.6], h)
	var b: Node3D = q[0]
	var m: Sets.Mover = q[1]
	Kit.paper(b, Kit.ell(1.3, 1.3, 44), "fff0c0", Vector3([-7.4, 7.6, -3][k], h + 1.0, .05))
	Sets.rise(b, [[-24, h + 1.2], [-11, h + 1.3], [-10, h + .8], [-7, h + .7], [-6, h + .4], [6, h + .4], [7, h + .8], [10, h + .9], [11, h + 1.4], [24, h + 1.4]], "e0743c", .1)
	Sets.blocks(b, -11, -4, h - .2, .4, .9, "c4553a", "ffe08a", .14, 4 + k)
	var n := Kit.grp(b, 1.0, h - .1, .2)
	Kit.paper(n, Sets.slab(-3.6, -1, 3.6, .85), "e2604e")
	Kit.paper(n, Sets.slab(-3.9, .85, 3.9, 1.02), "8f2a3a", Vector3(0, 0, .02))
	for i in 5:
		Kit.paper(n, Sets.slab(-.16, 0, .16, .5), "0f8f89", Vector3(-3.0 + i * 1.4, .1, .01))
		Kit.paper(n, Sets.slab(-.22, 0, .22, .3), "ffe08a", Vector3(-2.35 + i * 1.4, .28, .01))
	for x in [-9.4, 5.8, 11.4]: Sets.far_palm(b, x, h - .2, .3, .3, "a83e34", .25)
	Kit.bake(b, [m])
	# a picket fence, tables in the shade, and a ball far too big for anybody
	var g := Kit.grp(W)
	for i in 41: Kit.paper(g, Kit.poly([[-.17, 0], [.17, 0], [.17, .62], [0, .82], [-.17, .62]]), "fff0d0", Vector3((i - 20) * .74, -.08, -7.5))
	for y in [.2, .46]: Kit.paper(g, Sets.slab(-15.2, y, 15.2, y + .1), "e2bf92", Vector3(0, -.08, -7.52))
	for v in [[-14.2, -4.4, "f03a22"], [14.9, 1.2, "0fa39a"]]: parasol(g, Vector3(v[0], -.08, v[1]), v[2], 1.5)
	for v in [[-13.4, -1.4], [13.6, -1.2]]: agave(W, Vector3(v[0], -.1, v[1]), 1.0, "2f8f5a", "1f6f48")
	for d in [-1, 1]:
		var x: float = d * 13.9
		var z: float = 3.4 if d < 0 else -4.0
		Kit.add(g, Kit.lathe([[0, 0], [.2, 0], [.26, .9], [.6, 1.25], [0, 1.25]], 24), "tomato", Vector3(x, -.08, z), 1.0, {line = .003})
		Kit.add(g, Kit.ball(), Kit.paint("fff6e4", "e2cfb0"), Vector3(x, 2.1, z), 1.0, {line = .003})
		for i in 7: Kit.paper(g, Kit.ell(.09, .09, 10), "d9bf98", Vector3(x + cos(i * TAU / 6) * .42 * (1 if i < 6 else 0), 2.35 + sin(i * TAU / 6) * .42 * (1 if i < 6 else 0), z + .95))
		Sets.cactus(W, Vector3(d * 13.4, -.08, 5.4 if d > 0 else .9), .8)
	Kit.bake(g)

## The Maze: the gardens of a house nobody has ever seen the owner of.
static func garden(W: Node3D, cam: Camera3D, w: float, d: float) -> void:
	var g := Sets.hall(W, w, d, {floor = "f2c078", alt = "eab36a", carpet = "2f7a4a", carpet2 = "37864f", trim = "fff0d0", rim = "1f6a42", open = 1.7})
	var z := -d / 2 - 1.7
	var h := line(cam, z, -.09)
	var q := Sets.back(W, cam, ["d9502e", "ffc070", 3.0], h)
	var b: Node3D = q[0]
	var m: Sets.Mover = q[1]
	Kit.paper(b, Kit.ell(1.5, 1.5, 48), "ffe9a8", Vector3(-8.4, h + 1.7, .04))
	Sets.cloud(m, Vector3(-4, h + 2.2, .06), .5, "ffd08a", 16, .3)
	Sets.cloud(m, Vector3(8, h + 2.0, .06), .45, "f7a65a", 16, .4)
	Sets.rise(b, [[-24, h + 1.3], [-10, h + 1.2], [-6, h + .7], [6, h + .7], [9, h + 1.2], [24, h + 1.4]], "e0743c", .08)
	# the house: two wings, a tower in the middle, a lot of windows
	var n := Kit.grp(b, 0, h, .15)
	Kit.paper(n, Sets.slab(-6.0, -1, 6.0, 1.35), "c94a44")
	for e in [-1, 1]:
		Kit.paper(n, Sets.slab(e * 5.2 - 1.2, -1, e * 5.2 + 1.2, 1.75), "e2604e", Vector3(0, 0, .01))
		Kit.paper(n, Kit.poly([[e * 5.2 - 1.45, 1.75], [e * 5.2 + 1.45, 1.75], [e * 5.2, 2.6]]), "8f2a3a", Vector3(0, 0, .02))
		for i in 2: pane(n, e * 5.2 + (i - .5) * .95, .75, .44, .56, "ffe08a", "8f2a3a", .02)
		for i in 3: pane(n, e * (1.6 + i * .85), .5, .4, .52, "ffe08a" if i != 1 else "a8403e", "8f2a3a", .02)
	Kit.paper(n, Sets.slab(-6.2, 1.3, 6.2, 1.46), "8f2a3a", Vector3(0, 0, .015))
	# clipped trees along the back, one of them by somebody with opinions
	for i in 13:
		var t := Kit.grp(b, (i - 6) * 2.0, h - .15, .3)
		t.scale = Vector3.ONE * .55
		Kit.paper(t, Sets.slab(-.1, 0, .1, 1.0), "3a2018")
		match i % 3:
			0: for v in [[.75, .75], [1.75, .52], [2.45, .33]]: Kit.paper(t, Kit.ell(v[1], v[1], 24), "1f6a44", Vector3(0, v[0], .01))
			1: Kit.paper(t, Kit.poly([[-.75, .3], [.75, .3], [0, 2.7]]), "2a7a4a", Vector3(0, 0, .01))
			2: Sets.icon(t, "martini", "1f6a44", Vector3(0, 1.5, .01), 1.0, "2a7a4a")
	Sets.rise(b, [[-24, h + .16], [24, h + .16]], "26683f", .4)
	Kit.bake(b, [m])
	# roses down both sides, a statue at each corner
	for e in [-1, 1]:
		var x: float = e * (w / 2 + 2.3)
		for i in 5:
			var p := Vector3(x + (i % 2) * .7 * e, -.09, -d / 2 + 2.4 + i * 2.5)
			lay(g, Kit.ell(1.2, 1.0, 24), "236240", p.x + .15, -.08, p.z + .2)
			Kit.add(g, Kit.ball(), Kit.paint("3f9a55", "2a7a44"), p + Vector3(0, .5, 0), Vector3(1.0, .75, .85), {line = .003})
			for k in 5: Kit.paper(g, Kit.ell(.15, .15, 12), ["f03a22", "ff8fb4", "ffb81c"][i % 3], p + Vector3(cos(k * 1.3) * .55, .75 + sin(k * 2.1) * .3, .85))
		var s := Kit.grp(g, x, -.09, -d / 2 - .6)
		Kit.add(s, Kit.lathe([[0, 0], [.75, 0], [.75, .3], [.5, .4], [.5, 1.2], [.7, 1.35], [0, 1.35]], 24), Kit.paint("fff0d0", "dcbf98"), Vector3.ZERO, 1.0, {line = .003})
		Props.martini(s, Vector3(0, 1.35, 0), .75)
	Kit.bake(g)

## Stumble Home: everything outside the four walls, as you see it from above.
static func lot(g: Node3D) -> void:
	lay(g, Kit.rrect(110, 90, 1), "c9743a", 0, -.05, 0)
	Sets.scatter(g, Rect2(-34, -20, 18, 40), 16, ["bd6932"], func(p): return Vector3(p.x, -.045, p.y), true, 1.6, 3)
	Sets.scatter(g, Rect2(17, -20, 18, 40), 16, ["bd6932"], func(p): return Vector3(p.x, -.045, p.y), true, 1.6, 6)
	# the road past the front, on the left
	lay(g, Sets.slab(-4.2, -60, 4.2, 60), "fff0d0", -27, -.04, 0)
	lay(g, Sets.slab(-4.0, -60, 4.0, 60), "4a2a4a", -27, -.035, 0)
	for i in 21: lay(g, Kit.rrect(.24, 2.2, .1), "ffb81c", -27, -.03, (i - 10) * 4.2)
	top_car(g, -25.2, 6.0, "0fa39a")
	top_car(g, -28.8, -7.0, "ffb81c", PI)
	# parking against the wall
	for i in 6: lay(g, Sets.slab(-2.6, -.07, 2.6, .07), "fff0d0", -17.6, -.03, (i - 2.5) * 3.4)
	top_car(g, -17.4, -5.1, "f03a22", PI / 2)
	top_car(g, -17.4, 1.7, "ff8fb4", PI / 2)
	top_car(g, -17.4, 5.1, "4a8bf0", -PI / 2)
	# the pool, on the right
	lay(g, Kit.rrect(9.4, 14.4, 3.2), "fff0d0", 22, -.03, 0)
	lay(g, Kit.rrect(8.4, 13.4, 2.8), "18a8a2", 22, -.02, 0)
	lay(g, Kit.rrect(7.0, 12.0, 2.4), "0f8f89", 22, -.01, 0)
	for q in [[20.4, -3.4], [23.4, -.6], [21.2, 2.6], [24.0, 4.2], [22.6, -5.0]]: lay(g, Kit.rrect(1.5, .12, .05), "7fdcd4", q[0], .0, q[1])
	for q in [[23.8, -3.2, "f03a22"], [20.6, .6, "ffb81c"]]:
		lay(g, Kit.ell(.95, .95, 26), q[2], q[0], .01, q[1])
		lay(g, Kit.ell(.5, .5, 22), "0f8f89", q[0], .02, q[1])
	for q in [[29.2, -6, "ff6f9c"], [29.2, 0, "0fa39a"], [29.2, 6, "f03a22"], [15.6, -9.4, "ffb81c"], [15.6, 9.6, "f03a22"]]: parasol(g, Vector3(q[0], 0, q[1]), q[2], 1.7)
	for q in [[-14.8, -12.0, 1.0], [-21.6, 11.0, 1.1], [16.6, -14.2, 1.1], [27.6, 11.4, 1.2], [27.4, -12.4, 1.0], [-21.4, -11.4, .9], [15.0, 14.6, .9]]: top_palm(g, q[0], q[1], q[2])

## The horses: a striped stand with a roof on, full to the rails, and the desert going on behind it.
static func grandstand(g: Node3D, m: Sets.Mover) -> void:
	Kit.paper(g, Kit.ell(2.0, 2.0, 48), "ffe9a8", Vector3(-9.6, 5.2, -11.8))
	Sets.cloud(m, Vector3(5, 7.4, -11.7), .8, "ffd08a", 20, .3)
	Sets.blocks(g, -14.5, -8, 1.7, .4, 1.3, "a83e34", "ffd07a", -10.7, 5)
	Sets.blocks(g, 8, 14.5, 1.7, .4, 1.3, "a83e34", "ffd07a", -10.7, 8)
	for x in [-13.0, -8.6, 9.0, 13.6]: Sets.far_palm(g, x, 1.2, .62, .4 if x < 0 else -.4, "7a2432", -10.4)
	# three steps of seats, each with its own row of heads
	for i in 3:
		var y := 2.7 - i * .82
		var z := -10.0 + i * .22
		Sets.crowd(m, -6.6, 6.6, y + .1, z, ["2a6a70", "1a5560", "0b4a58"][i], .42, 5.0, 3 + i)
		Kit.paper(g, Sets.slab(-7.0, y - .9, 7.0, y), ["12908a", "0f8f89", "0c7f7a"][i], Vector3(0, 0, z + .06))
		Kit.paper(g, Sets.slab(-7.0, y - .07, 7.0, y), "7fdcd4", Vector3(0, 0, z + .07))
	Kit.paper(g, Sets.slab(-7.2, .2, 7.2, 1.0), "f03a22", Vector3(0, 0, -9.4))
	for i in 16: if i % 2: Kit.paper(g, Sets.slab(-7.2 + i * .9, .2, -6.3 + i * .9, 1.0), "fff0d0", Vector3(0, 0, -9.39))
	for x in [-6.9, -2.3, 2.3, 6.9]: Kit.paper(g, Sets.slab(-.08, .4, .08, 4.3), "fff0d0", Vector3(x, 0, -9.36))
	Kit.add(g, Kit.extrude(Kit.poly([[-7.8, 0], [7.8, 0], [7.0, .75], [-7.0, .75]]), .3), Kit.flat("0b6a70"), Vector3(0, 4.2, -9.4), 1.0, {line = .003})
	bunting(g, -7.6, 7.6, 4.15, .16, ["f03a22", "fff0d0", "ffb81c"], -9.15, 20, .34)

## Rack 'Em: a back room with a view, and a booth either side of the table.
static func den(W: Node3D) -> void:
	var g := Kit.grp(W)
	var m := Sets.mover(W)
	Kit.add(g, Kit.extrude(Kit.rrect(90, 70, 1), 0), Kit.flat("5a1a3a"), Vector3(0, -3.0, 0), 1.0, {line = 0.0, rx = -PI / 2})
	for i in 9: for j in 7: if (i + j) % 2: Kit.add(g, Kit.extrude(Kit.rrect(3.9, 3.9, .1), 0), Kit.flat("662246"), Vector3((i - 4) * 4.0, -2.98, (j - 3) * 4.0), 1.0, {line = 0.0, rx = -PI / 2})
	Sets.tone(g, Sets.slab(-60, -3, 60, 30), "8a2a14", "d0602a", -2.0, 8.0, Vector3(0, 0, -12))
	# a wide window on the desert, behind the table
	Kit.paper(g, Kit.rrect(15.4, 6.2, .9), "4a1626", Vector3(0, 3.1, -11.95))
	Kit.paper(g, Kit.rrect(14.8, 5.6, .7), "ffb060", Vector3(0, 3.1, -11.94))
	Kit.paper(g, Kit.ell(1.5, 1.5, 44), "ffe9a8", Vector3(3.6, 2.9, -11.93))
	Kit.paper(g, Kit.poly([[-7.4, .8], [7.4, .8], [7.4, 2.9], [5.6, 2.8], [4.6, 1.9], [-1.8, 1.8], [-3.0, 2.8], [-6.0, 2.9], [-7.4, 2.1]]), "d9562e", Vector3(0, 0, -11.92))
	Kit.paper(g, Kit.poly([[-7.4, .6], [7.4, .6], [7.4, 1.5], [2, 1.2], [-4, 1.4], [-7.4, 1.2]]), "a83a2c", Vector3(0, 0, -11.91))
	for q in [[-5.4, 1.0, .5], [6.2, 1.1, .42]]: Sets.far_palm(g, q[0], q[1], q[2], .2, "6b1f2c", -11.9)
	for x in [-2.5, 2.5]: Kit.paper(g, Sets.slab(-.1, .3, .1, 5.9), "4a1626", Vector3(x, 0, -11.88))
	# the booths: high backs, a table and a lamp
	Kit.add(g, Kit.extrude(Kit.rrect(90, .9, .2), .6), "wood", Vector3(0, -2.5, -11.6), 1.0, {line = .003})
	for d in [-1, 1]:
		var x: float = d * 4.9
		Kit.add(g, Kit.extrude(Kit.bez(-1.7, 0, [[1.7, 0], [1.7, 2.5], [1.6, 3.2, -1.6, 3.2, -1.7, 2.5]]), .4), Kit.paint("12908a", "0b6562"), Vector3(x, -3, -11.0), 1.0, {line = .003})
		for k in 5: Kit.paper(g, Sets.slab(-.04, .3, .04, 2.6), "0c7672", Vector3(x + (k - 2) * .62, -3, -10.78))
	Props.jukebox(g, Vector3(-11.5, -3, -10.6), 1.5)
	Sets.speaker(m, W, Vector3(11.4, -3, -10.8), 1.35, "teal")
	Sets.bulbs(m, Vector3(-14, 6.6, -11.2), Vector3(0, 6.6, -11.2), 12, .7, .17)
	Sets.bulbs(m, Vector3(0, 6.6, -11.2), Vector3(14, 6.6, -11.2), 12, .7, .17)
	Kit.bake(g)
