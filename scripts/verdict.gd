class_name Verdict extends Control
## The moment a game ends. Everybody lined up in order on the blocks they earned, best first, and then what it costs whoever lost.
const HIT := 1.15        ## when the bad news lands
var t := 0.0
var up := []             ## winners' player entries, then the losers'
var down := []
var lines := ["", "", ""]
var tint := Color.WHITE
var hint := ""
var why := ["", ""]      ## how a level score was settled, for each half
var thirsty := []         ## the seats that drink
var sub: SubViewport
var cast := []
var landed := false
var rows := []           ## everybody and what they scored: {name, score, c, place, who, tips}
var rule := ""           ## what it took to win

static func make(par: Node, up_: Array, down_: Array, lines_: Array, tint_: Color, thirsty_: Array) -> Verdict:
	var l := CanvasLayer.new()
	l.layer = 6
	par.add_child(l)
	var c := Verdict.new()
	c.up = up_
	c.down = down_
	c.lines = lines_
	c.thirsty = thirsty_
	c.tint = tint_
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_child(c)
	return c

const BOX := Rect2(-570, -322, 1140, 616)
const FLOOR := 180.0     ## where the blocks stand
const EDGE := 26.0
const GAP := 14.0
func _w() -> float: return (BOX.size.x - EDGE * 2 - GAP * (rows.size() - 1)) / rows.size()
func _x(i: int) -> float: return BOX.position.x + EDGE + i * (_w() + GAP)
## The better you did, the taller your block.
func _tall(i: int) -> float: return 92.0 if rows.size() < 3 or rows[i].place < 0 else lerpf(132, 92 if rows.size() > 4 else 98, pow(rows[i].place / (rows.size() - 1.0), .8))
func _lost(i: int) -> bool: return rows[i].who.any(func(p): return p in down)
func _drop(i: int, more := 0.0) -> float: return 1 - ease(clampf((t - .1 - i * .1 - more) / .22, 0, 1), .3)

## The characters are drawn on a little stage of their own.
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
	cam.size = 7.2
	cam.position = Vector3(0, 0, 20)
	sub.add_child(cam)
	Garnish.shade = false
	for i in rows.size():
		var l: Array = rows[i].who
		for j in l.size():
			var g := Garnish.make(sub, l[j].ch, Vector3.ZERO, (.74 if l.size() < 3 else .68) * minf(1, _w() / 170) * (.84 if l[j].ch == 1 else 1.0))   # a cherry stalk is tall
			g.mood = "idle" if l[j] in down else "happy"
			g.face = .25
			var step := minf(230, _w() / l.size())
			cast.append({g = g, i = i, x = _x(i) + _w() / 2 + (j - (l.size() - 1) / 2.0) * step, p = l[j]})
	Garnish.shade = true

func _scale() -> float: return minf(size.x / 1280, size.y / 720)

func _size() -> void:
	var k := get_viewport().get_screen_transform().get_scale().x
	var want := Vector2i(Vector2(1280, 720) * _scale() * maxf(k, .5))
	if want.x > 0 and sub.size != want: sub.size = want

func _process(dt: float) -> void:
	if rows.is_empty(): return
	if sub == null: _cast()
	t += dt
	_size()
	if not landed and t >= HIT:
		landed = true
		G.sfx("hit", .75)
		G.sfx("sad")
		for c in cast: if c.p in down:
			c.g.mood = "sad"
			c.g.pop(-7)
	for c in cast:
		var y := (FLOOR - _tall(c.i) + 3) / 100.0
		var hop := absf(sin(t * 5 + c.i * .9)) * .16 if c.p in up else 0.0
		c.g.position = Vector3(c.x / 100.0, -y + hop + _drop(c.i, .1) * 6.0, 0)
		var b: float = t - HIT
		c.g.pouring = c.p.slot in thirsty and b > .55 and b < 2.2
	queue_redraw()

func _slam(a: float) -> float: return 1 + .5 * exp(-maxf(0, a) * 13)

