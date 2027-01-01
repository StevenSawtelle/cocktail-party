extends Arena
## Bar Slide. Take turns sending a beer down a long bar. Far is good, off the end is not.
## A golden coaster moves every turn: park on it for a bonus. The last beer is a heavy stein that sends the others flying.
const LEFT := -11.0
const END := 10.6
const SIDE := 2.25
var DRAG: float:
	get: return 5.0 * tu("drag")
var SLIDES: int:
	get: return int(tu("slides"))
var GOLD: int: ## what the golden coaster is worth
	get: return int(tu("gold"))
var NEAR: float: ## how close counts as on it
	get: return 1.05 * tu("near")
var HEAVY: float: ## how much harder a stein hits
	get: return tu("heavy")
const H := 1.0 / 120
const ZONES := [[-2.0, 1], [2.6, 2], [6.0, 3], [8.6, 5]]
var glasses := []        ## {who, x, z, vx, vz, y, vy, n, off}
var turn_ := -1
var aim_z := 0.0
var aim_a := 0.0
var power := 0.0
var gold := Vector2.ZERO
var coaster: Node3D
var trail := 0.0
var edge_ := false       ## somebody is teetering near the end
var pin: Node3D
const ARROWS := 8
var fills := []          ## slices of the arrows: [how hard before it lights, piece]

func _ready() -> void:
	shoves = false
	keep = false
	scene(24.6, 13.2, 13.0, 15.0, Vector3(-.3, .2, -.5))
	tags = false
	_begin()

func _play() -> void:
	await deal()
	level()
	glasses.clear()
	_room()
	for i in 4:
		S[i].merge({score = 0, card = "%d glasses left" % SLIDES, left = SLIDES, gold_ = 0}, true)
		S[i].g.mood = "idle"
		S[i].still = true
	var first := randi() % 4
	coaster = Kit.grp(W, 0, .03, 0)
	for e in [[Lounge._burst(18, NEAR, NEAR * .9), "2a1024", 0.0], [Lounge._burst(18, NEAR * .92, NEAR * .82), "ffc53d", .008], [Kit.ell(.62, .62, 30), "fff0d0", .016], [Kit.star(5, .5, .22), "f03a22", .024]]: Kit.add(coaster, Kit.extrude(e[0], 0), Kit.flat(e[1]), Vector3(0, e[2], 0), 1.0, {line = 0.0, rx = -PI / 2})
	coaster.visible = false
	_seats()
	await countdown("Slide it far. Stay on the bar")
	for k in SLIDES * 4:
		stands(k / 4 + 1, SLIDES)
		if k == (SLIDES - 1) * 4:
			Dress.say(top, "Last round! Heavy steins")
			G.sfx("drum")
			await wait(1.3)
		await _turn((first + k) % 4, k)
	coaster.visible = false
	turn_ = -1
	_seats()
	var o := S.duplicate()
	o.sort_custom(func(a, b): return a.score > b.score if a.score != b.score else _best(a) > _best(b))
	for s in S: s.late_ = _best(s)
	finish(o)

func _best(s: Dictionary) -> float:
	var b := -99.0
	for q in glasses: if q.who == s.p.slot and not q.off: b = maxf(b, q.x)
	return b

