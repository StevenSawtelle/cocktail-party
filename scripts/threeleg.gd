extends Arena
## Three-Legged Bar Crawl. Partners are tied at the ankle, so nothing happens unless both step on the same beat.
## Two pairs, two copies of the same road, three bars. One of you can lead with a lean. Pull two ways and you tangle.
## The host settles every beat for both pairs and tells everyone, so all screens walk the same steps.
const LEG := 20                 ## steps from one bar to the next
const GOAL := LEG * 3
const TIME := 120.0
const LANE := 2.4
const DEEP := 1.9               ## how long one step is
const MIDS := [-4.35, 4.35]     ## the middle of each pair's road
const APART := .62
var SLOW: float: ## seconds between beats: at the start, and at a full run
	get: return tu("slow")
var FAST: float:
	get: return minf(tu("fast"), tu("slow"))
var SPOT_ON: float:
	get: return tu("fine")
var FINE: float: ## how far off the beat still counts
	get: return .17 * tu("window")
const OPEN := .3                ## a press before this belongs to nobody
const ZIG := [0, 1, 2, 1]
enum {REST, STEP_, CLEAN, TANGLE, CRASH, SLIDE}
var P := []                     ## one entry per pair
var blocks := {}                ## row * 3 + lane: which kind of thing is in the way
var rollers := {}               ## row: where in its zigzag that keg starts
var trays := {}                 ## row * 3 + lane
var clock := 0.0
var home_ := Transform3D()
var apart_ := 0.0               ## how far it has stepped back
var along := 0.0                ## how far the camera has followed
var tipsy := 0.0
var winner := -1
var note := ""
var note_t := 0.0

func _ready() -> void:
	together = true
	shoves = false
	jumps = false
	bumps = false
	keep = false
	scene(17.6, 10.6, 12.6, 12.2, Vector3(0, 0, -1.9))
	home_ = cam.transform
	_begin()

func _play() -> void:
	await deal()
	await draw_sides()
	var sd: int = await N.agree("road", randi())
	level()
	clock = 0
	along = 0
	tipsy = 0
	winner = -1
	note = ""
	_chart(sd)
	_road()
	P.clear()
	for t in 2:
		var m := on_side(t)
		var q := {m = m, row = 0, lane = 1, n = 0, T = INF, p = SLOW, taps = {}, run = 0, due = [], was = Vector3.ZERO, to = Vector3.ZERO, t0 = -9.0, dur = .26, how = REST, down = 0.0, tie = null, things = {}}
		q.was = _cell(t, 0, 1)
		q.to = q.was
		P.append(q)
		for i in 2:
			m[i].merge({still = true, score = 0, card = "", clean = 0, mark = 0, tap = [-1, 0.0], planned = -1, when = 0.0, want = 0, falls = 0, sway = 0.0}, true)
			put(m[i], q.to.x + (i * 2 - 1) * APART, 0)
			m[i].g.mood = "idle"
			m[i].g.rotation = Vector3.ZERO
		_things(t)
		_scarf(t)
	_count()
	await versus([TEAMS[0][0], TEAMS[1][0]], ["Tied at the ankle", "Tied at the ankle"])
	await countdown("Step when the ring closes")
	var from: float = await N.meet("off") + 1.5
	for q in P:
		q.T = from
		q.due = [from]
	live = true
	while live: await get_tree().process_frame
	phase = "wait"
	G.sfx("go", .8)
	Dress.say(top, "%s made it!" % tabs[winner] if P[winner].row >= GOAL else "Closing time!")
	for s in on_side(winner): s.g.mood = "happy"
	await wait(1.5)
	finish_sides(winner)

func _count() -> void:
	for t in 2: tally[t] = "%d to go" % (GOAL - P[t].row)

## Is somebody at this computer in this pair?
func _ours(t: int) -> bool: return on_side(t).any(func(s): return s.p.human)
func pair_of(s: Dictionary) -> Dictionary: return P[side_of(s)]
func mate(s: Dictionary) -> Dictionary: return mates(s)[0]
func _cell(t: int, row: int, lane: int) -> Vector3: return Vector3(MIDS[t] + (lane - 1) * LANE, 0, -row * DEEP)
func _zig(row: int, n: int) -> int: return ZIG[(n + rollers[row]) % 4]

