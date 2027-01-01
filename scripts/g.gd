extends Node
## Everything that lasts between screens: players, options, sounds, controls and screen changes.

const KEYS := ["A", "F", "J", "L"]
const BOTS := ["Easy", "Normal", "Tough"]
const LIMITS := [4, 8, 12, 20]
## Who drinks after a mini game. Any of these together, kept in opt.who.
enum {WINNER = 1, LOSER = 2, BOTTED = 4}
const DRINKERS := [[WINNER, "Winner"], [LOSER, "Loser"], [BOTTED, "Beaten by a bot"]]

var mode := "mini"        ## mini or board
var mini := "lastcall"    ## the mini game last played
var humans := 1
var rounds := 3
var board := "air"        ## which board: air, star or pool
var crowd := 4             ## seats at the table, bots included. More than four plays the games with room for it
var players: Array = []   ## {ch, name, human, slot, sips, tips, shakers, pos, pts, wins}
var OPTIONS := "user://options.cfg"     ## tests save theirs somewhere else
## The settings, as the options page keeps them: volumes from 0 to 10, and which choice is picked for the rest.
var opt := {master = 10, tune = 8, fx = 10, vox = 10, song = 0, away = true, full = false, turn = 0, shake = true, smooth = 2, rate = 0, fps = false,
	clean = 0, bots = 1, limit = 1, who = 2, learn = true, keys = true, mouse = false, buzz = true, name = "",
	dev = OS.has_feature("dev") or OS.has_feature("editor")}     # on from the start in the maker's own copy, off in everybody else's
## [file, name] of every song you can choose.
const SONGS := [["theme", "Cocktail Party"], ["board", "Starlite Lounge"], ["party", "Dust Devil Surf"], ["palms", "Palm Shadows"], ["getaway", "The Getaway Car"], ["chacha", "Cha Cha Cactus"],
	["torch", "Torchlight"], ["booth", "The Corner Booth"], ["mambo", "Motel Mambo"], ["vacancy", "Vacancy Shuffle"], ["rocket", "Rocket Lounge"]]
## In a mix, every place has a song that suits it. Anything not here takes the next one along.
const SUITS := {title = "theme", select = "theme", setup = "theme", online = "rocket", results = "theme", star = "board", pool = "palms", air = "getaway", train = "rocket",
	conga = "party", laststool = "party", badbatch = "torch", barfight = "getaway", barfight2 = "mambo", stumble = "torch", bullseye = "booth", poolsharks = "palms", poolsharks2 = "palms", tower = "booth", lastcall = "vacancy", usual = "chacha", pour = "booth", topshelf = "vacancy",
	barcrawl = "party", kegking = "mambo", barslide = "chacha", tabdodgers = "vacancy", bouncer = "getaway", shakeit = "torch", traychic = "chacha", maze = "getaway", corkpop = "mambo", bus = "palms", rocks = "rocket",
	flipcup = "party", flipcup2 = "rocket", kingscup = "booth", rackem = "vacancy", ragecage = "mambo", pubgolf = "palms", rings = "party", walkline = "booth", walkline2 = "booth", threeleg = "chacha", mexico = "chacha", pyramid = "palms", spoons = "chacha", governor = "vacancy", medusa = "torch", nailedit = "mambo", horserace = "getaway", baseball = "party", chandelier = "booth", fakeid = "getaway",
	highnoon = "torch", lastolive = "booth", pourdecisions = "vacancy", blindbar = "chacha", champagne = "booth", bubbly = "vacancy", topshelf2 = "party", bill = "chacha", dancefloor = "party", cartderby = "getaway", hangover = "palms"}
var screen: Node
var busy := false
var pace := 1.0           ## normal game speed; tests raise it
var auto := 0             ## tests let a bot play your character
var drill := 0.0          ## tests: how long to practise before getting ready
var _wipe: Control
var _w := 0.0
var _tag: Control
var _note := ""
var _note_t := 0.0
var _snd := {}
var _voices: Array[AudioStreamPlayer] = []
var _pour: AudioStreamPlayer
var _pause: CanvasLayer

## Every camera draws ink, and everything that moves has its number, without anybody having to remember it.
func _made(n: Node) -> void:
	if n is Camera3D: Ink.attach.call_deferred(n)
	elif n is Label3D:
		if n.layers == 1: n.layers = Ink.WORDS
	elif n is MeshInstance3D and n.has_meta("tag"):
		if _new.is_empty(): _number.call_deferred()
		_new.append(n.get_instance_id())

## One call for all of them, at the end of the frame, when whatever was merged is gone.
var _new := PackedInt64Array()
func _number() -> void:
	var l := _new
	_new = PackedInt64Array()
	for i in l: if is_instance_id_valid(i): Kit.tag(instance_from_id(i))

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().node_added.connect(_made)
	randomize()
	var f := ConfigFile.new()
	if f.load(OPTIONS) == OK:
		for k in opt: opt[k] = f.get_value("options", k, opt[k])
		# how sound was kept before 0.23
		if not f.has_section_key("options", "master"):
			opt.master = 10 if f.get_value("options", "sound", true) else 0
			opt.tune = [0, 4, 8][clampi(f.get_value("options", "music", 2), 0, 2)]
			opt.vox = 10 if f.get_value("options", "voice", true) else 0
	opt.song = clampi(opt.song, 0, SONGS.size())
	opt.bots = clampi(opt.bots, 0, 2)
	opt.limit = clampi(opt.limit, 0, LIMITS.size() - 1)
	opt.who = int(opt.who) & 7
	Tune.load_()
	_controls()
	_sounds()
	var l := CanvasLayer.new()
	l.layer = 50
	add_child(l)
	_wipe = Control.new()
	_wipe.set_anchors_preset(Control.PRESET_FULL_RECT)
	_wipe.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_wipe.draw.connect(_draw_wipe)
	l.add_child(_wipe)
	_tag = Control.new()
	_tag.set_anchors_preset(Control.PRESET_FULL_RECT)
	_tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tag.draw.connect(_draw_tag)
	l.add_child(_tag)
	N.lost.connect(_on_lost)
	phones = Phones.new()
	add_child(phones)
	for k in opt: if k != "full": applied(k)
	if opt.full: get_window().mode = Window.MODE_FULLSCREEN
	screen = load("res://scripts/title.gd").new()
	get_tree().root.add_child.call_deferred(screen)
	tune_for("title")

func _exit_tree() -> void:
	Kit._mats.clear()
	Kit._geo.clear()
	UI._d = null
	UI._b = null

func save() -> void:
	var f := ConfigFile.new()
	for k in opt: f.set_value("options", k, opt[k])
	f.save(OPTIONS)

