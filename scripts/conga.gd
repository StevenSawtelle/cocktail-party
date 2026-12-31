extends Arena
## Conga Line. Your line never stops and grows with every guest. Run into anyone's, even your own, and yours falls apart.
var ROUNDS: int:
	get: return int(tu("rounds"))
const GAP := .95         ## space between dancers
const FLOOR := Vector2(12.6, 7.2)
var TURN: float: ## how sharply a line can bend
	get: return 4.6 * tu("turn")
var MOST: int:
	get: return int(tu("most"))
var LAST: float:
	get: return tu("last")
var floor_: Node3D
var guests := {}         ## waiting to be picked up: id -> {x, z, n}
var next_id := 0
var clock := 0.0
var spawn := 0.0
var fallen := 0
var over_ := false
var bits := []

func _ready() -> void:
	shoves = false
	jumps = false
	bumps = false
	ground = .02
	scene(32.5, 18.6, 20, 22, Vector3(0, .6, 1.5))
	_begin()

func _play() -> void:
	for s in S: s.merge({score = 0, card = "", total = 0}, true)
	for k in ROUNDS:
		stands(k + 1, ROUNDS)
		await deal()
		_build()
		if k:
			unsweep()
			phase = "count"
			Dress.say(top, "Last dance" if k == ROUNDS - 1 else "Once more")
			await wait(1.1)
			phase = "play"
			G.sfx("go")
		else: await countdown("Watch your own tail")
		await N.meet("dance")
		live = true
		G.music(true)
		while not over_: await get_tree().process_frame
		live = false
		G.music(false)
		await wait(1.5)
		await N.meet("rest")
		if k < ROUNDS - 1: await sweep()
	var o := S.duplicate()
	o.sort_custom(func(a, b): return a.score > b.score if a.score != b.score else a.total > b.total)
	finish(o)

func _build() -> void:
	level()
	guests.clear()
	bits.clear()
	next_id = 0
	clock = 0
	spawn = 1.0
	fallen = 0
	over_ = false
	# the whole terrace grew with the floor
	Places.beach(W, cam)
	floor_ = Kit.grp(W, 0, .02, 0)
	Kit.add(floor_, Kit.extrude(Kit.rrect(FLOOR.x * 2 + .3, FLOOR.y * 2 + .3, .1), .05), Kit.flat("fff0d0"), Vector3.ZERO, 1.0, {line = .004, rx = -PI / 2})
	for x in 12: for z in 7:
		var w := FLOOR.x * 2 / 12
		var d := FLOOR.y * 2 / 7
		Kit.add(floor_, Kit.extrude(Kit.poly([[-w / 2, -d / 2], [w / 2, -d / 2], [w / 2, d / 2], [-w / 2, d / 2]]), 0), Kit.flat("1d5a69" if (x + z) % 2 else "194f5d"), Vector3((x - 5.5) * w, .035, (z - 3) * d), 1.0, {line = 0.0, rx = -PI / 2})
	Kit.bake(floor_)
	var at_ := [[-9.8, -5.1, 1, 0], [9.8, -1.7, -1, 0], [-9.8, 1.7, 1, 0], [9.8, 5.1, -1, 0]]
	if S.size() > 4: at_ = range(S.size()).map(func(i): return [-9.8 if i % 2 == 0 else 9.8, across(i, 1.6, 10.6), 1 if i % 2 == 0 else -1, 0])
	for i in S.size():
		var q: Array = at_[i]
		put(S[i], q[0], q[1])
		var t := []
		for u in range(60, 0, -1): t.append(Vector2(q[0] - q[2] * u * .1, q[1] - q[3] * u * .1))
		S[i].merge({dx = float(q[2]), dz = float(q[3]), n = int(tu("start")), nodes = [], trail = t, body = [], dash = 0.0, hd = Vector2(q[2], q[3]), card = "%d guests" % int(tu("start")), kind = i}, true)
		S[i].g.mood = "idle"
		_trace(S[i])
	for i in int(tu("guests")): _guest(next_id, randf_range(-8, 8), randf_range(-4.4, 4.4))

