extends Arena
## Pub Golf. You are the ball. Everyone slides at once on a beer mat, three holes.
## Each hole costs you your strokes plus your place: 1 for first in, 4 for last. Lowest total wins.
var DRAG: float:
	get: return 6.5 * tu("drag")
var MOST_: float:
	get: return 17.5 * tu("power")
var PAR: float: ## seconds a hole can take
	get: return tu("par")
var HOLES: int:
	get: return int(tu("holes"))
const NTH := ["1st", "2nd", "3rd", "4th"]
const R := .55
## walls and water are [x0, x1, z0, z1]; spinners are [x, z, length, rate]; way is how the bots get round
const COURSE := [
	{name = "The Dogleg", tee = [-9.2, -3.2], hole = [8.8, 3.4], walls = [[-4.2, -3.2, -5.6, 1.6], [2.4, 3.4, -1.6, 5.6]], water = [], sand = [[-.4, 3.9, 1.7, 1.0], [6.6, -3.9, 1.5, .95]], spin = [], way = [[-6.0, 3.4], [-1.2, 3.2], [.2, -3.4], [6.2, -3.4], [8.8, 3.4]]},
	{name = "The Deep End", tee = [-9.2, 0], hole = [9.0, 0], walls = [[5.2, 5.9, -1.5, 1.5]], water = [[-3.4, 2.4, -2.0, 2.0]], sand = [[7.6, -2.8, 1.4, 1.0], [-7.0, -4.1, 1.3, .8]], spin = [[-5.6, -3.6, 1.5, 1.6], [4.0, 3.7, 1.4, -1.8]], way = [[-6.5, 3.6], [3.6, 3.7], [8.4, 3.0], [9.0, 0]]},
	{name = "Last Orders", tee = [-9.2, 3.6], hole = [0, 0], walls = [[-2.4, 2.4, -2.3, -1.7], [-2.4, -1.8, -2.3, 1.0], [1.8, 2.4, -2.3, 2.3], [-6.6, -5.9, -5.6, .4]], water = [[5.2, 8.4, -2.2, 2.2]], sand = [[-8.3, -2.8, 1.2, 1.2], [3.7, -3.9, 1.6, .9]], spin = [[-4.4, 3.2, 1.3, 2.0], [0, 3.9, 1.2, -2.4]], way = [[-4.3, .9], [-2.9, 2.6], [-1.0, 2.4], [0, 0]]},
]
var hole := 0
var walls := []
var pools := []
var spins := []
var sands := []          ## bunkers: [x, z, half width, half depth]
var cup := Vector2.ZERO
var clock := 0.0
var home := []
var flag: Node3D
var flip := 1.0
var over_ := false
var began := 0.0
var solo := false        ## one at a time
var up_ := -1            ## whose shot it is, one at a time
var turn_n := 0
var turn_t := 0.0        ## how long this turn has gone on
var rested := 0.0        ## how long everything has been still since the shot
var mouse_t := -9.0      ## when the mouse last moved: it aims until you touch the arrows

func _ready() -> void:
	jumps = false
	shoves = false
	bumps = false
	scene(25.6, 15.4, 17, 13.5, Vector3(0, .4, .9))
	_begin()

func _play() -> void:
	for s in S: s.merge({score = 0, card = "", shots = 0}, true)
	for k in HOLES:
		hole = k
		stands(k + 1, HOLES, "Hole")
		await deal()
		_build(k)
		if k:
			unsweep()
			phase = "count"
			Dress.say(top, COURSE[k].name)
			await wait(1.1)
			phase = "play"
			G.sfx("go")
		else: await countdown(COURSE[k].name)
		began = await N.meet("tee")
		live = true
		while not over_: await get_tree().process_frame
		live = false
		await wait(1.5)
		await N.meet("rest")
		if k < HOLES - 1: await sweep()
	var o := S.duplicate()
	o.sort_custom(func(a, b): return a.score < b.score if a.score != b.score else a.shots < b.shots if a.shots != b.shots else a.p.slot < b.p.slot)
	finish(o)