# ---------- controls ----------
func _controls() -> void:
	for i in 4:
		var n := "hit%d" % i
		InputMap.add_action(n)
		_key(n, [KEY_SPACE, KEY_F, KEY_J, KEY_L][i])
		var j := InputEventJoypadButton.new()
		j.device = i if i else -1
		j.button_index = JOY_BUTTON_A
		InputMap.action_add_event(n, j)
	# WASD works in the menus too
	for a in [["ui_left", KEY_A], ["ui_right", KEY_D], ["ui_up", KEY_W], ["ui_down", KEY_S]]: _key(a[0], a[1])
	# Godot leaves controllers out of its menus: A selects, B goes back, and any controller can move about
	for a in [["ui_accept", JOY_BUTTON_A], ["ui_cancel", JOY_BUTTON_B], ["ui_left", JOY_BUTTON_DPAD_LEFT, JOY_AXIS_LEFT_X, -1.0], ["ui_right", JOY_BUTTON_DPAD_RIGHT, JOY_AXIS_LEFT_X, 1.0], ["ui_up", JOY_BUTTON_DPAD_UP, JOY_AXIS_LEFT_Y, -1.0], ["ui_down", JOY_BUTTON_DPAD_DOWN, JOY_AXIS_LEFT_Y, 1.0]]:
		var j0 := InputEventJoypadButton.new()
		j0.device = -1
		j0.button_index = a[1]
		InputMap.action_add_event(a[0], j0)
		if a.size() > 2:
			var v0 := InputEventJoypadMotion.new()
			v0.device = -1
			v0.axis = a[2]
			v0.axis_value = a[3]
			InputMap.action_add_event(a[0], v0)
	_key("hit0", KEY_ENTER)
	var m := InputEventMouseButton.new()
	m.button_index = MOUSE_BUTTON_LEFT
	InputMap.action_add_event("hit0", m)
	# platform games
	for a in [["left", [KEY_LEFT, KEY_A], JOY_BUTTON_DPAD_LEFT, -1], ["right", [KEY_RIGHT, KEY_D], JOY_BUTTON_DPAD_RIGHT, 1], ["jump", [KEY_SPACE, KEY_UP, KEY_W], JOY_BUTTON_A, 0], ["shove", [KEY_X, KEY_SHIFT], JOY_BUTTON_X, 0], ["down", [KEY_DOWN, KEY_S], JOY_BUTTON_DPAD_DOWN, 0]]:
		InputMap.add_action(a[0], .3)
		for k in a[1]: _key(a[0], k)
		var j := InputEventJoypadButton.new()
		j.device = -1
		j.button_index = a[2]
		InputMap.action_add_event(a[0], j)
		if a[3]:
			var v := InputEventJoypadMotion.new()
			v.device = -1
			v.axis = JOY_AXIS_LEFT_X
			v.axis_value = a[3]
			InputMap.action_add_event(a[0], v)
	# a click does what X does
	InputMap.action_add_event("shove", m)
	# the stick drops you through a shelf too. A real push, not a wobble while running
	InputMap.action_set_deadzone("down", .6)
	var low := InputEventJoypadMotion.new()
	low.device = -1
	low.axis = JOY_AXIS_LEFT_Y
	low.axis_value = 1
	InputMap.action_add_event("down", low)
	# walking round in 3D
	for a in [["fwd", [KEY_UP, KEY_W], JOY_BUTTON_DPAD_UP, JOY_AXIS_LEFT_Y, -1], ["back", [KEY_DOWN, KEY_S], JOY_BUTTON_DPAD_DOWN, JOY_AXIS_LEFT_Y, 1], ["hop", [KEY_SPACE], JOY_BUTTON_A, -1, 0], ["turn_left", [KEY_Q], -1, JOY_AXIS_RIGHT_X, -1], ["turn_right", [KEY_E], -1, JOY_AXIS_RIGHT_X, 1]]:
		InputMap.add_action(a[0], .3)
		for k in a[1]: _key(a[0], k)
		if a[2] >= 0:
			var j := InputEventJoypadButton.new()
			j.device = -1
			j.button_index = a[2]
			InputMap.action_add_event(a[0], j)
		if a[4]:
			var v := InputEventJoypadMotion.new()
			v.device = -1
			v.axis = a[3]
			v.axis_value = a[4]
			InputMap.action_add_event(a[0], v)
	for a in [["pause", KEY_ESCAPE, JOY_BUTTON_START], ["swap", KEY_X, JOY_BUTTON_X], ["power", KEY_C, JOY_BUTTON_B], ["ready", KEY_R, JOY_BUTTON_Y], ["skip", KEY_K, JOY_BUTTON_BACK], ["watch", KEY_V, JOY_BUTTON_RIGHT_SHOULDER], ["who", KEY_T, JOY_BUTTON_LEFT_SHOULDER]]:
		InputMap.add_action(a[0])
		_key(a[0], a[1])
		var j := InputEventJoypadButton.new()
		j.device = -1
		j.button_index = a[2]
		InputMap.action_add_event(a[0], j)
	var right := InputEventMouseButton.new()
	right.button_index = MOUSE_BUTTON_RIGHT
	InputMap.action_add_event("power", right)

func _key(action: String, code: Key) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = code
	InputMap.action_add_event(action, e)

func hit(p: Dictionary) -> bool: return p.human and not _pause and Input.is_action_just_pressed(k(p, "hit0"))

func held(p: Dictionary) -> bool: return p.human and not _pause and Input.is_action_pressed(k(p, "hit0"))

func any_hit() -> bool: return not _pause and players.any(func(p): return p.human) and Input.is_action_just_pressed("hit0")

# ---------- up to four players, one computer ----------
## Each has a hand: the keys or the pad that belong to them. "keys" is the whole keyboard and the mouse.
## The plain actions still answer to everything, so menus work for all of them.
var duo := false
var hands := ["wasd", "arrows"]
const HANDS := {
	wasd = {left = [KEY_A], right = [KEY_D], fwd = [KEY_W], back = [KEY_S], down = [KEY_S], jump = [KEY_SPACE, KEY_W], hop = [KEY_SPACE], shove = [KEY_F], power = [KEY_G], ready = [KEY_R], hit0 = [KEY_SPACE, KEY_F]},
	arrows = {left = [KEY_LEFT], right = [KEY_RIGHT], fwd = [KEY_UP], back = [KEY_DOWN], down = [KEY_DOWN], jump = [KEY_ENTER, KEY_UP, KEY_KP_ENTER], hop = [KEY_ENTER, KEY_KP_ENTER], shove = [KEY_SLASH, KEY_KP_0], power = [KEY_PERIOD, KEY_KP_PERIOD], ready = [KEY_P], hit0 = [KEY_ENTER, KEY_KP_ENTER, KEY_SLASH]},
	keys = {left = [KEY_A, KEY_LEFT], right = [KEY_D, KEY_RIGHT], fwd = [KEY_W, KEY_UP], back = [KEY_S, KEY_DOWN], down = [KEY_S, KEY_DOWN], jump = [KEY_SPACE, KEY_W, KEY_UP], hop = [KEY_SPACE], shove = [KEY_X, KEY_SHIFT, KEY_F], power = [KEY_C, KEY_G], ready = [KEY_R], hit0 = [KEY_SPACE, KEY_ENTER]}}
