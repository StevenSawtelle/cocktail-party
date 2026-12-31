class_name Way
## What every board is built from: raised floors, the road between spaces, the spaces themselves, and the things you climb.
## The rule of the house: a floor, its rim, the road and the spaces are four different colours, and everything that stands
## on a floor has a patch of shade under it in that floor's own darker colour.

## What each kind of space looks like: its face, and the side of it.
const SPACES := {T = ["ffb81c", "c4560a"], M = ["ffe14a", "c47a0a"], B = ["f03a22", "7d0f2c"], V = ["8a4cc4", "3f1870"], G = ["ff6f9c", "a81c55"], L = ["4fd0c2", "0d5f70"], H = ["ff8a1f", "a83a08"], E = ["fff0d0", "f03a22"], S = ["f03a22", "7d0f2c"]}
## In words, for the sign when you land there.
const R := 1.55
const UP := .5           ## how tall a space is

# ---------- the rule about space ----------
## THE RULE. Everything on a board is a thing with a name, and it says so with Way.it() before it is made.
##   1. Two things never share space, and never come closer than a line's width (.15). Pieces of one thing may.
##   2. If two things are meant to be joined, a ladder on the ledge it leans on, the later one names the other in `to`.
##      A join is for things that are really fixed together. It is never a way to excuse a clip.
##   3. A thing that is not joined to anything stands on a floor: its foot is flat, level with the floor to within .03,
##      and wholly inside the painted part of it.
##   4. Nothing stands on a road, a space, or where the players on a space stand.
##   5. A border is solid. A rim, a frame, a kerb or an edge stops every pattern of what it holds: paint lying on a face
##      ends where that face ends (Kit.inside), and never runs over the line round it. This one holds in the mini games too.
##   6. Nobody draws an outline. A thing says how wide its line is and it gets one: a black copy of itself,
##      a hair bigger, that only shows where it sticks out (shaders/ink.gdshader). Things that lie against each other with
##      no gap fight over the line, so leave a clear gap or join them flush. No black shapes behind things.
## tools/art_check/check.sh measures these on the real shapes, and a release waits until it finds nothing.
##
## Names starting with ~ are paint: flat colour lying on something. "air" in `to` means it hangs or flies.
static var things := {}
static func it(name: String, to: Array = []) -> void:
	Kit.thing = name
	if Kit.raw: things[name] = to

## The same for something an event brings in and takes away again: name it, make it, then `made()`.
static func made() -> void: Kit.thing = ""

# ---------- shapes that follow a line ----------
## Slide a flat outline along a line of points. The outline is [across, up] in order; the line can climb.
static func sweep(pts: Array, prof: Array, shut := false) -> ArrayMesh:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var idx := PackedInt32Array()
	var rings := []
	var ups := []
	var sides := []
	var c := pts.size()
	for i in c:
		var a: Vector3 = pts[posmod(i - 1, c)] if shut else pts[maxi(0, i - 1)]
		var b: Vector3 = pts[posmod(i + 1, c)] if shut else pts[mini(c - 1, i + 1)]
		var d := (b - a).normalized()
		var side := d.cross(Vector3.UP).normalized()
		var up := side.cross(d).normalized()
		# a corner is cut on the slant, so the road keeps its width all the way round it
		var k := 1.0
		if (i > 0 and i < c - 1) or shut:
			var e: Vector3 = (pts[(i + 1) % c] - pts[i]).normalized()
			k = 1.0 / maxf(.5, e.dot(d))
		var ring_ := []
		for q in prof: ring_.append(pts[i] + side * q[0] * k + up * q[1])
		rings.append(ring_)
		ups.append(up)
		sides.append(side)
	var m := prof.size()
	for i in (c if shut else c - 1):
		var j := (i + 1) % c
		for k in m:
			var l := (k + 1) % m
			var e := Vector2(prof[l][0] - prof[k][0], prof[l][1] - prof[k][1])
			if e.length() < .0001: continue
			var out := Vector2(e.y, -e.x).normalized()
			if _turns(prof) < 0: out = -out
			var o := v.size()
			for q in [[rings[i][k], i], [rings[i][l], i], [rings[j][l], j], [rings[j][k], j]]:
				v.append(q[0])
				n.append((sides[q[1]] * out.x + ups[q[1]] * out.y).normalized())
			for q in [0, 1, 2, 0, 2, 3]: idx.append(o + q)
	if not shut:
		var flat_ := PackedVector2Array()
		for q in prof: flat_.append(Vector2(q[0], q[1]))
		var tri := Geometry2D.triangulate_polygon(flat_)
		for e in [[0, -1.0], [c - 1, 1.0]]:
			var d: Vector3 = ((pts[1] - pts[0]) if e[0] == 0 else (pts[c - 1] - pts[c - 2])).normalized() * e[1]
			var o := v.size()
			for q in rings[e[0]]:
				v.append(q)
				n.append(d)
			for q in tri: idx.append(o + q)
	return Kit._mesh(v, n, idx)