func _box(q: Array) -> Array: return q if flip > 0 else [q[0], q[1], -q[3], -q[2]]

func _build(k: int) -> void:
	level()
	home.clear()
	over_ = false
	up_ = -1
	clock = 0
	flip = [-1.0, 1.0].pick_random()
	var c: Dictionary = COURSE[k]
	Sets.links(W, k, cam)
	walls = c.walls.map(_box)
	pools = c.water.map(_box)
	sands = c.sand.map(func(q): return [q[0], q[1] * flip, q[2], q[3]])
	spins = c.spin.map(func(q): return {x = q[0], z = q[1] * flip, l = q[2], w = q[3] * flip, a = 0.0, n = null})
	cup = Vector2(c.hole[0], c.hole[1] * flip)
	_grass(c)
	for q in walls:
		var w: float = q[1] - q[0]
		var d: float = q[3] - q[2]
		var n := Kit.grp(W, (q[0] + q[1]) / 2, 0, (q[2] + q[3]) / 2)
		Kit.add(n, Kit.extrude(Kit.rrect(w, d, .22), .7), "tomato", Vector3(0, .35, 0), 1.0, {line = .003, rx = -PI / 2})
		Kit.add(n, Kit.extrude(Kit.rrect(w - .24, d - .24, .16), 0), Kit.flat("ff6a4a"), Vector3(0, .72, 0), 1.0, {line = 0.0, rx = -PI / 2})
		Kit.bake(n)
	for q in pools:
		var w: float = q[1] - q[0]
		var d: float = q[3] - q[2]
		flat(Kit.rrect(w + .5, d + .5, .8), "fff0d0", Vector3((q[0] + q[1]) / 2, .01, (q[2] + q[3]) / 2), .003, 0.0)
		flat(Kit.rrect(w, d, .6), "35c3c9", Vector3((q[0] + q[1]) / 2, .025, (q[2] + q[3]) / 2), 0.0, 0.0)
		for i in 3: flat(Kit.rrect(1.1, .16, .08), "9ff0ee", Vector3((q[0] + q[1]) / 2 + (i - 1) * w * .27, .035, (q[2] + q[3]) / 2 + (i % 2 - .5) * d * .4), 0.0, 0.0)
	for q in spins:
		q.n = Kit.grp(W, q.x, 0, q.z)
		# a post below the arm and a cap on top of it: nothing runs through anything
		Kit.add(q.n, Kit.lathe([[0, 0], [.42, 0], [.36, .34], [0, .34]], 24), "mustard", Vector3.ZERO, 1.0, {line = .003})
		Kit.add(q.n, Kit.lathe([[0, .765], [.46, .765], [.46, .95], [.36, 1.05], [0, 1.05]], 28), "mustard", Vector3.ZERO, 1.0, {line = .003})
		Kit.add(q.n, Kit.extrude(Kit.rrect(q.l * 2, .42, .2), .4), "cream", Vector3(0, .55, 0), 1.0, {line = .003, rx = -PI / 2})
		for d in [-1, 1]: Kit.add(q.n, Kit.extrude(Kit.rrect(.5, .43, .1), .41), Kit.flat("f03a22"), Vector3(d * (q.l - .4), .555, 0), 1.0, {line = 0.0, rx = -PI / 2})
		Kit.bake(q.n)
	flat(Kit.ell(.78, .78, 32), "fff0d0", Vector3(cup.x, .015, cup.y), 0.0, 0.0)
	flat(Kit.ell(.64, .64, 32), "2a1024", Vector3(cup.x, .03, cup.y), 0.0, 0.0)
	flag = Kit.grp(W, cup.x, 0, cup.y)
	Kit.stick(flag, Vector2.ZERO, Vector2(0, 2.7), .05, .05, "fff0d0")
	Props.cut(flag, Kit.poly([[0, 2.7], [1.3, 2.35], [0, 1.9]]), "tomato", Vector3.ZERO, .1, {inset = .04})
	for s in locals(): s.dots = []
	for s in locals(): for i in 10: s.dots.append(flat(Kit.ell(.14 - i * .007, .14 - i * .007, 14), "fff0d0", Vector3(0, -5, 0), .003, 0.0))
	var at_ := [0, 1, 2, 3]
	at_.shuffle()
	for i in 4:
		var s: Dictionary = S[i]
		s.merge({from_ = s.shots, charge = -1.0, rest_ = Vector2.ZERO, step = 0, wet = 0.0, mat = null, wait_ = randf_range(.3, .9), stuck_ = 0, shot_ = false, wet_n = s.get("wet_n", 0)}, true)
		s.g.mood = "idle"
		put(s, c.tee[0] + .2 * (i % 2), clampf(c.tee[1] * flip + (at_[i] - 1.5) * 1.25, -4.6, 4.6))
		s.rest_ = Vector2(s.x, s.z)
		s.dx = 1.0
		s.dz = 0.0
		s.mat = Kit.grp(W)
		Kit.add(s.mat, Kit.lathe([[0, 0], [R, 0], [R, .13], [0, .13]], 30), Kit.flat("fff0d0"), Vector3.ZERO, 1.0, {line = .003})
		Kit.add(s.mat, Kit.lathe([[0, .14], [R * .78, .14]], 30), Kit.flat(G.colour(s.p)), Vector3.ZERO, 1.0, {line = 0.0})
		Kit.bake(s.mat)