## A guest is a small drink with legs.
func _dancer(c: String, k: int) -> Node3D:
	var n := Kit.grp(W)
	for d in [-1, 1]: Kit.stick(n, Vector2(d * .16, 0), Vector2(d * .14, .5), .045, .045)
	match k % 3:
		0: Props.cut(n, Kit.poly([[-.3, .4], [.3, .38], [.42, 1.3], [-.4, 1.33]]), c, Vector3.ZERO, .3, {inset = .05})
		1: Props.cut(n, Kit.bez(-.12, .4, [[.14, .4], [.5, .6, .46, 1.0, .34, 1.34], [-.34, 1.36], [-.5, 1.0, -.46, .6, -.12, .4]]), c, Vector3.ZERO, .3, {inset = .05})
		2: Props.cut(n, Kit.poly([[-.34, .4], [.36, .42], [.3, 1.0], [.14, 1.14], [.13, 1.5], [-.12, 1.5], [-.14, 1.14], [-.32, 1.02]]), c, Vector3.ZERO, .3, {inset = .05})
	for d in [-1, 1]:
		Kit.paper(n, Kit.ell(.09, .11, 14), "ffffff", Vector3(d * .11, .84, .18))
		Kit.paper(n, Kit.ell(.045, .055, 10), Kit.INK, Vector3(d * .11 + .02, .83, .19))
	Kit.bake(n)
	n.scale = Vector3.ONE * .8
	return n

func _gold(id: int) -> bool: return id % 8 == 5

func _guest(id: int, x: float, z: float) -> void:
	next_id = maxi(next_id, id + 1)
	var n := _dancer("mustard" if _gold(id) else "cream", id)
	n.position = Vector3(x, .05, z)
	guests[id] = {x = x, z = z, n = n, t = 0.0}

func room_now() -> Vector2: return FLOOR * lerpf(1.0, tu("small"), clampf((clock - tu("shrink")) / 20, 0, 1))

## Everyone dances on top of the raised floor.
func spot(s: Dictionary) -> Vector3: return Vector3(s.x, s.y + .08, s.z)

# ---------- the lines ----------
func _move(s: Dictionary, i: Dictionary) -> void:
	s.cd = maxf(0, s.cd - STEP)
	s.dash = maxf(0, s.dash - STEP)
	if not live or s.done:
		s.vx = 0.0
		s.vz = 0.0
		return
	var a := Vector2(s.dx, s.dz).angle()
	var w := Vector2(i.get("x", 0.0), i.get("z", 0.0))
	if w.length() > .3: a += clampf(angle_difference(a, w.angle()), -TURN * STEP, TURN * STEP)
	var d := Vector2.from_angle(a)
	var v: float = (4.4 + clock * .04 * tu("ramp")) * tu("run") * (tu("dash") if s.dash > 0 else 1.0)
	s.merge({dx = d.x, dz = d.y, vx = d.x * v, vz = d.y * v}, true)
	s.x += s.vx * STEP
	s.z += s.vz * STEP
	if i.get("act", false) and s.cd <= 0 and s.n > 0: ask("dash%d" % s.p.slot, "dash", [s.p.slot])
	s.look = s.get("look", 0) + 1
	var look: bool = s.look % 5 == 0
	for id in guests:
		var g: Dictionary = guests[id]
		# anyone your line touches joins in, not only whoever you walk into, so nobody is ever danced through
		var p := Vector2(g.x, g.z)
		if p.distance_to(Vector2(s.x, s.z)) < 1.0 or look and g.t > .5 and s.body.any(func(b): return absf(b.x - p.x) < .7 and b.distance_to(p) < .7): ask("join%d_%d" % [s.p.slot, id], "join", [s.p.slot, id])
	var r := room_now()
	if absf(s.x) > r.x + .15 or absf(s.z) > r.y + .15:
		ask("crash%d" % s.p.slot, "crash", [s.p.slot, -1])
		return
	var me_ := Vector2(s.x, s.z)
	# the two behind you are close on every bend, so only the rest of your own line can trip you
	if tu("self") > 0:
		for k in range(2, s.body.size()):
			if me_.distance_to(s.body[k]) < .68:
				ask("crash%d" % s.p.slot, "crash", [s.p.slot, s.p.slot])
				return
	for o in S:
		if o == s or o.done: continue
		if me_.distance_to(Vector2(o.x, o.z)) < .8 or o.body.any(func(b): return me_.distance_to(b) < .74):
			ask("crash%d" % s.p.slot, "crash", [s.p.slot, o.p.slot])
			return

