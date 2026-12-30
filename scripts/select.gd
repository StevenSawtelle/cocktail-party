extends Stage
## Pick your garnish. Players choose one after another; bots take what is left.
## Up to four people can share this computer. Whatever you pick with is yours for the whole game.
var cast := []
var cur := 0
var picks := []
var humans := clampi(G.humans, 1, 4) if G.duo else 1
var claimed := []        ## the keys or pad each player picked with
var bn: Btn              ## how many are playing
var bp: Btn              ## opens the page with the code for phones
var bb: Btn              ## how good the bots are
var ticks := []          ## who drinks
var done := false
var top: Dictionary

func _ready() -> void:
	stage()
	top = Dress.canopy(self, 8.75)
	for i in Garnish.CAST.size(): cast.append(Garnish.make(self, i, Vector3((i - 5.5) * 1.8, 0, 1.2), .7))
	ui.draw.connect(_paint)
	Btn.back(ui, _undo)
	bn = Btn.make(ui, "", Vector2.ZERO, Vector2(206, 52), _count.bind(1), 1, 24)
	bn.steps(_count)
	bp = Btn.make(ui, "Add phones", Vector2.ZERO, Vector2(190, 46), G.phone_card, 0, 24)
	bp.focus_mode = Control.FOCUS_NONE
	bb = Btn.make(ui, "", Vector2.ZERO, Vector2(232, 52), _smart.bind(1), 2, 24)
	bb.steps(_smart)
	ticks = G.drink_row(ui, Vector2.ZERO, 52, 22, [138, 130, 226])
	var l := [bn, bb] + ticks
	for i in l.size():
		# the mouse only lights these while it is over them, so the arrows still choose a character
		l[i].mouse_exited.connect(l[i].release_focus)
		l[i].set_meta("shy", true)
		if i < 2: continue
		l[i].focus_neighbor_left = l[i].get_path_to(l[i - 1] if i > 2 else l[4])
		l[i].focus_neighbor_right = l[i].get_path_to(l[i + 1] if i < 4 else l[2])
	G.phones.changed.connect(_phones)
	_phones()
	G.remark("pick")

## Enough phones for everybody? Then nobody needs the keyboard, and the phones pick one after another.
func _phones() -> void:
	if done: return
	if picks.is_empty(): humans = clampi(G.phones.here().size(), humans, 4)
	_show()
func _all_phones() -> bool: return humans > 1 and G.phones.here().size() >= humans and claimed.all(func(h): return _is_phone(h))
func _is_phone(h: String) -> bool: return h.begins_with("pad") and int(h.trim_prefix("pad")) >= Phones.FIRST
## Whose phone it is waiting for, or nobody's.
func _turn() -> String:
	if done or picks.size() >= humans or not _all_phones(): return ""
	for d in G.phones.here(): if "pad%d" % d not in claimed: return "pad%d" % d
	return ""
func _phone(h: String) -> int: return int(h.trim_prefix("pad")) - Phones.FIRST + 1

var _told := ""
## Each phone says whether it is its turn.
func _tell() -> void:
	var q := _turn()
	for d in G.phones.here():
		var h := "pad%d" % d
		var i := claimed.find(h)
		if i >= 0: G.phones.say(d, Garnish.CAST[picks[i]].n, G.colour({ch = picks[i]}).to_html(false))
		elif h == q: G.phones.say(d, "Your pick")
		else: G.phones.say(d, "Phone %d" % _phone(h))
		if h == q and _told != q and humans > 1: G.phones.buzz(d, 120)
	_told = q

## How many people are at this computer.
func _count(d: int) -> void:
	if picks.size(): return
	humans = posmod(humans - 1 + d, 4) + 1
	_show()

func _smart(d: int) -> void:
	G.opt.bots = posmod(G.opt.bots + d, G.BOTS.size())
	G.save()
	_show()

func _show() -> void:
	var q := _turn()
	Dress.say(top, "Phone %d, pick one" % _phone(q) if q else "Player %d, pick one" % (picks.size() + 1) if humans > 1 else "Pick your garnish")
	_tell()
	bn.text = "Players: %d" % humans
	bn.visible = not done and picks.is_empty()
	bb.text = "Bots: %s" % G.BOTS[G.opt.bots]
	bb.visible = not done and humans < 4
	bp.visible = not done and humans > 1
	for b in ticks: b.visible = not done

## One step back: the last pick, or the main menu.
func _undo() -> void:
	if done or G.busy: return
	if picks.is_empty(): G.go("title")
	else:
		cast[picks.pop_back()].mood = "idle"
		claimed.pop_back()
		_show()

