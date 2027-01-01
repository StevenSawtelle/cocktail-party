extends Node3D
## Makes the picture for every mini game, out of the game's own characters and paper. Run: godot tests/icons.tscn -- [ids]
## They are saved in art/icons and used on the game list and on the postcard's stamp.
var v: SubViewport
var g: Node3D

func _ready() -> void:
	for k in 3: await get_tree().process_frame
	if is_instance_valid(G.screen): G.screen.queue_free()
	await get_tree().process_frame
	AudioServer.set_bus_mute(0, true)
	Garnish.shade = false
	Kit.thick = 3.4
	var ids := OS.get_cmdline_user_args()
	var made := []
	if "faces" in ids:
		await _faces()
		get_tree().quit()
		return
	for q in Mini.LIST:
		if ids and q.id not in ids: continue
		var w := SubViewport.new()
		w.size = Vector2i(400, 400)
		w.own_world_3d = true
		w.transparent_bg = true
		w.msaa_3d = Viewport.MSAA_8X
		w.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		add_child(w)
		var c := Camera3D.new()
		c.projection = Camera3D.PROJECTION_ORTHOGONAL
		c.size = 4.4
		w.add_child(c)
		c.position.z = 30
		c.make_current()
		g = Kit.grp(w)
		call("_" + q.id)
		made.append([q.id, w])
	await get_tree().create_timer(.75).timeout
	RenderingServer.force_draw()
	for q in made: q[1].get_texture().get_image().save_png("res://art/icons/%s.png" % q[0])
	print("icons made: ", made.size())
	get_tree().quit()

## Everybody's face on its own, for small places: art/faces, in the order of the cast.
func _faces() -> void:
	DirAccess.make_dir_recursive_absolute("res://art/faces")
	# the outlines only know six cameras at once
	for k in 3: await _some(range(k * 4, k * 4 + 4))
	print("faces made")

func _some(who_: Array) -> void:
	var l := []
	for i in who_:
		var w := SubViewport.new()
		w.size = Vector2i(320, 320)
		w.own_world_3d = true
		w.transparent_bg = true
		w.msaa_3d = Viewport.MSAA_8X
		w.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		add_child(w)
		var c := Camera3D.new()
		c.projection = Camera3D.PROJECTION_ORTHOGONAL
		c.size = 3.4
		w.add_child(c)
		c.position.z = 30
		c.make_current()
		Kit.thick = 2.4
		var o := Garnish.make(w, i, Vector3.ZERO, 1.0)
		o.face = 0.0
		o.mood = "idle"
		o.L.visible = false
		for a in o.arms: a.visible = false
		# the same moment for everybody: eyes open, standing straight
		o.set_process(false)
		o.t = 1.0 - i * 1.3 + 3.7 * 5
		o.beat = 0.0
		o._process(0.0)
		o.position = Vector3(-.1 if i != 1 else -.45, -o.by - (.16 if i != 1 else .5), 0)
		l.append(w)
	await get_tree().create_timer(.75).timeout
	RenderingServer.force_draw()
	for k in l.size():
		# cut close, and square, so every face is as big as the next
		var p: Image = l[k].get_texture().get_image()
		var r := p.get_used_rect()
		var n := maxi(r.size.x, r.size.y)
		var q := Image.create(n, n, false, p.get_format())
		q.blit_rect(p, r, Vector2i((n - r.size.x) / 2, n - r.size.y))
		q.resize(256, 256, Image.INTERPOLATE_LANCZOS)
		q.save_png("res://art/faces/%d.png" % who_[k])
	for w in l: w.free()

# ---------- paper ----------
## A piece of inked paper: outline, shadow colour, and the main colour printed a little up and to the left.
func cut(p: PackedVector2Array, a, b = null, x := 0.0, y := 0.0, z := 0.0, rz := 0.0, s := 1.0, par: Node = null) -> Node3D:
	var n := Kit.grp(par if par else g, x, y, z)
	n.rotation.z = rz
	n.scale = Vector3(s, s, 1)
	for q in Geometry2D.offset_polygon(p, .085 / s, Geometry2D.JOIN_ROUND): Kit.paper(n, q, Kit.INK)
	Kit.paper(n, p, b if b else a, Vector3(0, 0, .02))
	if b:
		var up := PackedVector2Array()
		var d := Vector2(-.09, .07).rotated(-rz) / s
		for q in p: up.append(q + d)
		for q in Geometry2D.intersect_polygons(up, p): if q.size() > 2: Kit.paper(n, q, a, Vector3(0, 0, .04))
	return n
func mark(n: Node, p: PackedVector2Array, c, x := 0.0, y := 0.0, z := .06, rz := 0.0) -> void: Kit.paper(n, p, c, Vector3(x, y, z), {rz = rz})
func who(i: int, x: float, y: float, s := .8, mood := "happy", z := 0.0) -> Garnish:
	Kit.thick = 1.5
	var o := Garnish.make(g, i, Vector3(x, y, z), s)
	Kit.thick = 3.4
	o.mood = mood
	# eyes open: nobody blinks while the picture is taken
	o.t = 1.0 - i * 1.3 + 3.7 * ceilf(i * 1.3 / 3.7)
	return o
func poly(a: Array) -> PackedVector2Array: return Kit.poly(a)
func box(w: float, h: float, r := .05) -> PackedVector2Array: return Kit.rrect(w, h, r)
func burst(x: float, y: float, s: float, c := "f03a22", z := -1.0, n := 9) -> void: cut(Lounge._burst(n, 1.0, .62), c, null, x, y, z, .2, s)
func lines(x: float, y: float, w: Array, gap := .3, c := "fff0d0", z := 0.0) -> void:
	for i in w.size(): cut(box(w[i], .11, .05), c, null, x + w[i] / 2, y - i * gap, z)

func martini(x: float, y: float, s := 1.0, c := "ff5a2b", z := 0.0, tilt := 0.0) -> void:
	var n := cut(poly([[-1.05, .95], [1.05, .95], [.12, -.1], [.12, -.95], [.6, -1.05], [.6, -1.2], [-.6, -1.2], [-.6, -1.05], [-.12, -.95], [-.12, -.1]]), "e9fbf8", "a9dcdc", x, y, z, tilt, s)
	mark(n, poly([[-.8, .72], [.8, .72], [.07, -.08], [-.07, -.08]]), c)
	mark(n, poly([[-.62, .62], [-.42, .62], [-.08, .22], [-.14, .14]]), "ffd9b0", 0, 0, .08)
func shot(x: float, y: float, s := 1.0, c := "ffb81c", z := 0.0, tilt := 0.0) -> Node3D:
	var n := cut(poly([[-.5, -.6], [.5, -.6], [.68, .62], [-.68, .62]]), "e9fbf8", "a9dcdc", x, y, z, tilt, s)
	mark(n, poly([[-.42, -.34], [.42, -.34], [.55, .38], [-.55, .38]]), c)
	mark(n, poly([[-.3, -.2], [-.18, -.2], [-.24, .26], [-.38, .26]]), Color(1, 1, 1, .55), 0, 0, .08)
	return n
