extends Stage
## Record the host's lines yourself. Nothing replaces a line until you choose Keep.
const ROWS := 8
const ROW := 46.0
var top: Dictionary
var groups := []         ## [name, its lines]
var at_group := 0
var lines := []          ## the group on show
var cur := 0
var from := 0            ## first line on show
var takes := {}          ## recorded but not kept yet
var saved := {}          ## which lines use your voice
var ear := Mic.new()
var rec: bool:
	get: return ear.on
var say_ := ""           ## what just happened
var bad := false
var leaving := false
var b := {}
var ed: TextEdit         ## the words, while you change them
var eb := {}             ## and the buttons that go with that

func _ready() -> void:
	stage()
	add_child(ear)
	ear.full.connect(_stop)
	top = Dress.canopy(self, 8.75)
	Dress.say(top, "Host voice")
	for l in Voices.all():
		saved[l[0]] = Voices.using(l[0])
		if groups.is_empty() or groups[-1][0] != l[3]: groups.append([l[3], []])
		groups[-1][1].append(l)
	lines = groups[0][1]
	_next(true)
	ui.mouse_filter = Control.MOUSE_FILTER_STOP
	ui.gui_input.connect(_mouse)
	ui.draw.connect(_paint)
	for q in [["rec", "Record", _record, 34], ["play", "Play", _play, 30], ["keep", "Keep", _keep, 30], ["orig", "Original", _orig, 26], ["mute", "Turn off", _mute, 26]]:
		var n: Btn = Btn.make(ui, q[1], Vector2.ZERO, Vector2(200, 60), q[2], b.size(), q[3])
		n.focus_mode = Control.FOCUS_NONE
		for c in n.pressed.get_connections(): n.pressed.disconnect(c.callable)    # no click sound: the microphone would hear it
		n.pressed.connect(q[2])
		b[q[0]] = n
	ed = Notes.paper_box(ui, "What the host says", 30)
	for q in [["edit", "Change words", _edit, 24], ["save", "Save words", _save, 28], ["first", "Original words", _first, 26], ["stop", "Cancel", _cancel_words, 28]]:
		var n: Btn = Btn.make(ui, q[1], Vector2.ZERO, Vector2(200, 60), q[2], eb.size(), q[3])
		n.focus_mode = Control.FOCUS_NONE
		eb[q[0]] = n
	ed.visible = false

func _exit_tree() -> void:
	G.hush()

func key() -> String: return lines[cur][0]

func _tell(s: String, bad_ := false) -> void:
	say_ = s
	bad = bad_

# ---------- recording ----------
func _record() -> void:
	leaving = false
	if rec: _stop(); return
	G.hush()
	G.tune("")
	_tell("")
	ear.start()

func _stop() -> void:
	if not rec: return
	var w := ear.stop()
	if w == null:
		_tell("Nothing came through. If your Mac asked about the microphone, allow it and try again" if Mic.real else "Nothing came through", true)
		return
	takes[key()] = w
	_tell("Not saved yet. Keep it, or record again")
	G.speak(w)

func _cancel() -> void:
	ear.cancel()
	_tell("Stopped. Nothing was saved")

func _play() -> void:
	if rec: return
	G.speak(takes[key()] if takes.has(key()) else Voices.find(key()))

func _keep() -> void:
	if rec or not takes.has(key()): return
	if not Voices.keep(key(), takes[key()]):
		_tell("Could not save it. Is the disk full?", true)
		return
	takes.erase(key())
	saved[key()] = true
	leaving = false
	G.forget("say_" + key())
	G.sfx("ding")
	_tell("Saved. The game uses it from now on")

func _orig() -> void:
	if rec or not Voices.have(key()): return
	Voices.swap(key())
	saved[key()] = Voices.using(key())
	G.forget("say_" + key())
	_tell("Using your recording" if saved[key()] else "Using the original. Your recording is still here")
	G.speak(Voices.find(key()))

## Never play this line, or play it again.
func _mute() -> void:
	if rec: return
	var off_ := not Voices.is_off(key())
	if not Voices.set_off([key()], off_): _tell("Could not save it. Is the disk full?", true)
	else: _tell("Off. The game never plays this" if off_ else "On. The game plays this again")

