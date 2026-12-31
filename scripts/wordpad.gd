class_name WordPad extends Control
## Change the game's words. A list on one side, the words to change, and the host's line that goes with them.
## Two sizes: a column on the feedback page with what is on the screen, and a whole page with everything.
const ROW := 40.0
const HERE := "On this screen"
const DONE := "Changed by you"
var n: Notes               ## the page it sits on
var full := false
var here := []             ## [row, where on the picture, as drawn]
var groups := []
var at_group := 0
var gfrom := 0
var list := []             ## rows showing
var cur := -1
var from := 0
var ed: TextEdit
var sc: TextEdit           ## what the host says, when it is not the same words
var seek: LineEdit
var heads: Control         ## the list of groups
var body_: Control         ## the list of words
var b := {}
var voice := 0             ## which of the host lines that go with these words
var ear := Mic.new()
var take: AudioStreamWAV
var tell := ""
var bad := false
var warned := false
var was_script := ""

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(ear)
	ear.full.connect(_record)
	heads = _pane(func(e): _pick_group(gfrom + int(e.position.y / ROW)), func(d): gfrom = clampi(gfrom + d, 0, maxi(0, groups.size() - _fits(heads))))
	heads.draw.connect(_draw_heads)
	body_ = _pane(func(e): pick(from + int(e.position.y / ROW)); ed.grab_focus(), func(d): from = clampi(from + d, 0, maxi(0, list.size() - _fits(body_))))
	body_.draw.connect(_draw_list)
	ed = Notes.paper_box(self, "Your words", 24)
	sc = Notes.paper_box(self, "What the host says", 19)
	seek = LineEdit.new()
	seek.placeholder_text = "Search"
	Notes.dress_box(seek, 20)
	seek.text_changed.connect(func(_s): _fill())
	add_child(seek)
	for q in [["save", "Save", save, 26], ["orig", "Original", original, 24], ["play", "Play", _play, 24], ["rec", "Re-record", _record, 24], ["mute", "Turn off", _mute, 24], ["next", "", _other, 24]]:
		var x: Btn = Btn.make(self, q[1], Vector2.ZERO, Vector2(120, 46), q[2], b.size(), q[3])
		for c in x.mouse_entered.get_connections(): x.mouse_entered.disconnect(c.callable)
		b[q[0]] = x
	b.next.way = 1
	var some := []
	for r in Words.rows().values(): for g in r[1]: if g not in some: some.append(g)
	groups = [HERE, DONE, "What the host says", "Main menu", "Choosing characters", "Characters", "Setting up a game", "Online", "Board game", "Board: Starlite Lounge", "Board: Motel Pool", "Board: Sleeper Train", "Practice card", "Team intro", "All mini games"] + Mini.LIST.map(func(q): return q.name) + ["Results", "Everywhere"]
	groups = groups.filter(func(g): return g in some or g in [HERE, DONE])
	# the settings of each game, and the pages for making the game, last
	groups += some.filter(func(g): return g not in groups)
	_fill()

func _pane(click: Callable, wheel: Callable) -> Control:
	var c := Control.new()
	c.focus_mode = FOCUS_ALL
	c.clip_contents = true
	c.gui_input.connect(func(e):
		if not e is InputEventMouseButton or not e.pressed or ear.on: return
		if e.button_index == MOUSE_BUTTON_LEFT: click.call(e)
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN: wheel.call(1)
		elif e.button_index == MOUSE_BUTTON_WHEEL_UP: wheel.call(-1))
	add_child(c)
	return c

func _fits(c: Control) -> int: return maxi(1, int(c.size.y / ROW))

## Open at one size or the other, keeping whatever is picked.
func open(full_: bool) -> void:
	if not leave(true): return
	full = full_
	visible = true
	at_group = groups.find(HERE) if not full or here else 2
	seek.text = ""
	_fill()
	ed.grab_focus()