func party(x: float, y: float, s := 1.0, c := "f03a22", z := 0.0, tilt := 0.0) -> Node3D:
	var n := cut(poly([[-.44, -.7], [.44, -.7], [.62, .66], [-.62, .66]]), c, Kit.col(c).darkened(.42), x, y, z, tilt, s)
	mark(n, box(1.14, .035, .01), Kit.col(c).darkened(.42), 0, .1)
	mark(n, box(1.02, .035, .01), Kit.col(c).darkened(.42), 0, -.28)
	cut(box(1.42, .22, .1), "fff0d0", null, 0, .68, .07, 0, 1, n)
	return n
func mug(x: float, y: float, s := 1.0, z := 0.0, tilt := 0.0) -> void:
	cut(Kit.arc(.44, .2, -PI / 2, PI / 2), "e9fbf8", null, x + .58 * s, y - .05 * s, z - .1, tilt, s)
	var n := cut(box(1.24, 1.5, .1), "ffb81c", "ee8a0c", x, y, z, tilt, s)
	for i in 2: mark(n, box(.12, .9, .05), "ffd968", -.28 + i * .4, -.12)
	cut(Kit.bez(-.76, .62, [[-.95, 1.0, -.6, 1.2, -.4, 1.04], [-.2, 1.34, .2, 1.3, .3, 1.04], [.6, 1.2, .95, .96, .76, .62], [.6, .42, .4, .5, .3, .62], [.1, .4, -.1, .36, -.2, .58], [-.4, .44, -.6, .42, -.76, .62]]), "fff0d0", null, 0, 0, .1, 0, 1, n)
func bottle(x: float, y: float, s := 1.0, c := "2f9a4a", z := 0.0, tilt := 0.0, cork := true) -> Node3D:
	var n := cut(Kit.bez(-.5, -1.2, [[.5, -1.2], [.5, .2], [.48, .62, .2, .62, .2, 1.0], [.2, 1.5], [-.2, 1.5], [-.2, 1.0], [-.2, .62, -.48, .62, -.5, .2]]), c, Kit.col(c).darkened(.4), x, y, z, tilt, s)
	mark(n, poly([[-.5, -.75], [.5, -.75], [.5, .02], [-.5, .02]]), "fff0d0")
	mark(n, Kit.star(5, .26, .11), "f03a22", 0, -.37, .08, PI / 2)
	mark(n, poly([[-.2, 1.02], [.2, 1.02], [.2, 1.5], [-.2, 1.5]]), "ffb81c")
	if cork: cut(poly([[-.15, 0], [.15, 0], [.2, .3], [-.2, .3]]), "e2a35c", "a8683a", 0, 1.52, -.01, 0, 1, n)
	return n
func ledge(x: float, y: float, w: float, a := "c4561e", b := "8a3412") -> void: cut(box(w, .34, .05), a, b, x, y)
func crown(x: float, y: float, s := 1.0, z := 0.0, tilt := 0.0) -> void:
	var n := cut(poly([[-.75, -.4], [.75, -.4], [.95, .5], [.42, .12], [0, .75], [-.42, .12], [-.95, .5]]), "ffc53d", "ee8a0c", x, y, z, tilt, s)
	for q in [[-.4, "f03a22"], [0, "0fa39a"], [.4, "f03a22"]]: mark(n, Kit.ell(.12, .12, 16), q[1], q[0], -.18)
func ball(x: float, y: float, r := .3, z := 0.0) -> void: cut(Kit.ell(r, r, 28), "fffaf0", "d9c6b0", x, y, z)
## A curved arrow, going round from one angle to another.
func turn(x: float, y: float, r: float, a: float, b: float, c := "fff0d0", z := 0.0) -> void:
	cut(Kit.arc(r, .15, minf(a, b), maxf(a, b)), c, null, x, y, z)
	var e := Vector2.from_angle(b)
	var way := e.orthogonal() * signf(b - a)
	var p := e * (r + .02)
	cut(PackedVector2Array([p - e * .3, p + e * .3, p + way * .42]), c, null, x, y, z + .01)

# ---------- the games ----------
func _conga() -> void:
	who(2, 1.05, -1.3, .74, "happy", -4)
	who(4, .0, -1.55, .78, "happy", 0)
	who(1, -1.1, -1.75, .86, "happy", 4)
func _badbatch() -> void:
	# water, or tequila? A lime on the rim either way
	var l := cut(Kit.ell(.62, .62, 36), "3f9a2e", "2c7020", .85, 1.05, -3)
	Kit.paper(l, Kit.ell(.5, .5, 32), "d9f0a0", Vector3(0, 0, .12))
	for i in 7: Kit.paper(l, Kit.poly([Vector2.from_angle(i * TAU / 7 + .1) * .09, Vector2.from_angle(i * TAU / 7 + .16) * .42, Vector2.from_angle(i * TAU / 7 + .74) * .42]), "8fd043", Vector3(0, 0, .14))
	var n := shot(0, -.35, 2.0, "58bfe6")
	Kit.text3(n, "?", .8, "fff0d0", Vector3(-.02, .02, .3), 40)

func _barfight() -> void:
	burst(.1, .35, 1.75, "ffd84a", -3)
	bottle(-.55, .1, .92, "2f9a4a", 1, -.75, false)
	bottle(.65, .1, .92, "a3261f", 2, .75, false)
func _barfight2() -> void:
	burst(0, .1, 1.95, "ffd84a", -6, 11)
	# a fighter breathing fire, with a cherry bomb on its way
	for q in [[1.0, "f03a22", 0.0], [.68, "ff8a1f", .1], [.38, "ffd35c", .2]]:
		var p := poly([[0, -.12], [.7, -.62], [1.15, -.42], [1.6, -.55], [1.75, -.1], [2.15, .1], [1.7, .25], [1.85, .7], [1.2, .55], [.75, .75], [0, .14]])
		for k in p.size(): p[k] *= q[0]
		if q[0] == 1.0: cut(p, q[1], null, -.45, .15, -2)
		else: mark(g, p, q[1], -.4, .15, -2 + q[2] + .1)
	who(11, -1.0, -1.65, .98, "idle", 2)
	var b := cut(Kit.ell(.42, .42, 30), "e2203f", "8f1030", 1.0, -1.15, 1)
	mark(b, Kit.ell(.1, .07, 14), "ffd0d8", -.16, .17, .08)
	Kit.stick(b, Vector2(.04, .4), Vector2(.26, .74), .06, .05, Kit.INK, .02)
	cut(Sets.spark(.24, .09, 6), "ffd35c", null, .28, .82, .1, 0, 1, b)
func _stumble() -> void:
	# a door with the light on, under a star, and somebody leaning a good deal
	cut(box(2.3, 3.5, .1), "7a3590", "56246c", .95, -.1, -3)
	cut(box(1.7, 3.0, .06), "ffd84a", "ffb81c", .95, -.25, -2)
	mark(g, Kit.star(5, .55, .24), "f03a22", .95, .45, -1, PI / 2)
	cut(poly([[-1.6, 0], [1.6, 0], [1.85, -.42], [-1.85, -.42]]), "f03a22", "8f1030", .1, -1.5, 1)
	var w := who(9, -.75, -1.5, .85, "idle", 3)
	w.rotation.z = .3
	for k in 3: mark(g, Kit.ell(.13 - k * .02, .13 - k * .02, 16), "fff0d0", -1.2 + k * .34, 1.3 + k * .22, 5)