## The green itself: mown in stripes, with a paler fairway along the way round, a putting green, bunkers and flowers.
func _grass(c: Dictionary) -> void:
	var g := Kit.grp(W)
	var lay := func(p: PackedVector2Array, col, x: float, y: float, z: float, line := 0.0) -> Node3D: return Kit.add(g, Kit.extrude(p, 0), Kit.flat(col), Vector3(x, y, z), 1.0, {line = line, rx = -PI / 2})
	# mown up and down
	for i in 8: lay.call(Kit.rrect(1.42, 11.9, .3), "43994f", -9.94 + i * 2.84, -.008, 0)
	# the fairway: one smooth ribbon from the tee to the hole, mown the other way
	var way := Curve2D.new()
	var bends := PackedVector2Array()
	for q in [c.tee] + c.way: bends.append(Vector2(q[0], q[1] * flip))
	# round every corner off, and again, until there are none
	for k in 4:
		var soft := PackedVector2Array([bends[0]])
		for i in bends.size() - 1: soft.append_array([bends[i].lerp(bends[i + 1], .25), bends[i].lerp(bends[i + 1], .75)])
		soft.append(bends[-1])
		bends = soft
	for p in bends: way.add_point(p)
	var long := way.get_baked_length()
	var n := int(long / .2)
	var line := PackedVector2Array()
	for i in n + 1: line.append(way.sample_baked(long * i / n) * Vector2(1, -1))
	# worked out large and shrunk again, or the round corners come out as three straight cuts
	var band := func(r: float) -> Array: return Geometry2D.offset_polyline(Transform2D(0, Vector2(100, 100), 0, Vector2.ZERO) * line, r * 100, Geometry2D.JOIN_ROUND, Geometry2D.END_ROUND).map(func(q): return Transform2D(0, Vector2(.01, .01), 0, Vector2.ZERO) * q)
	var fair: Array = band.call(1.22)
	# a dark edge, a collar of longer grass, then the fairway itself
	for q in band.call(1.62): lay.call(q, "35824a", 0, -.005, 0)
	for q in band.call(1.54): lay.call(q, "55ae58", 0, -.003, 0)
	for q in fair: lay.call(q, "66bf60", 0, -.001, 0)
	# mown in a check: two lanes side by side, each light where the other is dark
	var blocks := maxi(4, roundi(long / 1.15))
	for i in blocks:
		for side in [-1, 1]:
			if (i + int(side > 0)) % 2: continue
			var a_ := PackedVector2Array()
			var b_ := PackedVector2Array()
			for k in 7:
				var u := long * (i + k / 6.0) / blocks
				var p := way.sample_baked(u)
				var d: Vector2 = (way.sample_baked(minf(long, u + .12)) - way.sample_baked(maxf(0, u - .12))).normalized().orthogonal() * float(side)
				a_.append(p * Vector2(1, -1))
				b_.append((p + d * 1.4) * Vector2(1, -1))
			b_.reverse()
			a_.append_array(b_)
			for f in fair: for q in Geometry2D.intersect_polygons(a_, f): lay.call(q, "84d672", 0, .002, 0)
	# the putting green, in rings
	for q in [[2.05, "3a8a48"], [1.95, "8ad476"], [1.45, "7cca6c"]]: lay.call(Kit.ell(q[0], q[0] * .92, 40), q[1], cup.x, .004 + (2.05 - q[0]) * .004, cup.y)
	for q in sands:
		var r := Sets.rng(int(q[0] * 10))
		var edge := func(s: float) -> PackedVector2Array:
			var p := PackedVector2Array()
			for i in 40:
				var a := i * TAU / 40
				p.append(Vector2(cos(a) * q[2], sin(a) * q[3]) * s * (1 + .1 * sin(a * 3 + q[0]) + .05 * sin(a * 5)))
			return p
		lay.call(edge.call(1.12), "2f7a3e", q[0], .008, q[1])
		lay.call(edge.call(1.0), "f7d58c", q[0], .011, q[1], .003)
		lay.call(edge.call(.78), "ffe6ac", q[0] + .08, .014, q[1] + .1)
		for i in 7: lay.call(Kit.ell(.05, .05, 8), "d9a85c", q[0] + r.randf_range(-.6, .6) * q[2], .017, q[1] + r.randf_range(-.6, .6) * q[3])
	# tufts and flowers in the rough, clear of everything
	var r := Sets.rng(hole * 7 + 3)
	var left := 26
	var grown := []
	for tries in 300:
		if left < 1: break
		var p := Vector2(r.randf_range(-10.6, 10.6), r.randf_range(-5.3, 5.3))
		if way.get_closest_point(p).distance_to(p) < 1.95 or p.distance_to(cup) < 2.3: continue
		if (walls + pools).any(func(q): return p.x > q[0] - .5 and p.x < q[1] + .5 and p.y > q[2] - .5 and p.y < q[3] + .5): continue
		if sands.any(func(q): return absf(p.x - q[0]) < q[2] + .5 and absf(p.y - q[1]) < q[3] + .5): continue
		if grown.any(func(q): return p.distance_to(q) < .7): continue
		grown.append(p)
		left -= 1
		if left % 3 == 0:
			for i in 5: lay.call(Kit.ell(.1, .1, 12), ["ffd35c", "ff8fb4", "fff0d0"][left / 3 % 3], p.x + cos(i * TAU / 5) * .13, .01, p.y + sin(i * TAU / 5) * .13)
			lay.call(Kit.ell(.07, .07, 10), "ff6a13", p.x, .014, p.y)
		else: lay.call(Kit.poly([[-.2, -.12], [.2, -.12], [.24, .18], [.08, .02], [0, .26], [-.08, .02], [-.24, .18]]), "2f7a3e", p.x, .01, p.y)
	Kit.bake(g)

