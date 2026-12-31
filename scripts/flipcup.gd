extends Plat
## Flip Cup. Half the shelves are orange, half are teal, and only one colour is real at a time.
## Anyone can flip them for everyone. Get to the glass first.
var TIME: float:
	get: return tu("time")
var REST: float: ## seconds before you can flip again
	get: return tu("rest")
var clock := 0.0
var side := 0
var sea: Node3D
var cup := {}            ## {id, i, n, gold}
var cups := 0
var spots := []
var flips := 0.0         ## the turn of the shelves, for show

func _ready() -> void:
	scene(28.4, 16.6)
	_begin()

func _play() -> void:
	await deal()
	level()
	clock = 0
	side = 0
	cup = {}
	cups = 0
	Places.arcade(W)
	for d in [-1, 1]: ledge(d * 7.6, 0, 3.0, "bar", {solid = true, h = 5.0, tone = -1})
	ledge(0, 0, 1.7, "bar", {solid = true, h = 5.0, tone = -1})
	# mirrored, so nobody starts closer
	var rows := [2.15, 4.2, 6.25, 8.1]
	for r in 4:
		var t := r % 2
		var x: float = [3.9, 6.6, 3.4, 6.2][r] + randf_range(-.5, .5)
		var w: float = [1.5, 1.6, 1.4, 1.7][r]
		_shelf(x, rows[r], w, t)
		_shelf(-x, rows[r], w, t)
		if r in [0, 2]:
			_shelf(x + 5.0 if r == 0 else x + 5.4, rows[r], 1.35, 1 - t)
			_shelf(-x - 5.0 if r == 0 else -x - 5.4, rows[r], 1.35, 1 - t)
		_shelf(0, rows[r] + (.2 if r % 2 else .0), 1.35, 1 - t)
	spots = plats.filter(func(p): return p.tone >= 0 and p.y > 2).map(func(p): return p.i)
	sea = wave("ff6f9c")
	var seats := range(S.size())
	seats.shuffle()
	for i in S.size():
		S[i].merge({score = 0, card = "Flip ready", rest = 0.0, falls = 0}, true)
		S[i].g.mood = "idle"
		var l := ceili(S.size() / 2.0)
		put(S[i], ([-9.0, -6.6, 6.6, 9.0][seats[i]] if S.size() == 4 else -9.8 + seats[i] * 1.45 if seats[i] < l else 5.4 + (seats[i] - l) * 1.45), 0)
		S[i].face = 1.0 if seats[i] < l else -1.0
	_tint(0, false)
	eye = Vector2(0, 4.75)
	await countdown("X flips the shelves")
	live = true

func _shelf(x: float, y: float, w: float, tone: int) -> void: ledge(clampf(x, -10.6 + w, 10.6 - w), y, w, "flip", {tone = tone})

func _skin(p: Dictionary) -> void:
	if p.kind != "flip":
		super(p)
		return
	var w: float = p.w
	var c: String = ["orange", "teal"][p.tone]
	p.full = Kit.grp(p.node)
	Props.cut(p.full, Kit.poly([[-w - .04, -.5], [w, -.46], [w + .06, .02], [-w, 0]]), c, Vector3.ZERO, 1.5, {inset = .05})
	var k := int(w / .42)
	for i in k: Kit.paper(p.full, Kit.poly([[-.13, -.36], [.1, -.36], [.13, -.12], [-.1, -.12]]), "fff0d0", Vector3((i - (k - 1) / 2.0) * .8, 0, .78))
	Kit.bake(p.full)
	# the other way up it is only an outline
	p.ghost = Kit.grp(p.node)
	var tone_ := Kit.col(c).lerp(Color("3a1a4c"), .45)
	for i in int(w * 2 / .5):
		for y in [-.03, -.45]: Kit.paper(p.ghost, Kit.rrect(.3, .07, .03), tone_, Vector3(-w + .27 + i * .5, y, 0))
	for d in [-1, 1]: Kit.paper(p.ghost, Kit.rrect(.07, .42, .03), tone_, Vector3(d * w, -.24, 0))
	Kit.bake(p.ghost)