func _fill() -> void:
	if ed and cur >= 0: _write()
	var k: String = list[cur][0] if cur >= 0 and cur < list.size() else ""
	var q := seek.text.strip_edges().to_lower()
	var g: String = groups[at_group]
	list = []
	if full and q:
		for r in Words.rows().values(): if q in r[0].to_lower() or q in Words.mine.get(r[0], "").to_lower(): list.append(r)
	elif g == HERE: list = here.map(func(h): return h[0])
	elif g == DONE:
		for m in Words.mine: list.append(Words.rows().get(m, [m, [], []]))
	else: list = Words.rows().values().filter(func(r): return g in r[1])
	cur = -1
	from = 0
	for i in list.size(): if list[i][0] == k: cur = i
	pick(maxi(cur, 0) if list else -1)

func pick(i: int) -> void:
	if i >= list.size() or i != cur and cur >= 0 and not leave(): return
	cur = i
	voice = 0
	take = null
	warned = false
	_say("")
	_show()

func _show() -> void:
	var r := row()
	ed.text = Words.mine.get(r[0], r[0]) if r else ""
	ed.editable = not r.is_empty()
	was_script = "" if lines().is_empty() else Voices.script_of(line())
	sc.text = was_script
	ed.select_all()
	if cur >= 0: from = clampi(from, cur - _fits(body_) + 1, cur)

func row() -> Array: return list[cur] if cur >= 0 and cur < list.size() else []

## The host's lines that go with these words.
func lines() -> Array:
	var r := row()
	return Voices.all().filter(func(l): return l[0] in r[2]) if r else []
func line() -> Array: return lines()[voice]
func key() -> String: return line()[0]

## Is what the host says just these words again? Then changing one changes both.
func _same(l: Array) -> bool: return l[0].begins_with("g_") or l[0].begins_with("hi_") or Words.plain(l[2]) == Words.plain(row()[0])

func _new() -> String: return ed.text.replace("\n", " ").strip_edges() if not "\n" in row()[0] else ed.text.strip_edges()
func dirty() -> bool:
	return cur >= 0 and (_new() != Words.mine.get(row()[0], row()[0]) or sc.visible and sc.text.strip_edges() != was_script)

func _write() -> bool:
	if not dirty(): return true
	var k: String = row()[0]
	var s := _new()
	if s == k: s = ""
	var ok := Words.put(k, s)
	for l in lines():
		if l[0].begins_with("g_") or l[0].begins_with("hi_") or l[2] == k or not _same(l): continue
		var end: String = l[2][-1]
		ok = Words.put(l[2], s if s == "" or s[-1] in ".!?" or not end in ".!?" else s + end) and ok
	if sc.visible: ok = Words.put(line()[2], sc.text) and ok
	if not ok: _say("Could not save it. Is the disk full?", true)
	return ok

## The words, and the new recording if there is one.
func save() -> void:
	if cur < 0 or ear.on: return
	var had := dirty()
	if not _write(): return
	if take:
		if not Voices.keep(key(), take):
			_say("Could not save it. Is the disk full?", true)
			return
		n.touched[key()] = "recorded again"
		G.forget("say_" + key())
		take = null
		had = true
	warned = false
	if had: G.sfx("ding")
	_show()
	_say("Saved. The game uses it from now on" if had else "Nothing to save yet")

func original() -> void:
	if cur < 0 or ear.on: return
	ed.text = row()[0]
	if sc.visible: sc.text = line()[2]
	_write()
	_show()
	_say("Back to the original words")
	ed.grab_focus()

## Finished with these words. They save themselves; a new recording has to be kept on purpose.
func leave(sure := false) -> bool:
	if not ed: return true
	if ear.on:
		ear.cancel()
		_say("Stopped. Nothing was saved")
	if not _write(): return sure
	if take and not warned and not sure:
		warned = true
		_say("New recording not saved. Press again to leave it", true)
		return false
	take = null
	return true

func _say(s: String, bad_ := false) -> void:
	tell = s
	bad = bad_