func _bullseye() -> void:
	var n := cut(Kit.ell(1.62, 1.62, 56), "2a1024", null, -.1, -.1)
	for r in [[1.08, 1.5, "f03a22", "fff0d0", .1], [.62, 1.0, "fff0d0", "0fa39a", .12]]:
		for i in 12:
			var p := PackedVector2Array()
			for k in 5: p.append(Vector2.from_angle((i + k / 4.0) * TAU / 12 + .13) * r[1])
			for k in 5: p.append(Vector2.from_angle((i + 1 - k / 4.0) * TAU / 12 + .13) * r[0])
			mark(n, p, r[2] if i % 2 else r[3], 0, 0, r[4])
	mark(n, Kit.ell(.52, .52, 30), "f03a22", 0, 0, .14)
	mark(n, Kit.ell(.24, .24, 30), "ffd84a", 0, 0, .16)
	var q := Kit.grp(g, .02, .02, 6)
	q.rotation.z = -.7
	cut(poly([[-.05, 0], [.05, 0], [.08, .5], [-.08, .5]]), "fff0d0", null, 0, 0, 0, 0, 1, q)
	cut(poly([[-.14, 0], [.14, 0], [.14, .75], [-.14, .75]]), "ffb81c", "c8741c", 0, .45, .1, 0, 1, q)
	cut(poly([[-.08, 0], [.08, 0], [.46, .38], [.46, .95], [0, .7], [-.46, .95], [-.46, .38]]), "4a8bf0", null, 0, 1.12, .2, 0, 1, q)
func _poolsharks() -> void:
	# somebody in a rubber ring, a cue on its way and the eight ball looking worried
	cut(Kit.ell(1.95, .72, 50), "18a8a2", "0f8f89", 0, -1.2, -3)
	who(0, -.55, -1.35, 1.0, "idle", 0)
	cut(Kit.ell(1.0, .36, 40), "f03a22", "8f1030", -.55, -.95, 2)
	for x in [-.6, 0.0, .6]: mark(g, Kit.ell(.14, .3, 20), "fff0d0", -.55 + x, -.95, 3)
	var b := cut(Kit.ell(.62, .62, 36), "3a2440", "2a1024", 1.15, -.55, 1)
	mark(b, Kit.ell(.3, .3, 26), "fff0d0", 0, .06, .08)
	mark(b, Kit.ell(.1, .1, 18), Kit.INK, 0, .15, .1)
	mark(b, Kit.ell(.13, .12, 18), Kit.INK, 0, -.04, .1)
	mark(b, Kit.ell(.045, .045, 14), "fff0d0", 0, .15, .12)
	mark(b, Kit.ell(.06, .055, 14), "fff0d0", 0, -.04, .12)
	cut(poly([[-2.0, -.13], [0, -.06], [0, .06], [-2.0, .13]]), "ffc53d", "c8741c", 2.0, 1.75, 4, .75)
func _tower() -> void:
	shot(.12, -1.4, .92, "ff5a2b", 0, 0)
	shot(-.16, -.32, .86, "6fe6dc", 1, .09)
	shot(.2, .72, .8, "ff8fb4", 2, -.14)
	turn(.1, .5, 1.3, 2.2, 2.85)
	turn(.1, .5, 1.3, .95, .3)
func _lastcall() -> void:
	martini(.55, -.35, 1.1, "ff5a2b")
	var n := cut(Kit.ell(1.05, 1.05, 44), "fff0d0", "e0b98a", -.65, .7, 2)
	for i in 12: mark(n, box(.07, .2 if i % 3 == 0 else .1, .02), Kit.INK, cos(i * PI / 6) * .84, sin(i * PI / 6) * .84, .07, i * PI / 6 - PI / 2)
	Kit.stick(n, Vector2.ZERO, Vector2(0, .66), .06, .05, Kit.INK, .09)
	Kit.stick(n, Vector2.ZERO, Vector2(-.34, .3), .07, .06, "f03a22", .1)
	mark(n, Kit.ell(.1, .1, 16), Kit.INK, 0, 0, .12)
func _usual() -> void:
	cut(Kit.bez(-1.75, .3, [[-1.75, 1.5, -1, 1.75, 0, 1.75], [1.1, 1.75, 1.8, 1.4, 1.8, .35], [1.8, -.6, 1.1, -.95, .1, -.95], [-.1, -.95], [-.9, -1.75], [-.75, -.85], [-1.4, -.65, -1.75, -.3, -1.75, .3]]), "fff0d0", "e0b98a")
	martini(.02, .48, .8, "7fd13b", 1)
	cut(Kit.ell(.2, .17, 20), "7fae2b", "4a7a1e", .22, .92, 2)
func _pour() -> void:
	martini(-.3, -.6, 1.15, "ffb81c")
	cut(box(.2, 1.5, .06), "ffb81c", null, -.3, .75, -.5)
	bottle(.72, 1.15, .82, "a3261f", 1, 1.95, false)
func _topshelf() -> void:
	ledge(-.75, -1.5, 2.2)
	ledge(.95, -.1, 1.9)
	ledge(-.9, 1.05, 1.8)
	var o := who(0, .15, -.95, .62, "idle", 3)
	o.air = true
	turn(1.05, .6, .72, -.3, 1.5)
func _barcrawl() -> void:
	# a banana peel
	var n := cut(Kit.bez(-.12, .95, [[.14, .95], [.2, .2, .9, -.1, 1.55, -.2], [1.75, -.45], [1.2, -.75, .75, -.45, .42, -.4], [.6, -.85, .7, -1.05, .55, -1.3], [.2, -1.35], [.15, -.9, .05, -.7, -.1, -.45], [-.5, -.5, -.9, -.8, -1.45, -.8], [-1.65, -.5], [-1.0, -.15, -.35, .1, -.12, .95]]), "ffd23d", "e29a12", 0, -.35, 0, 0, 1.05)
	mark(n, box(.3, .22, .04), "6b3a12", .01, .88, .08)
	mark(n, Kit.bez(.0, .55, [[.04, .1, .5, -.05, 1.1, -.25], [.5, -.18, .0, -.0, 0, .55]]), "e29a12", 0, 0, .08)
	mark(n, Kit.bez(.0, .5, [[-.1, .0, -.5, -.3, -1.1, -.5], [-.5, -.42, -.1, -.2, 0, .5]]), "e29a12", 0, 0, .08)
	for q in [[-1.2, .75, .5], [-.8, 1.3, .2], [.95, .85, -.6], [.7, 1.4, -.3]]: cut(box(.12, .42, .05), "fff0d0", null, q[0], q[1], 0, q[2])
func _kegking() -> void:
	var n := cut(Kit.bez(-1.0, -1.1, [[1.0, -1.1], [1.35, -.5, 1.35, .3, 1.0, .9], [-1.0, .9], [-1.35, .3, -1.35, -.5, -1.0, -1.1]]), "c4561e", "8a3412", 0, -.65)
	for x in [-.42, .42]: mark(n, box(.05, 1.9, .02), "8a3412", x, -.1)
	for y in [-.75, .55]: mark(n, box(2.2, .22, .04), "ffb81c", 0, y, .08)
	mark(n, Kit.star(5, .42, .18), "fff0d0", 0, -.1, .1, PI / 2)
	crown(0, 1.05, 1.15, 2)
