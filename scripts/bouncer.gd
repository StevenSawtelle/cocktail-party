extends Arena
## Bouncer. One guards the door with a torch, three sneak past in the dark.
## On the bouncer's own screen the room is dark: people and boxes only show up in the torch light, straight ahead.
## A box in the beam could be anything. Touching someone throws them out. Everyone has a turn on the door.
var TURN: float:
	get: return tu("time")
const HOME := -7.6
const ROPE := 7.2
var LONG: float:
	get: return tu("long")
var WIDE: float:
	get: return .4 * tu("beam")
var TOUCH: float: ## this close and you are caught
	get: return 1.2 * tu("touch")
const NEAR := 1.7       ## boxes this close can be felt in the dark
var guard := {}
var clock := 0.0
var turn := 0
var beam: Node3D
var boxes := []
var at_door := 0.0

func _ready() -> void:
	jumps = false
	bumps = false
	scene(24.6, 14.4, 15, 17, Vector3(0, .6, .7))
	_begin()

func _play() -> void:
	for s in S: s.merge({score = 0, card = "", ins = 0, grabs = 0}, true)
	# with more than one of you on one screen none can be the bouncer: the others would see everything the bouncer must not
	var on_door := range(4)
	if G.duo:
		on_door = range(4).filter(func(i): return not G.players[i].human)
		if on_door.is_empty(): on_door = range(4)
		while on_door.size() < 4: on_door += on_door
	for k in 4:
		turn = k
		stands(k + 1, 4)
		await deal()
		_build(on_door[k])
		if k: unsweep()
		await versus(["The Bouncer", "The Gatecrashers"], ["Touch them and they are out", "Sneak in while they look away"], 2.6 if k == 0 else 1.7)
		if k == 0: await countdown("One guards the door")
		phase = "count"
		Dress.say(top, "You guard the door" if guard == me else "%s guards the door" % guard.p.name)
		await wait(1.3)
		phase = "play"
		G.sfx("go")
		await N.meet("open")
		live = true
		while live: await get_tree().process_frame
		await wait(.9)
		await N.meet("shut")
		if k < 3: await sweep()
	var o := S.duplicate()
	o.sort_custom(func(a, b): return a.score > b.score if a.score != b.score else a.grabs > b.grabs)
	finish(o)

func _build(k: int) -> void:
	level()
	clock = 0
	guard = S[k]
	stand_alone(k)
	var dark := guard == me
	var g := Places.door(W, cam, dark)
	var on := Kit.sheets(g, true)
	for q in [[HOME - 2.4, "0f8f89"], [ROPE + 2.3, "ff8a1f"]]:
		for p in Kit.inside(on, Sets.slab(q[0] - 2, -6.2, q[0] + 2, 6.2), Vector2(q[0], 0), .02): Kit.add(g, Kit.extrude(p, 0), Kit.flat(q[1]), Vector3(0, .02, 0), 1.0, {line = 0.0, rx = -PI / 2})
	# the way in
	for z in [-1, 1]:
		Kit.add(g, Kit.cyl(.12, .16, 1.5, 12), "brass", Vector3(ROPE + .35, .75, z * 2.6), 1.0, {line = .003})
		Kit.add(g, Kit.cyl(.12, .16, 1.5, 12), "brass", Vector3(ROPE + .35, .75, z * 5.8), 1.0, {line = .003})
		Kit.add(g, Kit.extrude(Kit.rrect(.16, 3.2, .06), .16), "cherry", Vector3(ROPE + .35, 1.2, z * 4.2), 1.0, {line = .003, rx = -PI / 2})
	var l := Letters.write(g, "VIP", "deco", 3.2, 1.7, "fff0d0", Vector3(ROPE + 2.2, .03, 0), {own = true})
	l.rotation.x = -PI / 2
	boxes.clear()
	for i in int(tu("boxes")):
		for t in 30:
			var p := Vector2(randf_range(-5.4, 5.6), randf_range(-4.6, 4.8))
			if boxes.all(func(b): return Vector2(b.x, b.z).distance_to(p) > 2.5):
				var b := {x = p.x, z = p.y, r = .62, n = _box(W)}
				boxes.append(b)
				rocks.append(b)
				b.n.position = Vector3(p.x, 0, p.y)
				break
	beam = Kit.grp(W)
	var fan := [[0, 0]]
	for a in 13: fan.append([cos((a - 6) / 6.0 * WIDE) * LONG, sin((a - 6) / 6.0 * WIDE) * LONG])
	Kit.add(beam, Kit.extrude(Kit.poly(fan), 0), Kit.flat("ffd84a", .5 if dark else .42), Vector3(0, .05, 0), 1.0, {line = 0.0, rx = -PI / 2})
	var n := 0
	for s in S:
		s.g.mood = "idle"
		s.merge({box = _box(W), lane = randf_range(-4.5, 4.5)}, true)
		s.box.visible = false
		if s == guard:
			put(s, 5.5, 0)
			s.merge({big = 1.5, fast = 1.04, dx = -1.0, dz = 0.0}, true)
		else:
			put(s, HOME - 2.0, -3.4 + n * 3.4)
			s.merge({dx = 1.0, dz = 0.0}, true)
			n += 1