static func _turns(p: Array) -> float:
	var a := 0.0
	for i in p.size(): a += p[i][0] * p[(i + 1) % p.size()][1] - p[(i + 1) % p.size()][0] * p[i][1]
	return a

static func box(w: float, h: float, y := 0.0) -> Array: return [[-w / 2, y], [w / 2, y], [w / 2, y + h], [-w / 2, y + h]]

## A smooth line through a few points.
static func curve(p: Array, n := 8) -> Array:
	var out := []
	for i in p.size() - 1:
		var a: Vector3 = p[maxi(0, i - 1)]
		var b: Vector3 = p[i]
		var c: Vector3 = p[i + 1]
		var d: Vector3 = p[mini(p.size() - 1, i + 2)]
		for k in n: out.append(b.cubic_interpolate(c, a, d, k / float(n)))
	out.append(p[-1])
	return out

## How far along a line, from 0 to 1.
static func along(p: Array, u: float) -> Vector3:
	var all := 0.0
	for i in p.size() - 1: all += p[i].distance_to(p[i + 1])
	var d := clampf(u, 0, 1) * all
	for i in p.size() - 1:
		var l: float = p[i].distance_to(p[i + 1])
		if d <= l: return p[i].lerp(p[i + 1], d / maxf(l, .001))
		d -= l
	return p[-1]
## The same line, in even steps.
static func even(p: Array, step: float) -> Array:
	var n := maxi(1, int(long(p) / step))
	return range(n + 1).map(func(i): return along(p, i / float(n)))
static func long(p: Array) -> float:
	var all := 0.0
	for i in p.size() - 1: all += p[i].distance_to(p[i + 1])
	return all

# ---------- floors ----------
## A shape laid flat, given as seen from above: x across, z towards you.
static func lay(g: Node3D, p: PackedVector2Array, c, y: float, at := Vector2.ZERO, turn := 0.0) -> MeshInstance3D:
	return Kit.add(g, Kit.extrude(p, 0), Kit.flat(c), Vector3(at.x, y, at.y), 1.0, {line = 0.0, rx = -PI / 2, rz = turn})

static func rect(x0: float, z0: float, x1: float, z1: float, r := 1.2) -> PackedVector2Array:
	var p := PackedVector2Array()
	for q in Kit.rrect(x1 - x0, z1 - z0, r): p.append(q + Vector2((x0 + x1) / 2, -(z0 + z1) / 2))
	return p

## A raised floor: its top, a rim painted round the edge, and its side all the way down.
static func floor_(g: Node3D, p: PackedVector2Array, y: float, deep: float, top: String, rim: String, side: String, wide := .45) -> void:
	Kit.add(g, Kit.extrude(p, deep), Kit.flat(side), Vector3(0, y - deep / 2, 0), 1.0, {line = .0036, rx = -PI / 2})
	lay(g, p, rim, y + .006)
	for q in Geometry2D.offset_polygon(p, -wide): lay(g, q, Kit.INK, y + .012)
	for q in Geometry2D.offset_polygon(p, -wide - .1):
		lay(g, q, top, y + .02)
		mark(y, q)

# ---------- shade ----------
## Shade is never placed by eye. You say roughly where something stands; when the board is finished, settle() finds
## the thing, takes the real outline of its foot, stretches it away from the light, and cuts it off at the edge of the
## floor. So it always meets the foot, and it can never hang over an edge or climb a wall.
static var _floors := []     ## {y, p, not}: where shade may lie at each height, and the holes in it
static var _asks := []
static var report := []      ## for the checker: what each shade was made from

static func fresh_() -> void:
	_floors.clear()
	_asks.clear()
	report.clear()
	things.clear()
	Kit.hold = true
	Kit.thing = "?"
	Kit.later.clear()