func in_sand(s: Dictionary) -> bool: return sands.any(func(q): return pow((s.x - q[0]) / q[2], 2) + pow((s.z - q[1]) / q[3], 2) < 1)

func spot(s: Dictionary) -> Vector3: return Vector3(s.x, s.y + .15, s.z)

func _input(e: InputEvent) -> void:
	if e is InputEventMouseMotion and e.relative.length() > 1: mouse_t = N.clock()

## From you to where the mouse touches the grass.
func _toward_mouse(me_: Dictionary) -> Vector2:
	var m := get_viewport().get_mouse_position()
	var a := cam.project_ray_origin(m)
	var d := cam.project_ray_normal(m)
	if d.y > -.01: return Vector2.ZERO
	var p := a - d * (a.y / d.y)
	var v := Vector2(p.x - me_.x, p.z - me_.z)
	return v.normalized() if v.length() > .5 else Vector2.ZERO

func _power(s: Dictionary) -> float: return 1 - absf(fmod(s.charge * tu("meter") / .95, 2.0) - 1)

func _move(s: Dictionary, i: Dictionary) -> void:
	for k in ["stun", "safe", "cd", "punch", "lag"]: s[k] = maxf(0, s[k] - STEP)
	if s.done: return
	if s.wet > 0:
		# fell in. Back to where you last lay, a little later
		s.wet -= STEP
		if s.wet <= 0: put(s, s.rest_.x, s.rest_.y)
		return
	var v := Vector2(s.vx, s.vz)
	var slow := v.length() < .6
	if slow and s.on and live and (not solo or s.p.slot == up_ and not s.shot_):
		if s.charge < 0: s.rest_ = Vector2(s.x, s.z)
		var hold: bool = i.get("hold", false)
		if s.p.human and not G.auto:
			hold = holding_(s)
			var m := Vector2(i.get("x", 0.0), i.get("z", 0.0))
			var by_mouse := false
			if G.mouse(s.p):
				if m.length() > .3: mouse_t = -9.0
				elif N.clock() - mouse_t < 6:
					m = _toward_mouse(s)
					by_mouse = true
			if m.length() > .3:
				# an arrow keeps the line turning for as long as you hold it, slower while you hold for power
				var a := Vector2(s.dx, s.dz).angle()
				if by_mouse: a += clampf(angle_difference(a, m.angle()), -14 * STEP, 14 * STEP)
				else: a = turn_aim(s, a, (1.0 if s.charge >= 0 else 2.8) * tu("aim"), STEP)
				s.dx = cos(a)
				s.dz = sin(a)
			else: s.spin_ = 0
		else:
			s.dx = i.get("x", s.dx)
			s.dz = i.get("z", s.dz)
		if hold and s.cd <= 0: s.charge = maxf(0, s.charge) + STEP
		elif s.charge >= 0:
			var k: float = i.get("k", _power(s))
			s.charge = -1.0
			s.cd = .15
			v = Vector2(s.dx, s.dz).normalized() * lerpf(2.5, MOST_, k)
			s.shots += 1
			s.shot_ = true
			s.punch = .2
			s.g.pop(7)
			if s.p.human: G.sfx("whoosh", 1.3)
	elif not slow: s.charge = -1.0
	v = v.move_toward(Vector2.ZERO, DRAG * (1 + 1.6 * tu("sand") if in_sand(s) else 1.0) * STEP)
	s.x += v.x * STEP
	s.z += v.y * STEP
	var hit := 0.0
	if absf(s.x) > half.x + .35:
		s.x = signf(s.x) * (half.x + .35)
		hit = absf(v.x)
		v.x = -v.x * .78 * tu("wall")
	if absf(s.z) > half.y + .3:
		s.z = signf(s.z) * (half.y + .3)
		hit = absf(v.y)
		v.y = -v.y * .78 * tu("wall")
	for q in walls:
		var near := Vector2(clampf(s.x, q[0], q[1]), clampf(s.z, q[2], q[3]))
		var d := Vector2(s.x, s.z) - near
		if d.length() >= R or d.length() < .001: continue
		var n := d.normalized()
		s.x = near.x + n.x * R
		s.z = near.y + n.y * R
		if v.dot(n) < 0:
			hit = -v.dot(n)
			v = v.bounce(n) * .82 * tu("wall")
	for q in spins:
		var arm := Vector2.from_angle(-q.a)
		var d := Vector2(s.x - q.x, s.z - q.z)
		var along := clampf(d.dot(arm), -q.l, q.l)
		var gap := d - arm * along
		if gap.length() < R + .2 and gap.length() > .001:
			var n := gap.normalized()
			s.x += n.x * (R + .2 - gap.length())
			s.z += n.y * (R + .2 - gap.length())
			var push := maxf(3.0, absf(q.w * tu("spin") * along) * 2.4)
			v = v - n * minf(0, v.dot(n)) * 1.6 + n * push * .5
			hit = maxf(hit, 3)
	if hit > 2 and s.cd <= 0:
		s.cd = .08
		s.g.pop(-minf(8, hit * .6))
		G.sfx("step", 1.4)
	s.vx = v.x
	s.vz = v.y
	if not live: return
	for o in S:
		if o == s or o.done or not o.g.visible or o.wet > 0: continue
		var d := Vector2(o.x - s.x, o.z - s.z)
		if d.length() > R * 2 or d.length() < .001: continue
		var n := d.normalized()
		var into := (v - Vector2(o.vx, o.vz)).dot(n)
		s.x -= n.x * (R * 2 - d.length()) * .5
		s.z -= n.y * (R * 2 - d.length()) * .5
		if into > .8:
			s.vx -= n.x * into * .85
			s.vz -= n.y * into * .85
			var give: Vector2 = Vector2(o.vx, o.vz) + n * into * .95 * tu("bump")
			hurt(s, o, give.x, give.y, 0, 0, "bump")
	for q in pools:
		if s.x > q[0] and s.x < q[1] and s.z > q[2] and s.z < q[3]:
			s.wet = tu("wet")
			s.vx = 0.0
			s.vz = 0.0
			s.charge = -1.0
			N.req("wet", [s.p.slot, snappedf(s.x, .01), snappedf(s.z, .01)])
			return
	if Vector2(s.x, s.z).distance_to(cup) < .62 * tu("cup") and Vector2(s.vx, s.vz).length() < 12.5 * tu("cup"): ask("in%d" % s.p.slot, "in", [s.p.slot])

