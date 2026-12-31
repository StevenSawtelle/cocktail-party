extends Duel
## Bar Top Sumo. Two of them on one round table. It tips toward whoever is further out, and every few seconds a leg goes
## and the edge falls off. Shove the other one over. First to two.
const SIZES := [4.7, 3.7, 2.8, 2.1]
const FLOOR := -3.4
var tray: Node3D
var ringed := []          ## the rings of the table, outside first
var R := 4.7
var level_ := 0           ## how many rings have gone
var tip_ := Vector2.ZERO
var tip_v := Vector2.ZERO
var tip_to := Vector2.ZERO
var jolt := Vector2.ZERO
var fell := -1            ## the side that went over
var clock := 0.0
var on_top := false       ## they can move
var warn := 0.0

func _ready() -> void:
	spots = [Vector2(-2.4, 0), Vector2(2.4, 0), Vector2(-7.6, 2.3), Vector2(7.6, 2.3)]
	opener = "Shove them off"
	jeer_line = ["Throw a peanut", "Tip the table against whoever you did not back"]
	big_ = 1.45
	close_up(17.5, 10.4, Vector3(0, .1, .9))
	shoves = true
	jumps = true
	grip = 30.0
	rub = 9.0
	run = 5.4
	_begin()

func room_() -> void:
	Rooms.aloft(W)
	tray = null

func reset_() -> void:
	need = 2
	on_top = false
	_table()

func _table() -> void:
	if tray and is_instance_valid(tray): tray.queue_free()
	tray = Kit.grp(W)
	ringed = []
	level_ = 0
	R = SIZES[0]
	fell = -1
	clock = 0.0
	tip_ = Vector2.ZERO
	tip_v = Vector2.ZERO
	jolt = Vector2.ZERO
	warn = 0.0
	var cols := ["f03a22", "ff8a1f", "ffb81c", "fff0d0"]
	for i in 4:
		var n := Kit.grp(tray)
		var a: float = SIZES[i]
		var b: float = SIZES[i + 1] if i < 3 else 0.0
		# each ring is a board of its own, so when one goes the next has a clean edge
		Kit.add(n, Kit.lathe([[b + .012, -.34], [a - .07, -.34], [a, -.27], [a, -.03], [a - .04, 0], [b + .012, 0], [b + .012, -.34]] if b > 0 else [[0, -.34], [a - .07, -.34], [a, -.27], [a, -.03], [a - .04, 0], [0, 0]], 60), Kit.flat(cols[i]), Vector3.ZERO, 1.0, {line = .0034 if i == 0 else .0024})
		Kit.bake(n)
		ringed.append(n)
	Places.lay(ringed[3], Kit.star(5, 1.1, .5), "f03a22", 0, .012, 0)
	# one stout leg down the middle that never goes
	Kit.add(W if false else tray, Kit.lathe([[0, FLOOR], [1.5, FLOOR], [1.4, FLOOR + .2], [.4, FLOOR + .5], [.34, -.36], [0, -.36]], 32), Kit.flat("0b4a58"), Vector3.ZERO, 1.0, {line = .0034})

func bout() -> int:
	while pips.max() < 2:
		await _bout_()
		if pips.max() < 2:
			await wait(.2)
			await N.meet("again")
			_table()
			_places()
	return 0 if pips[0] > pips[1] else 1

func _places() -> void:
	super()
	for s in watchers():
		s.y = FLOOR
		s.qy = FLOOR
	for i in 2: two[i].merge({still = false, dx = 1.0 if i == 0 else -1.0, dz = 0.0, on = true, T = Vector2.ZERO, lag = 0.0}, true)

func _bout_() -> void:
	for s in two: s.still = false
	Dress.say(top, "Shove them off")
	await N.meet("top")
	clock = 0.0
	on_top = true
	while fell < 0: await get_tree().process_frame
	on_top = false
	var w := 1 - fell
	pips[w] += 1
	two[w].g.mood = "happy"
	two[w].vx = 0.0
	two[w].vz = 0.0
	Dress.say(top, "%s stay%s up" % [name_(two[w]), "" if you(two[w]) else "s"])
	G.sfx("sad", 1.3)
	pop("Timber!", two[1 - w].x, two[1 - w].z, Color("ff8d74"))
	await wait(1.25)
	two[w].g.mood = "idle"

func pack(s: Dictionary) -> Array: return walk_pack(s)
func _ghost(s: Dictionary, dt: float) -> void: if s in two: walk_ghost(s, dt)

func grounded(s: Dictionary) -> bool: return s.y > -.6 and Vector2(s.x, s.z).length() < R + .12

func _move(s: Dictionary, i: Dictionary) -> void:
	if s not in two: return
	super(s, i if on_top else {})
	s.x = clampf(s.x, -8.5, 8.5)

