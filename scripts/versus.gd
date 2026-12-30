class_name Versus extends Control
## The face-off before a team game: who is with whom, and what each side is trying to do.
var t := 0.0
var sides := []          ## two lists of player entries
var names := ["", ""]
var jobs := ["", ""]
var tint := [Color("f03a22"), Color("0fa39a")]
var sub: SubViewport
var cast := []           ## {g, x, side}
var mine := 0
var gone := 0.0          ## counts up once it is leaving

static func make(par: Node, sides_: Array, names_: Array, jobs_: Array, tint_: Array, mine_: int) -> Versus:
	var l := CanvasLayer.new()
	l.layer = 6
	par.add_child(l)
	var c := Versus.new()
	c.sides = sides_
	c.names = names_
	c.jobs = jobs_
	c.tint = tint_
	c.mine = mine_
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_child(c)
	c._cast()
	return c

func _cast() -> void:
	sub = SubViewport.new()
	sub.own_world_3d = true
	sub.transparent_bg = true
	sub.msaa_3d = Viewport.MSAA_4X
	sub.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(sub)
	_size()
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 9.0
	cam.position = Vector3(0, 0, 20)
	sub.add_child(cam)
	Garnish.shade = false
	for k in 2:
		var n: int = sides[k].size()
		for i in n:
			var big: float = [0, 1.45, 1.3, 1.0][n]
			var g := Garnish.make(sub, sides[k][i].p.ch, Vector3.ZERO, big)
			g.mood = "happy"
			g.face = .5 if k == 0 else -.5
			cast.append({g = g, side = k, i = i, n = n, big = big})
	Garnish.shade = true

func _size() -> void:
	var v := get_viewport().get_visible_rect().size
	var k := get_viewport().get_screen_transform().get_scale().x
	var want := Vector2i(v * maxf(k, .5))
	if sub.size != want: sub.size = want

## Where each character stands, in the middle of its half.
func _x(c: Dictionary) -> float:
	var half := size.x / size.y * 4.5
	var mid: float = half * (-.54 if c.side == 0 else .54)
	return mid + (c.i - (c.n - 1) / 2.0) * [0, 0, 3.3, 2.25][c.n]

func _in() -> float: return ease(clampf(t / .32, 0, 1), .3) * (1 - ease(clampf(gone / .28, 0, 1), 3.0))

func _process(dt: float) -> void:
	t += dt
	if gone > 0: gone += dt
	_size()
	var far := (1 - _in()) * 14
	for c in cast: c.g.position = Vector3(_x(c) + far * (-1 if c.side == 0 else 1), -2.25, 0)
	queue_redraw()

func leave() -> void: gone = .001

func _draw() -> void:
	var k := _in()
	var s := size
	var lean := s.y * .11
	for q in 2:
		var d := -1.0 if q == 0 else 1.0
		var off := Vector2(d * (1 - k) * s.x * .62, 0)
		var c := s.x / 2
		var p := PackedVector2Array([Vector2(c + lean, -10), Vector2(c - lean, s.y + 10), Vector2(c + d * s.x, s.y + 10), Vector2(c + d * s.x, -10)])
		for i in 4: p[i] += off
		draw_colored_polygon(p, tint[q].darkened(.18))
		# quiet rays from behind the character
		var o := Vector2(c + d * s.x * .27, s.y * .56) + off
		for i in 12:
			var a := i * TAU / 12 + t * .12 * d
			var ray := PackedVector2Array([o, o + Vector2.from_angle(a) * 1500, o + Vector2.from_angle(a + TAU / 24) * 1500])
			for z in Geometry2D.intersect_polygons(ray, p): if z.size() > 2: draw_colored_polygon(z, tint[q].darkened(.08))
		draw_line(Vector2(c + lean, -10) + off, Vector2(c - lean, s.y + 10) + off, UI.INK, 14, true)
	if sub: draw_texture_rect(sub.get_texture(), Rect2(Vector2.ZERO, s), false)
	for q in 2:
		var d := -1.0 if q == 0 else 1.0
		var c := Vector2(s.x / 2 + d * (s.x * .27 + (1 - k) * s.x * .7), 0)
		UI.big(self, names[q], c + Vector2(0, s.y * .11), UI.fit(names[q], 72, s.x * .42), UI.CREAM, UI.INK)
		var w := minf(s.x * .44, UI.body().get_string_size(Words.t(jobs[q]), HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x + 50)
		UI.cut(self, Rect2(c.x - w / 2, s.y * .86, w, 50), UI.CREAM, q, 4)
		UI.text(self, jobs[q], Vector2(c.x, s.y * .86 + 25), UI.fit(jobs[q], 24, w - 34, UI.body()), UI.INK, UI.body())
	for c in cast:
		var p: Dictionary = sides[c.side][c.i].p
		var x: float = s.x / 2 + (_x(c) + (1 - k) * 14 * (-1 if c.side == 0 else 1)) * s.y / 9.0
		var fs := UI.fit(p.name, 38 if c.n == 1 else 28, s.y / 9 * (4.5 if c.n == 1 else 2.2))
		if p.human:
			var w := UI.display().get_string_size(Words.t(p.name), HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 34
			UI.cut(self, Rect2(x - w / 2, s.y * .795 - fs * .75, w, fs * 1.5), Color("ffc53d"), 1, 4)
		UI.text(self, p.name, Vector2(x, s.y * .795), fs, UI.INK if p.human else UI.CREAM)
	var z := 1 + .6 * exp(-maxf(0, t - .3) * 9)
	if k > .5: UI.big(self, "vs", Vector2(s.x / 2, s.y * .53), int(110 * z), Color("ffc53d"), Color("8f1030"))
