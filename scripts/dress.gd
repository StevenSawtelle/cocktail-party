class_name Dress
## Sets: the Starlite motel, its desert and its bar.

## A backdrop sheet. Draw on it in the same units as the bar; distance is worked out for you.
static func sheet(par: Node, cam: Vector3, z: float) -> Node3D:
	var s := (cam.z - z) / cam.z
	var g := Kit.grp(par)
	g.position = cam * (1 - s)
	g.scale = Vector3.ONE * s
	return g

static func desert_sky(root: Node, cam: Vector3, a: String, b: String) -> void:
	var sky := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(90, 40)
	sky.mesh = q
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/sky.gdshader")
	m.set_shader_parameter("top", Color(a))
	m.set_shader_parameter("low", Color(b))
	m.set_shader_parameter("from", .47)
	m.set_shader_parameter("to", .6)
	sky.material_override = m
	sheet(root, cam, -60).add_child(sky)
	sky.position.y = 7

static func desert(root: Node, cam: Vector3, sun := Vector3(0, 4.9, 4.4)) -> void:
	desert_sky(root, cam, "dd5a34", "f2943f")
	var air := Sets.mover(sheet(root, cam, -52))
	Sets.cloud(air, Vector3(-8, sun.y + 2.3, 0), 1.2, "f7ab5c", 22, .3)
	Sets.cloud(air, Vector3(7, sun.y + .9, .1), .9, "f9b86c", 22, .45)
	var s := sheet(root, cam, -56)
	Kit.paper(s, Kit.ell(sun.z, sun.z, 72), "f5b84e", Vector3(sun.x, sun.y, 0))
	for k in [[2.4, .16], [1.75, .22]]: Kit.paper(s, Kit.rrect(sun.z * 2.1, k[1], .05), "f2943f", Vector3(sun.x, k[0], .1))
	var b := sheet(root, cam, -48)
	Kit.paper(b, Kit.poly([[-30, -4], [-30, 4.6], [-13.5, 4.6], [-13, 3.7], [-8, 3.7], [-6.6, 1], [-6, 1], [-5, -4]]), "bb3f29")
	Kit.paper(b, Kit.poly([[30, -4], [30, 4.9], [12.6, 4.9], [12, 3.4], [8.6, 3.4], [7.2, .8], [5, -4]]), "bb3f29")
	var g := sheet(root, cam, -40)
	Kit.paper(g, Kit.poly([[-32, -6], [-32, 1.5], [-9, 1.35], [2, 1.15], [12, 1.5], [32, 1.6], [32, -6]]), "9c2f27")
	motel(sheet(root, cam, -34), Vector3(-4.1, .1, 0))
	for x in [-11.2, 11.2]: palm(sheet(root, cam, -26), Vector3(x, -1, 0), 1.2, .45 if x < 0 else -.45)

static func motel(par: Node, pos: Vector3, s := 1.0) -> void:
	var g := Kit.grp(par, pos.x, pos.y, pos.z)
	g.scale = Vector3.ONE * s
	Kit.paper(g, Kit.poly([[-3.7, -2], [3.6, -2], [3.6, 2.2], [-3.7, 2.2]]), "72232c")
	Kit.paper(g, Kit.bez(-4.3, 2.55, [[-2, 2.0, 1, 2.05, 4.3, 2.75], [4.3, 2.5], [1, 1.8, -2, 1.75, -4.3, 2.3]]), "58162a", Vector3(0, 0, .1))
	for x in [-2.8, -1.4, 0, 1.4, 2.8]: Kit.paper(g, Kit.poly([[-.29, 0], [.29, 0], [.29, .6], [-.29, .6]]), "f5b84e", Vector3(x, 1.0, .1))

static func palm(par: Node, pos: Vector3, k := 1.0, lean := .45, c := "5a162c") -> void:
	var p := Kit.grp(par, pos.x, pos.y, pos.z)
	p.scale = Vector3.ONE * k
	Kit.paper(p, Kit.poly([[-.24, -1], [.24, -1], [lean + .13, 5], [lean - .13, 5]]), c)
	var i := 0
	for a in [-.35, .25, .85, 1.57, 2.3, 2.9, 3.5]:
		var f := 1.0 if a < 1.6 else -1.0
		Kit.paper(p, Kit.bez(0, f * -.08, [[.7, f * .4, 1.4, f * .1, 2.0, f * -.5], [1.4, f * -.15, .7, f * -.05, 0, f * -.14]]), c, Vector3(lean, 5, .02 + i * .01), {rz = a, s = 1.35})
		i += 1

