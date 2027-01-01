extends Arena
## Hangover Kitchen. Four cooks and one tiny kitchen. The board behind your stove shows three things. Bring them, let them
## cook, and it is served. Anything in a pan can be stolen until then, and anything carried can be knocked away.
enum {EGG, BACON, TOMATO, TOAST, SHROOM}
const POT := [[-8.3, -3.3], [8.3, -3.3], [-8.3, 3.1], [8.3, 3.1]]
const FAT := 1.3          ## how wide a stove is
const STOVE := 1.0        ## and how high
const REACH := 2.55
var items := {}           ## loose food: number to {kind, x, z, y, n}
var pans := []            ## one for each seat: {want, got, cook, shown, board, sizzle}
var held := []            ## what is over each head
var count := 0
var clock := 0.0
var next_ := 0.0

func _ready() -> void:
	scene(22, 12.6, 14.0, 15.6, Vector3(0, .7, .4))
	half = Vector2(10.4, 5.4)
	run = 6.4
	_begin()

func _play() -> void:
	await deal()
	level()
	Rooms.diner(W)
	_island()
	rocks = []
	for q in POT: rocks.append({x = q[0], z = q[1], r = FAT})
	rocks.append({x = 0.0, z = 0.0, r = 1.15})
	items = {}
	pans = []
	held = []
	clock = 0.0
	next_ = 0.0
	count = 0
	var orders: Array = await N.agree("orders", range(4).map(func(_i): return _order()))
	for i in 4:
		S[i].merge({score = 0, card = "", stole_ = 0, mark = 0, big = 1.2, goal_ = -1}, true)
		S[i].g.mood = "idle"
		put(S[i], POT[i][0] * .62, POT[i][1] * .75)
		held.append({n = null, k = 0})
		_stove(i)
		pans[i].want = orders[i]
		_board(i)
	await countdown("Bring what your board shows")
	await N.meet("cook")
	live = true
	Dress.say(top, "Make breakfast")
	while live: await get_tree().process_frame
	phase = "wait"
	G.sfx("ding")
	Dress.say(top, "Kitchen's closed!")
	await wait(1.2)
	var o := S.duplicate()
	o.sort_custom(func(a, b): return a.score > b.score if a.score != b.score else a.stole_ > b.stole_)
	finish(o)

func _order() -> Array:
	var l := [EGG, BACON, TOMATO, TOAST, SHROOM]
	l.shuffle()
	return l.slice(0, 3)

