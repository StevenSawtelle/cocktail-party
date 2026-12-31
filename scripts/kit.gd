class_name Kit
## Drawing kit: every shape in the game is made here, so every screen shares one look.
## Matte two-tone colour, ink outlines, thick paper cut-outs.

const INK := Color("12102a")
## base colour, then its shadow colour. Shadows change hue instead of going grey.
const C := {
	orange = ["ff6a13", "d02c10"], tomato = ["f03a22", "8f1030"], mustard = ["ffb81c", "ee6a0c"],
	cream = ["fff0d0", "f59a4e"], teal = ["0fa39a", "07455c"], deep = ["0b4a58", "082338"],
	aqua = ["7fe3d4", "158a9a"], olive = ["a8c92f", "467a22"], cherry = ["ff2f4a", "980a3c"],
	zest = ["ffd21f", "f07c0c"], ice = ["b8f1ff", "2f9bd0"], brass = ["ffa92e", "a8421a"],
	wood = ["8a3a1a", "421428"], white = ["ffffff", "ffc08a"], leaf = ["4fae3d", "2b7d3a"],
	bar = ["16958f", "0c6a70"], pink = ["ff6f9c", "b3225f"], berry = ["8a4cc4", "42196e"],
	juniper = ["4a7bf0", "1f2f8c"], bean = ["8d5636", "3a1a14"], egg = ["fff3dc", "e0a66a"], jade = ["14b37d", "075743"],
	cork = ["e6ab6c", "9c5628"], peel = ["ff8a1f", "cc3d0c"],
}
static var _mats := {}
static var _geo := {}

static func col(n) -> Color:
	if n is Color: return n
	return Color(C[n][0]) if C.has(n) else Color(n)

# ---------- materials ----------
static func cel(n: String) -> Material:
	return paint(C[n][0], C[n][1])

static func paint(a: String, b: String) -> Material:
	var k := a + b
	if not _mats.has(k):
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/cel.gdshader")
		m.set_shader_parameter("base", Color(a))
		m.set_shader_parameter("shade", Color(b))
		_mats[k] = m
	return _mats[k]

static func flat(c, alpha := 1.0, prio := 0) -> Material:
	var q := col(c)
	var k := "f%s%.2f%d" % [q.to_html(), alpha, prio]
	if not _mats.has(k):
		var m := ShaderMaterial.new()
		q.a = alpha
		m.shader = load("res://shaders/clear.gdshader" if alpha < 1.0 else "res://shaders/flat.gdshader")
		m.set_shader_parameter("c", q)
		if alpha < 1.0: m.render_priority = prio
		_mats[k] = m
	return _mats[k]

## Every outline in the game is this one material.
static func ink() -> ShaderMaterial:
	if not _mats.has("ink"):
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/ink.gdshader")
		m.set_shader_parameter("ink", INK)
		_mats["ink"] = m
	return _mats["ink"]

## Two colours blended by printed dots between two heights in the world.
static func tone(a: String, b: String, y0: float, y1: float) -> Material:
	var k := "t%s%s%.1f_%.1f" % [a, b, y0, y1]
	if not _mats.has(k):
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/tone.gdshader")
		m.set_shader_parameter("top", Color(a))
		m.set_shader_parameter("low", Color(b))
		m.set_shader_parameter("y0", y0)
		m.set_shader_parameter("y1", y1)
		_mats[k] = m
	return _mats[k]

# ---------- shapes ----------
## Closed outline from points [x,y] and curves [x1,y1,x2,y2,x,y].
static func bez(x: float, y: float, segs: Array) -> PackedVector2Array:
	var p := PackedVector2Array([Vector2(x, y)])
	for s in segs:
		if s.size() == 2:
			p.append(Vector2(s[0], s[1]))
		else:
			var a := p[p.size() - 1]
			for i in range(1, 13):
				p.append(a.bezier_interpolate(Vector2(s[0], s[1]), Vector2(s[2], s[3]), Vector2(s[4], s[5]), i / 12.0))
	if p[0].distance_to(p[p.size() - 1]) < .0005: p.remove_at(p.size() - 1)
	return p