# ---------- the road ----------
## The same road for both pairs, a little meaner after every bar. There is always a way through.
func _chart(sd: int) -> void:
	var r := Sets.rng(sd)
	blocks.clear()
	rollers.clear()
	trays.clear()
	var row := 4
	var gap_ := 1                # the way through the last wall
	while row < GOAL - 1:
		var part := row / LEG
		var into := row % LEG
		if into < 3 and part > 0 or into > LEG - 2:
			row += 1
			continue
		if part and r.randf() < [0, .3, .38][part]: rollers[row] = r.randi() % 4
		elif part and r.randf() < [0, .45, .6][part]:
			gap_ = (gap_ + 1 + r.randi() % 2) % 3
			for l in 3: if l != gap_: blocks[row * 3 + l] = r.randi() % 3
		else: blocks[row * 3 + r.randi() % 3] = r.randi() % 3
		row += 3 if part == 0 else 2 + int(r.randf() < .3)
	# golden trays carry you three steps, wherever there is a clear run
	for part in 3:
		var ok := []
		for y in range(part * LEG + 3, part * LEG + LEG - 4):
			if rollers.has(y) or rollers.has(y + 1) or rollers.has(y + 2) or rollers.has(y + 3): continue
			for l in 3:
				if range(4).all(func(j): return not blocks.has((y + j) * 3 + l)): ok.append(y * 3 + l)
		for i in 2:
			if ok.is_empty(): break
			var c: int = ok[r.randi() % ok.size()]
			trays[c] = true
			ok = ok.filter(func(o): return absi(o / 3 - c / 3) > 4)

func _slab(g: Node3D, w: float, d: float, c, x: float, y: float, z: float, line := 0.0, round_ := .1) -> void:
	Kit.add(g, Kit.extrude(Kit.rrect(w, d, round_), .09 if line else 0.0), Kit.flat(c), Vector3(x, y - (.045 if line else 0.0), z), 1.0, {line = line, rx = -PI / 2})

func _road() -> void:
	var g := Kit.grp(W)
	var far := -GOAL * DEEP
	_slab(g, 90, 190, "e07a35", 0, -.1, far / 2)
	Sets.scatter(g, Rect2(-24, far - 14, 48, -far + 24), 70, ["d06c2b", "ea8a44"], func(p): return Vector3(p.x, -.09, p.y), true, 1.5, 7)
	for t in 2:
		var x: float = MIDS[t]
		_slab(g, LANE * 3 + .7, -far + 14, tint(t), x, .0, far / 2 - 1, .003, .5)
		for i in range(-2, GOAL + 3):
			for l in 3: _slab(g, LANE - .08, DEEP - .08, "4d2356" if (i + l) % 2 else "56285f", x + (l - 1) * LANE, .02, -i * DEEP)
	# a mat in front of every bar, and the bar's sign on both sides
	var m := Sets.mover(W)
	for b in range(1, 4):
		var z := -b * LEG * DEEP
		for t in 2:
			_slab(g, LANE * 3 - .1, DEEP * 1.1, "ffb81c" if b < 3 else "fff0d0", MIDS[t], .035, z)
			_slab(g, LANE * 3 - .4, DEEP * .9, "8f1030", MIDS[t], .045, z)
			var w := Letters.write(g, ["", "Bar one", "Bar two", "Last bar"][b], "stencil", LANE * 3 - 1.4, 1.1, "ffd84a" if b < 3 else "fff0d0", Vector3(MIDS[t], .055, z), {own = true})
			w.rotation.x = -PI / 2
		for d in [-1, 1]: Sets.road_sign(m, Vector3(d * 10.6 - .3, 2.2, z - .6), .62, ["", "cactus", "sun", "martini"][b], ["", "teal", "berry", "tomato"][b])
	# flower beds down the middle, and a kerb on the outside
	for i in 34:
		var z := 2.0 - i * DEEP * 1.7
		if z < far: break
		if i % 2: _slab(g, .22, DEEP * .9, "f4a35c", 0, -.02, z)
		else: Places.bed(g, Vector3(0, -.05, z), i)
	# roadside things, close enough to feel the speed
	var r := Sets.rng(5)
	for i in 15:
		var z := 1.0 - i * 6.6
		for d in [-1, 1]:
			var x: float = d * r.randf_range(9.9, 11.4)
			if absf(fposmod(-z + 6, LEG * DEEP) - 6) < 3.4: continue
			match (i + (1 if d > 0 else 0)) % 4:
				0: Sets.cactus(W, Vector3(x, 0, z), r.randf_range(.8, 1.1))
				1: Places.parasol(g, Vector3(d * 11.3, 0, z), ["f03a22", "0fa39a", "ff6f9c"][i % 3])
				2: Sets.plant(W, Vector3(x, 0, z), .8, i % 3)
				3:
					# a lamp with a warm pool of light under it
					Kit.add(g, Kit.cyl(.07, .1, 3.4, 10), Kit.flat("2a1024"), Vector3(x, 1.7, z), 1.0, {line = .0024})
					Kit.add(g, Kit.lathe([[0, .7], [.2, .66], [.62, .1], [.56, 0], [0, 0]], 24), "teal", Vector3(x, 3.3, z), 1.0, {line = .003})
					Kit.add(g, Kit.lathe([[1.5, 0], [0, 0]], 30), Kit.flat("f7a552"), Vector3(x, -.06, z), 1.0, {line = 0.0})
	# the last bar itself, across the end of the road
	var e := Kit.grp(g, 0, 0, far - DEEP * 2.4)
	Kit.paper(e, Kit.poly([[-14, 0], [14, 0], [14, 5], [-14, 5]]), "0b6f72")
	Kit.paper(e, Kit.poly([[-14, 0], [14, 0], [14, 1.1], [-14, 1.1]]), "084c55", Vector3(0, 0, .02))
	for t in 2:
		Kit.paper(e, Kit.rrect(3.4, 7.0, .4), "fff0d0", Vector3(MIDS[t], 0, .04))
		for d in [-1, 1]:
			Kit.paper(e, Kit.rrect(1.36, 2.3, .2), "ff6a13", Vector3(MIDS[t] + d * .74, 1.75, .08))
			for i in 4: Kit.paper(e, Kit.rrect(1.0, .16, .05), "c4440f", Vector3(MIDS[t] + d * .74, 1.1 + i * .42, .1))
	Kit.bake(g)

