class_name Notes extends CanvasLayer
## The \ key, anywhere: a page for feedback. Your own words in a box, a picture of the game you can mark if you like,
## and the last thing the host said. Saved as a picture and a text file in a folder beside the game.
static var DIR := ""       ## tests point this somewhere else

var pins := []             ## {at, text}: where on the picture (0 to 1 each way), and what you wrote
var cur := -1              ## the one being written
var pic: Image
var ui: Control
var shot: TextureRect
var over: Control          ## pins, drawn on top of the picture
var words: TextEdit         ## anything you want to say
var box: TextEdit          ## the words of one pin
var b := {}
var facts := ""
var place := ""
var clean := false         ## only the picture and its pins, to be saved
var ended := false
var was: Control
# the host's last few lines, newest first
var said := []             ## [key, what it is for, the words]
var at_ := 0
var take: AudioStreamWAV   ## recorded, not kept yet
var ear := Mic.new()
var tell := ""
var bad := false
var leaving := false
var by_mouse := false
var pad: WordPad           ## change the words, those on this screen or all of them
var straight := false     ## opened just for the words, so closing them goes back to the game
var about := "notes"      ## or "words": which half of the page is showing
var touched := {}          ## what you changed about the host, for the note

static func folder() -> String:
	if DIR: return DIR
	if OS.has_feature("editor"): return ProjectSettings.globalize_path("res://").trim_suffix("/").get_base_dir() + "/Feedback notes"
	var d := OS.get_executable_path().get_base_dir()
	if OS.get_name() == "macOS": d = d.get_base_dir().get_base_dir().get_base_dir()
	return d + "/Feedback notes"

func _init() -> void:
	layer = 120
	process_mode = Node.PROCESS_MODE_ALWAYS

func _ready() -> void:
	was = get_viewport().gui_get_focus_owner()
	facts = _facts()
	for i in range(G.heard.size() - 1, -1, -1):
		if said.any(func(q): return q[0] == G.heard[i]): continue
		for l in Voices.all(): if l[0] == G.heard[i]: said.append(l)
		if said.size() == 8: break
	# every bit of text draws itself again, and is written down as it does
	Words.seen = {}
	Words.watching = true
	G._repaint(get_tree().root)
	Words.signs(get_tree().root)
	await _drawn()
	Words.watching = false
	pic = get_viewport().get_texture().get_image()
	if was: was.release_focus()
	add_child(ear)
	ear.full.connect(_record)
	ui = Control.new()
	ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui.mouse_filter = Control.MOUSE_FILTER_STOP
	ui.draw.connect(_paint)
	add_child(ui)
	shot = TextureRect.new()
	if pic: shot.texture = ImageTexture.create_from_image(pic)
	shot.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shot.mouse_default_cursor_shape = Control.CURSOR_CROSS
	shot.mouse_filter = Control.MOUSE_FILTER_STOP
	shot.gui_input.connect(_mouse)
	ui.add_child(shot)
	over = Control.new()
	over.set_anchors_preset(Control.PRESET_FULL_RECT)
	over.mouse_filter = Control.MOUSE_FILTER_IGNORE
	over.draw.connect(_pins)
	ui.add_child(over)
	words = _writer("Type anything here")
	for q in [["save", "Save", func(): close(true), 32], ["bin", "Throw away", func(): close(false), 26], ["play", "Play", _play, 24], ["mute", "Turn off", _mute, 24], ["rec", "Re-record", _record, 24], ["keep", "Keep", _keep, 24], ["older", "", _step.bind(1), 24], ["newer", "", _step.bind(-1), 24], ["notes", "Your notes", _show.bind("notes"), 24], ["words", "Words on screen", _show.bind("words"), 24], ["all", "All the words", _all, 24], ["set", "Game settings", _settings, 24]]:
		var n: Btn = Btn.make(ui, q[1], Vector2.ZERO, Vector2(120, 50), func():
			q[2].call()
			# after a click you can go straight on typing
			if by_mouse and not ended and cur < 0 and not pad.visible: words.grab_focus(), b.size(), q[3])
		# moving the mouse over a button must not take the keyboard away from what you are typing
		for c in n.mouse_entered.get_connections(): n.mouse_entered.disconnect(c.callable)
		b[q[0]] = n
	b.older.way = -1
	b.newer.way = 1
	box = _writer("What about this spot?")
	box.visible = false
	box.text_changed.connect(func(): if cur >= 0: pins[cur].text = box.text)
	pad = WordPad.new()
	pad.n = self
	pad.here = Words.here()
	pad.visible = false
	ui.add_child(pad)
	_lay()
	if straight: _all()
	else: words.grab_focus()
	G.sfx("pick")

