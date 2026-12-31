extends Stage
## Final standings for either mode.
var order := []
var g := []
var btns := []

static func rank(mode: String) -> Array:
	var o := G.players.duplicate()
	o.sort_custom(func(a, b):
		var x: Array = [a.shakers, a.tips, a.wins] if mode == "board" else [a.pts, a.wins, 0]
		var y: Array = [b.shakers, b.tips, b.wins] if mode == "board" else [b.pts, b.wins, 0]
		for i in 3: if x[i] != y[i]: return x[i] > y[i]
		return a.slot < b.slot)
	return o

## Level on everything that counts.
static func level(a: Dictionary, b: Dictionary, mode: String) -> bool:
	return a.shakers == b.shakers and a.tips == b.tips and a.wins == b.wins if mode == "board" else a.pts == b.pts and a.wins == b.wins

var place := [0]

func _ready() -> void:
	stage()
	cam.v_offset = -1.25      # room for the buttons under the names
	order = rank(G.mode)
	for i in range(1, 4): place.append(place[i - 1] if level(order[i], order[place[i - 1]], G.mode) else i)
	var firsts := order.filter(func(p): return place[order.find(p)] == 0)
	if G.mode == "board": create_tween().tween_callback(func(): G.say("winner" if firsts.size() == 1 else "tie"); G.then("won_%d" % order[0].ch if firsts.size() == 1 else ""); G.then("cheers")).set_delay(.7)
	var top := Dress.canopy(self, 8.75)
	top.y -= 1.25
	Dress.say(top, "%s wins the party!" % order[0].name if firsts.size() == 1 else "%s and %s tie!" % [firsts[0].name, firsts[1].name] if firsts.size() == 2 else "Three-way tie!" if firsts.size() == 3 else "Everybody ties!")
	var burst := Kit.grp(self, -5.6, 4.6, -3.2)
	Kit.add(burst, Kit.extrude(Kit.star(16, 3.9, 2.8), .1), Kit.flat("cream"))
	create_tween().set_loops().tween_property(burst, "rotation:z", TAU, 24).as_relative()
	for i in 4:
		var h: float = [2.3, 1.7, 1.3, 1.0][place[i]]
		var x: float = [-5.0, -1.6, 1.7, 5.0][i]
		var b := Kit.grp(self, x, 0, 1)
		Kit.add(b, Kit.lathe([[0, 0], [1.45, 0], [1.3, h], [0, h]], 40), ["mustard", "orange", "tomato", "deep"][place[i]])
		Kit.text3(b, str(place[i] + 1), h * .55 + .15, "fff0d0", Vector3(0, h * .62, 1.5))
		var q := Garnish.make(self, order[i].ch, Vector3(x, h, 1), [1.25 if firsts.size() == 1 else 1.0, .95, .85, .8][place[i]])
		q.mood = ["happy", "idle", "idle", "sad"][place[i]]
		g.append(q)
	if G.mode == "board": Dress.shaker(self, Vector3(-8.0, 0, 1.6), 1.3)
	ui.draw.connect(_paint)
	get_viewport().size_changed.connect(ui.queue_redraw)
	G.sfx("win")
	await wait(1.0)
	# one row along the bottom, the usual choice first and lit
	var l := [["Play again", _again]]
	if G.mode == "mini": l = [["Next mini game", Mini.next_up], ["Play again", _again], ["Pick a game", func(): G.go("setup")]]
	if N.on and not N.host: l = []
	l.append(["Back to the lounge" if N.on and N.host else "Leave game" if N.on else "Main menu", func(): G.go("online" if N.on and N.host else "title")])
	var x := ui.size.x / 2 - (l.size() * 266 - 16) / 2.0
	for i in l.size(): btns.append(Btn.make(ui, l[i][0], Vector2(x + i * 266, ui.size.y - 104), Vector2(250, 52), l[i][1], i, 27))
	btns[0].main().grab_focus()
	for i in l.size():
		for q in ["left", "top"]: btns[i].set("focus_neighbor_" + q, btns[i].get_path_to(btns[i - 1]))
		for q in ["right", "bottom"]: btns[i].set("focus_neighbor_" + q, btns[i].get_path_to(btns[(i + 1) % l.size()]))

func _again() -> void:
	G.say("again")
	G.fresh()
	# you have just played it, so straight in: no postcard
	G.again = G.mode == "mini"
	G.go(G.mini if G.mode == "mini" else "board")

func _paint() -> void:
	if btns: UI.hints(ui, [["Left, Right", "Stick", "Choose"], ["Enter", "A", "Select"]])
	if G.mode == "mini" and btns.size() == 4: UI.strip(ui, "Up next: " + Mini.after(G.mini).name, 142)
	for i in 4:
		var p: Dictionary = order[i]
		var a := at(Vector3(g[i].position.x, -.05, 3))
		var s := "%d pt%s" % [p.pts, "" if p.pts == 1 else "s"]
		if G.mode == "board": s = "%d shaker%s, %d tips" % [p.shakers, "" if p.shakers == 1 else "s", p.tips]
		UI.cut(ui, Rect2(a - Vector2(78, 18), Vector2(156, 88)), G.colour(p), i)
		UI.text(ui, p.name, a + Vector2(0, 4), UI.fit(p.name, 28, 136), UI.INK)
		UI.text(ui, s, a + Vector2(0, 29), 16, UI.INK, UI.body())
		UI.text(ui, G.drinks(p.sips), a + Vector2(0, 50), 16, UI.INK, UI.body())