const WOOD := [[0, 0], [.5, 0], [.62, .3], [.62, .7], [.5, 1.0], [0, 1.0]]

## What stands in one pair's way. Each pair knocks over its own.
func _things(t: int) -> void:
	var q: Dictionary = P[t]
	for c in blocks:
		var g := Kit.grp(W)
		g.position = _cell(t, c / 3, c % 3)
		match blocks[c]:
			0:
				Kit.add(g, Kit.lathe(WOOD, 26), "wood", Vector3.ZERO, 1.25, {line = .003})
				for y in [.22, .7]: Kit.add(g, Kit.lathe([[.6, y - .05], [.645, y], [.645, y + .08], [.6, y + .13]], 26), Kit.flat("ffb81c"), Vector3.ZERO, 1.25, {line = .002})
			1:
				# a striped barrier
				for x in [-.7, .7]: Kit.add(g, Kit.extrude(Kit.poly([[-.1, 0], [.1, 0], [.06, 1.0], [-.06, 1.0]]), .3), Kit.flat("2a1024"), Vector3(x, 0, -.05), 1.0, {line = .002})
				Kit.add(g, Kit.extrude(Kit.rrect(2.0, .62, .1), .16), Kit.flat("fff0d0"), Vector3(0, .85, .1), 1.0, {line = .003})
				for i in 4: Kit.paper(g, Kit.poly([[-.22, -.3], [.06, -.3], [.26, .3], [-.02, .3]]), "f03a22", Vector3(-.72 + i * .48, .85, .19))
			2:
				# two traffic cones
				for x in [-.5, .5]:
					Kit.add(g, Kit.lathe([[0, 0], [.46, 0], [.46, .1], [.3, .1], [.08, 1.1], [0, 1.1]], 22), Kit.flat("ff6a13"), Vector3(x, 0, 0), 1.0, {line = .003})
					Kit.add(g, Kit.lathe([[.245, .4], [.185, .7]], 22), Kit.flat("fff0d0"), Vector3(x, 0, 0), 1.03, {line = 0.0})
		Kit.bake(g)
		q.things[c] = g
	for row in rollers:
		var g := Kit.grp(W)
		g.position = _cell(t, row, _zig(row, 0)) + Vector3(0, .62, 0)
		var b := Kit.grp(g)
		b.name = "keg"
		Kit.add(b, Kit.lathe([[0, -.75], [.5, -.75], [.6, -.6], [.6, .6], [.5, .75], [0, .75]], 26), "mustard", Vector3.ZERO, 1.0, {line = .003, rx = PI / 2})
		Kit.paper(b, Kit.ell(.4, .4, 24), "8f1030", Vector3(0, 0, .77))
		Kit.paper(b, Kit.star(5, .28, .12), "fff0d0", Vector3(0, 0, .79))
		Kit.bake(b)
		# which way it rolls next
		var a := Kit.add(W, Kit.extrude(Kit.poly([[-.3, .42], [.02, .42], [.42, 0], [.02, -.42], [-.3, -.42], [.1, 0]]), 0), Kit.flat("ffd84a"), Vector3.ZERO, 1.0, {line = 0.0, rx = -PI / 2})
		q.things["r%d" % row] = {g = g, b = b, a = a, row = row, gone = false}
	for c in trays:
		var g := Kit.grp(W)
		g.position = _cell(t, c / 3, c % 3)
		Kit.add(g, Kit.lathe([[0, .04], [.86, .04], [.96, .16], [.88, .16], [.8, .09], [0, .09]], 34), "mustard", Vector3.ZERO, 1.0, {line = .003})
		for i in 2: Kit.add(g, Kit.extrude(Kit.poly([[-.42, -.2], [0, .2], [.42, -.2], [.42, .04], [0, .44], [-.42, .04]]), 0), Kit.flat("8f1030"), Vector3(0, .11, .28 - i * .42), 1.0, {line = 0.0, rx = -PI / 2})
		Kit.bake(g)
		q.things["t%d" % c] = g