# ---------- the food ----------
## Each one is a thick inked cut-out you can tell apart from across the room.
static func food(par: Node, k: int, s := 1.0) -> Node3D:
	var g := Kit.grp(par)
	g.scale = Vector3.ONE * s
	match k:
		EGG:
			Kit.add(g, Kit.extrude(Kit.bez(-.6, 0, [[-.62, .4, -.2, .5, 0, .46], [.3, .62, .66, .4, .62, .05], [.7, -.3, .3, -.5, 0, -.44], [-.36, -.56, -.62, -.34, -.6, 0]]), .14), Kit.flat("fffaf0"), Vector3.ZERO, 1.0, {line = .0034})
			Kit.paper(g, Kit.ell(.25, .25, 26), Kit.INK, Vector3(.02, .02, .075))
			Kit.paper(g, Kit.ell(.215, .215, 26), "ffb81c", Vector3(.02, .02, .082))
			Kit.paper(g, Kit.ell(.06, .045, 12), "fff3c4", Vector3(-.06, .1, .09))
		BACON:
			Kit.add(g, Kit.extrude(Kit.bez(-.7, .16, [[-.45, .42, -.25, .02, 0, .2], [.25, .4, .45, 0, .7, .2], [.7, -.2], [.45, -.42, .25, -.02, 0, -.2], [-.25, -.4, -.45, 0, -.7, -.2]]), .14), Kit.flat("d8344a"), Vector3.ZERO, 1.0, {line = .0034})
			Kit.paper(g, Kit.bez(-.62, .04, [[-.42, .26, -.24, -.08, 0, .07], [.24, .24, .44, -.1, .62, .06], [.62, -.06], [.44, -.24, .24, .08, 0, -.07], [-.24, -.22, -.42, .1, -.62, -.08]]), "ffc9b0", Vector3(0, 0, .08))
		TOMATO:
			Kit.add(g, Kit.extrude(Kit.ell(.5, .46, 34), .16), Kit.flat("f03a22"), Vector3.ZERO, 1.0, {line = .0034})
			Kit.paper(g, Kit.ell(.36, .33, 30), "ff8a6a", Vector3(0, 0, .085))
			for i in 3: Kit.paper(g, Kit.ell(.1, .06, 14), "ffe08a", Vector3(cos(i * TAU / 3 + .5) * .19, sin(i * TAU / 3 + .5) * .17, .092), {rz = i * TAU / 3 + .5})
		TOAST:
			Kit.add(g, Kit.extrude(Kit.bez(-.4, -.5, [[.4, -.5], [.4, .1], [.68, .2, .58, .56, .3, .54], [-.3, .54], [-.58, .56, -.68, .2, -.4, .1]]), .16), Kit.flat("a8622a"), Vector3.ZERO, 1.0, {line = .0034})
			Kit.paper(g, Kit.bez(-.31, -.41, [[.31, -.41], [.31, .13], [.52, .24, .46, .45, .27, .44], [-.27, .44], [-.46, .45, -.52, .24, -.31, .13]]), "f2c27a", Vector3(0, 0, .085))
		SHROOM:
			Kit.add(g, Kit.extrude(Kit.rrect(.32, .5, .1), .14), Kit.flat("fff0d0"), Vector3(0, -.24, -.02), 1.0, {line = .0034})
			Kit.add(g, Kit.extrude(Kit.bez(-.58, -.08, [[-.54, .72, .54, .72, .58, -.08], [.3, -.18, -.3, -.18, -.58, -.08]]), .18), Kit.flat("8a4cc4"), Vector3.ZERO, 1.0, {line = .0034})
			for q in [[-.24, .16, .1], [.12, .3, .09], [.3, .06, .07]]: Kit.paper(g, Kit.ell(q[2], q[2] * .8, 16), "e4c8f6", Vector3(q[0], q[1], .1))
	Kit.bake(g)
	return g

## A round butcher's block in the middle, to run round.
func _island() -> void:
	var g := Kit.grp(W)
	Kit.add(g, Kit.lathe([[0, 0], [1.0, 0], [1.1, .3], [1.05, .75], [0, .75]], 40), Kit.flat("f03a22"), Vector3.ZERO, 1.0, {line = .0034})
	Kit.add(g, Kit.lathe([[0, .75], [1.25, .75], [1.25, .95], [0, .95]], 40), Kit.flat("e8a45c"), Vector3.ZERO, 1.0, {line = .0034})
	Kit.add(g, Kit.lathe([[0, .957], [1.02, .957]], 40), Kit.flat("f2bd78"), Vector3.ZERO, 1.0, {line = 0.0})
	Props.ice_bucket(g, Vector3(0, .95, -.05), .42)
	Kit.bake(g)

