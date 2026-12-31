class_name Ink extends Node
## Tells the outlines who is where. An outline is a slightly bigger black copy of an object (see Kit.outline and
## shaders/ink.gdshader), and before it colours a dot it wants to know which object is seen there. So a second camera
## stands exactly where the real one stands and asks every surface for its name instead of its colour.
## Every camera gets one of these by itself, see G._made.
const ASK := 1 << 24      ## only the asking camera sees this layer; surfaces answer it with their name
const WORDS := 1 << 16    ## lettering is not asked
const LINES := 1 << 17    ## and neither are the outlines
static var _busy := {}    ## which of the six pictures belongs to which camera
static var on := true:    ## the checker compares with and without
	set(v):
		on = v
		Kit.ink().set_shader_parameter("show", v)

var cam: Camera3D
var sub: SubViewport
var eye: Camera3D
var slot := -1

static func attach(c: Camera3D) -> void:
	if not is_instance_valid(c) or c.has_meta("ink") or c.has_meta("asks"): return
	c.set_meta("ink", true)
	var i := Ink.new()
	i.cam = c
	c.add_child(i)

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	sub = SubViewport.new()
	sub.use_hdr_2d = true
	sub.positional_shadow_atlas_size = 0
	sub.gui_disable_input = true
	sub.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(sub)
	eye = Camera3D.new()
	eye.set_meta("asks", true)
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color.BLACK
	eye.environment = e
	sub.add_child(eye)
	RenderingServer.frame_pre_draw.connect(_follow)

func _exit_tree() -> void:
	_free()
	if RenderingServer.frame_pre_draw.is_connected(_follow): RenderingServer.frame_pre_draw.disconnect(_follow)

func _free() -> void:
	if slot < 0: return
	_busy.erase(slot)
	if is_instance_valid(cam): cam.cull_mask &= ~(1 << (25 + slot))
	slot = -1

func _follow() -> void:
	if not is_instance_valid(cam) or not cam.is_inside_tree(): return
	var vp := cam.get_viewport()
	var live := cam.current and (cam.cull_mask & 0xFFFFF & ~WORDS & ~LINES) != 0
	if not live:
		sub.render_target_update_mode = SubViewport.UPDATE_DISABLED
		_free()
		return
	if slot < 0:
		for i in 6:
			if _busy.has(i): continue
			slot = i
			_busy[i] = true
			Kit.ink().set_shader_parameter("ids%d" % i, sub.get_texture())
			break
	sub.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	cam.cull_mask |= WORDS | (LINES if cam.cull_mask & 1 else 0) | (1 << (25 + slot) if slot >= 0 else 0)
	var s: Vector2i = vp.size   # real dots, not the 1280 by 720 the game is laid out in
	if sub.size != s: sub.size = s
	var w := vp.find_world_3d()
	if sub.world_3d != w: sub.world_3d = w
	# Straight to the renderer. Moving a node here would only be passed on after this frame is drawn, and the lines
	# would trail one frame behind the picture whenever the camera moves.
	var e := eye.get_camera_rid()
	if cam.projection == Camera3D.PROJECTION_ORTHOGONAL: RenderingServer.camera_set_orthogonal(e, cam.size, cam.near, cam.far)
	else: RenderingServer.camera_set_perspective(e, cam.fov, cam.near, cam.far)
	RenderingServer.camera_set_use_vertical_aspect(e, cam.keep_aspect == Camera3D.KEEP_WIDTH)
	RenderingServer.camera_set_transform(e, cam.get_camera_transform())
	RenderingServer.camera_set_cull_mask(e, (cam.cull_mask & 0xFFFFF & ~WORDS & ~LINES) | ASK)