const PADS := {left = JOY_BUTTON_DPAD_LEFT, right = JOY_BUTTON_DPAD_RIGHT, fwd = JOY_BUTTON_DPAD_UP, back = JOY_BUTTON_DPAD_DOWN, down = JOY_BUTTON_DPAD_DOWN, jump = JOY_BUTTON_A, hop = JOY_BUTTON_A, shove = JOY_BUTTON_X, power = JOY_BUTTON_B, ready = JOY_BUTTON_Y, hit0 = JOY_BUTTON_A}
const STICK := {left = [JOY_AXIS_LEFT_X, -1.0], right = [JOY_AXIS_LEFT_X, 1.0], fwd = [JOY_AXIS_LEFT_Y, -1.0], back = [JOY_AXIS_LEFT_Y, 1.0], down = [JOY_AXIS_LEFT_Y, 1.0]}
## The same choices in a menu's words, for games that listen for single presses.
const MENU := {ui_left = "left", ui_right = "right", ui_up = "fwd", ui_down = "back", ui_accept = "hit0"}
## What a key is called for each hand.
const CAPS := {
	wasd = {"Arrows": "WASD", "Arrows or mouse": "WASD", "Space or click": "Space", "X or click": "F", "Down": "S", "Up": "W", "Left, Right": "A, D", "Up, Down": "W, S", "X": "F", "C or right click": "G", "Hold Space": "Hold Space"},
	arrows = {"Arrows or mouse": "Arrows", "Space": "Enter", "Space or click": "Enter", "X or click": "/", "X": "/", "C or right click": ".", "R": "P", "Hold Space": "Hold Enter"},
	keys = {}}

## The name of this player's own version of a control.
func k(p: Dictionary, a: String) -> String: return "%s_%d" % [a, p.get("hand", 0)] if duo else a

## Give every player their controls. If only one is on the keyboard, they get all of it.
func wire(l: Array) -> void:
	hands = l.duplicate()
	var typing := range(l.size()).filter(func(i): return not l[i].begins_with("pad"))
	if typing.size() == 1: hands[typing[0]] = "keys"
	for i in l.size():
		for n in PADS:
			var act := "%s_%d" % [n, i]
			if InputMap.has_action(act): InputMap.erase_action(act)
			InputMap.add_action(act, .6 if n == "down" else .3)     # a real push down, not a wobble while running
			if hands[i].begins_with("pad"):
				var j := InputEventJoypadButton.new()
				j.device = int(hands[i].trim_prefix("pad"))
				j.button_index = PADS[n]
				InputMap.action_add_event(act, j)
				if STICK.has(n):
					var v := InputEventJoypadMotion.new()
					v.device = j.device
					v.axis = STICK[n][0]
					v.axis_value = STICK[n][1]
					InputMap.action_add_event(act, v)
				continue
			for c in HANDS[hands[i]][n]: _key(act, c)
			if hands[i] == "keys" and n in ["shove", "hit0"]:
				var m := InputEventMouseButton.new()
				m.button_index = MOUSE_BUTTON_LEFT
				InputMap.action_add_event(act, m)
			if hands[i] == "keys" and n == "power":
				var m := InputEventMouseButton.new()
				m.button_index = MOUSE_BUTTON_RIGHT
				InputMap.action_add_event(act, m)

## The ticks for who drinks, in a row. They save themselves.
func drink_row(par: Node, at: Vector2, high: float, fs: int, wide: Array) -> Array:
	var l := []
	for i in DRINKERS.size():
		var b: Btn = Btn.make(par, DRINKERS[i][1], at, Vector2(wide[i], high), func():
			opt.who = opt.who ^ DRINKERS[i][0]
			l[i].tick = int(opt.who & DRINKERS[i][0] > 0)
			save(), i, fs)
		b.tick = int(opt.who & DRINKERS[i][0] > 0)
		l.append(b)
		at.x += wide[i] + 10
	return l

## Did this player do this menu thing? With one player anything counts.
func did(p: Dictionary, e: InputEvent, a: String) -> bool: return e.is_action_pressed(k(p, MENU[a]) if duo else a)

## May this player use the mouse?
func mouse(p: Dictionary) -> bool: return not duo or hands[p.get("hand", 0)] == "keys"

## Do they want the mouse to steer as well? Set in the options, and only where a game can use it.
func steers(p: Dictionary) -> bool: return opt.mouse and p.get("human", false) and mouse(p) and (duo or not pad())

## With the mouse steering, what each key is called instead.
const MOUSED := {"Arrows": "Mouse", "Left, Right": "Mouse", "Left, Right or mouse": "Mouse", "Up, Down": "Up, Down", "Space or click": "Click", "X or click": "Left click", "C or right click": "Right click"}
## On a keyboard to yourself, both ways to do it.
const BOTH := {"Arrows": "WASD or arrows", "Left, Right": "A, D or arrows", "Left, Right or mouse": "A, D or mouse", "Up, Down": "W, S or arrows", "Left": "A or Left", "Right": "D or Right", "Up": "W or Up", "Down": "S or Down", "Arrows or mouse": "WASD or mouse"}

## Which hand something came from: a pad, or one side of the keyboard. Empty for anything else.
func hand_of(e: InputEvent) -> String:
	if e is InputEventJoypadButton or e is InputEventJoypadMotion: return "pad%d" % e.device
	if e is InputEventKey: for h in ["wasd", "arrows"]: for n in HANDS[h]: if e.physical_keycode in HANDS[h][n]: return h
	return ""

## What this player's version of a key is called. The row is [keys, pad, what it does].
## The game on the screen right now.
func _shown() -> String: return N.game._id() if N.game is Mini and is_instance_valid(N.game) else mini

