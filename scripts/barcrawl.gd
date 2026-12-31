extends Plat
## Bar Crawl. Before each race everyone adds one trap, so the course gets worse and worse.
## The whole course fits on one screen: out along the bars, up, and back to the door.
const PLACES := [5, 3, 2, 1]
var PLACE: Array:
	get: return PLACES if S.size() < 5 else [9, 7, 5, 4, 3, 2, 1, 0]
var RACES: int:
	get: return int(tu("rounds"))
const TURN := 6
const PEEL := .5         ## the peel lies past the middle, so there is room to land before it
const HALFWAY := 3
const FLAGS := [3, 6, 9]  ## fall in after one of these and you come back here
const PATH := [[-12.4, 0, 2.0], [-7.9, .9, 1.15], [-4.1, -.1, 1.15], [-.2, 1.1, 1.2], [3.7, .1, 1.15], [7.2, .5, 1.15], [11.9, 2.5, 1.7],
	[8.3, 4.7, 1.15], [4.0, 6.4, 1.15], [.2, 5.7, 1.2], [-3.7, 6.7, 1.15], [-7.6, 5.9, 1.15], [-12.0, 6.7, 2.0]]
const TRAPS := {
	peel = {name = "Banana peel", about = "Step on it and you flip over backwards"},
	tap = {name = "Beer tap", about = "Pours on and off over a ledge"},
	popper = {name = "Fizz gun", about = "Fires corks back down the course"},
	lime = {name = "Loose lime", about = "Rolls up and down a ledge"},
	lamp = {name = "Swinging lamp", about = "Sweeps across the next jump"},
	ice = {name = "Ice block", about = "No grip at all. Good luck stopping"},
	bumper = {name = "Bottle cap bumper", about = "Bounces you back the way you came"},
	coaster = {name = "Bad coaster", about = "The ledge drops soon after you land"},
}
signal chosen(i: int)
var race := 0
var traps := []         ## {kind, at, by, node, t}
var home := []
var fooled := {}        ## each player's traps score once per rival per race
var clock := 0.0
var first := 0.0
var sea: Node3D
var btns := []
var about := []
var spot := -1
var side := 1.0
var note := ""

func _ready() -> void:
	edge = 14.4
	touch = false
	scene(32, 18)
	for s in S: s.merge({caught = 0, best = 0, start = 0}, true)
	_begin()

func _play() -> void:
	race = 0
	for s in S:
		s.merge({score = 0, caught = 0, card = "0 trapped"}, true)
		s.g.mood = "idle"
	await deal()
	_build()
	# everybody on the first ledge from the first moment, not dropped in the middle to wait
	_line_up()
	built()
	zero = await N.meet("built")
	for k in RACES:
		race = k
		stands(k + 1, RACES, "Race")
		if k == 0:
			Dress.say(top, title())
			await wait(1.8)
		phase = "build"
		_line_up()
		await _traps()
		var keep := zero
		if k == 0:
			await countdown("Race to the door")
			zero = keep
		else:
			Dress.say(top, "Race to the door")
			phase = "count"
			await N.meet("race")
			for w in ["Ready", "Go!"]:
				words = w
				wk = 0
				G.sfx("tick" if w == "Ready" else "go")
				await wait(.8)
			words = ""
			phase = "play"
		home.clear()
		fooled.clear()
		clock = 0
		first = 0
		live = true
		while live: await get_tree().process_frame
		for s in S: s.late_ = 0
		for i in home.size():
			home[i].score += PLACE[i]
			home[i].late_ = 9 - i
			pop("+%d" % PLACE[i], home[i].x, home[i].y, G.loud(home[i].p))
		Dress.say(top, "%s was first out" % home[0].p.name if home else "Nobody made it")
		phase = "wait"
		await wait(2.2)
		for s in S: s.g.mood = "idle"
	var o := S.duplicate()
	o.sort_custom(func(a, b): return a.score > b.score if a.score != b.score else a.caught > b.caught)
	finish(o)