func _leave_row() -> void:
	for b in [bn, bb] + ticks: b.release_focus()

## Down goes to the players, the bots, then to who drinks. Up goes back to the characters.
func _input(e: InputEvent) -> void:
	if done or G.busy or G._pause or G.notes or G.sheet: return
	var f := get_viewport().gui_get_focus_owner()
	var rows := [bn, bb, ticks[0]].filter(func(b): return b.visible)
	if f in ticks: f = ticks[0]
	if f == null or f not in rows: return
	if e.is_action_pressed("ui_up"): _leave_row()
	elif e.is_action_pressed("ui_down"): rows[(rows.find(f) + 1) % rows.size()].grab_focus()
	else: return
	get_viewport().set_input_as_handled()

func _move(d: int) -> void:
	for k in cast.size():
		cur = posmod(cur + d, cast.size())
		if cur not in picks: break
	_leave_row()
	G.sfx("blip", 1 + cur * .06)
	cast[cur].pop(4)

func _unhandled_input(e: InputEvent) -> void:
	if done or G.busy: return
	# everyone needs keys or a pad of their own
	var q := _turn()
	if q and _is_phone(G.hand_of(e)) and G.hand_of(e) != q and G.hand_of(e) not in claimed:
		# somebody else's go. They may still change how many are playing
		if e.is_action_pressed("ui_accept"):
			_nope = 1.6
			_nope_who = -1
			G.sfx("lose", 1.3)
		if not e.is_action_pressed("ui_down") and not e.is_action_pressed("pause") and not e.is_action_pressed("ready"): return
	if G.hand_of(e) in claimed and not e.is_action_pressed("pause"):
		if e.is_action_pressed("ui_accept"):
			_nope = 1.6
			_nope_who = claimed.find(G.hand_of(e))
			G.sfx("lose", 1.3)
		return
	if e.is_action_pressed("ready") and humans > 1: G.phone_card()
	elif e.is_action_pressed("ui_down"): (bn if bn.visible else bb if bb.visible else ticks[0]).grab_focus()
	elif e.is_action_pressed("ui_left"): _move(-1)
	elif e.is_action_pressed("ui_right"): _move(1)
	elif e.is_action_pressed("pause") or e.is_action_pressed("ui_cancel"):
		_undo()
	elif e.is_action_pressed("ui_accept"): _pick(q if q else G.hand_of(e))
	elif e is InputEventMouse:
		for i in cast.size():
			var p := at(cast[i].position + Vector3(0, 1.5, 0))
			if absf(e.position.x - p.x) < 48 and absf(e.position.y - p.y) < 130 and i not in picks:
				_leave_row()
				if cur != i:
					cur = i
					cast[i].pop(4)
					G.sfx("blip", 1 + i * .06)
				if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT and humans == 1: _pick("")

var _nope := 0.0         ## they pressed a key that belongs to somebody else
var _nope_who := 0
func _pick(hand: String) -> void:
	if cur in picks: return
	claimed.append(hand if hand else "wasd")
	picks.append(cur)
	cast[cur].mood = "happy"
	cast[cur].pop(8)
	G.sfx("join")
	G.say("hi_%d" % cur)
	if picks.size() < humans:
		if picks.size() == 1: G.then("pick2")
		_move(1)
		_show()
		return
	done = true
	G.humans = humans
	if humans > 1: G.wire(claimed)
	G.seat(picks)
	_show()
	Dress.say(top, "Bots, take a seat" if humans < 4 else "Let's pour")
	if humans < 4: G.then("bots")
	await wait(.7)
	for p in G.players:
		if not p.human:
			cast[p.ch].mood = "happy"
			cast[p.ch].pop(7)
			picks.append(p.ch)
			G.sfx("join", 1.2)
			await wait(.35)
	await wait(.8)
	G.go("setup")

func _process(dt: float) -> void:
	for i in cast.size():
		var on: bool = i == cur and not done
		var g: Garnish = cast[i]
		var out := done and i not in picks
		g.scale = g.scale.lerp(Vector3.ONE * (1.16 if on else .56 if out else .7), minf(1, dt * 12))
		g.position.z = lerpf(g.position.z, 2.3 if on else -1.4 if out else .9, minf(1, dt * 12))
	var s := ui.size
	# one row, in the middle
	var x := s.x / 2 - (206 + 14 + 232 + 24 + 150 + 138 + 130 + 226 + 20) / 2.0
	bn.position = Vector2(x, s.y - 104)
	bb.position = Vector2(x + 206 + 14, s.y - 104)
	x += 206 + 14 + 232 + 24 + 150
	for t in ticks:
		t.position = Vector2(x, s.y - 104)
		x += t.size.x + 10
	_nope -= dt
	ui.queue_redraw()