static func mark(y: float, p: PackedVector2Array, hole := PackedVector2Array()) -> void: _floors.append({y = y, p = p, hole = hole, n = Kit.thing})

## The top of something you put things on, a counter or a tray: whatever stands there gets its foot line too.
static func ledge(y: float, p: PackedVector2Array) -> void: _floors.append({y = y, p = p, hole = PackedVector2Array(), n = ""})

static func shade(g: Node3D, x: float, y: float, z: float, rx: float, rz: float, c: String) -> void: _asks.append([g, x, y, z, rx, rz, c, Kit.thing])

static func settle(root: Node3D) -> void:
	it("~shade")
	var parts := []
	_parts(root, Transform3D.IDENTITY, parts)
	for q in _asks:
		var inv := _to(q[0], root)
		var at := Vector2(q[1], q[3])
		var pts := PackedVector2Array()
		var high := 0.0
		for e in parts:
			if e.n != q[7]: continue   # its own foot, never a neighbour's
			var box: AABB = inv * e.box
			var mid := box.get_center()
			if box.size.y < .1 or box.position.y > q[2] + .5 or box.position.y < q[2] - .35: continue
			if Vector2((mid.x - at.x) / (q[4] * 1.2), (mid.z - at.y) / (q[5] * 1.2 + .3)).length() > 1: continue
			if box.size.x > q[4] * 3.2 + 1 or box.size.z > q[5] * 4 + 3: continue
			high = maxf(high, box.end.y - q[2])
			var t: Transform3D = inv * e.t
			for v in e.v:
				var u: Vector3 = t * v
				if u.y < box.position.y + minf(.4, box.size.y * .3): pts.append(Vector2(u.x, -u.z))
		var p := Kit.ell(q[4], q[5], 40)
		for i in p.size(): p[i] += Vector2(at.x + q[4] * .16, -at.y - q[5] * .1)
		var how := "ellipse"
		if pts.size() > 2:
			var foot := Geometry2D.convex_hull(pts)
			foot.remove_at(foot.size() - 1)
			var a := absf(Way._turns(Array(foot).map(func(k): return [k.x, k.y]))) / 2
			var far := clampf(high * .3, .35, 1.7)
			# something that spreads out overhead, a tree or a parasol, keeps the round shade of its top
			if foot.size() > 2 and (a * 4.5 > PI * q[4] * q[5]):
				var all := foot.duplicate()
				for k in foot: all.append(k + Vector2(far, -far * .32))
				all = Geometry2D.convex_hull(all)
				all.remove_at(all.size() - 1)
				var fat := Geometry2D.offset_polygon(all, .1, Geometry2D.JOIN_ROUND)
				if fat:
					p = fat[0]
					how = "foot"
		var bits := [p]
		var on := _floors.filter(func(f): return absf(f.y - q[2]) < .12)
		if on:
			bits = []
			for f in on:
				for k in Geometry2D.intersect_polygons(p, f.p):
					if f.hole.is_empty(): bits.append(k)
					else: bits.append_array(Geometry2D.clip_polygons(k, f.hole))
		for k in bits: if k.size() > 2 and not Geometry2D.triangulate_polygon(k).is_empty(): lay(q[0], k, q[6], q[2] + .036)
		report.append([how, q[1], q[2], q[3], pts.size(), bits.size()])
	_asks.clear()

static func _to(n: Node3D, root: Node3D) -> Transform3D:
	var t := Transform3D.IDENTITY
	var k: Node = n
	while k != root and k is Node3D:
		t = k.transform * t
		k = k.get_parent()
	return t.affine_inverse()

static func _parts(n: Node, t: Transform3D, out: Array, top: Node = null, home := Transform3D.IDENTITY) -> void:
	for c in n.get_children():
		if not c is Node3D or not c.visible: continue
		var u: Transform3D = t * c.transform
		if c is MeshInstance3D and c.mesh:
			out.append({g = top, home = home, o = c, n = str(c.get_meta("thing", "~made later")), id = str(c.get_instance_id()), m = c.mesh, t = u, box = u * c.mesh.get_aabb(), v = c.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]})
		_parts(c, u, out, top if top else c, home if top else u)