func _tint(k: int, loud := true) -> void:
	side = k
	flips = 1.0 if loud else 0.0
	for p in plats:
		if p.tone < 0: continue
		p.gone = 0.0 if p.tone == side else 1e6
		p.full.visible = p.tone == side
		p.ghost.visible = p.tone != side

func _move(s: Dictionary, i: Dictionary) -> void:
	s.rest = maxf(0, s.rest - STEP)
	if i.get("shove", false):
		i = i.duplicate()
		i.shove = false
		if s.rest <= 0 and s.stun <= 0 and live:
			s.rest = REST
			ask("flip%d" % s.p.slot, "flip", [s.p.slot])
	super(s, i)

func tick() -> void:
	sea.position = Vector3(sin(now * 1.1) * 1.2, -2.6, 1.6)
	eye = Vector2(0, 4.75)
	flips = move_toward(flips, 0, STEP * 5)
	for p in plats:
		if p.tone < 0: continue
		p.node.position = Vector3(p.x, p.y - p.dip, 0)
		p.full.rotation.x = flips * PI if p.tone == side else 0.0
	if cup and is_instance_valid(cup.n):
		var p: Dictionary = plats[cup.i]
		cup.n.position = Vector3(p.x, p.y + .25 + absf(sin(now * 3)) * .22, .4)
		cup.n.rotation.y = sin(now * 2) * .5
	if not live: return
	clock += STEP
	var left := maxf(0, TIME - clock)
	Dress.say(top, "Last orders!" if left < 10 else "")
	drain(left, TIME)
	for s in S:
		if N.drives(s.p):
			if s.out > 0:
				s.out -= STEP
				if s.out <= 0:
					put(s, (7.6 if s.x > 0 else -7.6) + randf_range(-1.5, 1.5), 1.2)
					s.safe = tu("safe")
			elif s.y < -2.4:
				s.out = tu("back")
				s.g.visible = false
				s.falls += 1
				dust(s.x, -1.9, 8, "ffd0de", 4.0)
				G.sfx("splash")
			elif cup and absf(s.x - plats[cup.i].x) < .95 and absf(s.y - plats[cup.i].y - .1) < 1.1: ask("cup%d" % cup.id, "cup", [s.p.slot, cup.id])
	if N.boss and cup.is_empty(): _next()
	if N.boss and clock >= TIME: N.tell("end")

func _next() -> void:
	var l := spots.filter(func(i): return i != cup.get("i", -1) and S.all(func(s): return not s.g.visible or Vector2(s.x - plats[i].x, s.y - plats[i].y).length() > 3.2))
	N.tell("new", [cups + 1, (l if l else spots).pick_random()])

func allow(n: String, a: Array) -> bool:
	match n:
		"flip": return live
		"cup": return live and not cup.is_empty() and cup.id == a[1]
	return super(n, a)

