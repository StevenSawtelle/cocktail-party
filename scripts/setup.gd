extends Stage
## Mini game list, or the length of a board game.
class Poster extends Btn:
	var id := ""
	var how := ""
	var feel := ""
	var side := "ffa"
	func _draw() -> void:
		var tint: Color = Color(["f03a22", "0b4a58", "ff6a13", "0b7f7d", "a3261f", "6b2a8c", "2c2350"][(k * 3 + k / 4) % 7])
		UI.cut(self, Rect2(Vector2.ZERO, size), tint, k, 7 if has_focus() else 4)
		draw_circle(Vector2(57, size.y * .5), 41, Color("ffb81c"))
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		draw_texture_rect(Mini.icon(id), Rect2(57 - 46, size.y * .5 - 46, 92, 92), false)
		var x := 110.0
		# a long name goes on two lines rather than shrinking away
		var cut_ := -1
		for i in text.length(): if text[i] == " " and (cut_ < 0 or absi(i * 2 - text.length()) < absi(cut_ * 2 - text.length())): cut_ = i
		if UI.fit(text, fs, size.x - x - 14) < 19 and cut_ > 0:
			var f := mini(mini(UI.fit(text.left(cut_), fs, size.x - x - 18), UI.fit(text.substr(cut_ + 1), fs, size.x - x - 18)), 24)
			UI.text(self, text.left(cut_), Vector2(x, size.y * .24), f, UI.CREAM, null, 0)
			UI.text(self, text.substr(cut_ + 1), Vector2(x, size.y * .24 + f * 1.02), f, UI.CREAM, null, 0)
		else: UI.text(self, text, Vector2(x, size.y * .4), UI.fit(text, fs, size.x - x - 14), UI.CREAM, null, 0)
		UI.text(self, feel, Vector2(x, size.y * .7), 17, Color("ffd84a"), UI.body(), 0)
		if side != "ffa":
			var t := Rect2(size.x - 78, size.y - 40, 66, 28)
			UI.cut(self, t, UI.CREAM, k, 3)
			UI.text(self, Mini.KINDS[side], t.get_center(), 18, UI.INK)

const ROW := 4
const PAGE := 12
const SORTS := [["", "All"], ["ffa", "Free for all"], ["duo", "2 v 2"], ["solo", "1 v 3"], ["trial", "Test kitchen"]]
## Roughly how long one round of the board takes, in minutes: everybody's go, then a mini game.
static func minutes() -> float: return 1.2 + .3 * G.players.size()
const BOARDS := ["air", "star", "pool", "train"]
static var sort := ""     ## which kind of game is showing. Remembered while the game is open
var bR: Btn
var bS: Btn
var bT: Btn
var bP: Btn               ## how many are playing, bots included
var bB: Btn               ## how good the bots are
var tabs := []            ## the filter buttons
var arrows := []          ## page back, page on
var boards := []          ## the two boards to choose from
var list: Control         ## the page of posters
var ps := []
var page := 0
var pages := 1
var top: Dictionary
var m := Vector2.ZERO
var y0 := 158.0          ## where the space under the sign begins

## A board to choose: its picture, its name, and a frame when it is the one you have.
class BoardCard extends Btn:
	var id := ""
	var title_ := ""
	var pic: Texture2D
	func _draw() -> void:
		var on: bool = G.board == id
		UI.cut(self, Rect2(Vector2.ZERO, size), Color("ffb81c") if on else Color("0b4a58"), k, 8 if has_focus() else 4)
		if pic:
			# the middle of the picture, whatever shape the card is
			var r := Rect2(18, 24, size.x - 36, size.y - 98)
			var z := pic.get_size()
			var s := z / maxf(r.size.x / z.x, r.size.y / z.y) / z * r.size
			draw_texture_rect_region(pic, r, Rect2((z - s) / 2, s))
		draw_rect(Rect2(18, 24, size.x - 36, size.y - 98), UI.INK, false, 4)
		UI.text(self, title_, Vector2(size.x / 2, size.y - 44), UI.fit(title_, 32, size.x - 40), UI.INK if on else UI.CREAM)

func _ready() -> void:
	stage()
	top = Dress.canopy(self, 8.75)
	m = ui.get_viewport_rect().size
	Dress.hang(top)
	# everything hangs from the bottom of the sign, wherever the window shape puts it
	y0 = maxf(158, cam.unproject_position(top.node.global_position + Vector3(0, -.42, .95)).y + 14)
	if G.mode == "mini": _wall()
	else: _tables()
	_words()
	if N.on and not N.host: _guest()
	else: Btn.back(ui, func(): G.go("online" if N.on else "select"))
	ui.draw.connect(func(): UI.hints(ui, [["Esc", "Start", "Menu"]] if N.on and not N.host else [["Arrows", "Stick", "Choose"], ["Enter", "A", "Select"]] + ([["Q, E", "LB, RB", "Page"]] if pages > 1 else []) + [["Esc", "Start", "Back"]]))