## The scarf that holds two ankles together.
func _scarf(t: int) -> void:
	var g := Kit.grp(W)
	# a cream band round both ankles, a small knot, and two tails hanging down
	Kit.add(g, Kit.extrude(Kit.rrect(.96, .13, .06), .2), Kit.flat("fff0d0"), Vector3.ZERO, 1.0, {line = .0024})
	for d in [-1, 1]: Kit.add(g, Kit.extrude(Kit.poly([[0, 0], [d * .1, .02], [d * .2, -.2], [d * .06, -.17]]), .06), Kit.flat("fff0d0"), Vector3(0, 0, .16), 1.0, {line = .002})
	Kit.add(g, Kit.ball(), Kit.flat("ffb81c"), Vector3(0, .01, .18), .075, {line = .002})
	Kit.bake(g)
	P[t].tie = g

# ---------- stepping ----------
func _press(s: Dictionary) -> void:
	var q := pair_of(s)
	var off: float = N.clock() - q.T
	if off < -OPEN or off > FINE + .06 or s.tap[0] == q.n: return
	s.tap = [q.n, off]
	s.g.pop(5 if absf(off) <= FINE else -5)
	if s.p.human: G.sfx("step" if absf(off) <= FINE else "rim", 1.25 if absf(off) <= SPOT_ON else 1.0)
	N.req("press", [s.p.slot, q.n, snappedf(off, .001), s.mark])

## Both have pressed, or time is up. Only the host decides.
func _settle(t: int) -> void:
	var q: Dictionary = P[t]
	var a: Array = q.taps.get(q.m[0].p.slot, [9.0, 0])
	var b: Array = q.taps.get(q.m[1].p.slot, [9.0, 0])
	var ok := [absf(a[0]) <= FINE, absf(b[0]) <= FINE]
	var how := STEP_
	var row: int = q.row
	var lane: int = q.lane
	var p: float = q.p
	var why := -1        # the seat that missed, or -2 for pulling two ways
	var more := 0.0
	if not ok[0] and not ok[1]:
		how = REST
		p = minf(SLOW, p + .08)
		if q.taps: why = -3
	elif not ok[0] or not ok[1]:
		how = TANGLE
		why = q.m[0 if not ok[0] else 1].p.slot
	elif a[1] * b[1] < 0:
		how = TANGLE
		why = -2
	else:
		if maxf(absf(a[0]), absf(b[0])) <= SPOT_ON: how = CLEAN
		p = maxf(FAST, p - (.04 if how == CLEAN else .025) * tu("ramp"))
		row += 1
		lane = clampi(lane + clampi(a[1] + b[1], -1, 1), 0, 2)
		if _blocked(t, row, lane, q.n + 1):
			how = CRASH
			p = minf(SLOW, p + .16)
			more = tu("crash")
		elif trays.has(row * 3 + lane) and is_instance_valid(q.things.get("t%d" % (row * 3 + lane))):
			how = SLIDE
			row += 3
			more = .5
		if row in [LEG, LEG * 2]: more += tu("stop")
	if how == TANGLE:
		p = minf(SLOW, p + .08)
		more = tu("trip")
	N.tell("step", [t, q.n, how, row, lane, maxf(q.T + p + more, N.clock() + .3), p, why])

