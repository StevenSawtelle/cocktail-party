class_name Table extends Arena
## Shared by games where players take turns choosing. One set of controls: arrows and Space, or the mouse.
var opts := []           ## {at, size, text}. Only drawn here when there is text
var cur := 0
var turn_ := -1
var spread := false      ## the choices are places, not a row of buttons
var _got := -1
var _since := 0.0

func _init() -> void: keep = false     # everyone has a seat

## Wait for this player to choose one. If they take too long, whatever is lit is chosen.
func choose(list: Array, start := 0, most := 9.0) -> int:
	opts = list
	cur = clampi(start, 0, list.size() - 1)
	_got = -1
	_since = 0
	while _got < 0 and _since < most:
		await get_tree().process_frame
		if not G._pause: _since += get_process_delta_time()
	var r := _got if _got >= 0 else cur
	opts = []
	return r

## Whose choice it is. With two of you at one computer only their own keys count.
func asker() -> Dictionary: return S[turn_] if turn_ >= 0 else me

func _unhandled_input(e: InputEvent) -> void:
	var p: Dictionary = asker().p
	if opts.is_empty() or _since < .15 or swept() or G._pause: return
	if spread:
		for q in [["ui_left", Vector2.LEFT], ["ui_right", Vector2.RIGHT], ["ui_up", Vector2.UP], ["ui_down", Vector2.DOWN]]:
			if G.did(p, e, q[0]):
				_seek(q[1])
				return
	if G.did(p, e, "ui_left") or G.did(p, e, "ui_up"): _shift(-1)
	elif G.did(p, e, "ui_right") or G.did(p, e, "ui_down"): _shift(1)
	elif G.did(p, e, "ui_accept"): _take(cur)
	elif e is InputEventMouse and G.mouse(p):
		for i in opts.size():
			var o: Dictionary = opts[i]
			if not Rect2(o.at - o.size / 2, o.size).has_point(e.position): continue
			if cur != i:
				cur = i
				G.sfx("blip")
			if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT: _take(i)

## Choices laid out all over the table: press toward the one you want.
func _seek(v: Vector2) -> void:
	var best := 9999.0
	var to := cur
	for i in opts.size():
		if i == cur: continue
		var d: Vector2 = opts[i].at - opts[cur].at
		var fwd := d.dot(v)
		if fwd < 6: continue
		var far := fwd + absf(d.dot(Vector2(-v.y, v.x))) * 2.2
		if far < best:
			best = far
			to = i
	if to != cur:
		cur = to
		G.sfx("blip")

func _shift(d: int) -> void:
	cur = posmod(cur + d, opts.size())
	G.sfx("blip")

func _take(i: int) -> void:
	_got = i
	G.sfx("pick")

func extra() -> void:
	for i in opts.size():
		var o: Dictionary = opts[i]
		if not o.has("text"): continue
		var on_: bool = i == cur
		var r := Rect2(o.at - o.size / 2, o.size).grow(5 if on_ else 0)
		UI.cut(ui, r, Color("ffb81c") if on_ else UI.CREAM, i, 6 if on_ else 4)
		var two: bool = o.get("sub", "") != ""
		UI.text(ui, o.text, r.get_center() - Vector2(0, 11 if two else 0), UI.fit(o.text, 28, r.size.x - 24), UI.INK)
		if two: UI.text(ui, o.sub, r.get_center() + Vector2(0, 17), 17, UI.INK, UI.body())

## Whoever drinks gets a spotlight and a big tag, so nobody has to ask.
func wet(list: Array, since: float) -> void:
	var u := now - since
	for q in list:
		var s: Dictionary = q[0]
		var k := minf(1, u * 6) * (1 + .35 * exp(-u * 9))
		var c := at(spot(s) + Vector3(0, 1.35, 0))
		var r := (86 + sin(now * 9) * 4) * k
		ui.draw_arc(c, r, 0, TAU, 56, UI.INK, 20, true)
		ui.draw_arc(c, r, 0, TAU, 56, Color("ffd84a"), 11, true)
		var b := Vector2(clampf(c.x, 112, ui.size.x - 112), maxf(c.y - 122, 120))
		# somebody in the front row: beside them, so it never covers whoever is behind
		if c.y > ui.size.y * .5: b = Vector2(clampf(c.x + (190 if c.x < 330 or c.x > ui.size.x / 2 and c.x < ui.size.x - 330 else -190), 112, ui.size.x - 112), c.y)
		UI.cut(ui, Rect2(b - Vector2(100, 40) * k, Vector2(200, 80) * k), Color("f03a22"), s.p.slot, 6)
		if k < .9: continue
		# a full glass, and what it is for
		var g := b + Vector2(-68, 0)
		ui.draw_colored_polygon(PackedVector2Array([g + Vector2(-19, -26), g + Vector2(19, -26), g + Vector2(14, 26), g + Vector2(-14, 26)]), UI.INK)
		ui.draw_colored_polygon(PackedVector2Array([g + Vector2(-15, -22), g + Vector2(15, -22), g + Vector2(11, 22), g + Vector2(-11, 22)]), UI.CREAM)
		ui.draw_colored_polygon(PackedVector2Array([g + Vector2(-13.5, -11), g + Vector2(13.5, -11), g + Vector2(11, 22), g + Vector2(-11, 22)]), Color("ffb81c"))
		UI.text(ui, "+%d" % q[2] if s.get("few", false) else "Drinks %d" % q[2], b + Vector2(24, -12), 29, UI.CREAM)
		UI.text(ui, q[1], b + Vector2(24, 18), UI.fit(q[1], 19, 130, UI.body()), UI.CREAM, UI.body())

# nobody walks about, so there is nothing to send
func pack(_s: Dictionary) -> Array: return []
func _ghost(_s: Dictionary, _dt: float) -> void: pass