# ---------- mini games: one page at a time ----------
func _wall() -> void:
	G.rounds = 1
	Dress.say(top, "Pick a mini game")
	G.remark("choose")
	var w := [130, 210, 130, 130, 210]
	var x := m.x / 2 - 437
	for i in SORTS.size():
		var b: Btn = Btn.make(ui, SORTS[i][1], Vector2(x, y0), Vector2(w[i], 42), func(): _filter(SORTS[i][0]), i, 24)
		tabs.append(b)
		x += w[i] + 16
	for d in 2:
		arrows.append(Btn.make(ui, "", Vector2(m.x / 2 + (-634 if d == 0 else 594), y0 + 170), Vector2(40, 90), func(): _turn(-1 if d == 0 else 1), d, 40))
		arrows[d].way = -1 if d == 0 else 1
		arrows[d].focus_mode = Control.FOCUS_NONE
	list = Control.new()
	list.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(list)
	_seats(Vector2(m.x / 2 - 453, m.y - 104))
	bR = Btn.make(ui, "", Vector2(m.x / 2 - 231, m.y - 104), Vector2(208, 52), _len.bind(1), 1, 24)
	bR.steps(_len)
	_robots(Vector2(m.x / 2 - 9, m.y - 104), Vector2(222, 52), 24)
	bT = Btn.make(ui, "Surprise me", Vector2(m.x / 2 + 227, m.y - 104), Vector2(226, 52), func(): _start(_shown().filter(func(q): return q.id != G.mini).pick_random().id), 0, 26).main()
	ui.draw.connect(_note)
	if _shown().all(func(q): return q.id != G.mini): sort = "trial" if Mini.trials().any(func(q): return q.id == G.mini) else ""
	var at_ := 0
	var l := _shown()
	for i in l.size(): if l[i].id == G.mini: at_ = i
	_fill(at_ / PAGE, at_ % PAGE)

func _shown() -> Array: return Mini.trials() if sort == "trial" else Mini.fits().filter(func(q): return sort == "" or q.get("side", "ffa") == sort)

func _filter(k: String) -> void:
	var was := sort
	sort = k
	if _shown().is_empty():
		# team games are for four
		sort = was
		G.sfx("lose", 1.3)
		return
	_fill(0, -1)

func _turn(d: int, want := 0) -> void:
	if pages < 2: return
	G.sfx("card")
	_fill(posmod(page + d, pages), want, d)

## Lay out one page. want is which poster to land on; -1 leaves you on the filters.
func _fill(p_: int, want: int, from := 0) -> void:
	for p in ps: p.queue_free()
	ps.clear()
	var l := _shown()
	if l.is_empty():
		sort = ""
		l = _shown()
	var row := _row()
	pages = ceili(l.size() / float(PAGE))
	page = clampi(p_, 0, pages - 1)
	var part := l.slice(page * PAGE, (page + 1) * PAGE)
	for i in part.size():
		var p := Poster.new()
		p.id = part[i].id
		p.how = part[i].how
		p.feel = part[i].feel
		p.side = part[i].get("side", "ffa")
		_poster(p, part[i].name, Vector2(m.x / 2 - 583 + (i % ROW) * 294, y0 + 59 + (i / ROW) * 108), Vector2(284, 100), Mini.LIST.find(part[i]))
		ps.append(p)
	if from:
		list.position.x = 60.0 * from
		create_tween().tween_property(list, "position:x", 0.0, .18).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	for i in SORTS.size():
		tabs[i].lit = SORTS[i][0] == sort
		# with more than four there are no team games
		tabs[i].modulate.a = 1.0 if SORTS[i][0] in ["", "ffa", "trial"] or G.players.size() < 5 else .45
	for b in arrows: b.visible = pages > 1
	var last := ps.size() - 1
	for i in ps.size():
		var p: Poster = ps[i]
		var c := i % ROW
		p.focus_neighbor_top = p.get_path_to(ps[i - ROW] if i >= ROW else tabs[c])
		p.focus_neighbor_bottom = p.get_path_to(ps[i + ROW] if i + ROW <= last else ps[last] if i / ROW < last / ROW else row[mini(c, row.size() - 1)])
		# past the end of a row is the next page, so the arrows alone get you everywhere
		p.focus_neighbor_right = p.get_path_to(ps[i + 1] if c < ROW - 1 and i < last else ps[i / ROW * ROW] if pages < 2 else p)
		p.focus_neighbor_left = p.get_path_to(ps[i - 1] if c > 0 else ps[mini(last, i + ROW - 1)] if pages < 2 else p)
	for i in tabs.size():
		tabs[i].focus_neighbor_bottom = tabs[i].get_path_to(ps[mini(mini(i, 3), last)])
		tabs[i].focus_neighbor_top = tabs[i].get_path_to(tabs[i])
		tabs[i].focus_neighbor_right = tabs[i].get_path_to(tabs[(i + 1) % tabs.size()])
		tabs[i].focus_neighbor_left = tabs[i].get_path_to(tabs[posmod(i - 1, tabs.size())])
	for i in row.size():
		row[i].focus_neighbor_top = row[i].get_path_to(ps[mini(last, last / ROW * ROW + i)])
		row[i].focus_neighbor_bottom = row[i].get_path_to(row[(i + 1) % row.size()])
	bT.focus_neighbor_left = bT.get_path_to(row[-2])
	if want >= 0: ps[mini(want, last)].grab_focus()
	if N.on and not N.host: _guest()
	ui.queue_redraw()