## Where each dancer in a line is: evenly spaced along the path its leader took.
func _trace(s: Dictionary) -> void:
	var p := Vector2(s.x, s.z)
	var t: Array = s.trail
	if t.is_empty() or p.distance_to(t[-1]) > .07: t.append(p)
	if t.size() > 900: s.trail = t.slice(-700)
	var out := []
	var need := GAP
	var far := 0.0
	var last := p
	for k in range(s.trail.size() - 1, -1, -1):
		if out.size() >= s.n: break
		var q: Vector2 = s.trail[k]
		var l := last.distance_to(q)
		while l > 0 and far + l >= need and out.size() < s.n:
			out.append(last.lerp(q, (need - far) / l))
			need += GAP
		far += l
		last = q
	while out.size() < s.n: out.append(last)
	s.body = out

func tick() -> void:
	for s in S: if not s.done: _trace(s)
	if not live: return
	clock += STEP
	var left := S.filter(func(s): return not s.done).size()
	Dress.say(top, "Floor is shrinking" if clock > 6.5 and clock < 9.5 else "%d line%s left" % [left, "" if left == 1 else "s"])
	if not N.boss: return
	spawn -= STEP
	if spawn <= 0:
		spawn = tu("spawn")
		if guests.size() < int(tu("guests")):
			var r := room_now() * .82
			var p := Vector2.ZERO
			for k in 12:
				p = Vector2(randf_range(-r.x, r.x), randf_range(-r.y, r.y))
				if S.all(func(s): return s.done or (Vector2(s.x, s.z).distance_to(p) > 1.8 and s.body.all(func(b): return b.distance_to(p) > 1.1))): break
			N.tell("guest", [next_id, p.x, p.y])
	if clock > LAST: N.tell("end")

func allow(n: String, a: Array) -> bool:
	if not live: return false
	match n:
		"join": return guests.has(a[1]) and not S[a[0]].done
		"dash":
			var s: Dictionary = S[a[0]]
			if s.done or s.n < 1: return false
			N.tell("dashed", [a[0], next_id, s.body[-1].x, s.body[-1].y])
			return false
		"crash":
			var s: Dictionary = S[a[0]]
			if s.done: return false
			var l := []
			var r := room_now()
			for b in s.body: if absf(b.x) < r.x and absf(b.y) < r.y: l.append([next_id + l.size(), b.x, b.y])
			N.tell("out", [a[0], a[1], l])
			if S.filter(func(q): return not q.done).size() < 2: N.tell("end")
			return false
	return false

func on_ev(n: String, a: Array) -> void:
	match n:
		"guest": _guest(a[0], a[1], a[2])
		"join":
			var s: Dictionary = S[a[0]]
			if not guests.has(a[1]): return
			guests[a[1]].n.queue_free()
			guests.erase(a[1])
			s.n = mini(MOST, s.n + (int(tu("gold")) if _gold(a[1]) else 1))
			if _gold(a[1]): pop("+3", s.x, s.z, G.loud(s.p))
			s.card = "%d guests" % s.n
			s.g.pop(5)
			if s.p.human: G.sfx("pick", 1 + s.n * .05)
		"dashed":
			var s: Dictionary = S[a[0]]
			s.n -= 1
			s.card = "%d guest%s" % [s.n, "" if s.n == 1 else "s"]
			s.dash = tu("dasht")
			s.cd = maxf(tu("dashw"), tu("dasht"))
			s.g.pop(8)
			G.sfx("whoosh", 1.4)
			_guest(a[1], a[2], a[3])
		"out":
			var s: Dictionary = S[a[0]]
			if s.done: return
			s.done = true
			s.score += fallen
			s.total += s.n
			fallen += 1
			s.card = "Line broke"
			s.g.visible = false
			for d in s.nodes: d.queue_free()
			s.nodes = []
			s.n = 0
			s.body = []
			for q in a[2]: _guest(q[0], q[1], q[2])
			var c := flat(Kit.star(11, 1.3, .8), "fff0d0", Vector3(s.x, .08, s.z), .003, 0.0)
			create_tween().tween_property(c, "scale", Vector3.ONE * .01, .7).from(Vector3.ONE).set_ease(Tween.EASE_IN)
			pop("Own tail!" if a[1] == a[0] else "Crash!", s.x, s.z, Color("ff8d74"))
			if a[1] >= 0 and not S[a[1]].done: pop("Nice block", S[a[1]].x, S[a[1]].z, Color("ffc53d"))
			G.sfx("lose")
		"end":
			if over_: return
			over_ = true
			var up_ := S.filter(func(s): return not s.done)
			up_.sort_custom(func(x, y): return x.n < y.n if x.n != y.n else x.p.slot < y.p.slot)
			for s in up_:
				s.score += fallen
				s.total += s.n
				fallen += 1
			G.sfx("ding")
			Dress.say(top, "%s keeps dancing" % up_[-1].p.name if up_ else "Everyone crashed")
			if up_: up_[-1].g.mood = "happy"

