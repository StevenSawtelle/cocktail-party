extends Table
## Tipsy Tower. Take turns dropping a shot on the stack. It leans, rocks and falls for real. Topple it and you are out.
var SWING: float: ## how far the glass travels each way
	get: return 2.5 * tu("wide")
const BASE := .5         ## half widths of a glass
const TOP := .66
const H := 1.05
const PULL := 2.3        ## gravity, compared with real life
const DROP := 2.1        ## how far above the stack it hangs
const LOOSE := 8         ## glasses at the top that are free to move. Below that they only move if they would tip
const BEHIND := .12      ## guests watch this far in the past, so it always moves smoothly
var W2: Node3D           ## the glasses
var tower := []          ## {n, b, live, x, rest}
var lift := 0.0
var hang: Node3D
var hx := 0.0
var u := 0.0
var swinging := false
var outs := []
var scenery: Node3D
var quick := 0.0          ## every perfect drop speeds it up a little more, for good
var page_ := 0           ## which tower this is
var film := []           ## what the host has told us: [time, page, poses]
var drops := 0           ## glasses dropped so far. The swing only ever gets faster
var perfect := false      ## tests only: every bot has steady hands
var fell := 0.0          ## when the newest glass was let go

func _ready() -> void:
	shoves = false
	jumps = false
	scene(20.5, 12.6, 5.6, 21, Vector3(0, 3.6, 0))
	tags = false
	_begin()

func _play() -> void:
	await deal()
	level()
	outs.clear()
	turn_ = -1
	lift = 0
	drops = 0
	quick = 0.0
	W2 = null
	_room()
	_fresh()
	for i in 4:
		put(S[i], [-8.3, -5.6, 5.6, 8.3][i], 0)
		S[i].merge({still = true, score = 0, card = "", dx = .6 if i < 2 else -.6, dz = .8, drop_ = -1.0}, true)
		S[i].g.mood = "idle"
	var who := randi() % 4
	await countdown("Do not topple it")
	live = true
	while outs.size() < 3:
		while S[who] in outs: who = (who + 1) % 4
		await _turn(S[who])
		who = (who + 1) % 4
	live = false
	turn_ = -1
	for s in S: s.drop_ = -1.0
	var l := outs.duplicate()
	l.reverse()
	finish(S.filter(func(s): return not s in outs) + l)

func _room() -> void:
	var g := Kit.grp(W)
	Sets.sky(g, W)
	# it can go as high as you can stack it
	Kit.paper(g, Kit.poly([[-40, 59], [40, 59], [40, 400], [-40, 400]]), "5a2468", Vector3(0, 0, -9))
	Sets.stars(Sets.mover(W), Rect2(-13, 26, 26, 60), -8.6, 90, "ffe9a8", 1.5)
	# a round table to build on
	Kit.add(g, Kit.lathe([[0, -6], [.5, -6], [.4, -.6], [0, -.6]], 24), "mustard", Vector3.ZERO, 1.0, {line = .003})
	Kit.add(g, Kit.lathe([[0, -.6], [2.3, -.6], [2.4, -.3], [2.3, 0], [0, 0]], 48), "orange", Vector3.ZERO, 1.0, {line = .003})
	Kit.bake(g)
	# everyone rides up beside it on a window cleaner's plank
	scenery = Kit.grp(W)
	for d in [-1, 1]:
		Props.cut(scenery, Kit.poly([[-2.6, -.4], [2.6, -.36], [2.65, 0], [-2.65, .02]]), "wood", Vector3(d * 6.95, 0, 0), 1.2, {inset = .05})
		for e in [-1, 1]: Kit.stick(scenery, Vector2(d * 6.95 + e * 2.45, 0), Vector2(d * 6.95 + e * 2.45, 24), .04, .04, "2a1024", -.4)
	Kit.bake(scenery)
	if N.boss:
		var t := StaticBody3D.new()
		var c := CollisionShape3D.new()
		var q := BoxShape3D.new()
		q.size = Vector3(4.6, .6, 4)
		c.shape = q
		c.position.y = -.3
		t.add_child(c)
		t.physics_material_override = _grip()
		W.add_child(t)

func _grip() -> PhysicsMaterial:
	var m := PhysicsMaterial.new()
	m.friction = .85 * tu("grip")
	m.bounce = 0.0
	return m

func _fresh() -> void:
	if is_instance_valid(W2): W2.queue_free()
	W2 = Kit.grp(W)
	tower.clear()
	film.clear()
	page_ += 1

