extends Arena
## Cork Pop. Everyone carries a shaken bottle. Hold to build pressure, let go to fire.
## Corks bounce off the walls, the kick throws you backwards, and spent corks are your only refills.
var TIME: float:
	get: return tu("time")
var FULL: float: ## seconds to a full shake
	get: return tu("full")
var FAST: float:
	get: return 21.0 * tu("shot")
var MOST: int:
	get: return int(tu("most"))
## Barrels to climb on: x, z, how wide, how high. The tall one in the middle is reached from the low ones beside it.
const TABLES := [[0, -.4, 1.35, 1.9], [-2.75, .5, 1.1, .95], [2.75, -1.1, 1.1, .95], [-6.2, -2.7, 1.1, .95], [6.2, 2.5, 1.1, .95], [-5.9, 2.9, 1.0, .95], [6.0, -2.9, 1.0, .95]]
const HELD := .75        ## how high off your feet the bottle is
const WEIGHT := 5.0      ## how fast a flying cork sinks
var clock := 0.0
var corks := {}          ## id: {x, z, vx, vz, by, n, t, hop}
var count := 0           ## for naming our own corks
var next_id := 0
var drop_t := 3.0
var gold_t := 11.0
var gold := {}           ## a golden bottle: next shot is five corks
var mouse_t := -9.0

func _ready() -> void:
	shoves = false
	steps = true
	half = Vector2(10.6, 5.2)
	scene(24.8, 14.4, 16, 15.5, Vector3(0, .6, .9))
	_begin()

func _play() -> void:
	await deal()
	level()
	corks.clear()
	gold = {}
	count = 0
	next_id = 0
	clock = 0
	drop_t = 3
	gold_t = 11
	Places.cellar(W, cam)
	for q in TABLES:
		Sets.barrel_up(W, Vector3(q[0], 0, q[1]), q[2], q[3])
	for i in S.size():
		S[i].merge({score = 0, card = "", ammo = mini(MOST, int(tu("ammo"))), charge = 0.0, hold = false, fan = false, downs = 0, gun = _bottle()}, true)
		S[i].g.mood = "idle"
		var h := Vector2([-8.8, 8.8, -8.8, 8.8][i], [-4, -4, 4.2, 4.2][i]) if S.size() == 4 else ringed(i, 9.4, 4.9)
		put(S[i], h.x, h.y)
		S[i].dx = -signf(h.x + .01)
		S[i].dz = 0.0
		_note(S[i])
	for i in 6: _cork(next_id + i, randf_range(-9, 9), randf_range(-4.6, 4.6))
	next_id = 6
	for s in locals(): s.dots = []
	for s in locals(): for i in 9: s.dots.append(flat(Kit.ell(.13 - i * .006, .13 - i * .006, 14), "2a1024", Vector3(0, -5, 0), 0.0, 0.0))
	await countdown("Hold to shake. Let go to pop")
	live = true

func floor_at(x: float, z: float) -> float:
	for q in TABLES: if Vector2(x - q[0], z - q[1]).length() < q[2] + .12: return q[3]
	return 0.0

func _bottle() -> Node3D:
	var n := Kit.grp(W)
	Kit.add(n, Kit.lathe([[0, 0], [.27, 0], [.28, .62], [.12, .95], [.11, 1.25], [0, 1.25]], 20), "leaf", Vector3(0, -.3, 0), 1.0, {line = .0026})
	Kit.add(n, Kit.lathe([[.285, .18], [.29, .5]], 20), Kit.flat("fff0d0"), Vector3(0, -.3, 0), 1.0, {line = 0.0})
	Kit.add(n, Kit.lathe([[.135, .95], [.135, 1.18]], 20), Kit.flat("ffb81c"), Vector3(0, -.3, 0), 1.0, {line = 0.0})
	Kit.bake(n)
	return n

func _cork(id: int, x: float, z: float, vx := 0.0, vz := 0.0, by := -1, y := -1.0, vy := 0.0) -> void:
	if corks.has(id): return
	y = y if y >= 0 else floor_at(x, z) + .28
	var n := Kit.grp(W, x, y, z)
	Kit.add(n, Kit.lathe([[0, -.24], [.15, -.24], [.17, .06], [.25, .1], [.25, .26], [0, .3]], 16), "cork", Vector3.ZERO, 1.0, {line = .0028})
	Kit.bake(n)
	corks[id] = {y = y, vy = vy, x = x, z = z, vx = vx, vz = vz, by = by, n = n, t = 0.0, hop = 0}