func _pick_group(i: int) -> void:
	if i < 0 or i >= groups.size() or not leave(): return
	at_group = i
	gfrom = clampi(gfrom, i - _fits(heads) + 1, i)
	cur = -1
	seek.text = ""
	_fill()

# ---------- the host ----------
func _play() -> void: G.speak(take if take else Voices.find(key()))

func _mute() -> void:
	var off_ := not Voices.is_off(key())
	if not Voices.set_off([key()], off_): return _say("Could not save it. Is the disk full?", true)
	if off_: G.hush()
	n.touched[key()] = "turned off" if off_ else "turned on"
	_say("")

func _other() -> void:
	if not leave(): return
	voice = (voice + 1) % lines().size()
	_show()
	_say("")

func _record() -> void:
	warned = false
	if not ear.on:
		G.hush()
		_write()
		_say("")
		ear.start()
		return
	var w := ear.stop()
	if w == null: return _say("Nothing came through. Is the microphone allowed?", true)
	take = w
	_say("Not saved yet. Save it, or go again")
	G.speak(w)

# ---------- keys ----------
## True if the key was for this.
func keys(e: InputEventKey) -> bool:
	var k: int = e.physical_keycode
	var f := get_viewport().gui_get_focus_owner()
	if k in [KEY_UP, KEY_DOWN] and f != sc:
		var d := 1 if k == KEY_DOWN else -1
		if ear.on: pass
		elif f == heads: _pick_group(at_group + d)
		else:
			if cur + d >= 0: pick(cur + d)
			if f != seek: ed.grab_focus()
	elif k == KEY_TAB: tab(-1 if e.shift_pressed else 1)
	elif k in [KEY_ENTER, KEY_KP_ENTER] and f in [ed, sc]: save()
	elif k in [KEY_ENTER, KEY_KP_ENTER] and f in [seek, heads, body_]: ed.grab_focus()
	else: return false
	return true

func stops() -> Array:
	return ([seek, heads] if full else []) + ([ed, sc] + ["next", "play", "rec", "mute", "save", "orig"].map(func(q): return b[q])).filter(func(q): return q.visible and not (q is Btn and q.disabled))
func tab(d: int) -> void:
	var l := stops() + ([] if full else n.stops())
	var to: Control = l[posmod(l.find(get_viewport().gui_get_focus_owner()) + d, l.size())]
	to.grab_focus()
	if to in [ed, sc]: to.select_all()

# ---------- where everything goes ----------
func _col() -> Rect2:
	if not full: return n._side()
	var w := maxf(400, size.x * .36)
	return Rect2(size.x - w - 36, 118, w, size.y - 118 - 60)
func _card() -> Rect2:
	var c := _col()
	return Rect2(c.position.x, c.end.y - 182, c.size.x, 182)