static func poly(a: Array) -> PackedVector2Array:
	var p := PackedVector2Array()
	for q in a: p.append(Vector2(q[0], q[1]))
	return p

static func ell(rx: float, ry: float, n := 28) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in n: p.append(Vector2(cos(i * TAU / n) * rx, sin(i * TAU / n) * ry))
	return p

static func rrect(w: float, h: float, r: float) -> PackedVector2Array:
	var p := PackedVector2Array()
	for k in 4:
		var c := Vector2([1, -1, -1, 1][k] * (w / 2 - r), [1, 1, -1, -1][k] * (h / 2 - r))
		for i in 7: p.append(c + Vector2.from_angle((k + i / 6.0) * PI / 2) * r)
	return p

static func star(n: int, big: float, small: float) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in n * 2:
		var r := small if i % 2 else big * (.76 if i % 4 else 1.0)
		p.append(Vector2.from_angle(i * PI / n) * r)
	return p

static func arc(r: float, t: float, a: float, b: float) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in 15: p.append(Vector2.from_angle(lerpf(a, b, i / 14.0)) * r)
	for i in 15:
		var k := i / 14.0
		p.append(Vector2.from_angle(lerpf(b, a, k)) * (r - t * sin(k * PI) - .004))
	return p

static func _mesh(v: PackedVector3Array, n: PackedVector3Array, idx: PackedInt32Array) -> ArrayMesh:
	for i in range(0, idx.size(), 3):
		var a := v[idx[i]]
		if (v[idx[i + 1]] - a).cross(v[idx[i + 2]] - a).dot(n[idx[i]] + n[idx[i + 1]] + n[idx[i + 2]]) > 0:
			var t := idx[i + 1]
			idx[i + 1] = idx[i + 2]
			idx[i + 2] = t
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m

static func extrude(p: PackedVector2Array, d: float) -> ArrayMesh:
	if Geometry2D.is_polygon_clockwise(p): p.reverse()
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var idx := PackedInt32Array()
	var tri := Geometry2D.triangulate_polygon(p)
	if tri.is_empty(): push_error("shape could not be filled")
	for s in ([1, -1] if d > 0 else [1]):
		var o := v.size()
		for q in p:
			v.append(Vector3(q.x, q.y, s * d / 2))
			n.append(Vector3(0, 0, s))
		for i in tri: idx.append(o + i)
	if d > 0:
		for i in p.size():
			var a := p[i]
			var b := p[(i + 1) % p.size()]
			var m := Vector3(b.y - a.y, a.x - b.x, 0).normalized()
			var o := v.size()
			for q in [[a, 1], [b, 1], [b, -1], [a, -1]]:
				v.append(Vector3(q[0].x, q[0].y, q[1] * d / 2))
				n.append(m)
			for k in [0, 1, 2, 0, 2, 3]: idx.append(o + k)
	var out := _mesh(v, n, idx)
	out.set_meta("sheet", [p, d / 2])
	return out

## Spin a profile of [radius, height] around the upright axis, listed from the bottom up the outside.
## A cube with soft corners, one unit from middle to face.
static var _soft: ArrayMesh
static func soft_cube(p := 7.0) -> ArrayMesh:
	if _soft: return _soft
	var vs := PackedVector3Array()
	var ns := PackedVector3Array()
	var idx := PackedInt32Array()
	var n := 12
	var at := func(f: int, u: float, v: float) -> Vector3:
		u = sin(u * PI / 2) if absf(u) < 1 else u
		v = sin(v * PI / 2) if absf(v) < 1 else v
		return [Vector3(u, v, 1), Vector3(-u, v, -1), Vector3(1, v, -u), Vector3(-1, v, u), Vector3(u, 1, -v), Vector3(u, -1, v)][f]
	for f in 6: for i in n: for j in n:
		for q in [[0, 0], [1, 1], [1, 0], [0, 0], [0, 1], [1, 1]]:
			var d: Vector3 = at.call(f, (i + q[0]) * 2.0 / n - 1, (j + q[1]) * 2.0 / n - 1)
			var k := pow(pow(absf(d.x), p) + pow(absf(d.y), p) + pow(absf(d.z), p), 1 / p)
			var v := d / k
			ns.append(Vector3(signf(v.x) * pow(absf(v.x), p - 1), signf(v.y) * pow(absf(v.y), p - 1), signf(v.z) * pow(absf(v.z), p - 1)).normalized())
			idx.append(vs.size())
			vs.append(v)
	_soft = _mesh(vs, ns, idx)
	return _soft