func cap(p: Dictionary, row: Array) -> String:
	if steers(p) and _shown() in Mini.MICE and (not pad() or duo):
		if row[0] == "Space" and row != Mini.TRY and not Mini.HELP.get(_shown(), {}).get("keys", []).any(func(q): return q[1] == "B"): return "Right click"
		if MOUSED.has(row[0]): return MOUSED[row[0]]
	if not duo: return icon(row[1]) if pad() else BOTH.get(row[0], row[0])
	var h: String = hands[p.get("hand", 0)]
	return icon(row[1], int(h.trim_prefix("pad"))) if h.begins_with("pad") else CAPS[h].get(row[0], row[0])

func hand_name(h: String) -> String: return {wasd = "WASD", arrows = "Arrow keys", keys = "Keyboard"}.get(h, "Controller")

## What to press, said to one player.
func press_for(p: Dictionary) -> String: return "Press " + cap_word(p, ["Space", "A", ""])
func cap_word(p: Dictionary, row: Array) -> String:
	var c := cap(p, row)
	return word(c.get_slice(".", 2), c.get_slice(".", 1)) if c.begins_with("pad.") else c

# ---------- players ----------
func seat(picks: Array) -> void:
	var r := []
	duo = picks.size() > 1
	for i in picks.size(): r.append({ch = picks[i], id = 1})
	_seat(r)
	phones.tell_all()

func _seat(who: Array) -> void:
	players.clear()
	var pool := range(Garnish.CAST.size()).filter(func(i): return not who.any(func(r): return r.ch == i))
	pool.shuffle()
	for i in clampi(maxi(crowd, who.size()), 4, N.MOST):
		var real := i < who.size()
		var c: int = who[i].ch if real else pool.pop_back()
		players.append({ch = c, name = who[i].name if real and who[i].get("name", "") != "" else Garnish.CAST[c].n, human = real and who[i].id == N.id, owner = who[i].id if real else 0, slot = i, hand = i})
	fresh()

## More or fewer bots at the table. Everybody who is already sitting keeps their seat.
func resize(n: int) -> void:
	crowd = n
	var least := maxi(4, players.filter(func(p): return p.owner).size())
	while players.size() > maxi(n, least): players.pop_back()
	while players.size() < n:
		var c: int = range(Garnish.CAST.size()).filter(func(i): return not players.any(func(p): return p.ch == i)).pick_random()
		players.append({ch = c, name = Garnish.CAST[c].n, human = false, owner = 0, slot = players.size(), hand = players.size()})
		players[-1].merge(BLANK.duplicate(true), true)
const BLANK := {items = [], sips = 0, tips = 5, shakers = 0, pos = 0, pts = 0, wins = 0}

# ---------- how the night is going ----------
## Points from every mini game since you sat down, whoever you are: {key: [points, wins, drinks, games]}.
## It lasts through going back to the lounge, changing games and dropping out, and starts again at the main menu.
var night := {}
func _who(p: Dictionary) -> String:
	if N.on and p.get("owner", 0): return "me" if p.owner == 1 else N.toks.get(p.owner, N.away.get(p.slot, str(p.owner)))
	return ("ch%d" if p.get("owner", 0) else "bot%d") % p.ch

## A game is over: add it up. The host does the sums, and everybody gets them with the results.
func tot_up() -> void:
	for p in players:
		var l: Array = night.get(_who(p), [0, 0, 0, 0])
		night[_who(p)] = [l[0] + p.pts, l[1] + p.wins, l[2] + p.sips, l[3] + 1]
		p.all = night[_who(p)].duplicate()

## Seats for everyone in the lobby, then bots.
func seat_online() -> void:
	humans = N.roster.size()
	N.away.clear()
	N.back.clear()
	duo = false
	_seat(N.roster)

var last_win := -1        ## who won the last mini game, to notice two in a row
func fresh() -> void:
	last_win = -1
	for p in players: p.merge(BLANK.duplicate(true), true)

## Takes the penalty and returns what the sign should say.
func drink(p: Dictionary, n: int) -> String:
	var cap: int = LIMITS[opt.limit]
	if p.sips >= cap: return "%s has water" % p.name
	n = mini(n, cap - p.sips)
	p.sips += n
	buzz(p, .7, .3)
	if p.sips >= cap: then("water")
	return "%s takes %s" % [p.name, drinks(n)]

func drinks(n: int) -> String: return "%d drink%s" % [n, "" if n == 1 else "s"]

## A short message in the corner, over any screen.
func note(s: String) -> void:
	_note = s
	_note_t = 4.0

## The host moves everyone to the next screen, with the same players and settings.
var _orders := 0
func told(d: Dictionary) -> void:
	_orders += 1
	var this_ := _orders
	# a newer order on its way makes this one old news
	mode = d.mode
	mini = d.mini
	rounds = d.rounds
	board = d.board
	opt.bots = d.bots
	opt.limit = d.limit
	opt.who = d.who
	again = d.again
	picks = d.picks
	Tune.take(d.tune)
	var ps: Array = d.players
	for p in ps: p.human = p.owner == N.id
	await settle()
	if not N.on or this_ != _orders: return
	resume = d.get("resume", {})
	players = ps
	duo = false
	_goto(d.path, d.epoch)

func colour(p: Dictionary) -> Color: return Kit.col(Garnish.CAST[p.ch].c)
## The same, for lettering over a game: the dark ones a little lighter so they still read.
func loud(p: Dictionary) -> Color:
	var c := colour(p)
	return c.lightened(clampf((.56 - c.get_luminance()) * 1.3, 0, .45))

# ---------- screens ----------
## Sweep paper across the screen, change things behind it, then sweep it away.
func cover() -> void:
	busy = true
	pour_sound(false)
	music(false)
	if _open: _open.kill()
	if opt.turn == 2:
		_set_w(1.0)
		await get_tree().process_frame
		return
	if opt.turn == 0: sfx("whoosh")
	var t := create_tween()
	t.tween_method(_set_w, 1.0 if _w == 1.0 else 0.0, 1.0, .32 if opt.turn == 0 else .24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	await t.finished

var _open: Tween
func uncover() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	busy = false
	if opt.turn == 2:
		_set_w(2.0)
		return
	var u := create_tween()
	_open = u
	u.tween_method(_set_w, 1.0, 2.0, .36).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)

## Wait for the paper to finish sweeping. If a game was dropped halfway through a sweep nobody is left to finish it,
## so after a moment carry on regardless.
func settle(most := 2.0) -> void:
	var u := 0.0
	while busy and u < most:
		await get_tree().process_frame
		u += get_process_delta_time()
	busy = false

var still_up := []        ## host: seats that were ready before a postcard had to start again
var at_ := ""             ## which screen we are on
var resume := {}          ## a board game being picked up where it was, so somebody can come back in