func _box(par: Node) -> Node3D:
	var n := Kit.grp(par)
	Kit.add(n, Kit.extrude(Kit.rrect(1.3, 1.2, .05), 1.2), "f2a65a", Vector3(0, .6, 0), 1.0, {line = .003})
	Kit.paper(n, Kit.poly([[-.12, -.55], [.12, -.55], [.12, .55], [-.12, .55]]), "c4602a", Vector3(0, .6, .62))
	Kit.add(n, Kit.extrude(Kit.poly([[-.65, -.12], [.65, -.12], [.65, .12], [-.65, .12]]), 0), Kit.flat("c4602a"), Vector3(0, 1.215, 0), 1.0, {line = 0.0, rx = -PI / 2})
	Kit.bake(n)
	return n

func _lit(s: Dictionary) -> bool:
	var d := Vector2(s.x - guard.x, s.z - guard.z)
	return d.length() < LONG and absf(Vector2(guard.dx, guard.dz).angle_to(d)) < WIDE

## Real boxes and hiding places follow exactly the same rule, so neither gives itself away.
func _box_lit(s: Dictionary) -> bool: return _lit(s) or Vector2(s.x - guard.x, s.z - guard.z).length() < NEAR

func _move(s: Dictionary, i: Dictionary) -> void:
	if s != guard: s.fast = tu("boxed") if s.mark == 1 else tu("sneak")
	else: s.fast = tu("guard")
	super(s, i)
	if s == guard: s.x = clampf(s.x, HOME + .6, ROPE - .5)
	elif absf(s.z) > 2.2 and s.x > ROPE - .1 and s.x < ROPE + .8: s.x = ROPE - .1
	if s != guard and s.mark == 1:
		# two boxes never stand inside each other: whichever is yours shuffles clear
		for o in boxes + S.filter(func(q): return q != s and q != guard and q.mark == 1):
			var d := Vector2(s.x - o.x, s.z - o.z)
			var gap := Vector2(1.42, 1.32) - d.abs()
			if gap.x <= 0 or gap.y <= 0: continue
			if gap.x < gap.y: s.x += (1.0 if d.x > 0 or d.x == 0 and s.p.slot % 2 else -1.0) * minf(gap.x, 8 * STEP)
			else: s.z += (1.0 if d.y > 0 or d.y == 0 and s.p.slot % 2 else -1.0) * minf(gap.y, 8 * STEP)
		s.x = clampf(s.x, -half.x, half.x)
		s.z = clampf(s.z, -half.y, half.y)
	if live and s != guard and s.x > ROPE + 1 and s.stun <= 0: ask("in%d" % s.p.slot, "in", [s.p.slot])

func act(s: Dictionary) -> void:
	if s.cd > 0: return
	if s != guard:
		s.cd = .25
		s.mark = 0 if s.mark == 1 else 1
		G.sfx("pick", .8)
		return

func tick() -> void:
	if not live: return
	clock += STEP
	if N.drives(guard.p):
		for o in S:
			if o != guard and o.x > HOME and N.clock() > o.ref and Vector2(o.x - guard.x, o.z - guard.z).length() < TOUCH: ask("grab%d" % o.p.slot, "grab", [o.p.slot, turn])
	Dress.say(top, "%s on the door" % ["You are" if guard == me else guard.p.name + " is"])
	drain(TURN - clock, TURN)
	if N.boss and clock >= TURN: N.tell("time", [turn])

func allow(n: String, a: Array) -> bool:
	match n:
		"in": return live and N.clock() > S[a[0]].ref
		"grab": return live and a[1] == turn and N.clock() > S[a[0]].ref
	return super(n, a)

func _back(s: Dictionary) -> void:
	s.ref = N.clock() + tu("back")
	s.mark = 0
	if N.drives(s.p):
		put(s, HOME - 2.0, randf_range(-4, 4))
		s.stun = tu("back") - .7
		s.lane = randf_range(-4.5, 4.5)

func on_ev(n: String, a: Array) -> void:
	super(n, a)
	match n:
		"in":
			var s: Dictionary = S[a[0]]
			var n_ := int(tu("late")) if clock > TURN - 6 else int(tu("in_"))
			s.score += n_
			s.ins += 1
			_note(s)
			G.sfx("coin")
			pop("%s is in! +%d" % [s.p.name, n_], ROPE + 1.6, s.z, G.loud(s.p))
			_back(s)
		"grab":
			var s: Dictionary = S[a[0]]
			guard.score += 2 if locals().size() == 2 else 1
			guard.grabs += 1
			guard.punch = .25
			_note(guard)
			G.sfx("lose", 1.2)
			pop("Found you!" if s.mark == 1 else "Out you go!", s.x, s.z, Color("ff8d74"))
			_back(s)
		"time":
			if not live or a[0] != turn: return
			live = false
			G.sfx("go", .7)
			Dress.say(top, "Doors shut")

