class_name Options extends Control
## Every setting, in one place. The same page opens from the main menu and from the game menu.
## Tabs along the top, one setting to a row: up and down choose it, left and right change it, and it saves itself.
const ROW := 46.0
const LEVEL := ["Off", "10%", "20%", "30%", "40%", "50%", "60%", "70%", "80%", "90%", "100%"]
static var tab := 0        ## the one you looked at last
var cur := 0
var rows := []
var b_: Array[Btn] = []
var back: Btn
var t := 0.0

## [setting, its name, "slide", "pick" or "do", the choices, what it does]. A choice list of two is off and on.
static func pages() -> Array:
	var onoff := ["Off", "On"]
	var l := [
		["Sound", [
			["master", "Overall volume", "slide", LEVEL, "Everything you hear"],
			["tune", "Music", "slide", LEVEL, "The band"],
			["fx", "Sound effects", "slide", LEVEL, "Dice, glasses and crashes"],
			["vox", "Host voice", "slide", LEVEL, "Your host for the evening"],
			["song", "Song", "pick", ["A mix"] + G.SONGS.map(func(q): return q[1]), "A mix plays a different song each game. Or pick one to hear all night"],
			["away", "Sound in the background", "pick", onoff, "Keep playing sound when you switch to another window"]]],
		["Screen", [
			["full", "Full screen", "pick", onoff, "Fill the whole screen"],
			["turn", "Page turn", "pick", ["Paper", "Fade", "None"], "How one page changes to the next. Fade is easier on the eyes"],
			["shake", "Camera shake", "pick", onoff, "A knock of the camera when something lands hard"],
			["smooth", "Smooth edges", "pick", ["Off", "Low", "High"], "Turn this down if the game is not running smoothly"],
			["rate", "Frame limit", "pick", ["Screen", "30", "60", "120"], "A lower limit keeps a laptop cooler"],
			["fps", "Show frame rate", "pick", onoff, "A small number in the corner"]]],
		["Game", [
			["clean", "Drinks menu", "pick", ["Cocktails", "Mocktails"], "Mocktails swaps every mention of alcohol for something softer"],
			["bots", "Bots", "pick", G.BOTS, "How well the computer plays"],
			["limit", "Drink limit", "pick", G.LIMITS.map(func(n): return str(n)), "After this many drinks in a night it is water"],
			["who1", "Winner drinks", "pick", onoff, "Who takes a drink after a mini game"],
			["who2", "Loser drinks", "pick", onoff, "Who takes a drink after a mini game"],
			["who4", "Beaten by a bot drinks", "pick", onoff, "Who takes a drink after a mini game"],
			["learn", "Practice first", "pick", onoff, "Try each mini game on its postcard before it counts"]]],
		["Controls", [
			["keys", "Show controls", "pick", onoff, "What to press, in the corner during a game"],
			["mouse", "Steer with the mouse", "pick", onoff, "Walk and aim toward the pointer in the games where that works. Keys still work too"],
			["", "Phones as controllers", "do", func(): G.close_sheet(); G.phone_card(), "Everyone without a controller can play with their phone"],
			["buzz", "Controller rumble", "pick", onoff, "A bump in your hands when something hits you"]]]]
	var more := [["dev", "Dev mode", "pick", onoff, "Leave notes, change words and games, skip mini games, choose dice"]]
	if G.opt.dev and Voices.studio(): more.append(["", "Record the host", "do", func(): G.close_sheet(); G.go("studio"), "Say the host's lines in your own voice"])
	if G.opt.dev: more.append(["", "Change the words", "do", func(): G.close_sheet(); G.take_notes(true), "Rewrite anything the game says"])
	l.append(["Extras", more])
	return l

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	back = Btn.back(self, G.close_sheet)
	var p := pages()
	for i in p.size():
		var n := Btn.make(self, p[i][0], Vector2.ZERO, Vector2(168, 50), _tab.bind(i), i, 26)
		n.focus_mode = FOCUS_NONE
		b_.append(n)
	_tab(clampi(tab, 0, p.size() - 1))

func _tab(i: int) -> void:
	tab = i
	rows = pages()[i][1]
	cur = 0
	for k in b_.size(): b_[k].lit = k == i

## Only the host can change what counts for everyone, and nobody can once a game has begun.
func _shut(q: Array) -> bool: return N.on and (not N.host or not (N.game == null or N.game is Terminal)) and (q[0] in ["bots", "limit"] or q[0].begins_with("who"))

static func value(k: String) -> int:
	if k.begins_with("who"): return int(G.opt.who & int(k.right(1)) > 0)
	return int(G.opt[k])

func _change(d: int) -> void:
	var q: Array = rows[cur]
	if q[2] == "do": return
	if _shut(q):
		G.sfx("lose", 1.3)
		return
	var n: int = q[3].size()
	_put(q, clampi(value(q[0]) + d, 0, n - 1) if q[2] == "slide" else posmod(value(q[0]) + d, n))