## What the game is, in a line, and which page this is.
func _note() -> void:
	for q in ps:
		if not q.has_focus(): continue
		var w := UI.body().get_string_size(Words.t(q.how), HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x + 50
		UI.cut(ui, Rect2(m.x / 2 - w / 2, m.y - 158, w, 42), UI.CREAM, 1, 4)
		UI.text(ui, q.how, Vector2(m.x / 2, m.y - 137), 22, UI.INK, UI.body())
	if pages < 2: return
	for i in pages:
		var c := Vector2(m.x / 2 + (i - (pages - 1) / 2.0) * 26, y0 + 392)
		ui.draw_circle(c, 9, UI.INK)
		ui.draw_circle(c, 6, Color("ffb81c") if i == page else Color(UI.CREAM, .5))

func _poster(p: Poster, s: String, pos: Vector2, sz: Vector2, i: int) -> void:
	p.text = s
	p.fs = 32
	p.k = i
	p.position = pos
	p.size = sz
	p.pivot_offset = sz / 2
	_blank(p)
	p.pressed.connect(func(): _start(p.id))
	p.focus_entered.connect(func(): ui.queue_redraw())
	p.mouse_entered.connect(func(): if not p.disabled: p.grab_focus())
	p.gui_input.connect(func(e: InputEvent):
		var i_ := ps.find(p)
		if i_ < 0 or pages < 2: return
		if e.is_action_pressed("ui_right", true) and (i_ % ROW == ROW - 1 or i_ == ps.size() - 1):
			p.accept_event()
			_turn(1, i_ / ROW * ROW)
		elif e.is_action_pressed("ui_left", true) and i_ % ROW == 0:
			p.accept_event()
			_turn(-1, i_ + ROW - 1))
	list.add_child(p)

## Buttons that draw themselves need none of the usual styling.
func _blank(p: Button) -> void:
	for n in ["normal", "hover", "pressed", "focus", "disabled", "hover_pressed"]: p.add_theme_stylebox_override(n, StyleBoxEmpty.new())
	for n in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_disabled_color", "font_hover_pressed_color"]: p.add_theme_color_override(n, Color.TRANSPARENT)
	p.add_theme_font_size_override("font_size", 8)

func _start(id: String) -> void:
	G.sfx("pick")
	G.fresh()
	G.mini = id
	G.go(id)

# ---------- the board game: which board, and how long ----------
func _tables() -> void:
	G.rounds = 8
	Dress.say(top, "Pick a board")
	G.remark("boards")
	for i in 4:
		var b := BoardCard.new()
		b.id = BOARDS[i]
		b.title_ = ["The Airport", "The Starlite Lounge", "The Motel Pool", "The Sleeper Train"][i]
		if ResourceLoader.exists("res://art/board_%s.jpg" % b.id): b.pic = load("res://art/board_%s.jpg" % b.id)
		b.k = i
		b.position = Vector2(m.x / 2 - 612 + i * 308, y0 + 16)
		b.size = Vector2(296, minf(306, m.y - y0 - 230))
		b.pivot_offset = b.size / 2
		_blank(b)
		b.focus_entered.connect(func(): _board(b.id))
		b.mouse_entered.connect(func(): if not b.disabled: b.grab_focus())
		b.pressed.connect(func(): bS.grab_focus())
		ui.add_child(b)
		boards.append(b)
	_seats(Vector2(m.x / 2 - 585, m.y - 104))
	bR = Btn.make(ui, "", Vector2(m.x / 2 - 363, m.y - 104), Vector2(448, 52), _len.bind(1), 1, 24)
	bR.steps(_len)
	_robots(Vector2(m.x / 2 + 99, m.y - 104), Vector2(222, 52), 24)
	bS = Btn.make(ui, "Deal us in", Vector2(m.x / 2 + 335, m.y - 104), Vector2(250, 52), func(): G.fresh(); G.go("board"), 0, 28).main()
	for i in 4:
		boards[i].focus_neighbor_left = boards[i].get_path_to(boards[posmod(i - 1, 4)])
		boards[i].focus_neighbor_right = boards[i].get_path_to(boards[(i + 1) % 4])
		boards[i].focus_neighbor_bottom = boards[i].get_path_to(bR)
		boards[i].focus_neighbor_top = boards[i].get_path_to(boards[i])
	# one row along the bottom, and up from any of it is the boards
	var row := _row()
	for i in row.size():
		row[i].focus_neighbor_left = row[i].get_path_to(row[i - 1])
		row[i].focus_neighbor_right = row[i].get_path_to(row[(i + 1) % row.size()])
		row[i].focus_neighbor_bottom = row[i].get_path_to(row[(i + 1) % row.size()])
	ui.draw.connect(func():
		var about: String = load("res://scripts/board.gd").map_of(G.board).ABOUT
		var w := minf(m.x - 80, UI.body().get_string_size(Words.t(about), HORIZONTAL_ALIGNMENT_LEFT, -1, 21).x + 60)
		UI.cut(ui, Rect2(m.x / 2 - w / 2, m.y - 198, w, 74), UI.CREAM, 2, 4)
		UI.text(ui, about, Vector2(m.x / 2, m.y - 174), UI.fit(about, 21, w - 40, UI.body()), UI.INK, UI.body())
		UI.text(ui, "Most golden shakers wins", Vector2(m.x / 2, m.y - 146), 21, Color("c4301c")))
	_board(G.board)
	boards[maxi(0, BOARDS.find(G.board))].grab_focus()

func _board(id: String) -> void:
	G.board = id
	if bR: _words()
	for b in _row(): b.focus_neighbor_top = b.get_path_to(boards[maxi(0, BOARDS.find(id))])
	for b in boards: b.queue_redraw()
	ui.queue_redraw()

func _row() -> Array: return [bP, bR, bB, bT, bS].filter(func(b): return b != null)

## How many are playing. Bots make up the numbers. More than four plays the games with room for it.
func _seats(at_: Vector2) -> void:
	bP = Btn.make(ui, "", at_, Vector2(208, 52), _more.bind(1), 1, 24)
	bP.steps(_more)

func _more(d: int) -> void:
	if N.on and not N.host: return
	var lo: int = maxi(4, G.players.filter(func(p): return p.owner).size())
	G.resize(lo + posmod(G.players.size() + d - lo, N.MOST - lo + 1))
	if list: _fill(page, -1)
	_words()

## How good the bots are. Not shown when everybody at the table is real.
func _robots(at_: Vector2, sz: Vector2, fs: int) -> void:
	bB = Btn.make(ui, "", at_, sz, _smart.bind(1), 2, fs)
	bB.steps(_smart)

func _smart(d: int) -> void:
	if N.on and not N.host: return
	G.opt.bots = posmod(G.opt.bots + d, G.BOTS.size())
	G.save()
	_words()

## Guests see the menu but the host does the choosing.
func _guest() -> void:
	set_meta("pausable", true)
	Dress.say(top, "Host is choosing")
	for b in ui.get_children() + (list.get_children() if list else []): if b is Btn: b.disabled = true; b.focus_mode = Control.FOCUS_NONE
	get_viewport().gui_release_focus()

## One round more or fewer, and round again past either end.
func _len(d: int) -> void:
	if N.on and not N.host: return
	var lo := 1 if G.mode == "mini" else 2
	G.rounds = lo + posmod(G.rounds + d - lo, (10 if G.mode == "mini" else 12) - lo + 1)
	_words()

func _words() -> void:
	if bP: bP.text = "Players: %d" % G.players.size()
	if bB: bB.text = "Bots: %s" % G.BOTS[G.opt.bots]
	if G.mode == "board": bR.text = "%d rounds, about %d minutes" % [G.rounds, roundi(G.rounds * minutes())]
	else: bR.text = "Rounds: %d" % G.rounds

var rolled := -9.0       ## when the wheel last turned a page. One flick, one page
## The wheel turns the page wherever the pointer is, on a game's card too.
func _input(e: InputEvent) -> void:
	if not list or not e is InputEventMouseButton or not e.pressed or not e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]: return
	if N.on and not N.host or G.busy or G._pause or G.notes or G.sheet: return
	get_viewport().set_input_as_handled()
	var t := Time.get_ticks_msec() / 1000.0
	if t - rolled < .3: return
	rolled = t
	_turn(-1 if e.button_index == MOUSE_BUTTON_WHEEL_UP else 1)

func _unhandled_input(e: InputEvent) -> void:
	if N.on and not N.host: return
	if list and Btn.page(e):
		_turn(Btn.page(e))
		return
	if e.is_action_pressed("pause") or e.is_action_pressed("ui_cancel"): G.go("online" if N.on else "select")
