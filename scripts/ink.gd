class_name Ink extends Node
## Draws the ink lines. A second camera stands exactly where the real one stands and asks every surface which object it
## is; shaders/ink.gdshader then draws a line wherever one thing ends in front of another.
## Nothing has a black copy of itself any more, so there is nothing black that could show through.
## Every camera gets one of these by itself, see G._made.
const ASK := 1 << 24      ## only the asking camera sees this layer; surfaces answer it with their number
const WORDS := 1 << 16    ## lettering is not asked
static var _next := 0
static var on := true     ## the checker compares with and without

var cam: Camera3D
var sub: SubViewport
var eye: Camera3D
var sheet: MeshInstance3D
var bit := 0

static func attach(c: Camera3D) -> void:
	if not is_instance_valid(c) or c.has_meta("ink") or c.has_meta("asks"): return
	c.set_meta("ink", true)
	var i := Ink.new()
	i.cam = c
	c.add_child(i)

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	bit = 1 << (25 + _next % 6)
	_next += 1
	sub = SubViewport.new()
	sub.use_hdr_2d = true
	sub.positional_shadow_atlas_size = 0
	sub.gui_disable_input = true
	sub.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(sub)
	eye = Camera3D.new()
	eye.set_meta("asks", true)
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color.BLACK
	eye.environment = e
	sub.add_child(eye)
	sheet = MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(2, 2)
	sheet.mesh = q
	sheet.layers = bit
	sheet.custom_aabb = AABB(Vector3.ONE * -9999, Vector3.ONE * 19998)
	sheet.ignore_occlusion_culling = true
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/ink.gdshader")
	m.render_priority = -100   # before anything you can see through, and before lettering
	m.set_shader_parameter("ink", Kit.INK)
	m.set_shader_parameter("ids", sub.get_texture())
	sheet.material_override = m
	cam.add_child(sheet)
	RenderingServer.frame_pre_draw.connect(_follow)

func _exit_tree() -> void:
	if RenderingServer.frame_pre_draw.is_connected(_follow): RenderingServer.frame_pre_draw.disconnect(_follow)

func _follow() -> void:
	if not is_instance_valid(cam) or not cam.is_inside_tree(): return
	var vp := cam.get_viewport()
	var live := on and cam.current and (cam.cull_mask & 0xFFFFF) != 0
	sheet.visible = live
	sub.render_target_update_mode = SubViewport.UPDATE_ALWAYS if live else SubViewport.UPDATE_DISABLED
	if not live: return
	cam.cull_mask |= bit | WORDS
	var s: Vector2i = vp.size   # real dots, not the 1280 by 720 the game is laid out in
	if s.y <= 1100 and G.opt.smooth > 0: s *= 2
	if sub.size != s: sub.size = s
	var w := vp.find_world_3d()
	if sub.world_3d != w: sub.world_3d = w
	eye.cull_mask = (cam.cull_mask & 0xFFFFF & ~WORDS) | ASK
	eye.projection = cam.projection
	eye.keep_aspect = cam.keep_aspect
	eye.fov = cam.fov
	eye.size = cam.size
	eye.near = cam.near
	eye.far = cam.far
	eye.h_offset = cam.h_offset
	eye.v_offset = cam.v_offset
	eye.global_transform = cam.global_transform
	sheet.material_override.set_shader_parameter("most", .0042 * Kit.thick)