func _room() -> void:
	var g := Kit.grp(W)
	Sets.diner(g, W)
	# back counter, where the others watch
	Kit.add(g, Kit.extrude(Kit.rrect(30, 2.6, .2), .5), Kit.flat("7a2a14"), Vector3(-.2, -.26, -4.9), 1.0, {line = .003, rx = -PI / 2})
	# the bar: a chunky padded front, a brass foot rail, and stools along it
	var mid := (LEFT - 1.6 + END) / 2
	var long := END - LEFT + 1.6
	Kit.add(g, Kit.extrude(Kit.rrect(long + .5, SIDE * 2 + .7, .3), .45), Kit.flat("5a1a3a"), Vector3(mid, -.27, 0), 1.0, {line = .003, rx = -PI / 2})
	Kit.paper(g, Kit.poly([[LEFT - 1.8, -4.6], [END + .2, -4.6], [END + .2, -.45], [LEFT - 1.8, -.45]]), "c43a1c", Vector3(0, 0, SIDE + .3))
	for i in 17: Kit.paper(g, Kit.rrect(1.12, 1.5, .22), "e0491f" if i % 2 else "d6421c", Vector3(LEFT - 1.0 + i * 1.34, -1.35, SIDE + .32))
	Kit.paper(g, Kit.poly([[LEFT - 1.8, -.62], [END + .2, -.62], [END + .2, -.45], [LEFT - 1.8, -.45]]), "ffb81c", Vector3(0, 0, SIDE + .34))
	for i in 7:
		var x := LEFT + .6 + i * 3.1
		Kit.add(g, Kit.cyl(.13, .13, 3.0, 12), Kit.flat("fff0d0"), Vector3(x, -4.0, SIDE + 1.5), 1.0, {line = .003})
		Kit.add(g, Kit.lathe([[0, -2.75], [.82, -2.75], [.95, -2.55], [.82, -2.3], [0, -2.24]], 30), Kit.paint("18a8a2", "0b6562"), Vector3(x, 0, SIDE + 1.5), 1.0, {line = .003})
	var lay := func(p: Array, c: String, y: float): Kit.add(g, Kit.extrude(Kit.poly(p), 0), Kit.flat(c), Vector3(0, y, 0), 1.0, {line = 0.0, rx = -PI / 2})
	var box := func(a: float, b: float, c: String, y: float, z0 := -SIDE, z1 := SIDE): lay.call([[a, -z1], [b, -z1], [b, -z0], [a, -z0]], c, y)
	box.call(LEFT - 1.6, END, "b85a24", 0.0)
	# long planks with a darker seam, up to where the points start
	for i in 5: box.call(LEFT - 1.6, ZONES[0][0], ["c9692c", "c06226"][i % 2], .008, -SIDE + i * .9 + .02, -SIDE + (i + 1) * .9 - .02)
	for q in [[-9.0, .9], [-6.4, -1.3], [-4.0, .3], [-7.8, -.4]]: box.call(q[0], q[0] + 1.5, "b05420", .012, q[1], q[1] + .07)
	# zones like a shuffleboard: slanted, hotter and hotter
	var cols := ["ffc15a", "ff9a2a", "f4622a", "d92436"]
	for i in 4:
		var x0: float = ZONES[i][0]
		var x1: float = ZONES[i + 1][0] if i < 3 else END
		box.call(x0, x1, cols[i], .012)
		box.call(x0 - .06, x0 + .06, "2a1024", .02)
		var c := Vector3((x0 + x1) / 2, .02, 0)
		Kit.add(g, Kit.extrude(Kit.ell(.82, .82, 36), 0), Kit.flat(Kit.col(cols[i]).darkened(.16)), c, 1.0, {line = 0.0, rx = -PI / 2})
		var l := Kit.text3(g, str(ZONES[i][1]), 1.5, "fff0d0", c + Vector3(0, .02, .02))
		l.rotation.x = -PI / 2
	# hazard stripes at the drop
	for i in 9: lay.call([[END - .34, -SIDE + i * .5], [END, -SIDE + i * .5 + .25], [END, -SIDE + i * .5 + .5], [END - .34, -SIDE + i * .5 + .25]], "fff0d0" if i % 2 else "2a1024", .024)
	# what waits at the end of the bar: a bin of other people's broken glasses
	Kit.add(g, Kit.lathe([[0, -4], [1.15, -4], [1.4, -1.7], [1.5, -1.6], [1.4, -1.5], [0, -1.7]], 26), "teal", Vector3(END + 1.75, 0, .3), 1.0, {line = .003})
	for i in 7: Kit.add(g, Kit.extrude(Kit.poly([[-.2, -.3], [.24, -.2], [.05, .45]]), .05), Kit.flat(["b8f1ff", "fff0d0", "ffb81c"][i % 3]), Vector3(END + 1.75 + cos(i * 2.4) * .8, -1.35, .3 + sin(i * 2.4) * .7), 1.0, {line = .002, rz = i * 1.3})
	Sets.plant(g, Vector3(-11.2, 0, -5.4), .8, 0)
	Props.jukebox(g, Vector3(9.8, 0, -5.4), .62)
	Kit.bake(g)
	pin = Kit.grp(W)
	# big arrows that fill up, one after another, the harder you push
	fills.clear()
	var arrow_ := Kit.poly([[-.36, -.46], [.02, -.46], [.4, 0], [.02, .46], [-.36, .46], [.02, 0]])
	for i in ARROWS:
		var at_ := Vector3(1.75 + i * .84, .066, 0)
		Kit.add(pin, Kit.extrude(Geometry2D.offset_polygon(arrow_, .075)[0], 0), Kit.flat("2a1024"), at_, 1.0, {line = 0.0, rx = -PI / 2})
		Kit.add(pin, Kit.extrude(arrow_, 0), Kit.flat("7a3a1c"), at_ + Vector3(0, .03, 0), 1.0, {line = 0.0, rx = -PI / 2})
		var c := Color("ffd84a").lerp(Color("f03a22"), i / (ARROWS - 1.0))
		var parts := []
		# each one fills from its tail to its tip, in thin slices
		for k in 6:
			var a := -.36 + k * .76 / 6
			for q in Geometry2D.intersect_polygons(arrow_, Kit.poly([[a, -1], [a + .76 / 6 + .004, -1], [a + .76 / 6 + .004, 1], [a, 1]])):
				var m := Kit.add(pin, Kit.extrude(q, 0), Kit.flat(c), at_ + Vector3(0, .06, 0), 1.0, {line = 0.0, rx = -PI / 2})
				parts.append([(i + (k + .5) / 6.0) / ARROWS, m])
		fills.append_array(parts)
	pin.visible = false