static func bar(root: Node) -> void:
	var g := Kit.grp(root)
	Kit.add(g, Kit.extrude(Kit.rrect(60, .5, .06), 7.2), "bar", Vector3(0, -.25, .1))
	Kit.add(g, Kit.extrude(Kit.rrect(60, .36, .08), .4), "cream", Vector3(0, -.3, 3.8))
	Kit.add(g, Kit.extrude(Kit.poly([[-30, -20], [30, -20], [30, 0], [-30, 0]]), .4), Kit.flat("orange"), Vector3(0, -.5, 3.5))
	Kit.bake(g)

## Striped awning with bulbs and a sign whose words can change.
static func canopy(root: Node, y: float) -> Dictionary:
	var top := Kit.grp(root, 0, y, 1.1)
	var n := 17
	var w := 2.05
	var p := PackedVector2Array([Vector2(-n * w / 2, 30), Vector2(-n * w / 2, -.35)])
	for i in n:
		for k in range(1, 9):
			var a := PI * k / 8
			p.append(Vector2((i - n / 2.0) * w + w / 2 - cos(a) * w / 2, -.35 - sin(a) * .42))
	p.append(Vector2(n * w / 2, 30))
	Kit.add(top, Kit.extrude(p, .5), "tomato")
	Kit.add(top, Kit.extrude(Kit.rrect(36, .22, .05), .75), "cream", Vector3(0, .12, .05))
	Kit.add(top, Kit.extrude(Kit.rrect(36, .16, .05), .75), "orange", Vector3(0, .42, .05))
	var bulbs := []
	for i in 30: bulbs.append(Kit.add(top, Kit.ball(), Kit.flat("fff3b0"), Vector3((i - 14.5) * .86, -.18, .42), .15, {line = .0014}))
	# tucked in behind the sign, so only the outer rays show
	for d in [-1, 1]: burst(top, Vector3(d * 4.62, .56, .72), .98)
	var s := Kit.grp(top, 0, .5, .75)
	Kit.add(s, Kit.extrude(Kit.rrect(8.0, 1.75, .12), .4), "orange")
	Kit.paper(s, Kit.rrect(7.55, 1.36, .06), "0b4a58", Vector3(0, 0, .22))
	Kit.paper(s, Kit.rrect(7.3, 1.14, .3), "ffb81c", Vector3(0, 0, .23))
	Kit.paper(s, Kit.rrect(7.2, 1.04, .26), "0b4a58", Vector3(0, 0, .24))
	Kit.text3(s, "", .8, "ff6a13", Vector3(.045, -.045, .26))
	var l := Kit.text3(s, "", .8, "fff0d0", Vector3(0, 0, .28))
	var under: Label3D = l.get_parent().get_child(l.get_index() - 1)
	Kit.bake(top, bulbs)
	var c := {node = top, bulbs = bulbs, label = l, under = under, y = y}
	var flat := CanvasLayer.new()
	flat.layer = 0
	root.add_child(flat)
	var sign_ := Sign.new()
	sign_.c = c
	sign_.set_anchors_preset(Control.PRESET_FULL_RECT)
	sign_.mouse_filter = Control.MOUSE_FILTER_IGNORE
	flat.add_child(sign_)
	l.visible = false
	under.visible = false
	return c