func _build() -> void:
	level()
	traps.clear()
	now = 0
	eye = Vector2(0, 3.7)
	side = 1.0   # always toward the right, so the key hints never sit on the door
	if not has_node("sky"):
		var sky := Kit.grp(self)
		sky.name = "sky"
		Sets.strip(sky, Vector3(0, 4.4, 40))
	for i in PATH.size():
		var q: Array = PATH[i]
		var mid: bool = i not in [0, TURN - 1, TURN, TURN + 1, PATH.size() - 1]
		var x: float = q[0] * side + (randf_range(-.3, .3) if mid else 0.0)
		var y: float = q[1] + (randf_range(-.35, .35) if mid else 0.0)
		ledge(x, y, q[2], "bar" if i <= TURN else "wood", {h = 8.0, solid = true} if i <= TURN else {h = .45, solid = true})
	var e: Dictionary = plats[-1]
	var d := Kit.grp(W, e.x - side * .5, e.y, -.9)
	Props.cut(d, Kit.poly([[-1.05, 0], [1.05, 0], [1.0, 2.7], [-1.0, 2.75]]), "deep", Vector3.ZERO, .2, {inset = .06})
	Props.cut(d, Kit.poly([[-.75, 0], [.76, 0], [.74, 2.4], [-.72, 2.44]]), "tomato", Vector3(0, 0, .12), .12, {inset = .05})
	Kit.paper(d, Kit.ell(.36, .36, 24), "fff0d0", Vector3(0, 1.75, .2))
	Kit.paper(d, Kit.ell(.09, .09, 12), "mustard", Vector3(.5, 1.1, .2))
	var sg := Props.cut(d, Kit.poly([[-.95, -.3], [.8, -.34], [1.2, .02], [.8, .36], [-.9, .32]]), "deep", Vector3(0, 3.2, .1), .2, {inset = .04})
	Letters.write(sg, "Exit", "tall", 1.2, .42, "ffb52e", Vector3(-.08, 0, .125))
	# flags where you come back to if you fall
	for k in [3, 9]:
		var m: Dictionary = plats[k]
		var fl := Kit.grp(W, m.x - side * .8 * (1 if k < TURN else -1), m.y, -.6)
		Kit.stick(fl, Vector2.ZERO, Vector2(0, 2.0), .06, .06, "72232c")
		Props.cut(fl, Kit.poly([[0, 0], [1.1, -.36], [0, -.75]]), "mustard", Vector3(.04, 1.95, .08), .12, {inset = .04})
	# a sign at the far end: this way up
	var u: Dictionary = plats[TURN]
	var a := Kit.grp(W, u.x + side * .9, u.y, -.6)
	Kit.stick(a, Vector2(0, 0), Vector2(0, 1.6), .07, .07, "72232c")
	Props.cut(a, Kit.poly([[-.28, 0], [.28, 0], [.26, .7], [.6, .66], [0, 1.35], [-.6, .7], [-.26, .7]]), "mustard", Vector3(0, 1.3, .1), .16, {rz = side * .5, inset = .04})
	sea = wave("cherry")

func _line_up() -> void:
	for i in S.size():
		put(S[i], plats[0].x + across(i, .95, 3.3), plats[0].y)
		S[i].merge({done = false, out = 0.0, start = 0, stun = 0.0, wise = false}, true)
		S[i].face = side

# ---------- setting traps ----------
func _free() -> Array: return range(1, PATH.size() - 1).filter(func(i): return i not in FLAGS and traps.all(func(t): return t.at != i))

func _traps() -> void:
	var o := S.duplicate()
	o.sort_custom(func(a, b): return a.score < b.score)
	# after the first race only the two at the back add another
	if race: o = o.slice(0, 2)
	# with a crowd there is only room for a few, and those who have not had one go first
	if S.size() > 4:
		o.sort_custom(func(a, b): return a.get("laid", 0) < b.get("laid", 0) if a.get("laid", 0) != b.get("laid", 0) else a.score < b.score if a.score != b.score else a.p.slot < b.p.slot)
		o = o.slice(0, 4 if race == 0 else 2)
		for s in o: s.laid = s.get("laid", 0) + 1
	for s in o:
		var free := _free()
		# room to breathe between one trap and the next
		var roomy := free.filter(func(i): return traps.all(func(t): return absi(t.at - i) > 1))
		if roomy.size() > 1: free = roomy
		if free.is_empty(): return
		var any := func():
			await wait(.4)
			return [TRAPS.keys().pick_random(), free.pick_random(), randf() * 2]
		var mine := func():
			if G.auto: return await any.call()
			var bag := TRAPS.keys()
			bag.shuffle()
			Dress.say(top, "%s: pick a trap" % s.p.name if G.duo else "Pick a trap")
			bag = bag.slice(0, 3)
			about = bag.map(func(k): return TRAPS[k].about)
			var kind: String = bag[await _ask(bag.map(func(k): return TRAPS[k].name))]
			Dress.say(top, "%s: pick a spot" % s.p.name if G.duo else "Pick a spot")
			return [kind, await _place(kind, free, s), randf() * 2]
		Dress.say(top, "%s sets a trap" % s.p.name)
		var d: Array = await N.decide(s.p, "trap", mine, any)
		_set_trap(d[0], d[1], s, d[2])
		s.g.pop(6)
		G.sfx("pick", .8)
		await wait(.55)

