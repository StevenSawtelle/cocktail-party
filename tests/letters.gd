extends Node3D
## Every pen, and every bottle close up, in one picture. For looking at the lettering while it is being drawn.
func _ready() -> void:
	for i in 3: await get_tree().process_frame
	if G.screen: G.screen.free()
	G._w = 0
	var c := Camera3D.new()
	c.projection = Camera3D.PROJECTION_ORTHOGONAL
	c.size = 9.4
	c.position = Vector3(0, 0, 20)
	add_child(c)
	c.make_current()
	RenderingServer.set_default_clear_color(Color("f7e3bd"))
	if OS.get_environment("WHAT") == "pens":
		var y := 4.3
		for p in Letters.PENS:
			Letters.write(self, "Tumbleweed & Jack", p, 7.6, .74, "2a1024", Vector3(-3.9, y, 0))
			Letters.write(self, "Dining Pop Sky 1962", p, 7.6, .74, "c4301c", Vector3(4.1, y, 0), {edge = "ffd84a", by = .06})
			y -= .95
	else:
		for i in 14:
			var n := Kit.grp(self, -7.0 + (i % 7) * 2.35, .5 if i < 7 else -4.3, 0)
			if i < 10: Props.bottle(n, Vector3.ZERO, i, 1.2)
			else: Props.mixer(n, Vector3.ZERO, ["cream", "orange", "cola", "lime"][i - 10], 1.3)
	for i in 8: await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(OS.get_environment("OUT"))
	get_tree().quit()