func _note(s: Dictionary) -> void: s.card = "In %d, caught %d" % [s.ins, s.grabs]

func finish(order: Array) -> void:
	# everyone had a turn on the door, so this one is scored one by one
	tabs = ["", ""]
	one = -1
	guard = {}
	beam.visible = false
	for s in S: s.merge({mark = 0, big = 1.0}, true)
	super(order)

func _pose(s: Dictionary, dt: float) -> void:
	super(s, dt)
	if not s.has("box") or not is_instance_valid(s.box): return
	var blind: bool = guard == me and s != me and live
	var hid: bool = blind and not _lit(s)
	s.box.visible = s.mark == 1 and (not blind or _box_lit(s))
	s.box.position = Vector3(s.x, .04 * absf(sin(now * 14)) if Vector2(s.vx, s.vz).length() > .5 else 0.0, s.z)
	if s.mark == 1 or hid:
		s.g.position.y = -60
		s.shadow.visible = false

func _process(dt: float) -> void:
	super(dt)
	if not W or guard.is_empty() or not is_instance_valid(beam): return
	for b in boxes: b.n.visible = guard != me or not live or _box_lit(b)
	beam.position = Vector3(guard.x, 0, guard.z)
	beam.rotation.y = lerp_angle(beam.rotation.y, -Vector2(guard.dx, guard.dz).angle(), minf(1, dt * 14))

func extra() -> void:
	for s in locals():
		if not guard or guard == s or s.mark != 1 or phase != "play": continue
		var a := at(Vector3(s.x, 1.9, s.z))
		ui.draw_colored_polygon(PackedVector2Array([a + Vector2(-12, -14), a + Vector2(12, -14), a + Vector2(0, 5)]), G.colour(s.p))

func arrow(s: Dictionary, c: Color) -> void: if s.mark != 1: super(s, c)

func think(s: Dictionary) -> Dictionary:
	if s == guard:
		# chase what the torch finds, otherwise sweep the room
		var best := {}
		var far := 99.0
		for o in S:
			if o == s or o.x < HOME + .4 or o.x > ROPE + .4 or not _lit(o): continue
			if o.mark == 1 and Vector2(o.vx, o.vz).length() < .4 and s.get("sure", -1) != o.p.slot: continue
			var d := Vector2(o.x - s.x, o.z - s.z).length()
			if d < far:
				far = d
				best = o
		if best:
			s.sure = best.p.slot
			s.seen = N.clock()
			var r := toward(s, best.x + best.vx * .15, best.z + best.vz * .15, .1)
			return r
		s.sure = -1
		if s.lag <= 0 or Vector2(s.T.x - s.x, s.T.y - s.z).length() < .7:
			s.lag = randf_range(.8, 1.7)
			s.T = Vector2(randf_range(-1, 6), randf_range(-4.4, 4.6))
			# now and then, go and check a box in the beam. It might be somebody
			var odd := boxes.filter(_lit) + S.filter(func(o): return o != s and o.mark == 1 and o.x > HOME + .4 and _lit(o))
			if odd and randf() < .3 + .3 * skill():
				var q: Dictionary = odd.pick_random()
				s.T = Vector2(q.x, q.z)
				s.lag = 1.6
		return toward(s, s.T.x, s.T.y, .3)
	var d := Vector2(s.x - guard.x, s.z - guard.z)
	var risky: bool = s.x > HOME and _lit(s) and d.length() < LONG and d.length() > 2.0
	var o := {}
	if s.lag <= 0:
		s.lag = randf_range(.2, .5) * (1.5 - skill() * .7)
		s.want = 1 if risky and randf() < .75 else 0
	if s.get("want", 0) != s.mark: o.act = true
	if s.mark == 1: return o
	if s.x < HOME - .4 and guard.x < -2: return o
	# keep to the side the bouncer is not on
	if s.x < 4 and absf(guard.z - s.lane) < 2 and randf() < .02: s.lane = clampf(-signf(guard.z) * randf_range(2.5, 4.8), -4.8, 4.8)
	var r := toward(s, minf(s.x + 3, ROPE - .8) if s.x < 5.2 or absf(s.z) > 1.8 else 10.0, s.lane if s.x < 4 else clampf(s.z, -1.2, 1.2), .1)
	o.merge(r)
	return o

func controls() -> Array: return [KEY_MOVE] if guard and guard == me else super()