func _ask(names: Array) -> int:
	var w := 290.0
	var x := ui.size.x / 2 - (names.size() * (w + 16) - 16) / 2
	for k in names.size(): btns.append(Btn.make(ui, names[k], Vector2(x + k * (w + 16), ui.size.y - 190), Vector2(w, 72), func(): chosen.emit(k), k, 32))
	for k in btns.size():
		btns[k].focus_neighbor_right = btns[k].get_path_to(btns[(k + 1) % btns.size()])
		btns[k].focus_neighbor_left = btns[k].get_path_to(btns[k - 1])
	btns[0].grab_focus()
	# nobody is kept waiting for long
	var late := get_tree().create_timer(tu("place"), false)
	late.timeout.connect(func(): if btns: chosen.emit(0))
	var r: int = await chosen
	for b in btns: b.queue_free()
	btns.clear()
	await get_tree().process_frame
	return r

func _place(kind: String, free: Array, s: Dictionary) -> int:
	var k := free.size() / 2
	var u := 0.0
	note = "Left and right to move, %s to place the %s" % [G.cap_word(s.p, ["Space", "A", ""]), TRAPS[kind].name.to_lower()]
	var ghost := Kit.grp(W)
	var done := false
	var last := -1
	# order spots left to right so the arrows do what they look like they do
	free.sort_custom(func(a, b): return plats[a].x < plats[b].x if absf(plats[a].x - plats[b].x) > 1.5 else a < b)
	while not done and u < tu("place"):
		await get_tree().process_frame
		u += get_process_delta_time()
		if pressed(s, "right"): k = (k + 1) % free.size()
		if pressed(s, "left"): k = posmod(k - 1, free.size())
		if u > .25 and (pressed(s, "jump") or G.hit(s.p)): done = true
		if k != last:
			last = k
			G.sfx("blip")
			for c in ghost.get_children(): c.queue_free()
			_draw_trap(ghost, kind, free[k], s)
		spot = free[k]
	ghost.queue_free()
	spot = -1
	note = ""
	return free[k]

func _set_trap(kind: String, i: int, s: Dictionary, off := randf() * 2) -> void:
	var n := Kit.grp(W)
	var t := {kind = kind, at = i, by = s, node = n, t = off, off = off, n = int((off + now * tu("traps")) / 3.2), i = traps.size(), parts = _draw_trap(n, kind, i, s), hold = 0.0}
	traps.append(t)
	if kind in ["coaster", "ice"]:
		var p: Dictionary = plats[i]
		p.kind = kind
		p.h = .2 if kind == "coaster" else .95
		for c in p.node.get_children(): c.queue_free()
		p.node = Kit.grp(W, p.x, p.y, 0)
		_skin(p)

## Direction of travel at a ledge
func _way(i: int) -> float: return signf(plats[i + 1].x - plats[i].x)