## Something you can look into gets its line from its outside only, with a lid on. Its inside wall would grow a line of its
## own that fights with the rim. around: the outside to draw round, when a rim or a band sticks out further.
static func lathe(prof: Array, seg := 36, smooth := false, around := []) -> ArrayMesh:
	var key := "l%s%d%s%s" % [prof, seg, smooth, around]
	if _geo.has(key): return _geo[key]
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var idx := PackedInt32Array()
	var sn := []
	for k in prof.size() - 1:
		sn.append(Vector2(prof[k + 1][1] - prof[k][1], prof[k][0] - prof[k + 1][0]).normalized())
	for k in prof.size() - 1:
		var o := v.size()
		for e in 2:
			var nn: Vector2 = sn[k]
			if smooth:
				var j := k - 1 if e == 0 else k + 1
				if j >= 0 and j < sn.size(): nn = (nn + sn[j]).normalized()
			for i in seg + 1:
				var a := i * TAU / seg
				v.append(Vector3(cos(a) * prof[k + e][0], prof[k + e][1], sin(a) * prof[k + e][0]))
				n.append(Vector3(cos(a) * nn.x, nn.y, sin(a) * nn.x))
		for i in seg:
			var a := o + i
			var b := a + seg + 1
			if prof[k][0] > .0001: idx.append_array([a, a + 1, b])
			if prof[k + 1][0] > .0001: idx.append_array([a + 1, b + 1, b])
	_geo[key] = _mesh(v, n, idx)
	if around.is_empty(): around = _outside(prof)
	if around: _geo[key].set_meta("outline", outline(lathe(around, seg)))
	return _geo[key]

## The outside of an open vessel, closed at the top. Nothing for a shape that is not open.
static func _outside(p: Array) -> Array:
	var k := 0
	var low: float = p[0][1]
	for i in p.size():
		if p[i][1] >= p[k][1]: k = i
		low = minf(low, p[i][1])
	var in_: float = p[k][1]
	for i in range(k, p.size()): in_ = minf(in_, p[i][1])
	if k == p.size() - 1 or p[k][0] < .05 or p[k][1] - in_ < .1 * (p[k][1] - low) or p[-1][0] > p[k][0]: return []
	return p.slice(0, k + 1) + [[0, p[k][1]]]

static func ball() -> ArrayMesh:
	var p := []
	for i in 17: p.append([maxf(0, sin(i * PI / 16)), -cos(i * PI / 16)])
	return lathe(p, 30, true)

static func cyl(top: float, bot: float, h: float, seg := 24) -> ArrayMesh:
	return lathe([[0, -h / 2], [bot, -h / 2], [top, h / 2], [0, h / 2]], seg)

static func ring(r: float, t: float) -> ArrayMesh:
	var p := []
	for i in 13:
		var a := -i * TAU / 12
		p.append([r - cos(a) * t, sin(a) * t])
	return lathe(p, 48, true)

# ---------- placing ----------
static func grp(par: Node, x := 0.0, y := 0.0, z := 0.0) -> Node3D:
	var g := Node3D.new()
	g.position = Vector3(x, y, z)
	par.add_child(g)
	return g

