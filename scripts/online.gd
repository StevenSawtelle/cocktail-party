extends Stage
## Host a game or join one with a code, then wait in the lobby together.
var top: Dictionary
var cast := []
var view_ := "door"      ## door, join, wait, desk (pick a character), lounge (the airport)
var btns: Array[Btn] = []
var box: LineEdit
var who_: LineEdit       ## your name
var t := 0.0
var home_: Btn
var port: Terminal       ## the airport, from the moment you are in
var been := false        ## you have checked in once already

func _ready() -> void:
	stage()
	top = Dress.canopy(self, 8.75)
	for i in Garnish.CAST.size(): cast.append(Garnish.make(self, i, Vector3((i - 5.5) * 1.72, 0, 1.2), .7))
	ui.draw.connect(_paint)
	N.changed.connect(_roster)
	home_ = Btn.back(ui, _undo)
	been = N.on
	_show("lounge" if N.on else "door")

## One step back from wherever this is.
func _undo() -> void:
	if G.busy: return
	if view_ == "desk" and been:
		_lounge()
		return
	G.save()
	N.leave()
	if view_ == "door": G.go("title")
	else: _show("door")

func _exit_tree() -> void:
	if not N.on and view_ == "wait": N.leave()

## The street outside is hidden while everyone is in the airport.
func _outside(v: bool) -> void:
	for n in get_children(): if n is Node3D and n != port: n.visible = v
	ui.get_parent().visible = v
	home_.visible = v
	if v: cam.make_current()

func _lounge() -> void:
	if port.away: port.step_out(false)
	been = true
	_show("lounge")

func _show(v: String) -> void:
	view_ = v
	if v in ["desk", "lounge"] and not port:
		port = Terminal.new()
		port.away = v == "desk"
		add_child(port)
		port.leave_for.connect(_start)
		port.checkin.connect(func(): _show("desk"))
		port.copy_code.connect(_copy)
		if v == "desk": port.step_out(true)
	elif v not in ["desk", "lounge"] and port:
		port.queue_free()
		port = null
	_outside(v != "lounge")
	if v == "lounge": set_meta("pausable", true)
	else: remove_meta("pausable")
	if v == "desk" and port and not port.away: port.step_out(true)
	for b in btns: b.queue_free()
	btns.clear()
	if box: box.queue_free(); box = null
	if who_: who_.queue_free(); who_ = null
	var m := ui.get_viewport_rect().size
	match v:
		"door":
			Dress.say(top, "Play online")
			G.remark("online")
			who_ = _field(G.opt.name, "Your name", Rect2(m.x / 2 - 160, 166, 440, 62), 34, 12)
			who_.text_changed.connect(func(s: String): G.opt.name = N.tidy(s))
			who_.focus_exited.connect(G.save)
			who_.text_submitted.connect(func(_s): btns[0].grab_focus())
			_btn("Host a game", Vector2(m.x / 2 - 400, 262), Vector2(380, 96), _host, 46)
			_btn("Join a game", Vector2(m.x / 2 + 20, 262), Vector2(380, 96), func(): _show("join"), 46)
		"join":
			Dress.say(top, "Type the code")
			box = _field(N.kept(), "ABC123", Rect2(m.x / 2 - 210, 176, 420, 96), 58, 40)
			box.text_submitted.connect(func(_s): _join())
			box.text_changed.connect(func(s: String):
				var c := box.caret_column
				box.text = s.to_upper()
				box.caret_column = c)
			_btn("Join", Vector2(m.x / 2 - 130, 296), Vector2(260, 74), _join, 40)
			_chain([box] + btns)
			box.grab_focus()
			box.select_all()
			return
		"wait":
			_btn("Cancel", Vector2(m.x / 2 - 110, m.y - 82), Vector2(220, 56), func(): N.leave(); _show("door"), 28)
		"desk":
			Dress.say(top, "Check in")
			G.remark("pick")
			_btn("Head to the lounge", Vector2(m.x / 2 - 170, m.y - 104), Vector2(340, 52), _lounge, 29).main()
		"lounge":
			G.remark("lobby")
			return
	if v == "door":
		_chain([who_, btns[0]])
		btns[1].focus_neighbor_top = btns[1].get_path_to(who_)
		btns[1].focus_neighbor_bottom = btns[1].get_path_to(who_)
	btns[0].grab_focus()

## Up and down go through these in order.
func _chain(l: Array) -> void:
	for i in l.size():
		l[i].focus_neighbor_top = l[i].get_path_to(l[i - 1])
		l[i].focus_neighbor_bottom = l[i].get_path_to(l[(i + 1) % l.size()])

func _field(s: String, hint: String, r: Rect2, f: int, most: int) -> LineEdit:
	var e := LineEdit.new()
	e.text = s
	e.position = r.position
	e.size = r.size
	e.alignment = HORIZONTAL_ALIGNMENT_CENTER
	e.max_length = most
	e.placeholder_text = hint
	e.add_theme_font_override("font", UI.display())
	e.add_theme_font_size_override("font_size", f)
	e.add_theme_color_override("font_color", UI.INK)
	e.add_theme_color_override("caret_color", UI.INK)
	e.add_theme_color_override("font_placeholder_color", Color(UI.INK, .3))
	for n in ["normal", "focus", "read_only"]: e.add_theme_stylebox_override(n, StyleBoxEmpty.new())
	ui.add_child(e)
	# ready to type the moment it is lit
	e.focus_entered.connect(func(): e.edit.call_deferred())
	return e

func _btn(s: String, p: Vector2, z: Vector2, cb: Callable, f: int) -> Btn:
	var b := Btn.make(ui, s, p, z, cb, btns.size(), f)
	btns.append(b)
	return b