## The connection went. Keep trying to get back in before giving up.
func come_back() -> void:
	await settle()
	_goto("comeback", 0)

## Host: somebody who dropped out is back. Let them in as soon as there is a clean start to join.
func returned(id: int) -> void:
	var who := N.roster.filter(func(r): return r.id == id)
	if who.is_empty(): return
	var called: String = who[0].name if who[0].name != "" else Garnish.CAST[who[0].ch].n
	if screen is Mini and not screen.embedded and screen.phase == "teach":
		note("%s is back" % called)
		# the postcard starts again with them in it. Whoever was ready still is
		var was: Array = screen.up.keys()
		await settle()
		if not screen is Mini: return
		go(screen._id())
		still_up = was
	elif at_ in ["results", "setup"]:
		note("%s is back" % called)
		await settle()
		N.let_in()
		N._put(["go", _order(at_, N.epoch)], id)
	else: note("%s is back, in at the next %s" % [called, "turn" if at_ == "board" else "game"])

## Who plays whom in the games that are not a free for all, as picked by the host. Kept for each kind of game, for as long
## as the same people are at the table.
var picks := {}
func _table() -> String: return str(players.map(func(p): return [p.ch, p.owner != 0]))
func picked(k: String) -> Array: return picks[k][1].duplicate() if picks.has(k) and picks[k][0] == _table() else []
func keep_pick(k: String, seats: Array) -> void: picks[k] = [_table(), seats.duplicate()]

func _order(path: String, e: int) -> Dictionary:
	return {path = path, epoch = e, mode = mode, mini = mini, rounds = rounds, board = board, bots = opt.bots, limit = opt.limit, who = opt.who, players = players, again = again, picks = picks, tune = Tune.vals, resume = resume}

func go(path: String) -> void:
	if path != "board": resume = {}
	if path == "title": night.clear()
	elif path == "results" and mode == "mini" and N.host and not busy: tot_up()
	if N.on:
		if path == "title": N.leave()
		elif not N.host: return
	if busy: return
	if N.host: Sides.ready_for(path)
	var e := N.epoch + 1
	if N.on:
		N.open = path == "online"
		N.let_in()
		N._put(["go", _order(path, e)])
	_goto(path, e)

func _goto(path: String, e: int) -> void:
	await cover()
	get_tree().paused = false
	if _pause and _pause != notes: _pause.queue_free(); _pause = null
	if screen:
		# it goes at the end of this frame, when nothing of its own is still running
		var old := screen
		screen = null
		N.game = null
		old.process_mode = Node.PROCESS_MODE_DISABLED
		old.queue_free()
		await get_tree().process_frame
	Engine.time_scale = pace
	N.game = null
	at_ = path
	screen = load("res://scripts/%s.gd" % path).new()
	if screen is Mini or path == "board": N.game = screen
	N.turn_page(e)
	get_tree().root.add_child(screen)
	tune_for(path)
	uncover()

func _on_lost(why: String) -> void:
	var f := ConfigFile.new()
	if f.load(OPTIONS) == OK: for k in ["bots", "limit", "who"]: opt[k] = f.get_value("options", k, opt[k])
	note(why)
	while busy: await get_tree().process_frame
	_goto("title", 0)

func _set_w(v: float) -> void:
	_w = v
	_wipe.queue_redraw()

func _draw_wipe() -> void:
	if _w <= 0 or _w >= 2: return
	var s := _wipe.size
	if opt.turn:
		_wipe.draw_rect(Rect2(Vector2.ZERO, s), Color(Kit.INK, minf(_w, 2 - _w)))
		return
	for k in 2:
		var lag := .18 * k
		var a := clampf(_w * (1 + lag) - lag, 0, 1) if _w < 1 else 1.0
		var b := clampf((_w - 1) * (1 + lag) - lag * (1 - k), 0, 1) if _w > 1 else 0.0
		var lean := s.y * .3
		var x0 := lerpf(-lean, s.x + lean, b)
		var x1 := lerpf(-lean, s.x + lean, a)
		if x1 - x0 < 1: continue
		_wipe.draw_colored_polygon(PackedVector2Array([Vector2(x0 - lean, s.y), Vector2(x0 + lean, 0), Vector2(x1 + lean, 0), Vector2(x1 - lean, s.y)]), Kit.INK if k == 0 else Color("ff6a13"))