func tick() -> void:
	for q in spins:
		q.a = now * q.w * tu("spin")
		q.n.rotation.y = q.a
	if not live: return
	clock += STEP
	if not solo: Dress.say(top, COURSE[hole].name if clock > 2.5 else "Hold, then let go")
	if solo:
		_turns()
		return
	drain(PAR - clock, PAR)
	if N.boss and clock > PAR: N.tell("end")

## One at a time: the host passes the turn on once the ball, and anybody it knocked, has come to rest.
func _turns() -> void:
	if up_ >= 0:
		var s: Dictionary = S[up_]
		Dress.say(top, "Your shot" if you(s) else "%s's shot" % s.p.name)
		turn_t += STEP
		if not s.shot_ and not s.done: drain(tu("think") - turn_t, tu("think"))
		if N.drives(s.p) and not s.shot_ and turn_t > tu("think"):
			# too slow: it costs a stroke
			s.shots += 1
			s.shot_ = true
			s.charge = -1.0
	if not N.boss or over_: return
	if up_ < 0:
		_pass()
		return
	var u: Dictionary = S[up_]
	var played: bool = u.shot_ or strokes(u) > u.get("had_", 0) or u.done
	var still_ := S.all(func(q): return q.done or q.wet <= 0 and not q.mark & 1 and Vector2(q.vx, q.vz).length() < .4)
	rested = rested + STEP if played and still_ else 0.0
	if rested > .55 or turn_t > tu("think") + 9: _pass()

