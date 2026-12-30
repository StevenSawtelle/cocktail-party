class_name Fx extends Node3D
## Little moments: drops that fly out and fall, and rings that spread. Each one clears itself away.
var l := []
var t := 0.0
var life := 1.0
var pull := 16.0
var floor_y := -99.0
var big := .1

## Beads of drink, foam or paper. cols are colours to pick from.
static func burst(par: Node, pos: Vector3, cols: Array, n := 14, speed := 5.0, size := .12, floor_ := -99.0) -> Fx:
	var f := Fx.new()
	par.add_child(f)
	f.position = pos
	f.big = size
	f.floor_y = floor_ - pos.y
	for i in n:
		var a := randf() * TAU
		var out := sqrt(randf()) * .55
		var m := Kit.add(f, Kit.ball(), Kit.flat(cols[i % cols.size()]), Vector3.ZERO, size, {line = .0016})
		l_add(f, m, Vector3(cos(a) * out, randf_range(.6, 1.15), sin(a) * out) * speed, randf_range(.6, 1.2))
	return f

static func l_add(f: Fx, m: Node3D, v: Vector3, s: float) -> void: f.l.append([m, v, s])

## A flat ring on the floor that opens and thins out.
static func ring(par: Node, pos: Vector3, c, r := 1.6, secs := .45, up := false) -> void:
	var m := Kit.add(par, Kit.lathe([[.86, 0], [1.0, 0]], 40), Kit.flat(c), pos, .1, {line = 0.0, rx = PI / 2 if up else 0.0})
	var tw := m.create_tween()
	tw.tween_property(m, "scale", Vector3.ONE * r, secs).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_callback(m.queue_free)

func _process(dt: float) -> void:
	t += dt
	for q in l:
		q[1].y -= pull * dt
		q[0].position += q[1] * dt
		if q[0].position.y < floor_y + big and q[1].y < 0:
			q[0].position.y = floor_y + big
			q[1] = Vector3(q[1].x * .3, 0, q[1].z * .3)
		q[0].scale = Vector3.ONE * big * q[2] * clampf((life - t) * 3.5, 0.01, 1)
	if t > life: queue_free()
