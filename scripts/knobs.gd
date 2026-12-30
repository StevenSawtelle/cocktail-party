class_name Knobs extends Control
## F7 in a mini game: the numbers behind it, to try things out. The host's numbers count for everyone.
const ROW := 41.0
const SEEN := 10
var id := ""
var rows := []
var cur := 0               ## a row, or one of the buttons after the last row
var from := 0
var b := []
var again := false         ## can this game start over
var wait := 0.0
var drag := -1

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	id = N.game._id()
	rows = Tune.rows(id)
	again = N.host and not N.game.embedded
	var l := [["Keep playing", G.toggle_pause]]
	if again: l.append(["Start over", _again])
	if N.host: l.append(["All back to normal", _reset])
	for q in l:
		var n := Btn.make(self, q[0], Vector2.ZERO, Vector2(270, 58), q[1], b.size(), 26)
		n.focus_mode = FOCUS_NONE
		b.append(n)

func _again() -> void: G.start_over()

func _reset() -> void:
	Tune.reset(id)
	N.share_tune()

func _change(i: int, v: float) -> void:
	if not N.host: return
	var q: Array = rows[i]
	var old := Tune.at(id, q[0])
	Tune.put(id, q[0], v)
	if Tune.at(id, q[0]) == old: return
	G.sfx("blip")
	N.share_tune()

func _go(d: int) -> void:
	cur = posmod(cur + d, rows.size() + b.size())
	if cur < rows.size(): from = clampi(from, cur - SEEN + 1, cur)
	G.sfx("blip")

func _side(d: int) -> void:
	if cur < rows.size(): _change(cur, Tune.at(id, rows[cur][0]) + d * rows[cur][5])
	else: cur = rows.size() + posmod(cur - rows.size() + d, b.size())

func _input(e: InputEvent) -> void:
	if G.notes: return
	var eat := true
	if e.is_action_pressed("ui_up", true): _go(-1)
	elif e.is_action_pressed("ui_down", true): _go(1)
	elif e.is_action_pressed("ui_left"): _side(-1); wait = .35
	elif e.is_action_pressed("ui_right"): _side(1); wait = .35
	elif e.is_action_pressed("ui_accept"):
		if cur >= rows.size(): b[cur - rows.size()].pressed.emit()
	elif e is InputEventJoypadButton and e.is_action_pressed("ui_cancel"): G.toggle_pause()
	elif e is InputEventKey and e.pressed and e.physical_keycode == KEY_BACKSPACE:
		if cur < rows.size(): _change(cur, rows[cur][2])
	else: eat = false
	if eat and is_inside_tree(): get_viewport().set_input_as_handled()

func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton:
		if e.button_index == MOUSE_BUTTON_WHEEL_UP and e.pressed: from = maxi(0, from - 1)
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN and e.pressed: from = clampi(from + 1, 0, maxi(0, rows.size() - SEEN))
		elif e.button_index == MOUSE_BUTTON_LEFT:
			drag = -1
			if e.pressed: for i in mini(SEEN, rows.size()): if _row(i).has_point(e.position):
				cur = from + i
				if _bar(i).grow(14).has_point(e.position): drag = cur
	if drag >= 0 and e is InputEventMouse:
		var r := _bar(drag - from)
		_change(drag, lerpf(rows[drag][3], rows[drag][4], clampf((e.position.x - r.position.x) / r.size.x, 0, 1)))

func _process(dt: float) -> void:
	# hold left or right to keep going
	var d := int(Input.is_action_pressed("ui_right")) - int(Input.is_action_pressed("ui_left"))
	wait -= dt
	if d and wait <= 0 and cur < rows.size() and not G.notes:
		wait = .07
		_side(d)
	var c := _card()
	var x := c.get_center().x - (b.size() * 286 - 16) / 2.0
	for i in b.size():
		b[i].position = Vector2(x + i * 286, c.end.y - 80)
		b[i].lit = cur == rows.size() + i
	queue_redraw()

func _card() -> Rect2:
	var h := 222.0 + ROW * mini(SEEN, rows.size())
	return Rect2(size.x / 2 - 480, maxf(6, (size.y - 40 - h) / 2), 960, h)
func _row(i: int) -> Rect2:
	var c := _card()
	return Rect2(c.position.x + 34, c.position.y + 84 + i * ROW, c.size.x - 78, ROW - 6)
func _bar(i: int) -> Rect2:
	var r := _row(i)
	return Rect2(r.position.x + 500, r.get_center().y - 5, 240, 10)

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(Kit.INK, .6))
	var c := _card()
	UI.cut(self, c, UI.CREAM, 1, 6)
	UI.text(self, N.game.info().name + " settings", Vector2(c.get_center().x, c.position.y + 48), 40, UI.INK)
	for i in mini(SEEN, rows.size()):
		var k := from + i
		var q: Array = rows[k]
		var r := _row(i)
		var v := Tune.at(id, q[0])
		var moved := not is_equal_approx(v, q[2])
		if k == cur: UI.cut(self, r.grow(2), Color("ffb81c"), i, 3)
		UI.text(self, q[1], Vector2(r.position.x + 16, r.get_center().y), UI.fit(q[1], 21, 465, UI.body()), UI.INK, UI.body(), 0)
		var a := _bar(i)
		var u := inverse_lerp(q[3], q[4], v)
		draw_rect(a.grow(2), UI.INK)
		draw_rect(a, Color("c9b8a0"))
		draw_rect(Rect2(a.position, Vector2(a.size.x * u, a.size.y)), Color("f03a22") if moved else Color("0b8f86"))
		# a notch marks where it normally is
		var m := a.position.x + a.size.x * inverse_lerp(q[3], q[4], q[2])
		draw_rect(Rect2(m - 1.5, a.position.y - 6, 3, a.size.y + 12), UI.INK)
		draw_circle(Vector2(a.position.x + a.size.x * u, a.get_center().y), 10, UI.INK, true, -1, true)
		draw_circle(Vector2(a.position.x + a.size.x * u, a.get_center().y), 7, UI.CREAM, true, -1, true)
		UI.text(self, Tune.say(q, v), Vector2(r.end.x - 14, r.get_center().y), 21, Color("b3200c") if moved else UI.INK, UI.body(), 2)
	if rows.size() > SEEN:
		var h := ROW * SEEN - 6
		var x := c.end.x - 34
		draw_rect(Rect2(x, c.position.y + 84, 6, h), Color(UI.INK, .25))
		draw_rect(Rect2(x, c.position.y + 84 + h * from / rows.size(), 6, h * SEEN / rows.size()), UI.INK)
	var s := "The host chooses these for everyone" if not N.host else "Everyone online gets these too" if N.on else ""
	if cur < rows.size():
		var q: Array = rows[cur]
		s = "Normally %s." % Tune.say(q, q[2]) + (("  Shows after Start over." if again else "  Shows the next time this game is played.") if q.size() > 7 else "  Changes right away.") + ("  " + s if s else "")
	UI.text(self, s, Vector2(c.get_center().x, c.end.y - 106), 19, Color("8f1030"), UI.body())
	UI.hints(self, [["Up, Down", "Stick", "Choose"], ["Left, Right", "", "Change"], ["Backspace", "", "Back to normal"], ["F7", "B", "Close"]])