func _pass() -> void:
	rested = -9.0
	for i in range(1, 5):
		var k := (up_ + i) % 4
		if not S[k].done and strokes(S[k]) < int(tu("most")):
			N.tell("turn", [turn_n + 1, k])
			return
	N.tell("end")

func allow(n: String, a: Array) -> bool:
	match n:
		"in":
			if not live or S[a[0]].done: return false
			N.tell("in", a)
			if not solo and S.filter(func(s): return not s.done).size() < 2: N.tell("end")
			return false
		"wet": return live
	return super(n, a)

func on_ev(n: String, a: Array) -> void:
	if n == "hurt":
		var s: Dictionary = S[a[0]]
		if N.drives(s.p):
			s.vx = a[1]
			s.vz = a[2]
			s.charge = -1.0
		s.g.pop(-7)
		G.sfx("tick", 1.5)
		return
	match n:
		"turn":
			turn_n = a[0]
			up_ = a[1]
			turn_t = 0.0
			rested = 0.0
			S[up_].shot_ = false
			S[up_].had_ = strokes(S[up_])
			S[up_].wait_ = randf_range(.4, .8)
			S[up_].charge = -1.0
			if S[up_].p.human: G.sfx("pick")
		"wet":
			var s: Dictionary = S[a[0]]
			s.wet_n = s.get("wet_n", 0) + 1
			s.wet = maxf(s.wet, tu("wet"))
			var c := flat(Kit.star(11, 1.2, .7), "9ff0ee", Vector3(a[1], .06, a[2]), 0.0, 0.0)
			create_tween().tween_property(c, "scale", Vector3.ONE * .01, .7).from(Vector3.ONE)
			pop("Splash!", a[1], a[2], Color("7fe3d4"))
			G.sfx("splash")
		"in":
			var s: Dictionary = S[a[0]]
			if s.done: return
			s.done = true
			home.append(s)
			_add(s, home.size(), 0)
			G.sfx("coin", 1.1 if s.p.human else .8)
			G.sfx("ding", 1.0)
			s.g.pop(8)
			var tw := create_tween()
			tw.tween_property(flag, "scale:y", 1.0, .4).from(1.5).set_trans(Tween.TRANS_ELASTIC)
		"end":
			if over_: return
			# anyone still out scores by how close they got
			var l := S.filter(func(s): return not s.done)
			l.sort_custom(func(x, y): return Vector2(x.x, x.z).distance_to(cup) < Vector2(y.x, y.z).distance_to(cup))
			for i in l.size(): _add(l[i], home.size() + i + 1, int(tu("out")))
			if home: Dress.say(top, "%s was first in" % home[0].p.name)
			else: Dress.say(top, "Nobody made it")
			over_ = true