func on_ev(n: String, a: Array) -> void:
	super(n, a)
	match n:
		"flip":
			_tint(1 - side)
			S[a[0]].g.pop(6)
			G.sfx("flip", 1.0 if side else 1.15)
		"new":
			cups = a[0]
			var gold: bool = cups % int(tu("every")) == 0
			var g := Kit.grp(W)
			if gold:
				# a little crown, and rays that stay clear of the shelf
				var c := crown(g)
				c.position = Vector3(0, 1.12, .1)
				c.scale = Vector3.ONE * .72
				for k in 7:
					var turn_ := deg_to_rad(8 + k * 27.3)
					var o := Vector2.from_angle(turn_)
					var q := Kit.poly([[-.16, -.045], [.2, -.085], [.2, .085], [-.16, .045]])
					Kit.paper(g, Geometry2D.offset_polygon(q, .045)[0], Kit.INK, Vector3(o.x * 1.12, .62 + o.y * 1.22, -.32), {rz = turn_})
					Kit.paper(g, q, "ffd84a", Vector3(o.x * 1.12, .62 + o.y * 1.22, -.3), {rz = turn_})
			Props.shot(g, "ffc53d" if gold else ["0fa39a", "ff6f9c", "ff6a13"][cups % 3], .34, .46, .92)
			cup = {id = cups, i = a[1], n = g, gold = gold}
			G.sfx("pick", .8)
		"cup":
			if cup.is_empty(): return
			var s: Dictionary = S[a[0]]
			var got := int(tu("gold")) if cup.gold else 1
			s.score += got
			pop("+%d" % got, s.x, s.y, G.loud(s.p))
			s.g.pop(7)
			G.sfx("coin", 1.15 if s.p.human else .85)
			dust(cup.n.position.x, cup.n.position.y, 6, "ffc53d", 3.0)
			cup.n.queue_free()
			cup = {}
		"end":
			if not live: return
			live = false
			_end()

func _end() -> void:
	phase = "wait"
	Dress.say(top, "Cups down!")
	G.sfx("go", .7)
	await wait(1.3)
	for s in S: if not s.g.visible:
		s.out = 0.0
		put(s, -7.6 if s.x < 0 else 7.6, 0)
	var o := S.duplicate()
	o.sort_custom(func(a, b): return a.score > b.score if a.score != b.score else a.falls < b.falls if a.falls != b.falls else a.p.slot < b.p.slot)
	finish(o)

func _paint() -> void:
	for s in S: if s.p.human: s.card = "Flip ready" if s.get("rest", 0.0) <= 0 else "Flip on its way"
	for s in S: if not s.p.human: s.card = ""
	for s in locals():
		if phase != "play" or not s.g.visible or s.get("rest", 0.0) <= 0: continue
		var a := at(Vector3(s.x + (.7 if G.duo else 0.0), s.y + 2.5, .5))
		ui.draw_arc(a, 11, 0, TAU, 24, UI.INK, 9, true)
		ui.draw_arc(a, 11, -PI / 2, -PI / 2 + TAU * (1 - s.rest / REST), 24, Color("ffd84a"), 5, true)
	super()

func think(s: Dictionary) -> Dictionary:
	var o := {x = 0.0, jump = false, held = true, shove = false, down = false}
	if cup.is_empty(): return o
	var T: Dictionary = plats[cup.i]
	s.lag -= STEP
	if s.lag <= 0:
		s.lag = randf_range(.15, .45) * (1.5 - skill() * .7)
		# the next shelf on the way there
		var best := 99.0
		s.T = {}
		for p in plats:
			if p.gone > 0 or p == s.on: continue
			var up: float = p.y - s.y
			if up > 2.45 or (up < .5 and T.y > s.y + 1): continue
			var gap: float = maxf(0, absf(p.x - s.x) - p.w - (s.on.w if s.on else 0.0))
			if gap > 3.4: continue
			var d: float = absf(p.x - T.x) + absf(p.y - T.y) * 1.4 + gap * .5
			if d < best:
				best = d
				s.T = p
		if s.rest <= 0 and s.on and randf() < .1 + .3 * skill():
			# flip when the glass is on the other colour and close, or when nothing leads up
			var near: float = Vector2(T.x - s.x, T.y - s.y).length()
			if (T.gone > 0 and (near < 5 or s.on.tone < 0)) or s.T.is_empty(): o.shove = true
	if s.on == T or (absf(T.y - s.y) < .5 and absf(T.x - s.x) < T.w + 1 and T.gone <= 0):
		o.x = signf(T.x - s.x) if absf(T.x - s.x) > .25 else 0.0
		return o
	if s.T: return seek(s, s.T).merged({shove = o.shove}, true)
	if s.on and s.on.tone >= 0 and randf() < .02: o.down = true
	return o
