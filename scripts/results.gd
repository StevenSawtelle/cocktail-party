extends Stage
## Final standings for either mode.
var order := []
var g := []
var btns := []

## What puts one player ahead of another. After mini games that is the whole night so far, not only the last one.
static func _worth(p: Dictionary, mode: String) -> Array:
	return [p.shakers, p.tips, p.wins] if mode == "board" else [p.get("all", [p.pts])[0], p.get("all", [0, p.wins])[1], 0]

static func rank(mode: String) -> Array:
	var o := G.players.duplicate()
	o.sort_custom(func(a, b):
		var x := _worth(a, mode)
		var y := _worth(b, mode)
		for i in 3: if x[i] != y[i]: return x[i] > y[i]
		return a.slot < b.slot)
	return o

## Level on everything that counts.
static func level(a: Dictionary, b: Dictionary, mode: String) -> bool: return _worth(a, mode) == _worth(b, mode)

var place := [0]
var n := 4
var games := 1           ## how many mini games the points are from
var ready_ := false

func _ready() -> void:
	stage()
	N.game = self
	cam.v_offset = -1.25      # room for the buttons under the names
	order = rank(G.mode)
	n = order.size()
	games = order[0].get("all", [0, 0, 0, 1])[3] if G.mode == "mini" else 1
	for i in range(1, n): place.append(place[i - 1] if level(order[i], order[place[i - 1]], G.mode) else i)
	var firsts := order.filter(func(p): return place[order.find(p)] == 0)
	if G.mode == "board": create_tween().tween_callback(func(): G.say("winner" if firsts.size() == 1 else "tie"); G.then("won_%d" % order[0].ch if firsts.size() == 1 else ""); G.then("cheers")).set_delay(.7)
	var top := Dress.canopy(self, 8.75)
	top.y -= 1.25
	var one := firsts.size() == 1
	var two := "%s and %s" % [firsts[0].name, firsts[-1].name]
	if games > 1: Dress.say(top, "%s is in the lead!" % order[0].name if one else two + " lead!" if firsts.size() == 2 else "Level at the top!")
	else: Dress.say(top, "%s wins the party!" % order[0].name if one else two + " tie!" if firsts.size() == 2 else "Everybody ties!" if firsts.size() == n else "Level at the top!")
	var many := n > 4
	var burst := Kit.grp(self, _x(0) - .6, 4.6, -3.2)
	Kit.add(burst, Kit.extrude(Kit.star(16, 3.9, 2.8), .1), Kit.flat("cream"))
	create_tween().set_loops().tween_property(burst, "rotation:z", TAU, 24).as_relative()
	for i in n:
		var h: float = [2.3, 1.7, 1.3, 1.0, .8, .65, .5, .4][place[i]]
		var b := Kit.grp(self, _x(i), 0, 1)
		var w := 1.0 if not many else 1.0 - (n - 4) * .085
		Kit.add(b, Kit.lathe([[0, 0], [1.45 * w, 0], [1.3 * w, h], [0, h]], 40), ["mustard", "orange", "tomato", "deep", "deep", "deep", "deep", "deep"][place[i]])
		if h > .6: Kit.text3(b, str(place[i] + 1), h * .55 + .15, "fff0d0", Vector3(0, h * .62, 1.5 * w))
		var q := Garnish.make(self, order[i].ch, Vector3(_x(i), h, 1), ([1.25 if one else 1.0, .95, .85, .8, .8, .8, .8, .8][place[i]]) * (1.0 if not many else 1.0 - (n - 4) * .07))
		q.mood = "happy" if place[i] == 0 else "sad" if place[i] == place[-1] else "idle"
		g.append(q)
	if G.mode == "board" and not many: Dress.shaker(self, Vector3(-8.0, 0, 1.6), 1.3)
	ui.draw.connect(_paint)
	get_viewport().size_changed.connect(ui.queue_redraw)
	G.sfx("win")
	await wait(1.0)
	# one row along the bottom, the usual choice first and lit
	var l := [["Play again", _again]]
	if G.mode == "mini": l = [["Next mini game", Mini.next_up], ["Play again", _again], ["Pick a game", func(): G.go("setup")]]
	if N.on and not N.host:
		# nothing to press by accident here: the way out is in the game menu. Any button gives a hop
		set_meta("pausable", true)
		ready_ = true
		return
	l.append(["Back to the lounge" if N.on else "Main menu", func(): G.go("online" if N.on else "title")])
	var x := ui.size.x / 2 - (l.size() * 266 - 16) / 2.0
	for i in l.size(): btns.append(Btn.make(ui, l[i][0], Vector2(x + i * 266, ui.size.y - 104), Vector2(250, 52), l[i][1], i, 27))
	btns[0].main().grab_focus()
	for i in l.size():
		for q in ["left", "top"]: btns[i].set("focus_neighbor_" + q, btns[i].get_path_to(btns[i - 1]))
		for q in ["right", "bottom"]: btns[i].set("focus_neighbor_" + q, btns[i].get_path_to(btns[(i + 1) % l.size()]))