## The outline of something that stands on a floor: round at the top, square where it meets the ground.
static func block(w: float, h: float, r: float) -> PackedVector2Array:
	var p := PackedVector2Array([Vector2(-w / 2, -h / 2), Vector2(w / 2, -h / 2)])
	for k in 9: p.append(Vector2(w / 2 - r, h / 2 - r) + Vector2.from_angle(k * PI / 16) * r)
	for k in 9: p.append(Vector2(-w / 2 + r, h / 2 - r) + Vector2.from_angle(PI / 2 + k * PI / 16) * r)
	return p

# ---------- the road ----------
## The road over flat ground: ink, then the road, then arrowheads the way you go.
static func road(g: Node3D, a: Vector3, b: Vector3, c: String, arrow: String, wide := 1.5, tail := false, head := true) -> void:
	var d := b - a
	var line_ := [a, b]
	if absf(d.y) > .1 and absf(d.y) < 2.0:
		# off a low platform: level until it is clear of the edge, and only then down, or it cuts through the rim
		var hi := a if d.y < 0 else b
		var to := b if d.y < 0 else a
		for q in _floors:
			if absf(q.y - hi.y) > .1 or not Geometry2D.is_point_in_polygon(Vector2(hi.x, -hi.z), q.p): continue
			var rim: PackedVector2Array = Geometry2D.offset_polygon(q.p, .8)[0]
			for i in range(1, 40):
				var m := hi.lerp(to, i / 40.0)
				if Geometry2D.is_point_in_polygon(Vector2(m.x, -m.z), rim): continue
				line_ = [hi, Vector3(m.x, hi.y, m.z), to]
				if d.y > 0: line_.reverse()
				break
			break
	var on := func(u: float) -> Vector3:
		# the same point along the road, at the height the road has there
		var m := a.lerp(b, u)
		if line_.size() < 3: return m
		var k: Vector3 = line_[1]
		var uk := Vector2(k.x - a.x, k.z - a.z).length() / Vector2(d.x, d.z).length()
		m.y = lerpf(a.y, k.y, u / uk) if u < uk else lerpf(k.y, b.y, (u - uk) / (1 - uk))
		return m
	for e in [[wide + .24, Kit.INK, .048], [wide, c, .062]]:
		Kit.add(g, sweep(line_.map(func(q): return q + Vector3(0, e[2], 0)), [[-e[0] / 2, 0], [e[0] / 2, 0], [e[0] / 2, .004], [-e[0] / 2, .004]]), Kit.flat(e[1]), Vector3.ZERO, 1.0, {line = 0.0})
		if head: lay(g, Kit.ell(e[0] / 2, e[0] / 2, 24), e[1], a.y + e[2] + .004, Vector2(a.x, a.z))
		if tail: lay(g, Kit.ell(e[0] / 2, e[0] / 2, 24), e[1], b.y + e[2] + .004, Vector2(b.x, b.z))
	var l := Vector2(d.x, d.z).length()
	var turn := -Vector2(d.x, d.z).angle()
	for u in [.5] if l < 7 else [.4, .6]:
		var m: Vector3 = on.call(u)
		var up_: float = (on.call(u + .03).y - on.call(u - .03).y) / .06
		var n := lay(g, Kit.poly([[-.3, -.42], [-.02, -.42], [.36, 0], [-.02, .42], [-.3, .42], [.06, 0]]), arrow, 0, Vector2.ZERO)
		n.position = m + Vector3(0, .08, 0)
		n.basis = Basis(Vector3.UP, turn) * Basis(Vector3.BACK, atan2(up_, l)) * Basis(Vector3.RIGHT, -PI / 2)

## Every edge of a map that has no ride of its own.
static func roads(g: Node3D, B: GDScript) -> void:
	for a in B.MAP: for b in B.MAP[a].slice(4):
		if B.RIDES.has("%d-%d" % [a, b]) or B.wet(a): continue
		var c: Array = B.road_of(a, b)
		it("road %d-%d" % [a, b])
		road(g, B.pos(a), B.pos(b), c[0], c[1])