## What this hole cost them: strokes, plus their place, plus a bit more for never getting in.
func _add(s: Dictionary, place: int, more: int) -> void:
	var n := strokes(s)
	if more == 0: n = maxi(1, n)
	if solo:
		# no hurry, so no place to pay for
		s.score += n + more
		pop("In with %d!" % n if more == 0 else "%d + %d" % [n, more], cup.x if more == 0 else s.x, cup.y if more == 0 else s.z, G.loud(s.p))
		return
	s.score += n + place + more
	s.card = "%d stroke%s, %s" % [n, "" if n == 1 else "s", NTH[place - 1] if more == 0 else "not in"]
	pop("%s: %d + %d" % [NTH[place - 1], n, place] if more == 0 else "%d + %d + %d" % [n, place, more], cup.x if more == 0 else s.x, cup.y if more == 0 else s.z, G.loud(s.p))

func pack(s: Dictionary) -> Array:
	s.mark = (1 if s.wet > 0 else 0) + s.shots * 2
	return super(s)

## Strokes on this hole so far.
func strokes(s: Dictionary) -> int: return maxi(0, s.shots - s.get("from_", 0))

func _pose(s: Dictionary, dt: float) -> void:
	if not N.drives(s.p) and s.has("shots"): s.shots = maxi(s.shots, s.mark >> 1)
	if s.has("shots") and not s.done and live and not over_: s.card = "%d stroke%s" % [strokes(s), "" if strokes(s) == 1 else "s"]
	super(s, dt)
	s.g.walk = false
	s.g.air = Vector2(s.vx, s.vz).length() > 2 and phase == "play"
	if not s.has("mat") or not is_instance_valid(s.mat): return
	var gone: bool = s.done or (s.wet > 0 if N.drives(s.p) else s.mark & 1)
	s.mat.position = Vector3(s.g.position.x, .02, s.g.position.z)
	s.mat.visible = not gone
	s.shadow.visible = false
	s.g.visible = true
	if phase == "play" and gone:
		# down the hole, or under the water
		s.g.scale = s.g.scale.lerp(Vector3.ONE * .01, minf(1, dt * 12))
		if s.done: s.g.position = Vector3(cup.x, 0, cup.y)

func finish(o: Array) -> void:
	for i in 4:
		S[i].done = false
		S[i].wet = 0.0
		put(S[i], (i - 1.5) * 3.2, 3.6)
	super(o)

