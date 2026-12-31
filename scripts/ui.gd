class_name UI
## Flat lettering and cut-out labels, drawn to match the 3D paper world.
const CREAM := Color("fff0d0")
const INK := Kit.INK
static var _d: Font
static var _b: Font

static func display() -> Font:
	if not _d:
		# a hair of air between letters: this face packs a d and an s together
		_d = FontVariation.new()
		_d.base_font = load("res://fonts/Shrikhand-Regular.ttf")
		_d.spacing_glyph = 1
	return _d

static func body() -> Font:
	if not _b:
		_b = FontVariation.new()
		_b.base_font = load("res://fonts/Figtree.ttf")
		_b.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): 800}
	return _b

## The lopsided paper shape behind every label. Shape number picks the lean.
static func shape(r: Rect2, k := 0) -> PackedVector2Array:
	var s: Array = [
		[[.0, .1], [.62, .0], [1, .08], [.985, .9], [.4, 1], [.015, .93]],
		[[.02, .0], [.97, .07], [1, .88], [.5, 1], [0, .92]],
		[[0, .07], [.45, .0], [.98, .04], [1, .95], [.03, 1]],
	][k % 3]
	var p := PackedVector2Array()
	for q in s: p.append(r.position + r.size * Vector2(q[0], q[1]))
	return p

static func cut(ci: CanvasItem, r: Rect2, bg: Color, k := 0, line := 4.0) -> void:
	var p := shape(r, k)
	var o := PackedVector2Array()
	for q in p: o.append(q + Vector2(line, line) * .9)
	ci.draw_colored_polygon(o, INK)
	o.append(o[0])
	ci.draw_polyline(o, INK, line * .6, true)
	ci.draw_colored_polygon(p, bg)
	p.append(p[0])
	ci.draw_polyline(p, INK, line, true)

static func text(ci: CanvasItem, s: String, at: Vector2, size: int, c: Color, f: Font = null, align := 1) -> float:
	if not f: f = display()
	var was := s
	s = Words.t(s)
	var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var y := at.y + (f.get_ascent(size) - f.get_descent(size)) * .5
	if Words.watching: Words.mark(ci, was, Rect2(at.x - w * [0.0, .5, 1.0][align], at.y - size * .6, w, size * 1.2))
	ci.draw_string(f, Vector2(at.x - w * [0.0, .5, 1.0][align], y), s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, c)
	return w

static var _airy := {}
static func airy(px: int) -> Font:
	if not _airy.has(px):
		var f := FontVariation.new()
		f.base_font = (display() as FontVariation).base_font
		f.spacing_glyph = px
		_airy[px] = f
	return _airy[px]

## Sign-painter lettering: a thick ink block behind cream letters.
static func big(ci: CanvasItem, s: String, at: Vector2, size: int, c := CREAM, side := Color("0fa39a"), align := 1) -> void:
	var was := s
	s = Words.t(s)
	# thick lettering needs a little more air between letters, in the same total width
	var w0 := display().get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var f := airy(maxi(1, roundi(size * .05)))
	size = int(size * w0 / maxf(1, f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x))
	var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var p := Vector2(at.x - w * [0.0, .5, 1.0][align], at.y + (f.get_ascent(size) - f.get_descent(size)) * .5)
	if Words.watching: Words.mark(ci, was, Rect2(p.x, at.y - size * .6, w, size * 1.2))
	var n := int(size * .075)
	for i in range(n, -1, -1):
		ci.draw_string_outline(f, p + Vector2(i, i), s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, int(size * .13), INK)
	for i in range(n, 0, -1):
		ci.draw_string(f, p + Vector2(i, i), s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, side)
	ci.draw_string(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, c)