func _writer(hint: String) -> TextEdit: return paper_box(ui, hint, 20)

static func paper_box(par: Node, hint: String, fs: int) -> TextEdit:
	var t := TextEdit.new()
	t.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	t.placeholder_text = Words.t(hint)
	dress_box(t, fs)
	par.add_child(t)
	return t

static func dress_box(t: Control, fs: int) -> void:
	var st := StyleBoxFlat.new()
	st.bg_color = UI.CREAM
	st.border_color = UI.INK
	st.set_border_width_all(4)
	st.set_content_margin_all(12)
	var lit := st.duplicate()
	lit.border_color = Color("ffb81c")
	t.add_theme_stylebox_override("normal", st)
	t.add_theme_stylebox_override("focus", lit)
	t.add_theme_font_override("font", UI.body())
	t.add_theme_font_size_override("font_size", fs)
	for q in ["font_color", "caret_color"]: t.add_theme_color_override(q, UI.INK)
	t.add_theme_color_override("font_placeholder_color", Color(UI.INK, .5))
	t.add_theme_color_override("selection_color", Color("ffb81c"))
	t.add_theme_color_override("font_selected_color", UI.INK)

# ---------- the game's words ----------
func _show(q: String) -> void:
	if cur >= 0: _done()
	if ear.on: _cancel()
	if q == "words": pad.open(false)
	elif pad.leave():
		pad.visible = false
		words.grab_focus()
	else: return
	about = q

func _all() -> void:
	if cur >= 0: _done()
	if ear.on: _cancel()
	pad.open(true)

## Out of the page with all the words, back to where it was opened from.
func _back() -> void:
	if not pad.leave(): return
	if straight: close(true); return
	pad.full = false
	_show(about)

func _settings() -> void:
	await close(true)
	if ended and not (G._pause and G._pause.has_meta("knobs")): G.knobs()

## Everything on the page that Tab can reach besides the half that is showing.
func stops() -> Array: return ["notes", "words", "save", "bin", "all", "set"].map(func(q): return b[q]).filter(func(q): return q.visible)

# ---------- where everything goes ----------
func _side() -> Rect2:
	var w := maxf(400, ui.size.x * .335)
	return Rect2(ui.size.x - w - 36, 118, w, ui.size.y - 118 - 60)
func _card() -> Rect2:
	var r := _side()
	return Rect2(r.position.x, r.end.y - 262, r.size.x, 262)