func _barslide() -> void:
	ledge(0, -1.5, 4.0)
	mug(.55, -.42, 1.08, 1, .14)
	lines(-1.85, .15, [1.0, .7, .9], .42)
func _tabdodgers() -> void:
	var p := [[-1.0, 1.8], [1.0, 1.8], [1.0, -1.6]]
	for i in 8: p.append([1.0 - (i + 1) * .25, -1.6 - (.28 if i % 2 == 0 else 0.0)])
	var n := cut(poly(p), "fffaf0", "e0c9a8", 0, 0, 0, .1, .98)
	for i in 4:
		mark(n, box([.9, .7, 1.0, .8][i], .13, .03), Kit.INK, -.72 + [.9, .7, 1.0, .8][i] / 2, 1.32 - i * .42, .08)
		mark(n, box(.24, .13, .03), "ff8a1f", .66, 1.32 - i * .42, .08)
	mark(n, box(1.5, .06, .01), Kit.INK, 0, -.38, .08)
	var t := cut(box(1.5, .62, .08), "f03a22", null, 0, -.88, .1, 0, 1, n)
	mark(t, Kit.poly([[-.5, 0], [0, .16], [.5, 0], [0, -.16]]), "fff0d0", 0, 0)
func _bouncer() -> void:
	var o := who(3, 0, -1.25, 1.28, "idle", -3)
	o.face = 0.0
	for d in [-1, 1]:
		cut(box(.22, 2.0, .06), "ffc53d", "ee8a0c", d * 1.6, -.95, 1)
		cut(Kit.ell(.24, .24, 22), "ffc53d", "ee8a0c", d * 1.6, .15, 2)
		cut(box(.8, .2, .08), "ffc53d", "ee8a0c", d * 1.6, -1.9, 2)
	cut(Kit.bez(-1.5, -.1, [[-.9, -1.1, .9, -1.1, 1.5, -.1], [1.5, -.45], [.9, -1.5, -.9, -1.5, -1.5, -.45]]), "c9234a", "8f1030", 0, -.1, 1.5)
func _laststool() -> void:
	for d in [-1, 1]: cut(poly([[-.1, 0], [.1, 0], [d * .55 + .1, -1.9], [d * .55 - .1, -1.9]]), "ffc53d", "ee8a0c", d * .3, .05, -1)
	cut(box(1.7, .17, .05), "ffc53d", "ee8a0c", 0, -1.05, -.5)
	cut(Kit.bez(-1.15, -.2, [[1.15, -.2], [1.35, .4, .7, .42, 0, .42], [-.7, .42, -1.35, .4, -1.15, -.2]]), "f03a22", "8f1030", 0, .2)
	for q in [[-1.05, 1.35, .8], [1.05, 1.5, .8]]:
		var m := Kit.grp(g, q[0], q[1])
		cut(Kit.bez(-.06, -.55, [[.08, -.55], [.08, .35], [.4, .3, .55, .05, .5, -.25], [.8, .2, .4, .7, .08, .9], [-.06, .9]]), "fff0d0", null, 0, 0, 0, 0, q[2] * .8, m)
		cut(Kit.ell(.32, .24, 22), "fff0d0", null, -.2, -.44, .1, .4, q[2] * .8, m)
func _shakeit() -> void:
	burst(0, .1, 2.0, "ff8a1f", -2, 11)
	var n := Kit.grp(g, 0, -.1, 0)
	n.rotation.z = -.3
	cut(poly([[-.6, -1.35], [.6, -1.35], [.85, .2], [-.85, .2]]), "ffc53d", "ee8a0c", 0, 0, 0, 0, 1, n)
	cut(Kit.bez(-.82, .2, [[.82, .2], [.75, .7, .42, .75, .36, 1.0], [-.36, 1.0], [-.42, .75, -.75, .7, -.82, .2]]), "fffaf0", "d9c6b0", 0, 0, .1, 0, 1, n)
	cut(poly([[-.3, 1.02], [.3, 1.02], [.24, 1.5], [-.24, 1.5]]), "ffc53d", "ee8a0c", 0, 0, .1, 0, 1, n)
	Kit.paper(n, Kit.star(5, .42, .18), "f03a22", Vector3(0, -.55, .2), {rz = PI / 2})
func _traychic() -> void:
	cut(Kit.ell(1.95, .55, 48), "ffc53d", "ee8a0c", 0, -1.05, 0, -.2)
	Kit.paper(g, Kit.ell(1.5, .34, 40), "ffdd6b", Vector3(0, -1.02, .3), {rz = -.2})
	var o := who(11, -.15, -.95, .84, "idle", 4)
	o.air = true
	o.rotation.z = -.28
	martini(1.15, -.35, .6, "ff8fb4", 3, -.5)
func _maze() -> void:
	for q in [[-1.35, .55], [1.35, .55], [-1.35, -.95], [1.35, -.95]]:
		var n := cut(box(1.25, 1.35, .3), "4fae3d", "24682f", q[0], q[1], -1)
		for k in [[-.25, .25], [.2, .05], [-.1, -.3]]: mark(n, Kit.arc(.14, .06, .3, 2.8), "24682f", k[0], k[1], .07)
	var n := Kit.grp(g, 0, -.2, 1)
	cut(poly([[-.6, -1.35], [.6, -1.35], [.85, .2], [-.85, .2]]), "ffc53d", "ee8a0c", 0, 0, 0, 0, 1, n)
	cut(Kit.bez(-.82, .2, [[.82, .2], [.75, .7, .42, .75, .36, 1.0], [-.36, 1.0], [-.42, .75, -.75, .7, -.82, .2]]), "ffe08a", "ee8a0c", 0, 0, .1, 0, 1, n)
	cut(poly([[-.3, 1.02], [.3, 1.02], [.24, 1.5], [-.24, 1.5]]), "ffc53d", "ee8a0c", 0, 0, .1, 0, 1, n)
	Kit.paper(n, Kit.star(5, .42, .18), "fffaf0", Vector3(0, -.55, .2), {rz = PI / 2})
func _corkpop() -> void:
	burst(.45, .5, .95, "fffaf0", -1, 9)
	bottle(-.5, -.65, 1.12, "2f9a4a", 0, -.6, false)
	cut(poly([[-.26, -.42], [.26, -.42], [.3, .1], [.44, .16], [.44, .5], [-.44, .5], [-.44, .16], [-.3, .1]]), "e2a35c", "a8683a", 1.2, 1.3, 1, -.6, .56)