## The whole group at once: off, unless it is all off already.
func _mute_group() -> void:
	if rec: return
	var off_ := lines.any(func(l): return not Voices.is_off(l[0]))
	if not Voices.set_off(lines.map(func(l): return l[0]), off_): _tell("Could not save it. Is the disk full?", true)
	else: _tell("%s: all %d %s" % [groups[at_group][0], lines.size(), "off" if off_ else "on"])

# ---------- changing the words ----------
func _edit() -> void:
	if rec or ed.visible: return
	G.hush()
	leaving = false
	ed.text = Voices.script_of(lines[cur])
	ed.visible = true
	ed.grab_focus()
	ed.select_all()
	_tell("")

func _close(s: String, bad_ := false) -> void:
	ed.visible = false
	ed.release_focus()
	_tell(s, bad_)

func _cancel_words() -> void: _close("")

func _save() -> void:
	var s := ed.text.replace("\n", " ").strip_edges()
	if s == "": return _tell("Type some words first, or press Original words", true)
	if s == Voices.script_of(lines[cur]): return _close("")
	if not Words.rescript(lines[cur], s): return _tell("Could not save it. Is the disk full?", true)
	G.sfx("ding")
	_close("Words saved. Now record them")

func _first() -> void:
	if not Words.rescript(lines[cur], ""): return _tell("Could not save it. Is the disk full?", true)
	_close("Back to the original words")

## While you type, only Enter and Esc mean anything to this page.
func _input(e: InputEvent) -> void:
	if not ed or not ed.visible or G.busy or not e is InputEventKey or not e.pressed: return
	if e.physical_keycode in [KEY_ENTER, KEY_KP_ENTER]: _save()
	elif e.physical_keycode == KEY_ESCAPE: _cancel_words()
	else: return
	get_viewport().set_input_as_handled()

# ---------- moving about ----------
func _group(d: int) -> void:
	if rec: return
	at_group = posmod(at_group + d, groups.size())
	lines = groups[at_group][1]
	cur = 0
	from = 0
	_move(0)

## On to the next line that is still the original voice, in this group or a later one.
func _next(first := false) -> void:
	if rec: return
	var i := cur if first else cur + 1
	for q in groups.size() + 1:
		var g: int = (at_group + q) % groups.size()
		var l: Array = groups[g][1]
		for k in range(i if q == 0 else 0, l.size()):
			if saved[l[k][0]] or takes.has(l[k][0]) or Voices.have(l[k][0]) or Voices.is_off(l[k][0]): continue
			at_group = g
			lines = l
			cur = k
			from = clampi(k - 2, 0, maxi(0, l.size() - ROWS))
			if first: return
			_move(0)
			return
	if not first: _tell("That is all of them. Lovely")

func _move(d: int) -> void:
	if rec: return
	cur = posmod(cur + d, lines.size())
	from = clampi(from, cur - ROWS + 1, cur)
	leaving = false
	_tell("Not saved yet. Keep it, or record again" if takes.has(key()) else "")
	G.hush()
	G.sfx("blip")

func _back() -> void:
	if rec: _cancel(); return
	if takes.size() and not leaving:
		leaving = true
		_tell("%d not saved. Esc again to leave without %s" % [takes.size(), "it" if takes.size() == 1 else "them"], true)
		return
	G.go("title")

func _unhandled_input(e: InputEvent) -> void:
	if G.busy or ed.visible: return
	if e.is_action_pressed("pause"): _back()
	elif e.is_action_pressed("ui_up", true): _move(-1)
	elif e.is_action_pressed("ui_down", true): _move(1)
	elif e.is_action_pressed("ui_left"): _group(-1)
	elif e.is_action_pressed("ui_right"): _group(1)
	elif e is InputEventKey and e.pressed and not e.echo:
		match e.physical_keycode:
			KEY_SPACE: _record()
			KEY_P: _play()
			KEY_ENTER, KEY_KP_ENTER: _keep()
			KEY_O: _orig()
			KEY_N: _next()
			KEY_E: _edit()
			KEY_M:
				if e.shift_pressed: _mute_group()
				else: _mute()