func _process(_dt: float) -> void:
	if not visible: return
	mouse_filter = MOUSE_FILTER_STOP if full else MOUSE_FILTER_IGNORE
	var c := _col()
	var v := _card()
	heads.visible = full
	seek.visible = full
	var top_ := v.position.y - 164          # the words to change
	if full:
		var hw := 252.0
		heads.position = Vector2(36, 118)
		heads.size = Vector2(hw, floorf((size.y - 178) / ROW) * ROW)
		body_.position = Vector2(36 + hw + 20, 172)
		body_.size = Vector2(c.position.x - 24 - body_.position.x, floorf((size.y - 232) / ROW) * ROW)
		seek.position = Vector2(body_.position.x, 118)
		seek.size = Vector2(body_.size.x, 44)
		top_ = 150
	else:
		body_.position = c.position
		body_.size = Vector2(c.size.x, floorf((top_ - 34 - c.position.y) / ROW) * ROW)
	ed.position = Vector2(c.position.x, top_)
	ed.size = Vector2(c.size.x, v.position.y - 40 - 60 - top_ if not full else 128.0)
	var y := ed.position.y + ed.size.y + 10
	b.save.position = Vector2(c.position.x, y)
	b.save.size = Vector2(c.size.x * .5 - 6, 46)
	b.orig.position = Vector2(c.position.x + c.size.x * .5 + 6, y)
	b.orig.size = b.save.size
	var l := lines()
	var some := not l.is_empty()
	if voice >= l.size(): voice = 0
	b.save.disabled = cur < 0 or ear.on
	b.save.lit = take != null or dirty()
	b.orig.disabled = cur < 0 or ear.on or not Words.mine.has(row()[0]) and not dirty()
	sc.visible = some and not _same(line()) and line()[2] != row()[0]
	sc.position = v.position + Vector2(14, 14)
	sc.size = Vector2(v.size.x - 28, 64)
	var shown := ["play"] + (["rec"] if Voices.studio() else []) + ["mute"]
	for q in ["play", "rec", "mute"]: b[q].visible = some and q in shown
	b.next.visible = l.size() > 1
	b.next.position = Vector2(v.end.x - 42, v.position.y - 40)
	b.next.size = Vector2(40, 34)
	var w := (v.size.x - 40 - (shown.size() - 1) * 8) / shown.size()
	for i in shown.size():
		b[shown[i]].position = Vector2(v.position.x + 20 + i * (w + 8), v.end.y - 62)
		b[shown[i]].size = Vector2(w, 46)
	b.play.disabled = ear.on
	b.mute.disabled = ear.on
	b.next.disabled = ear.on
	b.rec.lit = ear.on
	if some:
		b.rec.text = "Stop" if ear.on else "Again" if take else "Re-record" if Voices.using(key()) else "Record"
		b.mute.text = "Turn on" if Voices.is_off(key()) else "Turn off"
	for q in b.values(): q.pivot_offset = q.size / 2
	for q in [self, heads, body_]: q.queue_redraw()

# ---------- picture ----------
func _draw() -> void:
	if full:
		draw_rect(Rect2(Vector2.ZERO, size), Color("0b4a58"))
		draw_rect(Rect2(0, 0, size.x, 12), Color("ff6a13"))
		UI.text(self, "All the words", Vector2(36, 62), 46, UI.CREAM, null, 0)
	if full: UI.hints(self, [["Up, Down", "", "Next words"], ["Enter", "", "Save"], ["Tab", "", "Move around"], ["\\", "", "Go back"]])
	var c := _col()
	var v := _card()
	var r := row()
	var x := c.position.x
	UI.text(self, "Change it to", Vector2(x, ed.position.y - 18), 22, UI.CREAM, null, 0)
	if r.is_empty(): return
	var also: Array = r[1].filter(func(g): return g != groups[at_group])
	var s := "{1} is filled in by the game" if "{1}" in r[0] else ("Also in %s" if groups[at_group] in r[1] else "In %s") % (", ".join(also) if also.size() < 3 else "%s and %d more places" % [also[0], also.size() - 1]) if also else ""
	Words.raw += 1
	if s: UI.text(self, s, Vector2(c.end.x, ed.position.y - 16), UI.fit(s, 17, c.size.x - 170, UI.body()), UI.CREAM, UI.body(), 2)
	if full and Words.mine.has(r[0]):
		s = "It was: " + r[0]
		UI.text(self, s, Vector2(x, b.save.position.y + 68), UI.fit(s, 18, c.size.x, UI.body()), UI.CREAM, UI.body(), 0)
	Words.raw -= 1
	if lines().is_empty():
		if tell: UI.text(self, tell, Vector2(x, v.position.y + 6), 18, Color("ffc53d"), UI.body(), 0)
		return
	UI.text(self, "The host says", Vector2(x, v.position.y - 20), 22, UI.CREAM, null, 0)
	UI.cut(self, v, UI.CREAM, 1, 4)
	if not sc.visible:
		Words.raw += 1
		s = _now()
		var fs := 25
		var t := n._wrap(s, fs, v.size.x - 44)
		while t.size() > 2 and fs > 15:
			fs -= 2
			t = n._wrap(s, fs, v.size.x - 44)
		for i in t.size(): UI.text(self, t[i], Vector2(x + 22, v.position.y + 32 + i * fs * 1.2), fs, UI.INK, null, 0)
		Words.raw -= 1
	var m := Rect2(x + 22, v.end.y - 96, v.size.x - 44, 20)
	if ear.on: ear.paint(self, m)
	else:
		s = tell if tell else "Off. The game never plays this" if Voices.is_off(key()) else "New words. Record them too?" if dirty() and Voices.studio() and not sc.visible else "Your voice" if Voices.using(key()) else "Original voice"
		UI.text(self, s, Vector2(m.position.x, m.get_center().y), UI.fit(s, 18, m.size.x, UI.body()), Color("c92a14") if bad else UI.INK, UI.body(), 0)