func _move(s: Dictionary, i: Dictionary) -> void:
	if s.p.human and not G.auto: i = i.merged({hold = live and holds(s, "shove")}, true)
	var by_mouse: bool = s.p.human and not G.auto and G.mouse(s.p) and N.clock() - mouse_t < 1.5
	var hold: bool = i.get("hold", false) and s.stun <= 0 and s.ammo > 0 and s.cd <= 0
	if hold:
		s.charge = minf(1, s.charge + STEP / FULL)
		if by_mouse: _aim_mouse(s)
	elif s.charge > 0:
		if s.stun <= 0 and s.ammo > 0: _fire(s)
		s.charge = 0.0
	s.fast = tu("aimrun") if hold else 1.0
	s.mark = ceili(s.charge * 9)
	var d := Vector2(s.dx, s.dz)
	super(s, i)
	if hold and by_mouse:
		s.dx = d.x
		s.dz = d.y
	if not live: return
	if s.ammo < MOST and s.stun <= 0:
		for id in corks:
			var q: Dictionary = corks[id]
			if Vector2(q.vx, q.vz).length() < 2.5 and Vector2(q.x - s.x, q.z - s.z).length() < .85 and absf(q.y - s.y - .3) < .9:
				ask("pick%d" % id, "pick", [s.p.slot, id])
				break
	if gold and s.y < 1.2 and Vector2(gold.x - s.x, gold.z - s.z).length() < 1.0: ask("gold", "gold", [s.p.slot])
	# only you decide whether a cork hit you. High enough and it goes under
	if s.stun <= 0 and s.safe <= 0:
		for id in corks:
			var q: Dictionary = corks[id]
			if Vector2(q.vx, q.vz).length() < 5 or (q.by == s.p.slot and q.t < .25): continue
			if q.y > s.y - .05 and q.y < s.y + TALL and Vector2(q.x - s.x, q.z - s.z).length() < .72:
				ask("hit%d" % s.p.slot, "hit", [s.p.slot, id, q.by, snappedf(q.vx, .1), snappedf(q.vz, .1)])
				break

func _input(e: InputEvent) -> void:
	if e is InputEventMouseMotion and e.relative.length() > 1: mouse_t = N.clock()

func _aim_mouse(me_: Dictionary) -> void:
	var m := get_viewport().get_mouse_position()
	var a := cam.project_ray_origin(m)
	var d := cam.project_ray_normal(m)
	if absf(d.y) < .01: return
	var p := a + d * ((.6 - a.y) / d.y)
	var v := Vector2(p.x - me_.x, p.z - me_.z)
	if v.length() > .4:
		me_.dx = v.normalized().x
		me_.dz = v.normalized().y

func act(_s: Dictionary) -> void: pass

func _fire(s: Dictionary) -> void:
	s.cd = tu("cool")
	var a := Vector2(s.dx, s.dz).normalized()
	var v := lerpf(9.0 * tu("shot"), FAST, s.charge)
	var ids := []
	for k in int(tu("fan") if s.fan else tu("shots")):
		count += 1
		ids.append(100000 * (s.p.slot + 1) + count)
	var from := Vector2(s.x, s.z) + a * .8
	# it leaves from as high as you are. Standing on something, you tip the bottle down at whoever is in front of you
	var tip_ := 0.0
	var up: float = s.y + HELD
	if s.on and s.y > .3:
		for o in S:
			var d := Vector2(o.x - s.x, o.z - s.z)
			if o != s and o.g.visible and o.y < s.y - .3 and d.length() > .6 and d.normalized().dot(a) > .94: tip_ = minf(tip_, (o.y + .7 - up) * v / d.length())
	var l := [s.p.slot, ids, snappedf(from.x, .001), snappedf(from.y, .001), snappedf(a.angle(), .0001), snappedf(v, .01), snappedf(up, .01), snappedf(maxf(tip_, -14), .01)]
	# the kick: a full shake throws you a long way
	s.vx = -a.x * (3 + 11 * s.charge) * tu("kick")
	s.vz = -a.y * (3 + 11 * s.charge) * tu("kick")
	s.stun = .1
	s.punch = .15
	s.g.pop(-7)
	if N.wired and not N.boss: _shot(l)
	N.req("fire", l)

func _shot(a: Array) -> void:
	var s: Dictionary = S[a[0]]
	if corks.has(a[1][0]): return
	for k in a[1].size():
		var d: Vector2 = Vector2.from_angle(a[4] + (k - (a[1].size() - 1) / 2.0) * tu("spread")) * a[5]
		_cork(a[1][k], a[2], a[3], d.x, d.y, a[0], a[6], a[7])
	s.ammo = maxi(0, s.ammo - 1)
	s.fan = false
	_note(s)
	G.sfx("pop", randf_range(.92, 1.08))
	if s.p.human: kick(.1); G.buzz(s.p)