func _lay() -> void:
	if clean:
		shot.position = Vector2.ZERO
		shot.size = ui.size
		return
	var r := _side()
	var room := Vector2(r.position.x - 36 - 32, r.size.y - 74)
	var k := minf(room.x / ui.size.x, room.y / ui.size.y)
	shot.size = ui.size * k
	shot.position = Vector2(36 + (room.x - shot.size.x) / 2, 118)
	var c := _card()
	words.position = r.position
	words.size = Vector2(r.size.x, c.position.y - r.position.y - 54)
	var y := shot.position.y + shot.size.y + 44
	b.set.visible = N.game is Mini
	b.bin.visible = about == "notes"
	b.save.text = "Save" if about == "notes" else "Go back"
	var bx := 36.0
	var bw := (r.position.x - 36 - 32 - 36.0) / 4
	for q in ["save", "bin", "all", "set"]:
		if not b[q].visible: continue
		b[q].position = Vector2(bx, y)
		b[q].size = Vector2(bw, 54)
		bx += bw + 12
	for i in 2:
		var q: String = ["notes", "words"][i]
		b[q].size = Vector2(r.size.x / 2 - 6, 46)
		b[q].position = Vector2(r.position.x + i * (r.size.x / 2 + 6), 54)
		b[q].lit = about == q
	var wordy := pad != null and pad.visible
	words.visible = not wordy
	var some := not said.is_empty()
	var row := ["play", "mute"] + (["rec"] if Voices.studio() else []) + (["keep"] if take else [])
	for q in ["play", "mute", "rec", "keep"]: b[q].visible = some and q in row and not wordy
	for q in ["older", "newer"]: b[q].visible = said.size() > 1 and not wordy
	var w := (c.size.x - 40 - (row.size() - 1) * 8) / row.size()
	for i in row.size():
		b[row[i]].position = Vector2(c.position.x + 20 + i * (w + 8), c.end.y - 82)
		b[row[i]].size = Vector2(w, 50)
	b.older.position = Vector2(c.end.x - 92, c.position.y - 44)
	b.newer.position = Vector2(c.end.x - 42, c.position.y - 44)
	for q in ["older", "newer"]: b[q].size = Vector2(40, 36)
	b.older.disabled = ear.on or at_ >= said.size() - 1
	b.newer.disabled = ear.on or at_ == 0
	b.play.disabled = ear.on
	b.mute.disabled = ear.on
	b.keep.disabled = ear.on
	b.keep.lit = take != null
	b.rec.lit = ear.on
	b.rec.text = "Stop" if ear.on else "Again" if take else "Re-record" if some and Voices.using(key()) else "Record"
	if some: b.mute.text = ("On" if Voices.is_off(key()) else "Off") if take else "Turn on" if Voices.is_off(key()) else "Turn off"
	for q in b.values(): q.pivot_offset = q.size / 2
	if cur >= 0:
		var p := _at(cur)
		box.size = Vector2(300, 96)
		box.position = Vector2(p.x + 30 if p.x + 30 + box.size.x < ui.size.x - 12 else p.x - 30 - box.size.x, clampf(p.y - 30, 12, ui.size.y - box.size.y - 60))

func _at(i: int) -> Vector2: return shot.position + pins[i].at * shot.size

## Wait for a finished picture. A window hidden behind others is not drawn, so then ask for one.
func _drawn() -> void:
	if DisplayServer.window_can_draw(): await RenderingServer.frame_post_draw
	else:
		await get_tree().process_frame
		await get_tree().process_frame
		RenderingServer.force_draw(false)

func _process(_dt: float) -> void:
	if not ui or not b.has("newer") or not box: return
	_lay()
	ui.queue_redraw()
	over.queue_redraw()

# ---------- writing ----------
func add(at: Vector2) -> void:
	_done()
	pins.append({at = at, text = ""})
	_open(pins.size() - 1)

func _open(i: int) -> void:
	cur = i
	box.text = pins[i].text
	box.visible = true
	_lay()
	box.grab_focus()
	box.set_caret_line(box.get_line_count() - 1)
	box.set_caret_column(box.get_line(box.get_line_count() - 1).length())

## Finished with this one. A pin with nothing written goes away.
func _done() -> void:
	if cur < 0: return
	if about == "words": return
	if pins[cur].text.strip_edges() == "": pins.remove_at(cur)
	cur = -1
	box.visible = false
	words.grab_focus()

func _mouse(e: InputEvent) -> void:
	if ended or ear.on or not e is InputEventMouseButton or not e.pressed or e.button_index != MOUSE_BUTTON_LEFT: return
	if about == "words":
		# click some words in the picture to change them
		var p_: Vector2 = e.position / shot.size
		var best := -1
		for i in pad.here.size():
			var q: Rect2 = pad.here[i][1]
			if q.has_area() and q.grow(.006).has_point(p_) and (best < 0 or q.get_area() < pad.here[best][1].get_area()): best = i
		if best >= 0:
			pad.pick(best)
			pad.ed.grab_focus.call_deferred()
		return
	for i in pins.size():
		if i != cur and (pins[i].at * shot.size).distance_to(e.position) < 22:
			var p: Dictionary = pins[i]
			_done()
			_open(pins.find(p))
			return
	add(e.position / shot.size)