func _bus() -> void:
	var n := cut(Kit.rrect(3.0, 2.9, .35), "ff6a13", "c43a10", 0, .15)
	var w := cut(Kit.rrect(2.45, 1.1, .16), "a9e6e4", "5fb4bc", 0, .4, .1, 0, 1, n)
	mark(w, poly([[-.9, -.5], [-.5, -.5], [-.1, .5], [-.5, .5]]), "e9fbf8")
	mark(w, box(.09, 1.1, .01), Kit.INK, 0, 0, .08)
	cut(Kit.rrect(1.7, .36, .1), "fff0d0", null, 0, 1.17, .1, 0, 1, n)
	for i in 4: mark(n, box(.2, .15, .02), "f03a22" if i % 2 == 0 else Kit.INK, -.54 + i * .36, 1.17, .25)
	mark(n, box(2.9, .16, .03), "fff0d0", 0, -.42, .08)
	for d in [-1, 1]:
		cut(Kit.ell(.27, .27, 24), "ffe27a", null, d * .98, -.88, .1, 0, 1, n)
		cut(box(.62, .6, .12), "3a3350", null, d * .95, -1.5, -.1, 0, 1, n)
	for i in 3: mark(n, box(.9, .09, .03), "8a2408", 0, -.74 - i * .2, .08)
func _rocks() -> void:
	for q in [[-.95, -1.25, .06], [.75, -1.4, -.08]]:
		var n := cut(box(1.65, 1.35, .12), "b9f1fb", "5fb4dc", q[0], q[1], 0, q[2])
		mark(n, poly([[-.62, .5], [.1, .5], [-.62, -.15]]), "ffffff", 0, 0, .08)
	var o := who(3, -.3, -.55, .95, "idle", 3)
	o.air = true
	for q in [[1.35, .1, .17], [1.55, -.35, .11]]: cut(Kit.bez(0, 1.7, [[.6, .6, 1, .2, 1, -.2], [1, -1.2, -1, -1.2, -1, -.2], [-1, .2, -.6, .6, 0, 1.7]]), "b9f1fb", "5fb4dc", q[0], q[1], 1, 0, q[2])
func _flipcup() -> void:
	cut(box(1.75, .36, .06), "0fa39a", "0b5a58", -.85, -1.45)
	cut(box(1.75, .36, .06), "ff6a13", "c43a10", .85, 1.4)
	for q in [[-.85, -1.45], [.85, 1.4]]: for i in 3: mark(g, box(.2, .16, .02), "fff0d0", q[0] + (i - 1) * .5, q[1], .3)
	who(6, -.85, -1.25, .66, "happy", 2)
	who(2, .85, 1.2, .66, "happy", 2).rotation.z = PI
	cut(poly([[-.17, -.8], [.17, -.8], [.17, .15], [.5, .15], [0, .8], [-.5, .15], [-.17, .15]]), "fff0d0", "e0b98a", -.95, 1.0, 0, 0, .75)
	cut(poly([[-.17, -.8], [.17, -.8], [.17, .15], [.5, .15], [0, .8], [-.5, .15], [-.17, .15]]), "fff0d0", "e0b98a", 1.0, -1.05, 0, PI, .75)
func _flipcup2() -> void:
	ledge(0, -1.75, 3.6)
	party(-.45, -.2, 1.35, "f03a22", 1, .85)
	turn(-.2, -.1, 1.65, .15, 1.35)
	turn(-.2, -.1, 1.65, PI + .1, PI + .75)
func _kingscup() -> void:
	var n := cut(Kit.rrect(1.5, 2.1, .16), "fffaf0", "e0c9a8", -1.0, .55, -2, .3)
	mark(n, Kit.star(4, .4, .2), "f03a22", 0, .1, .08)
	n = cut(Kit.rrect(1.5, 2.1, .16), "f03a22", "8f1030", 1.0, .55, -1, -.3)
	mark(n, Lounge._burst(8, .5, .25), "ffb81c", 0, .1, .08)
	for d in [-1, 1]: cut(Kit.arc(.5, .2, -PI / 2, PI / 2), "ffc53d", "ee8a0c", d * .85, .2, 0, 0.0 if d > 0 else PI)
	var q := cut(Kit.bez(-1.0, .85, [[1.0, .85], [1.0, -.1, .6, -.5, .2, -.62], [.2, -1.05], [.7, -1.2], [.7, -1.5], [-.7, -1.5], [-.7, -1.2], [-.2, -1.05], [-.2, -.62], [-.6, -.5, -1.0, -.1, -1.0, .85]]), "ffc53d", "ee8a0c", 0, -.1, 1)
	mark(q, Kit.ell(.82, .12, 30), "a3261f", 0, .7, .08)
func _rackem() -> void:
	party(-.8, .0, .92, "f03a22", 0)
	party(.8, .0, .92, "f03a22", 0)
	party(0, -.95, 1.15, "f03a22", 2)
	ball(.0, 1.45, .32, 2)
	for q in [[-.6, 1.5, .12], [-1.0, 1.3, .1], [-1.35, 1.0, .08]]: cut(Kit.ell(q[2], q[2], 14), "fff0d0", null, q[0], q[1])
func _ragecage() -> void:
	party(-.3, -1.05, 1.15, "f03a22", 0)
	party(-.3, -.52, 1.15, "0fa39a", -.5)
	party(-.3, .01, 1.15, "ff8a1f", -1)
	ball(1.0, 1.25, .34, 2)
	turn(1.05, -.3, .95, -.5, .85)
func _pubgolf() -> void:
	cut(Kit.ell(1.9, .72, 48), "56b848", "2b7d3a", 0, -1.15)
	Kit.paper(g, Kit.ell(.46, .17, 28), Kit.INK, Vector3(.45, -1.05, .2))
	cut(box(.13, 2.75, .04), "fff0d0", null, .45, .3, 1)
	cut(poly([[0, .55], [-1.35, .1], [0, -.35]]), "f03a22", "8f1030", .4, 1.15, 2)
	ball(-.85, -1.05, .34, 2)
func _rings() -> void:
	var p := PackedVector2Array()
	for i in 48:
		var a := i * TAU / 48
		p.append(Vector2.from_angle(a) * (1.85 + .16 * sin(a * 6)) * Vector2(1, .5))
	cut(p, "ffb81c", "ee8a0c", 0, -1.0)
	Kit.paper(g, Kit.ell(1.15, .5, 40), "ffd968", Vector3(-.1, -.95, .2))
	mug(-.1, .35, 1.0, 2, -.3)
	for q in [[1.15, .55, .2, -.7], [1.4, -.05, .15, -.5], [-1.3, .1, .14, .4]]: cut(Kit.bez(0, 1.7, [[.6, .6, 1, .2, 1, -.2], [1, -1.2, -1, -1.2, -1, -.2], [-1, .2, -.6, .6, 0, 1.7]]), "ffb81c", "ee8a0c", q[0], q[1], 3, q[3], q[2])
func _walkline() -> void:
	# a dark road with one lit way across it
	cut(Kit.rrect(3.5, 3.5, .2), "4a3a86", "2c2350")
	for i in 5: for j in 5:
		var on_ := [i, j] in [[1, 0], [1, 1], [2, 1], [3, 1], [3, 2], [3, 3], [2, 3], [2, 4]]
		mark(g, box(.56, .56, .06), "ffc53d" if on_ else "6a55b0", (i - 2) * .65, (j - 2) * .65, .1)
	who(9, -.62, -1.55, .56, "idle", 4).air = true
