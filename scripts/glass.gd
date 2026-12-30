class_name Glass extends Node3D
## A glass that can be filled to any level. Kinds: 0 martini, 1 tall, 2 coupe, 3 short.
const NAMES := ["Martini glass", "Tall glass", "Coupe", "Short glass"]
const IN := [
	[[.03, 1.0], [.92, 2.35]],
	[[.4, .14], [.5, 2.35]],
	[[.05, 1.12], [.46, 1.2], [.76, 1.42], [.9, 1.95]],
	[[.62, .14], [.74, 1.45]],
]
var kind := 0
var level := 0.0
var liq: MeshInstance3D
var surf: MeshInstance3D
var lo: MeshInstance3D      ## a second drink underneath, when there is one
var ring: MeshInstance3D
var goal := 0.0
var _shown := -1.0

static func make(par: Node, k: int, pos := Vector3.ZERO, s := 1.0) -> Glass:
	var g := Glass.new()
	g.kind = k
	par.add_child(g)
	g.position = pos
	g.scale = Vector3.ONE * s
	g._build()
	return g

func y0() -> float: return IN[kind][0][1]
func y1() -> float: return IN[kind][-1][1]
func at_y(v: float) -> float: return lerpf(y0(), y1(), v)
func rad(y: float) -> float:
	var p: Array = IN[kind]
	for i in p.size() - 1:
		if y <= p[i + 1][1]: return lerpf(p[i][0], p[i + 1][0], clampf(inverse_lerp(p[i][1], p[i + 1][1], y), 0, 1))
	return p[-1][0]

func _build() -> void:
	var b := Kit.grp(self)
	Kit.add(b, Kit.lathe([[1, 0], [0, 0]], 32), Kit.flat(Kit.INK, .3), Vector3(.45, .012, -.2), Vector3(1.05, 1, .3), {line = 0.0})
	if kind in [0, 2]:
		var h := y0()
		Kit.add(b, Kit.lathe([[0, 0], [.64, 0], [.66, .035], [.2, .075], [.06, .16], [.045, .55], [.05, h], [.09, h + .03], [0, h + .04]]), "cream")
	else:
		Kit.add(b, Kit.lathe([[0, 0], [IN[kind][0][0] + .05, 0], [IN[kind][0][0] + .05, .13], [0, .13]]), "cream")
	Kit.add(b, Kit.ring(IN[kind][-1][0], .03), "white", Vector3(0, y1(), 0), 1.0, {line = .0016})
	Kit.bake(b)
	var p: Array = IN[kind]
	var sil := PackedVector2Array()
	for q in p: sil.append(Vector2(q[0], q[1]))
	for i in range(p.size() - 1, -1, -1): sil.append(Vector2(-p[i][0], p[i][1]))
	Kit.add(self, Kit.extrude(sil, 0), Kit.flat("5a1c33", .42, 1), Vector3(0, 0, -.3), 1.0, {line = 0.0})
	var e := Kit.grp(self)
	for s in [-1, 1]: for i in p.size() - 1: Kit.stick(e, Vector2(s * (p[i][0] + .01), p[i][1]), Vector2(s * (p[i + 1][0] + .01), p[i + 1][1]), .013, .013, Kit.INK, .02)
	Kit.bake(e)
	liq = MeshInstance3D.new()
	surf = MeshInstance3D.new()
	lo = MeshInstance3D.new()
	for m in [liq, surf, lo]: add_child(m)
	set_drink(["d3ec4f", "9dbb3a", "eef7ad"])
	fill(0)

func set_drink(d: Array, under: Array = []) -> void:
	liq.material_override = Kit.paint(d[0], d[1])
	surf.material_override = Kit.flat(d[2])
	if under: lo.material_override = Kit.paint(under[0], under[1])
	lo.set_meta("on", not under.is_empty())
	_shown = -1

func set_goal(v: float) -> void:
	goal = v
	if ring: ring.queue_free()
	var y := at_y(v)
	ring = Kit.add(self, Kit.ring(rad(y) + .06, .03), Kit.flat("f03a22"), Vector3(0, y, 0), 1.0, {line = .0024})

func fill(v: float) -> void:
	level = v
	if absf(v - _shown) < .001: return
	_shown = v
	for m in [liq, surf, lo]: m.visible = v > .01
	if v <= .01: return
	var y := at_y(minf(v, 1))
	if lo.get_meta("on", false):
		var m := at_y(minf(v, 1) * .5)
		lo.mesh = _body(y0(), m)
		liq.mesh = _body(m, y)
	else:
		lo.visible = false
		liq.mesh = _body(y0(), y)
	surf.mesh = _disc(rad(y) * .96, y)

func _body(a: float, b: float) -> ArrayMesh:
	var hs := [a]
	for q in IN[kind]: if q[1] > a + .01 and q[1] < b - .01: hs.append(q[1])
	hs.append(b)
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var idx := PackedInt32Array()
	for h in hs:
		for i in 29:
			var d := Vector3(cos(i * TAU / 28), 0, sin(i * TAU / 28))
			v.append(d * rad(h) * .96 + Vector3(0, h, 0))
			n.append((d - Vector3(0, .35 if kind in [0, 2] else 0.0, 0)).normalized())
	for k in hs.size() - 1:
		for i in 28:
			var o := k * 29 + i
			idx.append_array([o, o + 1, o + 29, o + 1, o + 30, o + 29])
	return _commit(v, n, idx)

func _disc(r: float, y: float) -> ArrayMesh:
	var v := PackedVector3Array([Vector3(0, y, 0)])
	var n := PackedVector3Array([Vector3.UP])
	var idx := PackedInt32Array()
	for i in 29:
		v.append(Vector3(cos(i * TAU / 28) * r, y, sin(i * TAU / 28) * r))
		n.append(Vector3.UP)
	for i in range(1, 29): idx.append_array([0, i, i + 1])
	return _commit(v, n, idx)

func _commit(v: PackedVector3Array, n: PackedVector3Array, idx: PackedInt32Array) -> ArrayMesh:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = n
	a[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m