## The words on the canopy, drawn flat at the screen's own sharpness instead of as a shrunken 3D label.
class Sign extends Control:
	var c := {}
	func _process(_dt: float) -> void:
		Dress.hang(c)
		queue_redraw()
	func _draw() -> void:
		var cam := get_viewport().get_camera_3d()
		if not cam or not is_instance_valid(c.label) or c.label.text == "" and not Dress.timed(c) or not c.node.is_visible_in_tree(): return
		var p: Vector3 = c.label.global_position
		var u: float = (cam.unproject_position(p + c.label.global_basis.x) - cam.unproject_position(p)).length()
		var say_: String = c.label.text
		var size_: float = 160 * c.label.pixel_size * u
		var o := cam.unproject_position(p)
		if Dress.timed(c):
			# the words move over to make room for the glass, and the two stay in the middle together
			var k := u * (1.35 if say_ == "" else 1.1) / 67
			var g := UI.clock_w(c.left, c.most, k)
			var gap := .3 * u if say_ != "" else 0.0
			var tw := 0.0
			if say_ != "":
				tw = UI.display().get_string_size(Words.t(say_), HORIZONTAL_ALIGNMENT_LEFT, -1, int(size_)).x
				var fits_ := minf(1, (6.7 * u - g - gap) / maxf(tw, 1))
				size_ *= fits_
				tw *= fits_
			UI.clock(self, o + Vector2((tw + gap) / 2, 0), c.left, c.most, k)
			o.x -= (g + gap) / 2
		if say_ == "": return
		UI.text(self, say_, o + Vector2(.045, .045) * u, int(size_), Color("ff6a13"))
		UI.text(self, say_, o, int(size_), UI.CREAM)

## Keep the sign at the top of the window. A taller window shows more sky, and the sign goes up with it.
static func hang(c: Dictionary) -> void:
	var n: Node3D = c.node
	var cam := n.get_viewport().get_camera_3d()
	if not cam: return
	var v := n.get_viewport().get_visible_rect().size
	var tall := maxf(1, 1.783 * v.y / v.x)
	var far := (n.global_position - cam.global_position).dot(-cam.global_basis.z)
	n.position.y = c.y + tan(deg_to_rad(cam.fov / 2)) * far * (1 - 1 / tall) / n.get_parent().global_basis.get_scale().y

## Tell the sign how much time is left. It has to be told on every frame: when the telling stops, the glass goes away.
static func time(c: Dictionary, left: float, most: float) -> void:
	c.left = maxf(0, left)
	c.most = most
	c.told = Engine.get_process_frames()
static func timed(c: Dictionary) -> bool: return Engine.get_process_frames() - c.get("told", -99) < 15

static func say(c: Dictionary, s: String) -> void:
	if c.label.text == s: return
	for l in [c.label, c.under]:
		l.text = s
		if l.has_meta("words"): l.remove_meta("words")
		var w := UI.display().get_string_size(Words.t(s), HORIZONTAL_ALIGNMENT_LEFT, -1, 160).x
		l.pixel_size = minf(.8 / 160, 6.5 / maxf(w, 1))

## A star of spokes, cut from flat paper so the middle sits exactly in the middle. Every spoke ends in a ball.
static func burst(par: Node, pos: Vector3, s := 1.0) -> void:
	var b := Kit.grp(par, pos.x, pos.y, pos.z)
	b.scale = Vector3.ONE * s
	for g in 2:
		var grow := 0.0 if g else .05
		var z := g * .04
		for i in 12:
			var v := Vector2.from_angle(PI / 2 + i * TAU / 12)
			var l := .62 if i % 2 else .94
			var side := v.orthogonal() * (.034 + grow)
			Kit.paper(b, PackedVector2Array([side, v * l + side, v * l - side, -side]), "ffa92e" if g else Kit.INK, Vector3(0, 0, z))
			Kit.paper(b, Kit.ell(.115 + grow, .115 + grow, 24), ("fff0d0" if i % 2 else "ffb81c") if g else Kit.INK, Vector3(v.x * l, v.y * l, z + .015))
		Kit.paper(b, Kit.ell(.25 + grow, .25 + grow, 36), "f03a22" if g else Kit.INK, Vector3(0, 0, .07 + z))

static func shaker(par: Node, pos: Vector3, s := 1.0) -> Node3D: return Props.shaker(par, pos, s)

## Fit a width and height into view at a distance, whatever the window's shape.
static func fit(cam: Camera3D, w: float, h: float, dist: float) -> void:
	var v := cam.get_viewport().get_visible_rect().size
	cam.fov = rad_to_deg(2 * atan(maxf(h, w * v.y / v.x) / 2 / dist))