func _put(q: Array, v: int) -> void:
	if value(q[0]) == v: return
	if q[0].begins_with("who"): G.opt.who = G.opt.who ^ int(q[0].right(1))
	elif G.opt[q[0]] is bool: G.opt[q[0]] = v > 0
	else: G.opt[q[0]] = v
	G.applied(q[0])
	if q[0] == "dev": rows = pages()[tab][1]      # its tools come and go with it
	G.save()
	G.sfx("blip", 1.0 + (v * .04 if q[2] == "slide" else 0.0))

func _go(d: int) -> void:
	cur = posmod(cur + d, rows.size())
	G.sfx("blip")

func _input(e: InputEvent) -> void:
	if G.notes: return
	var eat := true
	if e.is_action_pressed("ui_up", true): _go(-1)
	elif e.is_action_pressed("ui_down", true): _go(1)
	elif e.is_action_pressed("ui_left", true): _change(-1)
	elif e.is_action_pressed("ui_right", true): _change(1)
	elif e.is_action_pressed("ui_accept"):
		if rows[cur][2] == "do": rows[cur][3].call()
		elif rows[cur][2] == "pick": _change(1)
	elif e.is_action_pressed("pause") or e.is_action_pressed("ui_cancel"): G.close_sheet()
	elif Btn.page(e): _tab(posmod(tab + Btn.page(e), b_.size())); G.sfx("card")
	else: eat = false
	if eat and is_inside_tree(): get_viewport().set_input_as_handled()

func _gui_input(e: InputEvent) -> void:
	if not e is InputEventMouse: return
	for i in rows.size():
		if not _row(i).has_point(e.position): continue
		if cur != i:
			cur = i
			G.sfx("blip")
		var q: Array = rows[i]
		var down: bool = e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT
		if q[2] == "do":
			if down: q[3].call()
			return
		var a := _bar(i)
		if q[2] == "slide":
			if (down or e is InputEventMouseMotion and e.button_mask & MOUSE_BUTTON_MASK_LEFT) and not _shut(q): _put(q, clampi(roundi((e.position.x - a.position.x) / a.size.x * 10), 0, 10))
		elif down: _change(-1 if e.position.x < a.get_center().x else 1)

func _process(dt: float) -> void:
	t += dt
	var x := size.x / 2 - (b_.size() * 180 - 12) / 2.0
	for i in b_.size(): b_[i].position = Vector2(x + i * 180, _card().position.y - 40)
	queue_redraw()

func _card() -> Rect2: return Rect2(size.x / 2 - 470, size.y / 2 - 190, 940, 460)
func _row(i: int) -> Rect2:
	var c := _card()
	return Rect2(c.position.x + 40, c.position.y + 36 + i * (ROW + 2), c.size.x - 80, ROW)
func _bar(i: int) -> Rect2:
	var r := _row(i)
	return Rect2(r.end.x - 356, r.position.y, 336, ROW)

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(Kit.INK, .9))
	UI.sign_(self, "Options")
	var c := _card()
	UI.cut(self, c, UI.CREAM, 1, 6)
	for i in rows.size():
		var q: Array = rows[i]
		var r := _row(i)
		var a := _bar(i)
		var y := r.get_center().y
		var ink := Color(UI.INK, .4) if _shut(q) else UI.INK
		if i == cur: UI.cut(self, r, Color("ffb81c"), i, 4)
		UI.text(self, q[1], Vector2(r.position.x + 22, y), 26, ink, null, 0)
		if q[2] == "do": continue
		var v := value(q[0])
		if q[2] == "slide":
			var w := a.size.x - 76
			for k in 10:
				# ten little glasses' worth of volume
				var b := Rect2(a.position.x + k * w / 10 + 3, y - 12, w / 10 - 6, 24)
				draw_rect(b.grow(2.5), UI.INK)
				draw_rect(b, Color("f03a22") if k < v else Color("e2cfa8"))
			UI.text(self, q[3][v], Vector2(a.end.x, y), 21, ink, UI.body(), 2)
			continue
		for d in [-1, 1]:
			var m := Vector2(a.position.x + 12 if d < 0 else a.end.x - 12, y)
			draw_colored_polygon(PackedVector2Array([m + Vector2(-d * 7, -11), m + Vector2(d * 9, 0), m + Vector2(-d * 7, 11)]), ink)
		UI.text(self, q[3][clampi(v, 0, q[3].size() - 1)], Vector2(a.get_center().x, y), 24, ink, UI.body())
	var say: String = "The host chooses this before a game" if _shut(rows[cur]) else rows[cur][4]
	UI.text(self, say, Vector2(c.get_center().x, c.end.y - 62), 20, Color("8f1030"), UI.body())
	UI.hints(self, [["Up, Down", "Stick", "Choose"], ["Left, Right", "Left, Right", "Change"], ["Q, E", "LB, RB", "Tab"], ["Esc", "B", "Back"]])
