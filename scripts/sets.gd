class_name Sets
## Where each mini game takes place. Big, curvy, inked shapes in the same hand as the board, quiet colours
## behind the play, and a few slow things that move so the room feels lived in.

## Keeps background things gently moving.
class Mover extends Node3D:
	var list := []
	var t := 0.0
	func add(n: Node3D, kind: String, amp := .1, rate := 1.0, off := 0.0) -> Node3D:
		list.append([n, kind, amp, rate, off, n.position, n.scale])
		return n
	func _process(dt: float) -> void:
		t += dt
		for q in list:
			var n: Node3D = q[0]
			var a: float = t * q[3] + q[4]
			match q[1]:
				"swing": n.rotation.z = sin(a) * q[2]
				"bob": n.position.y = q[5].y + sin(a) * q[2]
				"sway": n.position.x = q[5].x + sin(a) * q[2]
				"spin": n.rotation.z = a
				"tick": n.rotation.z = -floorf(a) * TAU / 60
				"pulse": n.scale = q[6] * (1 + maxf(0, sin(a)) * q[2])
				"flame": n.scale = q[6] * Vector3(1 - sin(a * 1.7) * q[2] * .4, 1 + (sin(a) + sin(a * 2.3)) * q[2] * .5, 1)
				# mostly lit, with a short flicker now and then
				"neon": n.visible = fmod(a, 7.0) > .35 or fmod(a, .14) > .07
				"blink": n.visible = fmod(a, 2.0) < 1.0
				# across and round again; amp is how far each way
				"grow": n.scale = q[6] * Vector3(1, 1 + (sin(a) * .6 + sin(a * 1.7 + 1) * .4) * q[2], 1)
				# up and away, then again from the start
				"rise":
					var k := fposmod(a, 1.0)
					n.position.y = q[5].y + k * q[2]
					n.scale = q[6] * minf(1, minf(k * 5, (1 - k) * 2.5))
				"fall": n.position.y = q[5].y - fposmod(a, q[2])
				# a shooting star, once in a while
				"streak":
					var k := fmod(a, 8.0)
					n.visible = k < .7
					n.position = q[5] + Vector3(-k * 9, -k * 4, 0)
				"drift": n.position.x = fposmod(q[5].x + a + q[2], q[2] * 2) - q[2]

static func mover(par: Node) -> Mover:
	var m := Mover.new()
	par.add_child(m)
	return m