func _x(i: int) -> float: return [-5.0, -1.6, 1.7, 5.0][i] if n == 4 else lerpf(-7.4, 7.4, i / (n - 1.0))

func _process(_dt: float) -> void: if ready_ and not G.busy and (G.any_hit() or G.players.any(func(p): return p.human) and Input.is_action_just_pressed("hop")): N.req("hop", [G.players.filter(func(p): return p.human)[0].slot])

## Friends who are waiting can jump about on the blocks.
func allow(_n: String, _a: Array) -> bool: return true
func on_ev(_n: String, a: Array) -> void:
	for i in n: if order[i].slot == a[0] and i < g.size():
		g[i].pop(9)
		G.sfx("hop", 1 + i * .06)

func _again() -> void:
	G.say("again")
	G.fresh()
	# you have just played it, so straight in: no postcard
	G.again = G.mode == "mini"
	G.go(G.mini if G.mode == "mini" else "board")

func _paint() -> void:
	if btns: UI.hints(ui, [["Left, Right", "Stick", "Choose"], ["Enter", "A", "Select"]])
	elif ready_: UI.hints(ui, [["Space", "A", "Hop"], ["Esc", "Start", "Menu"]])
	if G.mode == "mini" and btns.size() == 4: UI.strip(ui, "Up next: " + Mini.after(G.mini).name, 142)
	if ready_: UI.strip(ui, "%s picks what's next" % G.players[0].name, ui.size.y - 78)
	var half := 78.0 if n == 4 else minf(78, (at(Vector3(_x(1), 0, 3)).x - at(Vector3(_x(0), 0, 3)).x) / 2 - 5)
	for i in n:
		var p: Dictionary = order[i]
		var a := at(Vector3(g[i].position.x, -.05, 3))
		UI.cut(ui, Rect2(a - Vector2(half, 18), Vector2(half * 2, 92)), G.colour(p), i)
		UI.text(ui, p.name, a + Vector2(0, 3), UI.fit(p.name, 27, half * 2 - 18), UI.INK)
		if G.mode == "board":
			UI.text(ui, "%d shaker%s, %d tips" % [p.shakers, "" if p.shakers == 1 else "s", p.tips] if n == 4 else "%d and %d tips" % [p.shakers, p.tips], a + Vector2(0, 31), 16, UI.INK, UI.body())
			UI.text(ui, G.drinks(p.sips), a + Vector2(0, 52), 16, UI.INK, UI.body())
			continue
		var all: Array = p.get("all", [p.pts, p.wins, p.sips, 1])
		var s := "%d pt%s" % [all[0], "" if all[0] == 1 else "s"]
		if games > 1 and p.pts:
			# the total, and what this last game added to it
			var add := "+%d" % p.pts
			var w1 := UI.display().get_string_size(Words.t(s), HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x
			var w2 := UI.body().get_string_size(add, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
			var x := a.x - (w1 + w2 + 9) / 2
			UI.text(ui, s, Vector2(x, a.y + 32), 24, UI.INK, null, 0)
			UI.text(ui, add, Vector2(x + w1 + 9, a.y + 32), 18, UI.INK, UI.body(), 0)
		else: UI.text(ui, s, a + Vector2(0, 32), 24, UI.INK)
		UI.text(ui, G.drinks(all[2]), a + Vector2(0, 56), 16, UI.INK, UI.body())
