extends Stage
## Who's playing? Before any game that is not a free for all: who faces whom, who is with whom, or who is on their own.
## Every place has a button that goes through everybody who could stand there. The host picks, and everybody watches.
var kind := "duel"
var seats := []           ## everybody's seat number, in the order of the places
var cast := []            ## one garnish for each seat number
var slots := []           ## the buttons, one for each place you can change
var bG: Btn
var bM: Btn
var top: Dictionary
var t := 0.0

const ASK := {duel = "Who's playing?", duo = "Who's on which team?", solo = "Who's on their own?"}
## Where each place is, and how big whoever stands there.
const AT := {
	duel = [[-3.7, 1.2], [3.7, 1.2], [-8.6, .62], [8.6, .62]],
	duo = [[-8.3, 1.0], [-3.8, 1.0], [3.8, 1.0], [8.3, 1.0]],
	solo = [[-5.6, 1.25], [2.4, .9], [5.2, .9], [8.0, .9]]}

## Does this game need asking? Not when everybody gets a go at every job, and not when teams would not fit.
static func asks(q: Dictionary) -> bool: return q.get("side", "ffa") != "ffa" and not q.has("swap") and G.players.size() == 4

## Whoever is allowed on their own. With two people at one screen, some jobs have to go to a bot or a friend elsewhere.
func may(i: int) -> bool: return kind != "solo" or not (G.duo and G.players[i].human and _hide())
func _hide() -> bool: return Mini.LIST.any(func(q): return q.id == G.mini and q.has("hide"))

func _ready() -> void:
	stage()
	N.game = self
	var info: Dictionary = Mini.LIST.filter(func(q): return q.id == G.mini)[0]
	kind = info.get("side", "duel")
	top = Dress.canopy(self, 8.75)
	Dress.hang(top)
	seats = G.picked(kind)
	if seats.is_empty() or not may(seats[0]): _shuffle_()
	for i in G.players.size(): cast.append(Garnish.make(self, G.players[i].ch, Vector3.ZERO, 1.0))
	for i in cast.size(): _stand(i, 1.0)
	ui.draw.connect(_paint)
	var host := not N.on or N.host
	Dress.say(top, ASK[kind] if host else "The host is choosing")
	if not host:
		set_meta("pausable", true)
		return
	Btn.back(ui, func(): G.go("setup"))
	for i in {duel = 2, duo = 4, solo = 1}[kind]:
		var b := Btn.make(ui, "", Vector2.ZERO, Vector2(222, 52), _next.bind(1, i), i, 26)
		b.steps(_next.bind(i))
		slots.append(b)
	bM = Btn.make(ui, "Shuffle", Vector2.ZERO, Vector2(190, 52), func(): _shuffle_(); _changed(), 1, 26)
	bG = Btn.make(ui, "Play", Vector2.ZERO, Vector2(230, 52), _go_, 0, 30).main()
	var l := slots + [bM, bG]
	for i in l.size():
		l[i].focus_neighbor_top = l[i].get_path_to(l[posmod(i - 1, l.size())])
		l[i].focus_neighbor_bottom = l[i].get_path_to(l[(i + 1) % l.size()])
	for q in [[bM, bG], [bG, bM]]: for d in ["left", "right"]: q[0].set("focus_neighbor_" + d, q[0].get_path_to(q[1]))
	bM.focus_neighbor_bottom = bM.get_path_to(slots[0])
	bG.focus_neighbor_top = bG.get_path_to(slots[-1])
	_changed()
	bG.grab_focus()

## People get to play before bots do.
func _shuffle_() -> void:
	var was := seats.duplicate()
	for k in 12:
		seats = range(G.players.size())
		seats.shuffle()
		if kind == "duel": seats.sort_custom(func(a, b): return int(G.players[a].owner != 0) > int(G.players[b].owner != 0))
		if kind == "solo":
			var q := seats.filter(may)
			if q:
				seats.erase(q[0])
				seats.push_front(q[0])
		if seats != was: return