func _mouse(e: InputEvent) -> void:
	if not e is InputEventMouseButton or not e.pressed or rec or ed.visible: return
	if e.button_index == MOUSE_BUTTON_WHEEL_UP: from = maxi(0, from - 1)
	elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN: from = maxi(0, mini(lines.size() - ROWS, from + 1))
	elif e.button_index == MOUSE_BUTTON_LEFT:
		if _head().has_point(e.position): _group(-1 if e.position.x < _head().get_center().x else 1)
		for i in mini(ROWS, lines.size()): if _row(i).has_point(e.position):
			_move(from + i - cur)
			if e.double_click: _edit()
			if _switch(i).grow(6).has_point(e.position): _mute()
			break

func _process(_dt: float) -> void:
	ui.queue_redraw()
	var r := _card()
	var y := r.end.y - 104
	var w := (r.size.x - 64 - 40) / 5
	var i := 0
	for k in ["rec", "play", "keep", "orig", "mute"]:
		b[k].position = Vector2(r.position.x + 32 + i * (w + 10), y)
		b[k].size = Vector2(w, 60)
		b[k].pivot_offset = b[k].size / 2
		i += 1
	for k in b: b[k].visible = not ed.visible
	for k in ["save", "first", "stop"]:
		eb[k].visible = ed.visible
		w = (r.size.x - 64 - 20) / 3
		eb[k].size = Vector2(w, 60)
		eb[k].position = Vector2(r.position.x + 32 + ["save", "first", "stop"].find(k) * (w + 10), y)
		eb[k].pivot_offset = eb[k].size / 2
	eb.save.lit = true
	eb.first.disabled = not Words.rescripted(lines[cur])
	eb.edit.visible = not ed.visible and not rec
	eb.edit.size = Vector2(190, 44)
	eb.edit.pivot_offset = eb.edit.size / 2
	eb.edit.position = Vector2(r.end.x - 32 - 190, r.end.y - 170)
	ed.position = r.position + Vector2(30, 62)
	ed.size = Vector2(r.size.x - 60, r.size.y - 62 - 176)
	b.rec.text = "Stop" if rec else "Record"
	b.rec.lit = rec
	b.mute.disabled = rec
	b.mute.text = "Turn on" if Voices.is_off(key()) else "Turn off"
	b.play.disabled = rec
	b.keep.disabled = rec or not takes.has(key())
	b.keep.lit = not b.keep.disabled
	b.orig.disabled = rec or not Voices.have(key())
	b.orig.text = "Original" if saved[key()] or not Voices.have(key()) else "My voice"

func _head() -> Rect2: return Rect2(48, 196, 440, 46)
func _row(i: int) -> Rect2: return Rect2(48, 252 + i * ROW, 440, ROW - 6)
func _switch(i: int) -> Rect2:
	var r := _row(i)
	return Rect2(r.end.x - 64, r.get_center().y - 11, 44, 22)
func _card() -> Rect2: return Rect2(528, 196, ui.size.x - 528 - 48, 56 + ROW * ROWS - 6)

