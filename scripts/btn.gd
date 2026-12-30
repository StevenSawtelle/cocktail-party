class_name Btn extends Button
## A paper sign you can press. Works with mouse, keyboard and controller.
var fs := 34
var k := 0
var glow := 0.0
var way := 0              ## -1 or 1 draws a plain arrow instead of words
var pad := 0.0            ## room kept free at each side
var face := Callable()    ## draws what is on the button, in place of words
var bare := false        ## just the arrow, no paper behind it
var tick := -1            ## 0 or 1 draws a box to tick
var home := false         ## the way back: a small arrow before the word
var lit := false         ## stays yellow: the one that is switched on
var bg := UI.CREAM
var on_bg := Color("ffb81c")

static func make(par: Node, s: String, pos: Vector2, size_: Vector2, cb: Callable, shape := 0, font := 34) -> Btn:
	var b := Btn.new()
	b.text = s
	b.fs = font
	b.k = shape
	b.position = pos
	b.size = size_
	b.pivot_offset = size_ / 2
	b.focus_mode = Control.FOCUS_ALL
	for n in ["normal", "hover", "pressed", "focus", "disabled", "hover_pressed"]: b.add_theme_stylebox_override(n, StyleBoxEmpty.new())
	for n in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_disabled_color", "font_hover_pressed_color"]: b.add_theme_color_override(n, Color.TRANSPARENT)
	b.add_theme_font_size_override("font_size", 8)
	b.pressed.connect(func(): G.sfx("pick"); cb.call())
	b.mouse_entered.connect(func(): if not b.disabled and b.focus_mode == Control.FOCUS_ALL: b.grab_focus())
	b.focus_entered.connect(func(): G.sfx("blip"))
	par.add_child(b)
	return b

## The way back, always in the top left corner. Esc and B do the same, so it is only for the mouse.
static func back(par: Node, cb: Callable, s := "Back") -> Btn:
	var b := make(par, s, Vector2(20, 20), Vector2(136, 50), cb, 1, 25)
	b.focus_mode = Control.FOCUS_NONE
	b.home = true
	return b

## A page turned with Q and E or the shoulder buttons: -1, 1, or 0 for anything else.
static func page(e: InputEvent) -> int:
	if e is InputEventKey and e.pressed and not e.echo:
		if e.physical_keycode in [KEY_Q, KEY_PAGEUP]: return -1
		if e.physical_keycode in [KEY_E, KEY_PAGEDOWN]: return 1
	if e is InputEventJoypadButton and e.pressed:
		if e.button_index == JOY_BUTTON_LEFT_SHOULDER: return -1
		if e.button_index == JOY_BUTTON_RIGHT_SHOULDER: return 1
	return 0

## The one button a page is really about.
func main() -> Btn:
	bg = Color("ff8a1f")
	return self

## An arrow at each end. Left and right take one off or add one, and so do the arrows.
func steps(cb: Callable) -> void:
	pad = 28
	for d in [-1, 1]:
		var b := Btn.make(self, "", Vector2(4 if d < 0 else size.x - 40, 11), Vector2(36, size.y - 22), cb.bind(d), 0, 20)
		b.way = d
		b.bare = true
		b.focus_mode = Control.FOCUS_NONE
	gui_input.connect(func(e: InputEvent):
		for q in [["ui_left", -1], ["ui_right", 1]]:
			if e.is_action_pressed(q[0], true):
				accept_event()
				G.sfx("blip")
				cb.call(q[1]))

func _process(dt: float) -> void:
	glow = lerpf(glow, 1.0 if has_focus() or home and is_hovered() else 0.0, minf(1, dt * 14))
	scale = Vector2.ONE * (1 + glow * .07 - (.05 if button_pressed else 0.0))
	rotation = (glow * -.022) * (1 if k % 2 else -1)
	queue_redraw()

func _draw() -> void:
	if not bare: UI.cut(self, Rect2(Vector2.ZERO, size), bg.lerp(on_bg, maxf(glow, .8 if lit else 0.0)) if not disabled else Color("b8563a"), k, 4)
	if face.is_valid():
		face.call(self)
		return
	if way:
		var c := size / 2
		draw_colored_polygon(PackedVector2Array([c + Vector2(-way * 7, -14), c + Vector2(way * 9, 0), c + Vector2(-way * 7, 14)]), UI.INK)
		return
	if tick >= 0:
		var b := Rect2(16, size.y / 2 - 13, 26, 26)
		draw_rect(b, UI.INK)
		draw_rect(b.grow(-4), Color("0f8f89") if tick else UI.CREAM)
		if tick: draw_polyline(PackedVector2Array([b.position + Vector2(6, 13), b.position + Vector2(11, 19), b.position + Vector2(21, 6)]), UI.CREAM, 4.5, true)
		UI.text(self, text, Vector2(52, size.y / 2), UI.fit(text, fs, size.x - 68), UI.INK, null, 0)
		return
	if home:
		draw_colored_polygon(PackedVector2Array([Vector2(16, size.y / 2), Vector2(32, size.y / 2 - 10), Vector2(32, size.y / 2 + 10)]), UI.INK)
		UI.text(self, text, Vector2(42, size.y / 2), UI.fit(text, fs, size.x - 58), UI.INK, null, 0)
		return
	UI.text(self, text, size / 2 - Vector2(2, 0), UI.fit(text, fs, size.x - 34 - pad * 2), UI.INK)