func _glass(who: int, big: bool) -> Dictionary:
	var c := G.colour(G.players[who])
	var n := Kit.grp(W)
	var h := 1.62 if big else 1.3
	# a proper beer mug: colour of its owner, amber beer, a head of foam and a handle
	Kit.add(n, Kit.lathe([[0, 0], [.56, 0], [.6, .1], [.54, .2], [.56, h], [.5, h], [.48, h - .12], [0, h - .12]], 26), Kit.flat("ffb021"), Vector3.ZERO, 1.0, {line = .003})
	# a heavy foot of thick pale glass, wider than the mug, with its own outline and a dark seam above it
	Kit.add(n, Kit.lathe([[0, 0], [.72, 0], [.76, .08], [.74, .2], [.6, .27], [0, .27]], 30), Kit.paint("e9fbf8", "8fc4cc"), Vector3.ZERO, 1.0, {line = .006})
	Kit.add(n, Kit.lathe([[.6, .265], [.612, .32]], 26), Kit.flat("2a1024"), Vector3.ZERO, 1.0, {line = .0})
	Kit.add(n, Kit.lathe([[.6, .32], [.605, .46]], 26), Kit.flat(c), Vector3.ZERO, 1.0, {line = .0})
	Kit.add(n, Kit.lathe([[.57, h * .5], [.575, h * .72]], 26), Kit.flat(c), Vector3.ZERO, 1.0, {line = .0})
	var ring := Kit.ring(.32 if big else .27, .075)
	Kit.add(n, ring, Kit.flat("ffd98a"), Vector3(-.72, h * .5, 0), Vector3(1, 1.15, 1), {line = .003})
	# its shadow lies flat on the bar, whatever the mug leaning over it does
	var shade := Kit.grp(W)
	Kit.add(shade, Kit.lathe([[.96, 0], [0, 0]], 36), Kit.flat("2a0c10", .42), Vector3.ZERO, 1.0, {line = 0.0})
	shade.scale.z = .8
	n.tree_exiting.connect(func(): if is_instance_valid(shade): shade.queue_free())
	Kit.bake(n)
	var foam := Kit.grp(n, 0, h, 0)
	var white := Kit.paint("fffaf0", "e8c890")
	# a thick collar over the rim, a run down the front, and seven round bubbles you can count
	Kit.add(foam, Kit.lathe([[0, -.16], [.57, -.16], [.67, -.06], [.67, .06], [.58, .14], [0, .16]], 28), white, Vector3.ZERO, 1.0, {line = .004})
	Props.cut(foam, Kit.bez(-.17, .02, [[.17, .02], [.17, -.3], [.15, -.46, -.15, -.46, -.17, -.3]]), ["fffaf0", "e8c890"], Vector3(.12, 0, .64), .08, {inset = .03, line = .0035})
	for i in 6: Kit.add(foam, Kit.ball(), white, Vector3(cos(i * TAU / 6 + .3) * .39, .14, sin(i * TAU / 6 + .3) * .39), Vector3(.225, .18, .225), {line = .0035})
	Kit.add(foam, Kit.ball(), white, Vector3(0, .22, 0), Vector3(.29, .23, .29), {line = .0035})
	Kit.bake(foam)
	return {shade = shade, who = who, x = LEFT, z = 0.0, vx = 0.0, vz = 0.0, y = 0.0, vy = 0.0, n = n, off = false, big = big, gold = false, foam = foam, spin = 0.0, slosh = 0.0, old = 0.0}