func _input(e: InputEvent) -> void:
	if e is InputEventMouseButton: by_mouse = true
	if not box or ended or not e is InputEventKey or not e.pressed: return
	by_mouse = false
	var k: int = e.physical_keycode
	var typing := words.has_focus() or box.has_focus()
	if G.notes_key(e):
		if e.echo: pass
		elif pad.visible and pad.full: _back()
		else: close(true)
	elif pad.visible and k == KEY_ESCAPE and pad.ear.on: pad.leave()
	elif pad.visible and k == KEY_ESCAPE and pad.full: _back()
	elif pad.visible and k != KEY_ESCAPE:
		if not pad.keys(e): return
	elif k == KEY_ESCAPE:
		if ear.on: _cancel()
		elif cur >= 0: _done()
		else: close(true)
	elif k == KEY_TAB: _tab(-1 if e.shift_pressed else 1)
	elif k in [KEY_ENTER, KEY_KP_ENTER] and cur >= 0 and not e.shift_pressed: _done()
	elif not typing and not ear.on and e.unicode > 32:
		# start typing and it goes in the box, whichever button was lit
		words.grab_focus()
		return
	else: return
	get_viewport().set_input_as_handled()

## Tab goes round everything on the page.
func _tab(d: int) -> void:
	if cur >= 0: _done(); return
	var l: Array = [words] + ["older", "newer", "play", "mute", "rec", "keep"].map(func(q): return b[q]).filter(func(q): return q.visible and not q.disabled) + stops()
	l[posmod(l.find(get_viewport().gui_get_focus_owner()) + d, l.size())].grab_focus()

## Nothing you type or press here may reach the game underneath.
func _unhandled_input(_e: InputEvent) -> void: get_viewport().set_input_as_handled()

# ---------- the host ----------
func key() -> String: return said[at_][0]

func _say(s: String, bad_ := false) -> void:
	tell = s
	bad = bad_

func _step(d: int) -> void:
	at_ = clampi(at_ + d, 0, said.size() - 1)
	take = null
	leaving = false
	_say("")

func _play() -> void: G.speak(take if take else Voices.find(key()))

func _mute() -> void:
	var off_ := not Voices.is_off(key())
	if not Voices.set_off([key()], off_):
		_say("Could not save it. Is the disk full?", true)
		return
	if off_: G.hush()
	touched[key()] = "turned off" if off_ else "turned on"
	_say("")

func _record() -> void:
	leaving = false
	if not ear.on:
		G.hush()
		_say("")
		ear.start()
		return
	var w := ear.stop()
	if w == null:
		_say("Nothing came through. Is the microphone allowed?", true)
		return
	take = w
	_say("Not saved yet. Keep it, or go again")
	G.speak(w)

func _cancel() -> void:
	ear.cancel()
	_say("Stopped. Nothing was saved")

func _keep() -> void:
	if take == null: return
	if not Voices.keep(key(), take):
		_say("Could not save it. Is the disk full?", true)
		return
	take = null
	leaving = false
	touched[key()] = "recorded again"
	G.forget("say_" + key())
	G.sfx("ding")
	_say("Saved. The game uses it from now on")
	if not by_mouse: b.rec.grab_focus()

# ---------- saving ----------
func close(keep: bool) -> void:
	if ended: return
	if ear.on: _cancel()
	if take and not leaving:
		leaving = true
		_say("New recording not kept. Press again to leave it", true)
		return
	if keep and not pad.leave(): return
	if not keep:
		pad.ear.cancel()
		pad.take = null
	_done()
	ended = true
	if keep and (pins or words.text.strip_edges()):
		clean = true
		for c in ui.get_children(): c.visible = c in [shot, over]
		_lay()
		ui.queue_redraw()
		over.queue_redraw()
		await _drawn()
		var img := get_viewport().get_texture().get_image()
		G.note("Note saved" if _save(img) else "Could not save your note")
	G.end_notes()