## The next one along who could stand here. Whoever they are takes the place, and whoever was in it goes where they were.
func _next(d: int, i: int) -> void:
	var held := seats.duplicate()
	var mine: int = seats[i]
	var pals: Array = {duel = [0, 1], duo = [i / 2 * 2, i / 2 * 2 + 1], solo = [0]}[kind]
	for k in range(1, seats.size()):
		var n := posmod(mine + d * k, seats.size())
		var j := held.find(n)
		if j in pals or not may(n): continue
		seats[i] = n
		seats[j] = mine
		break
	_changed()

func _changed() -> void:
	G.keep_pick(kind, seats)
	if N.on: N.tell("pick", [seats])
	for i in slots.size(): slots[i].text = G.players[seats[i]].name
	for i in slots.size(): cast[seats[i]].pop(5)
	_moods()

func allow(_n: String, _a: Array) -> bool: return false
func on_ev(n: String, a: Array) -> void:
	if n != "pick" or N.host: return
	seats = a[0].duplicate()
	G.keep_pick(kind, seats)
	_moods()

func _moods() -> void: for i in seats.size(): cast[seats[i]].mood = "happy" if kind != "duel" or i < 2 else "idle"

func _go_() -> void:
	G.keep_pick(kind, seats)
	G.go(G.mini)

func _stand(i: int, u: float) -> void:
	var k := seats.find(i)
	if k < 0: return
	var q: Array = AT[kind][k]
	var g: Garnish = cast[i]
	g.position = g.position.lerp(Vector3(q[0], 0, 1.4 if q[1] > .8 else .2), u)
	g.scale = g.scale.lerp(Vector3.ONE * q[1], u)
	g.face = lerpf(g.face, -.45 * signf(q[0]), u)

func _process(dt: float) -> void:
	t += dt
	for i in cast.size(): _stand(i, minf(1, dt * 11))
	var s := ui.size
	for i in slots.size():
		slots[i].position = Vector2(at(Vector3(AT[kind][i][0], 0, 1.4)).x - slots[i].size.x / 2, s.y - 178)
	if bG:
		bM.position = Vector2(s.x / 2 - 218, s.y - 104)
		bG.position = Vector2(s.x / 2 - 12, s.y - 104)
	ui.queue_redraw()

func _plate(s: String, c: Vector2, col: Color, fs := 26) -> void:
	var w := UI.display().get_string_size(Words.t(s), HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 36
	UI.cut(ui, Rect2(c.x - w / 2, c.y - fs * .85, w, fs * 1.7), col, 1, 4)
	UI.text(ui, s, c, fs, UI.CREAM if col.get_luminance() < .4 else UI.INK)

func _paint() -> void:
	var s := ui.size
	# what the two sides are called
	var y: float = at(Vector3(0, 4.9, 1.4)).y
	if kind == "duo": for k in 2: _plate(Mini.TEAMS[k][0], Vector2(at(Vector3(-6.05 if k == 0 else 6.05, 0, 1.4)).x, y), Color(Mini.TEAMS[k][1]))
	var mid := at(Vector3({duel = 0.0, duo = 0.0, solo = -1.7}[kind], 1.9, 1.4))
	UI.big(ui, "vs", mid, int(96 + 5 * sin(t * 3)), Color("ffc53d"), Color("8f1030"))
	# whoever has no button of their own still has a name
	for i in range(slots.size(), seats.size()):
		var p: Dictionary = G.players[seats[i]]
		_plate(p.name, Vector2(at(Vector3(AT[kind][i][0], 0, 1.4)).x, s.y - 152), G.colour(p), 22 if AT[kind][i][1] < .8 else 26)
	UI.hints(ui, [["Esc", "Start", "Menu"]] if N.on and not N.host else [["Left, Right", "Stick", "Change"], ["Up, Down", "Stick", "Choose"], ["Enter", "A", "Select"], ["Esc", "Start", "Back"]])