func _blocked(t: int, row: int, lane: int, n: int) -> bool:
	if rollers.has(row): return not P[t].things["r%d" % row].gone and _zig(row, n) == lane
	return is_instance_valid(P[t].things.get(row * 3 + lane))

func allow(n: String, a: Array) -> bool:
	if n == "press": return live and P[side_of(S[a[0]])].n == a[1] and not P[side_of(S[a[0]])].taps.has(a[0])
	return super(n, a)

func on_ev(n: String, a: Array) -> void:
	super(n, a)
	match n:
		"press":
			var s: Dictionary = S[a[0]]
			var q := pair_of(s)
			if q.n != a[1]: return
			q.taps[a[0]] = [a[2], a[3]]
			if s.tap[0] != a[1]:
				s.tap = [a[1], a[2]]
				s.g.pop(5 if absf(a[2]) <= FINE else -5)
			if absf(a[2]) <= FINE:
				s.score += 1
				if absf(a[2]) <= SPOT_ON: s.clean += 1
				s.card = "%d spot on" % s.clean
			if N.boss and live and q.taps.size() == 2: _settle(side_of(s))
		"step": _walked(a)
		"end":
			if winner >= 0: return
			winner = a[0]
			live = false

func _walked(a: Array) -> void:
	var t: int = a[0]
	var q: Dictionary = P[t]
	var ours := _ours(t)
	var how: int = a[2]
	var now_ := N.clock()
	q.was = _where(q)
	q.to = _cell(t, a[3], a[4])
	q.t0 = now_
	q.dur = {SLIDE: .62, CRASH: .34, TANGLE: .4}.get(how, .25)
	q.how = how
	q.row = a[3]
	q.lane = a[4]
	q.n = a[1] + 1
	q.T = a[5]
	q.p = a[6]
	q.due.append(a[5])
	q.taps = {}
	q.run = q.run + 1 if how in [STEP_, CLEAN, SLIDE] else 0
	_count()
	var here: Vector3 = q.to
	match how:
		STEP_, CLEAN:
			if ours:
				G.sfx("hop", .85 + .03 * mini(q.run, 12))
				if how == CLEAN: Fx.ring(W, here + Vector3(0, .07, .2), "ffd84a", 1.5, .35)
				if q.run in [8, 16, 24]:
					pop(["In step!", "What a pair!", "Unstoppable!"][q.run / 8 - 1], here.x, here.z, Color("ffd84a"), .4)
					G.sfx("ding", 1.0 + q.run * .02)
		REST: if ours and a[7] == -3: _tell_why("Both off the beat")
		TANGLE:
			for s in q.m: s.g.pop(-7)
			if ours:
				G.sfx("lose", 1.3)
				kick(.1)
				_tell_why("You pulled two ways" if a[7] == -2 else "You missed the beat" if a[7] == me.p.slot and not G.duo else "%s missed the beat" % S[a[7]].p.name)
		CRASH:
			_knock(q, a[3], a[4])
			q.down = now_ + 1.25
			for s in q.m:
				s.falls += 1
				s.g.pop(-9)
			G.sfx("hit", 1.0 if ours else .8)
			if ours:
				kick(.35)
				_tell_why("Lean round it, together")
			pop("Timber!", here.x, here.z, Color("ff8d74"), .3)
		SLIDE:
			var tr: Node3D = q.things["t%d" % ((a[3] - 3) * 3 + a[4])]
			q.things.erase("t%d" % ((a[3] - 3) * 3 + a[4]))
			_surf(q, tr)
			G.sfx("whoosh", 1.1 if ours else .8)
			if ours: pop("Wheee!", here.x, here.z + DEEP * 2, Color("ffd84a"), .6)
	if a[3] in [LEG, LEG * 2] and how in [STEP_, CLEAN, SLIDE, CRASH]: _drink(t, a[3] / LEG)
	# the kegs on this road all roll one lane
	for row in rollers:
		var k: Dictionary = q.things["r%d" % row]
		if k.gone: continue
		var to: Vector3 = _cell(t, row, _zig(row, q.n))
		var tw := create_tween().set_parallel()
		tw.tween_property(k.g, "position:x", to.x, .24)
		tw.tween_property(k.b, "rotation:z", k.b.rotation.z - (to.x - k.g.position.x) / .6, .24)
	if N.boss and live and q.row >= GOAL: N.tell("end", [t])