func _note(s: Dictionary) -> void: s.card = "%d cork%s" % [s.ammo, "" if s.ammo == 1 else "s"]

func tick() -> void:
	for id in corks:
		var q: Dictionary = corks[id]
		q.t += STEP
		var v := Vector2(q.vx, q.vz)
		# up in the air it sinks, down to where a bottle is held, and skims along there until it slows
		var low := floor_at(q.x, q.z)
		if low > q.y: low = 0.0
		var rest: float = low + (HELD if v.length() > 5 else .28)
		if q.y > rest + .001:
			q.vy -= (WEIGHT if v.length() > 5 else 18.0) * STEP
			q.y = maxf(rest, q.y + q.vy * STEP)
		else:
			q.vy = 0.0
			q.y = move_toward(q.y, rest, 4 * STEP)
		if v.length() < .05: continue
		q.x += v.x * STEP
		q.z += v.y * STEP
		var hit := false
		if absf(q.x) > half.x + .3:
			q.x = clampf(q.x, -half.x - .3, half.x + .3)
			v.x *= -1
			hit = true
		if absf(q.z) > half.y + .3:
			q.z = clampf(q.z, -half.y - .3, half.y + .3)
			v.y *= -1
			hit = true
		for r in TABLES:
			# over the top of it, or off its side
			if q.y > r[3] + .1: continue
			var d := Vector2(q.x - r[0], q.z - r[1])
			if d.length() < r[2] + .15 and v.dot(d) < 0:
				v = v.bounce(d.normalized())
				hit = true
		if hit:
			q.hop += 1
			v *= tu("bounce")
			if v.length() > 5: G.sfx("tick", randf_range(1.2, 1.5))
		v = v.move_toward(Vector2.ZERO, (5.0 if v.length() > 8 else 16.0) * STEP)
		q.vx = v.x
		q.vz = v.y
	if not live: return
	clock += STEP
	var left := maxf(0, TIME - clock)
	Dress.say(top, "Double points!" if left < 10 else "")
	drain(left, TIME)
	if not N.boss: return
	drop_t -= STEP
	if drop_t < 0:
		drop_t = tu("drops")
		if corks.size() < int(tu("floor")):
			next_id += 1
			N.tell("cork", [next_id, randf_range(-9.5, 9.5), randf_range(-4.8, 4.8)])
	gold_t -= STEP
	if gold_t < 0:
		gold_t = tu("magnum")
		if gold.is_empty(): N.tell("magnum", [randf_range(-3.0, 3.0), [-3.9, 3.7].pick_random()])
	if clock >= TIME: N.tell("end")

func allow(n: String, a: Array) -> bool:
	match n:
		"fire": return live
		"pick": return live and corks.has(a[1]) and S[a[0]].ammo < MOST
		"gold": return live and not gold.is_empty()
		"hit":
			var s: Dictionary = S[a[0]]
			if not live or s.ref > N.clock(): return false
			s.ref = N.clock() + maxf(.2, tu("safe"))
			return true
	return super(n, a)