func _stove(i: int) -> void:
	var c := G.colour(S[i].p)
	var g := Kit.grp(W, POT[i][0], 0, POT[i][1])
	flat(Kit.ell(FAT * 1.35, FAT * 1.1, 40), c, Vector3(POT[i][0], .012, POT[i][1] + .35), 0.0, 0.0)
	var side := 1.0 if POT[i][0] < 0 else -1.0
	# the stove: cream enamel, with an oven door in your colour and four brass knobs
	Kit.add(g, Kit.extrude(Kit.rrect(2.3, 2.0, .22), STOVE), Kit.flat("fff0d0"), Vector3(0, STOVE / 2, 0), 1.0, {line = .0036, rx = -PI / 2})
	Kit.paper(g, Kit.rrect(1.84, .56, .12), Kit.INK, Vector3(0, .36, 1.006))
	Kit.paper(g, Kit.rrect(1.76, .48, .09), c.to_html(false), Vector3(0, .36, 1.01))
	Kit.paper(g, Kit.rrect(1.2, .24, .07), c.darkened(.42).to_html(false), Vector3(0, .3, 1.014))
	Kit.paper(g, Kit.rrect(1.3, .07, .03), "fff8e4", Vector3(0, .52, 1.018))
	for x in [-.72, -.24, .24, .72]:
		Kit.paper(g, Kit.ell(.115, .115, 20), Kit.INK, Vector3(x, .8, 1.006))
		Kit.paper(g, Kit.ell(.085, .085, 20), "ffb81c", Vector3(x, .8, 1.01))
	# the ring it stands on, glowing at the edge
	for q in [[1.06, Kit.INK, .006], [1.02, "ff8a1f", .012], [.94, "8f1f1a", .018]]: Kit.add(g, Kit.lathe([[q[0], STOVE + q[2]], [0, STOVE + q[2]]], 48), Kit.flat(q[1]), Vector3.ZERO, 1.0, {line = 0.0})
	# a red enamel pan: thick wall, pale rim, dark inside with a shine round one side
	var at_ := Kit.grp(g, 0, STOVE, 0)
	# the handle comes toward you over the front corner, wood with a brass collar and a hole to hang it by
	var h := Kit.grp(at_, 0, .24, 0)
	h.rotation.y = -side * .82
	h.scale.x = side
	Kit.add(h, Kit.extrude(Kit.bez(.86, .13, [[1.14, .13], [1.3, .13, 1.7, .19, 1.9, .19], [2.12, .19, 2.12, -.19, 1.9, -.19], [1.7, -.19, 1.3, -.13, 1.14, -.13], [.86, -.13]]), .13), Kit.flat("c8602a"), Vector3.ZERO, 1.0, {line = .0034, rx = -PI / 2})
	Places.lay(h, Kit.rrect(.2, .25, .03), "ffc53d", 1.08, .068, 0)
	Places.lay(h, Kit.bez(1.3, .05, [[1.5, .09, 1.66, .11, 1.76, .1], [1.66, .03, 1.5, .02, 1.3, .05]]), "ee9450", 0, .068, 0)
	Places.lay(h, Kit.ell(.07, .07, 18), Kit.INK, 1.92, .07, 0)
	Kit.add(at_, Kit.lathe([[0, .03], [.8, .03], [.88, .07], [1.0, .34], [.92, .34], [.84, .13], [0, .13]], 48), Kit.flat("e23a26"), Vector3.ZERO, 1.0, {line = .0036})
	Kit.add(at_, Kit.lathe([[.995, .345], [.925, .345]], 48), Kit.flat("ffb9a0"), Vector3.ZERO, 1.0, {line = 0.0})
	Kit.add(at_, Kit.lathe([[.84, .135], [.922, .34]], 48), Kit.flat("3c2a4c"), Vector3.ZERO, 1.0, {line = 0.0})
	Kit.add(at_, Kit.lathe([[.84, .14], [0, .14]], 48), Kit.flat("2c1c3a"), Vector3.ZERO, 1.0, {line = 0.0})
	Places.lay(at_, Kit.arc(.68, .07, 1.9, 2.1), "5d4674", 0, .146, 0)
	Places.lay(at_, Kit.ell(.06, .06, 14), "5d4674", -.12, .146, -.67)
	Kit.bake(g)
	var b := Kit.grp(W, POT[i][0], 0, POT[i][1] - 1.12)
	pans.append({want = [], got = [], cook = -1.0, node = g, board = b, food = [], tick = 0.0, serve = 0})

## The board behind a stove: the three things, each with a light that comes on when it is in.
func _board(i: int) -> void:
	var q: Dictionary = pans[i]
	for n in q.board.get_children(): n.queue_free()
	var g := Kit.grp(q.board)
	for x in [-1.05, 1.05]: Kit.add(g, Kit.extrude(Kit.rrect(.14, 1.9, .05), .12), Kit.flat("7a2f1a"), Vector3(x, .95, 0), 1.0, {line = .003})
	Kit.add(g, Kit.extrude(Kit.rrect(3.3, 1.26, .16), .14), Kit.flat("0b4a58"), Vector3(0, 2.35, 0), 1.0, {line = .0036})
	Kit.paper(g, Kit.rrect(3.12, 1.08, .12), G.colour(S[i].p).to_html(false), Vector3(0, 2.35, .075))
	q.slots = []
	for k in 3:
		var x := -1.0 + k * 1.0
		Kit.paper(g, Kit.rrect(.9, .9, .12), "fff8e4", Vector3(x, 2.35, .08))
		food(g, q.want[k], .62).position = Vector3(x, 2.35, .14)
		var tick_ := Kit.grp(q.board, x + .3, 2.05, .3)
		Kit.paper(tick_, Kit.ell(.22, .22, 22), Kit.INK)
		Kit.paper(tick_, Kit.ell(.175, .175, 22), "2f9a4a", Vector3(0, 0, .005))
		Kit.paper(tick_, Kit.poly([[-.1, 0], [-.05, .05], [-.02, .01], [.07, .11], [.12, .06], [-.02, -.09]]), "ffffff", Vector3(0, -.01, .01))
		tick_.visible = q.want[k] in q.got
		q.slots.append(tick_)
	Kit.bake(g)