## Shrinks lettering until it fits a width.
static func fit(s: String, size: int, width: float, f: Font = null) -> int:
	var w := (f if f else display()).get_string_size(Words.t(s), HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	return maxi(1, int(size * clampf(width / maxf(w, 1), 0, 1)))

## A keyboard key or a controller button, for showing controls. Returns its width.
## Controller buttons arrive as "pad.xb.A": the family of controller, then the button.
static func keycap(ci: CanvasItem, s: String, at: Vector2, size: int) -> float:
	if s.begins_with("pad."):
		var x := at.x
		var all := s.get_slice(".", 2)
		var kind := s.get_slice(".", 1)
		if " " in all and not "," in all:
			# "Hold A": the word on a key, then the button
			x += _key(ci, all.get_slice(" ", 0), at, size) + size * .3
			all = all.get_slice(" ", 1)
		for q in all.split(", "): x += _button(ci, q, kind, Vector2(x, at.y), size) + size * .3
		return x - at.x - size * .3
	return _key(ci, s, at, size)

static func capw(s: String, size: int) -> float:
	if not s.begins_with("pad."): return body().get_string_size(Words.t(s), HORIZONTAL_ALIGNMENT_LEFT, -1, size).x + size
	var all := s.get_slice(".", 2)
	var w := 0.0
	if " " in all and not "," in all:
		w = capw(all.get_slice(" ", 0), size) + size * .3
		all = all.get_slice(" ", 1)
	for q in all.split(", "): w += _buttonw(q, size) + size * .3
	return w - size * .3

static func _key(ci: CanvasItem, s: String, at: Vector2, size: int) -> float:
	var w := body().get_string_size(Words.t(s), HORIZONTAL_ALIGNMENT_LEFT, -1, size).x + size
	var r := Rect2(at.x, at.y - size * .8, w, size * 1.6)
	# a real key: ink all the way round, a darker front edge, and a lit face on top
	var lip := maxf(3, size * .2)
	var o := maxf(2, size * .14)
	var c := size * .32
	ci.draw_style_box(_box(INK, c + o), Rect2(r.position, r.size + Vector2(0, lip)).grow(o))
	ci.draw_style_box(_box(Color("d9660f"), c), Rect2(r.position, r.size + Vector2(0, lip)))
	ci.draw_style_box(_box(Color("ffb81c"), c), r)
	text(ci, s, at + Vector2(w / 2, 0), size, INK, body())
	return w

static var _boxes := {}
static func _box(c: Color, r: float) -> StyleBoxFlat:
	var k := "%s%d" % [c.to_html(), int(r)]
	if not _boxes.has(k):
		var b := StyleBoxFlat.new()
		b.bg_color = c
		b.set_corner_radius_all(int(r))
		b.anti_aliasing_size = .6
		_boxes[k] = b
	return _boxes[k]

static func _buttonw(b: String, size: int) -> float: return size * (2.3 if b in ["LB", "RB", "Start", "Back"] else 1.8)

static func _button(ci: CanvasItem, b: String, kind: String, at: Vector2, size: int) -> float:
	var w := _buttonw(b, size)
	var c := at + Vector2(w / 2, 0)
	var r := size * .9
	var l := maxf(2, size * .13)
	match b:
		"A", "B", "X", "Y":
			var xb: Dictionary = {A = "4fae3c", B = "e23b2e", X = "2f7fd6", Y = "f2b21b"}
			ci.draw_circle(c + Vector2(0, 2.5), r + 2, INK, true, -1, true)
			ci.draw_circle(c, r + 1, INK, true, -1, true)
			ci.draw_circle(c, r - 1, Color(xb[b]) if kind == "xb" else Color("2b2340") if kind == "ps" else Color("4a4560"), true, -1, true)
			if kind != "ps":
				text(ci, G.word(b, kind), c, int(size * 1.15), INK if kind == "xb" and b == "Y" else CREAM, body())
				return w
			var q := r * .46
			match b:
				"A": for d in [Vector2(q, q), Vector2(q, -q)]: ci.draw_line(c - d, c + d, Color("8fb8ff"), l, true)
				"B": ci.draw_arc(c, q * 1.15, 0, TAU, 28, Color("ff7a70"), l, true)
				"X": ci.draw_polyline(PackedVector2Array([c + Vector2(-q, -q), c + Vector2(q, -q), c + Vector2(q, q), c + Vector2(-q, q), c + Vector2(-q, -q), c + Vector2(0, -q)]), Color("ff9fd6"), l, true)
				"Y":
					var t := [Vector2(0, -q * 1.2), Vector2(q * 1.15, q * .8), Vector2(-q * 1.15, q * .8)]
					ci.draw_polyline(PackedVector2Array([c + t[0], c + t[1], c + t[2], c + t[0], c + t[0].lerp(t[1], .5)]), Color("6fe0b0"), l, true)
		"Stick":
			# a stick seen from above, free to go any way
			ci.draw_circle(c, r + 2, INK, true, -1, true)
			ci.draw_circle(c, r - 1, Color("ffb81c"), true, -1, true)
			ci.draw_circle(c, r * .54, INK, true, -1, true)
			ci.draw_circle(c - Vector2(0, r * .06), r * .38, CREAM, true, -1, true)
			for i in 4:
				var d := Vector2.RIGHT.rotated(i * PI / 2)
				var e := d.orthogonal()
				ci.draw_colored_polygon(PackedVector2Array([c + d * r * .88, c + d * r * .64 + e * r * .2, c + d * r * .64 - e * r * .2]), INK)
		"Up", "Down", "Left", "Right":
			# the cross, with one arm lit
			var a := r * .36
			for g in [2.5, 0.0]:
				ci.draw_rect(Rect2(c - Vector2(a, r), Vector2(a, r) * 2).grow(g), INK if g else Color("6d6780"))
				if g: ci.draw_rect(Rect2(c - Vector2(r, a), Vector2(r, a) * 2).grow(g), INK)
			ci.draw_rect(Rect2(c - Vector2(r, a), Vector2(r, a) * 2), Color("6d6780"))
			var d: Vector2 = {Up = Vector2.UP, Down = Vector2.DOWN, Left = Vector2.LEFT, Right = Vector2.RIGHT}[b]
			var m := c + d * (r + a) / 2
			var h := Vector2(a, (r - a) / 2) if d.x == 0 else Vector2((r - a) / 2, a)
			ci.draw_rect(Rect2(m - h, h * 2), Color("ffb81c"))
		"LB", "RB":
			var o := PackedVector2Array([c + Vector2(-w / 2, r * .7), c + Vector2(-w / 2, -r * .2), c + Vector2(-w * .28, -r * .75), c + Vector2(w / 2, -r * .75), c + Vector2(w / 2, r * .7)])
			if b == "RB": for i in o.size(): o[i].x = 2 * c.x - o[i].x
			ci.draw_colored_polygon(o, Color("4a4560"))
			var ring := o.duplicate()
			ring.append(o[0])
			ci.draw_polyline(ring, INK, l * 1.2, true)
			text(ci, {ps = b[0] + "1", nin = b[0]}.get(kind, b), c + Vector2(0, r * .02), int(size * .85), CREAM, body())
		"Start", "Back":
			for g in [3.0, 0.0]:
				var col := INK if g else Color("4a4560")
				for d in [-1, 1]: ci.draw_circle(c + Vector2(d * (w / 2 - r * .72), 0), r * .72 + g, col, true, -1, true)
				ci.draw_rect(Rect2(c - Vector2(w / 2 - r * .72, r * .72 + g), Vector2(w - r * 1.44, r * 1.44 + g * 2)), col)
			if kind == "nin":
				ci.draw_line(c - Vector2(r * .42, 0), c + Vector2(r * .42, 0), CREAM, l * 1.3)
				if b == "Start": ci.draw_line(c - Vector2(0, r * .42), c + Vector2(0, r * .42), CREAM, l * 1.3)
			elif b == "Start": for i in 3: ci.draw_line(c + Vector2(-r * .42, (i - 1) * r * .34), c + Vector2(r * .42, (i - 1) * r * .34), CREAM, l)
			elif kind == "ps": for i in 3: ci.draw_line(c + Vector2((i - 1) * r * .4, -r * .12), c + Vector2((i - 1) * r * .62, -r * .45), CREAM, l, true)
			else:
				ci.draw_rect(Rect2(c + Vector2(-r * .5, -r * .42), Vector2(r * .62, r * .5)), CREAM, false, l * .8)
				ci.draw_rect(Rect2(c + Vector2(-r * .12, -r * .1), Vector2(r * .62, r * .5)), CREAM)
		_: return _key(ci, b, at, size)
	return w

## Small words straight on the scene, with an outline to keep them readable.
static func small(ci: CanvasItem, s: String, at: Vector2, fs := 17) -> void:
	var f := body()
	var o := Words.t(s)
	ci.draw_string_outline(f, at + Vector2(0, (f.get_ascent(fs) - f.get_descent(fs)) * .5), o, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 7, INK)
	text(ci, s, at, fs, CREAM, f, 0)

## Where you are in what you are playing, top right: "Round 3 of 7". The last one is lit up.
static func corner(ci: Control, s: String, last := false) -> void:
	var w := body().get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x + 34
	cut(ci, Rect2(ci.size.x - w - 18, 18, w, 38), Color("ffc53d") if last else CREAM, 1, 4)
	text(ci, s, Vector2(ci.size.x - w / 2 - 18, 37), 19, INK, body())

## The sign at the top of every game: one place, one shape, one colour. A second line hangs under it.
## `top` is the game's sign: while a clock is running, its glass stands in the sign after the words.
static func sign_(ci: Control, s: String, under := "", top := {}, c := Color("0b4a58")) -> void:
	var on := Dress.timed(top)
	if s == "" and not on: return
	var g := clock_w(top.left, top.most) if on else 0.0
	var gap := 20.0 if on and s != "" else 0.0
	var f := fit(s, 46, minf(680, ci.size.x - 560) - g - gap)
	var tw := 0.0 if s == "" else display().get_string_size(Words.t(s), HORIZONTAL_ALIGNMENT_LEFT, -1, f).x
	var w := tw + gap + g + (76 if s != "" else 48)
	var mid := ci.size.x / 2
	if under != "":
		var uw := body().get_string_size(Words.t(under), HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x + 44
		cut(ci, Rect2(mid - uw / 2, 86, uw, 42), CREAM, 2, 4)
		text(ci, under, Vector2(mid, 109), 20, INK, body())
	cut(ci, Rect2(mid - w / 2, 18, w, 74), c, 1, 5)
	if s != "": text(ci, s, Vector2(mid - (gap + g) / 2, 55), f, CREAM)
	if on: clock(ci, Vector2(mid + (tw + gap) / 2, 55), top.left, top.most)

# ---------- time, told in drinks ----------
## A long wait is a pint going down, with the seconds beside it. A short one is shots, knocked back one a second.
static func _shots_of(_left: float, most: float) -> int: return roundi(most) if most <= 6.5 and most > 2.4 else 0

static func _secs_w(most: float) -> float: return display().get_string_size("0".repeat(maxi(1, str(ceili(most)).length())), HORIZONTAL_ALIGNMENT_LEFT, -1, 46).x

static func clock_w(left: float, most: float, k := 1.0) -> float:
	var n := _shots_of(left, most)
	return (n * 31.0 if n else 54.0 + _secs_w(most)) * k

## Centred on c. 58 high at normal size.
static func clock(ci: CanvasItem, c: Vector2, left: float, most: float, k := 1.0) -> void:
	var n := _shots_of(left, most)
	if n:
		shots(ci, c, left * n / most, n, k)
		return
	var low := left <= minf(10, most * .3)
	var w := clock_w(left, most, k)
	pint(ci, c + Vector2(-w / 2 + 21 * k, 0), clampf(left / maxf(most, .01), 0, 1), low, k)
	# the number is centred in its own space, so it does not shuffle about as it counts
	var beat := 1 + .16 * pow(fmod(left, 1.0), 3) if low and left > 0 else 1.0
	var s := str(ceili(left))
	var fs := int(46 * k * beat)
	var at := c + Vector2(w / 2 - _secs_w(most) * k / 2, 0)
	var f := display()
	var o := at + Vector2(-f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x / 2, (f.get_ascent(fs) - f.get_descent(fs)) * .5)
	ci.draw_string_outline(f, o, s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, int(9 * k), INK)
	ci.draw_string(f, o, s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color("ffc53d") if low else CREAM)

## How wide a pint is, from its rim at 0 to its foot at 1. It bulges under the rim, like the ones in a pub.
static func _pint_w(v: float) -> float: return lerpf(18.5, 13.2, v) + 2.4 * exp(-pow((v - .24) / .12, 2))

## The part of a pint between two heights, round at both ends. `e` grows it all round.
static func _pint(v0: float, v1: float, e := 0.0) -> PackedVector2Array:
	var p := PackedVector2Array()
	var y := func(v: float) -> float: return lerpf(-26, 25, v)
	var w0 := _pint_w(v0) + e
	var w1 := _pint_w(v1) + e
	for i in 13: p.append(Vector2(-cos(i * PI / 12) * w0, y.call(v0) - e - sin(i * PI / 12) * w0 * .16))
	for i in range(1, 9): p.append(Vector2(_pint_w(lerpf(v0, v1, i / 9.0)) + e, y.call(lerpf(v0, v1, i / 9.0))))
	for i in 13: p.append(Vector2(cos(i * PI / 12) * w1, y.call(v1) + e + sin(i * PI / 12) * w1 * .16))
	for i in range(1, 9): p.append(Vector2(-_pint_w(lerpf(v1, v0, i / 9.0)) - e, y.call(lerpf(v1, v0, i / 9.0))))
	return p

## A pint, `u` full. Everything about it is drawn: the thick foot, bubbles, a head that rides down, the rim and the light.
static func pint(ci: CanvasItem, c: Vector2, u: float, low := false, k := 1.0) -> void:
	var t := Time.get_ticks_msec() / 1000.0
	ci.draw_set_transform(c, sin(t * 9) * .06 if low and u > 0 else 0.0, Vector2.ONE * k)
	ci.draw_colored_polygon(_pint(0, 1, 3.4 if k < 2 else 2.4), INK)
	ci.draw_colored_polygon(_pint(0, 1), Color("a9d9d2"))
	ci.draw_colored_polygon(_oval(Vector2(0, -26), 17.6, 2.9), Color("86c0ba"))
	# a heavy foot, with the light caught in it
	ci.draw_colored_polygon(_pint(.9, 1), Color("eefaf5"))
	ci.draw_colored_polygon(PackedVector2Array([Vector2(4, 22.4), Vector2(12.4, 20.8), Vector2(12.2, 25.4), Vector2(7, 27)]), Color("8cc6c0"))
	if u > .01:
		var v := lerpf(.86, .13, u)
		var y := lerpf(-26, 25, v)
		var w := _pint_w(v) - 1.4
		var beer := PackedVector2Array()
		var dark := PackedVector2Array()
		for i in 10: beer.append(Vector2(-_pint_w(lerpf(.9, v, i / 9.0)) + 1.4, lerpf(-26, 25, lerpf(.9, v, i / 9.0))))
		for i in 10:
			var h := lerpf(v, .9, i / 9.0)
			beer.append(Vector2(_pint_w(h) - 1.4, lerpf(-26, 25, h)))
			dark.append(Vector2(_pint_w(h) - 1.4, lerpf(-26, 25, h)))
		for i in 11: beer.append(Vector2(cos(i * PI / 10) * (_pint_w(.9) - 1.4), lerpf(-26, 25, .9) + sin(i * PI / 10) * 1.8))
		for i in 10: dark.append(Vector2((_pint_w(lerpf(.9, v, i / 9.0)) - 1.4) * .46, lerpf(-26, 25, lerpf(.9, v, i / 9.0)) + 1.4))
		ci.draw_colored_polygon(beer, Color("ff6a13") if low else Color("ffb81c"))
		if v < .84: ci.draw_colored_polygon(dark, Color("d8420c") if low else Color("ee8d10"))
		# bubbles, on their way up
		for i in 4:
			var rise := fmod(t * .34 + i * .27, 1.0)
			var by := lerpf(17.5, y + 6, rise)
			if by > y + 5 and 17.5 - y > 9: ci.draw_circle(Vector2([-7.5, 1.5, -2.6, 4.6][i] + sin(t * 3 + i * 2) * .6, by), [1.3, 1.0, 1.0, 1.3][i], Color("ffe9a8"))
		# the head: thick, with a lumpy top and a scalloped edge
		ci.draw_colored_polygon(_oval(Vector2(0, y + 1.4), w, w * .2), Color("e9cf9a"))
		ci.draw_rect(Rect2(-w, y - 3.6, w * 2, 4.6), Color("fff6e0"))
		ci.draw_colored_polygon(_oval(Vector2(0, y + .6), w, w * .18), Color("fff6e0"))
		for q in [[-.62, 4.6], [-.12, 5.6], [.42, 5.0], [.78, 3.4]]: ci.draw_circle(Vector2(q[0] * w, y - 3.4), q[1], Color("fffdf4"))
		ci.draw_circle(Vector2(.5 * w, y - 2.2), 2.0, Color("f0dcae"))
	# a bright rim all the way round, and two long gleams down the side
	var r := _oval(Vector2(0, -26), 18.7, 3.5)
	var hole := _oval(Vector2(0, -26), 16.8, 2.1)
	for i in 28: if i < 15 or u < .93: ci.draw_colored_polygon(PackedVector2Array([r[i], r[(i + 1) % 28], hole[(i + 1) % 28], hole[i]]), Color("f4fffb"))
	ci.draw_colored_polygon(PackedVector2Array([Vector2(-15.8, -16), Vector2(-12.4, -15.6), Vector2(-9.6, 14), Vector2(-11.8, 13.4)]), Color(1, 1, 1, .7))
	ci.draw_colored_polygon(PackedVector2Array([Vector2(-10.4, -15.2), Vector2(-9.0, -15.1), Vector2(-7.9, 2), Vector2(-8.9, 1.9)]), Color(1, 1, 1, .5))
	ci.draw_set_transform(Vector2.ZERO)

## How drunk somebody is: a mug that fills up a drink at a time.
static func mug(ci: CanvasItem, c: Vector2, u: float, n: int, k := 1.0) -> void:
	var t := Time.get_ticks_msec() / 1000.0
	var near := u < 1 and u > 0 and roundi((1 - u) * n) <= 1
	ci.draw_set_transform(c, sin(t * 10) * .08 if near else 0.0, Vector2.ONE * k)
	ci.draw_arc(Vector2(17, 0), 11, -PI / 2, PI / 2, 20, INK, 12, true)
	ci.draw_arc(Vector2(17, 0), 11, -PI / 2, PI / 2, 20, Color("bfe3dc"), 5, true)
	ci.draw_style_box(_box(INK, 6), Rect2(-20, -25, 40, 50))
	ci.draw_style_box(_box(Color("bfe3dc"), 3), Rect2(-16, -21, 32, 42))
	if u > 0:
		var y := lerpf(21, -21, u)
		ci.draw_rect(Rect2(-16, y, 32, 21 - y), Color("f03a22") if near or u >= 1 else Color("ff8a1f"))
		ci.draw_rect(Rect2(-16, y, 32, minf(5, 21 - y)), CREAM)
	for i in range(1, n): ci.draw_line(Vector2(-16, lerpf(21, -21, i / float(n))), Vector2(-7, lerpf(21, -21, i / float(n))), INK, 2.4)
	ci.draw_set_transform(Vector2.ZERO)

## The outline of a shot glass between two heights: straight sides, and round at both ends where you see the circle.
## `e` grows it all round.
static func _tumbler(y0: float, y1: float, e := 0.0, up := true) -> PackedVector2Array:
	var p := PackedVector2Array()
	var a := lerpf(12, 8.6, (y0 + 16) / 32) + e
	var b := lerpf(12, 8.6, (y1 + 16) / 32) + e
	for i in 15: p.append(Vector2(-cos(i * PI / 14) * a, y0 - e * .8 - sin(i * PI / 14) * a * .2 * (1 if up else -1)))
	for i in 15: p.append(Vector2(cos(i * PI / 14) * b, y1 + e * .8 + sin(i * PI / 14) * b * .2))
	return p

static func _oval(c: Vector2, rx: float, ry: float) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in 28: p.append(c + Vector2(cos(i * TAU / 28) * rx, sin(i * TAU / 28) * ry))
	return p

## One shot glass, filled from 0 to 1. Everything about it is drawn: the thick foot, the drink, the rim and the light on it.
static func shot(ci: CanvasItem, u: float, ink := 2.2) -> void:
	ci.draw_colored_polygon(_tumbler(-16, 14, ink), INK)
	ci.draw_colored_polygon(_tumbler(-16, 14), Color("a9d9d2"))
	# the far wall, seen through the glass
	ci.draw_colored_polygon(_oval(Vector2(0, -16), 11.4, 2.3), Color("86c0ba"))
	# a heavy foot, with the light caught in it
	ci.draw_colored_polygon(_tumbler(8.4, 14, 0, false), Color("eefaf5"))
	ci.draw_colored_polygon(PackedVector2Array([Vector2(3.0, 10.6), Vector2(8.6, 9.8), Vector2(8.3, 14.2), Vector2(5.4, 15.2)]), Color("8cc6c0"))
	ci.draw_colored_polygon(PackedVector2Array([Vector2(-5.6, 11.0), Vector2(-3.4, 11.2), Vector2(-4.0, 15.0), Vector2(-5.8, 14.6)]), Color("bfe6e0"))
	if u > .02:
		var y := lerpf(7.2, -11.6, minf(1, u))
		var w := lerpf(12, 8.6, (y + 16) / 32) - 1.3
		var f := lerpf(12, 8.6, (8.2 + 16) / 32) - 1.3
		var p := PackedVector2Array()
		var d := PackedVector2Array([Vector2(w * .38, y + w * .18)])
		for i in 15: p.append(Vector2(-cos(i * PI / 14) * w, y))
		for i in 15: p.append(Vector2(cos(i * PI / 14) * f, 7.6 + sin(i * PI / 14) * f * .2))
		ci.draw_colored_polygon(PackedVector2Array([Vector2(-w, y), Vector2(w, y)]) + p.slice(15), Color("ff6a13"))
		# the side away from the light
		d = PackedVector2Array([Vector2(w * .42, y), Vector2(w, y), Vector2(f, 7.6), Vector2(f * .75, 8.8), Vector2(f * .34, 9.3)])
		ci.draw_colored_polygon(d, Color("d8420c"))
		ci.draw_colored_polygon(_oval(Vector2(0, y), w, w * .2), Color("ffb347"))
		ci.draw_colored_polygon(_oval(Vector2(-w * .22, y - .1), w * .48, w * .085), Color("ffe0a0"))
	# a bright rim all the way round, and a long gleam down the side
	var r := _oval(Vector2(0, -16), 12.1, 2.75)
	var hole := _oval(Vector2(0, -16), 10.7, 1.65)
	for i in 28: ci.draw_colored_polygon(PackedVector2Array([r[i], r[(i + 1) % 28], hole[(i + 1) % 28], hole[i]]), Color("f4fffb"))
	ci.draw_colored_polygon(PackedVector2Array([Vector2(-9.6, -11.6), Vector2(-7.2, -11.2), Vector2(-5.9, 5.2), Vector2(-7.5, 4.6)]), Color(1, 1, 1, .72))
	ci.draw_colored_polygon(PackedVector2Array([Vector2(-5.9, -11.0), Vector2(-5.1, -10.9), Vector2(-4.5, -1.5), Vector2(-5.1, -1.6)]), Color(1, 1, 1, .5))

## `left` is counted in glasses. Each one drains, then slams down empty.
static func shots(ci: CanvasItem, c: Vector2, left: float, n: int, k := 1.0) -> void:
	for i in n:
		var u := left - (n - 1 - i)
		var over := clampf(-u / .3, 0, 1) if u < 0 else 0.0
		var x := (i - (n - 1) / 2.0) * (31 if k < 2 else 36)
		var p := c + Vector2(x, 1 - sin(over * PI) * 13) * k
		# the one being drunk stands up a little and tips back
		var on := u > 0 and u <= 1
		var tip := sin(clampf(1 - u, 0, 1) * PI) * -.16 if on and k > 2 else 0.0
		if k > 2:
			ci.draw_set_transform(c + Vector2(x, 19.5) * k, 0, Vector2.ONE * k)
			ci.draw_colored_polygon(_oval(Vector2.ZERO, 11 - sin(over * PI) * 4, 2.2 - sin(over * PI) * .8), Color(INK, .28))
		ci.draw_set_transform(p, PI * smoothstep(0, 1, over) + tip, Vector2.ONE * k * (1.12 if on else 1.0))
		shot(ci, clampf(u, 0, 1), 3.2 if k < 2 else 1.7)
		# the last drops fly off as it turns over
		if k > 2 and over > 0 and over < 1: for q in [[-9, -13, 1.7], [2, -18, 1.3], [11, -11, 1.5]]:
			ci.draw_set_transform(c + Vector2(x + q[0] * (.5 + over), q[1] * (.6 + 1.6 * over - 1.4 * over * over)) * k, 0, Vector2.ONE * k)
			ci.draw_circle(Vector2.ZERO, q[2] + 1.0, INK, true, -1, true)
			ci.draw_circle(Vector2.ZERO, q[2], Color("ff8a1f"), true, -1, true)
	ci.draw_set_transform(Vector2.ZERO)

## One line of help on a dark strip, centred at a height.
static func strip(ci: Control, s: String, y: float) -> void:
	var w := minf(ci.size.x - 30, body().get_string_size(Words.t(s), HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x + 44)
	cut(ci, Rect2(ci.size.x / 2 - w / 2, y - 21, w, 42), Color("0b4a58"), 1, 3)
	text(ci, s, Vector2(ci.size.x / 2, y), fit(s, 22, w - 36, body()), CREAM, body())

## The controls while you play, down the top left corner.
static func legend(ci: Control, list: Array, y := 30.0) -> void:
	if not G.opt.keys: return
	for k in list:
		var w := 0.0
		for c in Mini.caps(k): w += keycap(ci, c, Vector2(18 + w, y), 16) + 6
		small(ci, k[2], Vector2(20 + w, y))
		y += 40

## A see-through pad in the top right corner that always says what each way does. Under the round tag. Words go left, right, up, down.
static func pad(ci: Control, say: Array, w := 118.0) -> void:
	var c := Vector2(ci.size.x - w - 72, 150)
	var arm := func(e: float) -> PackedVector2Array:
		var a := 17.0 + e
		var b := 50.0 + e
		return PackedVector2Array([Vector2(-a, -b), Vector2(a, -b), Vector2(a, -a), Vector2(b, -a), Vector2(b, a), Vector2(a, a), Vector2(a, b), Vector2(-a, b), Vector2(-a, a), Vector2(-b, a), Vector2(-b, -a), Vector2(-a, -a)])
	ci.draw_set_transform(c)
	ci.draw_colored_polygon(arm.call(4.0), Color(INK, .7))
	ci.draw_colored_polygon(arm.call(0.0), Color(CREAM, .5))
	for i in 4:
		ci.draw_set_transform(c + [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN][i] * 33, [PI, 0.0, -PI / 2, PI / 2][i])
		ci.draw_colored_polygon(PackedVector2Array([Vector2(10, 0), Vector2(-6, -10), Vector2(-6, 10)]), Color(INK, .9 if say[i] != "" else .25))
	ci.draw_set_transform(Vector2.ZERO)
	for i in 4:
		if say[i] == "": continue
		var f := fit(say[i], 21, w if i < 2 else w * 2, body())
		var tw := body().get_string_size(Words.t(say[i]), HORIZONTAL_ALIGNMENT_LEFT, -1, f).x
		small(ci, say[i], c + [Vector2(-62 - tw, 0), Vector2(62, 0), Vector2(-tw / 2, -68), Vector2(-tw / 2, 68)][i], f)

## What to press in a menu, along the bottom right.
static func hints(ci: Control, list: Array) -> void:
	var f := body()
	var x := ci.size.x - 20
	for q in range(list.size() - 1, -1, -1):
		var k: Array = list[q]
		var w := f.get_string_size(Words.t(k[2]), HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x
		var at := Vector2(x - w, ci.size.y - 24)
		small(ci, k[2], at)
		var c: String = G.icon(k[1]) if G.pad() and k[1] != "" else k[0]
		var kw := capw(c, 16)
		keycap(ci, c, Vector2(at.x - kw - 8, at.y), 16)
		x = at.x - kw - 28

## A name tag for a rival you know.
static func who(p: Dictionary) -> String: return ("Player %d" % (p.hand + 1) if G.duo else "You") if p.human else "Bot" if p.get("owner", 0) == 0 else "P%d" % (p.slot + 1)

static func layer(par: Node) -> Control:
	var l := CanvasLayer.new()
	par.add_child(l)
	var c := Control.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_child(c)
	return c