func on_ev(n: String, a: Array) -> void:
	super(n, a)
	match n:
		"fire": _shot(a)
		"cork": _cork(a[0], a[1], a[2])
		"pick":
			var s: Dictionary = S[a[0]]
			if corks.has(a[1]):
				corks[a[1]].n.queue_free()
				corks.erase(a[1])
			s.ammo += 1
			_note(s)
			if s.p.human: G.sfx("pick", 1.2)
		"magnum":
			var g := Kit.grp(W, a[0], .6, a[1])
			Kit.add(g, Kit.lathe([[0, -.6], [.36, -.6], [.38, .2], [.16, .62], [.15, 1.0], [0, 1.0]], 22), "mustard", Vector3.ZERO, 1.0, {line = .003})
			Kit.add(g, Kit.lathe([[.385, -.3], [.39, .08]], 22), Kit.flat("f03a22"), Vector3.ZERO, 1.0, {line = 0.0})
			gold = {x = a[0], z = a[1], n = g}
			G.sfx("join", .8)
			pop("Big Bubbly!", a[0], a[1], Color("ffc53d"))
		"gold":
			if gold.is_empty(): return
			gold.n.queue_free()
			gold = {}
			var s: Dictionary = S[a[0]]
			s.fan = true
			s.ammo = maxi(1, s.ammo)
			_note(s)
			s.g.pop(7)
			G.sfx("coin")
			pop("%d corks!" % int(tu("fan")), s.x, s.z, G.loud(s.p), s.y)
		"hit":
			var s: Dictionary = S[a[0]]
			if corks.has(a[1]):
				corks[a[1]].vx *= -.2
				corks[a[1]].vz *= -.2
			s.downs += 1
			var own: bool = a[2] == a[0] or a[2] < 0
			var by: Dictionary = S[a[2]] if a[2] >= 0 else s
			var pts := 2 if clock > TIME - 10 else 1
			if own:
				s.score = maxi(0, s.score - 1)
				pop("Own goal!", s.x, s.z, Color("ff8d74"), s.y)
			else:
				var fly: bool = corks.has(a[1]) and corks[a[1]].hop > 0
				if fly: pts += 1
				by.score += pts
				pop("Trick shot! +%d" % pts if fly else "+%d" % pts, s.x, s.z, G.loud(by.p), s.y)
				by.g.pop(6)
			G.sfx("lose", 1.3)
			G.sfx("splash", 1.3)
			if N.drives(s.p):
				s.merge({vx = a[3] * .5 * tu("fly"), vz = a[4] * .5 * tu("fly"), vy = 5.5, on = false, stun = tu("down"), safe = tu("safe"), charge = 0.0}, true)
				if s.p.human: kick(.25); G.buzz(s.p)
			else: s.safe = tu("safe")
		"end":
			if not live: return
			live = false
			phase = "wait"
			G.sfx("go", .7)
			Dress.say(top, "Out of fizz!")
			await wait(1.3)
			var o := S.duplicate()
			o.sort_custom(func(x, y): return x.score > y.score if x.score != y.score else x.downs < y.downs if x.downs != y.downs else x.p.slot < y.p.slot)
			finish(o)

func _process(dt: float) -> void:
	super(dt)
	if not W: return
	for id in corks:
		var q: Dictionary = corks[id]
		if not is_instance_valid(q.n): continue
		var v := Vector2(q.vx, q.vz)
		q.n.position = Vector3(q.x, q.y + (.05 * sin(now * 4 + q.x) if v.length() < 1 else 0.0), q.z)
		if v.length() > .4: q.n.quaternion = Quaternion(Vector3.UP, Vector3(v.x, 0, v.y).normalized())
	if gold: gold.n.rotation.z = sin(now * 5) * .15
	for s in S:
		if not s.has("gun") or not is_instance_valid(s.gun): continue
		var c: float = s.mark / 9.0
		var d := Vector3(s.dx, .12, s.dz).normalized()
		s.gun.visible = s.g.visible and s.stun < .3
		s.gun.position = s.g.position + Vector3(d.x * .55, .72, d.z * .55) + Vector3(sin(now * 83), cos(now * 71), 0) * .07 * c
		s.gun.quaternion = Quaternion(Vector3.UP, d)
		s.gun.scale = Vector3.ONE * (.8 + .2 * c) * (1.25 if s.get("fan", false) else 1.0)
	# your own line of fire, longer the harder you shake
	for s in locals():
		if not s.has("dots"): continue
		var from := Vector2(s.x, s.z)
		var v := Vector2(s.dx, s.dz).normalized() * .72
		var on_: bool = live and s.charge > 0
		for i in s.dots.size():
			var n = s.dots[i]
			if not is_instance_valid(n): continue
			n.visible = on_ and i < 2 + s.charge * 7
			if n.visible:
				from += v
				if absf(from.x) > half.x + .3: v.x *= -1
				if absf(from.y) > half.y + .3: v.y *= -1
				var fl := floor_at(from.x + v.x, from.y + v.y)
				n.position = Vector3(from.x + v.x, (fl if fl < s.y + HELD else 0.0) + .05, from.y + v.y)