## Only the referee's computer works out the physics. Everyone else watches the same fall.
func _body(p: Vector3) -> RigidBody3D:
	var b := RigidBody3D.new()
	var c := CollisionShape3D.new()
	var q := ConvexPolygonShape3D.new()
	var pts := PackedVector3Array()
	for z in [-.5, .5]: pts.append_array([Vector3(-BASE, 0, z), Vector3(BASE, 0, z), Vector3(TOP, H, z), Vector3(-TOP, H, z)])
	q.points = pts
	q.margin = .01
	c.shape = q
	b.add_child(c)
	b.position = p
	b.mass = 1.0
	b.gravity_scale = PULL
	b.angular_damp = .6
	b.physics_material_override = _grip()
	b.axis_lock_linear_z = true
	b.axis_lock_angular_x = true
	b.axis_lock_angular_y = true
	b.continuous_cd = true
	W2.add_child(b)
	return b

func _speed() -> float: return minf(tu("top"), tu("speed") + drops * tu("ramp") + quick)
func _peak() -> float: return tower.size() * H

func _turn(s: Dictionary) -> void:
	turn_ = s.p.slot
	hang = Kit.grp(W)
	hang.visible = false   # until it has been put on its rope, or it flashes up on the table
	Kit.stick(hang, Vector2(0, H), Vector2(0, 16), .035, .035)
	Props.shot(hang, G.colour(s.p), BASE, TOP, H)
	u = 0
	swinging = true
	Dress.say(top, "Your drop" if you(s) else "%s is up" % s.p.name)
	var x: float = await N.decide(s.p, "drop", _bot_drop if G.auto else _my_drop, _bot_drop)
	swinging = false
	drops += 1
	hx = x
	G.sfx("whoosh", 1.5)
	var from := Vector3(x, _peak() + DROP, 0)
	hang.queue_free()
	hang = null
	var q := {n = Props.shot(W2, G.colour(s.p), BASE, TOP, H), b = null, live = false, x = x, y0 = from.y, rest = _peak()}
	q.n.position = from
	fell = N.clock()
	if N.boss:
		q.b = _body(from)
	tower.append(q)
	if N.boss: _loosen()
	_thud()
	var under: float = tower[-2].n.position.x if tower.size() > 1 else 0.0
	var res: Array = await N.agree("res", [await _settle(), tower.size() > 1 and absf(x - under) < .09 * tu("window")] if N.boss else [true, false])
	var ok: bool = res[0]
	if ok and res[1]: quick += tu("quick")
	if ok:
		s.score += 1
		s.card = "%d stacked" % s.score
		s.g.pop(6)
		G.sfx("ding", 1 + tower.size() * .04)
		if res[1]:
			pop("Perfect! Even faster now", 0, 0, Color("ffc53d"))
			G.sfx("cheer")
	else:
		Dress.say(top, "Timber!" if tower.size() > 1 else "Missed the table!")
		kick(.3)
		s.g.pop(-9)
		s.g.mood = "sad"
		s.card = "Toppled it"
		outs.append(s)
		G.sfx("lose", .7)
		await wait(.9)
		Dress.say(top, "%s out!" % ("You are" if you(s) else s.p.name + " is"))
		s.drop_ = 0.0
		G.sfx("whoosh", .6)
		pop("Out!", s.x, 0, Color("ff8d74"), lift)
		await wait(1.0)
		_fresh()
		if outs.size() < 3:
			Dress.say(top, "Faster!")
			G.sfx("drum", 1.3)
			await wait(.7)

## A tall stack stays honest: the top is always free, and so is everything if any glass lower down
## has the weight above it hanging past its rim.
func _loosen() -> void:
	var from := maxi(0, tower.size() - 1 - LOOSE)
	for i in from:
		var sum := 0.0
		for k in range(i + 1, tower.size()): sum += tower[k].b.position.x if k < tower.size() - 1 else tower[k].x
		var mid := sum / (tower.size() - 1 - i)
		var next_: float = tower[i + 1].b.position.x
		if absf(mid - tower[i].b.position.x) > TOP * .94 or absf(mid - next_) > BASE * .94:
			from = 0
			break
	for i in range(from, tower.size()): tower[i].b.freeze = false

func _thud() -> void:
	await wait(sqrt(2 * DROP / (9.8 * PULL)))
	G.sfx("step", 1.3)

## Watch until everything is still, or something has fallen.
func _settle() -> bool:
	var still_ := 0.0
	var t := 0.0
	while t < 4.0:
		await get_tree().physics_frame
		var d := get_physics_process_delta_time()
		t += d
		var calm := t > .45
		for i in tower.size():
			var b: RigidBody3D = tower[i].b
			if b.position.y < i * H - H * .55 or absf(b.rotation.z) > .9: return false
			if b.linear_velocity.length() > .12 or absf(b.angular_velocity.z) > .1: calm = false
		still_ = still_ + d if calm else 0.0
		if still_ > .16: break
	# hold it exactly as it stands until the next one lands
	for q in tower: q.b.freeze = true
	return true