## o: line (outline width, 0 for none), rx, ry, rz
static var thick := 1.0     ## bolder ink, for pictures that will be shown small
static func add(par: Node, mesh: ArrayMesh, mat, pos := Vector3.ZERO, scl = 1.0, o := {}) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.material_override = mat if mat is Material else (cel(mat) if C.has(mat) else flat(mat))
	m.position = pos
	m.rotation = Vector3(o.get("rx", 0.0), o.get("ry", 0.0), o.get("rz", 0.0))
	m.scale = scl if scl is Vector3 else Vector3.ONE * scl
	if thing: m.set_meta("thing", thing)
	# what the ink needs to know: how wide its line is, and how big it is. Paper with no line of its own is not a thing,
	# it is a pattern on whatever lies under it
	var w: float = o.get("line", .0021) * thick
	if w > 0 and thing: m.set_meta("inked", true)
	var b := mesh.get_aabb().size
	if w <= 0 and minf(b.x, minf(b.y, b.z)) < .002: w = -1.0
	m.set_meta("tag", Vector2(w, b.x + b.y + b.z - minf(b.x, minf(b.y, b.z))))   # how far it spreads: a thin star under a disc is the bigger one
	par.add_child(m)
	return m

## A flat piece of coloured paper with no outline.
static func paper(par: Node, p: PackedVector2Array, c, pos := Vector3.ZERO, o := {}) -> MeshInstance3D:
	return add(par, extrude(p, 0), flat(c, o.get("a", 1.0)), pos, o.get("s", 1.0), {line = 0.0, rz = o.get("rz", 0.0)})

static func stick(par: Node, a: Vector2, b: Vector2, w0: float, w1: float, c = INK, z := 0.0) -> MeshInstance3D:
	var d := b - a
	var m := (a + b) / 2
	return add(par, cyl(w1, w0, d.length(), 10), flat(c), Vector3(m.x, m.y, z), 1.0, {line = 0.0, rz = d.angle() - PI / 2})

static var _sign: Font
## The display face for signs in the scene. It keeps smaller copies of itself, so far away words stay smooth
## instead of sparkling when the camera moves.
static func sign_font() -> Font:
	if not _sign:
		_sign = UI.display().duplicate(true)
		if _sign is FontFile: _sign.generate_mipmaps = true
		elif _sign is FontVariation and _sign.base_font is FontFile:
			_sign.base_font = _sign.base_font.duplicate(true)
			_sign.base_font.generate_mipmaps = true
	return _sign

static func text3(par: Node, s: String, size: float, c, pos := Vector3.ZERO, edge := 0) -> Label3D:
	var l := Label3D.new()
	l.text = Words.t(s)
	l.set_meta("words", s)
	l.font = sign_font()
	l.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	l.font_size = 160
	l.pixel_size = size / 160.0
	l.modulate = col(c)
	l.outline_size = edge
	l.outline_modulate = INK
	l.position = pos
	l.double_sided = false
	par.add_child(l)
	return l