func _paint() -> void:
	var hd := _head()
	UI.cut(ui, hd, Color("0b4a58"), 1, 4)
	var mine_: int = lines.filter(func(l): return saved[l[0]]).size()
	UI.text(ui, "%s  %d/%d" % [groups[at_group][0], mine_, lines.size()], hd.get_center(), 25, UI.CREAM)
	for d in [-1, 1]:
		var c := hd.get_center() + Vector2(d * 194, 0)
		ui.draw_colored_polygon(PackedVector2Array([c + Vector2(-d * 6, -11), c + Vector2(d * 8, 0), c + Vector2(-d * 6, 11)]), Color("ffb81c"))
	for i in mini(ROWS, lines.size()):
		var l: Array = lines[from + i]
		var r := _row(i)
		var on_ := from + i == cur
		var quiet := Voices.is_off(l[0])
		UI.cut(ui, r, Color("ffb81c") if on_ else UI.CREAM if not quiet else Color("c9b8a0"), i, 4 if on_ else 3)
		# a little switch: to the right is on
		var sw := _switch(i)
		for g in [2.0, 0.0]:
			var col := UI.INK if g else Color("8a7f92") if quiet else Color("0b8f86")
			for d in [0, 1]: ui.draw_circle(Vector2(sw.position.x + 11 + d * 22, sw.get_center().y), 11 + g, col, true, -1, true)
			ui.draw_rect(Rect2(sw.position.x + 11, sw.position.y - g, 22, 22 + g * 2), col)
		ui.draw_circle(Vector2(sw.position.x + (11 if quiet else 33), sw.get_center().y), 8, UI.CREAM, true, -1, true)
		var c := Vector2(r.end.x - 86, r.get_center().y)
		if takes.has(l[0]): ui.draw_arc(c, 9, 0, TAU, 24, Color("f03a22"), 4, true)
		elif saved[l[0]]: ui.draw_circle(c, 8, Color("f03a22"), true, -1, true)
		# in your words, if you changed them
		var s: String = l[1]
		if Words.rescripted(l) and not l[0].begins_with("g_"):
			s = Voices.script_of(l)
			while UI.body().get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x > 300: s = s.trim_suffix("…").left(-1).strip_edges() + "…"
			Words.raw += 1
		UI.text(ui, s, Vector2(r.position.x + 20, r.get_center().y), UI.fit(s, 22, 308, UI.body()), Color(UI.INK, .55 if quiet else 1.0), UI.body(), 0)
		if s != l[1]: Words.raw -= 1
	# how far down the list you are
	var h := ROW * ROWS - 6
	if lines.size() > ROWS:
		ui.draw_rect(Rect2(498, 252, 6, h), Color(UI.INK, .35))
		ui.draw_rect(Rect2(498, 252 + h * from / lines.size(), 6, h * ROWS / lines.size()), UI.CREAM)
	var r := _card()
	UI.cut(ui, r, UI.CREAM, 1, 5)
	var x := r.position.x + 36
	var done: int = saved.values().count(true)
	var hush_ := saved.keys().filter(Voices.is_off).size()
	UI.text(ui, "%d of %d in your voice" % [done, saved.size()] + (", %d off" % hush_ if hush_ else ""), Vector2(x, r.position.y + 34), 20, Color("a3301a"), UI.body(), 0)
	var gx := r.end.x - 256
	UI.text(ui, "Whole group", Vector2(gx + UI.keycap(ui, "Shift M", Vector2(gx, r.position.y + 40), 16) + 10, r.position.y + 40), 18, UI.INK, UI.body(), 0)
	# the words, big enough to read from a chair
	var fs := 42
	var words := Voices.script_of(lines[cur])
	var rows := _wrap(words, fs, r.size.x - 72)
	while rows.size() > 3 and fs > 24:
		fs -= 2
		rows = _wrap(words, fs, r.size.x - 72)
	Words.raw += 1
	if not ed.visible: for i in rows.size(): UI.text(ui, rows[i], Vector2(x, r.position.y + 84 + i * fs * 1.25), fs, UI.INK, null, 0)
	Words.raw -= 1
	var m := Rect2(x, r.end.y - 160, r.size.x - 72, 24)
	if rec: ear.paint(ui, m)
	else:
		var s := say_ if say_ else ("Off. The game never plays this" if Voices.is_off(key()) else "Your voice" if saved[key()] else "The original voice")
		UI.text(ui, s, Vector2(x, m.position.y + 12), UI.fit(s, 23, r.size.x - 72 - (0 if ed.visible else 206), UI.body()), Color("c92a14") if bad else UI.INK, UI.body(), 0)
	if ed.visible: return UI.hints(ui, [["Enter", "", "Save words"], ["Esc", "", "Cancel"]])
	UI.hints(ui, [["Arrows", "", "Line, group"], ["E", "", "Words"], ["N", "", "Next to do"], ["Space", "", "Record, stop"], ["P", "", "Play"], ["Enter", "", "Keep"], ["O", "", "Original"], ["M", "", "On, off"], ["Esc", "", "Back"]])

func _wrap(s: String, fs: int, w: float) -> Array:
	var out := [""]
	for q in s.split(" "):
		var t: String = (out[-1] + " " + q).strip_edges()
		if out[-1] != "" and UI.display().get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > w: out.append(q)
		else: out[-1] = t
	return out
