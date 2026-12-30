class_name Stage extends Node3D
## Shared base for screens set at the bar.
const EYE := Vector3(0, 6.4, 25)
var cam: Camera3D
var ui: Control
var view := Vector2(23.9, 13.4)
var aim := Vector3(0, 4.35, .9)

## place: which backdrop from Sets, or the desert at sundown.
func stage(with_bar := true, place := "") -> void:
	cam = Camera3D.new()
	cam.position = EYE
	cam.near = 1.0
	cam.far = 260.0
	cam.keep_aspect = Camera3D.KEEP_HEIGHT
	add_child(cam)
	cam.look_at(aim)
	cam.make_current()
	frame()
	match place:
		"night": Places.last_light(self, EYE)
		"kitchen": Places.diner_back(self, EYE)
		"pool": Sets.pool(self, EYE)
		_: Dress.desert(self, EYE)
	if with_bar: Dress.bar(self)
	ui = UI.layer(self)
	get_viewport().size_changed.connect(frame)

func frame() -> void:
	if cam: Dress.fit(cam, view.x, view.y, EYE.z - .9)

func wait(s: float) -> void:
	var t := create_tween()
	t.tween_interval(s)
	await t.finished

func at(p: Vector3) -> Vector2: return cam.unproject_position(p)