func _draw_trap(n: Node3D, kind: String, i: int, s: Dictionary) -> Dictionary:
	var p: Dictionary = plats[i]
	var o := {}
	var c := G.colour(s.p)
	var way := _way(i)
	match kind:
		"peel":
			var g := Kit.grp(n, p.x + way * PEEL, p.y, .5)
			o.peel = g
			for a in [-.35, .5, 1.57, 2.6, 3.5]: Props.cut(g, Kit.bez(0, -.05, [[.2, .1, .4, .08, .56, -.08], [.34, .18, .14, .18, 0, .1]]), "zest", Vector3(0, .1, a * .03), .1, {rz = a, inset = .02})
		"tap":
			var y: float = p.y + 2.45
			var g := Kit.grp(n, p.x, y, .2)
			Kit.stick(g, Vector2(0, .5), Vector2(0, 1.6), .06, .06, "brass", -.1)
			Props.cut(g, Kit.poly([[-.5, .2], [.5, .16], [.46, .62], [-.46, .64]]), "mustard", Vector3.ZERO, .5, {inset = .04})
			Props.cut(g, Kit.poly([[-.16, -.2], [.16, -.2], [.22, .24], [-.22, .24]]), "cream", Vector3.ZERO, .4, {inset = .03})
			o.beer = Kit.add(n, Kit.cyl(.2, .24, 2.3, 12), Kit.flat("ffd76a"), Vector3(p.x, p.y + 1.15, .3), 1.0, {line = .0026})
			o.foam = Kit.add(n, Kit.ball(), Kit.flat("fff6da"), Vector3(p.x, p.y + .05, .4), Vector3(.6, .2, .4), {line = .0026})
		"popper":
			var g := Kit.grp(n, p.x + way * (p.w - .5), p.y + .5, .1)
			o.gun = g
			Props.bottle(g, Vector3(way * .75, -.05, 0), Props.FIZZ, .42).rotation.z = way * 1.45
			Props.cut(g, Kit.poly([[-.4, -.5], [.4, -.5], [.2, .0], [-.2, .0]]), "wood", Vector3(way * .3, 0, -.1), .4, {inset = .03})
		"lime":
			o.ball = Kit.grp(n, p.x, p.y + .42, .4)
			Kit.add(o.ball, Kit.ball(), "leaf", Vector3.ZERO, .42, {line = .003})
			for a in 3: Kit.add(o.ball, Kit.ring(.425, .02), "olive", Vector3.ZERO, 1.0, {rz = a * PI / 3, line = 0.0})
		"lamp":
			var q: Dictionary = plats[i + 1]
			o.arm = Kit.grp(n, (p.x + q.x) / 2, maxf(p.y, q.y) + 4.5, .3)
			Kit.stick(o.arm, Vector2.ZERO, Vector2(0, -2.6), .04, .04, Kit.INK)
			Props.cut(o.arm, Kit.bez(-.62, -3.0, [[.64, -3.04], [.5, -2.6, .2, -2.45, 0, -2.4], [-.2, -2.45, -.5, -2.6, -.62, -3.0]]), "tomato", Vector3.ZERO, .7, {inset = .05})
			Kit.add(o.arm, Kit.ball(), Kit.flat("fff3b0"), Vector3(0, -3.06, 0), .24)
		"bumper":
			var g := Kit.grp(n, p.x + way * .15, p.y + .55, .3)
			o.cap = g
			Props.cut(g, Lounge._burst(16, .6, .5), "cherry", Vector3.ZERO, .5, {inset = .05})
			Kit.paper(g, Kit.ell(.36, .36, 24), "fff0d0", Vector3(0, 0, .27))
			Kit.paper(g, Kit.star(5, .26, .12), "f03a22", Vector3(0, 0, .29))
		"ice":
			if n.get_parent() and spot >= 0: Props.cut(n, Kit.poly([[-p.w, .1], [p.w, .1], [p.w, .7], [-p.w, .72]]), "ice", Vector3(p.x, p.y, .6), .3)
		"coaster":
			if n.get_parent() and spot >= 0: Props.cut(n, Kit.poly([[-p.w, .3], [p.w, .3], [p.w, .5], [-p.w, .52]]), "cream", Vector3(p.x, p.y, .6), .3)
	# a flag in its owner's colour
	var f := Kit.grp(n, p.x - way * (p.w - .12), p.y, -.3)
	Kit.stick(f, Vector2(0, 0), Vector2(0, .95), .03, .03)
	Kit.add(f, Kit.extrude(Kit.poly([[0, .55], [-way * .5, .74], [0, .95]]), .05), Kit.flat(c), Vector3.ZERO, 1.0, {line = .002})
	return o

func on_hit(by: Dictionary, s: Dictionary, how: String) -> void:
	s.wise = true
	var key := "%d %d" % [by.p.slot, s.p.slot]
	if how != "trap" or by == s or fooled.has(key): return
	fooled[key] = true
	by.score += 1
	by.caught += 1
	by.card = "%d trapped" % by.caught
	pop("Gotcha!" if by.p.human else "Trapped!", s.x, s.y, G.colour(by.p))