func _draw_tag() -> void:
	if opt.fps: UI.small(_tag, "%d fps" % Engine.get_frames_per_second(), Vector2(_tag.size.x - 78, _tag.size.y - 54))
	if _note_t > 0:
		var w := UI.body().get_string_size(Words.t(_note), HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x + 50
		var x := _tag.size.x - (w + 24) * clampf(minf(_note_t * 4, (4 - _note_t) * 6), 0, 1)
		UI.cut(_tag, Rect2(x, 110, w, 48), UI.CREAM, 1, 4)
		UI.text(_tag, _note, Vector2(x + w / 2, 134), 22, UI.INK, UI.body())
	if N.on and not N.host and N.rtt > .16 and screen and N.game:
		UI.cut(_tag, Rect2(14, 110, 176, 34), Color("f03a22"), 0, 3)
		UI.text(_tag, "Slow link: %d ms" % N.ms(), Vector2(102, 127), 17, UI.CREAM, UI.body())

func _process(dt: float) -> void:
	_mix(dt)
	_note_t = maxf(0, _note_t - dt)
	_tag.queue_redraw()
	if Input.is_action_just_pressed("pause") and not notes and not sheet and not busy and screen and screen.has_meta("pausable"): toggle_pause()

## Nothing in a menu should need the mouse: if no button is lit, the first key press lights one.
func _input(e: InputEvent) -> void:
	_watch(e)
	if e is InputEventPanGesture: _roll(e)
	if opt.dev and e is InputEventKey and e.pressed and not e.echo and not notes:
		if notes_key(e):
			get_viewport().set_input_as_handled()
			take_notes()
		elif e.physical_keycode == KEY_F7: knobs()
		elif e.physical_keycode == KEY_K and dev() and not busy and not sheet and not _pause and N.game is Mini and N.game.embedded and N.game.phase != "teach": _skip()
	if notes: return
	if sheet: return
	if busy or not (e is InputEventKey or e is InputEventJoypadButton or e is InputEventJoypadMotion) or get_viewport().gui_get_focus_owner(): return
	if not ["ui_up", "ui_down", "ui_left", "ui_right", "ui_accept"].any(func(a): return e.is_action_pressed(a)): return
	var b := _first(_pause if _pause else screen)
	if b:
		b.grab_focus()
		get_viewport().set_input_as_handled()

func _first(n: Node) -> Btn:
	if not n: return null
	if n is Btn and not n.disabled and n.focus_mode == Control.FOCUS_ALL and n.is_visible_in_tree() and not n.has_meta("shy"): return n
	for c in n.get_children():
		var r := _first(c)
		if r: return r
	return null

var _was: Control        ## the button that was lit before the game menu opened
func toggle_pause() -> void:
	if notes or sheet: return
	if _pause:
		_pause.queue_free()
		_pause = null
		get_tree().paused = false
		if is_instance_valid(_was) and _was.is_visible_in_tree(): _was.grab_focus()
		_was = null
		return
	_was = get_viewport().gui_get_focus_owner()
	remark("pause", .5)
	get_tree().paused = not N.on
	pour_sound(false)
	_pause = CanvasLayer.new()
	_pause.layer = 40
	_pause.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_pause)
	var c := Control.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pause.add_child(c)
	var top_ := [0.0]
	c.draw.connect(func():
		c.draw_rect(Rect2(Vector2.ZERO, c.size), Color(Kit.INK, .72))
		UI.big(c, "Game menu" if N.on else "Paused", Vector2(c.size.x / 2, top_[0] - 94), 104 if top_[0] > 240 else 84))
	var m := c.get_viewport_rect().size / 2
	var l := [["Keep playing", toggle_pause], ["Options", options]]
	if N.game is Mini and not N.game is Terminal and N.game.can_skip(): l.append(["Skip this game" if N.host else "Ask to skip", _skip])
	if N.game is Mini and not N.game is Terminal and not N.game.embedded and N.host: l.append(["Pick another game", func(): go("setup")])
	if N.on and N.host and not N.game is Terminal: l.append(["Back to the lounge", func(): go("online")])
	l.append(["Leave game" if N.on else "Main menu", func(): go("title")])
	# a long list starts higher and sits closer, so it stays clear of the row along the bottom
	var step := 70.0 if l.size() < 5 else 62.0
	var y := minf(m.y - 96, m.y * 2 - 132 - l.size() * step)
	top_[0] = y
	for q in l:
		Btn.make(c, q[0], Vector2(m.x - 170, y), Vector2(340, step - 10), q[1], c.get_child_count(), 32)
		y += step
	var b: Btn = c.get_child(0).main()
	# for trying things out: the same as F7 and \, for keyboards that keep those keys for themselves
	var more := [["Leave a note", func(): toggle_pause(); take_notes()], ["Change the words", func(): toggle_pause(); take_notes(true)]]
	if N.game is Mini and not N.game is Terminal: more.push_front(["Game settings", knobs])
	if not opt.dev: more.clear()
	for i in more.size(): Btn.make(c, more[i][0], Vector2(m.x + (i - more.size() / 2.0) * 256 + 8, m.y * 2 - 104), Vector2(240, 52), more[i][1], i, 23)
	c.draw.connect(func(): UI.hints(c, [["Arrows", "Stick", "Choose"], ["Enter", "A", "Select"], ["Esc", "Start", "Close"]]))
	var all := c.get_children()
	for i in all.size():
		for side in ["top", "left"]: all[i].set("focus_neighbor_" + side, all[i].get_path_to(all[i - 1]))
		for side in ["bottom", "right"]: all[i].set("focus_neighbor_" + side, all[i].get_path_to(all[(i + 1) % all.size()]))
	b.grab_focus()

# ---------- trying things out ----------
## Dev mode can also bend the game itself: skip mini games on the board, choose the dice. Online that is up to the host.
func dev() -> bool: return opt.dev and N.host if N.on else opt.dev

var notes: Notes          ## the feedback page, while it is open
var again := false        ## this game was started over, so go straight in

var _rolled := 0.0
## Two fingers on a trackpad are not a mouse wheel to the computer. Turn them into one, so every list scrolls with both.
func _roll(e: InputEventPanGesture) -> void:
	# boxes you type in already understand it
	if get_viewport().gui_get_hovered_control() is TextEdit: return
	if signf(e.delta.y) != signf(_rolled): _rolled = 0.0
	_rolled += e.delta.y
	while absf(_rolled) >= 1:
		var d := signf(_rolled)
		_rolled -= d
		for down in [true, false]:
			var w := InputEventMouseButton.new()
			w.button_index = MOUSE_BUTTON_WHEEL_DOWN if d > 0 else MOUSE_BUTTON_WHEEL_UP
			w.pressed = down
			w.position = e.position
			w.global_position = e.position
			get_viewport().push_input(w, true)

## The key for the feedback page: \, or F8 as it was before.
func notes_key(e: InputEventKey) -> bool:
	return e.physical_keycode in [KEY_BACKSLASH, KEY_F8] or e.keycode == KEY_BACKSLASH

func take_notes(straight := false) -> void:
	while busy: await get_tree().process_frame
	if notes or (screen and "ear" in screen and screen.ear.on): return
	pour_sound(false)
	notes = Notes.new()
	notes.straight = straight
	if not _pause: _pause = notes      # the game must not hear what you type
	get_tree().paused = not N.on
	get_tree().root.add_child(notes)

func end_notes() -> void:
	var n := notes
	notes = null
	if _pause == n: _pause = null
	get_tree().paused = _pause != null and not N.on
	if is_instance_valid(n.was) and n.was.is_visible_in_tree(): n.was.grab_focus()
	n.queue_free()

func knobs() -> void:
	if busy: return
	if not N.game is Mini or N.game is Terminal:
		note("F7 works during a mini game")
		return
	if _pause:
		var open_ := _pause.has_meta("knobs")
		toggle_pause()
		if open_: return
	_was = get_viewport().gui_get_focus_owner()
	if _was: _was.release_focus()
	get_tree().paused = not N.on
	pour_sound(false)
	_pause = CanvasLayer.new()
	_pause.layer = 40
	_pause.process_mode = Node.PROCESS_MODE_ALWAYS
	_pause.set_meta("knobs", true)
	add_child(_pause)
	_pause.add_child(Knobs.new())

## The same game from the top. Skips the practice, unless you are still in it.
func start_over() -> void:
	if not N.host or busy or not N.game is Mini or N.game is Terminal or N.game.embedded: return
	again = N.game.phase != "teach"
	mini = N.game._id()
	fresh()
	go(mini)

## The host can drop a mini game for everyone. Guests can ask.
func _skip() -> void:
	if _pause: toggle_pause()
	if not N.game is Mini or N.game is Terminal or not N.game.can_skip(): return
	if N.host: N.tell("_skip")
	else: N.req("_want", [N.game.me.p.slot])