func _walkline2() -> void:
	_walkline()
	# the same road, with a 2 on it
	var n := cut(Kit.ell(.6, .6, 36), "f03a22", "a3261f", 1.2, 1.2, 8)
	Kit.text3(n, "2", 1.0, "fff0d0", Vector3(-.02, 0, .2))

func _threeleg() -> void:
	who(5, -.72, -1.65, .92, "happy", 0)
	who(8, .82, -1.65, .92, "happy", -2)
	cut(Kit.rrect(.85, .3, .12), "fff0d0", "e0b98a", .02, -1.12, 5)
	for x in [-.18, .02, .22]: mark(g, box(.05, .3, .01), "b8452a", x, -1.12, 5.2, -.25)

func _fakeid() -> void:
	var n := cut(Kit.rrect(3.5, 2.4, .22), "fff0d0", "e0b98a", .1, .1, 0, -.1)
	mark(n, box(3.3, .55, .1), "ffb81c", 0, .82, .08)
	mark(n, box(1.35, 1.45, .1), "0fa39a", -.88, -.3, .08)
	for i in 3: mark(n, box([1.35, .95, 1.15][i], .2, .08), "2a1024", .72 - [0, .2, .1][i], .15 - i * .45, .08)
	var o := who(1, -.78, -.98, .5, "idle", 1)
	o.rotation.z = -.1
	var s := cut(Kit.ell(.72, .72, 30), "f03a22", "8f1030", 1.25, -1.15, 2)
	for a in [PI / 4, -PI / 4]: mark(s, box(.92, .22, .06), "fff0d0", 0, 0, .08, a)
func _chandelier() -> void:
	cut(Kit.ell(1.95, .75, 48), "3a1a5c", "24103f", 0, -.95)
	party(-1.05, -1.05, .82, "a7cc30", 1)
	party(1.05, -1.05, .82, "ff6a9a", 1)
	party(0, -1.2, 1.1, "ffc53d", 2)
	ball(.55, 1.3, .32, 3)
	turn(.0, .2, 1.1, .9, 2.4)
func _baseball() -> void:
	cut(poly([[0, -1.75], [1.75, 0], [0, 1.75], [-1.75, 0]]), "d67f40", "a85a28", 0, 0)
	cut(poly([[0, -.95], [.95, 0], [0, .95], [-.95, 0]]), "2f8a5c", null, 0, 0, .2)
	cut(Kit.bez(-.16, -1.7, [[.16, -1.7], [.18, 0, .42, .5, .42, 1.3], [.42, 1.9, -.42, 1.9, -.42, 1.3], [-.42, .5, -.18, 0, -.16, -1.7]]), "ffc53d", "d98a2c", -.35, 0, 2, .7)
	var b := cut(Kit.ell(.52, .52, 30), "fff0d0", "e0c9a8", 1.05, 1.0, 3)
	for d in [-1, 1]: mark(b, Kit.arc(.42, .07, -.8, .8), "f03a22", d * -.48, 0, .08, 0.0 if d > 0 else PI)
func _horserace() -> void:
	# one of the horses, close up
	for q in [[-.45, 1.25, .1], [-.05, 1.3, -.1]]: cut(Kit.bez(-.2, 0, [[-.26, .4, -.06, .62, .06, .72], [.24, .5, .28, .26, .2, 0]]), "d9552a", "8f2a14", q[0], q[1], -1, q[2])
	var h := cut(Kit.bez(-1.5, -1.8, [[-1.35, -.6, -1.2, .6, -.7, 1.2], [-.3, 1.7, .3, 1.6, .55, 1.1], [.9, .5, 1.75, .1, 1.75, -.35], [1.7, -.95, .9, -1.0, .45, -.65], [.2, -.5, .2, -1.1, .4, -1.8]]), "d9552a", "8f2a14", 0, 0)
	mark(h, Kit.bez(1.0, .5, [[1.45, .2, 1.68, -.05, 1.68, -.35], [1.62, -.85, 1.1, -.85, .8, -.68], [.72, -.3, .8, .15, 1.0, .5]]), "fff0d0", 0, 0, .1)
	mark(h, Kit.ell(.1, .13, 14), Kit.INK, 1.38, -.14, .12)
	cut(Kit.bez(-.3, 1.6, [[-1.2, 1.7, -1.3, 1.2, -1.35, .8], [-1.8, .6, -1.7, .1, -1.6, -.2], [-2.0, -.6, -1.8, -1.2, -1.75, -1.6], [-1.3, -1.4, -1.1, -.8, -1.05, -.3], [-.9, .3, -.6, .9, -.1, 1.1], [.2, 1.0, .3, .9, .35, .7], [.6, 1.3, .2, 1.65, -.3, 1.6]]), "7a1f12", null, 0, 0, 1)
	for q in [[.08, .42, .28], [.62, .36, .24]]:
		mark(g, Kit.ell(q[2] + .06, q[2] + .1, 24), Kit.INK, q[0], q[1], 2.5)
		mark(g, Kit.ell(q[2], q[2] + .04, 24), "fff8e8", q[0], q[1], 2.52)
		mark(g, Kit.ell(.11, .14, 16), Kit.INK, q[0] + .08, q[1], 2.54)
func _nailedit() -> void:
	g.scale = Vector3.ONE * .9
	# a keg on its end, the tap going in and the mallet above
	var s := cut(Kit.bez(-1.05, -1.9, [[1.05, -1.9], [1.5, -1.3, 1.5, -.7, 1.1, -.1], [-1.1, -.1], [-1.5, -.7, -1.5, -1.3, -1.05, -1.9]]), "a84a1c", "6a2414", -.2, 0)
	for y in [-1.55, -.5]: mark(s, box(2.62, .24, .04), "ffc53d", 0, y, .1)
	cut(Kit.ell(1.12, .28, 40), "e8a45c", null, -.2, -.1, .3)
	cut(box(.24, .8, .04), "d98a2c", null, -.2, .15, 1)
	cut(Kit.bez(-.4, .62, [[1.1, .62], [1.6, .62, 1.72, .4, 1.72, -.15], [1.32, -.15], [1.32, .1, 1.2, .2, 1.0, .2], [-.4, .2]]), "ffc53d", "d98a2c", 0, 0, 1.5)
	cut(box(.62, .22, .06), "ffd84a", null, -.2, .74, 2)
	var h := Kit.grp(g, -.2, 1.5, 3)
	h.rotation.z = .28
	cut(box(2.0, .3, .08), "a85a28", "6a2f1a", 1.0, .05, 0, 0, 1, h)
	var m := cut(box(1.0, 1.2, .16), "e8a45c", "b4622a", 0, 0, .1, 0, 1, h)
	for y in [-.38, .38]: mark(m, box(1.0, .16, .03), "f03a22", 0, y, .1)
