extends Arena
## Walk the Line. The road shows you the safe way once, then hides it. Walk it from memory.
## Every wrong step leaves a hole, so the brave help everyone behind them.
## You drink a beer before each road. The world sways more, but the way stays lit for longer.
const NX := 9
const NZ := 9
const CX := 1.72
const CZ := 1.06
var ROUNDS: int:
	get: return int(tu("rounds"))
const POINTS := [4, 3, 2, 1]
var LIMIT: float:
	get: return tu("limit")
const FAR := -NZ * CZ / 2
var safe_ := {}          ## cell: true
var route := []
var tiles := []
var gone := {}
var clock := 0.0
var home := []
var over_ := false
var shown := 0.0         ## how lit the safe way is
var show_till := 0.0
var run_from := 0.0      ## when the light set off
var run_step := .15      ## how long it takes over each step
var round_ := 0
var tipsy := 0.0         ## how much the world is swaying
var rest_ := Transform3D()
var mugs := []

func _ready() -> void:
	run = 4.6
	jumps = false
	bumps = false
	half = Vector2(NX * CX / 2 - .05, NZ * CZ / 2 + 1.3)
	scene(24.6, 14.8, 14.5, 15, Vector3(0, .3, .4))
	rest_ = cam.transform
	_begin()

func _play() -> void:
	for s in S: s.merge({score = 0, card = "", falls = 0}, true)
	tipsy = 0
	for k in ROUNDS:
		round_ = k
		stands(k + 1, ROUNDS, "Beer")
		await deal()
		_build()
		if k:
			unsweep()
			phase = "count"
		else: await countdown("One beer first")
		phase = "play"
		await _beer(k)
		Dress.say(top, "Remember the way")
		var t: float = await N.meet("look")
		# a light runs along it and leaves the whole way lit behind it, long enough for a good look
		run_from = t
		run_step = .11 * tu("show")
		show_till = t + route.size() * run_step + tu("whole")
		G.sfx("join", .9)
		while N.clock() < show_till: await get_tree().process_frame
		G.sfx("go")
		live = true
		while not over_: await get_tree().process_frame
		live = false
		show_till = N.clock() + 3
		await wait(1.6)
		await N.meet("rest")
		if k < ROUNDS - 1: await sweep()
	var o := S.duplicate()
	o.sort_custom(func(a, b): return a.score > b.score if a.score != b.score else a.falls < b.falls if a.falls != b.falls else a.p.slot < b.p.slot)
	finish(o)

## Bottoms up. Everybody has one, and it shows.
func _beer(k: int) -> void:
	Dress.say(top, ["First beer!", "Second beer!", "Third beer!"][k])
	mugs.clear()
	for s in S:
		var m := Kit.grp(W, s.x + .45, 1.3, s.z + .35)
		_mug(m)
		m.scale = Vector3.ONE * .01
		var tw := create_tween()
		tw.tween_property(m, "scale", Vector3.ONE * .72, .2).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
		tw.tween_interval(.15)
		tw.tween_property(m, "rotation:z", 1.5, .25)
		tw.parallel().tween_property(m, "position:x", s.x + .2, .25)
		tw.tween_interval(.55)
		tw.tween_property(m, "scale", Vector3.ONE * .01, .15)
		tw.tween_callback(m.queue_free)
	await wait(.4)
	for s in S: s.g.pouring = true
	G.sfx("gulp", .9)
	await wait(.45)
	G.sfx("gulp", 1.1)
	create_tween().tween_property(self, "tipsy", [.55, 1.15, 1.9][k], .9)
	await wait(.4)
	for s in S:
		s.g.pouring = false
		s.g.pop(8)
	pop("Hic!", S[randi() % S.size()].x, S[0].z, Color("ffc53d"))
	await wait(.35)

func _mug(m: Node3D) -> void:
	Kit.add(m, Kit.lathe([[0, 0], [.42, 0], [.46, .9], [0, .9]], 24), "mustard", Vector3.ZERO, 1.0, {line = .003})
	Kit.add(m, Kit.lathe([[0, .86], [.5, .86], [.54, 1.02], [.4, 1.16], [0, 1.2]], 20), Kit.flat("fff0d0"), Vector3.ZERO, 1.0, {line = .003})
	Kit.add(m, Kit.extrude(Kit.arc(.3, .1, -PI / 2, PI / 2), .14), "cream", Vector3(.46, .46, 0), 1.0, {line = .003})