func _refill(i: int) -> void:
	var q: Dictionary = pans[i]
	for n in q.food: if is_instance_valid(n): n.queue_free()
	q.food = []
	for k in q.got.size():
		var n := food(W, q.got[k], .72)
		n.position = Vector3(POT[i][0] + [-.42, .42, 0][k], STOVE + .2 + k * .03, POT[i][1] + [.1, .12, -.38][k])
		n.rotation.x = -PI / 2 + .35
		q.food.append(n)
	for k in 3: q.slots[k].visible = q.want[k] in q.got

# ---------- rules ----------
func near_pan(s: Dictionary, i: int) -> bool: return Vector2(s.x - POT[i][0], s.z - POT[i][1]).length() < REACH

func tick() -> void:
	if pans.size() < 4 or not live: return
	clock += STEP
	drain(tu("time") - clock, tu("time"))
	for k in items:
		var e: Dictionary = items[k]
		if e.y > 0:
			e.vy -= 24 * STEP
			e.y = maxf(0, e.y + e.vy * STEP)
	for s in S:
		if not N.drives(s.p) or s.stun > 0: continue
		if s.mark == 0:
			for k in items:
				var e: Dictionary = items[k]
				if e.y < .9 and Vector2(e.x - s.x, e.z - s.z).length() < .95:
					ask("grab%d" % k, "grab", [k, s.p.slot])
					break
		elif near_pan(s, s.p.slot):
			var q: Dictionary = pans[s.p.slot]
			var f: int = s.mark - 1
			if q.cook < 0 and f in q.want and f not in q.got: ask("put%d_%d" % [s.p.slot, q.got.size()], "put", [s.p.slot, f])
	if not N.boss: return
	for i in 4:
		var q: Dictionary = pans[i]
		if q.cook >= 0 and clock > q.cook + tu("cook"): ask("serve%d_%d" % [i, q.serve], "serve", [i, _order(), q.serve])
	next_ -= STEP
	if next_ <= 0 and items.size() < int(tu("most")):
		next_ = tu("spawn")
		# mostly what somebody is after, and never too much of one thing
		var l := [EGG, BACON, TOMATO, TOAST, SHROOM]
		if randf() < .75:
			l = []
			for i in 4: for f in pans[i].want: if f not in pans[i].got: l.append(f)
		if l.is_empty(): l = [EGG]
		var f: int = l.pick_random()
		if items.values().filter(func(e): return e.kind == f).size() < 3:
			var p := _free_spot()
			count += 1
			N.tell("drop", [count, f, p.x, p.y, 6.5])
	if clock > tu("time"): ask("shut", "shut")

func _free_spot() -> Vector2:
	var best := Vector2(0, 3)
	var far := -1.0
	for i in 8:
		var p := Vector2(randf_range(-5.6, 5.6), randf_range(-4.6, 4.6))
		var d := p.length() - .6
		for e in items.values(): d = minf(d, p.distance_to(Vector2(e.x, e.z)))
		for s in S: d = minf(d, p.distance_to(Vector2(s.x, s.z)))
		if d > far:
			far = d
			best = p
	return best

## X: take from a pan that is not yours, throw away what you do not want, or shove.
func act(s: Dictionary) -> void:
	if s.cd > 0: return
	if s.mark == 0:
		for i in 4: if i != s.p.slot and near_pan(s, i) and pans[i].got.size():
			s.cd = .5
			s.punch = .2
			ask("steal%d" % s.p.slot, "steal", [s.p.slot, i])
			return
	elif not S.any(func(o): return o != s and Vector2(o.x - s.x, o.z - s.z).length() < 1.9):
		s.cd = .4
		s.punch = .2
		N.req("toss", [s.p.slot, s.mark - 1, clampf(s.x + s.dx * 2.6, -9, 9), clampf(s.z + s.dz * 2.6, -4.6, 4.6)])
		s.mark = 0
		return
	super(s)