func _process(dt: float) -> void:
	super(dt)
	if not W or not is_instance_valid(floor_): return
	var r := room_now() / FLOOR
	floor_.scale = Vector3(r.x, 1, r.y)
	for s in S:
		if s.done: continue
		while s.nodes.size() < s.n: s.nodes.append(_dancer(Garnish.CAST[s.p.ch].c, s.nodes.size() + s.kind))
		while s.nodes.size() > s.n: s.nodes.pop_back().queue_free()
		for i in mini(s.nodes.size(), s.body.size()):
			var b := now * 7 - i * .8
			var n: Node3D = s.nodes[i]
			n.position = Vector3(s.body[i].x, .08 + absf(sin(b)) * .16, s.body[i].y)
			n.rotation.z = sin(b) * .2
	for id in guests:
		var g: Dictionary = guests[id]
		g.t += dt
		g.n.position.y = .08 + absf(sin(g.t * 4)) * .22
		g.n.rotation.z = sin(g.t * 4) * .08

# ---------- bots ----------
func _blocked(p: Vector2, ahead: float, near: Array, r: Vector2) -> bool:
	if absf(p.x) > r.x or absf(p.y) > r.y: return true
	for q in near:
		if q.size() > 3 and ahead > q[3]: continue
		if (q[0] + q[1] * ahead).distance_to(p) < q[2]: return true
	return false

func think(s: Dictionary) -> Dictionary:
	s.lag -= STEP
	if s.lag <= 0:
		s.lag = randf_range(.05, .1) + .08 * (1 - skill())
		var p := Vector2(s.x, s.z)
		var goal := Vector2.ZERO
		var best := 99.0
		for id in guests:
			var g: Dictionary = guests[id]
			var d := p.distance_to(Vector2(g.x, g.z))
			if d < best:
				best = d
				goal = Vector2(g.x, g.z)
		# a long line goes hunting: cut across somebody's nose
		if s.n >= 5 and int(clock / 3 + s.p.slot) % 2:
			var o := close(s, 7.0)
			if o: goal = Vector2(o.x, o.z) + Vector2(o.dx, o.dz) * 2.6
		var a := Vector2(s.dx, s.dz).angle()
		var top_ := -999.0
		# everything close enough to matter
		var near := []
		# my own tail, but only until it has moved on
		if tu("self") > 0:
			for k in range(2, s.body.size()): near.append([s.body[k], Vector2.ZERO, .8, (s.body.size() - k + .7) * GAP])
		for o in S:
			if o == s or o.done: continue
			var h := Vector2(o.x, o.z)
			if h.distance_to(p) < 9: near.append_array([[h, Vector2.ZERO, 1.05], [h, Vector2(o.dx, o.dz) * .85, 1.1]])
			for b in o.body: if b.distance_to(p) < 6: near.append([b, Vector2.ZERO, .95])
		var r := room_now() - Vector2(.4, .4)
		for k in 11:
			var off := (k - 5) * .55
			var d := Vector2.from_angle(a + off)
			var v := -absf(off) * .25 - absf(angle_difference((goal - p).angle(), a + off)) * 1.2 + randf() * (1.0 - .7 * skill())
			# follow the curve this line can really take
			var q := p
			var h := a
			for l in 13:
				h += clampf(angle_difference(h, a + off), -.38, .38)
				q += Vector2.from_angle(h) * .4
				if _blocked(q, (l + 1) * .4, near, r):
					v -= 24.0 / (l + 1)
					break
			if v > top_:
				top_ = v
				s.hd = d
	return {x = s.hd.x, z = s.hd.y, act = randf() < .0008}