# ---------- sharing the fall ----------
func world() -> Array:
	if tower.is_empty(): return []
	var l := PackedFloat32Array()
	for q in tower: l.append_array([snappedf(q.n.position.x, .001), snappedf(q.n.position.y, .001), snappedf(q.n.rotation.z, .001)])
	return [page_, l]

func on_world(t: float, a: Array) -> void:
	if a.is_empty() or a[0] != page_ or (film and t <= film[-1][0]): return
	film.append([t, a[1]])
	if film.size() > 30: film.pop_front()

func _watch() -> void:
	var now_: float = N.clock() - BEHIND
	while film.size() > 2 and film[1][0] <= now_: film.pop_front()
	var a: PackedFloat32Array = film[0][1] if film else PackedFloat32Array()
	var b: PackedFloat32Array = film[1][1] if film.size() > 1 else a
	var k := clampf((now_ - film[0][0]) / maxf(.001, film[1][0] - film[0][0]), 0, 1) if film.size() > 1 else 0.0
	for i in tower.size():
		var q: Dictionary = tower[i]
		var known: bool = a.size() > i * 3
		if not q.live:
			# falls at once here, then joins the host's picture when it lands there too
			var t: float = N.clock() - fell
			var on_top: bool = absf(q.x - (tower[i - 1].n.position.x if i else 0.0)) < (TOP + BASE if i else 2.3)
			var y: float = q.y0 - 4.9 * PULL * t * t
			q.n.position = Vector3(q.x, maxf(y, q.rest) if on_top else y, 0)
			if known and (a[i * 3 + 1] <= q.rest + .04 or t > 1.0): q.live = true
			else: continue
		if not known: continue
		var j := i * 3
		var to := b.size() > j
		q.n.position = Vector3(lerpf(a[j], b[j] if to else a[j], k), lerpf(a[j + 1], b[j + 1] if to else a[j + 1], k), 0)
		q.n.rotation.z = lerp_angle(a[j + 2], b[j + 2] if to else a[j + 2], k)

# ---------- choosing ----------
func _my_drop() -> float:
	while true:
		await get_tree().process_frame
		if G._pause: continue
		if u > .2 and tapped(S[turn_]): return hx
		if u > tu("limit"): return hx
	return 0.0

func _bot_drop() -> float:
	var x := 0.0
	if tower:
		# aim for the top glass, a touch back toward the middle of the stack
		var mid := 0.0
		for q in tower: mid += q.n.position.x / tower.size()
		x = lerpf(tower[-1].n.position.x, mid, .35 * skill())
	x += randfn(0, (.2 - .08 * skill()) * (1 + tower.size() * .09)) * (.12 if perfect else 1.0)
	var after := randf_range(.6, 1.4)
	var was := hx
	while u < 8:
		await get_tree().process_frame
		if u > after and (was - x) * (hx - x) <= 0: break
		was = hx
	return x

## Whoever toppled it steps off the plank.
func spot(s: Dictionary) -> Vector3:
	var f: float = maxf(0, s.get("drop_", 0.0))
	return Vector3(s.x + signf(s.x) * minf(f, .5) * 2.4, s.y + lift + 2.6 * f - 13 * f * f, s.z)

func _process(dt: float) -> void:
	super(dt)
	if not W or not is_instance_valid(W2): return
	lift = lerpf(lift, maxf(0, _peak() - 3.4), 1 - exp(-dt * 3))
	cam.position.y = 5.6 + lift
	scenery.position.y = lift
	for s in S:
		s.shadow.visible = false
		if s.get("drop_", -1.0) >= 0: s.drop_ = minf(3.0, s.drop_ + dt)
	if N.boss:
		for q in tower:
			q.n.position = q.b.position
			q.n.rotation.z = q.b.rotation.z
	else: _watch()
	if swinging and is_instance_valid(hang):
		u += dt
		var w := _speed()
		var d := 1.0 if (tower.size() + outs.size()) % 2 else -1.0
		hx = -cos(u * w) * SWING * d
		hang.position = Vector3(hx, _peak() + DROP, 0)
		hang.visible = true
		# it trails behind a little, like something on a string
		hang.rotation.z = -sin(u * w) * d * w * .03

func extra() -> void:
	super()
	if turn_ >= 0 and phase == "play": arrow(S[turn_], G.colour(S[turn_].p))

## They go out one at a time, so nobody is level.
func tied(_a: Dictionary, _b: Dictionary) -> bool: return false