func _build() -> void:
	level()
	gone.clear()
	safe_.clear()
	route.clear()
	home.clear()
	tiles.clear()
	over_ = false
	clock = 0
	shown = 0
	show_till = 0
	Sets.roadside(W, cam)
	# a winding way from the near side to the far side
	var spare := []
	for i in 1500:
		_wind()
		if _winding(): break
		if route.size() > spare.size(): spare = route.duplicate()
		route.clear()
	if route.is_empty(): route = spare
	for i in route: safe_[i] = true
	for i in NX * NZ:
		var n := Kit.grp(W, _at(i).x, 0, _at(i).y)
		Kit.add(n, Kit.extrude(Kit.rrect(CX - .15, CZ - .15, .14), .35), Kit.flat("4a2a6a"), Vector3(0, -.18, 0), 1.0, {line = 0.0, rx = -PI / 2})
		var lid := Kit.add(n, Kit.extrude(Kit.rrect(CX - .2, CZ - .2, .12), 0), Kit.flat("5c3882" if (i % NX + i / NX) % 2 else "563379"), Vector3(0, .0, 0), 1.0, {line = 0.0, rx = -PI / 2})
		var glow: Node3D = null
		if safe_.has(i):
			glow = Kit.add(n, Kit.extrude(Kit.rrect(CX - .2, CZ - .2, .12), 0), Kit.flat("ffc53d"), Vector3(0, .012, 0), 1.0, {line = 0.0, rx = -PI / 2})
			glow.scale = Vector3.ONE * .01
		tiles.append({n = n, lid = lid, glow = glow, t = 0.0, ok = false})
	for i in S.size():
		S[i].merge({knows = 0, err = -1, drop_ = 0.0}, true)
		S[i].g.mood = "idle"
		S[i].card = "%d falls" % S[i].falls
		put(S[i], across(i, 2.4, 14.0), -FAR + .75)
		S[i].dz = -1.0

## It wanders across and up. It never touches itself, so every step has one answer.
func _wind() -> void:
	route.clear()
	var c := Vector2i(randi_range(1, NX - 2), NZ - 1)
	route.append(c.x + c.y * NX)
	var d := Vector2i(0, -1)
	for i in 60:
		if c.y == 0: return
		var l := []
		for q in [[Vector2i(0, -1), 6], [Vector2i(-1, 0), 5], [Vector2i(1, 0), 5], [Vector2i(0, 1), 1]]:
			var to: Vector2i = c + q[0]
			if q[0] == -d or to.x < 0 or to.x >= NX or to.y >= NZ - (1 if q[0].y > 0 else 0): continue
			var near := 0
			for e in [Vector2i(0, -1), Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, 1)]:
				var o: Vector2i = to + e
				if o.x >= 0 and o.x < NX and o.y >= 0 and o.y < NZ and route.has(o.x + o.y * NX): near += 1
			if near > 1 or route.has(to.x + to.y * NX): continue
			for k in q[1] + (3 if q[0] == d else 0): l.append(q[0])
		if l.is_empty(): break
		d = l.pick_random()
		c += d
		route.append(c.x + c.y * NX)
	route.clear()

## A road worth remembering: a few turns, never doubling back, except once on the last road. A little longer each time.
func _winding() -> bool:
	if route.is_empty(): return false
	var xs := route.map(func(i): return i % NX)
	var back := 0
	for i in route.size() - 1: if route[i + 1] - route[i] == NX: back += 1
	var want := 13 + 2 * round_
	return xs.max() - xs.min() >= 3 and back <= (1 if round_ > 1 else 0) and route.size() >= want and route.size() <= want + 3

func _at(i: int) -> Vector2: return Vector2((i % NX - (NX - 1) / 2.0) * CX, (i / NX - (NZ - 1) / 2.0) * CZ)

func cell(s: Dictionary) -> int:
	if absf(s.z) >= NZ * CZ / 2: return -1
	return clampi(int((s.x + NX * CX / 2) / CX), 0, NX - 1) + NX * clampi(int((s.z + NZ * CZ / 2) / CZ), 0, NZ - 1)

func grounded(s: Dictionary) -> bool:
	var c := cell(s)
	return s.y > -.4 and (c < 0 or not gone.has(c))

func _break(i: int) -> void:
	if gone.has(i): return
	gone[i] = true
	var n: Node3D = tiles[i].n
	var tw := create_tween()
	tw.tween_property(n, "position:y", -9.0, .7).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.parallel().tween_property(n, "rotation:z", randf_range(-1, 1), .7)
	tw.tween_callback(n.hide)

func tick() -> void:
	if not live: return
	clock += STEP
	Dress.say(top, "Walk the line")
	drain(LIMIT - clock, LIMIT)
	for s in S:
		if s.done or not N.drives(s.p): continue
		if s.y < -4 or s.y < -.4 and absf(s.z) >= NZ * CZ / 2 + .2:
			put(s, clampf(s.x, -5, 5), -FAR + .75)
			s.dz = -1.0
			s.stun = tu("back")
			s.safe = .8
			s.g.pop(6)
			continue
		var c := cell(s)
		if c >= 0 and s.y > -.1 and not safe_.has(c) and not gone.has(c):
			_break(c)
			N.req("wrong", [s.p.slot, c])
		if c >= 0 and gone.has(c): s.on = false
		if s.z < FAR - .35 and s.on and s.y > -.1: ask("over%d" % s.p.slot, "over", [s.p.slot])
	# later rounds give you one more quick look
	if N.boss and round_ > 0 and tu("peek") > .5 and clock > 9 and clock - STEP <= 9: N.tell("peek", [N.clock() + .7])
	if N.boss and clock > LIMIT: N.tell("end")