## What to press: keyboard names, or the pad's when one is plugged in.
## Is everybody here playing on a phone?
func only_phones() -> bool:
	if not duo: return pad() and pad_id >= Phones.FIRST
	return players.all(func(p): return not p.human or hands[p.hand].begins_with("pad") and int(hands[p.hand].trim_prefix("pad")) >= Phones.FIRST)

## Every controller there is: the plugged-in ones, then the phones.
func pads() -> Array: return Array(Input.get_connected_joypads()) + phones.here()
func has_pad() -> bool: return not Input.get_connected_joypads().is_empty()
## Is a controller what they are using right now? It follows whatever was touched last.
func pad() -> bool: return on_pad
func press() -> String: return "Press " + (word("A", kind_of(pad_id)) if pad() else "Space")

var on_pad := false
var pad_id := 0

## Notice when somebody puts down the keyboard and picks up a controller, or the other way round.
func _watch(e: InputEvent) -> void:
	var was := [on_pad, kind_of(pad_id)]
	if e is InputEventJoypadButton and e.pressed or e is InputEventJoypadMotion and absf(e.axis_value) > .5:
		on_pad = true
		pad_id = e.device
	elif e is InputEventKey and e.pressed or e is InputEventMouseButton and e.pressed: on_pad = false
	if was != [on_pad, kind_of(pad_id)]: _repaint(get_tree().root)

func _repaint(n: Node) -> void:
	if n is CanvasItem: n.queue_redraw()
	for q in n.get_children(): _repaint(q)

## Which family of controller: the buttons have different names and pictures.
var _kinds := {}
func kind_of(id: int) -> String:
	if id >= Phones.FIRST: return "xb"
	var n := Input.get_joy_name(id).to_lower()
	if not _kinds.has(n):
		_kinds[n] = "xb"
		for q in ["dualsense", "dualshock", "playstation", "sony", "ps3", "ps4", "ps5"]: if q in n: _kinds[n] = "ps"
		if n == "wireless controller": _kinds[n] = "ps"
		for q in ["nintendo", "switch", "joy-con", "joycon"]: if q in n: _kinds[n] = "nin"
	return _kinds[n]

## A controller button as a picture. UI.keycap knows how to draw it.
func icon(label: String, id := -1) -> String: return "pad.%s.%s" % [kind_of(pad_id if id < 0 else id), label]

## A controller button as a word, for sentences.
static func word(b: String, kind: String) -> String:
	return {ps = {A = "Cross", B = "Circle", X = "Square", Y = "Triangle"}, nin = {A = "B", B = "A", X = "Y", Y = "X"}}.get(kind, {}).get(b, b)

## A setting has changed: make it so.
func applied(k: String) -> void:
	match k:
		"master", "tune", "fx", "vox":
			var b: String = {master = "Master", tune = "Music", fx = "Effects", vox = "Voice"}[k]
			var i := AudioServer.get_bus_index(b)
			AudioServer.set_bus_mute(i, opt[k] == 0)
			if k != "tune": AudioServer.set_bus_volume_db(i, _db(opt[k]))
			if k == "vox" and opt.vox == 0: hush()
		"song": if screen: tune_for(_path)
		"full": get_window().mode = Window.MODE_FULLSCREEN if opt.full else Window.MODE_WINDOWED
		"smooth": get_viewport().msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X][clampi(opt.smooth, 0, 2)]
		"rate": Engine.max_fps = [0, 30, 60, 120][clampi(opt.rate, 0, 3)]
		"clean":
			Words.clean = opt.clean > 0
			_reword(get_tree().root)

## Ten steps that sound like ten even steps.
func _db(v: int) -> float: return linear_to_db(maxf(.001, pow(v / 10.0, 1.6)))

## Lettering in the scenery was cut when the scene was built. Cut it again.
func _reword(n: Node) -> void:
	if n is Label3D and n.has_meta("words"): n.text = Words.t(n.get_meta("words"))
	if n is CanvasItem: n.queue_redraw()
	for q in n.get_children(): _reword(q)

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and not opt.away: AudioServer.set_bus_mute(0, true)
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN and AudioServer.bus_count > 1: AudioServer.set_bus_mute(0, opt.master == 0)

## A bump in the hands of whoever was hit, if they are holding a controller.
func buzz(p: Dictionary, a := .5, secs := .16) -> void:
	if not opt.buzz or not p.human or auto: return
	var d := pad_id if on_pad else -1
	if duo:
		var h: String = hands[p.get("hand", 0)]
		d = int(h.trim_prefix("pad")) if h.begins_with("pad") else -1
	if d >= Phones.FIRST: phones.buzz(d, int(secs * 1000))
	elif d >= 0: Input.start_joy_vibration(d, a * .6, a, secs)

# ---------- the options page ----------
var phones: Phones
var sheet: CanvasLayer    ## the options, while they are open. They sit over whatever was there
var _under: Control
func options() -> void: _lay(Options.new())
func phone_card() -> void: _lay(Phones.Card.new())
func _lay(c: Control) -> void:
	if sheet or busy: return
	_under = get_viewport().gui_get_focus_owner()
	if _under: _under.release_focus()
	sheet = CanvasLayer.new()
	sheet.layer = 42
	sheet.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(sheet)
	sheet.add_child(c)

func close_sheet() -> void:
	if not sheet: return
	sheet.queue_free()
	sheet = null
	if is_instance_valid(_under) and _under.is_visible_in_tree(): _under.grab_focus()

# ---------- sounds ----------
## Every file in sounds/ was made for this game: effects, three tunes and the host's voice.
## How loud each song sits under a game. Menus and the board turn it up a little.
const TUNES := {theme = -16.0, board = -14.5, party = -17.0, palms = -19.8, getaway = -17.4, chacha = -16.0, torch = -17.4, booth = -17.0, mambo = -15.7, vacancy = -20.2, rocket = -21.0}
var _up := 0.0            ## how much louder it is just now
var _tunes := {}          ## tune name to its player
var _on := ""             ## which tune is playing
var _duck := 0.0          ## how far the music has stepped back for the voice
var _vox: AudioStreamPlayer
var _mark := {}           ## when each effect last played, so doubles do not pile up
var _juke := false        ## a mini game has the jukebox
var _jp := 1.0

func _file(n: String) -> AudioStreamWAV:
	if n.begins_with("say_"):
		if not _snd.has(n): _snd[n] = Voices.find(n.trim_prefix("say_"))
		return _snd[n]
	if not _snd.has(n): _snd[n] = load("res://sounds/%s.wav" % n) if ResourceLoader.exists("res://sounds/%s.wav" % n) else null
	return _snd[n]

