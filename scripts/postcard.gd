class_name Postcard extends Control
## A postcard that shows a game before it starts. The picture is the game itself, being practised live.
## Instructions are written beside it, and everyone's ready stamps go underneath.
const W := 1280.0
var m: Mini              ## the real game, waiting
var sub: SubViewport     ## where the practice game runs
var t := 0.0
var inked := {}          ## when each player's stamp came down

static func make(par: Mini) -> Postcard:
	var l := CanvasLayer.new()
	l.layer = 5
	par.add_child(l)
	var c := Postcard.new()
	c.m = par
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_child(c)
	c.sub = SubViewport.new()
	c.sub.own_world_3d = true
	c.sub.size_2d_override = Vector2i(1280, 720)
	c.sub.size_2d_override_stretch = true
	c.sub.msaa_3d = Viewport.MSAA_4X
	c.sub.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	c.add_child(c.sub)
	c._size()
	return c

## The whole card is laid out on a 1280 by 720 sheet in the middle of the screen.
func corner() -> Vector2: return Vector2((size.x - W) / 2, (size.y - 720) / 2)
func photo() -> Rect2: return Rect2(corner() + Vector2(58, 118), Vector2(808, 454.5))

## One dot in the picture for every dot on the screen, so it stays sharp.
func _size() -> void:
	var k := get_viewport().get_screen_transform().get_scale().x
	var want := Vector2i(photo().size * maxf(k, .5))
	if sub.size != want: sub.size = want

func _process(dt: float) -> void:
	t += dt
	_size()
	for k in m.up: if not inked.has(k): inked[k] = t
	queue_redraw()

## Key presses and clicks go through to the game in the picture.
func _unhandled_input(e: InputEvent) -> void:
	if G._pause or not is_instance_valid(sub): return
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT and not photo().has_point(e.position):
		var q: Vector2 = e.position - corner()
		if m.can_choose():
			var row := _row()
			if row.button.has_point(e.position):
				m.choose_(not m.sides_.open)
				return
			for i in m.sides_.many(): if row.tabs[i][1].has_point(e.position):
				m.choose_(true)
				m.sides_.at = i
				m.sides_.next(1)
				m._picked()
				return
			# anybody else: they swap with whoever is in the place you are choosing for
			for i in range(m.sides_.many(), row.tabs.size()): if row.tabs[i][1].has_point(e.position):
				if not m.sides_.open: m.choose_(true)
				elif m.sides_.swap(i): m._picked()
				return
		if _open():
			m.choose_(false)
			return
		if Rect2(894, 652, 130, 38).has_point(q): G._skip()
		elif Rect2(894, 598, 330, 50).has_point(q): for s in m.locals(): if G.mouse(s.p) and not m.up.has(s.p.slot): N.req("_ready", [s.p.slot])
		return
	if _open(): return
	if e is InputEventMouse:
		var r := photo()
		var k := 1280 / r.size.x
		e = e.xformed_by(Transform2D(0, Vector2(k, k), 0, -r.position * k))
	sub.push_input(e, true)

func _open() -> bool: return m.sides_ != null and m.sides_.open

## The faces along the bottom: everybody in a row, or side against side with a "vs" between them.
func _row() -> Dictionary:
	var o := corner()
	var sd := m.sides_
	var n := G.players.size()
	var l: Array = G.players.duplicate()
	var wide := []
	var gap := []
	var vs := -1
	if sd == null or sd.seats.size() != n:
		for i in n:
			wide.append(112.0 if n < 5 else 92.0)
			gap.append(18.0 if n < 5 else 11.0)
	else:
		l = sd.seats.map(func(i): return G.players[i])
		wide = {duel = [124.0, 124.0, 88.0, 88.0], duo = [112.0, 112.0, 112.0, 112.0], solo = [124.0, 104.0, 104.0, 104.0]}[sd.kind]
		gap = {duel = [74.0, 46.0, 10.0, 0.0], duo = [10.0, 92.0, 10.0, 0.0], solo = [74.0, 10.0, 10.0, 0.0]}[sd.kind]
		vs = 1 if sd.kind == "duo" else 0
	# in the middle under the picture, with room at the end for the button
	var all := 0.0
	for i in n: all += wide[i] + (gap[i] if i < n - 1 else 0.0)
	var room := 814.0 - (130.0 if m.can_choose() else 0.0)
	var x := 56.0 + (room - all) / 2
	var out := {tabs = [], button = Rect2(o + Vector2(752, 600), Vector2(114, 76))}
	for i in n:
		out.tabs.append([l[i], Rect2(o + Vector2(x, 598), Vector2(wide[i], 80))])
		x += wide[i]
		if i == vs: out.vs = o + Vector2(x + gap[i] / 2, 638)
		x += gap[i]
	return out