func on_hit(by: Dictionary, s: Dictionary, _how: String) -> void:
	if s.mark > 0 and N.drives(s.p):
		N.req("toss", [s.p.slot, s.mark - 1, clampf(s.x + (s.x - by.x) * 1.3, -9, 9), clampf(s.z + (s.z - by.z) * 1.3, -4.6, 4.6)])
		s.mark = 0

func allow(n: String, a: Array) -> bool:
	match n:
		"grab": return live and items.has(a[0]) and S[a[1]].mark == 0
		"put": return live and a[1] not in pans[a[0]].got and pans[a[0]].cook < 0
		"steal": return live and pans[a[1]].got.size() > 0 and S[a[0]].mark == 0
		"serve": return live and pans[a[0]].cook >= 0 and pans[a[0]].serve == a[2]
		"toss":
			if live:
				count += 1
				N.tell("drop", [count, a[1], a[2], a[3], 1.4])
			return false
		"shut": return live
	return super(n, a)

func on_ev(n: String, a: Array) -> void:
	super(n, a)
	match n:
		"drop":
			var g := Kit.grp(W)
			food(g, a[1], 1.05)
			# clear of the stoves and the block, wherever it was thrown
			var p := Vector2(a[2], a[3])
			for r in rocks:
				var d := p - Vector2(r.x, r.z)
				if d.length() < r.r + .7: p = Vector2(r.x, r.z) + (d.normalized() if d.length() > .1 else Vector2(0, 1)) * (r.r + .7)
			items[a[0]] = {kind = a[1], x = clampf(p.x, -9.8, 9.8), z = clampf(p.y, -5, 5), y = a[4], vy = 0.0 if a[4] > 3 else 5.0, n = g, sh = flat(Kit.ell(.52, .3, 24), Color(.05, .02, .1, .32), Vector3(p.x, .02, p.y), 0.0, 0.0)}
		"grab":
			if not items.has(a[0]): return
			var s: Dictionary = S[a[1]]
			s.mark = items[a[0]].kind + 1
			items[a[0]].n.queue_free()
			items[a[0]].sh.queue_free()
			items.erase(a[0])
			s.g.pop(5)
			G.sfx("pick", 1.1)
		"put":
			var s: Dictionary = S[a[0]]
			var q: Dictionary = pans[a[0]]
			q.got.append(a[1])
			s.mark = 0
			_refill(a[0])
			G.sfx("fizz", 1.2)
			s.g.pop(7)
			if q.got.size() == 3:
				q.cook = clock
				pop("Cooking!", POT[a[0]][0], POT[a[0]][1], G.loud(s.p), .8)
		"steal":
			var s: Dictionary = S[a[0]]
			var q: Dictionary = pans[a[1]]
			if q.got.is_empty(): return
			s.mark = q.got.pop_back() + 1
			s.stole_ += 1
			q.cook = -1.0
			_refill(a[1])
			G.sfx("whoosh")
			pop("Stolen!", POT[a[1]][0], POT[a[1]][1], Color("ff8d74"), .8)
			S[a[1]].g.pop(-7)
			G.buzz(S[a[1]].p)
		"serve":
			var s: Dictionary = S[a[0]]
			var q: Dictionary = pans[a[0]]
			q.got = []
			q.cook = -1.0
			q.want = a[1]
			q.serve += 1
			s.score += 1
			_refill(a[0])
			_board(a[0])
			G.sfx("ding")
			pop("Breakfast! +1", POT[a[0]][0], POT[a[0]][1], G.loud(s.p), .8)
			Fx.burst(W, Vector3(POT[a[0]][0], STOVE + .4, POT[a[0]][1]), ["ffb81c", "fffaf0", "f03a22"], 14, 5.5, .15, .05)
			s.g.pop(11)
		"shut": live = false