## The corks each player is carrying, in a little rack over their head.
func _rack(s: Dictionary) -> void:
	if not s.g.visible or not s.has("ammo"): return
	var a := at(s.g.position + Vector3(0, 2.2, 0)) - Vector2(0, (68 if G.duo else 34) if s.p.human else 10)
	var k_: float = 1.0 if s.p.human else .62
	var w := 22.0 * k_
	UI.cut(ui, Rect2(a.x - w * MOST / 2 - 7 * k_, a.y - 19 * k_, w * MOST + 14 * k_, 38 * k_), Color("ffb81c") if s.fan else Color("fff0d0"), s.p.slot, 3)
	for i in MOST:
		var c := a + Vector2((i - (MOST - 1) / 2.0) * w, 0)
		var full: bool = i < s.ammo
		var p := PackedVector2Array([Vector2(-8, -11), Vector2(8, -11), Vector2(8, -2), Vector2(5, -2), Vector2(5, 11), Vector2(-5, 11), Vector2(-5, -2), Vector2(-8, -2)])
		for k in p.size(): p[k] = p[k] * k_ + c
		ui.draw_colored_polygon(p, Color("b8703a") if full else Color(.16, .06, .14, .22))
		if full:
			p.append(p[0])
			ui.draw_polyline(p, UI.INK, 2.5 * k_ + .3, true)

func extra() -> void:
	if phase in ["intro", "count", "play"]: for s in S: _rack(s)
	if phase == "play" and locals().all(func(s): return s.ammo == 0 and s.stun <= 0): tip("Pick up a cork")

func think(s: Dictionary) -> Dictionary:
	var o := {x = 0.0, z = 0.0, hold = false}
	if s.lag <= 0:
		s.lag = randf_range(.15, .4) * (1.5 - skill() * .7)
		var foe := close(s)
		s.foe = foe
		s.goal_ = Vector2(randf_range(-9, 9), randf_range(-4.5, 4.5)) if randf() < .12 or not s.has("goal_") else s.goal_
		if gold and Vector2(gold.x - s.x, gold.z - s.z).length() < 6: s.goal_ = Vector2(gold.x, gold.z)
		elif s.ammo < 2:
			var far := 99.0
			for id in corks:
				var q: Dictionary = corks[id]
				var d := Vector2(q.x - s.x, q.z - s.z).length()
				if Vector2(q.vx, q.vz).length() < 3 and d < far:
					far = d
					s.goal_ = Vector2(q.x, q.z)
		elif foe: s.goal_ = Vector2(foe.x, foe.z) + Vector2.from_angle(s.p.slot * 1.7 + now * .4) * 4.5
		s.nerve = randf_range(.35, .9)
	# sidestep anything coming straight at you
	for id in corks:
		var q: Dictionary = corks[id]
		var v := Vector2(q.vx, q.vz)
		var d := Vector2(s.x - q.x, s.z - q.z)
		if v.length() > 8 and d.length() < 4.5 and v.normalized().dot(d.normalized()) > .93 and s.p.slot != q.by and skill() > .3 and int(id * 7 + s.p.slot) % 3 < 1 + skill():
			# over it, or out of its way
			if int(id + s.p.slot) % 2 == 0: return {x = 0.0, z = 0.0, hold = false, jump = d.length() < 3.4, held = true}
			var side := v.orthogonal().normalized()
			return {x = side.x, z = side.y, hold = false}
	var foe: Dictionary = s.get("foe", {})
	var g0: Vector2 = s.get("goal_", Vector2.ZERO)
	if s.ammo > 0 and foe and foe.stun <= 0 and foe.g.visible:
		var d := Vector2(foe.x - s.x + foe.vx * .25, foe.z - s.z + foe.vz * .25)
		var clear := true
		for r in TABLES:
			if r[3] < s.y + HELD: continue
			var k := clampf(Vector2(r[0] - s.x, r[1] - s.z).dot(d.normalized()), 0, d.length())
			if (Vector2(s.x, s.z) + d.normalized() * k).distance_to(Vector2(r[0], r[1])) < r[2] + .1: clear = false
		if d.length() < 8 and (clear or s.charge > 0):
			d = d.rotated(sin(now * 2.3 + s.p.slot) * .22 * (1.2 - skill()))
			var ready: bool = s.charge >= s.get("nerve", .6)
			# somebody higher up than you: jump, and let go near the top
			if foe.y > s.y + .7 and skill() > .2:
				return {x = d.normalized().x, z = d.normalized().y, hold = not (ready and not s.on and s.vy < 2.5), jump = ready and s.on, held = true}
			return {x = d.normalized().x, z = d.normalized().y, hold = not ready}
	o.merge(toward(s, g0.x, g0.y, .3), true)
	# up onto a barrel when there is one in the way
	var ahead := floor_at(s.x + o.x * .8, s.z + o.z * .8)
	o.jump = s.on and ahead > s.y + .3 and ahead < s.y + 1.3
	o.held = true
	if ahead > s.y + 1.3:
		var side := Vector2(-o.z, o.x) * (1 if s.p.slot % 2 else -1)
		o.x = side.x
		o.z = side.y
	return o