# ---------- the spaces ----------
## A thick token standing proud of the road. Its colour and its picture say what it does.
static func space(w: Node3D, p: Vector3, k: String) -> Node3D:
	var c := Kit.grp(w, p.x, p.y + .076, p.z)
	var r := 2.3 if k == "S" else R
	Kit.add(c, Kit.lathe([[r + .24, 0], [0, 0]], 48), Kit.flat(Kit.INK), Vector3(.1, .006, .07), 1.0, {line = 0.0})
	Kit.add(c, Kit.lathe([[r + .08, UP], [r - .2, UP]], 48), Kit.flat(Kit.INK), Vector3(0, -.004, 0), 1.0, {line = 0.0})
	Kit.add(c, Kit.lathe([[r, .01], [r, UP], [0, UP]], 48), Kit.flat(SPACES[k][1]), Vector3.ZERO, 1.0, {line = 0.0})
	# a pale band round the side catches the eye and lifts it off the floor
	Kit.add(c, Kit.lathe([[r + .012, UP * .62], [r + .012, UP * .84]], 48), Kit.flat("fff0d0"), Vector3.ZERO, 1.0, {line = 0.0})
	var g := Kit.grp(c, 0, UP + .012, 0)
	g.rotation.x = -PI / 2
	var e := k == "E"
	Kit.paper(g, Kit.ell(r - .03, r - .03, 48), "f03a22" if e else "fff0d0")
	Kit.paper(g, Kit.ell(r - .2, r - .2, 48), SPACES[k][0], Vector3(0, 0, .01))
	face(g, k, .02)
	Kit.bake(c)
	return c

static func face(g: Node3D, k: String, z: float) -> void:
	match k:
		"T": Kit.text3(g, "+3", 1.3, Kit.INK, Vector3(-.07, .04, z))
		"M":
			Kit.paper(g, Lounge._burst(12, 1.32, 1.05), "ff8a1f", Vector3(0, 0, z - .005))
			Kit.text3(g, "+6", 1.3, Kit.INK, Vector3(-.07, .04, z))
		"B": Kit.text3(g, "-3", 1.3, "fff0d0", Vector3(-.07, .04, z))
		"V":
			# two glasses, meeting
			for d in [-1, 1]:
				var u := Kit.grp(g, d * .5, -.06, z)
				u.rotation.z = d * .42
				u.scale = Vector3(d, 1, 1)
				Kit.paper(u, Kit.poly([[-.44, .62], [.44, .62], [.06, -.06], [.06, -.52], [.32, -.62], [.32, -.76], [-.32, -.76], [-.32, -.62], [-.06, -.52], [-.06, -.06]]), "fff0d0")
				Kit.paper(u, Kit.poly([[-.27, .48], [.27, .48], [0, .02]]), "ffb81c", Vector3(0, 0, .01))
			for a in [1.1, 1.57, 2.04]: Kit.stick(g, Vector2.from_angle(a) * .82, Vector2.from_angle(a) * 1.14, .05, .05, "ffb81c", z)
		"G": Kit.paper(g, Kit.bez(0, -.82, [[.42, -.44, .97, -.1, .9, .36], [.84, .84, .25, .9, 0, .48], [-.25, .9, -.84, .84, -.9, .36], [-.97, -.1, -.42, -.44, 0, -.82]]), "fff0d0", Vector3(0, .02, z))
		"L": Kit.text3(g, "?", 1.8, Kit.INK, Vector3(-.03, .02, z))
		"H":
			Kit.paper(g, Kit.poly([[-.66, .32], [.66, .32], [.8, -.86], [-.8, -.86]]), "fff0d0", Vector3(0, .12, z))
			Kit.paper(g, Kit.arc(.4, .15, 0, PI), "fff0d0", Vector3(0, .43, z))
			Kit.paper(g, Kit.poly([[-.34, .1], [.34, .1], [.34, -.04], [-.34, -.04]]), SPACES.H[1], Vector3(0, .1, z + .01))
		"E":
			Kit.paper(g, Lounge._burst(10, 1.3, .92), "ffb81c", Vector3(0, 0, z - .005))
			Kit.paper(g, Kit.bez(-.24, .86, [[.24, .86], [.12, -.16], [-.12, -.16]]), "f03a22", Vector3(0, 0, z))
			Kit.paper(g, Kit.ell(.19, .19, 20), "f03a22", Vector3(0, -.52, z))
		_: Kit.text3(g, "Go", 1.9, "fff0d0", Vector3(-.08, .05, z))

# ---------- things you climb ----------
## A ladder leaning on something: two rails and its rungs.
static func ladder(g: Node3D, a: Vector3, b: Vector3, wide: float, rail_: String, rung: String) -> void:
	var h := Vector3(b.x - a.x, 0, b.z - a.z).normalized()
	var side := h.cross(Vector3.UP)
	var d := (b - a).normalized()
	for s in [-1, 1]: post(g, a + side * (s * wide / 2), b + d * .9 + side * (s * wide / 2), .26, rail_)
	var n := int(a.distance_to(b) / .85)
	for i in n: Kit.add(g, Kit.extrude(Kit.rrect(wide, .22, .08), .16), Kit.flat(rung), a + d * (i + .6) * .85, 1.0, {line = .003, ry = -atan2(side.z, side.x)})

