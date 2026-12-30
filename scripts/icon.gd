class_name Icon
## Small pictures for score cards, so the same thing always looks the same.
static func _poly(ci: CanvasItem, at: Vector2, s: float, p: Array, c, line := 0.0) -> void:
	var l := PackedVector2Array()
	for q in p: l.append(at + Vector2(q[0], q[1]) * s)
	ci.draw_colored_polygon(l, c)
	if line > 0:
		l.append(l[0])
		ci.draw_polyline(l, UI.INK, line, true)

static func coin(ci: CanvasItem, at: Vector2, r: float) -> void:
	ci.draw_circle(at + Vector2(1, 1.5), r + 1, UI.INK, true, -1, true)
	ci.draw_circle(at, r, UI.INK, true, -1, true)
	ci.draw_circle(at, r - 2.4, Color("ffd84a"), true, -1, true)
	ci.draw_arc(at, r * .46, 0, TAU, 20, Color("d9820f"), 2.0, true)

static func shaker(ci: CanvasItem, at: Vector2, r: float) -> void:
	var s := r / 10
	_poly(ci, at, s, [[-6, 10], [6, 10], [8, -3], [-8, -3]], Color("ffb81c"), 2.4)
	_poly(ci, at, s, [[-8, -3], [8, -3], [4, -9], [-4, -9]], Color("ffe08a"), 2.4)
	_poly(ci, at, s, [[-2.6, -9], [2.6, -9], [2.6, -12], [-2.6, -12]], Color("f03a22"), 2.0)

static func glass(ci: CanvasItem, at: Vector2, r: float) -> void:
	var s := r / 10
	_poly(ci, at, s, [[-9, -9], [9, -9], [0, 2]], UI.CREAM, 2.4)
	_poly(ci, at, s, [[-5.4, -5.6], [5.4, -5.6], [0, 1]], Color("f03a22"))
	ci.draw_line(at + Vector2(0, 1) * s, at + Vector2(0, 10) * s, UI.INK, 2.6)
	ci.draw_line(at + Vector2(-6, 10) * s, at + Vector2(6, 10) * s, UI.INK, 2.8)

## A gloved hand with a coin between finger and thumb.
static func _hand(ci: CanvasItem, at: Vector2, s: float, line: float) -> void:
	_poly(ci, at, s, [[-9, 7.6], [-9, 1.4], [-5.4, 1.4], [-5.4, 7.6]], Color("8a4cc4"), line)
	_poly(ci, at, s, [[-5.4, 1.6], [-2.6, -2.6], [.6, -5.6], [4.6, -6.4], [5.4, -4.6], [2.6, -2.8], [4.8, -.6], [7.6, -1.2], [8.2, .8], [5.0, 2.8], [1.6, 3.4], [2.6, 5.0], [.6, 7.0], [-5.4, 7.2]], UI.CREAM, line)
	ci.draw_circle(at + Vector2(6.6, -3.6) * s, 2.5 * s + line * .5, UI.INK, true, -1, true)
	ci.draw_circle(at + Vector2(6.6, -3.6) * s, 2.5 * s - line * .4, Color("ffd84a"), true, -1, true)

## Something you bought at the snack stand.
static func item(ci: CanvasItem, k: String, at: Vector2, r: float) -> void:
	var s := r / 10
	ci.draw_circle(at, r + 1.5, UI.INK, true, -1, true)
	ci.draw_circle(at, r - .8, UI.CREAM, true, -1, true)
	match k:
		"double":
			for d in [[-3.2, 2.4], [2.8, -2.6]]:
				_poly(ci, at + Vector2(d[0], d[1]) * s, s, [[-3.6, -3.6], [3.6, -3.6], [3.6, 3.6], [-3.6, 3.6]], Color("f03a22"), 1.6)
				ci.draw_circle(at + Vector2(d[0], d[1]) * s, 1.2 * s, UI.CREAM)
		"spill": _poly(ci, at, s, [[0, -6], [1.6, -1.4], [6.6, 2.4], [5, 4.4], [1.4, 1.8], [0, 6], [-1.4, 1.8], [-5, 4.4], [-6.6, 2.4], [-1.6, -1.4]], Color("ffd21f"), 1.6)
		"cab":
			_poly(ci, at, s, [[-7, 3], [-7, -.4], [-4, -1], [-2.6, -4.6], [2.6, -4.6], [4, -1], [7, -.4], [7, 3]], Color("ffb81c"), 1.6)
			for x in [-3.6, 3.6]: ci.draw_circle(at + Vector2(x, 3.4) * s, 2.0 * s, UI.INK, true, -1, true)
		"brolly":
			ci.draw_line(at + Vector2(0, -5) * s, at + Vector2(0, 6) * s, UI.INK, 2.0)
			_poly(ci, at, s, [[-7, 0], [-5.4, -3.6], [0, -6], [5.4, -3.6], [7, 0], [3.5, -1.2], [0, 0], [-3.5, -1.2]], Color("ff6f9c"), 1.6)
		"pick":
			_hand(ci, at + Vector2(-.4, .6) * s, s * .78, 1.6)

