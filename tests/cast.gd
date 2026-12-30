extends Node3D
## Every character, large, for checking the drawing. godot tests/cast.tscn -- MOOD FACE OUT
func _ready() -> void:
	for k in 3: await get_tree().process_frame
	if is_instance_valid(G.screen): G.screen.queue_free()
	await get_tree().process_frame
	AudioServer.set_bus_mute(0, true)
	var a := OS.get_cmdline_user_args()
	RenderingServer.set_default_clear_color(Color("f2943f"))
	var cam := Camera3D.new()
	cam.position = Vector3(0, 1.4, 30)
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 10.4
	add_child(cam)
	cam.make_current()
	for i in 12:
		var g := Garnish.make(self, i, Vector3((i % 6 - 2.5) * 3.15, 2.6 - (i / 6) * 5.0, 0), 1.0)
		g.face = float(a[1])
		match a[0]:
			"walk": g.walk = true
			"air": g.air = true
			"punch": g.punch = true
			"pour": g.pouring = true
			_: g.mood = a[0]
	await get_tree().create_timer(1.3).timeout
	RenderingServer.force_draw()
	get_viewport().get_texture().get_image().save_png(a[2])
	get_tree().quit()