func _sounds() -> void:
	for b in ["Music", "Voice", "Effects"]:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, b)
	for n in ["blip", "pick", "join", "tick", "go", "ding", "win", "sad", "coin", "step", "lose", "whoosh", "splash", "pop", "flip", "jump", "hop", "land", "swish", "hit", "card", "glass", "cheer", "pong", "rim", "sink", "crack", "dice", "drum", "gulp", "fizz", "register"]: _file(n)
	for i in 14:
		var v := AudioStreamPlayer.new()
		v.bus = "Effects"
		add_child(v)
		_voices.append(v)
	_dice.randomize()
	on_pad = has_pad()
	_vox = AudioStreamPlayer.new()
	_vox.bus = "Voice"
	_vox.volume_db = -3
	add_child(_vox)
	_pour = AudioStreamPlayer.new()
	var n := _noise(1.0)
	n.loop_mode = AudioStreamWAV.LOOP_FORWARD
	n.loop_end = 22050
	_pour.stream = n
	_pour.volume_db = -18
	_pour.bus = "Effects"
	add_child(_pour)

func _noise(dur: float) -> AudioStreamWAV:
	var n := int(dur * 22050)
	var b := PackedByteArray()
	b.resize(n * 2)
	var lp := 0.0
	for i in n:
		lp += (randf_range(-1, 1) - lp) * .22
		b.encode_s16(i * 2, int(clampf(lp * .5, -1, 1) * 32000))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = 22050
	w.data = b
	return w

const LOUD := {blip = -12.0, tick = -9.0, step = -10.0, land = -14.0, jump = -14.0, hop = -14.0, swish = -13.0, win = -6.0, ding = -9.0, coin = -9.0, pong = -13.0, rim = -15.0, fizz = -16.0, sink = -5.0, drum = -9.0, dice = -9.0}

func sfx(n: String, pitch := 1.0) -> void:
	if opt.master == 0 or opt.fx == 0: return
	var t := Time.get_ticks_msec()
	if t - _mark.get(n, -99) < 28: return
	_mark[n] = t
	var best: AudioStreamPlayer = null
	for v in _voices:
		if not v.playing:
			best = v
			break
		if best == null or v.get_playback_position() > best.get_playback_position(): best = v
	best.stream = _file(n)
	best.pitch_scale = clampf(pitch * randf_range(.985, 1.015), .3, 3.0)
	best.volume_db = LOUD.get(n, -7.0)
	best.play()

## The tune that belongs to this screen. An empty name fades it out.
func tune(n: String) -> void:
	_on = n
	if n == "" or _tunes.has(n) or DisplayServer.get_name() == "headless": return
	var w := _file(n)
	if w == null: return
	w.loop_mode = AudioStreamWAV.LOOP_FORWARD
	w.loop_begin = 0
	w.loop_end = int(w.get_length() * w.mix_rate) - 1
	var p := AudioStreamPlayer.new()
	p.stream = w
	p.bus = "Music"
	p.volume_db = -60
	add_child(p)
	_tunes[n] = p

## The jukebox, for games that are about the music. Louder, and it can wobble or stop dead.
func music(on: bool, pitch := 1.0) -> void:
	_juke = on
	_jp = pitch
	if on: tune("party")
	elif _tunes.has("party"): _tunes.party.stop()

func _mix(dt: float) -> void:
	if _queue and not _vox.playing: _speak(_queue.pop_front())
	_duck = move_toward(_duck, 9.0 if _vox.playing else 0.0, dt * 40)
	for n in _tunes:
		var p: AudioStreamPlayer = _tunes[n]
		var want: float = TUNES.get(n, -17.0) + _up + (8.0 if _juke and n == "party" else 0.0)
		var live: bool = n == _on and opt.tune > 0 and opt.master > 0
		if live and not p.playing and (n != "party" or _juke or not _quiet):
			p.volume_db = want - 24
			p.play()
		p.pitch_scale = _jp if _juke and n == "party" else 1.0
		p.volume_db = move_toward(p.volume_db, want if live else -60.0, dt * (60 if live else 40))
		if not live and p.volume_db <= -58 and p.playing: p.stop()
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Music"), _db(opt.tune) + 3.6 - _duck)

var _quiet := false       ## the game on screen looks after its own music
var _path := "title"
func tune_for(path: String) -> void:
	_path = path
	_quiet = path in ["laststool", "conga"]
	_up = 5.0 if path in ["title", "select", "setup", "online", "results"] else 2.0 if path == "board" else 0.0
	var n: String = SONGS[opt.song - 1][0] if opt.song else SUITS.get(board if path == "board" else path, SONGS[1 + absi(path.hash()) % (SONGS.size() - 1)][0])
	tune("" if _quiet or path == "studio" else n)

## The host speaks. A new line cuts off the last one.
func say(k: String) -> float:
	_queue.clear()
	return _speak(k)

var _queue := []          ## lines waiting for the last one to finish
var _last_way := {}       ## which way each line was said last time
var heard := []           ## the last few lines, for tests

func _speak(k: String) -> float:
	if opt.master == 0 or opt.vox == 0: return 0.0
	# more than one way to say it: never the same twice running
	var l := Voices.ways(k)
	if l.is_empty(): return 0.0      # switched off in the recorder
	if l.size() > 1: l.erase(_last_way.get(k, ""))
	var pick: String = l[_dice.randi() % l.size()]
	_last_way[k] = pick
	var w := _file("say_" + pick)
	if w == null: return 0.0
	_vox.stream = w
	_vox.play()
	heard.append(pick)
	if heard.size() > 60: heard.pop_front()
	return w.get_length()

var _dice := RandomNumberGenerator.new()    ## its own, so the host never changes what the game rolls

## Say this once the host has finished talking.
func then(k: String) -> void:
	if opt.master == 0 or opt.vox == 0: return
	if _vox.playing or _queue: _queue.append(k)
	else: _speak(k)

## A passing comment. The host never talks over a line, and does not comment on everything.
func remark(k: String, chance := 1.0) -> float:
	if _vox.playing or _queue or _dice.randf() > chance: return 0.0
	return _speak(k)

func hush() -> void:
	_queue.clear()
	_vox.stop()

## Play one take, whatever the sound options say. Only the recorder uses this.
func speak(w: AudioStreamWAV) -> void:
	if w == null: return
	_queue.clear()
	_vox.stream = w
	_vox.play()

## A line was recorded again: read it from disk next time.
func forget(n: String) -> void: _snd.erase(n)

func pour_sound(on: bool, pitch := 1.0) -> void:
	if on and opt.master > 0 and opt.fx > 0:
		_pour.pitch_scale = pitch
		if not _pour.playing: _pour.play()
	elif _pour.playing: _pour.stop()