## The shape an outline is made from: the same corners, but each with one single direction to grow in, or it would split
## open there. A paper cut-out grows sideways only.
static func outline(q: Mesh) -> Mesh:
	if q.has_meta("outline"): return q.get_meta("outline")
	var v: PackedVector3Array
	var n: PackedVector3Array
	var idx := PackedInt32Array()
	if q.has_meta("sheet"):
		var p: PackedVector2Array = q.get_meta("sheet")[0]
		var h := maxf(q.get_meta("sheet")[1], .002)
		var c := p.size()
		var tri := Geometry2D.triangulate_polygon(p)
		for s in [1, -1]: for i in c:
			var a := (p[i] - p[posmod(i - 1, c)]).normalized()
			var b := (p[(i + 1) % c] - p[i]).normalized()
			var m := Vector2(a.y + b.y, -a.x - b.x).normalized()
			v.append(Vector3(p[i].x, p[i].y, s * h))
			# a thick shape is also seen from its sides, so there the line goes round the front and back too
			n.append(Vector3(m.x, m.y, s if h > .05 else 0.0).normalized())
		for i in c:
			var j := (i + 1) % c
			idx.append_array([i, j, i + c, j, j + c, i + c])
		for i in range(0, tri.size(), 3):
			var flip := (p[tri[i + 1]] - p[tri[i]]).cross(p[tri[i + 2]] - p[tri[i]]) < 0
			idx.append_array([tri[i] + c, tri[i + (2 if flip else 1)] + c, tri[i + (1 if flip else 2)] + c])
	else:
		var arr := q.surface_get_arrays(0)
		v = arr[Mesh.ARRAY_VERTEX]
		n = arr[Mesh.ARRAY_NORMAL]
		if arr[Mesh.ARRAY_INDEX]: idx = arr[Mesh.ARRAY_INDEX]
		var by := {}
		for i in v.size():
			var k := Vector3i((v[i] * 1000).round())
			by[k] = by.get(k, Vector3.ZERO) + n[i]
		for i in v.size():
			var s: Vector3 = by[Vector3i((v[i] * 1000).round())]
			if s.length() > .001: n[i] = s.normalized()
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	out[Mesh.ARRAY_VERTEX] = v
	out[Mesh.ARRAY_NORMAL] = n
	if idx: out[Mesh.ARRAY_INDEX] = idx
	var o := ArrayMesh.new()
	o.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, out)
	q.set_meta("outline", o)
	return o

## Merge everything that never moves on its own into one mesh per colour.
static var thing := ""      ## the name of the object being made, see Way.it
static var raw := false      ## the art checker looks at things one by one, before they are merged
static var hold := false     ## while a board is being built nothing is merged, so every object can still be told apart
static var later := []
static func done() -> void:
	hold = false
	thing = ""
	# anything added to a group after it was closed moves on its own, and stays loose
	for q in later: bake(q[0], q[0].get_children().filter(func(c): return not c in q[1]))
	later.clear()
static func bake(root: Node3D, skip: Array = []) -> void:
	if raw: return
	if hold:
		later.append([root, root.get_children()])
		return
	var st := {}
	var gone: Array[Node] = []
	_kept = root.get_meta("sheets", [])
	_gather(root, Transform3D.IDENTITY, skip, st, gone)
	if _kept: root.set_meta("sheets", _kept)
	for g in gone: g.free()
	for m in st:
		var i := MeshInstance3D.new()
		i.mesh = st[m].commit()
		i.mesh.set_meta("tagged", true)
		i.material_override = m
		i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if m == ink(): i.layers = Ink.LINES
		root.add_child(i)

static var _count := 0
## The number of one object, each well away from the last. A copy of a node does not keep the number of the original.
static func number(m: Node) -> float:
	var q: Array = m.get_meta("num", [0, 0])
	if q[0] != m.get_instance_id():
		_count += 1
		q = [m.get_instance_id(), _count % 40]
		m.set_meta("num", q)
	return fposmod(q[1] * .618034, 1.0)

## Pieces that make up one thing, like the lengths of a hedge: same number, same size, so no line across the joins.
static func one(m: MeshInstance3D, num: int, size: float) -> MeshInstance3D:
	m.set_meta("num", [m.get_instance_id(), num])
	m.set_meta("tag", Vector2(m.get_meta("tag").x, size))
	return m

## A part with no line of its own that sits inside something with a line belongs to it: the drink in a glass, the band
## round a hat. It shares that thing's number, so the line goes round both together and never between them.
## Answers what the ink needs to know about this part: [number, width of line, size, thickness].
static func _whose(m: MeshInstance3D) -> Array:
	var q: Vector2 = m.get_meta("tag")
	var out := [number(m), q.x, q.y, _thick(m.mesh)]
	if q.x > 0 or m.material_override == flat(INK) or not m.get_parent(): return out
	var mine := (m.transform * m.mesh.get_aabb()).grow(.001)
	var best := INF
	for c in m.get_parent().get_children():
		if q.x < 0: break
		if c == m or not c is MeshInstance3D or not c.has_meta("tag") or c.get_meta("tag").x <= 0 or not c.visible: continue
		var box: AABB = c.transform * c.mesh.get_aabb()
		var size := box.size.length()
		if size >= best or size > mine.size.length() * 6 or not box.grow(size * .03).encloses(mine): continue
		best = size
		out = _as(c, m, c.get_meta("tag").x)
	if best < INF or q.x >= 0: return out
	# paint is part of whatever it is painted on
	var g := _ground(m)
	return out if g == m else _as(g, m, g.get_meta("tag").x)

