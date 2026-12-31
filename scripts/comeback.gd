extends Stage
## The connection dropped. This keeps knocking until the host lets us back in, and waits for the next game to start.
const TRY := 100.0
var top: Dictionary
var t := 0.0
var line_ := "Your seat is being kept"
var over := false
var who: Garnish

func _ready() -> void:
	stage()
	top = Dress.canopy(self, 8.75)
	who = Garnish.make(self, maxi(0, G.players.filter(func(p): return p.human).map(func(p): return p.ch).reduce(func(a, b): return maxi(a, b), 0)), Vector3(0, 0, 1.2), 1.1)
	ui.draw.connect(_paint)
	Btn.make(ui, "Leave", Vector2(ui.size.x / 2 - 110, ui.size.y - 104), Vector2(220, 52), _leave, 0, 28).set_meta("shy", true)       # never lit by itself: a stray press must not throw their seat away
	_knock()

func _leave() -> void:
	over = true
	G.go("title")

func _unhandled_input(e: InputEvent) -> void: if e.is_action_pressed("pause") and not G.busy: _leave()

func _knock() -> void:
	Dress.say(top, "Getting you back in")
	var orders: int = G._orders
	while not over and not N.on and t < TRY:
		var c := N.last
		await N.start_join(c)
		if over or not is_inside_tree(): return
		if N.on: break
		# the host has closed the game, or somebody else has the seat
		if N.status in ["That game has already started", "That game is full", "One of you has an older version of the game"] and t > 25: break
		await get_tree().create_timer(1.5).timeout
	if over: return
	# the host has already sent us somewhere: on our way there, and nothing here may get in between
	if G._orders != orders: return
	if not N.on:
		Dress.say(top, "Could not get back in")
		line_ = N.status
		over = true
		return
	if not N.sitting:
		# they are in the lounge, between games
		G._goto("online", N.epoch)
		return
	Dress.say(top, "You're back!")
	G.sfx("join")
	who.mood = "happy"
	line_ = "You're in as soon as the next one starts"

func _process(dt: float) -> void:
	t += dt
	ui.queue_redraw()

func _paint() -> void:
	UI.hints(ui, [["Esc", "Start", "Leave"]])
	var s := Words.t(line_)
	var w := UI.display().get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x + 70
	UI.cut(ui, Rect2(ui.size.x / 2 - w / 2, 196, w, 62), UI.CREAM, 1, 5)
	UI.text(ui, s, Vector2(ui.size.x / 2, 227), 30, UI.INK)
	if not N.on and not over:
		for i in 3: ui.draw_circle(Vector2(ui.size.x / 2 + (i - 1) * 30, 290 - maxf(0, sin(t * 5 - i * .7)) * 10), 9, UI.CREAM, true, -1, true)