## The shover stands behind the glass. Everyone else watches from the back counter.
func _seats() -> void:
	for i in 4:
		if i == turn_: put(S[i], LEFT - 1.0, aim_z)
		else: put(S[i], -4.5 + i * 3, -4.4)
		S[i].merge({dx = 1.0 if i == turn_ else .1, dz = 0.0}, true)

func _turn(i: int, nth: int) -> void:
	var s: Dictionary = S[i]
	turn_ = i
	aim_z = 0
	aim_a = 0
	power = 0
	var q := _glass(i, nth >= (SLIDES - 1) * 4)
	# the golden coaster hops somewhere new, never under a glass that is already parked
	var spots: Array = await N.agree("gold", _new_gold())
	gold = Vector2(spots[0], spots[1])
	coaster.visible = true
	coaster.position = Vector3(gold.x, .03, gold.y)
	create_tween().tween_property(coaster, "scale", Vector3.ONE, .3).from(Vector3.ONE * .2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	edge_ = false
	glasses.append(q)
	s.left -= 1
	s.card = "%d glass%s left" % [s.left, "" if s.left == 1 else "es"]
	_seats()
	Dress.say(top, "Your slide" if you(s) else "%s slides" % s.p.name)
	pin.visible = true
	var a: Array = await N.decide(s.p, "slide", _bot.bind(s) if G.auto else _mine, _bot.bind(s))
	aim_z = a[0]
	aim_a = a[1]
	power = a[2]
	pin.visible = false
	q.z = aim_z
	var v := lerpf(6.0, 16.0, power) * tu("power")
	q.vx = cos(aim_a) * v
	q.vz = sin(aim_a) * v
	s.punch = .3
	s.g.pop(6)
	G.sfx("whoosh", .8 if q.big else 1.0)
	Fx.burst(W, Vector3(q.x, 1.4, q.z), ["fff6da", "ffb021"], 8, 3.6, .1, 0)
	power = 0
	var acc := 0.0
	var u := 0.0
	while u < 9 and glasses.any(func(g): return absf(g.vx) + absf(g.vz) > .01 or (g.off and g.y > -9)):
		await get_tree().process_frame
		var d := minf(get_process_delta_time(), .1)
		acc += d
		u += d
		s.punch = maxf(0, .3 - u)
		# holding your breath as it creeps to the edge
		if not edge_ and not q.off and q.x > 8.2 and q.vx < 5 and q.vx > .5:
			edge_ = true
			G.sfx("drum")
			for o in S: if o != s: o.g.alert = 1.0
		while acc >= H:
			acc -= H
			_sim()
	# the referee's resting places are the ones that count
	var rest: Array = await N.agree("rest", glasses.map(func(g): return [g.x, g.z, g.off]))
	for k in glasses.size(): glasses[k].merge({x = rest[k][0], z = rest[k][1], off = rest[k][2], vx = 0.0, vz = 0.0}, true)
	if not q.off and Vector2(q.x, q.z).distance_to(gold) < NEAR:
		q.gold = true
		s.gold_ = s.get("gold_", 0) + GOLD
		coaster.visible = false
		G.sfx("coin")
		Fx.ring(W, Vector3(q.x, .1, q.z), "ffc53d", 2.6, .5)
		Fx.burst(W, Vector3(q.x, 1.2, q.z), ["ffc53d", "fff0d0", "f03a22"], 18, 5.5, .13, 0)
	_count()
	for o in S: o.g.alert = 0.0
	if q.off: Dress.say(top, "Off the bar!")
	else:
		var zone := _worth(q)
		var n := zone + (GOLD if q.gold else 0)
		Dress.say(top, "Golden coaster! +%d" % n if q.gold else ["Too short", "1 point", "2 points", "3 points", "", "Edge of the bar! 5"][zone])
		if n:
			pop("+%d" % n, q.x, q.z, G.loud(G.players[q.who]))
			s.g.pop(9)
		if zone == 5 or q.gold:
			G.sfx("win")
			kick(.12)
			for o in S:
				o.g.mood = "happy"
				o.g.pop(8)
	await wait(.8)
	for o in S: o.g.mood = "idle"

func _new_gold() -> Array:
	var p := Vector2.ZERO
	for t in 40:
		p = Vector2(randf_range(-.5, 9.4), randf_range(-1.4, 1.4))
		if glasses.all(func(q): return q.off or Vector2(q.x, q.z).distance_to(p) > 1.9): break
	return [snappedf(p.x, .01), snappedf(p.y, .01)]

func _worth(q: Dictionary) -> int:
	if q.off: return 0
	var n := 0
	for z in ZONES: if q.x >= z[0]: n = z[1]
	return n

func _count() -> void:
	# what the golden coasters paid is yours whatever happens to the glass afterwards
	for s in S: s.score = s.get("gold_", 0)
	for q in glasses: S[q.who].score += _worth(q)

func _sim() -> void:
	for q in glasses:
		if q.off:
			q.vy -= 26 * H
			q.y = maxf(-10, q.y + q.vy * H)
			q.x += q.vx * H
			q.z += q.vz * H
			if q.y <= -9: q.vx = 0.0; q.vz = 0.0
			continue
		var v := Vector2(q.vx, q.vz)
		if v == Vector2.ZERO: continue
		v = v.move_toward(Vector2.ZERO, DRAG * H)
		q.vx = v.x
		q.vz = v.y
		q.x += v.x * H
		q.z += v.y * H
		if q.x > END or absf(q.z) > SIDE:
			q.off = true
			G.sfx("crack")
			G.sfx("lose", 1.2)
			kick(.22)
			Fx.burst(W, Vector3(q.x, .8, q.z), ["ffb021", "fff6da", "b8f1ff"], 16, 6.0, .13)
			pop("Smash!", minf(q.x, 10.0), q.z, Color("ff8d74"))
	for i in glasses.size():
		for j in range(i + 1, glasses.size()):
			var a: Dictionary = glasses[i]
			var b: Dictionary = glasses[j]
			if a.off or b.off: continue
			var d := Vector2(b.x - a.x, b.z - a.z)
			var l := d.length()
			if l >= 1.24 or l < .001: continue
			d /= l
			var gap := (1.24 - l) / 2
			a.x -= d.x * gap
			a.z -= d.y * gap
			b.x += d.x * gap
			b.z += d.y * gap
			var k := (Vector2(a.vx, a.vz) - Vector2(b.vx, b.vz)).dot(d) * .96
			if k <= 0: continue
			# a stein is heavier, so it keeps going and the other one flies
			var ma := HEAVY if a.big else 1.0
			var mb := HEAVY if b.big else 1.0
			a.vx -= d.x * k * 2 * mb / (ma + mb)
			a.vz -= d.y * k * 2 * mb / (ma + mb)
			b.vx += d.x * k * 2 * ma / (ma + mb)
			b.vz += d.y * k * 2 * ma / (ma + mb)
			if k > .6:
				G.sfx("glass" if k > 3 else "tick", .8 + k * .04)
				Fx.burst(W, Vector3((a.x + b.x) / 2, 1.2, (a.z + b.z) / 2), ["fff6da", "ffb021"], mini(18, 4 + int(k * 2)), 2.5 + k * .4, .11, 0)
				if k > 3:
					kick(minf(.3, k * .03))
					pop("Clonk!", (a.x + b.x) / 2, (a.z + b.z) / 2, Color("fff0d0"))

## Hold for power: it climbs, then falls back, so let go at the right time.
func _mine() -> Array:
	var s: Dictionary = S[turn_]
	var u := 0.0
	var h := -1.0
	while true:
		await get_tree().process_frame
		var dt := get_process_delta_time()
		u += dt
		if G._pause: continue
		var slow := .35 if h >= 0 else 1.0
		aim_z = clampf(aim_z + lean(s, "fwd", "back") * dt * 3 * tu("aim") * slow, -SIDE + .6, SIDE - .6)
		aim_a = clampf(aim_a + lean(s, "left", "right") * dt * .35 * tu("aim") * slow, -.24, .24)
		if h < 0:
			if tapped(s) or u > (12.0 if N.wired else 20.0): h = 0.0
		else:
			h += dt
			power = _swing(h)
			if (not holding_(s) and h > .08) or h > 6: return [aim_z, aim_a, power]
	return []

## The mouse: the line turns to point at it. Up and down still move you along the edge.
func pointed(_s: Dictionary) -> Vector2:
	var a := at(Vector3((LEFT + .4), 1.2, aim_z))
	var b := at(Vector3((LEFT + .4) + cos(aim_a) * 8, 1.2, aim_z + sin(aim_a) * 8))
	return Vector2(clampf(angle_difference((b - a).angle(), (mouse_() - a).angle()) * 9, -1, 1), 0)

func _swing(h: float) -> float: return 1 - absf(fmod(h * tu("meter") / 1.25, 2.0) - 1)

func _bot(s: Dictionary) -> Array:
	var miss := 1.0 - skill() * .75
	var goal_x := 9.6
	var z := randf_range(-1.4, 1.4)
	# hit a rival who is sitting pretty, or find a clear lane
	var foes := glasses.filter(func(q): return not q.off and q.who != s.p.slot and q.x > 5.5)
	if foes and randf() < .5:
		z = clampf(foes.pick_random().z, -1.6, 1.6)
		goal_x = 11.5
	elif gold.x > 3 and randf() < .35 + .3 * skill():
		z = gold.y
		goal_x = gold.x
	else:
		for t in 8:
			if glasses.all(func(q): return q.off or q.x < -8 or absf(q.z - z) > 1.3): break
			z = randf_range(-1.6, 1.6)
	var far := goal_x - LEFT + randfn(0, 1.5 * miss)
	var p := clampf((sqrt(2 * DRAG * far) / tu("power") - 6) / 10, .1, 1)
	var a := randfn(0, .02 * miss)
	var u := 0.0
	while u < 1.25:
		await get_tree().process_frame
		u += get_process_delta_time()
		aim_z = lerpf(aim_z, z, .08)
		aim_a = lerpf(aim_a, a, .08)
		if u > .6: power = p * (u - .6) / .65
	return [z, a, p]

# rivals see you line up the shot
func pack(_s: Dictionary) -> Array: return [snappedf(aim_z, .001), snappedf(aim_a, .001), snappedf(power, .01)]
func _ghost(s: Dictionary, dt: float) -> void:
	if s.p.slot != turn_ or not pin.visible: return
	var r := N.read(s.p.slot, dt)
	if r.is_empty(): return
	aim_z = lerpf(r[0][0], r[1][0], r[2])
	aim_a = lerpf(r[0][1], r[1][1], r[2])
	power = lerpf(r[0][2], r[1][2], r[2])

func _process(dt: float) -> void:
	super(dt)
	if not W or not is_instance_valid(pin): return
	if turn_ >= 0 and glasses:
		if pin.visible:
			glasses[-1].z = aim_z
			S[turn_].z = aim_z
		pin.position = Vector3(LEFT, 0, aim_z)
		pin.rotation.y = -aim_a
		for q in fills: if is_instance_valid(q[1]): q[1].visible = power >= q[0]
	coaster.rotation.y += dt * .5
	trail -= dt
	for q in glasses:
		var v: float = Vector2(q.vx, q.vz).length()
		# the beer leans back when it sets off and tips forward when it stops
		q.slosh = lerpf(q.slosh, clampf((q.old - v) * .9, -.35, .35), minf(1, dt * 9))
		q.old = lerpf(q.old, v, minf(1, dt * 14))
		q.foam.rotation.z = -q.slosh
		q.n.position = Vector3(q.x, q.y, q.z)
		q.shade.position = Vector3(q.x + .14, .06, q.z + .1)
		q.shade.visible = not q.off and q.n.visible
		q.n.rotation.z = clampf(q.y * .3, -1.5, 0) - (clampf(v * .008, 0, .1) if not q.off else 0.0)
		if v > 1.2 and not q.off and trail <= 0:
			# a wet trail that dries behind it
			var m := flat(Kit.ell(.34, .22, 14), "ffe2a0", Vector3(q.x - signf(q.vx) * .5, .03, q.z + randf_range(-.3, .3)), 0.0, 0.0)
			var tw := m.create_tween()
			tw.tween_property(m, "scale", Vector3.ONE * .05, .7)
			tw.tween_callback(m.queue_free)
	if trail <= 0: trail = .035

func extra() -> void:
	if turn_ < 0 or not pin.visible or phase != "play": return
	arrow(S[turn_], G.colour(S[turn_].p))