## What a piece of paint is painted on, through any number of layers. Itself if it hangs free.
static func _ground(m: MeshInstance3D, deep := 0) -> MeshInstance3D:
	var mine := m.transform * m.mesh.get_aabb()
	var thin := mine.size.min_axis_index()
	var mid := mine.get_center()[thin]
	var under: MeshInstance3D
	var best := .12
	for c in m.get_parent().get_children():
		if c == m or not c is MeshInstance3D or not c.has_meta("tag") or not c.visible: continue
		var box: AABB = c.transform * c.mesh.get_aabb()
		# a rim may be painted right out to the edge of its floor, so an outlined thing need not be bigger
		if box.size.length() < mine.size.length() * (.98 if c.get_meta("tag").x > 0 else 1.02): continue
		# on the floor only the top of a thing below counts: paint running under a mat is not on the mat
		var gap := mid - box.end[thin]
		if thin != 1: gap = minf(absf(gap), absf(mid - box.position[thin]))
		elif gap < -.004: continue
		var wide := box.grow(.05)
		wide.position[thin] = mine.position[thin] - 1
		wide.size[thin] = mine.size[thin] + 2
		if gap >= best or not wide.encloses(mine): continue
		best = gap
		under = c
	if not under or deep > 8: return m
	return under if under.get_meta("tag").x > 0 else _ground(under, deep + 1)

static func _big(m: Node3D) -> float: return maxf(.0001, m.scale.abs()[m.scale.abs().max_axis_index()])
static func _as(c: MeshInstance3D, m: MeshInstance3D, w: float) -> Array: return [number(c), w, c.get_meta("tag").y * _big(c) / _big(m), _thick(c.mesh) * _big(c) / _big(m)]

## How thick a shape is, however it is turned: a post is as thick as it is wide, a card about a third of its size.
## A line is never wide compared with the thing it goes round, so thin parts close together do not fill up with black.
static func _thick(q: Mesh) -> float:
	if q.has_meta("thick"): return q.get_meta("thick")
	var arr := q.surface_get_arrays(0)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var idx = arr[Mesh.ARRAY_INDEX]
	var n: int = (idx.size() if idx else v.size()) / 3
	var step := maxi(1, n / 48)      # a sample is enough on a shape with many corners
	var a := 0.0
	for i in range(0, n, step):
		var o := v[idx[i * 3]] if idx else v[i * 3]
		a += ((v[idx[i * 3 + 1]] if idx else v[i * 3 + 1]) - o).cross((v[idx[i * 3 + 2]] if idx else v[i * 3 + 2]) - o).length() / 2 * step
	var out := a / maxf(.0001, 4 * q.get_aabb().size.length())
	q.set_meta("thick", out)
	return out

## Something that moves by itself gets its number here. G calls this when it appears, unless it was merged first.
static var _own := {}
static func tag(m: MeshInstance3D) -> void:
	if not is_instance_valid(m) or not m.has_meta("tag") or m.mesh == null or m.mesh.has_meta("tagged"): return
	var w := _whose(m)
	var k := [m.mesh, w]
	if not _own.has(k):
		if _own.size() > 3000: _own.clear()
		var c := _tagged(m, Transform3D.IDENTITY, w)
		c.set_meta("tagged", true)
		if m.mesh.has_meta("sheet"): c.set_meta("sheet", m.mesh.get_meta("sheet"))
		_own[k] = [c, _tagged(m, Transform3D.IDENTITY, w, outline(m.mesh)) if m.get_meta("tag").x > 0 else null]
	m.mesh = _own[k][0]
	if _own[k][1]:
		var h := MeshInstance3D.new()
		h.mesh = _own[k][1]
		h.material_override = ink()
		h.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		h.layers = Ink.LINES if m.layers == 1 else m.layers
		m.add_child(h)