func _tell_why(s: String) -> void:
	note = s
	note_t = 1.5

func _surf(q: Dictionary, tr: Node3D) -> void:
	while is_instance_valid(tr) and q.how == SLIDE and N.clock() < q.t0 + q.dur:
		tr.position = _where(q)
		await get_tree().process_frame
	if is_instance_valid(tr):
		Fx.burst(W, tr.position + Vector3(0, .3, 0), ["ffd84a", "fff0d0"], 8, 4.0, .1, .05)
		tr.queue_free()

## Over it goes, and it stays down, so nobody trips on the same thing twice.
func _knock(q: Dictionary, row: int, lane: int) -> void:
	var g: Node3D
	if rollers.has(row):
		var k: Dictionary = q.things["r%d" % row]
		k.gone = true
		k.a.visible = false
		g = k.g
	else:
		g = q.things[row * 3 + lane]
		q.things.erase(row * 3 + lane)
	Fx.burst(W, g.position + Vector3(0, .6, 0), ["ffb81c", "fff0d0", "c4602a"], 12, 5.0, .12, .05)
	var tw := g.create_tween().set_parallel()
	tw.tween_property(g, "position", g.position + Vector3([-1, 1][row % 2] * 2.0, 2.6, -3.4), .5)
	tw.tween_property(g, "rotation", Vector3(-3, 1, 4), .5)
	tw.tween_property(g, "scale", Vector3.ONE * .05, .16).set_delay(.36)
	tw.chain().tween_callback(g.queue_free)

## One each at every bar. The road gets no straighter.
func _drink(t: int, bar: int) -> void:
	var q: Dictionary = P[t]
	var ours := _ours(t)
	var run_ := W
	await wait(.45 + (1.2 if q.how == CRASH else 0.0))
	if not live or W != run_: return
	if ours: _tell_why("One for the road")
	for i in 2:
		var s: Dictionary = q.m[i]
		var m := Kit.grp(W)
		m.position = spot(s) + Vector3(.5, 1.25, .5)
		Kit.add(m, Kit.lathe([[0, 0], [.42, 0], [.46, .9], [0, .9]], 24), "mustard", Vector3.ZERO, 1.0, {line = .003})
		Kit.add(m, Kit.lathe([[0, .86], [.5, .86], [.54, 1.02], [.4, 1.16], [0, 1.2]], 20), Kit.flat("fff0d0"), Vector3.ZERO, 1.0, {line = .003})
		Kit.add(m, Kit.extrude(Kit.arc(.3, .1, -PI / 2, PI / 2), .14), "cream", Vector3(.46, .46, 0), 1.0, {line = .003})
		Kit.bake(m)
		m.scale = Vector3.ONE * .01
		var tw := m.create_tween()
		tw.tween_property(m, "scale", Vector3.ONE * .72, .16).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
		tw.tween_property(m, "rotation:z", 1.4, .22)
		tw.tween_interval(.6)
		tw.tween_property(m, "scale", Vector3.ONE * .01, .12)
		tw.tween_callback(m.queue_free)
		s.g.pouring = true
	if ours: G.sfx("gulp")
	await wait(1.0)
	for s in q.m:
		s.g.pouring = false
		s.g.pop(9)
	if W != run_: return
	if ours:
		create_tween().tween_property(self, "tipsy", [0.0, .6, 1.25][bar], .8)
		G.sfx("ding", .9)
	pop("Hic!", q.to.x, q.to.z, Color("ffc53d"))

# ---------- every frame ----------
## Where a pair is, part way through a step.
func _where(q: Dictionary) -> Vector3:
	var u := clampf((N.clock() - q.t0) / q.dur, 0, 1)
	var v: Vector3 = q.was.lerp(q.to, 1 - (1 - u) * (1 - u) if q.how != SLIDE else smoothstep(0, 1, u))
	v.y = sin(u * PI) * {STEP_: .34, CLEAN: .46, CRASH: .7, TANGLE: .1}.get(q.how, 0.0) + (.1 if q.how == SLIDE and u < 1 else 0.0)
	return v

func spot(s: Dictionary) -> Vector3:
	if P.size() < 2 or not s.has("sway"): return super(s)
	var q := pair_of(s)
	return _where(q) + Vector3((q.m.find(s) * 2 - 1) * APART, .02, 0)