func _process(dt: float) -> void:
	super(dt)
	if held.size() < 4: return
	for k in items:
		var e: Dictionary = items[k]
		e.n.position = Vector3(e.x, .52 + e.y + sin(now * 3 + k) * .06, e.z)
		e.n.rotation.x = -.35
		e.sh.position = Vector3(e.x, .02, e.z)
		e.sh.scale = Vector3.ONE * clampf(1 - e.y * .1, .4, 1)
	for i in 4:
		var s: Dictionary = S[i]
		if held[i].k != s.mark:
			if held[i].n: held[i].n.queue_free()
			held[i].n = food(W, s.mark - 1, 1.0) if s.mark > 0 else null
			held[i].k = s.mark
		if held[i].n:
			held[i].n.position = spot(s) + Vector3(0, 2.75 + s.g.hop, .1)
			held[i].n.rotation.x = -.3
			s.g.air = true
		var q: Dictionary = pans[i]
		if q.cook >= 0 and live:
			for n in q.food.size(): q.food[n].position.y = STOVE + .2 + n * .03 + absf(sin(now * 13 + n * 2)) * .1
			q.tick -= dt
			if q.tick <= 0:
				q.tick = .16
				Fx.burst(W, Vector3(POT[i][0], STOVE + .4, POT[i][1]), ["fff0d0", "ffffff"], 2, 2.2, .1, STOVE)

func extra() -> void:
	super()
	if phase != "play" or pans.size() < 4: return
	for i in 4:
		if pans[i].cook < 0: continue
		var u := clampf((clock - pans[i].cook) / tu("cook"), 0, 1)
		var c := at(Vector3(POT[i][0], STOVE + 1.1, POT[i][1] + .6)) + Vector2(0, 52)
		UI.cut(ui, Rect2(c.x - 52, c.y - 11, 104, 22), UI.INK, i, 2)
		ui.draw_rect(Rect2(c.x - 46, c.y - 5, 92 * u, 10), Color("ffd84a"))
	for s in locals():
		if s.mark == 0 and live:
			for i in 4: if i != s.p.slot and near_pan(s, i) and pans[i].got.size(): UI.small(ui, "%s to steal" % G.cap(s.p, ["X", "X", ""]), at(spot(s) + Vector3(0, 3.0, 0)), 20)

func think(s: Dictionary) -> Dictionary:
	var me_: int = s.p.slot
	if pans.size() < 4: return {}
	var q: Dictionary = pans[me_]
	if s.lag <= 0:
		s.lag = randf_range(.18, .4) * (1.5 - skill() * .7)
		s.want_ = ""
		if s.mark > 0:
			var f: int = s.mark - 1
			if f in q.want and f not in q.got and q.cook < 0: s.T = Vector2(POT[me_][0], POT[me_][1]) * .8
			else:
				s.want_ = "toss"
				s.T = Vector2.ZERO + Vector2(randf_range(-3, 3), 3)
		else:
			var best := 99.0
			s.T = Vector2(POT[me_][0] * .7, POT[me_][1] * .7)
			if q.cook < 0:
				for e in items.values():
					if e.kind in q.want and e.kind not in q.got:
						var d := Vector2(e.x - s.x, e.z - s.z).length()
						if d < best:
							best = d
							s.T = Vector2(e.x, e.z)
			for i in 4:
				if i == me_ or pans[i].got.is_empty(): continue
				var f: int = pans[i].got[-1]
				var use: bool = f in q.want and f not in q.got and q.cook < 0
				var d := Vector2(POT[i][0] - s.x, POT[i][1] - s.z).length() + (5.0 if use else 11.0) - (4.0 if pans[i].cook >= 0 else 0.0) - skill() * 2
				if d < best:
					best = d
					s.T = Vector2(POT[i][0], POT[i][1])
					s.want_ = "steal"
	var r := toward(s, s.T.x, s.T.y, .3)
	# round the block in the middle, not into it
	var a := Vector2(s.x, s.z)
	var dir := Vector2(r.get("x", 0.0), r.get("z", 0.0))
	if a.length() < 2.6 and dir.dot(-a.normalized()) > .5:
		var side := Vector2(-a.y, a.x).normalized()
		dir = side * (1.0 if side.dot(s.T - a) > 0 else -1.0)
		r.x = dir.x
		r.z = dir.y
	r.act = false
	if s.want_ == "steal": for i in 4: if i != me_ and near_pan(s, i) and pans[i].got.size() and s.mark == 0: r.act = randf() < .06
	if s.want_ == "toss": r.act = randf() < .05
	elif s.mark == 0 and S.any(func(o): return o != s and o.mark > 0 and Vector2(o.x - s.x, o.z - s.z).length() < 1.6): r.act = shove_near(s, .03)
	return r