## The same things, big enough to look at. `z` is pixels to a unit.
static func goods(ci: CanvasItem, k: String, at: Vector2, z: float) -> void:
	var P := func(p: Array, c, line := 4.5) -> void: _poly(ci, at, z, p, c, line)
	match k:
		"double":
			for q in [[-4.4, 1.6, -.2], [4.2, -1.4, .22]]:
				ci.draw_set_transform(at + Vector2(q[0], q[1]) * z, q[2])
				ci.draw_style_box(UI._box(UI.INK, 10), Rect2(-29, -29, 58, 58))
				ci.draw_style_box(UI._box(Color("a81c2c"), 7), Rect2(-24, -24, 48, 48))
				ci.draw_style_box(UI._box(Color("f03a22"), 7), Rect2(-24, -24, 48, 43))
				for d in ([[-1, -1], [0, 0], [1, 1]] if q[0] < 0 else [[-1, -1], [1, -1], [-1, 1], [1, 1], [0, 0]]): ci.draw_circle(Vector2(d[0] * 12, d[1] * 12 - 2), 4.6, UI.CREAM, true, -1, true)
				ci.draw_set_transform(Vector2.ZERO)
		"spill":
			# a peel, dropped: a stub in the middle and the skin splayed out from it
			P.call([[-1.4, -4.6], [-5.4, -2.6], [-8.6, 2], [-9.6, 6.2], [-7.6, 6.6], [-5.2, 3], [-1.2, .6]], Color("ffc414"))
			P.call([[1.4, -4.6], [5.4, -2.6], [8.6, 2], [9.6, 6.2], [7.6, 6.6], [5.2, 3], [1.2, .6]], Color("ffc414"))
			P.call([[-2, -5], [2, -5], [3.4, -1], [3.2, 3.6], [1.2, 8.2], [-.8, 8], [-2.8, 3.6], [-3.2, -1]], Color("ffe04a"))
			P.call([[-1.7, -8.2], [1.1, -8.6], [2, -5], [-2, -5]], Color("6b3a16"))
			ci.draw_line(at + Vector2(.2, -3) * z, at + Vector2(.3, 5) * z, Color("e8ac14"), 3.5, true)
		"cab":
			P.call([[-2.2, -7.4], [2.2, -7.4], [2.2, -5], [-2.2, -5]], UI.CREAM, 4.0)
			P.call([[-10, 3.6], [-10, -.2], [-5.8, -1], [-3.8, -5], [3.6, -5], [6.2, -1], [10, .2], [10, 3.6]], Color("ffb81c"))
			P.call([[-4.4, -1], [-3, -3.9], [-.4, -3.9], [-.4, -1]], Color("bfe3dc"), 3.0)
			P.call([[.6, -1], [.6, -3.9], [3, -3.9], [4.6, -1]], Color("bfe3dc"), 3.0)
			for i in 8: ci.draw_rect(Rect2(at + Vector2(-8 + i * 2, .4 + (i % 2) * .8) * z, Vector2(2, .8) * z), UI.INK)
			for x in [-5.6, 5.6]:
				ci.draw_circle(at + Vector2(x, 4) * z, 2.7 * z, UI.INK, true, -1, true)
				ci.draw_circle(at + Vector2(x, 4) * z, 1.2 * z, UI.CREAM, true, -1, true)
		"brolly":
			# a paper one, straight out of a drink
			ci.draw_line(at + Vector2(0, -6) * z, at + Vector2(0, 9) * z, UI.INK, 7.0, true)
			ci.draw_line(at + Vector2(0, -6) * z, at + Vector2(0, 8.7) * z, Color("e8b070"), 3.0, true)
			P.call([[-10, .6], [-8, -4], [-4, -7.4], [0, -8.4], [4, -7.4], [8, -4], [10, .6], [6.6, -.9], [3.3, .6], [0, -.9], [-3.3, .6], [-6.6, -.9]], Color("ff6f9c"))
			P.call([[0, -8.4], [-2.4, -5], [-3.3, .6], [0, -.9], [3.3, .6], [2.4, -5]], UI.CREAM, 3.0)
			ci.draw_circle(at + Vector2(0, -8.6) * z, 1.1 * z, UI.INK, true, -1, true)
		"pick":
			# a hand closing on a tip
			_hand(ci, at + Vector2(-.6, 1.2) * z, z, 4.5)