## What the host would say with the words as they are being typed.
func _now() -> String:
	var l := line()
	if not dirty(): return Voices.script_of(l)
	if l[0].begins_with("g_"): return _new() + "!"
	if l[0].begins_with("hi_"):
		var who: Dictionary = Garnish.CAST[int(l[0])]
		return "%s. %s" % [_new() if row()[0] == who.n else Words.yours(who.n), _new() if row()[0] == who.line else Words.yours(who.line)]
	return _new()

func _draw_heads() -> void:
	Words.raw += 1
	for i in mini(_fits(heads), groups.size() - gfrom):
		var k := gfrom + i
		var r := Rect2(2, i * ROW + 2, heads.size.x - 14, ROW - 8)
		if k == at_group and seek.text == "": UI.cut(heads, r, Color("ffb81c"), i, 3)
		UI.text(heads, groups[k], Vector2(12, r.get_center().y), UI.fit(groups[k], 19, r.size.x - 20, UI.body()), UI.INK if k == at_group and seek.text == "" else UI.CREAM, UI.body(), 0)
	Words.raw -= 1
	_bar(heads, gfrom, groups.size())

func _draw_list() -> void:
	Words.raw += 1
	for i in mini(_fits(body_), list.size() - from):
		var r: Array = list[from + i]
		var q := Rect2(2, i * ROW + 1, body_.size.x - 18, ROW - 8)
		var on_ := from + i == cur
		UI.cut(body_, q, Color("ffb81c") if on_ else UI.CREAM, i, 3)
		var s: String = Words.mine.get(r[0], r[0]).replace("\n", " ")
		var w := q.size.x - 28
		# a dot for words you changed, a speech bubble for ones the host says
		if r[2]:
			var c := Vector2(q.end.x - 22, q.get_center().y - 2)
			body_.draw_colored_polygon(PackedVector2Array([c + Vector2(-4, 6), c + Vector2(5, 6), c + Vector2(-5, 13)]), UI.INK)
			body_.draw_circle(c, 9, UI.INK, true, -1, true)
			w -= 30
		if Words.mine.has(r[0]):
			body_.draw_circle(Vector2(q.end.x - (46 if r[2] else 20), q.get_center().y), 6, Color("f03a22"), true, -1, true)
			w -= 24
		var f := UI.fit(s, 19, w, UI.body())
		if f < 14:
			while s.length() > 4 and UI.body().get_string_size(s + "…", HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x > w: s = s.left(-1)
			s += "…"
			f = 14
		UI.text(body_, s, Vector2(14, q.get_center().y), f, UI.INK, UI.body(), 0)
	Words.raw -= 1
	if list.is_empty(): UI.text(body_, "Nothing here yet", Vector2(8, 22), 20, UI.CREAM, UI.body(), 0)
	_bar(body_, from, list.size())

func _bar(c: Control, at: int, all: int) -> void:
	var k := _fits(c)
	if all <= k: return
	c.draw_rect(Rect2(c.size.x - 7, 0, 5, c.size.y), Color(UI.INK, .4))
	c.draw_rect(Rect2(c.size.x - 7, c.size.y * at / all, 5, c.size.y * k / all), UI.CREAM)