func _process(dt: float) -> void:
	super(dt)
	if not W: return
	for s in locals():
		if not s.has("dots"): continue
		var on_: bool = live and not s.done and s.wet <= 0 and Vector2(s.vx, s.vz).length() < .6 and not G.auto and (not solo or s.p.slot == up_ and not s.shot_)
		var v := Vector2(s.dx, s.dz).normalized()
		# the line fills up as your power does
		var k: float = _power(s) * s.dots.size() if s.get("charge", -1.0) >= 0 else 0.0
		for i in s.dots.size():
			if not is_instance_valid(s.dots[i]): continue
			s.dots[i].visible = on_
			var full := clampf(k - i, 0, 1)
			s.dots[i].material_override = Kit.flat(["ffb81c", "ff9a1c", "ff7a1c", "f03a22"][mini(3, i * 4 / s.dots.size())] if full > .5 else "fff0d0")
			s.dots[i].scale = Vector3.ONE * (1 + .7 * full)
			s.dots[i].position = Vector3(s.x + v.x * (.95 + i * .62), .06, s.z + v.y * (.95 + i * .62))

func extra() -> void:
	# how many strokes each has taken, on a little tag beside them
	for s in S:
		if phase != "play" or s.done or s.get("wet", 0.0) > 0 or s.mark & 1 or not s.has("mat") or strokes(s) < 1: continue
		var a := at(s.g.position + Vector3(.8, .55, 0))
		UI.cut(ui, Rect2(a - Vector2(15, 17), Vector2(34, 34)), G.colour(s.p), s.p.slot, 3)
		UI.text(ui, str(strokes(s)), a + Vector2(2, 0), 25, UI.INK)
	if solo and up_ >= 0 and live and not S[up_].done and not S[up_].p.human: pointer(at(spot(S[up_]) + Vector3(0, 2.1, 0)) + Vector2(0, sin(now * 6) * 3), S[up_], G.colour(S[up_].p))

func _clear(a: Vector2, b: Vector2) -> bool:
	var n := int(a.distance_to(b) / .3) + 1
	for i in n + 1:
		var p := a.lerp(b, float(i) / n)
		for q in walls: if p.x > q[0] - R and p.x < q[1] + R and p.y > q[2] - R and p.y < q[3] + R: return false
		for q in pools: if p.x > q[0] - .3 and p.x < q[1] + .3 and p.y > q[2] - .3 and p.y < q[3] + .3: return false
	return true

func think(s: Dictionary) -> Dictionary:
	if Vector2(s.vx, s.vz).length() > .6: return {}
	s.wait_ -= STEP
	if s.wait_ > 0: return {}
	if s.charge < 0:
		# aim at the furthest point of the route you can see
		var p := Vector2(s.x, s.z)
		var way: Array = COURSE[hole].way
		var goal := Vector2(way[0][0], way[0][1] * flip)
		var far := 99.0
		for w in way:
			var q := Vector2(w[0], w[1] * flip)
			if p.distance_to(q) > .9 and _clear(p, q): goal = q
			far = minf(far, p.distance_to(q))
		var d := goal - p
		var miss: float = [.16, .1, .055][G.opt.bots]
		s.stuck_ += 1
		var a := d.angle() + randfn(0, miss) + (randfn(0, .7) if s.stuck_ % 9 == 8 else 0.0)
		var v := sqrt(2 * DRAG * (d.length() + (.7 if goal.distance_to(cup) < .1 else 0.0))) * (1 + randfn(0, miss))
		s.shot = [cos(a), sin(a), clampf((v - 2.5) / (MOST_ - 2.5), .02, 1)]
		s.charge = 0.0
	if s.charge < .25 + s.shot[2] * .5: return {x = s.shot[0], z = s.shot[1], hold = true}
	s.wait_ = randf_range(.25, .7) * (1.6 - skill() * .8)
	return {x = s.shot[0], z = s.shot[1], hold = false, k = s.shot[2]}