## A square post, straight or leaning, cut level at both ends so its foot is flat on the floor.
static func post(g: Node3D, a: Vector3, b: Vector3, w: float, c: String) -> void:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var idx := PackedInt32Array()
	var k := [Vector3(-1, 0, -1) * w / 2, Vector3(1, 0, -1) * w / 2, Vector3(1, 0, 1) * w / 2, Vector3(-1, 0, 1) * w / 2]
	for f in 6:
		var q: Array = [a + k[f], a + k[(f + 1) % 4], b + k[(f + 1) % 4], b + k[f]] if f < 4 else k.map(func(e): return (a if f == 4 else b) + e)
		var m: Vector3 = (q[1] - q[0]).cross(q[2] - q[0]).normalized()
		if m.dot((q[0] + q[2]) / 2 - (a + b) / 2) < 0: m = -m
		for e in [0, 1, 2, 0, 2, 3]: idx.append(v.size() + e)
		for e in q:
			v.append(e)
			n.append(m)
	Kit.add(g, Kit._mesh(v, n, idx), Kit.flat(c), Vector3.ZERO, 1.0, {line = .0034})

## Where your feet go on a ladder: up the near side of it, then over the top.
static func climb(a: Vector3, b: Vector3) -> Array:
	var h := Vector3(b.x - a.x, 0, b.z - a.z).normalized()
	return [a - h * .95, b - h * .95 + Vector3(0, .5, 0), b + h * 1.1 + Vector3(0, .5, 0)]
## And on a flight of stairs: along the noses of the steps.
static func tread(a: Vector3, b: Vector3, n: int) -> Array:
	var u := Vector3(0, .08, 0)
	var h := (b - a) / n
	return [a + u, a + Vector3(h.x, 0, h.z) + u, b - Vector3(0, h.y, 0) + u, b + Vector3(h.x, 0, h.z) * .7 + u]

## Steps from one height to another, each one a solid block.
## runner is the carpet down the middle; rail_ puts a solid side under a hand rail on both sides.
static func steps(g: Node3D, a: Vector3, b: Vector3, wide: float, top: String, side: String, n := 9, runner := "", rail_ := "") -> void:
	var d := Vector2(b.x - a.x, b.z - a.z)
	var u := Kit.grp(g, a.x, minf(a.y, b.y), a.z)
	u.rotation.y = -d.angle()
	var l := d.length()
	var h := absf(b.y - a.y)
	var r := h / n
	for i in n:
		# the first step down is level with the floor it leaves, and every step is solid to the ground
		var y := h - r * i if b.y < a.y else r * (i + 1)
		var x := l * (i + .5) / n
		Kit.add(u, Kit.extrude(Kit.poly([[-l / n / 2, 0], [l / n / 2, 0], [l / n / 2, y - .1], [-l / n / 2, y - .1]]), wide), Kit.flat(side), Vector3(x, 0, 0), 1.0, {line = .0022})
		Kit.add(u, Kit.extrude(Kit.rrect(l / n + .06, .16, .05), wide), Kit.flat(top), Vector3(x + .04, y - .08, 0), 1.0, {line = .0022})
		if runner: lay(u, Kit.rrect(l / n - .14, wide * .6, .02), runner, y + .02, Vector2(x + .04, 0))
	if not rail_: return
	var m := h / l
	var x0 := (r - .05) / m
	for s in [-1, 1]:
		var z: float = s * (wide / 2 + .18)
		Kit.add(u, Kit.extrude(Kit.poly([[0, 0], [l + .06, 0], [l + .06, r + .15], [x0, h + .2], [0, h + .2]]), .32), Kit.flat(side), Vector3(0, 0, z), 1.0, {line = .0036})
		var line := [Vector3(.1, h + 1.3, z), Vector3(x0, h + 1.3, z), Vector3(l - .1, r + 1.25, z)]
		Kit.add(u, sweep(line, box(.24, .2)), Kit.flat(rail_), Vector3.ZERO, 1.0, {line = .0034})
		var c := maxi(2, roundi(l / 2.4))
		for i in c + 1:
			var x := lerpf(.24, l - .24, i / float(c))
			var y := h + .2 if x < x0 else h + .2 - (x - x0) * m
			Kit.add(u, Kit.cyl(.09, .09, 1.2, 10), Kit.flat(rail_), Vector3(x, y + .5, z), 1.0, {line = .003})