func tick() -> void:
	sea.position = Vector3(sin(now * 1.2) * 1.2, -2.9, 1.6)
	follow(3.7)
	for t in traps:
		var p: Dictionary = plats[t.at]
		t.t = t.off + now * tu("traps")
		t.hold = maxf(0, t.hold - STEP)
		var way := _way(t.at)
		match t.kind:
			"tap":
				var on := fmod(t.t, 2.6) < 1.0
				# a thin dribble warns you half a second before
				var soon := fmod(t.t, 2.6) > 2.1
				t.parts.beer.visible = on or soon
				t.parts.beer.scale = Vector3(1, 1, 1) if on else Vector3(.25, 1, .25)
				t.parts.foam.visible = on
				if on: for s in S: if _ok(s) and absf(s.x - p.x) < .24 + HALF * .7 and s.y > p.y - .3 and s.y < p.y + 2.2: _caught(t, s, -way * 6, 3)
			"peel":
				t.parts.peel.scale.y = .35 if t.hold > 0 else 1.0
				for s in S: if _ok(s) and s.on == p and absf(s.x - p.x - way * PEEL) < .34 and t.hold <= 0:
					_caught(t, s, -way * 2.6, 6)
			"lime":
				var x: float = sin(t.t * 1.45) * (p.w - .35)
				t.parts.ball.position.x = p.x + x
				t.parts.ball.rotation.z = -x / .42
				for s in S: if _ok(s) and absf(s.x - p.x - x) < .4 + HALF * .7 and s.y < p.y + .7 and s.y > p.y - .9: _caught(t, s, signf(s.x - p.x - x) * 7, 5)
			"lamp":
				var a := sin(t.t * 1.6) * .8
				t.parts.arm.rotation.z = a
				var c := Vector2(t.parts.arm.position.x, t.parts.arm.position.y) + Vector2(sin(a), -cos(a)) * 2.9
				for s in S: if _ok(s) and absf(s.x - c.x) < .4 + HALF * .7 and s.y < c.y + .3 and s.y + TALL > c.y - .3: _caught(t, s, signf(cos(t.t * 1.6)) * 6, 2)
			"bumper":
				t.parts.cap.scale = Vector3.ONE * (1 + t.hold * .25)
				t.parts.cap.rotation.z = sin(t.t * 2) * .2
				for s in S:
					if not _ok(s) or t.hold > 0: continue
					var c := Vector2(s.x - t.parts.cap.position.x, s.y + .55 - t.parts.cap.position.y)
					if absf(c.x) < .5 + HALF * .7 and absf(c.y) < .95: _caught(t, s, (signf(c.x) if absf(c.x) > .1 else -way) * 10, 8)
			"popper":
				var puff: float = clampf((fmod(t.t, 3.2) - 2.4) * 1.6, 0, 1)
				t.parts.gun.scale = Vector3.ONE * (1 + puff * .22)
				var n := int(t.t / 3.2)
				if n != t.n:
					t.n = n
					if not live: continue
					throw("cork", p.x + way * (p.w - 1.1), p.y + .62, -way * 6.2, 0, t.by)
					G.sfx("pick", 1.5)
	if not live: return
	clock += STEP
	for s in S:
		if s.done or not N.drives(s.p): continue
		if s.out > 0:
			s.out -= STEP
			if s.out <= 0:
				var c: Dictionary = plats[s.start]
				put(s, c.x + randf_range(-.6, .6), c.y + 1.4)
				s.safe = tu("safe")
			continue
		if s.y < -2.9 and not s.get("wet", false):
			s.wet = true
			dust(s.x, -2.75, 12, "ff8d9a", 5.0)
			G.sfx("splash")
		if s.y < -4.3:
			s.out = tu("back")
			s.wet = false
			s.g.visible = false
			for t in traps: if t.kind == "coaster" and plats[t.at].gone > 0 and absf(plats[t.at].x - s.x) < 1.8: N.req("fell", [t.by.p.slot, s.p.slot])
			continue
		if s.on:
			for k in FLAGS: if s.on.i >= k: s.start = maxi(s.start, k)
			if s.on.i == PATH.size() - 1:
				s.vx = 0.0
				ask("home%d %d" % [race, s.p.slot], "home", [s.p.slot])
	if home: first += STEP
	var left := tu("time") - clock
	if home and tu("wait_") - first < left: drain(tu("wait_") - first, tu("wait_"))
	else: drain(left, tu("time"))
	if left < 10 or home: Dress.say(top, "The door is closing!")
	else: Dress.say(top, "Race to the door")
	if N.boss and (home.size() == S.size() or first > tu("wait_") or left <= 0): N.tell("end", [home.map(func(s): return s.p.slot)])