func _medusa() -> void:
	g.scale = Vector3.ONE * .84
	for i in 7:
		var a := lerpf(-.1, PI + .1, i / 6.0)
		var n := cut(Kit.bez(-.2, 0, [[.2, 0], [.5, .4, -.2, .7, .2, 1.1], [.35, 1.35, 0, 1.5, -.15, 1.3], [-.55, .9, .05, .5, -.2, 0]]), ["2f9a4a", "0f8f7a", "7ab52a"][i % 3], null, cos(a) * .95, .2 + sin(a) * .75, -1 + i * .05, a - PI / 2)
		mark(n, Kit.ell(.07, .07, 12), "fff0d0", .02, 1.22, .1)
	var h := cut(Kit.bez(-1.15, .4, [[-1.1, 1.3, 1.1, 1.3, 1.15, .4], [1.1, -.8, .6, -1.4, 0, -1.45], [-.6, -1.4, -1.1, -.8, -1.15, .4]]), "9fdcb0", "5fa888", 0, -.2, 1)
	for d in [-1, 1]:
		mark(h, Kit.ell(.42, .28, 24), Kit.INK, d * .5, .1, .09)
		mark(h, Kit.ell(.36, .22, 24), "ffe45c", d * .5, .1, .1)
		mark(h, Kit.ell(.17, .19, 16), "ff6a13", d * .5, .1, .12)
		mark(h, Kit.ell(.05, .19, 12), Kit.INK, d * .5, .1, .13)
		mark(h, box(.74, .16, .04), Kit.INK, d * .5, .42, .14, d * .3)
	mark(h, Kit.ell(.36, .14, 20), "a8143a", 0, -.75, .1)
	for d in [-1, 1]: mark(h, poly([[-.06, 0], [.06, 0], [0, -.18]]), "fff0d0", d * .17, -.72, .12)
func _governor() -> void:
	cut(Kit.ell(1.75, 1.75, 48), "fff0d0", "e0b98a", 0, 0)
	cut(Kit.ell(1.4, 1.4, 48), "f03a22", "b3261f", 0, 0, .1)
	Kit.text3(g, "21", 1.75, "fff0d0", Vector3(-.05, .05, .4))
func _spoons() -> void:
	for q in [[-.75, .35, "c9d6de", "93a7b4", 0], [.75, -.35, "c9d6de", "93a7b4", 1], [0, 0, "ffc53d", "d98a2c", 2]]:
		var n := cut(Kit.bez(-.12, -1.8, [[.12, -1.8], [.1, .1], [.68, .3, .68, 1.7, 0, 1.75], [-.68, 1.7, -.68, .3, -.1, .1]]), q[2], q[3], q[1] * -2.2, 0, q[4], q[1])
		mark(n, Kit.ell(.3, .46, 24), q[3], 0, 1.05, .1)
func _pyramid() -> void:
	for r in 3: for i in 3 - r:
		var n := cut(Kit.rrect(1.0, 1.3, .12), "f03a22" if r < 2 else "fffaf0", "8f1030" if r < 2 else "e0c9a8", (i - (2 - r) / 2.0) * 1.2, -1.2 + r * 1.2, r * .4)
		if r < 2: mark(n, Lounge._burst(8, .36, .15), "ffb81c", 0, 0, .1)
		else: Kit.text3(n, "8", .85, "f03a22", Vector3(0, 0, .1))
func _mexico() -> void:
	cut(Kit.ell(1.9, .62, 48), "ffc53d", "d98a2c", 0, .35)
	cut(Kit.bez(-.85, .3, [[-.7, 1.9, .7, 1.9, .85, .3], [.4, .1, -.4, .1, -.85, .3]]), "ffd84a", "ee9a1c", 0, .15, 1)
	cut(Kit.bez(-.86, .32, [[-.4, .1, .4, .1, .86, .32], [.83, .62], [.4, .4, -.4, .4, -.83, .62]]), "f03a22", null, 0, .15, 2)
	for q in [[-.62, 2, .15], [.62, 1, -.15]]:
		var n := cut(Kit.rrect(1.05, 1.05, .2), "fff0d0", "e0b98a", q[0], -1.15, 2, q[2])
		for p in Parlor.PIPS[q[1]]: mark(n, Kit.ell(.13, .13, 16), "f03a22", p[0] * .25, p[1] * .25, .1)

func _poolsharks2() -> void:
	_poolsharks()
	# the same, with a 2 on it
	var n := cut(Kit.ell(.6, .6, 36), "f03a22", "a3261f", -1.3, 1.2, 8)
	Kit.text3(n, "2", 1.0, "fff0d0", Vector3(-.02, 0, .2))
func _topshelf2() -> void:
	_topshelf()
	var n := cut(Kit.ell(.6, .6, 36), "f03a22", "a3261f", -1.3, 1.2, 8)
	Kit.text3(n, "2", 1.0, "fff0d0", Vector3(-.02, 0, .2))
func _bubbly() -> void:
	_champagne()
	# the tap over it, and a stream coming down into the top glass
	cut(Kit.rrect(.2, .9, .08), "ffb81c", null, 0, 1.75, 1.5)
	cut(Kit.bez(-.42, 2.5, [[.42, 2.5], [.42, 2.1], [.3, 1.95, .2, 1.9, .2, 1.75], [-.2, 1.75], [-.2, 1.9, -.3, 1.95, -.42, 2.1]]), "f03a22", "a3261f", 0, -.1, 4)
func _highnoon() -> void:
	# the bell, and a bottle from each side
	g.scale = Vector3.ONE * .92
	cut(box(1.5, .26, .08), "8a3b1c", "5a2414", 0, 1.62)
	cut(Kit.bez(-1.05, -.35, [[1.05, -.35], [.7, -.1, .72, .5, .6, .9], [.45, 1.4, -.45, 1.4, -.6, .9], [-.72, .5, -.7, -.1, -1.05, -.35]]), "ffb81c", "d98a2c", 0, .05, .3)
	mark(g, box(1.5, .13, .05), "d98a2c", 0, .0, .7)
	for d in [-1, 1]:
		var b := Kit.grp(g, d * .98, -1.0, 2)
		b.rotation.z = d * .62
		cut(Kit.bez(-.42, -1.05, [[.42, -1.05], [.42, .1], [.4, .5, .18, .5, .18, .9], [.18, 1.25], [-.18, 1.25], [-.18, .9], [-.18, .5, -.4, .5, -.42, .1]]), "a84a1c" if d < 0 else "0b7f7d", "6a2414" if d < 0 else "075454", 0, 0, 0, 0, 1, b)
		cut(box(.8, .62, .06), "fff0d0", "e0b98a", 0, -.42, .2, 0, 1, b)
		mark(b, Kit.star(5, .24, .1), "f03a22", 0, -.42, .4, PI / 2)
	cut(Kit.ell(.2, .2, 24), "f03a22", "a3261f", 0, -.42, 1.2)
func _lastolive() -> void:
	cut(poly([[-1.75, 1.05], [1.75, 1.05], [.12, -.75], [-.12, -.75]]), "e4f6f2", "a9dcd8")
	mark(g, poly([[-1.36, .7], [1.36, .7], [.06, -.68], [-.06, -.68]]), "ffb347", 0, 0, .1)
	cut(poly([[-.1, -.7], [.1, -.7], [.12, -1.6], [.8, -1.75], [-.8, -1.75], [-.12, -1.6]]), "e4f6f2")
	for d in [-1, 1]: cut(poly([[0, -.1], [.07, .2], [.07, 2.1], [-.07, 2.1], [-.07, .2]]), "f2c27a", null, d * .42, .2, 1 + d * .1, -d * .75)
	cut(Kit.ell(.52, .44, 32), "9ac42a", "5f8a1c", 0, .1, 2)
	mark(g, Kit.ell(.16, .16, 20), "f03a22", .16, .12, 2.2)