func allow(n: String, a: Array) -> bool:
	match n:
		"wrong": return live
		"over":
			if not live or S[a[0]].done: return false
			N.tell("over", a)
			if S.filter(func(s): return not s.done).size() < 2: N.tell("end")
			return false
	return super(n, a)

func on_ev(n: String, a: Array) -> void:
	super(n, a)
	match n:
		"peek":
			show_till = a[0]
			G.sfx("pick", 1.2)
		"wrong":
			var s: Dictionary = S[a[0]]
			_break(a[1])
			s.falls += 1
			s.card = "%d fall%s" % [s.falls, "" if s.falls == 1 else "s"]
			pop("Whoops", _at(a[1]).x, _at(a[1]).y, Color("ff8d74"))
			G.sfx("lose", 1.2)
			if s.p.human: kick(.15); G.buzz(s.p)
		"over":
			var s: Dictionary = S[a[0]]
			if s.done: return
			s.done = true
			var got: int = POINTS[home.size()] if S.size() < 5 else [9, 7, 5, 4, 3, 2, 1, 1][home.size()]
			home.append(s)
			s.score += got
			s.g.mood = "happy"
			pop("+%d" % got, s.x, s.z, G.loud(s.p))
			G.sfx("coin", 1.1 if s.p.human else .8)
		"end":
			if over_: return
			Dress.say(top, "%s walks it best" % home[0].p.name if home else "Nobody walks it")
			G.sfx("ding")
			over_ = true

func _process(dt: float) -> void:
	super(dt)
	# the camera is as drunk as you are
	var u: float = wk * .9
	var d := tipsy * tu("sway")
	cam.transform = rest_ * Transform3D(Basis.from_euler(Vector3(sin(u * .83) * .012 * d, sin(u * .61) * .02 * d, sin(u) * .042 * d + sin(u * 2.3) * .012 * d)), Vector3(sin(u * .7) * .42 * d, cos(u * 1.1) * .22 * d, sin(u * .5) * .7 * d))
	if not W or tiles.is_empty(): return
	var on_: bool = N.clock() < show_till
	for k in route.size():
		var t: Dictionary = tiles[route[k]]
		if not is_instance_valid(t.glow): continue
		# lights run along the way, near end first
		var want := 1.0 if on_ and (over_ or live) else 0.0
		if on_ and not over_ and not live and phase == "play":
			want = 1.0 if (N.clock() - run_from) / run_step >= k else 0.0
		# a tile you have stood on stays lit under you
		if live and not over_ and locals().any(func(s): return cell(s) == route[k] and s.y > -.1): want = 1.0
		t.t = lerpf(t.t, want, minf(1, dt * (14 if want > 0 else 9)))
		t.glow.scale = Vector3.ONE * maxf(.01, t.t)
		t.glow.visible = t.t > .03

func spot(s: Dictionary) -> Vector3: return Vector3(s.x, s.y, s.z)

## Your arm needs a rest between shoves here. The ring over your head shows how long.
func extra() -> void:
	if not live: return
	for s in locals():
		if s.cd <= 0 or s.done: continue
		var a := at(spot(s) + Vector3(0, 2.25, 0)) - Vector2(0, 62 if G.duo else 34)
		ui.draw_arc(a, 13, 0, TAU, 28, UI.INK, 10, true)
		ui.draw_arc(a, 13, -PI / 2, -PI / 2 + TAU * clampf(1 - s.cd / tu("wait"), .02, 1), 28, G.loud(s.p), 5, true)

func think(s: Dictionary) -> Dictionary:
	if s.stun > 0: return {}
	var c := cell(s)
	var k := route.find(c)
	if s.lag <= 0:
		s.lag = randf_range(.05, .16) * (1.6 - skill())
		if s.z < FAR + .1: s.T = Vector2(s.x, FAR - 1)
		elif c < 0: s.T = _at(route[0]) + Vector2(randf_range(-.2, .2), 0)
		elif k >= 0 and k + 1 >= route.size(): s.T = Vector2(s.x, FAR - 1)
		elif k >= 0:
			var g: int = route[k + 1]
			# sometimes the memory fails, but never twice in the same place
			if k + 1 > s.knows and randf() < [.2, .13, .08][G.opt.bots] / maxf(1, 1 + .5 * s.falls):
				var bad := [c - NX, c - 1, c + 1].filter(func(q): return q >= 0 and q < NX * NZ and not safe_.has(q) and not gone.has(q) and absi(q % NX - c % NX) < 2)
				if bad: g = bad.pick_random()
			s.knows = maxi(s.knows, k + 1)
			s.T = _at(g)
	# line up before stepping across, so nobody clips a corner
	var d := Vector2(s.T.x - s.x, s.T.y - s.z)
	var o := toward(s, s.T.x, s.T.y, .08)
	if c >= 0:
		var m := _at(c)
		if absf(d.y) > absf(d.x) and absf(s.x - s.T.x) > .3: o = toward(s, s.T.x, m.y, .08)
		elif absf(d.x) >= absf(d.y) and absf(s.z - s.T.y) > .22: o = toward(s, m.x, s.T.y, .08)
	o.act = shove_near(s, .006 + .01 * skill())
	return o