## A trough to slide down.
static func chute(g: Node3D, pts: Array, wide: float, c: String, lip: String) -> void:
	var w := wide / 2
	pts = even(pts, .8)
	Kit.add(g, sweep(pts, [[-w, -.26], [w, -.26], [w, 0], [-w, 0]]), Kit.flat(c), Vector3.ZERO, 1.0, {line = .0036})
	# the lips stick out a touch at both ends and the stripe stops short, so no two ends share a face
	var long := pts.duplicate()
	long[0] += (pts[0] - pts[1]).normalized() * .1
	long[-1] += (pts[-1] - pts[-2]).normalized() * .1
	var short := pts.duplicate()
	short[0] = pts[0].lerp(pts[1], .3)
	short[-1] = pts[-1].lerp(pts[-2], .3)
	for s in [-1, 1]: Kit.add(g, sweep(long, [[s * w - .2, -.3], [s * w + .2, -.3], [s * w + .2, .62], [s * w - .2, .62]]), Kit.flat(lip), Vector3.ZERO, 1.0, {line = .0036})
	# a pale stripe down the middle, so you can see which way it bends
	Kit.add(g, sweep(short.map(func(p): return p + Vector3(0, .03, 0)), [[-w * .22, 0], [w * .22, 0], [w * .22, .1], [-w * .22, .1]]), Kit.flat(lip), Vector3.ZERO, 1.0, {line = 0.0})

## A rail with posts along the edge of a drop.
static func rail(g: Node3D, a: Vector3, b: Vector3, c: String, high := 1.0, gap := 3.0) -> void:
	Kit.add(g, sweep([a + Vector3(0, high, 0), b + Vector3(0, high, 0)], box(.2, .2)), Kit.flat(c), Vector3.ZERO, 1.0, {line = .003})
	var n := maxi(1, roundi(a.distance_to(b) / gap))
	for i in n + 1: Kit.add(g, Kit.cyl(.09, .09, high, 10), Kit.flat(c), a.lerp(b, i / float(n)) + Vector3(0, high / 2, 0), 1.0, {line = .003})

## A tuft of the desert: blades from one spot.
static func tuft(g: Node3D, x: float, y: float, z: float, s: float, c: String) -> void:
	for a in [-.6, -.2, .25, .65]: Kit.paper(g, Kit.poly([[-.09, 0], [.09, 0], [0, 1.0]]), c, Vector3(x, y, z), {rz = a, s = s})

## Something round and low: a bush, a rock, a cushion. Two flat colours.
static func dome(g: Node3D, p: Vector3, r: float, h: float, c: String, dark: String) -> void:
	# cut off flat at the bottom: it sits on the ground, it is not buried in it
	var prof := [[0, 0], [1.0, 0]]
	for i in 9: prof.append([cos(i * PI / 16) * (1.0 if i else 1.02), sin(i * PI / 16) if i else .05])
	prof.append([0, 1.0])
	Kit.add(g, Kit.lathe(prof, 30, true), Kit.paint(c, dark), p, Vector3(r, h, r), {line = .0034})

# ---------- finding your way ----------
## Fewest steps from one space to another, following the arrows. Works for any board.
static func count(B: GDScript, from: int, to: int) -> int:
	var seen := {from: 0}
	var q := [from]
	while q:
		var a: int = q.pop_front()
		if a == to: return seen[a]
		for b in B.next(a): if not seen.has(b):
			seen[b] = seen[a] + 1
			q.append(b)
	return 99

## Lay out a run of spaces: ids in order, evenly from one end to the other, stepping gently in and out.
static func run(m: Dictionary, ids: Array, kinds: String, x0: float, x1: float, y: float, z: float, sway := .45) -> void:
	for i in ids.size():
		var u := i / float(maxi(1, ids.size() - 1))
		m[ids[i]] = [snappedf(lerpf(x0, x1, u), .01), z + (sway if i % 2 else -sway), y, kinds[i]]
	for i in ids.size() - 1: m[ids[i]].append(ids[i + 1])