static var _faces := {}
static func face_of(ch: int) -> Texture2D:
	if not _faces.has(ch): _faces[ch] = load("res://art/faces/%d.png" % ch)
	return _faces[ch]

func _tall(s: String, w: float, fs: float, f: Font) -> float:
	return f.get_multiline_string_size(Words.t(s), HORIZONTAL_ALIGNMENT_LEFT, w, roundi(fs)).y

func _para(s: String, p: Vector2, w: float, fs: int, c: Color, f: Font) -> float:
	if Words.watching: Words.mark(self, s, Rect2(p, f.get_multiline_string_size(Words.t(s), HORIZONTAL_ALIGNMENT_LEFT, w, fs)))
	draw_multiline_string(f, p + Vector2(0, f.get_ascent(fs)), Words.t(s), HORIZONTAL_ALIGNMENT_LEFT, w, fs, -1, c)
	return p.y + f.get_multiline_string_size(Words.t(s), HORIZONTAL_ALIGNMENT_LEFT, w, fs).y

func _draw() -> void:
	var red := Color("f03a22")
	var o := corner()
	# a table by the window: warm, with a wide sunburst
	draw_rect(Rect2(Vector2.ZERO, size), Color("ff8a1f"))
	var mid := Vector2(size.x / 2, size.y * 1.05)
	for i in 14:
		var a := PI + (i + .25) * PI / 14
		draw_colored_polygon(PackedVector2Array([mid, mid + Vector2.from_angle(a) * 1700, mid + Vector2.from_angle(a + PI / 28) * 1700]), Color("ff9a34"))
	# the card
	var card := Rect2(o + Vector2(28, 20), Vector2(1224, 678))
	draw_rect(Rect2(card.position + Vector2(9, 11), card.size), UI.INK)
	draw_rect(card, UI.CREAM)
	draw_rect(card, UI.INK, false, 5)
	# greetings from
	UI.text(self, "Greetings from", o + Vector2(62, 66), 26, UI.INK, null, 0)
	UI.big(self, m.title(), o + Vector2(298, 66), UI.fit(m.title(), 62, 606), UI.CREAM, red, 0)
	# the picture
	var r := photo()
	draw_rect(r.grow(7), UI.INK)
	draw_texture_rect(sub.get_texture(), r, false)
	if is_instance_valid(m.tryout):
		var s: float = m.tryout.shut
		if s > 0 and s < 2:
			var x0 := maxf(0, s - 1) * r.size.x
			draw_rect(Rect2(r.position + Vector2(x0, 0), Vector2(minf(1, s) * r.size.x - x0, r.size.y)), Color("ff6a13"))
	var tab := Rect2(r.position + Vector2(-16, 12), Vector2(130, 40))
	UI.cut(self, tab, red, 1, 4)
	UI.text(self, "Example" if m.demo_ else "Practice", tab.get_center(), 24, UI.CREAM)
	var free_ := m.locals().filter(func(s): return not m.up.has(s.p.slot))
	if m.demo_ and free_ and not _open():
		# a way in, right on the picture
		var kw2 := UI.display().get_string_size(Words.t(Mini.TRY[2]), HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x
		var caps_ := Mini.caps(Mini.TRY)
		var w2: float = kw2 + 54 + caps_.reduce(func(n, q): return n + UI.capw(q, 20) + 10, 0.0)
		var b2 := Rect2(r.get_center().x - w2 / 2, r.end.y - 62, w2, 54)
		UI.cut(self, b2, UI.CREAM, 2, 5)
		var x2 := b2.position.x + 24
		for q in caps_: x2 += UI.keycap(self, q, Vector2(x2, b2.get_center().y), 20) + 10
		UI.text(self, Mini.TRY[2], Vector2(x2 + 6, b2.get_center().y), 26, UI.INK, null, 0)
	if _open(): draw_rect(r, Color(UI.INK, .45))
	# the writing side
	var x := o.x + 902
	_postage(o + Vector2(1128, 42))
	for i in 4:
		var l := PackedVector2Array()
		for q in 23: l.append(o + Vector2(936 + q * 8, 62 + i * 13 + sin(q * .55) * 4))
		draw_polyline(l, Color(UI.INK, .55), 2.5, true)
	var h := m.help()
	var keys: Array = h.keys
	# the goal, then what to know, then what to press. Only the very longest are set a little smaller
	var z := 1.0
	var room := 424.0 if m.locals().size() < 3 else 402.0
	var tall := 0.0
	while z > .74:
		tall = _tall(h.goal, 326, 33 * z, UI.display()) + (44 + keys.size() * 45) * z
		for tip in h.tips: tall += _tall(tip, 298, 22 * z, UI.body()) + 9 * z
		if h.has("table"): tall += (ceili(h.table / 2.0) * 31 + 10) * z
		if tall < room: break
		z -= .02
	var y := _para(h.goal, Vector2(x, o.y + 166 + minf(12, (room - tall) * .3)), 326, roundi(33 * z), UI.INK, UI.display()) + 14 * z
	for tip in h.tips:
		draw_circle(Vector2(x + 7, y + 14 * z), 6.5, Color("ff8a1f"))
		y = _para(tip, Vector2(x + 26, y), 298, roundi(22 * z), UI.INK, UI.body()) + 9 * z
	y += m.page(self, Vector2(x + 2, y), z)
	y += 6 * z
	draw_line(Vector2(x, y), Vector2(x + 326, y), Color("d9b98a"), 2)
	y += 28 * z
	for k in keys:
		var w := 0.0
		for q in Mini.caps(k): w += UI.keycap(self, q, Vector2(x + w, y), roundi(18 * z)) + 10
		UI.text(self, k[2], Vector2(x + w + 5, y), UI.fit(k[2], roundi(22 * z), 320 - w, UI.body()), UI.INK, UI.body(), 0)
		y += 45 * z
	# ready stamps
	var row := _row()
	if m.sides_ and m.sides_.kind == "duo" and row.has("vs"):
		# partners share a strip of their side's colour
		for k_ in 2:
			var both: Rect2 = row.tabs[k_ * 2][1].merge(row.tabs[k_ * 2 + 1][1]).grow_individual(6, 6, 8, 8)
			draw_rect(both.grow(3), UI.INK)
			draw_rect(both, Color(Mini.TEAMS[k_][1]))
	# whoever is being changed goes on top of the rest
	var order := range(row.tabs.size())
	if _open():
		order.erase(m.sides_.at)
		order.append(m.sides_.at)
	for i_ in order:
		var p: Dictionary = row.tabs[i_][0]
		var a: Rect2 = row.tabs[i_][1]
		var out_: bool = m.sides_ != null and m.sides_.kind == "duel" and i_ > 1
		var held: bool = _open() and i_ == m.sides_.at
		var c_ := G.colour(p)
		if held: UI.cut(self, a.grow(9), Color("ffb81c"), p.slot, 4)
		UI.cut(self, a, c_.lerp(UI.CREAM, .72) if not out_ else UI.CREAM, p.slot, 4)
		# the face, a little bigger than its card, and the name on a band of their colour
		var z_ := 74.0 if a.size.x > 100 else 62.0
		var mid_ := Vector2(a.get_center().x, a.position.y + 20)
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		draw_texture_rect(face_of(p.ch), Rect2(mid_ - Vector2(z_ / 2, z_ / 2), Vector2(z_, z_)), false, Color.WHITE if not out_ else Color(1, 1, 1, .8))
		var band := Rect2(a.position.x + 3, a.end.y - 26, a.size.x - 6, 20)
		draw_rect(band.grow_individual(0, 2.5, 0, 0), UI.INK)
		draw_rect(band, c_)
		UI.text(self, p.name, band.get_center(), UI.fit(p.name, 21, a.size.x - 14), UI.INK)
		if held:
			# up and down go through everybody
			for d in [-1, 1]:
				var q_ := Vector2(mid_.x + d * (z_ / 2 + 8), mid_.y + 8)
				draw_colored_polygon(PackedVector2Array([q_ + Vector2(-10, -d * 7), q_ + Vector2(10, -d * 7), q_ + Vector2(0, d * 8)]), UI.INK)
		elif p.owner and inked.has(p.slot):
			# comes down hard, like a rubber stamp
			var k := 1 + .8 * exp(-(t - inked[p.slot]) * 14)
			draw_set_transform(mid_ + Vector2(0, 8), -.12, Vector2.ONE * k * a.size.x / 168)
			draw_rect(Rect2(-78, -25, 156, 50), UI.CREAM)
			draw_rect(Rect2(-78, -25, 156, 50), red, false, 5)
			UI.text(self, "Ready!", Vector2(0, 0), 34, red)
			draw_set_transform(Vector2.ZERO)
		elif is_instance_valid(m.tryout) and p.slot < m.tryout.S.size() and not out_ and not _open():
			if m.tryout.S[p.slot].has("mug_"): UI.mug(self, Vector2(a.end.x - 17, a.position.y + 24), m.tryout.S[p.slot].mug_, int(m.tv("lives", 5)), .46)
			elif m.tryout.S[p.slot].score: UI.text(self, str(m.tryout.S[p.slot].score), Vector2(a.end.x - 9, a.position.y + 18), 22, UI.INK, null, 2)
	if row.has("vs"): UI.big(self, "vs", row.vs, 44, Color("ffc53d"), Color("8f1030"))
	if m.can_choose():
		var b: Rect2 = row.button
		var cap_: String = Mini.caps(["Space", "A", ""])[0] if _open() else Mini.caps(Mini.WHO)[0]
		UI.cut(self, b, Color("ff8a1f") if _open() else UI.CREAM, 1, 4)
		UI.keycap(self, cap_, Vector2(b.get_center().x - UI.capw(cap_, 18) / 2, b.position.y + 25), 18)
		UI.text(self, "Done" if _open() else Mini.WHO[2], b.position + Vector2(b.size.x / 2, 57), 22, UI.INK)
	var c := o + Vector2(902, 614)
	if _open():
		var one_: bool = m.sides_.many() == 1
		var rows := [[["Stick", "Stick", "Choose who"]], [["X", "X", "Shuffle"]]] if G.pad() else [[["Up, Down", "", "Choose who"]] if one_ else [["Left, Right", "", "Place"], ["Up, Down", "", "Who"]], [["X", "X", "Shuffle"]]]
		for l in rows:
			var u := 0.0
			for q in l:
				u += UI.keycap(self, G.icon(q[1]) if G.pad() else q[0], c + Vector2(u, 0), 17) + 8
				u += UI.text(self, q[2], c + Vector2(u, 0), 20, UI.INK, UI.body(), 0) + 14
			c.y += 57
		_soon(r)
		return
	var wait_ := m.locals().filter(func(s): return not m.up.has(s.p.slot))
	if wait_.is_empty(): UI.text(self, "Waiting for the rest", c, 27, UI.INK, null, 0)
	elif G.duo:
		# each of you has your own ready key
		var few: bool = m.locals().size() < 3
		for i in wait_.size():
			var s: Dictionary = wait_[i]
			var q := c + (Vector2(i * 164, 0) if few else Vector2(i % 2 * 164, i / 2 * 35 - 20))
			var kw_ := UI.keycap(self, G.cap(s.p, Mini.READY), q, 26 if few else 15)
			UI.text(self, s.p.name, q + Vector2(kw_ + 9, 0), UI.fit(s.p.name, 24 if few else 20, 100), red, null, 0)
	else:
		var w := UI.keycap(self, G.cap(m.me.p, Mini.READY), c, 30)
		UI.text(self, "when you're ready", c + Vector2(w + 14, 0), 25, red, null, 0)
	c.y += 57
	if not m.embedded or m.can_skip():
		var kw := -6.0
		for l in [["K", "Back", "Skip" if N.host else "Ask to skip"]] + ([] if m.embedded or m.demo_ or free_.is_empty() or G.only_phones() else [Mini.WATCH]):
			for q in Mini.caps(l): kw += UI.keycap(self, q, c + Vector2(kw + 6, 0), 17) + 8
			kw += 6 + UI.text(self, l[2], c + Vector2(kw + 8, 0), 19, UI.INK, UI.body(), 0) + 20
	_soon(r)

## Somebody is ready: a pint goes down while they wait for the rest.
func _soon(r: Rect2) -> void:
	if m.late > 0:
		var say := "Starting soon"
		var sw := UI.display().get_string_size(Words.t(say), HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x
		var left: float = maxf(0, Mini.PATIENCE - m.late)
		var g := UI.clock_w(left, Mini.PATIENCE, .8)
		var b := Rect2(r.end - Vector2(sw + g + 46, 62), Vector2(sw + g + 60, 56))
		UI.cut(self, b, Color("f03a22"), 1, 4)
		UI.text(self, say, b.position + Vector2(18, 28), 24, UI.CREAM, null, 0)
		UI.clock(self, b.position + Vector2(30 + sw + g / 2, 28), left, Mini.PATIENCE, .8)

## A stamp with a cocktail on it.
func _postage(p: Vector2) -> void:
	var b := Rect2(p, Vector2(92, 110))
	draw_rect(b.grow(3), UI.INK)
	draw_rect(b, UI.CREAM)
	for i in 7: for e in [p.y, p.y + 110]: draw_circle(Vector2(p.x + 7 + i * 13, e), 4, UI.INK)
	for i in 8: for e in [p.x, p.x + 92]: draw_circle(Vector2(e, p.y + 9 + i * 13.2), 4, UI.INK)
	draw_rect(b.grow(-10), Color("0f8f89"))
	draw_circle(p + Vector2(46, 55), 32, Color("ffb81c"))
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	draw_texture_rect(Mini.icon(m.info().id), Rect2(p + Vector2(10, 19), Vector2(72, 72)), false)