func _process(dt: float) -> void:
	super(dt)
	if not W or P.size() < 2 or not me.has("sway"): return
	note_t -= dt
	var now_ := N.clock()
	if live:
		clock += dt
		_mine()
		for t in 2:
			var q: Dictionary = P[t]
			for s in q.m: if N.drives(s.p) and (not s.p.human or G.auto): _bot(s, q)
			# someone never pressed. Give a far away friend's press time to arrive
			if N.boss and live and now_ > q.T + FINE + (.2 if N.wired else .03): _settle(t)
		if N.boss and live and clock > TIME: N.tell("end", [0 if P[0].row >= P[1].row else 1])
		var lead: int = pair_of(me).row - P[1 - side_of(me)].row
		Dress.say(top, "Neck and neck" if lead == 0 else "%s, %d ahead" % [tabs[side_of(me) if lead > 0 else 1 - side_of(me)], absi(lead)] if _ours(0) and _ours(1) else "%d step%s %s" % [absi(lead), "" if absi(lead) == 1 else "s", "ahead" if lead > 0 else "behind"])
		drain(TIME - clock, TIME)
	for t in 2: _pair(t, P[t], now_, dt)
	# the camera walks with your own pair. With somebody in each, it keeps both in the picture
	var zs := [0, 1].filter(_ours).map(func(t): return _where(P[t]).z)
	along = lerpf(along, (zs.max() + zs.min()) / 2, 1 - exp(-dt * 7))
	apart_ = lerpf(apart_, 2.6 + (zs.max() - zs.min()) * 1.25 if zs.size() > 1 else 0.0, 1 - exp(-dt * 5))
	var u: float = wk * .9
	var d := tipsy * tu("sway")
	cam.transform = Transform3D(Basis(), Vector3(0, 0, along)) * home_ * Transform3D(Basis(), Vector3(0, 0, apart_)) * Transform3D(Basis.from_euler(Vector3(0, sin(u * .61) * .012 * d, sin(u) * .04 * d)), Vector3(sin(u * .7) * .3 * d, 0, 0))

func _pair(t: int, q: Dictionary, now_: float, dt: float) -> void:
	while q.due and now_ >= q.due[0]:
		q.due.pop_front()
	var u := clampf((now_ - q.t0) / q.dur, 0, 1)
	var moving: bool = u < 1 and q.how in [STEP_, CLEAN]
	var fell: bool = now_ < q.down
	var at_ := _where(q)
	for i in 2:
		var s: Dictionary = q.m[i]
		var g: Garnish = s.g
		s.sway = lerpf(s.sway, -s.mark * .2 if live else 0.0, minf(1, dt * 16))
		# they rock from the tied leg to the free ones
		var rock := sin(u * PI) * (.13 if q.n % 2 else -.13) if moving else 0.0
		if q.how == TANGLE and u < 1: rock = sin(u * PI * 3) * .24 * (i * 2 - 1)
		g.rotation.z = s.sway + rock
		g.rotation.x = lerpf(g.rotation.x, -1.2 if fell else 0.0, minf(1, dt * (14 if fell else 11)))
		g.walk = moving
		g.air = q.how == SLIDE and u < 1
		g.dizzy = fell
		s.shadow.position = Vector3(at_.x + (i * 2 - 1) * APART, .06, at_.z)
		s.shadow.scale = Vector3(.56, 1, .34) * (1 - at_.y * .4)
	if is_instance_valid(q.tie):
		q.tie.position = at_ + Vector3(0, .2, .1)
		q.tie.rotation.x = q.m[0].g.rotation.x
	for row in rollers:
		var k: Dictionary = q.things["r%d" % row]
		if k.gone: continue
		var next_ := _zig(row, q.n + 1) - _zig(row, q.n)
		k.a.position = Vector3(k.g.position.x + next_ * 1.25, .07, k.g.position.z)
		k.a.rotation = Vector3(-PI / 2, 0, 0 if next_ > 0 else PI)
		k.a.visible = not (now_ - q.t0 < .24)

func _mine() -> void:
	if G.auto: return
	for s in locals():
		var x := lean(s, "left", "right")
		s.mark = 0 if absf(x) < .4 else int(signf(x))
		if tapped(s): _press(s)

# ---------- picture ----------
func extra() -> void:
	if P.size() < 2 or phase not in ["count", "play"] or not me.has("sway"): return
	for t in 2: if _ours(t): _beat(P[t])
	if note_t > 0: tip(note)
	elif pair_of(me).row < 3 and live: tip("Both step as the ring closes" if pair_of(me).row < 1 else "Hold left or right to lean as you step")