## Once merged, an object's number and size are kept in its corners.
static func _tagged(c: MeshInstance3D, t: Transform3D, w: Array, from: Mesh = null) -> Mesh:
	var s := t.basis.get_scale().abs()
	var k := maxf(s.x, maxf(s.y, s.z))
	var arr := (from if from else c.mesh).surface_get_arrays(0)
	var n: int = arr[Mesh.ARRAY_VERTEX].size()
	var u2 := PackedVector2Array()
	if c.mesh.has_meta("tagged"):
		u2 = arr[Mesh.ARRAY_TEX_UV2]
		for i in n: u2[i] *= k
	elif w.is_empty(): return c.mesh
	else:
		var uv := PackedVector2Array()
		uv.resize(n)
		uv.fill(Vector2(w[0], w[1]))
		u2.resize(n)
		u2.fill(Vector2(w[2], w[3]) * k)
		arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_TEX_UV2] = u2
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return out

## Every flat face in a group that looks up (or, for a wall, towards you): its outline seen from there, and its height.
## A group that has been merged remembers what it was made of.
static func sheets(n: Node, up: bool, x := Transform3D.IDENTITY, out := []) -> Array:
	var add_ := func(s: Array, t: Transform3D) -> void:
		var f := t.basis.z.normalized()
		if (f.y if up else f.z) < .999: return
		var p := PackedVector2Array()
		var h := 0.0
		for q: Vector2 in s[0]:
			var v: Vector3 = t * Vector3(q.x, q.y, s[1])
			p.append(Vector2(v.x, -v.z) if up else Vector2(v.x, v.y))
			h = v.y if up else v.z
		out.append([p, h])
	if n is MeshInstance3D and n.mesh and n.mesh.has_meta("sheet"): add_.call(n.mesh.get_meta("sheet"), x)
	for s in n.get_meta("sheets", []): add_.call(s[0], x * s[1])
	for c in n.get_children(): if c is Node3D: sheets(c, up, x * c.transform, out)
	return out

## THE BORDER RULE: a pattern belongs to the face it lies on and stops where that face stops, so it can never run over
## a rim, a frame or an edge. Returns the pieces of `p` that are left.
static func inside(all: Array, p: PackedVector2Array, at: Vector2, h: float) -> Array:
	var on := []
	var big := absf(Props._area(p))
	for s in all:   # a tile smaller than the pattern is part of the floor, not a border
		if s[1] <= h and absf(Props._area(s[0])) > big and (on.is_empty() or s[1] > on[1]) and Geometry2D.is_point_in_polygon(at, s[0]): on = s
	return [p] if on.is_empty() else Geometry2D.intersect_polygons(p, on[0])