func _pourdecisions() -> void:
	g.scale = Vector3.ONE * .9
	cut(poly([[-.95, .5], [.95, .5], [.8, -1.75], [-.8, -1.75]]), "e4f6f2", "a9dcd8")
	mark(g, poly([[-.8, .5], [.8, .5], [.68, -1.6], [-.68, -1.6]]), "ff8a1f", 0, 0, .1)
	cut(Kit.bez(-.95, .46, [[-.7, .95, .7, .95, .95, .46]]), "ffd27a", null, 0, 0, .4)
	for q in [[-1.15, .1], [1.15, -.1], [1.3, -.75]]: cut(Kit.bez(0, .3, [[.26, -.02, .2, -.24, 0, -.24], [-.2, -.24, -.26, -.02, 0, .3]]), "ff8a1f", null, q[0], q[1], 1)
	var b := Kit.grp(g, .55, 1.45, 2)
	b.rotation.z = 1.95
	cut(Kit.bez(-.4, -1.2, [[.4, -1.2], [.4, -.2], [.4, .1, .15, .1, .15, .4], [.15, .7], [-.15, .7], [-.15, .4], [-.15, .1, -.4, .1, -.4, -.2]]), "0fa39a", "0b6f72", 0, 0, 0, 0, 1, b)
	mark(b, box(.6, .5, .05), "fff0d0", 0, -.65, .2)
func _blindbar() -> void:
	for i in 3:
		var n := cut(poly([[-.62, -.8], [.62, -.8], [.44, .75], [-.44, .75]]), "f03a22", "a3261f", [-1.15, 1.15, 0][i], [-.35, -.35, .55][i], i, [0, 0, .16][i])
		mark(n, box(1.24, .2, .08), "fff0d0", 0, -.74, .1)
	cut(poly([[-.34, .35], [.34, .35], [.26, -.45], [-.26, -.45]]), "ffb81c", "d98a2c", 0, -1.15, 3)
	mark(g, box(.7, .16, .05), "fff0d0", 0, -.86, 3.2)
func _champagne() -> void:
	g.scale = Vector3.ONE * .94
	for q in [[-1.2, -1.15, 0], [0, -1.15, 0], [1.2, -1.15, 0], [-.6, 0, 1], [.6, 0, 1], [0, 1.15, 2]]:
		var n := Kit.grp(g, q[0], q[1], q[2])
		cut(poly([[-.07, 0], [.07, 0], [.07, -.42], [.34, -.5], [-.34, -.5], [-.07, -.42]]), "e4f6f2", null, 0, 0, 0, 0, 1, n)
		cut(Kit.bez(-.56, .5, [[.56, .5], [.52, .1, .3, -.06, 0, -.06], [-.3, -.06, -.52, .1, -.56, .5]]), "e4f6f2", "a9dcd8", 0, 0, .1, 0, 1, n)
		mark(n, Kit.bez(-.46, .36, [[.46, .36], [.4, .1, .24, .04, 0, .04], [-.24, .04, -.4, .1, -.46, .36]]), "ffb81c", 0, 0, .3)
	for d in [-1, 1]: cut(Kit.rrect(.16, .9, .08), "ffb81c", null, d * .74, 1.05, 3)
func _bill() -> void:
	cut(Kit.rrect(3.2, 2.5, .24), "8f1030", "5a0a20", 0, -.2, 0, .1)
	var n := cut(poly([[-.85, -1.35], [-.57, -1.55], [-.28, -1.35], [0, -1.55], [.28, -1.35], [.57, -1.55], [.85, -1.35], [.85, 1.5], [-.85, 1.5]]), "fffaf0", "e0c9a8", -.1, .3, 1, .1)
	for k in 2: mark(n, box(1.0 - k * .3, .13, .04), "b8a088", -.1, 1.1 - k * .32, .1)
	Kit.text3(g, "$", 1.7, "f03a22", Vector3(-.05, -.15, 2))
	cut(Kit.ell(.42, .42, 28), "ffd84a", "ee9a1c", 1.25, -1.2, 3)
func _dancefloor() -> void:
	for i in 9: cut(Kit.rrect(1.1, .5, .06), ["ffd84a", "ff4f9a", "0fc3b4"][(i * 2 + i / 3) % 3], null, (i % 3 - 1) * 1.16, -1.7 + (i / 3) * .54, -i * .1)
	var a := who(0, 0, -1.2, 1.05, "happy", 2)
	a.pose = 1
func _cartderby() -> void:
	g.scale = Vector3.ONE * .95
	for q in [[-.5, 1.0, "8fd13a"], [.25, 1.15, "bfeef6"], [.85, .95, "8fd13a"], [-.1, .8, "bfeef6"]]: cut(Kit.ell(.42, .42, 26) if q[2] == "8fd13a" else Kit.rrect(.75, .75, .14), q[2], null, q[0], q[1], 0, .3)
	cut(poly([[-1.75, 1.35], [-1.25, 1.35], [-1.05, .75], [-1.25, .75], [-1.4, 1.12], [-1.75, 1.12]]), "ffd84a", null, 0, 0, .8)
	var n := cut(poly([[-1.2, .8], [1.65, .8], [1.35, -.6], [-.85, -.6]]), "f03a22", "a3261f", 0, 0, 1)
	for k in 5: mark(n, box(.12, .95, .05), "7a1a16", -.62 + k * .46, .12, .1)
	cut(box(2.3, .2, .08), "5a6a7c", null, .25, -.95, .9)
	for x in [-.55, 1.1]: cut(Kit.ell(.34, .34, 26), "2a1024", null, x, -1.4, 1.2)
	for x in [-.55, 1.1]: mark(g, Kit.ell(.13, .13, 16), "fff0d0", x, -1.4, 1.5)
func _hangover() -> void:
	cut(box(1.6, .36, .14), "2a1024", null, 1.35, -1.2, 0, -.55)
	cut(Kit.ell(1.5, 1.42, 48), "3a3466", "201c44", -.25, .1)
	mark(g, Kit.ell(1.2, 1.12, 48), "57509a", -.25, .12, .2)
	cut(Kit.bez(-.85, 0, [[-.9, .6, -.3, .75, 0, .65], [.45, .9, .95, .6, .85, .05], [1.0, -.45, .4, -.75, 0, -.62], [-.5, -.8, -.9, -.5, -.85, 0]]), "fffaf0", "e0d0b8", -.35, .3, 1)
	cut(Kit.ell(.35, .35, 28), "ffb81c", "ee9a1c", -.3, .34, 2)
	cut(Kit.bez(-.75, .16, [[-.45, .42, -.25, .02, 0, .2], [.25, .4, .45, 0, .75, .2], [.75, -.2], [.45, -.42, .25, -.02, 0, -.2], [-.25, -.4, -.45, 0, -.75, -.2]]), "d8344a", "9a1a34", -.1, -.65, 3, .2, 1.15)