func tick() -> void:
	super()
	if not tray or not is_instance_valid(tray): return
	if not on_top and fell < 0: return
	clock += STEP
	if N.boss:
		var sum := Vector2.ZERO
		for s in two: if s.g.visible and s.y > -.5: sum += Vector2(s.x, s.z) * (1.5 if s.on else .5)
		jolt = jolt.move_toward(Vector2.ZERO, STEP * .32)
		var goal := (sum * .03 * tu("tilt") * (1 + clock * .05) + jolt).limit_length(.23)
		tip_v += ((goal - tip_) * 16 - tip_v * 4.6) * STEP
		tip_ = (tip_ + tip_v * STEP).limit_length(.25)
		if fell < 0 and level_ < 3 and clock > tu("leg") * (level_ + 1): ask("leg%d" % level_, "leg", [level_])
	else: tip_ = tip_.lerp(tip_to, minf(1, STEP * 14))
	warn = clampf(1 - (tu("leg") * (level_ + 1) - clock) / 1.2, 0, 1) if level_ < 3 else 0.0
	for s in two:
		if not N.drives(s.p) or not s.g.visible: continue
		if s.on:
			s.vx += tip_.x * 27 * STEP
			s.vz += tip_.y * 27 * STEP
			if Vector2(s.x, s.z).length() > R + .12: s.on = false
		# clear of the table on the way down
		var r_ := Vector2(s.x, s.z)
		if s.y < -.3 and r_.length() < SIZES[level_] + .7:
			r_ = (r_ if r_.length() > .1 else Vector2(0, 1)).normalized() * (SIZES[level_] + .7)
			s.x = r_.x
			s.z = r_.y
		if s.y < -1.3 and fell < 0: ask("fall%d" % s.p.slot, "fall", [side_in(s), pips[0] + pips[1]])
		if s.y < FLOOR + .02 and s.vy < 0:
			# down on the carpet, dizzy, but in one piece
			s.y = FLOOR
			s.vy = 0.0
			s.vx = move_toward(s.vx, 0, STEP * 30)
			s.vz = move_toward(s.vz, 0, STEP * 30)
			s.stun = .3

func world() -> Array: return [tip_]
func on_world(_t: float, a: Array) -> void: tip_to = a[0]

func allow(n: String, a: Array) -> bool:
	match n:
		"fall": return fell < 0 and on_top and a[1] == pips[0] + pips[1]
		"leg": return level_ == a[0] and fell < 0
	return super(n, a)

func on_ev(n: String, a: Array) -> void:
	super(n, a)
	match n:
		"fall": if fell < 0: fell = a[0]
		"leg":
			if ringed.size() <= level_ or not is_instance_valid(ringed[level_]): return
			var q: Node3D = ringed[level_]
			level_ += 1
			R = SIZES[level_]
			G.sfx("crack", .8)
			kick(.2)
			var tw := q.create_tween().set_parallel()
			tw.tween_property(q, "position:y", FLOOR + .36, .5).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
			tw.chain().tween_callback(func(): G.sfx("land"))
			tw.tween_property(q, "scale", Vector3.ONE * .02, .3).set_delay(.1)
			tw.chain().tween_callback(q.hide)

func may_jeer() -> bool: return on_top and fell < 0
func heckle(by: Dictionary, side: int) -> void:
	var s: Dictionary = two[side]
	var to := Vector2(s.x, s.z)
	lob(by, spot(s) + Vector3(0, .8, 0), func(n): Kit.add(n, Kit.extrude(Kit.bez(-.4, 0, [[-.4, .3, -.1, .24, 0, .14], [.1, .3, .4, .28, .4, 0], [.4, -.3, .1, -.22, 0, -.12], [-.1, -.26, -.4, -.24, -.4, 0]]), .26), Kit.flat("e8a45a"), Vector3.ZERO, 1.0, {line = .003}), func():
		jolt = (to.normalized() if to.length() > .4 else Vector2(-1 if side == 0 else 1, 0)) * .27
		s.g.pop(-7)
		G.sfx("hit", 1.4)
		kick(.12))

func spot(s: Dictionary) -> Vector3:
	if not tray or not is_instance_valid(tray) or s not in two or s.y < -.4: return super(s)
	return tray.basis * Vector3(s.x, 0, s.z) + Vector3(0, s.y, 0)

func _process(dt: float) -> void:
	if tray and is_instance_valid(tray): tray.rotation = Vector3(tip_.y, 0, -tip_.x)
	super(dt)
	if not tray or not is_instance_valid(tray): return
	# the ring that is about to go shivers first
	for i in ringed.size(): if i == level_ and is_instance_valid(ringed[i]): ringed[i].position.x = sin(now * 60) * .05 * warn
	for s in two:
		if s.y < -.4:
			# their shade waits for them on the carpet
			s.shadow.position = Vector3(s.x, FLOOR + .02, s.z)
			s.shadow.visible = true
	for s in watchers(): s.shadow.position = Vector3(s.x, FLOOR + .02, s.z); s.shadow.visible = true

func think(s: Dictionary) -> Dictionary:
	if s not in two: return {}
	var o: Dictionary = two[1 - side_in(s)]
	var a := Vector2(s.x, s.z)
	var b := Vector2(o.x, o.z)
	if s.lag <= 0:
		s.lag = randf_range(.12, .34) * (1.5 - skill() * .8)
		# get inside them, then push outward. Near the edge yourself: come back in first
		s.T = b * (.55 if b.length() > .8 else 1.0) + Vector2(randf_range(-.7, .7), randf_range(-.7, .7)) * (1.5 - skill())
		if a.length() > R - .8 or tip_.dot(a) > .35: s.T = -a * .3
		elif a.distance_to(b) < 1.7 and a.length() < b.length() + .3: s.T = b
	var r := toward(s, s.T.x, s.T.y, .2)
	r.act = shove_near(s, .03 + .05 * skill())
	return r