func _save(img: Image) -> bool:
	var t := Time.get_datetime_dict_from_system()
	var file := "%04d-%02d-%02d %02d.%02d.%02d %s" % [t.year, t.month, t.day, t.hour, t.minute, t.second, place]
	var s := "# %s, %04d-%02d-%02d %02d:%02d\n\n" % [place, t.year, t.month, t.day, t.hour, t.minute]
	if words.text.strip_edges(): s += words.text.strip_edges() + "\n\n"
	if pins: s += "## On the picture\n\n"
	for i in pins.size(): s += "%d. %s  \n   (pin at %d%% across, %d%% down)\n" % [i + 1, pins[i].text.strip_edges().replace("\n", "\n   "), roundi(pins[i].at.x * 100), roundi(pins[i].at.y * 100)]
	s += "\n![The screen](<%s.png>)\n\n## What was going on\n\n%s" % [file, facts]
	if said: s += "- The host's last line: \"%s\" (%s)\n" % [Voices.script_of(said[0]), said[0][0]]
	for q in touched: s += "- Host line %s: %s\n" % [q, touched[q]]
	if img and img.get_width() > 1920: img.resize(1920, int(1920.0 * img.get_height() / img.get_width()), Image.INTERPOLATE_LANCZOS)
	# beside the game if we may write there, otherwise with the saved options
	for d in [folder(), ProjectSettings.globalize_path("user://Feedback notes")]:
		if DirAccess.make_dir_recursive_absolute(d) != OK and not DirAccess.dir_exists_absolute(d): continue
		var f := FileAccess.open(d + "/" + file + ".md", FileAccess.WRITE)
		if f == null: continue
		f.store_string(s)
		f.close()
		if img: img.save_png(d + "/" + file + ".png")
		return true
	return false

func _facts() -> String:
	var l := ["Version %s" % ProjectSettings.get_setting("application/config/version")]
	var g: Node = N.game if is_instance_valid(N.game) else null
	var path: String = G.screen.get_script().resource_path.get_file().get_basename() if is_instance_valid(G.screen) else ""
	place = {title = "Main menu", setup = "Setup", online = "Online lobby", select = "Choosing characters", results = "Results", studio = "Host voice", board = "Board"}.get(path, path.capitalize())
	if g is Mini:
		place = g.info().name
		l.append("Mini game: %s (%s.gd)%s" % [place, g._id(), ", on the board" if g.embedded else ""])
		var t: Mini = g.tryout if is_instance_valid(g.tryout) else g
		l.append("Moment: %s, round %d of %d" % ["practice" if t != g else g.phase, g.round_no, G.rounds])
		if "clock" in t: l.append("Clock: %.1f seconds" % t.clock)
		for s in t.S:
			var at_ := "" if not "x" in s else " at %.1f, %.1f" % [s.x, s.get("z", s.get("y", 0.0))]
			l.append("%s (%s): score %s, %s%s" % [s.p.name, "this computer" if s.p.human else "bot" if s.p.get("owner", 0) == 0 else "online", s.score, s.card, at_])
		var ch := Tune.changed(g._id())
		l.append("Settings changed: " + (", ".join(ch) if ch else "none"))
	else: l.append("Screen: %s.gd" % path)
	l.append("Playing: %s, bots %s" % ["online, " + ("host" if N.host else "guest, %d ms" % N.ms()) if N.on else "%d players on one computer" % G.players.filter(func(p): return p.human).size() if G.duo else "one player", G.BOTS[G.opt.bots]])
	l.append("Window: %d x %d" % [get_window().size.x, get_window().size.y])
	return "- " + "\n- ".join(l) + "\n"