func _ok(s: Dictionary) -> bool: return live and N.drives(s.p) and s.g.visible and s.out <= 0 and not s.done and s.safe <= 0

func allow(n: String, a: Array) -> bool:
	if n == "home": return live and S[a[0]] not in home
	if n == "fell": return live
	return super(n, a)

func on_ev(n: String, a: Array) -> void:
	super(n, a)
	match n:
		"hurt": if a[6] >= 0 and a[6] < traps.size(): traps[a[6]].hold = .35 if traps[a[6]].kind == "bumper" else 2.5
		"fell": on_hit(S[a[0]], S[a[1]], "trap")
		"home":
			var s: Dictionary = S[a[0]]
			s.done = true
			s.vx = 0.0
			s.g.mood = "happy"
			home.append(s)
			G.sfx("win" if home.size() == 1 else "join")
			kick(.14)
			pop(Verdict.NTH[home.size() - 1], s.x, s.y, Color("ffc53d"))
		"end":
			if not live: return
			home = a[0].map(func(i): return S[i])
			live = false
			for s in S: if not s.done and not s.g.visible: put(s, plats[s.start].x, plats[s.start].y)

func _caught(t: Dictionary, s: Dictionary, vx: float, vy: float) -> void: hurt(t.by, s, vx * .62 * tu("hit"), vy * .8 * tu("hit"), tu("trapt"), "trap", t.i)

func think(s: Dictionary) -> Dictionary:
	var o := {x = 0.0, jump = false, held = true}
	s.lag = maxf(0, s.lag - STEP)
	if s.on:
		if s.T.is_empty() or s.on.i + 1 < plats.size() and s.T != plats[s.on.i + 1]:
			s.T = plats[mini(s.on.i + 1, plats.size() - 1)]
			s.lag = randf_range(0, .45) * (1.5 - skill())
			s.wise = s.wise or randf() < .3 + .4 * skill()
		# never leap at a coaster that has dropped or is about to
		if s.T.i != s.on.i and (s.T.gone > 0 or s.T.t >= 0) and s.on.t < 0: return o
		# look before leaping, some of the time
		if s.wise:
			for t in traps:
				if t.at == s.T.i and t.kind == "tap" and fmod(t.t + .55, 2.6) < 1.3 and absf(s.x - s.on.x) > s.on.w - .7: return o
				if t.at == s.on.i and t.kind == "lamp" and absf(sin(t.t * 1.6 + .8)) < .55 and absf(s.x - s.on.x) > s.on.w - .7: return o
				if t.at == s.on.i and t.kind == "peel" and absf(s.x - s.on.x) < 1.1 and (s.on.x - s.x) * _way(t.at) > -.1: return {x = _way(t.at), jump = true, held = true}
				if t.at == s.on.i and t.kind == "bumper" and (s.on.x - s.x) * _way(t.at) > .3 and (s.on.x - s.x) * _way(t.at) < 1.0: return {x = _way(t.at), jump = true, held = true}
				if t.at == s.on.i and t.kind == "tap" and fmod(t.t, 2.6) < 1.15 and (s.on.x - s.x) * _way(t.at) > .5 and (s.on.x - s.x) * _way(t.at) < .9: return o
	if s.lag > 0 and s.on: return o
	return seek(s, s.T)

func _paint() -> void:
	super()
	if spot >= 0:
		var a := at(Vector3(plats[spot].x, plats[spot].y + 2.0, .5)) + Vector2(0, sin(now * 7) * 5)
		ui.draw_colored_polygon(PackedVector2Array([a + Vector2(-32, -34), a + Vector2(32, -34), a + Vector2(0, 14)]), UI.INK)
		ui.draw_colored_polygon(PackedVector2Array([a + Vector2(-22, -28), a + Vector2(22, -28), a + Vector2(0, 4)]), Color("ffb81c"))
	var s := note
	for k in btns.size(): if btns[k].has_focus(): s = about[k]
	if s != "":
		var w := UI.body().get_string_size(Words.t(s), HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x + 44
		UI.cut(ui, Rect2(ui.size.x / 2 - w / 2, ui.size.y - (242 if btns else 146), w, 42), Color("0b4a58"), 1, 3)
		UI.text(ui, s, Vector2(ui.size.x / 2, ui.size.y - (222 if btns else 126)), 22, UI.CREAM, UI.body())