## Everything painted in a group that runs over the border of the face it lies on. A face has a border when it has an ink
## line, or lies on a slightly larger face. Each answer: the paint, the face, that face's outline as the paint sees it,
## and how much runs over. The checker asks this of every scene; trim() cuts it off.
static func spills(root: Node) -> Array:
	var all := []
	var walk := [[root, Transform3D.IDENTITY]]
	while walk:
		var w: Array = walk.pop_back()
		var n: Node = w[0]
		if n is Node3D and not n.visible: continue
		for c in n.get_children(): walk.append([c, w[1] * c.transform if c is Node3D else w[1]])
		if not (n is MeshInstance3D and n.mesh and n.mesh.has_meta("sheet")): continue
		var t: Transform3D = w[1]
		if absf(t.basis.determinant()) < .000001: continue
		var s: Array = n.mesh.get_meta("sheet")
		var m := Vector2.ZERO
		var a := 0.0
		for i in s[0].size():
			m += s[0][i] / s[0].size()
			a += s[0][i].cross(s[0][(i + 1) % s[0].size()]) / 2
		all.append({n = n, p = s[0], h = s[1], t = t, i = t.affine_inverse(), c = m, a = absf(a) * t.basis.x.length() * t.basis.y.length(), f = t.basis.z.normalized(), ink = n.has_meta("tag") and n.get_meta("tag").x > 0})
	# the outline of q as p sees it, if q lies just under p
	var under := func(q: Dictionary, p: Dictionary) -> Array:
		var r: Transform3D = p.i * q.t
		var h: float = (r * Vector3(0, 0, q.h)).z
		if h > p.h + .0005 or (p.h - h) * p.t.basis.z.length() > .2: return []
		var o := PackedVector2Array()
		for v: Vector2 in q.p:
			var k := r * Vector3(v.x, v.y, q.h)
			o.append(Vector2(k.x, k.y))
		return [o, h]
	var out := []
	for p in all:
		if p.ink or p.h > 0 or p.a < .002: continue
		var on := []
		var of = null
		for q in all:
			if q.a <= p.a or q.f.dot(p.f) < .999: continue
			var o: Array = under.call(q, p)
			if o and (on.is_empty() or o[1] > on[1]) and Geometry2D.is_point_in_polygon(p.c, o[0]):
				on = o
				of = q
		if of == null: continue
		var edge: bool = of.ink
		if not edge: for q in all:
			if q.a > of.a and q.a < of.a * 1.6 and q.f.dot(of.f) > .999:
				var o: Array = under.call(q, of)
				if o and Geometry2D.clip_polygons(of.p, o[0]).is_empty():
					edge = true
					break
		if not edge: continue
		var over := 0.0
		for bit in Geometry2D.clip_polygons(p.p, on[0]): over += absf(Props._area(bit)) * p.t.basis.x.length() * p.t.basis.y.length()
		if over > .0005: out.append({n = p.n, of = of.n, on = on[0], over = over, a = p.a, at = p.t.origin})
	return out

## Cut off everything painted in this group that runs over a border. Call it before the group is merged.
static func trim(root: Node) -> void:
	for s in spills(root):
		var first := true
		for q in Geometry2D.intersect_polygons(s.n.mesh.get_meta("sheet")[0], s.on):
			if Geometry2D.triangulate_polygon(q).is_empty(): continue
			var m: MeshInstance3D = s.n
			if not first:
				m = s.n.duplicate()
				s.n.get_parent().add_child(m)
			m.mesh = extrude(q, 0)
			first = false

static var _kept := []
static func _gather(n: Node, x: Transform3D, skip: Array, st: Dictionary, gone: Array[Node]) -> bool:
	var empty := true
	for c in n.get_children():
		if c in skip or not c is Node3D or c is Label3D:
			empty = false
			continue
		var t: Transform3D = x * c.transform
		if not _gather(c, t, skip, st, gone): empty = false
		if c.has_meta("sheets"):
			for s in c.get_meta("sheets"): _kept.append([s[0], t * s[1]])
			c.remove_meta("sheets")
		if c is MeshInstance3D:
			if not st.has(c.material_override):
				st[c.material_override] = SurfaceTool.new()
				st[c.material_override].begin(Mesh.PRIMITIVE_TRIANGLES)
			if c.mesh.has_meta("sheet"): _kept.append([c.mesh.get_meta("sheet"), t])
			var w := _whose(c) if c.has_meta("tag") else []
			if w and c.get_meta("tag").x > 0 and not c.mesh.has_meta("tagged"):
				if not st.has(ink()):
					st[ink()] = SurfaceTool.new()
					st[ink()].begin(Mesh.PRIMITIVE_TRIANGLES)
				st[ink()].append_from(_tagged(c, t, w, outline(c.mesh)), 0, t)
			st[c.material_override].append_from(_tagged(c, t, w), 0, t)
			if n is MeshInstance3D: continue
			gone.append(c)
	return empty