func _host() -> void:
	G.save()
	_show("wait")
	if await N.start_host(): _show("desk")
	else: _show("door")

func _join() -> void:
	var c := box.text.strip_edges()
	if c == "": return
	_show("wait")
	if await N.start_join(c):
		# back into a game that is already going
		if N.sitting: G.come_back()
		else: _show("desk")
	elif view_ == "wait": _show("join")

func _copy() -> void:
	DisplayServer.clipboard_set(N.code)
	G.note("Code copied. Send it to your friends")

func _start(m: String) -> void:
	G.mode = m
	G.seat_online()
	G.go("setup")

func _roster() -> void:
	if view_ != "desk" or not N.on: return
	for r in N.roster:
		if cast[r.ch].mood != "happy": cast[r.ch].pop(7)

func _input(e: InputEvent) -> void:
	var f := get_viewport().gui_get_focus_owner()
	if f is LineEdit and not G.busy:
		# letters go in the box; arrows leave it, Esc goes back
		var letter: bool = e is InputEventKey and e.physical_keycode in [KEY_W, KEY_S]
		var side := "bottom" if e.is_action_pressed("ui_down") else "top" if e.is_action_pressed("ui_up") else ""
		if side and not letter:
			get_viewport().set_input_as_handled()
			f.get_node(f.get("focus_neighbor_" + side)).grab_focus()
		elif e.is_action_pressed("pause"):
			get_viewport().set_input_as_handled()
			G.save()
			if view_ == "door": G.go("title")
			else: _show("door")
		return
	if view_ != "desk" or not N.on or G.busy or G.sheet: return
	var d := int(e.is_action_pressed("ui_right")) - int(e.is_action_pressed("ui_left"))
	if d:
		get_viewport().set_input_as_handled()
		var c: int = N.mine().ch
		for k in cast.size():
			c = posmod(c + d, cast.size())
			if not N.roster.any(func(r): return r.ch == c): break
		G.sfx("blip", 1 + c * .06)
		N.want(c)

func _unhandled_input(e: InputEvent) -> void:
	if G.busy: return
	if view_ == "desk" and e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		for i in cast.size():
			var p := at(cast[i].position + Vector3(0, 1.5, 0))
			if absf(e.position.x - p.x) < 48 and absf(e.position.y - p.y) < 120:
				G.sfx("blip", 1 + i * .06)
				N.want(i)
	elif e.is_action_pressed("pause") and view_ == "wait":
		N.leave()
		_show("door")
	elif e.is_action_pressed("pause") and view_ in ["door", "join"]:
		if view_ == "door": G.go("title")
		else: _show("door")
	elif view_ == "desk" and (e.is_action_pressed("pause") or e.is_action_pressed("ui_cancel")): _undo()

func _process(dt: float) -> void:
	t += dt
	for i in cast.size():
		var who := N.roster.filter(func(r): return r.ch == i) if view_ == "desk" else []
		var on := not who.is_empty()
		var mine_: bool = on and who[0].id == N.id
		var g: Garnish = cast[i]
		g.mood = "happy" if on else "idle"
		g.scale = g.scale.lerp(Vector3.ONE * (1.16 if mine_ else 1.05 if on else .74), minf(1, dt * 12))
		g.position.z = lerpf(g.position.z, 2.3 if on else -.8, minf(1, dt * 12))
	ui.queue_redraw()

func _paint() -> void:
	var m := ui.size
	if view_ in ["door", "join"]: UI.hints(ui, [["Arrows", "Stick", "Choose"], ["Enter", "A", "Select"], ["Esc", "Start", "Back"]])
	if view_ == "door":
		UI.cut(ui, Rect2(m.x / 2 - 300, 162, 600, 70), UI.CREAM, 1, 5)
		UI.text(ui, "Name", Vector2(m.x / 2 - 270, 197), 26, Color("f03a22"), null, 0)
	if view_ == "join": UI.cut(ui, Rect2(m.x / 2 - 220, 170, 440, 108), UI.CREAM, 2, 6)
	if view_ == "wait":
		UI.cut(ui, Rect2(m.x / 2 - 320, 200, 640, 100), UI.CREAM, 2, 6)
		if Words.watching: Words.seen[N.status if N.status else "One moment"] = Rect2()
		var s := Words.t(N.status if N.status else "One moment") + ".".repeat(int(t * 3) % 4)
		UI.text(ui, s, Vector2(m.x / 2, 250), UI.fit(s, 40, 580), UI.INK)
	elif view_ in ["door", "join"] and N.status != "":
		var w := UI.body().get_string_size(Words.t(N.status), HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x + 50
		UI.cut(ui, Rect2(m.x / 2 - w / 2, 392, w, 46), Color("f03a22"), 1, 4)
		UI.text(ui, N.status, Vector2(m.x / 2, 415), 22, UI.CREAM, UI.body())
	if view_ != "desk": return
	UI.hints(ui, [["Left, Right", "Stick", "Character"], ["Enter", "A", "Done"], ["Esc", "Start", "Back"]])
	for k in N.roster.size():
		var r: Dictionary = N.roster[k]
		var p := at(cast[r.ch].position + Vector3(0, 4.6, 0)) - Vector2(0, 46 * (r.ch % 2))
		p.x = clampf(p.x, 80, m.x - 80)
		UI.cut(ui, Rect2(p - Vector2(68, 20), Vector2(136, 40)), G.colour({ch = r.ch}), k, 4)
		var called: String = r.name if r.get("name", "") != "" else "You" if r.id == N.id else "Player %d" % (k + 1)
		UI.text(ui, called, p, UI.fit(called, 22, 116), UI.INK)