# ---------- picture ----------
func _paint() -> void:
	if clean: return
	ui.draw_rect(Rect2(Vector2.ZERO, ui.size), Color("0b4a58"))
	ui.draw_rect(Rect2(0, 0, ui.size.x, 12), Color("ff6a13"))
	if b.is_empty(): return
	var r := _side()
	UI.text(ui, "Leave a note", Vector2(36, 62), 46, UI.CREAM, null, 0)
	ui.draw_rect(Rect2(shot.position, shot.size).grow(5), UI.INK)
	UI.text(ui, "Click the picture to mark a spot, if you want to" if about == "notes" else "Click any words in the picture to change them", Vector2(shot.position.x, shot.position.y + shot.size.y + 24), 18, UI.CREAM, UI.body(), 0)
	if pad and pad.visible:
		if not pad.full: UI.hints(ui, [["Up, Down", "", "Next words"], ["Enter", "", "Save"], ["Tab", "", "Move around"], ["\\", "", "Go back"]])
		return
	var c := _card()
	UI.text(ui, "The host just said" if at_ == 0 else "Before that", Vector2(c.position.x, c.position.y - 26), 26, UI.CREAM, null, 0)
	UI.cut(ui, c, UI.CREAM, 1, 4)
	var x := c.position.x + 22
	if said.is_empty():
		UI.text(ui, "Nothing yet", Vector2(x, c.position.y + 40), 26, Color(UI.INK, .6), null, 0)
	else:
		var fs := 28
		var rows := _wrap(Voices.script_of(said[at_]), fs, c.size.x - 44)
		while rows.size() > 3 and fs > 16:
			fs -= 2
			rows = _wrap(Voices.script_of(said[at_]), fs, c.size.x - 44)
		var off_ := Voices.is_off(key())
		Words.raw += 1
		for i in rows.size(): UI.text(ui, rows[i], Vector2(x, c.position.y + 36 + i * fs * 1.22), fs, Color(UI.INK, .5 if off_ else 1.0), null, 0)
		Words.raw -= 1
		var m := Rect2(x, c.end.y - 118, c.size.x - 44, 22)
		if ear.on: ear.paint(ui, m)
		else:
			var s := tell if tell else "Off. The game never plays this" if off_ else "%s, %s" % [said[at_][1], "your voice" if Voices.using(key()) else "original voice"]
			UI.text(ui, s, Vector2(x, m.get_center().y), UI.fit(s, 18, c.size.x - 44, UI.body()), Color("c92a14") if bad else UI.INK, UI.body(), 0)
	UI.hints(ui, [["Enter", "", "Finish this mark"], ["Shift Enter", "", "New line"]] if cur >= 0 else [["Tab", "", "Move around"], ["\\", "", "Save and go back"]])

func _pins() -> void:
	if about == "words" and pad and not clean:
		if pad.full: return
		for i in pad.here.size():
			var q: Rect2 = pad.here[i][1]
			if not q.has_area(): continue
			var on_: bool = pad.row() == pad.here[i][0]
			over.draw_rect(Rect2(shot.position + q.position * shot.size, q.size * shot.size).grow(3), Color("ffb81c") if on_ else Color("0b8f86"), false, 4 if on_ else 1.5)
		return
	if pad and pad.visible and not clean: return
	for i in pins.size():
		var p := _at(i)
		over.draw_circle(p, 17, UI.INK, true, -1, true)
		over.draw_circle(p, 14, Color("ffb81c") if i == cur else Color("f03a22"), true, -1, true)
		UI.text(over, str(i + 1), p, 18, UI.INK if i == cur else UI.CREAM, UI.body())
		if clean or i == cur: continue
		Words.raw += 1
		var s: String = pins[i].text.replace("\n", " ")
		if s.length() > 34: s = s.left(32) + "…"
		var w := UI.body().get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x + 24
		var q := Rect2(p.x + 22 if p.x + 22 + w < shot.position.x + shot.size.x else p.x - 22 - w, p.y - 15, w, 30)
		UI.cut(over, q, UI.CREAM, i, 3)
		UI.text(over, s, q.get_center(), 16, UI.INK, UI.body())
		Words.raw -= 1

func _wrap(s: String, fs: int, w: float) -> Array:
	var out := [""]
	for q in s.split(" "):
		var t: String = (out[-1] + " " + q).strip_edges()
		if out[-1] != "" and UI.display().get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > w: out.append(q)
		else: out[-1] = t
	return out