func _paint() -> void:
	for i in picks.size():
		# at their feet, clear of the card with the name on it
		var p := at(cast[picks[i]].position) + Vector2(0, 13)
		var hum := i < humans
		UI.cut(ui, Rect2(p - Vector2(34, 15), Vector2(68, 30)), G.colour({ch = picks[i]}), i, 3)
		UI.text(ui, ("P%d" % (i + 1) if humans > 1 else "You") if hum else "Bot", p, 20, UI.INK)
	if done: return
	UI.hints(ui, [["Left, Right", "Stick", "Choose"], ["Enter", "A", "Pick"], ["Down", "Down", "More choices"]] + ([["R", "Y", "Add phones"]] if humans > 1 else []) + [["Esc", "Start", "Back"]])
	var wd := Rect2(ticks[0].position - Vector2(148, -4), Vector2(138, 44))
	UI.cut(ui, wd, Color("0b4a58"), 2, 4)
	UI.text(ui, "Who drinks", wd.get_center(), 18, UI.CREAM)
	if humans > 1: _who_has_what()
	var c: Dictionary = Garnish.CAST[cur]
	var p := at(Vector3(cast[cur].position.x, 5.35, 1))
	var w := UI.body().get_string_size(Words.t(c.line), HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x + 56
	if humans > 1: p.y += 48
	p.x = clampf(p.x, w / 2 + 16, ui.size.x - w / 2 - 16)
	UI.cut(ui, Rect2(p - Vector2(w / 2, 50), Vector2(w, 100)), UI.CREAM, cur)
	UI.text(ui, c.n, p - Vector2(0, 16), 44, UI.INK)
	UI.text(ui, c.line, p + Vector2(0, 24), 20, UI.INK, UI.body())

## Every way to play, and who has taken which.
func _who_has_what() -> void:
	var pads := G.pads()
	var l := [["wasd", "WASD and Space"], ["arrows", "Arrows and Enter"]] if not _all_phones() else []
	for i in pads.size(): l.append(["pad%d" % pads[i], "Phone %d" % (pads[i] - Phones.FIRST + 1) if pads[i] >= Phones.FIRST else "Controller" if i + 1 == pads.size() or pads[i + 1] >= Phones.FIRST and i == 0 else "Controller %d" % (i + 1)])
	l = l.slice(0, 6)
	var w := minf(262, (ui.size.x - 40) / (l.size() + 1) - 14)
	var y := at(Vector3(0, 7.25, 1)).y
	var short := humans - 2 - pads.size()
	var n := picks.size() + 1
	var q := _turn()
	var say := "Wait for Phone %d to pick" % _phone(q) if q and _nope > 0 else "Everyone picks on their own phone" if q else "That is Player %d's. Use another" % (_nope_who + 1) if _nope > 0 else ("Add a phone or a controller for Player %d" % humans if short == 1 else "Add %d phones or controllers for this many" % short) if short > 0 else "Move and pick with what you want to play with" if picks.is_empty() else "Player %d: use different keys or a controller" % n
	var sw := UI.body().get_string_size(Words.t(say), HORIZONTAL_ALIGNMENT_LEFT, -1, 21).x + 44
	UI.cut(ui, Rect2(ui.size.x / 2 - sw / 2, y + 50, sw, 34), Color("ffc53d") if _nope > 0 or short > 0 else UI.CREAM, 1, 3)
	UI.text(ui, say, Vector2(ui.size.x / 2, y + 67), 21, UI.INK, UI.body())
	bp.position = Vector2(ui.size.x / 2 + (l.size() - (l.size() + 1) / 2.0) * (w + 14) + 7, y)
	bp.size = Vector2(w, 46)
	for i in l.size():
		var r := Rect2(ui.size.x / 2 + (i - (l.size() + 1) / 2.0) * (w + 14) + 7, y, w, 46)
		var by := claimed.find(l[i][0])
		var none: bool = l[i][0] == ""
		UI.cut(ui, r, G.colour({ch = picks[by]}) if by >= 0 else Color("0b4a58"), i, 4)
		var s: String = "Player %d" % (by + 1) if by >= 0 else l[i][1]
		UI.text(ui, s, r.get_center(), UI.fit(s, 24 if not none else 20, w - 24), UI.INK if by >= 0 else Color(UI.CREAM, .55) if none else UI.CREAM)