func _chip(s: String, c: Vector2) -> void:
	var w := UI.body().get_string_size(Words.t(s), HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x + 36
	UI.cut(self, Rect2(c - Vector2(w / 2, 19), Vector2(w, 38)), UI.CREAM, 1, 4)
	UI.text(self, s, c, 22, UI.INK, UI.body())

const NTH := ["1st", "2nd", "3rd", "4th", "5th", "6th", "7th", "8th"]
func _block(i: int) -> void:
	var a := _drop(i)
	if a >= 1: return
	var h := _tall(i)
	var w := _w()
	var r := Rect2(_x(i), FLOOR - h + a * 330, w, h + 8)
	var c: Color = rows[i].c
	draw_rect(r.grow(5), UI.INK)
	draw_rect(r, c)
	draw_rect(Rect2(r.position, Vector2(w, 9)), c.lightened(.3))
	draw_rect(Rect2(r.end.x - 12, r.position.y + 9, 12, r.size.y - 9), c.darkened(.2))
	var ink: Color = UI.CREAM if c.get_luminance() < .16 else UI.INK
	var n: String = rows[i].name
	var num: String = rows[i].score
	var y := r.position.y + 9
	if rows.size() > 4:
		# a full house: the name along the top, the score under it
		UI.text(self, n, Vector2(r.position.x + (w - 8) / 2, y + 24), UI.fit(n, 25, w - 26), ink)
		UI.text(self, num, Vector2(r.position.x + 12, y + 58), 38, ink, null, 0)
		if rows[i].has("tips"): _tips(i, Vector2(r.end.x - 18, y + 58), ink)
		elif rows[i].place >= 0: UI.text(self, NTH[rows[i].place], Vector2(r.end.x - 18, y + 60), 17, ink, UI.body(), 2)
	elif rows.size() > 2:
		var placed: bool = rows[i].place >= 0
		UI.text(self, n, Vector2(r.position.x + 18, y + 27), UI.fit(n, 28, w - (88 if placed else 40)), ink, null, 0)
		if placed: UI.text(self, NTH[rows[i].place], Vector2(r.end.x - 24, y + 27), 20, ink, UI.body(), 2)
		UI.text(self, num, Vector2(r.position.x + 18, y + 64), 44, ink, null, 0)
		_tips(i, Vector2(r.end.x - 24, y + 64), ink)
	else:
		# with tips to show there are two lines, the tips under the score
		var up_y := y + (28 if rows[i].has("tips") else 42)
		# the score can be a few words long. The two never take more than the block between them
		var fs := UI.fit(num, 40, w * .5)
		var wide := UI.display().get_string_size(Words.t(num), HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		UI.text(self, n, Vector2(r.position.x + 22, up_y), UI.fit(n, 36, w - 56 - wide - 24), ink, null, 0)
		UI.text(self, num, Vector2(r.end.x - 34, up_y), fs, ink, null, 2)
		_tips(i, Vector2(r.end.x - 34, y + 64), ink)

## The tips on their way: a coin that drops in and how many.
func _tips(i: int, at: Vector2, ink: Color) -> void:
	var b := t - .75 - i * .12
	if not rows[i].has("tips") or b < 0: return
	var s: String = Words.t("+%d each" if rows[i].who.size() > 1 else "+%d") % rows[i].tips
	UI.text(self, s, at, 30, ink, null, 2)
	Icon.coin(self, at - Vector2(UI.display().get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x + 20, 1), 14 * _slam(b))

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(UI.INK, .62 * minf(1, t * 6)))
	if rows.is_empty() or sub == null: return
	var z := _scale() * (1 + .3 * exp(-t * 14))
	# a knock when the bad news lands
	var j := exp(-(t - HIT) * 9) * 9 if t > HIT else 0.0
	draw_set_transform(size / 2 + Vector2(sin(t * 80), cos(t * 67)) * j, -.008, Vector2.ONE * z)
	var r := BOX
	draw_rect(Rect2(r.position + Vector2(12, 14), r.size), UI.INK)
	draw_rect(r, Color("ffb81c"))
	# the light comes from whoever won
	var o := Vector2(_x(0) + _w() / 2, -60)
	var all := PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])
	for i in 14:
		var a := i * TAU / 14 + t * .15
		for q in Geometry2D.intersect_polygons(PackedVector2Array([o, o + Vector2.from_angle(a) * 1600, o + Vector2.from_angle(a + TAU / 28) * 1600]), all):
			if q.size() > 2: draw_colored_polygon(q, Color("ffc94a"))
	# red comes up behind everybody who lost
	var red := ease(clampf((t - HIT) / .2, 0, 1), .4)
	if red > 0: for i in rows.size(): if _lost(i):
		var x0 := _x(i) - GAP / 2
		var x1 := r.end.x if i == rows.size() - 1 else _x(i) + _w() + GAP / 2
		var y := lerpf(FLOOR, -142, red)
		draw_rect(Rect2(x0, y, x1 - x0, FLOOR + 10 - y), Color("d42f1c"))
		draw_line(Vector2(x0, y), Vector2(x1, y), UI.INK, 6)
		if i == 0 or not _lost(i - 1): draw_line(Vector2(x0, y - 3), Vector2(x0, FLOOR), UI.INK, 6)
	for i in rows.size(): _block(i)
	draw_texture_rect(sub.get_texture(), Rect2(-640, -360, 1280, 720), false)
	# the bill, along the bottom
	var foot := Rect2(r.position.x, FLOOR + 8, r.size.x, r.end.y - FLOOR - 8)
	draw_rect(foot, Color("5a1f4a"))
	if red > 0: draw_rect(Rect2(foot.end.x - foot.size.x * red, foot.position.y, foot.size.x * red, foot.size.y), Color("8f1030"))
	draw_line(foot.position, Vector2(foot.end.x, foot.position.y), UI.INK, 8)
	draw_rect(r, UI.INK, false, 9)
	draw_rect(r.grow(-8), UI.CREAM, false, 4)
	UI.big(self, lines[0], Vector2(0, -262), int(UI.fit(lines[0], 90, 1040) * _slam(t)), UI.CREAM, Color("f03a22"))
	if t > HIT:
		var b := t - HIT
		var fs := 62.0
		var f := UI.display()
		var wide := func(s: String, k: float) -> float: return f.get_string_size(Words.t(s), HORIZONTAL_ALIGNMENT_LEFT, -1, int(k)).x
		var gap := 26.0 if lines[2] != "" else 0.0
		var full: float = wide.call(lines[1], fs) + wide.call(lines[2], fs) + gap
		if full > 1050:
			fs = floorf(fs * 1050 / full)
			full = wide.call(lines[1], fs) + wide.call(lines[2], fs) + gap
		var y := foot.get_center().y - 5
		UI.big(self, lines[1], Vector2(-full / 2 + wide.call(lines[1], fs) / 2, y), int(fs * _slam(b)), UI.CREAM, UI.INK)
		if b > .35 and lines[2] != "": UI.big(self, lines[2], Vector2(full / 2 - wide.call(lines[2], fs) / 2, y), int(fs * _slam(b - .35)), Color("ffd84a"), UI.INK)
	if t > .6:
		var l := []
		for s in why: if s != "" and s not in l: l.append(s)
		if l.is_empty() and rule != "": l = [rule]
		for i in l.size(): _chip(l[i], Vector2((i - (l.size() - 1) / 2.0) * 380, r.end.y + 2))
	draw_set_transform(Vector2.ZERO)
	if hint != "":
		var fs := int(24 * _scale())
		var w := UI.capw(hint, fs) - fs
		UI.keycap(self, hint, Vector2(size.x / 2 - (w + fs) / 2, size.y / 2 + 340 * _scale()), fs)