func _beat(q: Dictionary) -> void:
	# the beat: a ring that closes on the scarf. Each partner fills their own half
	var c := at(_where(q) * Vector3(1, 0, 1) + Vector3(0, .1, 1.05))
	var r := absf(at(q.to + Vector3(.62, 0, 1.05)).x - at(q.to + Vector3(0, 0, 1.05)).x)
	if live and N.clock() > q.down - .5:
		var left: float = q.T - N.clock()
		ui.draw_circle(c, r + 4, Color(UI.INK, .55))
		for i in 2:
			var s: Dictionary = q.m[i]
			var from := PI / 2 if i == 0 else -PI / 2
			if s.tap[0] == q.n:
				var fine_: bool = absf(s.tap[1]) <= FINE
				var fan := PackedVector2Array([c])
				for j in 17: fan.append(c + Vector2.from_angle(from + PI * j / 16) * (r - 3))
				ui.draw_colored_polygon(fan, G.colour(s.p) if fine_ else Color("7a1626"))
		ui.draw_line(c - Vector2(0, r), c + Vector2(0, r), UI.INK, 4)
		ui.draw_arc(c, r, 0, TAU, 40, UI.INK, 10, true)
		ui.draw_arc(c, r, 0, TAU, 40, UI.CREAM, 5, true)
		var k := clampf(left / .82, 0, 1)
		if left < .82:
			ui.draw_arc(c, r * (1 + 2.3 * k), 0, TAU, 48, UI.INK, 10, true)
			ui.draw_arc(c, r * (1 + 2.3 * k), 0, TAU, 48, Color("ffd84a"), 5, true)
	# which way each of you is leaning
	var fight: bool = q.m[0].mark * q.m[1].mark < 0
	for s in q.m:
		if s.mark == 0: continue
		var h := at(spot(s) + Vector3(0, 2.75, 0)) + Vector2(s.mark * (4 + 4 * sin(wk * 12)), 0)
		var sh := [[-26, -9], [2, -9], [2, -23], [30, 0], [2, 23], [2, 9], [-26, 9]]
		var a := PackedVector2Array()
		for v in sh: a.append(h + Vector2(v[0] * s.mark, v[1]))
		ui.draw_colored_polygon(a, Color("f03a22") if fight and fmod(wk, .2) < .1 else G.colour(s.p))
		a.append(a[0])
		ui.draw_polyline(a, UI.INK, 5, true)

# ---------- bots ----------
## Look a few steps ahead and say which way to lean: -1, 0 or 1.
func _plan(t: int) -> int:
	var q: Dictionary = P[t]
	var best := -99.0
	var pick := 0
	for d in [0, -1, 1]:
		if q.lane + d < 0 or q.lane + d > 2: continue
		var v := _look(t, q.row + 1, q.lane + d, q.n + 1, 4) - absf(d) * .1
		if v > best:
			best = v
			pick = d
	return pick

func _look(t: int, row: int, lane: int, n: int, deep_: int) -> float:
	if row >= GOAL: return 0
	if _blocked(t, row, lane, n): return -4.0
	if trays.has(row * 3 + lane) and P[t].things.has("t%d" % (row * 3 + lane)): return 2.0
	if deep_ == 0: return 0
	var best := -99.0
	for d in [0, -1, 1]:
		if lane + d < 0 or lane + d > 2: continue
		best = maxf(best, _look(t, row + 1, lane + d, n + 1, deep_ - 1) - absf(d) * .1)
	return best

func _bot(s: Dictionary, q: Dictionary) -> void:
	var friend := mate(s)
	var human: bool = friend.p.owner > 0 and not G.auto
	var now_ := N.clock()
	if s.planned != q.n:
		s.planned = q.n
		# a steady partner for a person. Two bots together are only as good as the setting
		s.when = q.T + (randf_range(-.03, .05) if human else randfn(0, [.115, .092, .072][G.opt.bots]))
		s.want = 9
		s.mark = 0
	if now_ < q.T - q.p * .75: return
	if s.want == 9:
		s.want = _plan(side_of(s))
		if not human and randf() < [.07, .045, .02][G.opt.bots]: s.want = randi_range(-1, 1)
	if s.tap[0] == q.n: return
	# you lead, they follow. If you do not say, they do
	s.mark = friend.mark if human and friend.mark else s.want
	if now_ >= s.when: _press(s)