static func rng(s: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = s
	return r

# ---------- pieces shared by the backgrounds ----------
## Any cut-out filled with printed dots, dark at the top and warm at the bottom, or the other way round.
static func tone(par: Node, p: PackedVector2Array, a: String, b: String, y0: float, y1: float, pos := Vector3.ZERO) -> void:
	Kit.add(par, Kit.extrude(p, 0), Kit.tone(a, b, y0, y1), pos, 1.0, {line = 0.0})

static func slab(x0: float, y0: float, x1: float, y1: float) -> PackedVector2Array: return Kit.poly([[x0, y0], [x1, y0], [x1, y1], [x0, y1]])

static func moon(par: Node, pos: Vector3, r: float, c := "ffe9a8") -> void:
	var bite := PackedVector2Array()
	for q in Kit.ell(r * .92, r * .92, 48): bite.append(q + Vector2(.44, .18) * r)
	for q in Geometry2D.clip_polygons(Kit.ell(r, r, 56), bite): Kit.paper(par, q, c, pos)

## Flat topped hills along the horizon.
static func mesas(par: Node, pos: Vector3, high: float, c: String, sd := 1, wide := 22.0) -> void:
	var r := rng(sd)
	var p := PackedVector2Array([Vector2(-wide, -3)])
	var x := -wide
	var up := true
	while x < wide:
		var h := high * (r.randf_range(.75, 1.0) if up else r.randf_range(.16, .34))
		var w := r.randf_range(2.6, 5.0)
		p.append(Vector2(x, h))
		p.append(Vector2(minf(x + w, wide), h * r.randf_range(.94, 1.04)))
		x += w + r.randf_range(.6, 1.4)
		up = not up
	p.append(Vector2(wide, -3))
	Kit.paper(par, p, c, pos)

## Little pictures for signs and neon, so nothing in the scenery needs words.
static func icon(par: Node, k: String, c, pos := Vector3.ZERO, s := 1.0, c2 = "f03a22") -> void:
	var g := Kit.grp(par, pos.x, pos.y, pos.z)
	g.scale = Vector3.ONE * s
	match k:
		"martini":
			Kit.paper(g, Kit.poly([[-.85, .85], [.85, .85], [.08, 0], [.08, -.7], [.45, -.74], [.45, -.88], [-.45, -.88], [-.45, -.74], [-.08, -.7], [-.08, 0]]), c)
			Kit.paper(g, Kit.ell(.17, .17, 18), c2, Vector3(.12, .5, .02))
		"cactus": Kit.paper(g, Kit.bez(-.16, -.9, [[.16, -.9], [.16, -.3], [.6, -.32, .62, -.2, .62, .3], [.6, .46, .38, .46, .36, .3], [.36, -.05], [.16, -.05], [.16, .7], [.12, .95, -.12, .95, -.16, .7], [-.16, .2], [-.34, .2], [-.36, .5], [-.4, .64, -.58, .64, -.6, .5], [-.62, .06, -.6, -.04, -.4, -.04], [-.16, -.04]]), c)
		"star": Kit.paper(g, Kit.star(5, .95, .42), c, Vector3.ZERO, {rz = PI / 2})
		"crown": Kit.paper(g, Kit.poly([[-.7, -.5], [.7, -.5], [.86, .45], [.38, .02], [0, .75], [-.38, .02], [-.86, .45]]), c)
		"sun": Kit.paper(g, spark(.95, .56, 9), c)
		"note":
			Kit.paper(g, Kit.ell(.3, .23, 20), c, Vector3(-.26, -.6, 0), {rz = .4})
			Kit.paper(g, Kit.bez(-.06, -.55, [[.05, -.55], [.05, .35], [.4, .3, .55, .05, .5, -.25], [.8, .2, .4, .7, .05, .9], [-.06, .9]]), c)
	Kit.bake(g)

## A picture bent out of glass tube, with a soft halo. It flickers now and then.
static func glow(m: Mover, pos: Vector3, k: String, c: String, s := 1.0, c2 := "ffd35c") -> void:
	var g := Kit.grp(m, pos.x, pos.y, pos.z)
	g.scale = Vector3.ONE * s
	icon(g, k, Kit.col(c).darkened(.62), Vector3(.05, -.06, 0), 1.0, Kit.col(c).darkened(.62))
	var l := Kit.grp(g)
	Kit.paper(l, Kit.ell(1.45, 1.45, 36), c, Vector3(0, 0, -.03), {a = .16})
	icon(l, k, c, Vector3(0, 0, .03), 1.0, c2)
	m.add(l, "neon", 0, 1.0, pos.x * 1.3)

## Party lights on a cord. Every other bulb takes a turn.
static func bulbs(m: Mover, a: Vector3, b: Vector3, n: int, dip := .7, r := .13) -> void:
	var g := [Kit.grp(m), Kit.grp(m), Kit.grp(m)]
	var last := a
	for i in range(1, 21):
		var p := a.lerp(b, i / 20.0) - Vector3(0, sin(i * PI / 20) * dip, 0)
		Kit.stick(g[0], Vector2(last.x, last.y), Vector2(p.x, p.y), .025, .025, Kit.INK, p.z)
		last = p
	for i in n:
		var k := (i + .5) / n
		var p := a.lerp(b, k) - Vector3(0, sin(k * PI) * dip + r, -.03)
		Kit.paper(g[0], Kit.ell(r * 1.35, r * 1.35, 16), Kit.INK, p)
		Kit.paper(g[0], Kit.ell(r, r, 16), "c4602a", p + Vector3(0, 0, .02))
		Kit.paper(g[1 + i % 2], Kit.ell(r, r, 16), "ffe9a8", p + Vector3(0, 0, .04))
	for q in g: Kit.bake(q)
	for i in 2: m.add(g[1 + i], "blink", 0, 1.1, i)

## People watching: the cast's own shapes in one quiet colour, bobbing along.
static func crowd(m: Mover, x0: float, x1: float, y: float, z: float, c: String, s := .62, rate := 5.0, sd := 1) -> void:
	var r := rng(sd)
	var x := x0
	var i := sd
	while x < x1:
		var g := Kit.grp(m, x, y + r.randf_range(-.12, .12), z)
		g.scale = Vector3.ONE * s * r.randf_range(.9, 1.12)
		var k: int = [0, 1, 6, 8, 9, 10, 11, 2, 3][i % 9]
		Kit.paper(g, Garnish.body_of(k), c)
		if k == 10: Kit.paper(g, Kit.poly([[-1.0, .8], [1.0, .8], [.45, .95], [.4, 1.4], [-.4, 1.4], [-.45, .95]]), c, Vector3(0, 0, .01))
		if k in [1, 8]: Kit.paper(g, Kit.poly([[-.06, .6], [.08, .6], [.5, 1.5], [.36, 1.55]]), c, Vector3(0, 0, .01))
		if i % 3 == 0: Kit.stick(g, Vector2(.6, .2), Vector2(1.15, 1.2), .07, .07, c)
		Kit.bake(g)
		m.add(g, "bob", .13, rate, r.randf() * TAU)
		x += 2.05 * s + r.randf_range(.1, .5)
		i += 1

## Coloured bars that jump with the music.
static func bars(m: Mover, x: float, y: float, z: float, n: int, w: float, high: float, cols: Array, rate := 5.0) -> void:
	for i in n:
		var g := Kit.grp(m, x + (i - (n - 1) / 2.0) * w, y, z)
		var h: float = high * (.45 + .4 * absf(sin(i * 1.9 + .6)))
		Kit.paper(g, Kit.rrect(w * .7, h, .08), cols[i % cols.size()], Vector3(0, h / 2, 0))
		m.add(g, "grow", .32, rate * (.8 + .3 * sin(i * 2.3)), i * 1.3)

static func puff(m: Mover, pos: Vector3, s: float, c: String, far := 2.4, rate := .22, off := 0.0) -> void:
	var g := Kit.grp(m, pos.x, pos.y, pos.z)
	g.scale = Vector3.ONE * s
	Kit.paper(g, Kit.bez(-.6, -.1, [[-.85, .35, -.4, .6, -.15, .45], [.05, .85, .7, .7, .55, .3], [.95, .2, .8, -.3, .45, -.25], [.2, -.5, -.4, -.5, -.6, -.1]]), c)
	m.add(g, "rise", far, rate, off)

static func flame(m: Mover, pos: Vector3, s: float) -> void:
	var f := Kit.grp(m, pos.x, pos.y, pos.z)
	f.scale = Vector3.ONE * s
	Kit.paper(f, Kit.bez(-.05, 0, [[.55, .1, .5, .7, .1, 1.5], [-.1, 1.0, -.6, .8, -.05, 0]]), "ff8a1f")
	Kit.paper(f, Kit.bez(0, .05, [[.32, .15, .28, .5, .06, .9], [-.06, .6, -.34, .5, 0, .05]]), "ffe08a", Vector3(0, 0, .03))
	m.add(f, "flame", .22, 6.0, pos.x)

const BOOM := [-1.7, -.62, [[-1.1, .5, -.55, 1.0, 0, 1.0], [.55, 1.0, 1.1, .5, 1.7, -.62], [1.82, -.95, 1.46, -1.04, 1.26, -.8], [.85, -.25, .4, .02, 0, .02], [-.4, .02, -.85, -.25, -1.26, -.8], [-1.46, -1.04, -1.82, -.95, -1.7, -.62]]]
static func boom() -> PackedVector2Array: return Kit.bez(BOOM[0], BOOM[1], BOOM[2])
static func spark(a := .5, b := .12, n := 4) -> PackedVector2Array: return Lounge._burst(n, a, b)

## Shapes scattered so none touch: boomerangs and sparks, on a floor or a wall.
static func scatter(g: Node3D, area: Rect2, n: int, cols: Array, at_: Callable, flat_: bool, s := 1.0, sd := 62) -> void:
	var r := rng(sd)
	var had := []
	var on := Kit.sheets(g, flat_)
	for i in 500:
		if had.size() >= n: break
		var p := Vector2(r.randf_range(area.position.x, area.end.x), r.randf_range(area.position.y, area.end.y))
		if had.any(func(q): return q.distance_to(p) < 3.3 * s): continue
		had.append(p)
		var big := had.size() % 3 != 0
		var turn := r.randf() * TAU
		var at: Vector3 = at_.call(p)
		var k := s * (r.randf_range(.8, 1.05) if big else 1.0)
		var mid := Vector2(at.x, -at.z) if flat_ else Vector2(at.x, at.y)
		var shape := PackedVector2Array()
		for q in (boom() if big else spark()): shape.append(q.rotated(turn) * k + mid)
		for piece: PackedVector2Array in Kit.inside(on, shape, mid, at.y if flat_ else at.z):
			var own := PackedVector2Array()
			for q in piece: own.append(q - mid)
			if Geometry2D.triangulate_polygon(own).is_empty(): continue
			Kit.add(g, Kit.extrude(own, 0), Kit.flat(cols[had.size() % cols.size()]), at, 1.0, {line = 0.0, rx = -PI / 2 if flat_ else 0.0}).set_meta("pattern", true)

# ---------- rooms seen from above ----------
## The floor with rounded corners on a dark patterned carpet, and a wall behind. Returns the still group.
static func hall(W: Node3D, w: float, d: float, c: Dictionary) -> Node3D:
	var g := Kit.grp(W)
	var lay := func(p: PackedVector2Array, col, x: float, y: float, z: float, o := {}): return Kit.add(g, Kit.extrude(p, 0), Kit.flat(col), Vector3(x, y, z), 1.0, o.merged({line = 0.0, rx = -PI / 2}, true))
	# with "open" there is no wall: the ground stops that far behind the floor, and a painted sheet does the rest
	if c.has("open"): lay.call(slab(-60, -40, 60, d / 2 + c.open), c.get("carpet", "4a1230"), 0, -.09, 0)
	else: lay.call(Kit.rrect(w + 50, d + 40, 1), c.get("carpet", "4a1230"), 0, -.09, 0)
	var under: String = c.get("carpet2", "56183a")
	for sd in [-1, 1]: scatter(g, Rect2(sd * (w / 2 + 5) - 4, -d / 2, 8, d + 5), 9, [under], func(p): return Vector3(p.x, -.07, p.y), true, 1.2, 7 + sd)
	scatter(g, Rect2(-w / 2, d / 2 + 1.3, w, 3.4), 8, [under], func(p): return Vector3(p.x, -.07, p.y), true, 1.0, 5)
	Kit.add(g, Kit.extrude(Kit.rrect(w + .9, d + .9, 1.5), .4), Kit.flat(c.get("rim", "8a3a1a")), Vector3(0, -.24, 0), 1.0, {line = .003, rx = -PI / 2})
	lay.call(Kit.rrect(w + .2, d + .2, 1.2), c.get("trim", "ffb81c"), 0, -.03, 0)
	lay.call(Kit.rrect(w - .15, d - .15, 1.05), c.floor, 0, -.018, 0)
	match c.get("style", "boom"):
		"boom": scatter(g, Rect2(-w / 2 + 1.6, -d / 2 + 1.5, w - 3.2, d - 3), 26, [c.alt], func(p): return Vector3(p.x, -.006, p.y), true, 1.0, 11)
		"planks":
			var r := rng(4)
			var z := -d / 2 + 1.0
			while z < d / 2 - .6:
				var x := -w / 2 + r.randf_range(.8, 2.4)
				while x < w / 2 - 2:
					var l := minf(r.randf_range(2.6, 5.4), w / 2 - .7 - x)
					if l > 1.2 and r.randf() < .75: lay.call(Kit.rrect(l, .5, .24), c.alt, x + l / 2, -.006, z)
					x += l + r.randf_range(.3, 1.2)
				z += 1.05
		"mat":
			for i in 5: lay.call(Kit.rrect(w - 1.6 - i * 2.2, d - 1.6 - i * 2.2, 1.0), c.alt if i % 2 == 0 else c.floor, 0, -.014 + i * .003, 0)
		"check":
			# squares, every other one a shade darker
			var t: float = c.get("tile", 1.6)
			var nx := int((w - 1.2) / t)
			var nz := int((d - 1.2) / t)
			for x in nx: for z in nz: if (x + z) % 2: lay.call(Kit.rrect(t, t, .02), c.alt, (x - (nx - 1) / 2.0) * t, -.006, (z - (nz - 1) / 2.0) * t)
		"stone":
			# flagstones, laid like bricks, a few of them darker
			var r := rng(9)
			var z := -d / 2 + 1.0
			while z < d / 2 - .5:
				var x := -w / 2 + r.randf_range(.5, 1.6)
				while x < w / 2 - 1.2:
					var l := minf(r.randf_range(1.5, 2.6), w / 2 - .6 - x)
					if l > .8: lay.call(Kit.rrect(l - .12, 1.16, .16), c.alt if r.randf() < .62 else c.get("alt2", c.alt), x + l / 2, -.006, z)
					x += l
				z += 1.28
		"star":
			# big tiles with a star laid in where the corners meet
			var t := 2.3
			var nx := int((w - 1.6) / t)
			var nz := int((d - 1.6) / t)
			for x in nx + 1: for z in nz + 1:
				var p := Vector2((x - nx / 2.0) * t, (z - nz / 2.0) * t)
				lay.call(spark(.62, .3, 8), c.alt, p.x, -.008, p.y)
				lay.call(Kit.ell(.2, .2, 14), c.get("alt2", c.floor), p.x, -.004, p.y)
			for x in nx + 1: lay.call(slab(-.03, -nz * t / 2, .03, nz * t / 2), c.alt, (x - nx / 2.0) * t, -.01, 0)
			for z in nz + 1: lay.call(slab(-nx * t / 2, -.03, nx * t / 2, .03), c.alt, 0, -.01, (z - nz / 2.0) * t)
		"weave":
			for x in int(w / 1.5) - 1: for z in int(d / 1.5) - 1:
				var p := Vector2((x - (int(w / 1.5) - 2) / 2.0) * 1.5, (z - (int(d / 1.5) - 2) / 2.0) * 1.5)
				for k in 3:
					if (x + z) % 2: lay.call(Kit.rrect(1.26, .26, .1), c.alt, p.x, -.006, p.y + (k - 1) * .42)
					else: lay.call(Kit.rrect(.26, 1.26, .1), c.alt, p.x + (k - 1) * .42, -.006, p.y)
	if c.has("open"): return g
	# the wall
	var wz := -d / 2 - .9
	if c.has("glow"): tone(g, slab(-w * 1.6, 0, w * 1.6, 16), c.wall, c.glow, 0, c.get("glowh", 4.6), Vector3(0, 0, wz))
	else: Kit.paper(g, slab(-w * 1.6, 0, w * 1.6, 16), c.wall, Vector3(0, 0, wz))
	match c.get("paper", "atomic"):
		"atomic": scatter(g, Rect2(-w * .72, 1.4, w * 1.44, 4.6), 22, [c.wall2], func(p): return Vector3(p.x, p.y, wz + .02), false, .75, 21)
		"curtain":
			for i in 15:
				var x := (i - 7) * 2.3
				Kit.paper(g, Kit.bez(-.95, 0, [[.75, 0], [1.1, 2.5, .5, 5, .9, 9], [-.8, 9], [-.5, 5, -1.2, 2.5, -.95, 0]]), c.wall2, Vector3(x, 0, wz + .02))
		"bamboo":
			for i in 27:
				var x := (i - 13) * 1.28
				Kit.paper(g, Kit.rrect(1.02, 18, .3), c.wall2, Vector3(x, 0, wz + .02))
				for k in 3: Kit.paper(g, Kit.rrect(1.16, .16, .07), c.wall, Vector3(x, .9 + k * 2.1 + (i * 5 % 4) * .42, wz + .04))
		"scales":
			for y in 4: for i in 17: Kit.paper(g, Kit.arc(.95, .16, 0, PI), c.wall2, Vector3((i - 8) * 2.1 + (y % 2) * 1.05, 1.0 + y * 1.25, wz + .02))
	Kit.add(g, Kit.extrude(Kit.rrect(w * 3, .55, .15), .5), Kit.flat(c.get("skirt", "8a3a1a")), Vector3(0, .2, wz + .3), 1.0, {line = .003})
	return g

# ---------- things ----------
static func plant(par: Node, pos: Vector3, s := 1.0, k := 0) -> Node3D:
	var g := Kit.grp(par, pos.x, pos.y, pos.z)
	g.scale = Vector3.ONE * s
	var leaf := Kit.bez(0, 0, [[.7, .5, .75, 1.6, .1, 2.6], [-.6, 1.7, -.55, .6, 0, 0]])
	for i in 7:
		var a := (i - 3) * .42
		Props.cut(g, leaf, "leaf" if (i + k) % 2 else "teal", Vector3(sin(a) * -.25, 1.15, -.1 + (i % 3) * .12), .08, {rz = a, inset = .07})
	Props.cut(g, Kit.bez(-.62, 1.3, [[.62, 1.28], [.5, 0], [-.46, 0]]), ["tomato", "mustard", "berry"][k % 3], Vector3(0, 0, .35), .5, {inset = .07})
	Kit.bake(g)
	return g

## A lamp on a cord. It swings from the top.
static func pendant(m: Mover, pos: Vector3, cord: float, c := "tomato", s := 1.0, rate := .9) -> Node3D:
	var g := Kit.grp(m, pos.x, pos.y, pos.z)
	Kit.stick(g, Vector2.ZERO, Vector2(0, -cord), .04, .04)
	var h := Kit.grp(g, 0, -cord, 0)
	h.scale = Vector3.ONE * s
	Kit.paper(h, Kit.ell(.36, .3, 20), "fff3b0", Vector3(0, -.72, .0))
	Props.cut(h, Kit.bez(-1.15, -.72, [[1.15, -.75], [1.0, -.1, .4, .08, .16, .16], [-.16, .16], [-.4, .08, -1.0, -.1, -1.15, -.72]]), c, Vector3(0, 0, .1), .5, {inset = .08})
	Kit.bake(g)
	return m.add(g, "swing", .045, rate, pos.x)

static func speaker(m: Mover, par: Node, pos: Vector3, s := 1.0, c := "wood") -> void:
	var g := Kit.grp(par, pos.x, pos.y, pos.z)
	g.scale = Vector3.ONE * s
	# splayed legs with brass feet
	for d in [-1, 1]:
		Kit.stick(g, Vector2(d * .98, .75), Vector2(d * 1.28, 0), .16, .09, Kit.INK, .1)
		Kit.stick(g, Vector2(d * .98, .75), Vector2(d * 1.27, .02), .11, .055, "a85a24", .2)
		Kit.stick(g, Vector2(d * 1.21, .2), Vector2(d * 1.27, .02), .075, .06, "ffb81c", .28)
	# a walnut case with the colour set into it
	Props.cut(g, Kit.rrect(3.1, 4.3, .34), ["a85a24", "4a1c18"], Vector3(0, 2.75, 0), 1.2, {inset = .09})
	for x in [-1.42, 1.4]: Kit.paper(g, Kit.rrect(.045, 3.3, .02), "7a3a18", Vector3(x, 2.8, .625))
	Kit.paper(g, Kit.rrect(2.68, 3.88, .26), "ffb81c", Vector3(-.02, 2.77, .63))
	Kit.paper(g, Kit.rrect(2.54, 3.74, .22), Kit.C[c][1], Vector3(-.02, 2.77, .64))
	# the cloth, woven in little diamonds
	Kit.paper(g, Kit.rrect(2.46, 3.66, .2), Kit.C[c][0], Vector3(-.02, 2.77, .645))
	var weave := Kit.col(c).darkened(.16)
	for y in 13: for x in 8: Kit.paper(g, Kit.poly([[-.075, 0], [0, .09], [.075, 0], [0, -.09]]), weave, Vector3(-1.13 + x * .3 + (y % 2) * .15, 1.1 + y * .28, .65))
	for q in [[1.98, .98], [3.62, .56]]:
		Kit.paper(g, Kit.ell(q[1] + .16, q[1] + .16, 40), Kit.INK, Vector3(-.03, q[0], .66))
		Kit.paper(g, Kit.ell(q[1] + .1, q[1] + .1, 40), "fff0d0", Vector3(-.03, q[0], .67))
		Kit.paper(g, Kit.ell(q[1], q[1], 40), "ffb81c", Vector3(-.03, q[0], .68))
		for i in 8: Kit.paper(g, Kit.ell(.035, .035, 10), Kit.INK, Vector3(-.03 + cos(i * TAU / 8 + .39) * (q[1] + .045), q[0] + sin(i * TAU / 8 + .39) * (q[1] + .045), .69))
		var cone := Kit.grp(m, pos.x - .03 * s, pos.y + q[0] * s, pos.z + .7 * s)
		cone.scale = Vector3.ONE * s
		Kit.paper(cone, Kit.ell(q[1] * .85, q[1] * .85, 36), "2a1024")
		Kit.paper(cone, Kit.ell(q[1] * .74, q[1] * .74, 36), "5a1a30", Vector3(0, 0, .01))
		Kit.paper(cone, Kit.arc(q[1] * .6, .05, 1.9, 3.1), "a03a4a", Vector3(0, 0, .015))
		Kit.paper(cone, Kit.ell(q[1] * .34, q[1] * .34, 24), Kit.INK, Vector3(0, 0, .018))
		Kit.paper(cone, Kit.ell(q[1] * .28, q[1] * .28, 24), "f03a22", Vector3(0, 0, .02))
		Kit.paper(cone, Kit.ell(q[1] * .08, q[1] * .06, 14), "ffd9b0", Vector3(-q[1] * .1, q[1] * .1, .03))
		m.add(cone, "pulse", .13, 7.6, q[0])
	# the maker's badge
	Kit.paper(g, spark(.3, .07, 8), Kit.INK, Vector3(.92, 3.05, .7))
	Kit.paper(g, spark(.24, .06, 8), "ffd35c", Vector3(.92, 3.05, .71))

## A window onto the desert. Clouds drift past inside the frame.
static func window(par: Node, pos: Vector3, s := 1.0, night := false) -> void:
	var g := Kit.grp(par, pos.x, pos.y, pos.z)
	g.scale = Vector3.ONE * s
	Props.cut(g, Kit.bez(-3.1, -1.8, [[3.1, -1.85], [3.3, -.6, 3.2, .9, 2.9, 1.6], [1.2, 2.0, -1.4, 2.0, -3.0, 1.7], [-3.3, .8, -3.3, -.8, -3.1, -1.8]]), "cream", Vector3.ZERO, .3, {inset = .08})
	Kit.paper(g, Kit.bez(-2.75, -1.5, [[2.75, -1.55], [2.95, -.5, 2.85, .7, 2.6, 1.32], [1.1, 1.66, -1.2, 1.66, -2.65, 1.4], [-2.95, .7, -2.95, -.7, -2.75, -1.5]]), "3a1a5c" if night else "ff9a3a", Vector3(0, 0, .17))
	Kit.paper(g, Kit.ell(.85, .85, 32), "ffe9a8" if night else "ffd35c", Vector3(-1.1, .35, .18))
	if night: Kit.paper(g, Kit.ell(.75, .75, 32), "3a1a5c", Vector3(-.75, .5, .19))
	Kit.paper(g, Kit.bez(-2.78, -.6, [[-1.9, -.5], [-1.6, .2], [-.8, .22], [-.5, -.55], [.7, -.6], [1.2, .5], [2.1, .5], [2.4, -.5], [2.84, -.5], [2.75, -1.55], [-2.75, -1.5]]), "5a1f5e" if night else "b8361f", Vector3(0, 0, .2))
	Kit.paper(g, Kit.poly([[-2.8, -1.0], [0, -.85], [2.8, -1.05], [2.75, -1.55], [-2.75, -1.5]]), "32123f" if night else "7a1f2c", Vector3(0, 0, .21))
	Kit.bake(g)

## Sunburst clock; the hand really ticks.
static func clock(m: Mover, par: Node, pos: Vector3, s := 1.0, c := "ffb81c", face := "fff0d0", ray := "8a3a1a") -> void:
	var g := Kit.grp(par, pos.x, pos.y, pos.z)
	g.scale = Vector3.ONE * s
	for i in 12:
		var v := Vector2.from_angle(i * TAU / 12 + .1)
		var l := 1.75 if i % 2 else 1.4
		Kit.stick(g, v * .7, v * l, .075, .03, ray, 0)
		Kit.paper(g, Kit.ell(.13, .13, 12), c, Vector3(v.x * l, v.y * l, .05))
	Kit.paper(g, Kit.ell(.86, .86, 32), Kit.INK, Vector3(0, 0, .1))
	Kit.paper(g, Kit.ell(.78, .78, 32), face, Vector3(0, 0, .12))
	Kit.paper(g, Kit.poly([[-.05, 0], [.05, 0], [.03, .42], [-.03, .42]]), Kit.INK, Vector3(0, 0, .14), {rz = -.9})
	Kit.bake(g)
	var h := Kit.grp(m, pos.x, pos.y, pos.z + .17 * s)
	h.scale = Vector3.ONE * s
	Kit.paper(h, Kit.poly([[-.03, -.12], [.03, -.12], [.02, .62], [-.02, .62]]), "f03a22")
	m.add(h, "tick", 0, 1.0)

static func cactus(par: Node, pos: Vector3, s := 1.0, c = "leaf") -> Node3D:
	var g := Kit.grp(par, pos.x, pos.y, pos.z)
	g.scale = Vector3.ONE * s
	var p := Kit.bez(-.42, 0, [[.42, 0], [.42, 1.3], [1.0, 1.25], [1.35, 1.3, 1.4, 1.6, 1.4, 2.4], [1.35, 2.75, .9, 2.75, .88, 2.4], [.86, 1.85], [.42, 1.85], [.42, 3.4], [.4, 4.0, -.4, 4.0, -.42, 3.4], [-.42, 2.5], [-.82, 2.5], [-.84, 3.0], [-.9, 3.3, -1.3, 3.3, -1.34, 3.0], [-1.36, 2.2, -1.3, 1.95, -.95, 1.95], [-.42, 1.95]])
	Props.cut(g, p, c, Vector3.ZERO, .4, {inset = .1})
	return g

static func sofa(par: Node, pos: Vector3, c := "orange", s := 1.0) -> void:
	var g := Kit.grp(par, pos.x, pos.y, pos.z)
	g.scale = Vector3.ONE * s
	Kit.add(g, Kit.extrude(Way.block(4.7, .6, .04), 1.3), Kit.flat((Color(Kit.C[c][1]) if Kit.C.has(c) else Color(c).darkened(.35)).darkened(.25)), Vector3(0, .3, .2), 1.0, {line = .0032})
	Props.cut(g, Kit.bez(-2.5, .7, [[2.5, .7], [2.7, 1.6, 2.6, 2.3, 2.2, 2.5], [.9, 2.75, -.9, 2.75, -2.2, 2.5], [-2.7, 2.3, -2.7, 1.5, -2.5, .7]]), c, Vector3(0, 0, -.3), .5, {inset = .1})
	for x in [-1.12, 1.12]: Props.cut(g, Kit.rrect(2.15, .62, .26), c, Vector3(x, 1.0, .35), 1.1, {inset = .07})
	for d in [-1, 1]: Props.cut(g, Kit.bez(-.3, .45, [[.3, .45], [.42, 1.2, .4, 1.75, 0, 1.8], [-.42, 1.75, -.4, 1.2, -.3, .45]]), c, Vector3(d * 2.45, 0, .4), 1.1, {inset = .06})
	Kit.add(g, Kit.extrude(Kit.rrect(.8, .8, .14), .16), Kit.flat("ffb81c"), Vector3(-1.42, 1.9, .1), 1.0, {line = .0028, rz = .3})
	Kit.bake(g)

static func cloud(m: Mover, pos: Vector3, s: float, c: String, wide := 20.0, rate := .25) -> void:
	var g := Kit.grp(m, pos.x, pos.y, pos.z)
	g.scale = Vector3.ONE * s
	Kit.paper(g, Kit.bez(-2.2, 0, [[-2.5, .5, -1.7, .75, -1.4, .55], [-1.2, 1.2, -.1, 1.25, .1, .7], [.5, 1.0, 1.3, .9, 1.35, .5], [2.0, .6, 2.4, .2, 2.1, 0]]), c)
	m.add(g, "drift", wide, rate)

static func car(m: Mover, pos: Vector3, s: float, c: String, wide: float, rate: float, beam := "ffd35c") -> void:
	var g := Kit.grp(m, pos.x, pos.y, pos.z)
	g.scale = Vector3(s * (-1 if rate < 0 else 1), s, s)
	Kit.paper(g, Kit.poly([[1.5, .42], [4.6, .85], [4.6, -.1]]), beam, Vector3.ZERO, {a = .45})
	Kit.paper(g, Kit.bez(-1.7, .2, [[-1.75, .75], [-1.35, .62], [-.8, .62], [-.55, 1.1, .4, 1.1, .6, .64], [1.5, .6], [1.65, .2]]), c, Vector3(0, 0, .02))
	Kit.paper(g, Kit.bez(-.6, .64, [[-.4, .98, .25, .98, .42, .64]]), beam, Vector3(0, 0, .03))
	for x in [-1.05, 1.0]: Kit.paper(g, Kit.ell(.27, .27, 16), Kit.INK, Vector3(x, .16, .04))
	m.add(g, "drift", wide, rate)

static func stars(m: Mover, area: Rect2, z: float, n: int, c := "ffe9a8", s := 1.0, sd := 3) -> void:
	var r := rng(sd)
	for k in 3:
		var g := Kit.grp(m, 0, 0, z)
		for i in n / 3: Kit.paper(g, spark(.2, .05), c, Vector3(r.randf_range(area.position.x, area.end.x), r.randf_range(area.position.y, area.end.y), 0), {s = s * r.randf_range(.5, 1.2)})
		Kit.bake(g)
		if k: m.add(g, "blink", 0, .5, k * 1.1)

## Motel road sign: arrow, bulbs that chase, and a word.
static func road_sign(m: Mover, pos: Vector3, s: float, word := "martini", c := "tomato", post := true) -> void:
	var g := Kit.grp(m, pos.x, pos.y, pos.z)
	g.scale = Vector3.ONE * s
	var b := Kit.grp(g)
	if post: for x in [-.7, .5]: Kit.stick(b, Vector2(x, -9), Vector2(x, 0), .13, .13, "2a1024", -.2)
	Props.cut(b, Kit.bez(-2.3, -.7, [[-2.5, .4, -1.9, 1.5, -.2, 1.5], [1.5, 1.6, 2.6, 1.0, 2.9, .2], [3.7, .1], [2.6, -1.5], [1.3, -.4], [2.0, -.3], [1.4, -.8, -.6, -1.1, -2.3, -.7]]), c, Vector3.ZERO, .3, {inset = .09})
	Kit.bake(b)
	icon(g, word, "fff0d0", Vector3(.1, .3, .2), .82, c if c is String and not Kit.C.has(c) else Kit.C[c][0])
	for k in 2:
		var d := Kit.grp(g, 0, 0, .22)
		for i in 8: if i % 2 == k: Kit.paper(d, Kit.ell(.09, .09, 10), "fff3b0", Vector3(-1.75 + i * .5, 1.02 + sin(i * .45) * .2 - .02 * i, 0))
		Kit.bake(d)
		m.add(d, "blink", 0, 1.6, k)

static func torch(m: Mover, par: Node, pos: Vector3, s := 1.0) -> void:
	Kit.add(par, Kit.lathe([[0, 0], [.1, 0], [.13, 2.4], [.34, 2.7], [.3, 3.1], [0, 3.1]], 14), "wood", pos, s, {line = .003})
	var f := Kit.grp(m, pos.x, pos.y + 3.0 * s, pos.z + .1)
	f.scale = Vector3.ONE * s
	Kit.paper(f, Kit.bez(-.05, 0, [[.55, .1, .5, .7, .1, 1.5], [-.1, 1.0, -.6, .8, -.05, 0]]), "ff6a13")
	Kit.paper(f, Kit.bez(0, .05, [[.32, .15, .28, .5, .06, .9], [-.06, .6, -.34, .5, 0, .05]]), "ffd35c", Vector3(0, 0, .03))
	m.add(f, "flame", .22, 6.0, pos.x)

static func tiki(par: Node, pos: Vector3, s := 1.0, k := 0) -> void:
	var g := Kit.grp(par, pos.x, pos.y, pos.z)
	g.scale = Vector3.ONE * s
	Props.cut(g, Kit.bez(-1.1, 0, [[1.1, 0], [1.4, 1.4, 1.3, 3.0, 1.0, 4.0], [.4, 4.5, -.4, 4.5, -1.0, 4.0], [-1.3, 3.0, -1.4, 1.4, -1.1, 0]]), "wood", Vector3.ZERO, .9, {inset = .11})
	for d in [-1, 1]:
		Kit.paper(g, Kit.bez(d * .1, 2.9, [[d * .3, 3.4, d * .9, 3.3, d * .95, 2.9], [d * .8, 2.5, d * .3, 2.5, d * .1, 2.9]]), "ffb81c", Vector3(0, 0, .5))
		Kit.paper(g, Kit.ell(.14, .16, 14), Kit.INK, Vector3(d * .52, 2.88, .52))
		Kit.paper(g, Kit.poly([[d * .08, 3.35], [d * 1.0, 3.75], [d * 1.02, 3.45], [d * .12, 3.1]]), "f03a22" if k == 0 else "0fa39a", Vector3(0, 0, .53))
	Kit.paper(g, Kit.poly([[-.2, 1.9], [.2, 1.9], [.1, 2.8], [-.1, 2.8]]), "c4602a", Vector3(0, 0, .53))
	Kit.paper(g, Kit.bez(-.85, 1.5, [[-.3, 1.8, .3, 1.8, .85, 1.5], [.6, .6, -.6, .6, -.85, 1.5]]), "fff0d0", Vector3(0, 0, .5))
	for x in [-.4, 0, .4]: Kit.paper(g, Kit.poly([[-.03, .85], [.03, .85], [.03, 1.7], [-.03, 1.7]]), Kit.INK, Vector3(x, 0, .52))
	Kit.bake(g)

## A cord of paper lanterns hanging in a curve.
static func lanterns(m: Mover, a: Vector3, b: Vector3, n: int, dip := .9, s := 1.0) -> void:
	var cols := ["f03a22", "ffb81c", "0fa39a", "ff6f9c", "ff8a1f"]
	var cord := Kit.grp(m)
	var last := a
	for i in range(1, 17):
		var p := a.lerp(b, i / 16.0) - Vector3(0, sin(i * PI / 16) * dip, 0)
		var d := Vector2(p.x - last.x, p.y - last.y)
		Kit.add(cord, Kit.cyl(.03, .03, d.length() + .04, 6), Kit.flat(Kit.INK), (p + last) / 2, 1.0, {line = 0.0, rz = d.angle() - PI / 2})
		last = p
	Kit.bake(cord)
	for i in n:
		var k := (i + .5) / n
		var p := a.lerp(b, k) - Vector3(0, sin(k * PI) * dip, 0)
		var g := Kit.grp(m, p.x, p.y, p.z + .05)
		Props.cut(g, Kit.bez(-.2, -.12, [[.2, -.12], [.62, -.3, .62, -.85, .2, -1.0], [-.2, -1.0], [-.62, -.85, -.62, -.3, -.2, -.12]]), [cols[i % 5], Kit.col(cols[i % 5]).darkened(.35).to_html(false)], Vector3.ZERO, .2, {inset = .05})
		Kit.bake(g)
		g.scale = Vector3.ONE * s
		m.add(g, "swing", .13, 1.5, i * .8)

static func barrel(par: Node, pos: Vector3, r: float, c := "a84a1c", ring := "ffb81c") -> void:
	var g := Kit.grp(par, pos.x, pos.y, pos.z)
	# a real round barrel on its side, bulging in the middle, end on to you
	var b := Kit.grp(g)
	b.rotation.x = PI / 2
	Kit.add(b, Kit.lathe([[0, -1.5 * r], [r * .84, -1.5 * r], [r * 1.0, -.75 * r], [r * .9, 0], [0, 0]], 40), Kit.paint(c, Kit.col(c).darkened(.5).to_html(false)), Vector3.ZERO, 1.0, {line = .003})
	for y in [-1.12, -.32]: Kit.add(b, Kit.lathe([[r * (.965 if y < -.5 else .955), (y - .1) * r], [r * 1.02, (y - .09) * r], [r * 1.0, (y + .09) * r], [r * .92, (y + .1) * r]], 40), Kit.paint(ring, "b8600c"), Vector3.ZERO, 1.0, {line = .002})
	# the near end, set back inside its rim
	Kit.paper(g, Kit.ell(r * .9, r * .9, 44), Kit.INK, Vector3(0, 0, .01))
	Kit.paper(g, Kit.ell(r * .85, r * .85, 44), ring, Vector3(0, 0, .02))
	Kit.paper(g, Kit.ell(r * .74, r * .74, 44), Kit.INK, Vector3(0, 0, .03))
	Kit.paper(g, Kit.ell(r * .71, r * .7, 44), Kit.col(c).darkened(.28), Vector3(0, 0, .04))
	Kit.paper(g, Kit.ell(r * .69, r * .64, 44), c, Vector3(.01, -r * .05, .05))
	for i in 3: Kit.paper(g, Kit.rrect(.05 * r, r * 1.14, .018 * r), Kit.col(c).darkened(.25), Vector3((i - 1) * r * .36, -r * .04, .06))
	Kit.trim(g)
	Kit.paper(g, Kit.ell(r * .11, r * .11, 16), Kit.INK, Vector3(0, -r * .4, .07))

## A framed picture. k: 0 fish, 1 boomerang, 2 glass, 3 cactus
static func art(par: Node, pos: Vector3, s := 1.0, k := 0, bg := "0b4a58", rim := "mustard") -> void:
	var g := Kit.grp(par, pos.x, pos.y, pos.z)
	g.scale = Vector3.ONE * s
	g.rotation.z = [-.05, .04, -.03, .06][k % 4]
	Props.cut(g, Kit.poly([[-1.3, -1.5], [1.28, -1.55], [1.33, 1.5], [-1.25, 1.55]]), rim, Vector3.ZERO, .2, {inset = .06})
	Kit.paper(g, Kit.poly([[-1.05, -1.25], [1.03, -1.28], [1.07, 1.24], [-1.0, 1.28]]), bg, Vector3(0, 0, .12))
	match k % 4:
		0:
			Kit.paper(g, Kit.bez(-.75, 0, [[-.2, .6, .4, .4, .6, .05], [.9, .4], [.9, -.4], [.6, -.02], [.3, -.5, -.3, -.5, -.75, 0]]), "ff8a1f", Vector3(0, 0, .14))
			Kit.paper(g, Kit.ell(.07, .07, 10), Kit.INK, Vector3(-.4, .1, .16))
		1:
			Kit.paper(g, boom(), "ff8a1f", Vector3(-.1, .3, .14), {s = .42, rz = .5})
			Kit.paper(g, boom(), "fff0d0", Vector3(.15, -.4, .14), {s = .36, rz = 2.6})
		2: Kit.paper(g, Kit.poly([[-.6, .7], [.6, .7], [.06, 0], [.06, -.7], [.35, -.8], [-.35, -.8], [-.06, -.7], [-.06, 0]]), "fff0d0", Vector3(0, 0, .14))
		3:
			Kit.paper(g, Kit.ell(.5, .5, 24), "ffb81c", Vector3(.2, .4, .14))
			Kit.paper(g, Kit.bez(-.18, -1.1, [[.18, -1.1], [.18, .5], [.16, .75, -.16, .75, -.18, .5]]), "4fae3d", Vector3(-.2, 0, .15))
	Kit.bake(g)

# ---------- the places: rooms you walk round in ----------
## Tab Dodgers: a cocktail party in somebody's sunken living room.
static func party(W: Node3D) -> void:
	var g := hall(W, 23, 12.6, {floor = "f7c777", alt = "efb660", style = "planks", wall = "0c6d6c", glow = "2aa59a", wall2 = "15807c", carpet = "5a1a3a", carpet2 = "672244", trim = "fff0d0"})
	var m := mover(W)
	window(W, Vector3(-4.6, 2.9, -7.05), 1.05)
	window(W, Vector3(4.6, 2.9, -7.05), 1.05)
	sofa(W, Vector3(0, 0, -6.8), "tomato", .78)
	# a round fireplace on a stalk
	Props.cut(g, Kit.bez(-1.1, .5, [[1.1, .5], [1.5, 1.4, 1.2, 2.2, .3, 2.7], [.3, 7], [-.3, 7], [-.3, 2.7], [-1.2, 2.2, -1.5, 1.4, -1.1, .5]]), "orange", Vector3(9.4, 0, -6.6), .9, {inset = .1})
	Kit.paper(g, Kit.ell(.85, .58, 30), Kit.INK, Vector3(9.35, 1.35, -6.1))
	for q in [[-.3, .8, 0.0], [.28, .65, 2.0]]:
		var f := Kit.grp(m, 9.35 + q[0], .9, -6.05)
		f.scale = Vector3.ONE * q[1]
		Kit.paper(f, Kit.bez(-.05, 0, [[.55, .1, .5, .7, .1, 1.25], [-.1, .9, -.6, .8, -.05, 0]]), "ffb81c")
		m.add(f, "flame", .25, 5.0, q[2])
	plant(W, Vector3(-9.4, 0, -6.5), 1.25, 1)
	bulbs(m, Vector3(-13, 4.7, -6.3), Vector3(-3.5, 5.0, -6.3), 9)
	bulbs(m, Vector3(3.5, 5.0, -6.3), Vector3(13, 4.7, -6.3), 9)
	for x in [-13.4, 13.4]: plant(W, Vector3(x, 0, 1.0), 1.5, 2)
	Kit.bake(g)

## Bouncer: outside the club, after dark.
static func club(W: Node3D, dark: bool) -> Node3D:
	var g := hall(W, 23, 12.6, {floor = "221c42" if dark else "3a3560", alt = "1c1739" if dark else "332e58", wall = "19142f" if dark else "2a2148", wall2 = "1f1939" if dark else "332957", paper = "curtain", carpet = "120e24" if dark else "221a3c", carpet2 = "181330" if dark else "2a2148", trim = "7a1240", rim = "4a1226", skirt = "4a1226"})
	var m := mover(W)
	glow(m, Vector3(6.4, 2.5, -6.7), "note", "0fd3c4", .95)
	glow(m, Vector3(9.4, 2.4, -6.7), "martini", "ff6f9c", 1.15)
	bars(m, .4, .5, -6.75, 15, .52, 2.1, ["3b2f78", "4a2f7a", "5a2f74"] if dark else ["6a4fd0", "a04fc0", "ff6f9c"])
	speaker(m, W, Vector3(-9.6, 0, -6.9), .8, "berry")
	speaker(m, W, Vector3(-6.4, 0, -7.0), .62, "berry")
	# a mirror ball that turns slowly
	var b := Kit.grp(m, 0, 5.4, -6.6)
	Kit.paper(b, Kit.ell(1.0, 1.0, 36), Kit.INK)
	Kit.paper(b, Kit.ell(.92, .92, 36), "8a7ac4", Vector3(0, 0, .02))
	for i in 9: Kit.paper(b, Kit.rrect(.26, .26, .06), "c9bdf0" if i % 2 else "6a5aa8", Vector3((i % 3 - 1) * .42, (i / 3 - 1) * .42, .04))
	m.add(b, "swing", .4, .5)
	if not dark:
		for q in [[-3.6, "ff6f9c", 0.0], [0, "ffb81c", 2.0], [3.4, "0fa39a", 4.0]]:
			var l := Kit.grp(m, q[0], .03, 0)
			Kit.add(l, Kit.extrude(Kit.ell(1.5, .95, 30), 0), Kit.flat(q[1], .16), Vector3.ZERO, 1.0, {line = 0.0, rx = -PI / 2})
			m.add(l, "sway", 2.2, .5, q[2])
	return g

## Last Stool: on top of a record player, speakers thumping.
static func hifi(W: Node3D, cam: Camera3D) -> void:
	var g := hall(W, 26, 16, {floor = "b8481c", alt = "ad4018", style = "planks", trim = "ffb81c", open = 1.4})
	Places.lounge(W, cam, 9.4)
	var m := mover(W)
	for q in [["note", -8.3, 3.4, 0.0], ["note", 8.4, 2.6, 2.0], ["note", 12.9, 3.6, 4.0], ["note", -13.0, 2.8, 1.0]]:
		var o := Kit.grp(m, q[1], q[2], -7.6)
		icon(o, q[0], "ffd35c", Vector3.ZERO, .62)
		m.add(o, "bob", .3, 3.8, q[3])
	for d in [-1, 1]:
		speaker(m, W, Vector3(d * 6.2, 0, -8.3), 1.0, "tomato")
		speaker(m, W, Vector3(d * 10.4, 0, -8.5), .85, "berry")
	# the arm rests beside the record
	for q in [[1.25, .5, "8a3a1a"], [.95, .75, "ffb81c"], [.45, 1.0, "fff0d0"]]: Kit.add(g, Kit.lathe([[0, 0], [q[0], 0], [q[0], q[1]], [0, q[1]]], 32), Kit.flat(q[2]), Vector3(10.3, 0, -4.4), 1.0, {line = .003})
	Kit.add(g, Kit.extrude(Kit.bez(-.2, 0, [[.2, 0], [.25, -3.5], [.1, -5.2, -.6, -6.0, -1.4, -6.6], [-1.65, -6.3], [-.9, -5.6, -.3, -4.9, -.2, -3.5]]), .25), "cream", Vector3(10.3, 1.05, -4.4), 1.0, {line = .003, rx = -PI / 2})
	Props.cut(g, Kit.rrect(1.0, .7, .15), "tomato", Vector3(8.75, 1.0, 2.0), .6)
	# the controls: three knobs on one plate, each with its dial marked out
	var lay := func(q: PackedVector2Array, c, p: Vector3, rz := 0.0): Kit.add(g, Kit.extrude(q, 0), Kit.flat(c), p, 1.0, {line = 0.0, rx = -PI / 2, rz = rz})
	lay.call(Kit.rrect(3.2, 8.7, .6), Kit.INK, Vector3(-10.3, .01, 1.6))
	lay.call(Kit.rrect(3.0, 8.5, .5), "ffb81c", Vector3(-10.3, .02, 1.6))
	lay.call(Kit.rrect(2.7, 8.2, .4), "5a1838", Vector3(-10.3, .03, 1.6))
	for i in 3:
		var p := Vector3(-10.3, .04, -1.05 + i * 2.65)
		for k in 9:
			var a := deg_to_rad(225 - k * 33.75)
			lay.call(Kit.rrect(.24, .09, .03), "fff0d0", p + Vector3(cos(a) * 1.13, 0, -sin(a) * 1.13), a)
		Kit.add(g, Kit.lathe([[0, 0], [.88, 0], [.82, .5], [0, .5]], 32), Kit.flat(["c43a10", "c43a10", "c43a10"][i]), p, 1.0, {line = .004})
		lay.call(Kit.ell(.82, .82, 36), Kit.INK, p + Vector3(0, .505, 0))
		lay.call(Kit.ell(.74, .74, 36), "ff8a1f", p + Vector3(0, .51, 0))
		var a: float = [2.2, .9, 1.5][i]
		lay.call(Kit.rrect(.62, .17, .07), "fff0d0", p + Vector3(cos(a) * .36, .52, -sin(a) * .36), a)
	Kit.bake(g)

## Shake It: a tiki hut on the beach.
static func tikibar(W: Node3D) -> void:
	var g := hall(W, 22, 12.4, {floor = "0f8f89", alt = "148079", style = "mat", wall = "a8481c", wall2 = "c4602a", paper = "bamboo", carpet = "d98a3a", carpet2 = "e29a4a", trim = "ffd35c", rim = "8a3a1a"})
	var m := mover(W)
	tiki(W, Vector3(-7.0, 0, -6.6), .92, 0)
	tiki(W, Vector3(7.0, 0, -6.6), .92, 1)
	for x in [-10.4, -4.0, 4.0, 10.4]: torch(m, W, Vector3(x, 0, -6.4), .72)
	# thatch along the top
	for i in 19: Props.cut(g, Kit.poly([[-.95, 1.6], [.95, 1.6], [.7, .1], [.35, .35], [.05, -.15], [-.3, .3], [-.65, .0]]), "mustard", Vector3((i - 9) * 1.55, 4.0, -6.2 - (i % 2) * .12), .1, {inset = .08})
	for x in [-13, 13]: plant(W, Vector3(x, 0, .5), 1.7, 1)
	# a blowfish lamp over the bar
	var f := Kit.grp(m, -2.5, 4.9, -6.4)
	Kit.stick(f, Vector2.ZERO, Vector2(0, -1.4), .03, .03)
	Props.cut(f, spark(1.0, .78, 13), "orange", Vector3(0, -2.2, 0), .3)
	for d in [-1, 1]:
		Kit.paper(f, Kit.ell(.2, .2, 18), "fff0d0", Vector3(d * .32, -2.05, .2))
		Kit.paper(f, Kit.ell(.09, .09, 12), Kit.INK, Vector3(d * .32, -2.05, .22))
	Kit.paper(f, Kit.ell(.16, .1, 14), "8f1030", Vector3(0, -2.45, .2))
	Kit.bake(f)
	m.add(f, "swing", .1, .9)
	Kit.bake(g)

## Conga Line: a dance hall with a little bandstand.
static func dance(W: Node3D) -> void:
	var g := hall(W, 22, 13.0, {floor = "5a1642", alt = "64204c", wall = "2a1250", glow = "b83a6a", wall2 = "2a1250", paper = "none", carpet = "3a0f2a", carpet2 = "451535", trim = "ffb81c", skirt = "a8306a"})
	var m := mover(W)
	# out on the terrace: moon, hills, and half the motel come to watch
	stars(m, Rect2(-15, 3.0, 30, 3.4), -7.35, 24)
	moon(g, Vector3(8.6, 3.7, -7.34), 1.25)
	mesas(g, Vector3(0, .3, -7.3), 2.0, "5a1a50", 4)
	Dress.palm(g, Vector3(-6.2, .6, -7.2), .72, .5, "3a0f3c")
	Dress.palm(g, Vector3(6.2, .6, -7.2), .66, -.5, "3a0f3c")
	crowd(m, -13.5, -4.2, .85, -7.1, "3a0f3c", .62, 7.0, 2)
	crowd(m, 4.4, 13.5, .85, -7.1, "3a0f3c", .62, 7.0, 5)
	lanterns(m, Vector3(-11.8, 5.0, -6.9), Vector3(-3.4, 5.0, -6.9), 5, 1.0, .8)
	lanterns(m, Vector3(3.4, 5.0, -6.9), Vector3(11.8, 5.0, -6.9), 5, 1.0, .8)
	Props.cut(g, Kit.bez(-3.6, 0, [[3.6, 0], [3.5, .8], [-3.5, .85]]), "tomato", Vector3(0, 0, -6.9), 1.2, {inset = .08})
	# bongos that jump to the beat
	for q in [[-1.7, 1.0, "mustard", 0.0], [-.5, .8, "orange", 1.6], [1.4, 1.15, "teal", 3.1]]:
		var b := Kit.grp(m, q[0], .85, -6.6)
		b.scale = Vector3.ONE * q[1]
		Props.cut(b, Kit.bez(-.42, 0, [[.42, 0], [.5, .5, .6, .8, .56, 1.25], [-.56, 1.25], [-.6, .8, -.5, .5, -.42, 0]]), q[2], Vector3.ZERO, .4, {inset = .06})
		Kit.paper(b, Kit.rrect(1.2, .2, .1), "fff0d0", Vector3(0, 1.24, .22))
		Kit.bake(b)
		m.add(b, "pulse", .1, 7.0, q[3])
	for x in [-13.4, 13.4]: plant(W, Vector3(x, 0, .5), 1.6, 0)
	Kit.bake(g)

## The whole desert painted on one sheet, square to the camera. 24 wide and 13.5 high, whatever the camera.
static func vista(par: Node, cam: Camera3D, far: float, c: Dictionary) -> Node3D:
	var b := Kit.grp(par)
	face(b, cam, far)
	var y: float = c.get("line", 0.0)
	tone(b, slab(-24, -16, 24, 16), c.top, c.low, y, y + 7.0)
	var m := mover(b)
	stars(m, Rect2(-12, y + 2.2, 24, 4.6), .05, 26)
	if c.get("full", false):
		Kit.paper(b, Kit.ell(3.5, 3.5, 64), c.moon, Vector3(c.at[0], c.at[1], .1))
		for q in [[-1.3, .9, .62], [.9, 1.7, .36], [.6, -.7, .8], [-1.5, -1.2, .3]]: Kit.paper(b, Kit.ell(q[2], q[2] * .92, 28), c.dent, Vector3(c.at[0] + q[0], c.at[1] + q[1], .12))
	else: moon(b, Vector3(c.at[0], c.at[1], .1), 1.7, c.moon)
	for q in c.get("clouds", []): cloud(m, Vector3(q[0], q[1], .16), q[2], c.cloud, 16, q[3])
	Kit.paper(b, Kit.poly([[-24, -16], [-24, y + 2.6], [-9.6, y + 2.6], [-9, y + 1.8], [-6.4, y + 1.7], [-5.2, y + .3], [5.2, y + .3], [6.4, y + 1.6], [9.0, y + 1.7], [9.6, y + 2.8], [24, y + 2.9], [24, -16]]), c.hill, Vector3(0, 0, .3))
	Kit.paper(b, Kit.poly([[-24, -16], [-24, y + .5], [-8, y + .4], [2, y + .15], [12, y + .45], [24, y + .5], [24, -16]]), c.land, Vector3(0, 0, .4))
	if c.has("road"):
		car(m, Vector3(0, y + .1, .5), .5, c.road[0], 13, 1.5)
		car(m, Vector3(6, y - .15, .55), .6, c.road[1], 13, -1.1)
	for q in c.get("cacti", []): cactus(b, Vector3(q[0], q[1], .6), q[2], c.green)
	return b

## Square to the camera, and as wide as the picture.
static func face(b: Node3D, cam: Camera3D, far: float) -> void:
	var v := cam.get_viewport().get_visible_rect().size
	var high := 2 * far * tan(deg_to_rad(cam.fov / 2))
	b.global_transform = cam.global_transform * Transform3D(Basis(), Vector3(0, 0, -far))
	b.scale = Vector3.ONE * maxf(high / 13.5, high * v.x / v.y / 24.0)

const DUSK := {top = "0b3346", low = "3a9a84", moon = "dff0a0", dent = "c4dc84", full = true, at = [0.0, 3.4], hill = "14535c", land = "0c3b48", cloud = "57b096", line = .7,
	clouds = [[-7.0, 4.6, .8, .3], [6.5, 3.6, .65, .4]], cacti = [[-10.2, .4, 1.15], [10.0, .3, 1.3], [-4.6, .7, .55]], green = ["1f6a56", "0a2f3c"]}
const LATE := {top = "32124a", low = "7a2458", moon = "ffe9a8", at = [-7.6, 3.6], hill = "5a1a50", land = "3d1240", line = -1.6, road = ["8f1f5a", "c4402a"],
	cacti = [[-9.4, -2.1, 1.0], [9.6, -2.2, 1.2], [6.4, -1.8, .55]], green = ["2f7a4a", "1f3a4a"]}

## Tray Chic: a round table in a striped cloth, out under the night. Gives back what must stay square to the camera.
static func waiter(W: Node3D, cam: Camera3D, reach: float) -> Array:
	var b := vista(W, cam, reach + 30, LATE)
	Places.garden_party(b)
	# a round table in a striped cloth, on one stout leg
	var g := Kit.grp(W)
	Kit.add(g, Kit.lathe([[0, -14], [.75, -14], [.6, -6.2], [0, -6.2]], 30), "wood", Vector3.ZERO, 1.0, {line = .004})
	Kit.add(g, Kit.lathe([[0, -5.9], [3.75, -5.9], [3.2, -2.95], [3.05, -2.8], [0, -2.8]], 56), Kit.flat("fff0d0"), Vector3.ZERO, 1.0, {line = .004})
	# the knob the tray balances on. The table is small and low enough that the tray can never touch it
	Kit.add(g, Kit.lathe([[0, -2.9], [1.15, -2.9], [1.0, -2.3], [.55, -1.6], [.42, -.9], [.3, -.62], [0, -.55]], 30), "mustard", Vector3.ZERO, 1.0, {line = .004})
	var n := 16
	for i in n:
		var a := i * TAU / n
		var s_ := Kit.grp(g, 0, 0, 0)
		s_.rotation.y = a
		# the stripes follow the slope of the cloth
		var q := Kit.grp(s_, 0, -2.95, 3.22)
		q.rotation.x = -atan2(.55, 2.95)
		Kit.paper(q, Kit.poly([[-.32, 0], [.32, 0], [.37, -3.0], [-.37, -3.0]]), "f03a22")
		# and it ends in a row of scallops
		var e := Kit.grp(s_, 0, -5.85, 3.72)
		Props.cut(e, Kit.bez(-.8, .12, [[.8, .12], [.8, 0], [.7, -.62, -.7, -.62, -.8, 0]]), "mustard", Vector3.ZERO, .1, {inset = .05, line = .004})
	Kit.bake(g)
	return [[b, reach + 30]]

## Bar Slide: a roadside diner at night.
static func diner(g: Node3D, W: Node3D) -> void:
	Kit.paper(g, Kit.poly([[-40, -40], [40, -40], [40, 20], [-40, 20]]), "0b4a58", Vector3(0, 0, -7))
	scatter(g, Rect2(-15, -9.5, 30, 7.0), 24, ["0e5564"], func(p): return Vector3(p.x, p.y, -6.9), false, .9, 31)
	# one long window over the back counter
	Props.cut(g, Kit.bez(-13.6, .2, [[13.6, .2], [13.9, 1.5, 13.8, 3.6, 13.2, 4.7], [5, 5.0, -5, 5.0, -13.2, 4.7], [-13.8, 3.6, -13.9, 1.5, -13.6, .2]]), "tomato", Vector3(0, .3, -6.8), .3, {inset = .1})
	Kit.add(g, Kit.extrude(Kit.bez(-13.0, .7, [[13.0, .7], [13.2, 1.6, 13.1, 3.3, 12.7, 4.3], [5, 4.6, -5, 4.6, -12.7, 4.3], [-13.1, 3.3, -13.2, 1.6, -13.0, .7]]), 0), Kit.tone("2a1250", "8a2f6a", 1.6, 4.4), Vector3(0, .3, -6.62), 1.0, {line = 0.0})
	moon(g, Vector3(3.4, 4.0, -6.61), .55)
	for q in [[-10.6, .55], [-2.0, .4], [10.9, .6]]: cactus(g, Vector3(q[0], 1.6, -6.57), q[1], ["1f5a4a", "1f3a4a"])
	Kit.paper(g, Kit.poly([[-13.0, .7], [13.0, .7], [13.1, 1.7], [9, 1.8], [7.8, 2.9], [5.2, 2.9], [4.4, 1.8], [-3, 1.6], [-4, 2.5], [-7.4, 2.6], [-8.6, 1.7], [-13.1, 1.6]]), "4f1f66", Vector3(0, .3, -6.6))
	Kit.paper(g, Kit.rrect(26, .75, .1), "2a1240", Vector3(0, 1.35, -6.58))
	var m := mover(W)
	stars(m, Rect2(-12, 3.2, 24, 1.4), -6.57, 18)
	car(m, Vector3(-4, 1.25, -6.5), .62, "ff6f9c", 12.0, 1.7)
	car(m, Vector3(5, 1.0, -6.45), .72, "ffb81c", 12.0, -1.3)
	for x in [-8.6, 8.6]: Props.cut(g, Kit.rrect(.35, 4.6, .1), "tomato", Vector3(x, 2.7, -6.4), .2, {inset = .05})
	for x in [-6.2, 6.2]: pendant(m, Vector3(x, 6.6, -4.2), 2.0, "mustard", .9)

# ---------- the places: seen from the front ----------

## Tipsy Tower: starts by the motel pool and climbs past the clouds.
static func sky(g: Node3D, W: Node3D) -> void:
	for q in [[-20, 5.2, "f5a04a"], [5.2, 9.0, "ee7a3a"], [9.0, 13.0, "d9573a"], [13.0, 17.5, "a83a56"], [17.5, 60, "5a2468"]]:
		Kit.paper(g, Kit.poly([[-40, q[0]], [40, q[0]], [40, q[1]], [-40, q[1]]]), q[2], Vector3(0, 0, -9))
		if q[1] < 50: Kit.paper(g, Kit.bez(-24, q[1] - .1, [[24, q[1] - .1], [16, q[1] + 1.1, 8, q[1] - .3, 0, q[1] + .5], [-8, q[1] + 1.2, -16, q[1], -24, q[1] - .1]]), q[2], Vector3(0, 0, -8.96))
	Kit.paper(g, Kit.ell(3.7, 3.7, 60), "ffd35c", Vector3(0, 5.4, -8.9))
	Kit.paper(g, Kit.poly([[-30, -20], [-30, 3.6], [-14, 3.9], [-12.4, 2.4], [-8, 2.3], [-6.4, .2], [6, .1], [7.4, 1.9], [11.6, 2.2], [13, 4.0], [30, 3.8], [30, -20]]), "b8412c", Vector3(0, 0, -8.7))
	Kit.paper(g, Kit.ell(4.5, 4.5, 60), "ffc85a", Vector3(0, 5.4, -8.95), {a = .45})
	blocks(g, -11.5, -5.4, 1.2, .5, 1.5, "93302f", "ffc56a", -8.68, 4)
	blocks(g, 6.4, 12.6, 1.0, .5, 1.3, "93302f", "ffc56a", -8.68, 7)
	Kit.paper(g, Kit.poly([[-30, -20], [-30, 1.8], [-12, 1.6], [-7, .9], [0, .6], [7, 1.0], [12, 1.5], [30, 1.7], [30, -20]]), "a3372c", Vector3(0, 0, -8.6))
	Dress.motel(g, Vector3(-1.0, -1.6, -8.5), 1.15)
	Kit.paper(g, Kit.poly([[-30, -20], [30, -20], [30, -.6], [-30, -.5]]), "8a2a2a", Vector3(0, 0, -8.4))
	Kit.paper(g, Kit.ell(9, 1.5, 48), "fff0d0", Vector3(0, -2.6, -8.3))
	Kit.paper(g, Kit.ell(8.5, 1.25, 48), "2fb5b5", Vector3(0, -2.6, -8.28))
	for i in 5: Kit.paper(g, Kit.rrect(1.5, .07, .03), "7fdcd4", Vector3((i - 2) * 2.9, -2.6 + (i % 2) * .5 - .2, -8.26))
	for q in [[-7.6, "f03a22"], [-10.2, "ffb81c"], [7.4, "18a8a2"], [10.1, "ff8fb4"]]:
		Kit.paper(g, slab(-.05, -2.4, .05, .3), "fff0d0", Vector3(q[0], 0, -8.24))
		Kit.paper(g, Kit.bez(-1.15, .1, [[-.9, .75, .9, .75, 1.15, .1]]), q[1], Vector3(q[0], 0, -8.22))
		Kit.paper(g, Kit.bez(-.34, .1, [[-.28, .72, .28, .72, .34, .1]]), "fff0d0", Vector3(q[0], 0, -8.21))
		Kit.paper(g, Kit.poly([[-1.0, -2.35], [.5, -2.35], [1.1, -1.8], [1.0, -1.7], [.45, -2.2], [-1.0, -2.2]]), "fff0d0", Vector3(q[0], 0, -8.2))
	for d in [-1, 1]: Dress.palm(g, Vector3(d * 12.2, -1.5, -8.2), 1.35, -.4 * d, "6b1f2c")
	var m := mover(W)
	cloud(m, Vector3(-9, 6.6, -8.0), 1.3, "ffc078", 16, .3)
	cloud(m, Vector3(5, 9.6, -7.9), 1.6, "ffa86a", 16, .22)
	cloud(m, Vector3(-3, 12.4, -7.8), 1.3, "e8785a", 16, -.3)
	cloud(m, Vector3(9, 14.4, -7.7), 1.7, "c8587a", 16, .2)
	stars(m, Rect2(-13, 15.5, 26, 10), -8.6, 30, "ffe9a8", 1.5)
	# a balloon, and higher up something less explainable
	var b := Kit.grp(m, -4.2, 8.6, -7.6)
	Props.cut(b, Kit.bez(-.4, -1.3, [[.4, -1.3], [1.5, .1, 1.5, 1.9, 0, 1.9], [-1.5, 1.9, -1.5, .1, -.4, -1.3]]), "tomato", Vector3.ZERO, .2)
	Kit.paper(b, Kit.bez(-.12, -1.25, [[.12, -1.25], [.55, .1, .55, 1.85, 0, 1.87], [-.55, 1.85, -.55, .1, -.12, -1.25]]), "ffd35c", Vector3(0, 0, .14))
	Props.cut(b, Kit.poly([[-.35, -2.2], [.35, -2.2], [.4, -1.7], [-.4, -1.7]]), "wood", Vector3.ZERO, .2, {inset = .03})
	Kit.bake(b)
	m.add(b, "bob", .35, .6)
	var u := Kit.grp(m, 4.0, 14.6, -7.5)
	Props.cut(u, Kit.bez(-.7, .1, [[.7, .1], [.7, .95, -.7, .95, -.7, .1]]), "aqua", Vector3.ZERO, .2, {inset = .05})
	Props.cut(u, Kit.bez(-1.9, 0, [[-1.2, .45, 1.2, .45, 1.9, 0], [1.2, -.5, -1.2, -.5, -1.9, 0]]), "mustard", Vector3(0, 0, .1), .2, {inset = .06})
	for i in 4: Kit.paper(u, Kit.ell(.12, .12, 12), "f03a22", Vector3((i - 1.5) * .7, -.03, .22))
	Kit.bake(u)
	m.add(u, "sway", 1.6, .5)

## Bar Fight: above the motel at sundown, neon coming on.
static func rooftop(W: Node3D) -> void:
	var bg := Kit.grp(W, 0, 0, -8)
	tone(bg, slab(-50, -25, 50, 40), "c8402e", "f08a42", 2.0, 10.5, Vector3(0, 0, -3))
	for q in [[1.6, "f5a04a"]]: Kit.paper(bg, Kit.bez(-26, -20, [[26, -20], [26, q[0]], [17, q[0] + 1.2, 8, q[0] - .5, 0, q[0] + .3], [-9, q[0] + 1.1, -17, q[0] - .3, -26, q[0] + .4]]), q[1], Vector3(0, 0, -2.95 + q[0] * -.005 + .03))
	Kit.paper(bg, Kit.ell(5.6, 5.6, 64), "ffc85a", Vector3(0, 4.4, -2.5))
	Kit.paper(bg, Kit.poly([[-50, -25], [-50, 1.6], [-13, 1.8], [-11.6, .6], [-7, .4], [-5.5, -1.4], [6, -1.4], [7.6, .2], [12, .5], [13.4, 2.1], [50, 2.0], [50, -25]]), "bb3f29", Vector3(0, 0, -2.4))
	Kit.paper(bg, Kit.poly([[-50, -25], [-50, -2.6], [50, -2.2], [50, -25]]), "9c2f27", Vector3(0, 0, -2.3))
	var m := mover(W)
	cloud(m, Vector3(-9, 7.2, -10.3), 1.5, "f7a65a", 19, .35)
	cloud(m, Vector3(4, 5.6, -10.25), 1.1, "f9b56a", 19, .5)
	car(m, Vector3(-6, -3.2, -10.1), .9, "5a1a2c", 20, 2.2)
	car(m, Vector3(9, -3.9, -10.0), 1.1, "4a1226", 20, -1.7)
	road_sign(m, Vector3(-12.2, 3.6, -9.4), .88, "martini", "teal")
	crowd(m, -15.0, -8.0, -4.3, -9.0, "5a1a2c", .8, 5.0, 3)
	crowd(m, 8.2, 15.0, -4.3, -9.0, "5a1a2c", .8, 5.0, 6)
	# a water tower
	for x in [-1.0, 0, 1.0]: Kit.stick(bg, Vector2(11.6 + x * 1.3, -8), Vector2(11.6 + x * .9, 2.6), .1, .1, "5a162c", -2.0)
	Kit.paper(bg, Kit.bez(-1.7, 2.5, [[1.7, 2.5], [1.75, 4.9], [1.2, 5.6, .4, 6.1, 0, 6.3], [-.4, 6.1, -1.2, 5.6, -1.75, 4.9]]), "72232c", Vector3(11.6, 0, -1.9))
	Kit.paper(bg, Kit.rrect(3.6, .22, .05), "5a162c", Vector3(11.6, 4.85, -1.88))
	cactus(bg, Vector3(-7.6, -4.5, -1.8), 1.0, ["7a2a30", "72232c"])
	Kit.bake(bg)

## Bar Crawl: the strip, all signs and passing headlights.
static func strip(par: Node3D, cam: Vector3) -> void:
	Dress.desert(par, cam, Vector3(0, 6.5, 4.4))
	var s := Dress.sheet(par, cam, -24)
	var m := mover(s)
	road_sign(m, Vector3(14.2, 3.2, 0), .9, "martini", "berry")
	var e := mover(Dress.sheet(par, cam, -30))
	car(e, Vector3(-3, 1.0, 0), .9, "5a162c", 24, 2.4)
	car(e, Vector3(10, .4, .1), 1.1, "4a1226", 24, -1.8)

## Keg King: the brewery under the bar.
static func brewery(W: Node3D) -> void:
	var bg := Kit.grp(W, 0, 0, -5)
	tone(bg, slab(-40, -20, 40, 30), "6a1c1c", "b8451f", 0, 9.5, Vector3(0, 0, -1))
	var r := rng(12)
	for i in 26: Kit.paper(bg, Kit.rrect(r.randf_range(1.6, 2.4), .8, .25), "96321e", Vector3(r.randf_range(-14, 14), r.randf_range(-3, 10), -.95))
	for d in [-1, 1]:
		var a := Kit.grp(bg, d * 9.4, 2.2, 0)
		Kit.paper(a, Kit.bez(-3.5, -7, [[3.5, -7], [3.5, 1], [3.4, 5.2, -3.4, 5.2, -3.5, 1]]), "c4602a", Vector3(0, 0, -.1))
		Kit.paper(a, Kit.bez(-3.1, -7, [[3.1, -7], [3.1, 1], [3.0, 4.6, -3.0, 4.6, -3.1, 1]]), "3a0f22")
		barrel(a, Vector3(-1.45, -2.9, .1), 1.35, "7d2a1c", "a8481c")
		barrel(a, Vector3(1.45, -2.9, .1), 1.35, "7d2a1c", "a8481c")
		barrel(a, Vector3(0, -.4, .16), 1.35, "8a3020", "b8541f")
	# copper kettles with a pipe across the top
	for d in [-1, 1]: Props.cut(bg, Kit.bez(-1.5, -4, [[1.5, -4], [1.9, -1, 1.9, 1.2, .5, 2.4], [.4, 8.4], [-.4, 8.4], [-.5, 2.4], [-1.9, 1.2, -1.9, -1, -1.5, -4]]), ["a8502a", "6a2418"], Vector3(d * 4.4, 1.2, -.2), .4, {inset = .1})
	Kit.paper(bg, Kit.rrect(9.6, .7, .3), "a84a1c", Vector3(0, 8.6, -.1))
	for d in [-1, 1]:
		Kit.paper(bg, Kit.ell(.62, .62, 28), Kit.INK, Vector3(d * 4.4, 2.0, .12))
		Kit.paper(bg, Kit.ell(.52, .52, 28), "f7c777", Vector3(d * 4.4, 2.0, .14))
	Kit.bake(bg)
	var m := mover(W)
	for d in [-1, 1]:
		var h := Kit.grp(m, d * 4.4, 2.0, -4.8)
		Kit.paper(h, Kit.poly([[-.05, -.1], [.05, -.1], [.02, .42], [-.02, .42]]), "f03a22")
		m.add(h, "swing", .9, 1.6 + d * .4)
	for i in 6: puff(m, Vector3((-4.4 if i % 2 else 4.4) + (i % 3 - 1) * .35, 5.2, -5.35), .75, "d9743a", 4.4, .16, i / 6.0)
	for x in [-9.4, 9.4]: pendant(m, Vector3(x, 9.6, -4.4), 2.2, "mustard", .85)
	# something is living behind the barrels
	for q in [[-9.4, -.5, 0.0], [10.6, -2.4, .9]]:
		var e := Kit.grp(m, q[0], q[1] + 3.6, -4.95)
		for d in [-1, 1]:
			Kit.paper(e, Kit.ell(.15, .17, 14), "ffe9a8", Vector3(d * .2, 0, 0))
			Kit.paper(e, Kit.ell(.06, .08, 10), Kit.INK, Vector3(d * .2 + .03, 0, .02))
		m.add(e, "blink", 0, .37, q[2])

## Top Shelf: three walls worth climbing. Things hang on them, but only in quiet tones.
static func climb(W: Node3D, k: int, high: float) -> void:
	var bg := Kit.grp(W, 0, 0, -3)
	var c: Array = [["0b5560", "0f616d", "08434e", "17747e"], ["5a1a3a", "672244", "3f1029", "7d2f55"], ["a83a1a", "b5451f", "842a16", "c4602a"]][k]
	Kit.paper(bg, Kit.poly([[-40, -20], [40, -20], [40, 90], [-40, 90]]), c[0], Vector3(0, 0, -1))
	# the back bar of a giant: bottles as big as houses, and windows onto the night
	for i in int(high / 7.0) + 3:
		var y := -2.0 + i * 7.0
		if i % 2 == 0:
			Kit.paper(bg, Kit.rrect(20.4, .34, .1), c[2], Vector3(0, y, -.9))
			for j in 5:
				var b := Kit.grp(bg, -7.6 + j * 3.8, y + .15, -.92)
				b.scale = Vector3.ONE * 1.62
				var sh := Props.shape((i * 3 + j * 7 + k) % 10)
				Kit.paper(b, sh, c[1])
				Kit.paper(b, Kit.poly([[-.36, .4], [.36, .38], [.36, 1.1], [-.36, 1.12]]), c[0], Vector3(0, 0, .02))
		else:
			for d in [-1, 1]:
				var win := Kit.bez(-2.7, 0, [[2.7, 0], [2.7, 3.0], [2.6, 5.4, -2.6, 5.4, -2.7, 3.0]])
				Kit.paper(bg, win, c[2], Vector3(d * 5.2, y, -.93), {s = 1.1})
				Kit.paper(bg, win, "2a1650", Vector3(d * 5.2, y + .3, -.92))
				Kit.paper(bg, Kit.poly([[-2.7, 0], [2.7, 0], [2.7, .9], [1.6, 1.0], [1.2, 1.7], [-.4, 1.7], [-.8, .8], [-2.7, .7]] if (i / 2 + (d + 1) / 2) % 2 else [[-2.7, 0], [2.7, 0], [2.7, 1.5], [1.4, 1.4], [.9, .6], [-1.2, .6], [-1.6, 1.2], [-2.7, 1.2]]), "43205f", Vector3(d * 5.2, y + .3, -.91))
				if (i / 2 + (d + 1) / 2) % 2: moon(bg, Vector3(d * 5.2 - .5, y + 3.3, -.9), .8, "b89a78")
				Kit.paper(bg, Kit.rrect(.16, 5.0, .05), c[2], Vector3(d * 5.2, y + 2.6, -.89))
	for d in [-1, 1]:
		Kit.add(bg, Kit.extrude(Kit.poly([[-.7, -20], [.7, -20], [.7, 90], [-.7, 90]]), .8), Kit.flat("8a3a1a"), Vector3(d * 11.2, 0, 2), 1.0, {line = .003})
		Kit.paper(bg, Kit.poly([[-.3, -20], [-.1, -20], [-.1, 90], [-.3, 90]]), "c4602a", Vector3(d * 11.2, 0, 2.45))
		for i in 12: Props.cut(bg, spark(.55, .4, 8), "mustard", Vector3(d * 11.2, 2 + i * 6.4, 2.55), .1, {inset = .05})
	Kit.bake(bg)
	var m := mover(W)
	for i in int(high / 14.0) + 2:
		for d in [-1, 1]: stars(m, Rect2(d * 5.2 - 2.2, 5.0 + i * 14.0 + 2.6, 4.4, 1.9), -3.87, 9, "a88a90", .9, 5 + i * 2 + d)

# ---------- the places: behind the bar ----------
static func _sky(root: Node, cam: Vector3, a: String, b: String) -> void:
	Dress.desert_sky(root, cam, a, b)

## Last Call: the same desert, long after dark.
static func night(root: Node, cam: Vector3) -> void:
	_sky(root, cam, "32124a", "7a2458")
	var s := Dress.sheet(root, cam, -56)
	var bite := PackedVector2Array()
	for q in Kit.ell(1.6, 1.6, 56): bite.append(q + Vector2(.75, .3))
	for q in Geometry2D.clip_polygons(Kit.ell(1.75, 1.75, 56), bite): Kit.paper(s, q, "ffe9a8", Vector3(-3.3, 5.0, 0))
	stars(mover(s), Rect2(-11, 3.4, 22, 5), .05, 26)
	var b := Dress.sheet(root, cam, -48)
	Kit.paper(b, Kit.poly([[-30, -4], [-30, 4.0], [-10, 4.0], [-9.4, 3.1], [-6.6, 3.1], [-5.2, 1], [5.4, 1.0], [6.8, 2.7], [9.2, 2.9], [9.8, 4.0], [30, 4.2], [30, -4]]), "5a1a50")
	var g := Dress.sheet(root, cam, -40)
	Kit.paper(g, Kit.poly([[-32, -6], [-32, 1.4], [-9, 1.25], [2, 1.1], [12, 1.4], [32, 1.5], [32, -6]]), "3d1240")
	var m := mover(Dress.sheet(root, cam, -34))
	car(m, Vector3(0, 1.0, 0), .55, "8f1f5a", 13, 1.5)
	car(m, Vector3(6, .75, .1), .65, "c4402a", 13, -1.1)
	var sh := mover(Dress.sheet(root, cam, -55))
	var st := Kit.grp(sh, 7.5, 8.2, .1)
	Kit.paper(st, Kit.poly([[0, 0], [1.6, .66], [1.62, .74], [0, .1]]), "ffe9a8")
	Kit.paper(st, spark(.24, .07), "ffe9a8", Vector3(0, .05, 0))
	sh.add(st, "streak", 0, 1.0, 3.0)
	cactus(Dress.sheet(root, cam, -38), Vector3(4.4, 1.0, 0), .62, ["2a5a52", "1f3a4a"])
	for q in [[-9.0, .3, .95], [8.4, .2, 1.1]]: cactus(Dress.sheet(root, cam, -26), Vector3(q[0], q[1], 0), q[2], ["2f7a4a", "1f3a4a"])

## The Usual: an all night diner, with the cook at work behind the hatch.
static func kitchen(root: Node, cam: Vector3) -> void:
	var g := Dress.sheet(root, cam, -12)
	tone(g, slab(-40, -20, 40, 30), "0a5f62", "1fa399", 1.0, 7.4)
	for i in 34: for k in 2: if (i + k) % 2: Kit.paper(g, slab(-.3, -.3, .3, .3), "fff0d0" if k else "f03a22", Vector3((i - 16.5) * .6, 1.35 + k * .6, .05))
	Kit.paper(g, Kit.poly([[-40, -20], [40, -20], [40, 1.0], [-40, 1.05]]), "0b6562", Vector3(0, 0, .04))
	# the hatch
	Props.cut(g, Kit.bez(-4.6, 1.7, [[4.6, 1.65], [4.8, 3, 4.75, 4.6, 4.4, 5.3], [1.5, 5.6, -1.5, 5.6, -4.4, 5.35], [-4.8, 4.6, -4.8, 3, -4.6, 1.7]]), "orange", Vector3(0, 0, .2), .3, {inset = .1})
	Kit.paper(g, Kit.bez(-4.2, 2.1, [[4.2, 2.05], [4.35, 3.1, 4.3, 4.4, 4.05, 4.95], [1.4, 5.2, -1.4, 5.2, -4.05, 5.0], [-4.35, 4.4, -4.35, 3.1, -4.2, 2.1]]), "ffc85a", Vector3(0, 0, .4))
	Kit.paper(g, Kit.poly([[-4.2, 2.08], [4.2, 2.05], [4.25, 2.7], [-4.25, 2.7]]), "f5a04a", Vector3(0, 0, .42))
	var m := mover(g)
	# only the chef's hat shows, going back and forth
	var h := Kit.grp(m, 0, 2.7, .44)
	Kit.paper(h, Kit.bez(-.55, 0, [[.55, 0], [.55, .6], [1.1, .7, 1.0, 1.7, .4, 1.5], [.2, 1.9, -.3, 1.9, -.45, 1.5], [-1.1, 1.6, -1.1, .7, -.55, .6]]), "fff6e0")
	Kit.paper(h, Kit.poly([[-.55, 0], [.55, 0], [.55, .22], [-.55, .22]]), "f0c890", Vector3(0, 0, .01))
	m.add(h, "sway", 2.6, .55)
	# order slips on the rail
	Kit.paper(g, Kit.rrect(8.6, .1, .04), "2a1024", Vector3(0, 5.0, .5))
	Kit.trim(g)
	for i in 5:
		var t := Kit.grp(m, -3.0 + i * 1.5, 5.0, .52)
		Kit.paper(t, Kit.poly([[-.3, 0], [.3, 0], [.28, -.85], [.1, -.75], [-.1, -.88], [-.3, -.78]]), "fff0d0")
		for k in 2: Kit.paper(t, Kit.rrect(.36, .06, .02), "c4602a", Vector3(0, -.25 - k * .2, .01))
		m.add(t, "swing", .08, 1.3, i * 1.7)
	# steam from the hatch, and pans that swing when the cook walks into them
	for i in 3: puff(m, Vector3(-2.6 + i * 2.6, 3.0, .46), .42, "ffe0a0", 1.9, .2, i * .37)
	for d in [-1, 1]:
		Kit.paper(g, Kit.rrect(4.0, .12, .05), "2a1024", Vector3(d * 7.6, 5.35, .1))
		for i in 3:
			var pan := Kit.grp(m, d * 7.6 + (i - 1) * 1.25, 5.35, .15)
			Kit.stick(pan, Vector2.ZERO, Vector2(0, -.95), .06, .08, "2a1024")
			Props.cut(pan, Kit.ell(.5 - .07 * i, .5 - .07 * i, 28), ["orange", "mustard", "tomato"][i], Vector3(0, -1.35, 0), .1, {inset = .06, line = .0024})
			m.add(pan, "swing", .09, 1.5, i * 1.1 + d)

## Perfect Pour: afternoon by the pool.
static func pool(root: Node, cam: Vector3) -> void:
	_sky(root, cam, "f7a24a", "ffc878")
	var s := Dress.sheet(root, cam, -56)
	Kit.paper(s, Kit.ell(2.6, 2.6, 64), "fff0c0", Vector3(6.4, 7.0, 0))
	var c := mover(Dress.sheet(root, cam, -52))
	cloud(c, Vector3(-7, 6.6, 0), 1.0, "ffe3ae", 16, .3)
	cloud(c, Vector3(3, 5.6, .1), .8, "ffdca0", 16, .45)
	# a long pink motel
	var g := Dress.sheet(root, cam, -40)
	Kit.paper(g, Kit.poly([[-30, -4], [-30, 2.6], [-14, 3.2], [-9, 2.2], [10, 2.0], [14, 3.4], [30, 2.8], [30, -4]]), "d9703a")
	Kit.paper(g, Kit.poly([[-9.5, 0], [9.5, 0], [9.5, 3.2], [-9.5, 3.2]]), "e86a5a", Vector3(0, 0, .1))
	Kit.paper(g, Kit.bez(-10.2, 3.6, [[-5, 3.0, 5, 3.0, 10.2, 3.8], [10.2, 3.4], [5, 2.7, -5, 2.7, -10.2, 3.2]]), "8f2a3a", Vector3(0, 0, .12))
	for i in 7:
		Kit.paper(g, Kit.poly([[-.5, 0], [.5, 0], [.5, 1.9], [-.5, 1.9]]), "fff0d0" if i % 2 else "0f8f89", Vector3(-7.8 + i * 2.6, .5, .14))
		if i % 2: Kit.paper(g, Kit.poly([[-.4, .7], [.4, .7], [.4, 1.7], [-.4, 1.7]]), "8f2a3a", Vector3(-7.8 + i * 2.6, .5, .16))
	var p := Dress.sheet(root, cam, -20)
	Kit.paper(p, Kit.poly([[-30, -6], [30, -6], [30, 1.35], [-30, 1.35]]), "ffe3ae")
	Kit.paper(p, Kit.bez(-10.5, .55, [[-10, 1.3, -4, 1.1, 0, 1.12], [5, 1.1, 10, 1.35, 10.6, .5], [10.6, -3], [-10.5, -3]]), "2fb5b5", Vector3(0, 0, .1))
	var m := mover(p)
	for q in [[-5.0, "f03a22", 0.0], [2.6, "ffb81c", 2.0], [7.2, "ff6f9c", 4.0]]:
		var f := Kit.grp(m, q[0], .72, .2)
		Kit.paper(f, Kit.ell(.85, .24, 30), q[1])
		Kit.paper(f, Kit.ell(.42, .1, 24), "1f9a9c", Vector3(0, .03, .02))
		m.add(f, "sway", .7, .4, q[2])
	for x in [-11.6, 11.6]: Dress.palm(Dress.sheet(root, cam, -16), Vector3(x, -1, 0), 1.25, .4 if x < 0 else -.4, "8f2a3a")

## A sheet square to the camera, right at the back, and something to move what is on it. 24 wide, 13.5 high, middle at 0.
static func back(W: Node3D, cam: Camera3D, sky: Array, y: float, far := 90.0) -> Array:
	var b := Kit.grp(W)
	face(b, cam, far)
	tone(b, slab(-24, -16, 24, 16), sky[0], sky[1], y, y + sky[2])
	return [b, mover(b)]

## A run of ground across the back sheet.
static func rise(b: Node3D, pts: Array, c: String, z: float) -> void:
	var p := PackedVector2Array([Vector2(-24, -16)])
	for q in pts: p.append(Vector2(q[0], q[1]))
	p.append(Vector2(24, -16))
	Kit.paper(b, p, c, Vector3(0, 0, z))

## A palm for the back sheet: a leaning trunk and seven fronds.
static func far_palm(b: Node3D, x: float, y: float, k: float, lean := .4, c := "8f2a3a", z := .5) -> void: Dress.palm(b, Vector3(x, y, z), k, lean, c)

## Pool Sharks: the motel's patio at the end of the day. Two floors of rooms round the pool, a high board, the hills behind.
static func motor_court(W: Node3D, cam: Camera3D) -> void:
	var q := back(W, cam, ["ef7a3c", "ffc878", 5.0], 3.4)
	var b: Node3D = q[0]
	var m: Mover = q[1]
	Kit.paper(b, Kit.ell(2.0, 2.0, 56), "fff0c0", Vector3(-4.6, 5.3, .1))
	cloud(m, Vector3(-7.6, 6.0, .14), .8, "ffe0a6", 15, .25)
	cloud(m, Vector3(5.2, 5.4, .16), .62, "ffd694", 15, .4)
	rise(b, [[-24, 4.6], [-11, 4.7], [-10.2, 3.9], [-7, 3.8], [-6, 2.8], [5.8, 2.8], [7.4, 4.2], [10.4, 4.3], [11.2, 5.0], [24, 5.0]], "e27a3e", .2)
	rise(b, [[-24, 3.4], [-13, 3.5], [-6, 2.9], [3, 3.1], [9, 3.6], [24, 3.4]], "cf5f36", .22)
	# the rooms, on two floors, with a walkway along the upper one
	var h := Kit.grp(b, 2.6, 2.1, .3)
	Kit.paper(h, slab(-6.4, -1, 6.0, 2.5), "e2604e")
	Kit.paper(h, slab(-6.4, -1, 6.0, .95), "c94a44", Vector3(0, 0, .01))
	Kit.paper(h, Kit.bez(-7.0, 2.95, [[-3, 2.55, 3, 2.55, 6.7, 3.1], [6.7, 2.75], [3, 2.25, -3, 2.25, -7.0, 2.55]]), "8f2a3a", Vector3(0, 0, .03))
	for f in 2: for i in 6:
		var x := -5.5 + i * 2.0
		Kit.paper(h, slab(-.32, 0, .32, .98), "fff0d0" if (i + f) % 2 else "0f8f89", Vector3(x, f * 1.2 - .3, .04))
		Kit.paper(h, slab(-.4, 0, .4, .56), "ffd98a", Vector3(x + .95, f * 1.2 + .06, .04))
		Kit.paper(h, slab(-.03, 0, .03, .56), "8f2a3a", Vector3(x + .95, f * 1.2 + .06, .05))
	Kit.paper(h, slab(-6.7, .8, 6.3, .93), "8f2a3a", Vector3(0, 0, .06))
	for i in 27: Kit.paper(h, slab(-.022, .9, .022, 1.24), "8f2a3a", Vector3(-6.55 + i * .488, 0, .06))
	Kit.paper(h, slab(-6.7, 1.22, 6.3, 1.29), "8f2a3a", Vector3(0, 0, .07))
	# the high board, with its ladder
	var d := Kit.grp(b, -8.6, 2.2, .45)
	for x in [-.32, .32]: Kit.paper(d, slab(-.06, -1, .06, 2.6), "7a2434", Vector3(x, 0, 0))
	for i in 7: Kit.paper(d, slab(-.32, -.035, .32, .035), "7a2434", Vector3(0, -.4 + i * .42, 0))
	Kit.paper(d, Kit.poly([[-.6, 2.5], [2.5, 2.62], [2.5, 2.76], [-.6, 2.72]]), "0f8f89", Vector3(0, 0, .02))
	for x in [-.32, .32]: Kit.paper(d, slab(-.04, 2.6, .04, 3.3), "7a2434", Vector3(x, 0, 0))
	Kit.paper(d, slab(-.36, 3.24, .36, 3.32), "7a2434")
	far_palm(b, -11.3, 1.2, .78, .5)
	far_palm(b, 10.6, 1.0, .92, -.5)
	Kit.bake(b, [m])
	# paving, right up to the rooms
	var g := Kit.grp(W)
	var lay := func(p: PackedVector2Array, c, y: float, x := 0.0, z := 0.0) -> void: Kit.add(g, Kit.extrude(p, 0), Kit.flat(c), Vector3(x, y, z), 1.0, {line = 0.0, rx = -PI / 2})
	lay.call(slab(-50, -20, 50, 12), "f4b56c", -2.0)
	for x in range(-14, 15): lay.call(slab(-.05, -20, .05, 12), "e89c52", -1.995, x * 2.6)
	for z in range(-4, 5): lay.call(slab(-50, -.05, 50, .05), "e89c52", -1.99, 0, z * 2.6)
	lay.call(slab(-50, 0, 50, .5), "d9803f", -1.985, 0, -12.0)
	# sunbeds under parasols, along the far side
	for q_ in [[-11.6, -8.6, "f03a22"], [-6.0, -9.6, "0fa39a"], [5.4, -9.6, "ffb81c"], [11.4, -8.6, "ff6f9c"]]:
		var n := Kit.grp(W, q_[0], -2, q_[1])
		lay.call(Kit.ell(1.9, .9, 30), "dd9048", -1.98, q_[0] + .5, q_[1] + .2)
		Kit.add(n, Kit.extrude(Kit.poly([[-1.6, .5], [.7, .5], [1.7, 1.35], [1.6, 1.5], [.6, .68], [-1.6, .68]]), .9), Kit.paint("fff0d0", "e2bf92"), Vector3(0, 0, .7), 1.0, {line = .0026})
		for x in [-1.2, .5]: Kit.add(n, Kit.extrude(slab(-.05, 0, .05, .55), .7), Kit.flat("8a3a1a"), Vector3(x, 0, .7), 1.0, {line = 0.0})
		Kit.add(n, Kit.extrude(slab(-.06, 0, .06, 3.3), .1), Kit.flat("fff0d0"), Vector3(-.3, 0, -.4), 1.0, {line = .0026})
		var top_ := Kit.bez(-1.9, 2.7, [[-1.5, 3.6, -.6, 3.9, 0, 3.95], [.6, 3.9, 1.5, 3.6, 1.9, 2.7]])
		Kit.add(n, Kit.extrude(top_, .1), Kit.flat(q_[2]), Vector3(-.3, 0, -.3), 1.0, {line = .003})
		for d_ in [-1, 1]: Kit.paper(n, Kit.bez(d_ * .5, 2.7, [[d_ * .5, 3.3, d_ * .25, 3.8, 0, 3.95], [d_ * .75, 3.8, d_ * 1.1, 3.3, d_ * 1.2, 2.7]]), "fff0d0", Vector3(-.3, 0, -.23))
		Kit.bake(n)
	Kit.bake(g)

## Bullseye: a throwing stall at the county fair, just after sundown. The big wheel turns behind it.
static func fair(W: Node3D, cam: Camera3D) -> void:
	var q := back(W, cam, ["23406e", "ff9a5a", 6.5], -1.2)
	var b: Node3D = q[0]
	var m: Mover = q[1]
	stars(m, Rect2(-12, 3.4, 24, 3.2), .05, 24)
	cloud(m, Vector3(-3.4, 2.6, .1), .7, "d9705c", 16, .25)
	cloud(m, Vector3(8.4, 3.6, .1), .55, "a85a6a", 16, .35)
	rise(b, [[-24, .8], [-10.6, .9], [-9.8, .1], [-6.6, 0], [-5.8, -1.0], [4.4, -1.0], [5.6, .3], [9.4, .4], [10.2, 1.4], [24, 1.4]], "a8405a", .2)
	# the big wheel
	var c := "5a2050"
	for d in [-1, 1]: Kit.stick(b, Vector2(9.6, 3.0), Vector2(9.6 + d * 1.7, -3.2), .1, .14, c, .3)
	var w := Kit.grp(m, 9.6, 3.0, .34)
	for i in 10:
		var a := i * TAU / 10
		Kit.stick(w, Vector2.ZERO, Vector2.from_angle(a) * 3.0, .045, .045, c)
		Kit.stick(w, Vector2.from_angle(a) * 3.0, Vector2.from_angle(a + TAU / 10) * 3.0, .07, .07, c)
		Kit.stick(w, Vector2.from_angle(a) * 2.2, Vector2.from_angle(a + TAU / 10) * 2.2, .04, .04, c)
		Kit.paper(w, Kit.ell(.36, .36, 20), ["ffb81c", "f03a22", "fff0d0", "18a8a2", "ff6f9c"][i % 5], Vector3(cos(a) * 3.0, sin(a) * 3.0, .03))
		Kit.paper(w, Kit.ell(.07, .07, 10), "ffe9a8", Vector3(cos(a) * 2.2, sin(a) * 2.2, .03))
	Kit.paper(w, Kit.ell(.4, .4, 24), "ffb81c", Vector3(0, 0, .04))
	Kit.bake(w)
	m.add(w, "spin", 0, .12)
	# striped tents with flags on, and a lit way between them
	for t_ in [[5.9, 2.7, 2.9, "f03a22"], [10.3, 1.9, 2.1, "18a8a2"], [1.6, 1.5, 1.5, "ff8a1f"], [-11.0, 1.9, 2.0, "ff8a1f"]]:
		var n := Kit.grp(b, t_[0], -3.0, .5)
		var hw: float = t_[1]
		var hi: float = t_[2]
		Kit.paper(n, slab(-hw * .86, 0, hw * .86, hi * .62), "ffe3ae")
		for i in 5: if i % 2 == 0: Kit.paper(n, slab((-.86 + i * .344) * hw, 0, (-.86 + (i + 1) * .344) * hw, hi * .62), t_[3], Vector3(0, 0, .01))
		Kit.paper(n, Kit.poly([[-.3 * hw * .6, 0], [.3 * hw * .6, 0], [0, hi * .5]]), "4a1a3c", Vector3(0, 0, .02))
		var roof := Kit.bez(-hw, hi * .6, [[-hw * .5, hi * .75, -.15, hi * 1.0, 0, hi * 1.35], [.15, hi * 1.0, hw * .5, hi * .75, hw, hi * .6]])
		Kit.paper(n, roof, t_[3], Vector3(0, 0, .03))
		Kit.paper(n, Kit.bez(-hw * .36, hi * .6, [[-hw * .2, hi * .8, -.06, hi * 1.05, 0, hi * 1.35], [.06, hi * 1.05, hw * .2, hi * .8, hw * .36, hi * .6]]), "ffe3ae", Vector3(0, 0, .04))
		for i in 6: Kit.paper(n, Kit.ell(hw / 6.0, .16, 16), "ffe3ae" if i % 2 else t_[3], Vector3((-5 + i * 2) / 6.0 * hw, hi * .6, .05))
		var fl := Kit.grp(m, t_[0], -3.0 + hi * 1.35, .52)
		Kit.paper(fl, slab(-.03, 0, .03, .7), "4a1a3c")
		Kit.paper(fl, Kit.poly([[0, .7], [.62, .52], [0, .34]]), "ffb81c", Vector3(0, 0, .01))
		m.add(fl, "swing", .06, 1.6, t_[0])
	crowd(m, -11.6, 11.6, -3.0, .7, "4a1a4a", .5, 3.0, 5)
	Kit.bake(b, [m])
	# trodden sand up to the stall, with a counter to throw across
	var g := Kit.grp(W)
	Kit.add(g, Kit.extrude(slab(-40, -20, 40, 7.5), 0), Kit.flat("d9803f"), Vector3(0, -.03, 0), 1.0, {line = 0.0, rx = -PI / 2})
	scatter(g, Rect2(-14, -6, 28, 14), 26, ["cf7436"], func(p): return Vector3(p.x, -.015, p.y), true, 1.5, 12)
	bulbs(mover(W), Vector3(-12, 8.1, -3.2), Vector3(0, 8.1, -3.2), 11, .8, .14)
	bulbs(mover(W), Vector3(0, 8.1, -3.2), Vector3(12, 8.1, -3.2), 11, .8, .14)
	Kit.bake(g)

## A row of buildings on the back sheet, with some of their windows lit.
static func blocks(b: Node3D, x0: float, x1: float, y: float, low: float, high: float, c: String, lit: String, z: float, sd := 1, below := 14.0) -> void:
	var r := rng(sd)
	var x := x0
	while x < x1:
		var w := r.randf_range(1.0, 2.1)
		var h := r.randf_range(low, high)
		Kit.paper(b, slab(0, -below, w, h), c, Vector3(x, y, z))
		match r.randi() % 4:
			0: Kit.paper(b, Kit.poly([[w * .3, h], [w * .7, h], [w * .5, h + .7]]), c, Vector3(x, y, z))
			1: Kit.paper(b, slab(w * .2, h, w * .8, h + .24), c, Vector3(x, y, z))
			2: Kit.paper(b, slab(w * .5 - .025, h, w * .5 + .025, h + .8), c, Vector3(x, y, z))
		var n := int(w / .4)
		for i in n: for j in int(h / .5):
			if r.randf() < .42: Kit.paper(b, slab(-.08, 0, .08, .2), lit, Vector3(x + (i + .5) * w / n, y + h - .42 - j * .5, z + .01))
		x += w + r.randf_range(-.02, .3)

## Fake ID: the strip after dark, all the way down the street from the club.
static func downtown(W: Node3D, cam: Camera3D) -> void:
	var q := back(W, cam, ["24124c", "c8487a", 8.0], -1.6)
	var b: Node3D = q[0]
	var m: Mover = q[1]
	stars(m, Rect2(-3, 3.6, 15, 3), .05, 18)
	moon(b, Vector3(4.6, 5.2, .1), .85)
	blocks(b, -4, 13, -2.4, 3.0, 6.0, "6a2468", "e8708a", .2, 5)
	blocks(b, -4, 13, -2.8, 1.8, 4.2, "421850", "ffc56a", .3, 9)
	glow(m, Vector3(2.9, 2.5, .4), "martini", "ff8fb4", .62)
	glow(m, Vector3(11.0, 2.7, .4), "star", "ffd84a", .5)
	far_palm(b, 4.5, -2.6, .62, .3, "2a0f3c", .45)
	far_palm(b, 11.5, -2.8, .7, -.35, "2a0f3c", .45)
	rise(b, [[-24, -2.4], [24, -2.4]], "2a0f3c", .5)
	Kit.bake(b, [m])

## Hedge Bets: the motel's garden at dusk.
## Cork Pop: a wine cellar with the good bottles behind bars.
static func vault(W: Node3D) -> void:
	var g := hall(W, 23.4, 12.6, {floor = "e8a35e", alt = "de9550", style = "planks", wall = "4a1230", glow = "9a3a44", wall2 = "5a1a3a", paper = "scales", trim = "ffb81c", carpet = "3a1230", carpet2 = "451a3a"})
	for x in [-7.6, 0, 7.6]:
		Kit.paper(g, Kit.bez(-2.9, 0, [[2.9, 0], [2.9, 2.6], [2.8, 5.4, -2.8, 5.4, -2.9, 2.6]]), "3a0f22", Vector3(x, .3, -7.1))
		for i in 3: barrel(g, Vector3(x + (i - 1) * 1.75, 1.25, -7.0), .82, "a84a1c", "ffb81c")
		for i in 2: barrel(g, Vector3(x + (i - .5) * 1.75, 2.7, -6.98), .82, "8a3020", "ffb81c")
	var m := mover(W)
	for x in [-11.0, -3.8, 3.8, 11.0]:
		Props.cut(g, Kit.poly([[-.42, 0], [.42, 0], [.2, -.4], [-.2, -.4]]), "brass", Vector3(x, 1.9, -6.9), .2, {inset = .04})
		Kit.paper(g, Kit.rrect(.26, .8, .06), "fff0d0", Vector3(x, 2.3, -6.78))
		flame(m, Vector3(x, 2.7, -6.75), .55)
	Kit.bake(g)

## A barrel standing on its end, to hide behind.
static func barrel_up(par: Node, pos: Vector3, r: float, high := 1.0) -> void:
	var n := Kit.grp(par, pos.x, pos.y, pos.z)
	# a tall one is two, one standing on the other
	if high > 1.4:
		barrel_up(n, Vector3.ZERO, r, high / 2)
		barrel_up(n, Vector3(0, high / 2, 0), r, high / 2)
		return
	n.scale.y = high
	Kit.add(n, Kit.lathe([[0, 0], [r * .82, 0], [r * .98, .5], [r * .82, 1.0], [0, 1.0]], 32), "wood", Vector3.ZERO, 1.0, {line = .003})
	for y in [.16, .78]: Kit.add(n, Kit.lathe([[r * .9, y - .06], [r * .93, y + .06]], 32), Kit.flat("ffb81c"), Vector3.ZERO, 1.0, {line = 0.0})
	Kit.add(n, Kit.lathe([[0, 1.01], [r * .74, 1.01]], 32), Kit.flat("c4602a"), Vector3.ZERO, 1.0, {line = 0.0})
	Kit.add(n, Kit.lathe([[0, 1.02], [r * .16, 1.02]], 18), Kit.flat("2a1024"), Vector3.ZERO, 1.0, {line = 0.0})
	Kit.bake(n)

## Ride the Bus: the desert goes by the windows.
static func bus(W: Node3D) -> void:
	var g := hall(W, 21.4, 9.6, {floor = "3a2a5c", alt = "332450", style = "planks", wall = "ff6a13", wall2 = "ff6a13", paper = "none", trim = "ffb81c", rim = "8a3a1a", carpet = "8a3a24", carpet2 = "96442c", skirt = "fff0d0"})
	var z := -5.55
	tone(g, slab(-30, 3, 30, 9.4), "e0602e", "ffc35c", 3.4, 7.6, Vector3(0, 0, z + .04))
	var m := mover(W)
	cloud(m, Vector3(-6, 6.0, z + .08), 1.0, "ffd08a", 24, -1.1)
	cloud(m, Vector3(9, 6.8, z + .08), .8, "ffd08a", 24, -1.4)
	Kit.paper(g, Kit.ell(2.2, 2.2, 48), "ffc85a", Vector3(7.6, 5.4, z + .06))
	for i in 5:
		var h := Kit.grp(m, -24 + i * 10, 3.0, z + .1)
		Kit.paper(h, Kit.poly([[-3.4, 0], [-2.6, 1.7], [1.5, 1.9], [2.4, .7], [3.6, 0]]), "bb3f29")
		m.add(h, "drift", 25, -2.0)
	for i in 6:
		var c := Kit.grp(m, -24 + i * 8.3, 2.9, z + .14)
		cactus(c, Vector3.ZERO, .55 + .1 * (i % 3), ["72232c", "5a162c"])
		m.add(c, "drift", 25, -7.5)
	# window posts, a rail, and rounded tops
	for i in 9: Kit.add(g, Kit.extrude(Kit.rrect(.5, 6.6, .2), .2), "orange", Vector3((i - 4) * 5.2 + 2.6, 6.2, z + .3), 1.0, {line = .003})
	Kit.add(g, Kit.extrude(Kit.rrect(60, .5, .2), .3), "cream", Vector3(0, 2.9, z + .35), 1.0, {line = .003})
	Kit.add(g, Kit.extrude(Kit.poly([[-30, 8.4], [30, 8.4], [30, 16], [-30, 16]]), .3), "orange", Vector3(0, 0, z + .3), 1.0, {line = .003})
	# a row of seats under the windows
	for i in 14:
		var x := (i - 6.5) * 2.6
		Kit.add(g, Kit.extrude(Kit.bez(-1.12, 0, [[1.12, 0], [1.12, 1.6], [1.1, 2.3, -1.1, 2.3, -1.12, 1.6]]), .35), Kit.paint("12908a", "0b6562"), Vector3(x, .1, z + .62), 1.0, {line = .003})
		Kit.paper(g, Kit.bez(-.9, .1, [[.9, .1], [.9, 1.5], [.88, 2.05, -.88, 2.05, -.9, 1.5]]), "18a8a2", Vector3(x, .1, z + .81))
		for k in 3: Kit.paper(g, slab(-.03, .25, .03, 1.7), "0f8f89", Vector3(x + (k - 1) * .45, .1, z + .82))
		Kit.paper(g, Kit.rrect(1.5, .12, .05), "fff0d0", Vector3(x, 1.85, z + .83))
	# straps that swing as it goes
	for i in 6:
		var h := Kit.grp(m, (i - 2.5) * 5.2, 8.4, z + 1.0)
		Kit.paper(h, Kit.rrect(.14, 1.1, .05), Kit.INK, Vector3(0, -.5, 0))
		Kit.paper(h, Kit.arc(.32, .12, .1, TAU - .1), "fff0d0", Vector3(0, -1.3, 0))
		m.add(h, "swing", .16, 2.6, i * .3)
	Kit.bake(g)

## On the Rocks: the far end of the ice box, which goes on a lot further than it should.
static func fridge(W: Node3D) -> void:
	var bg := Kit.grp(W, 0, 0, -4)
	tone(bg, slab(-40, -20, 40, 30), "14265a", "1f8f9c", 1.0, 11.0, Vector3(0, 0, -1))
	# northern lights
	for q in [[9.6, "1d5f7a", .5], [8.2, "237a86", 1.4]]:
		var l := Kit.bez(-22, q[0], [[-15, q[0] + 2.2, -9, q[0] - 1.6, -3, q[0] + .4], [3, q[0] + 2.2, 9, q[0] - 1.8, 22, q[0] + 1.0], [22, q[0] - .3], [9, q[0] - 3.4, 3, q[0] + .9, -3, q[0] - .8], [-9, q[0] - 3.2, -15, q[0] + 1.0, -22, q[0] - 1.2]])
		Kit.paper(bg, l, q[1], Vector3(0, 0, -.97 + q[2] * .01))
	moon(bg, Vector3(7.4, 8.4, -.94), 1.35, "d9f4f0")
	var m := mover(W)
	stars(m, Rect2(-14, 7.0, 28, 5.5), -4.95, 27, "c4ecec", 1.1)
	# icebergs, each a cube that got away
	for q in [[-11.6, 1.6, 2.1, "1a6a80", .06], [-2.2, 1.0, 1.9, "1a6a80", -.1], [11.4, 3.0, 2.5, "1a6a80", -.05], [-6.6, -.4, 2.3, "14566c", -.12], [4.4, -.6, 2.4, "14566c", .1]]:
		var b := Kit.grp(m, q[0], q[1], -4.8 + (.04 if q[3] == "14566c" else 0.0))
		b.rotation.z = q[4]
		b.scale = Vector3.ONE * q[2]
		Kit.paper(b, Kit.poly([[-1.0, -1.6], [1.05, -1.6], [1.0, 1.0], [-.95, 1.05]]), q[3])
		Kit.paper(b, Kit.poly([[-.95, 1.05], [1.0, 1.0], [1.3, 1.3], [-.62, 1.36]]), "2a8a98", Vector3(0, 0, .01))
		Kit.paper(b, Kit.poly([[-.7, .72], [.1, .7], [-.68, -.1]]), "2a8a98", Vector3(0, 0, .01))
		Kit.bake(b)
		m.add(b, "bob", .14, .7, q[0])
	# locals
	for q in [[11.0, 6.55, .62, 1.6], [12.1, 6.7, .78, 3.0]]:
		var p := Kit.grp(m, q[0], q[1], -4.7)
		p.scale = Vector3.ONE * q[2]
		Kit.paper(p, Kit.bez(-.7, -1, [[.7, -1], [1.0, .1, .7, 1.3, 0, 1.3], [-.7, 1.3, -1.0, .1, -.7, -1]]), "10203f")
		Kit.paper(p, Kit.bez(-.42, -.95, [[.42, -.95], [.62, .0, .4, .7, 0, .62], [-.4, .7, -.62, .0, -.42, -.95]]), "c4e4e4", Vector3(0, 0, .01))
		for d in [-1, 1]:
			Kit.paper(p, Kit.ell(.09, .1, 12), "fff0d0", Vector3(d * .24, .86, .02))
			Kit.paper(p, Kit.ell(.05, .05, 10), Kit.INK, Vector3(d * .24, .86, .03))
			Kit.paper(p, Kit.ell(.26, .1, 14), "e89a3a", Vector3(d * .3, -1.0, .02))
		Kit.paper(p, Kit.poly([[-.14, .72], [.14, .72], [0, .46]]), "e89a3a", Vector3(0, 0, .03))
		Kit.bake(p)
		m.add(p, "swing", .09, 2.4, q[3])
	for k in 2:
		var f := Kit.grp(m, 0, 14, -4.6 + k * .02)
		var r := rng(20 + k)
		for i in 16:
			var x := r.randf_range(-14, 14)
			var y := r.randf_range(0, 16)
			var z := r.randf_range(.05, .1)
			for u in 2: Kit.paper(f, Kit.ell(z, z, 8), "d9f4f0", Vector3(x, y - u * 16 + 2, 0))
		Kit.bake(f)
		m.add(f, "fall", 16.0, .9 + k * .5, k * 7.0)
	Kit.bake(bg)

## Flip Cup: the games room, all neon and pin tables.
static func arcade(W: Node3D) -> void:
	var bg := Kit.grp(W, 0, 0, -4)
	tone(bg, slab(-40, -20, 40, 30), "2a1244", "6a2466", 0, 11.0, Vector3(0, 0, -1))
	var m := mover(W)
	# machines down both walls, each with something moving on its screen
	for d in [-1, 1]:
		for i in 2:
			var c := Kit.grp(bg, d * (9.0 + i * 3.7), .4, -.86 + i * -.02)
			Kit.paper(c, Kit.poly([[-1.6, -4], [1.6, -4], [1.6, 7.0], [1.2, 7.9], [-1.2, 7.9], [-1.6, 7.0]]), "7a2a6e" if i == 0 else "4a2466")
			Kit.paper(c, slab(-1.3, 6.3, 1.3, 7.4), "d9662a" if i == 0 else "8a4a2a", Vector3(0, 0, .01))
			Kit.paper(c, slab(-1.3, 2.9, 1.3, 5.9), "160a2a", Vector3(0, 0, .01))
			Kit.paper(c, slab(-1.6, 1.7, 1.6, 2.4), "3a1450", Vector3(0, 0, .02))
			for k in 3: Kit.paper(c, Kit.ell(.14, .14, 12), ["d9662a", "c49a2a", "2a8a8a"][k], Vector3((k - 1) * .5, 2.05, .03))
			var g := Kit.grp(m, d * (9.0 + i * 3.7), 4.8, -4.8)
			icon(g, ["star", "sun", "martini", "note"][(1 + d) + i], ["b04a8a", "b0862a", "2a8f8f", "a8522a"][(1 + d) + i], Vector3.ZERO, .7, "160a2a")
			m.add(g, "bob", .28, 2.0, d + i * 1.4)
	# a pin table the size of the wall
	Kit.paper(bg, Kit.bez(-6.4, -4, [[6.4, -4], [6.4, 7], [6, 11.4, -6, 11.4, -6.4, 7]]), "4f2866", Vector3(0, 0, -.9))
	Kit.paper(bg, Kit.bez(-5.8, -4, [[5.8, -4], [5.8, 7], [5.4, 10.6, -5.4, 10.6, -5.8, 7]]), "331644", Vector3(0, 0, -.88))
	for q in [[-2.6, 7.2, 1.15, 0.0], [2.6, 7.2, 1.15, 2.0], [0, 4.6, 1.35, 4.0]]:
		var b := Kit.grp(m, q[0], q[1], -4.8)
		Kit.paper(b, Kit.ell(q[2], q[2], 36), "6a3484")
		Kit.paper(b, Kit.ell(q[2] * .74, q[2] * .74, 36), "4f2866", Vector3(0, 0, .01))
		Kit.paper(b, Kit.star(5, q[2] * .5, q[2] * .22), "8a4aa8", Vector3(0, 0, .02))
		m.add(b, "pulse", .12, 2.4, q[3])
	for d in [-1, 1]:
		var f := Kit.grp(m, d * 2.9, .6, -4.75)
		Kit.paper(f, Kit.bez(0, .35, [[d * -1.2, .1, d * -2, -.5, d * -2.3, -.8], [d * -1.6, -.8, d * -.6, -.5, 0, -.35]]), "6a3484")
		m.add(f, "swing", .22, 3.0, d)
	# bulbs round the arch
	for k in 2:
		var l := Kit.grp(m, 0, 0, -4.84)
		for i in 26:
			if i % 2 != k: continue
			var a := PI * (i + .5) / 26
			Kit.paper(l, Kit.ell(.12, .12, 12), "d98a3a", Vector3(cos(a) * 6.1, 6.6 + sin(a) * 3.35, 0))
		Kit.bake(l)
		m.add(l, "blink", 0, 1.3, k)
	Kit.bake(bg)

## King's Cup: the motel lodge, with a fire going.
static func lodge(W: Node3D) -> void:
	var g := hall(W, 23, 12.6, {floor = "c4602a", alt = "b85626", style = "planks", wall = "7a2a1a", glow = "a8451f", wall2 = "8a3420", paper = "bamboo", trim = "ffb81c", carpet = "4a1230", carpet2 = "56183a"})
	Kit.add(g, Kit.extrude(Kit.ell(8.6, 5.2, 48), 0), Kit.flat("8f1030"), Vector3(0, .0, .4), 1.0, {line = .003, rx = -PI / 2})
	Kit.add(g, Kit.extrude(Kit.ell(8.0, 4.7, 48), 0), Kit.flat("ffb81c"), Vector3(0, .01, .4), 1.0, {line = 0.0, rx = -PI / 2})
	Kit.add(g, Kit.extrude(Kit.ell(7.8, 4.5, 48), 0), Kit.flat("a8261f"), Vector3(0, .02, .4), 1.0, {line = 0.0, rx = -PI / 2})
	var m := mover(W)
	# one long window with the whole desert in it, and a fire on either side
	Props.cut(g, slab(-6.3, .75, 6.3, 6.5), "wood", Vector3(0, 0, -7.05), .3, {inset = .1})
	tone(g, slab(-5.95, 1.05, 5.95, 6.5), "2a1250", "8a2f6a", 1.2, 4.6, Vector3(0, 0, -6.87))
	stars(m, Rect2(-5.5, 2.6, 11, 2.4), -6.85, 15)
	moon(g, Vector3(4.3, 3.6, -6.84), .95)
	Kit.paper(g, Kit.poly([[-5.95, 1.05], [-5.95, 2.7], [-4.0, 2.8], [-3.4, 1.8], [.6, 1.7], [1.2, 2.3], [2.6, 2.3], [3.1, 1.6], [5.95, 1.7], [5.95, 1.05]]), "4a1650", Vector3(0, 0, -6.83))
	for q in [[-2.0, .5], [5.0, .4]]: cactus(g, Vector3(q[0], 1.1, -6.8), q[1], ["2a6a4a", "1f3a4a"])
	for d in [-1, 1]:
		Props.cut(g, Kit.bez(-1.5, 0, [[1.5, 0], [1.5, 2.0], [.7, 2.6], [.6, 7], [-.6, 7], [-.7, 2.6], [-1.5, 2.0]]), ["8a7a8a", "4a3a52"], Vector3(d * 8.2, 0, -6.72), .5, {inset = .1})
		Kit.paper(g, Kit.bez(-1.0, .2, [[1.0, .2], [1.05, 1.9, -1.05, 1.9, -1.0, .2]]), Kit.INK, Vector3(d * 8.2, .1, -6.42))
		for k in 3: flame(m, Vector3(d * 8.2 + (k - 1) * .5, .35, -6.37 + k * .02), [.6, .85, .55][k])
	for x in [-11.4, 11.4]: plant(W, Vector3(x, 0, -6.4), .95, 1)
	Kit.bake(g)

## Rack 'Em and Rage Cage: the den under the motel.
static func den(W: Node3D, cage := false) -> void:
	var g := Kit.grp(W)
	var m := mover(W)
	Kit.add(g, Kit.extrude(Kit.rrect(90, 70, 1), 0), Kit.flat("3a1a4a" if cage else "5a1a3a"), Vector3(0, -3.0, 0), 1.0, {line = 0.0, rx = -PI / 2})
	scatter(g, Rect2(-20, -8, 40, 24), 40, ["452258" if cage else "662246"], func(p): return Vector3(p.x, -2.98, p.y), true, 1.7, 17)
	if cage:
		# out behind the motel, with a fence and a crowd pressed up against it
		tone(g, slab(-60, -3, 60, 30), "2a1250", "b8406a", -2.0, 9.0, Vector3(0, 0, -12))
		stars(m, Rect2(-17, 3.5, 34, 6), -11.95, 27)
		moon(g, Vector3(12.4, 4.6, -11.94), 1.5)
		mesas(g, Vector3(0, -1.6, -11.9), 3.4, "5a1a50", 7, 30)
		crowd(m, -17, 17, -1.1, -11.6, "2a0f38", 1.0, 6.0, 4)
		var net := Kit.grp(g, 0, -3, -11.0)
		for i in 42:
			var x := (i - 20.5) * .95
			for d in [-1, 1]: Kit.stick(net, Vector2(x - d * 2.1, 0), Vector2(x + d * 2.1, 4.2), .025, .025, "8a7a9a")
		for x in [-15.6, -9.4, -3.1, 3.1, 9.4, 15.6]: Kit.add(net, Kit.cyl(.13, .13, 4.8, 12), "brass", Vector3(x, 2.2, .1), 1.0, {line = .003})
		Kit.stick(net, Vector2(-20, 4.2), Vector2(20, 4.2), .08, .08, "ffa92e", .1)
		bulbs(m, Vector3(-17, 6.0, -10.8), Vector3(0, 6.0, -10.8), 16, 1.4, .2)
		bulbs(m, Vector3(0, 6.0, -10.8), Vector3(17, 6.0, -10.8), 16, 1.4, .2)
		Kit.bake(g)
		return
	tone(g, slab(-60, -3, 60, 30), "8a2a14", "d0602a", -2.0, 8.0, Vector3(0, 0, -12))
	for i in 17: Kit.paper(g, Kit.rrect(.14, 30, .05), "8a2a14", Vector3((i - 8) * 3.1, 8, -11.9))
	Kit.add(g, Kit.extrude(Kit.rrect(90, .9, .2), .6), "wood", Vector3(0, -2.5, -11.6), 1.0, {line = .003})
	Props.jukebox(g, Vector3(-11.5, -3, -10.6), 1.5)
	speaker(m, W, Vector3(11.4, -3, -10.8), 1.35, "teal")
	glow(m, Vector3(-6.6, 1.7, -11.6), "cactus", "8fe04a", 1.45)
	glow(m, Vector3(6.4, 1.7, -11.6), "martini", "ff8fb4", 1.45)
	bulbs(m, Vector3(-14, 5.2, -11.2), Vector3(0, 5.2, -11.2), 12, 1.0, .17)
	bulbs(m, Vector3(0, 5.2, -11.2), Vector3(14, 5.2, -11.2), 12, 1.0, .17)
	Kit.bake(g)

## Pub Golf: the crazy golf behind the motel.
static func links(W: Node3D, k: int, cam: Camera3D) -> void:
	var g := hall(W, 23.2, 12.8, {floor = "4fa85c", alt = "449a54", style = "plain", trim = "fff0d0", rim = "8a3a1a", carpet = "d97a3a", carpet2 = "cc6e32", open = 1.5})
	Places.fairway(W, cam, k)
	var z := -7.2
	var m := mover(W)
	# a windmill, because there is always a windmill
	var x_: float = [7.6, -7.4, 7.6][k]
	Props.cut(g, Kit.poly([[-1.0, 0], [1.0, 0], [.62, 2.9], [0, 3.5], [-.62, 2.9]]), "cream", Vector3(x_, .2, z + .3), .3, {inset = .08})
	Kit.paper(g, Kit.bez(-.34, 0, [[.34, 0], [.34, .9, -.34, .9, -.34, 0]]), "8f1030", Vector3(x_, .45, z + .48))
	var sails := Kit.grp(m, x_, 2.85, z + .55)
	for i in 4:
		var a := i * PI / 2
		Kit.stick(sails, Vector2.ZERO, Vector2.from_angle(a) * 1.9, .06, .04)
		Kit.paper(sails, slab(.35, .04, 1.85, .5), "f03a22" if i % 2 else "ffb81c", Vector3(0, 0, .02), {rz = a})
	Kit.paper(sails, Kit.ell(.17, .17, 18), Kit.INK, Vector3(0, 0, .04))
	Kit.bake(sails)
	m.add(sails, "spin", 0, .5)
	Kit.bake(g)

## Water Rings: the bar top, seen from the ceiling.
static func counter(W: Node3D, w: float, d: float) -> void:
	var g := hall(W, w + 1.5, d + 1.4, {floor = "24122f", alt = "24122f", style = "none", wall = "0a3f4c", glow = "1a7f80", glowh = 3.4, wall2 = "0f5564", paper = "none", trim = "ffb81c", rim = "2a1240", carpet = "0b5560", carpet2 = "0f616d", skirt = "5a1f12"})
	# the back bar, with everything on it
	var m := mover(W)
	for i in 13: Props.bottle(g, Vector3((i - 6) * 1.95 + sin(i * 2.7) * .2, .45, -(d + 1.4) / 2 - .5), i * 3 + 1, .72)
	bulbs(m, Vector3(-w * .7, 3.7, -(d + 1.4) / 2 - .2), Vector3(w * .7, 3.7, -(d + 1.4) / 2 - .2), 21, .5)
	Props.nuts(g, Vector3(-w / 2 - 2.6, 0, -3.0), 1.0)
	Props.ice_bucket(g, Vector3(w / 2 + 2.7, 0, -3.2), .8)
	for q in [[-w / 2 - 2.6, 3.0, "f03a22"], [w / 2 + 2.6, 2.6, "ffb81c"]]:
		Kit.add(g, Kit.extrude(Kit.rrect(1.9, 1.9, .3), .14), Kit.flat("fff0d0"), Vector3(q[0], 0, q[1]), 1.0, {line = .003, rx = -PI / 2})
		Kit.add(g, Kit.extrude(Kit.ell(.7, .7, 30), 0), Kit.flat(q[2]), Vector3(q[0], .09, q[1]), 1.0, {line = 0.0, rx = -PI / 2})
	Kit.bake(g)

## Walk the Line: pulled over on the desert road, blue lights going.
static func roadside(W: Node3D, cam: Camera3D) -> void:
	var g := Kit.grp(W)
	Kit.add(g, Kit.extrude(slab(-45, -30, 45, 9), 0), Kit.flat("1c1739"), Vector3(0, -7, 0), 1.0, {line = 0.0, rx = -PI / 2})
	scatter(g, Rect2(-16, -8, 32, 20), 26, ["241d47"], func(p): return Vector3(p.x, -6.98, p.y), true, 1.8, 19)
	for d in [-1, 1]:
		var z: float = d * 6.6
		Kit.add(g, Kit.extrude(Kit.rrect(60, 3.6, .3), .6), Kit.flat("3a3560"), Vector3(0, -.31, z), 1.0, {line = .003, rx = -PI / 2})
		for i in 13: Kit.add(g, Kit.extrude(Kit.rrect(1.3, .2, .08), 0), Kit.flat("ffb81c"), Vector3((i - 6) * 2.6, .0, z + d * .9), 1.0, {line = 0.0, rx = -PI / 2})
	var q_ := back(W, cam, ["1a1246", "a8407a", 2.6], 3.6)
	var sky: Node3D = q_[0]
	var m := mover(W)
	stars(q_[1], Rect2(-12, 5.0, 24, 1.9), .05, 22)
	Kit.paper(sky, Kit.ell(1.0, 1.0, 44), "ffe9a8", Vector3(8.7, 5.5, .1))
	for k in [[-.3, .25, .2], [.35, -.2, .26], [.1, .5, .12]]: Kit.paper(sky, Kit.ell(k[2], k[2], 20), "f2cf84", Vector3(8.7 + k[0], 5.5 + k[1], .11))
	rise(sky, [[-24, 5.6], [-10.4, 5.5], [-9.6, 4.8], [-6.8, 4.7], [-6, 4.1], [5.2, 4.1], [6.4, 4.9], [9.8, 5.0], [10.6, 5.8], [24, 5.8]], "4a1f62", .2)
	blocks(sky, -9, 7.6, 3.6, .5, 1.5, "2c1650", "ffc56a", .3, 6)
	glow(q_[1], Vector3(-5.4, 5.35, .4), "martini", "ff8fb4", .34)
	glow(q_[1], Vector3(5.0, 5.3, .4), "star", "7fe8d8", .3)
	for x in [-11.2, -3.9, 3.4, 10.7]:
		Kit.paper(sky, slab(-.05, 0, .05, 2.6), "17122e", Vector3(x, 3.0, .5))
		Kit.paper(sky, slab(-.4, 2.3, .4, 2.38), "17122e", Vector3(x, 3.0, .5))
	for x in [-11.2, -3.9, 3.4]: for d in [-.34, .34]:
		for i in 10:
			var u0 := i / 10.0
			var u1 := (i + 1) / 10.0
			Kit.stick(sky, Vector2(x + d + u0 * 7.3, 5.34 - sin(u0 * PI) * .35), Vector2(x + d + u1 * 7.3, 5.34 - sin(u1 * PI) * .35), .014, .014, "17122e", .5)
	rise(sky, [[-24, 3.9], [24, 3.9]], "17122e", .45)
	Kit.bake(sky, [q_[1]])
	# the patrol car
	var c := Kit.grp(W, 7.4, 0, -7.4)
	Kit.paper(c, Kit.bez(-2.6, .3, [[-2.7, 1.1], [-2.0, 1.0], [-1.2, 1.0], [-.8, 1.9, .8, 1.9, 1.1, 1.0], [2.5, 1.0], [2.7, .3]]), "fff0d0")
	Kit.paper(c, Kit.bez(-.95, 1.02, [[-.6, 1.65, .55, 1.65, .82, 1.02]]), "2a1024", Vector3(0, 0, .02))
	Kit.paper(c, Kit.poly([[-1.2, .3], [1.1, .3], [1.1, 1.0], [-1.2, 1.0]]), "0b4a58", Vector3(0, 0, .01))
	Kit.paper(c, Kit.star(5, .26, .11), "ffb81c", Vector3(0, .64, .03))
	for x in [-1.6, 1.6]: Kit.paper(c, Kit.ell(.42, .42, 20), "120e24", Vector3(x, .32, .04))
	Kit.bake(c)
	for q in [[-.3, "f03a22", 0.0], [.3, "35a0ff", 1.0]]:
		var l := Kit.grp(m, 7.4 + q[0], 1.82, -7.35)
		Kit.paper(l, Kit.rrect(.5, .3, .1), q[1])
		Kit.paper(l, Kit.ell(1.1, .9, 24), q[1], Vector3(0, .1, -.05), {a = .3})
		m.add(l, "blink", 0, 3.2, q[2])
	for x in [-10.4, 11.6]: cactus(W, Vector3(x, 0, -6.6), .9, ["3a2a5c", "1c1739"])
	Kit.bake(g)
