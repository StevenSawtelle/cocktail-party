extends Duel
## Last Olive. One enormous martini, one olive, two toothpicks. Chase it round the glass and jab. A jab at the other
## toothpick knocks it away. Only the red end of the olive is soft: jab the skin and it skids off, spinning. So get round
## to the red end first. The olive sinks, and at the bottom nobody gets it. First to three.
const TIP := .95         ## the point of the glass
const TOP := 3.35         ## the drink comes up to here
const WIDE := 1.36        ## how fast the sides open
const REACH := .44
var pick := []            ## each side: {n, x, y, vx, vy, jab, cool, hurt, got}
var olive: Node3D
var o := Vector2(0, 3)
var ov := Vector2.ZERO
var o_to := Vector2(0, 3)
var goal := Vector2(0, 3)
var t_olive := 0.0
var turn_on := 0.0
var num := 0              ## which olive this is
var ans := -9             ## who got it. -1 nobody, -9 still in play
var loose := false
var oa := 0.0             ## which way the red end points, and how fast it is turning
var os_ := 0.0
var oa_to := 0.0
var toks := 0

func _ready() -> void:
	spots = [Vector2(-5.5, 1.3), Vector2(5.5, 1.3), Vector2(-9.2, -1.8), Vector2(9.2, -1.8)]
	opener = "Spear the olive"
	jeer_line = ["Bump the glass", "Shake whoever you did not back"]
	big_ = 1.75
	close_up(19, 11, Vector3(0, 2.2, .6))
	_begin()

func half_at(y: float) -> float: return maxf(0, (y - TIP) * WIDE)

func room_() -> void:
	Rooms.velvet(W)
	var g := Kit.grp(W, 0, 0, .8)
	# the foot, the stem, then the bowl in layers with room for the olive between them
	Kit.add(g, Kit.lathe([[0, 0], [2.0, 0], [1.96, .1], [.6, .3], [.17, .5], [.15, 1.0], [0, 1.0]], 44), Kit.flat("dff4f2"), Vector3.ZERO, 1.0, {line = .0036})
	var a := func(e: float, y: float) -> PackedVector2Array: return Kit.poly([[-maxf(.02, e) * 1.4, TIP - e * 1.2], [maxf(.02, e) * 1.4, TIP - e * 1.2], [half_at(y) + e * 1.3, y], [-half_at(y) - e * 1.3, y]])
	Kit.paper(g, a.call(.13, 3.82), Kit.INK, Vector3(0, 0, -.5))
	Kit.paper(g, a.call(.07, 3.8), "e9f8f4", Vector3(0, 0, -.49))
	Kit.paper(g, a.call(-.02, TOP), "ffc46a", Vector3(0, 0, -.48))
	Kit.paper(g, Kit.poly([[-half_at(TOP - .2) + .02, TOP - .2], [half_at(TOP - .2) - .02, TOP - .2], [half_at(TOP) - .02, TOP], [-half_at(TOP) + .02, TOP]]), "ffe2a6", Vector3(0, 0, -.47))
	# the shine on the side goes over everything
	Kit.paper(g, Kit.poly([[-half_at(3.5) + .3, 3.5], [-half_at(3.5) + .75, 3.5], [-half_at(2.0) + .36, 2.0], [-half_at(2.0) + .2, 2.0]]), "ffffff", Vector3(0, 0, .5), {a = .5})
	Kit.bake(g)
	olive = Kit.grp(W)
	Kit.add(olive, Kit.ball(), Kit.flat("9ac42a"), Vector3.ZERO, Vector3(.42, .36, .36), {line = .0036})
	# the pimento sticks well out of one end, so you can always see which end that is
	Kit.paper(olive, Kit.bez(.2, .26, [[.5, .34, .74, .2, .74, 0], [.74, -.2, .5, -.34, .2, -.26], [.32, -.1, .32, .1, .2, .26]]), Kit.INK, Vector3(0, 0, .37))
	Kit.paper(olive, Kit.bez(.27, .18, [[.5, .24, .66, .14, .66, 0], [.66, -.14, .5, -.24, .27, -.18], [.37, -.07, .37, .07, .27, .18]]), "ff3b22", Vector3(0, 0, .375))
	Kit.paper(olive, Kit.ell(.13, .055, 14), "d8f07a", Vector3(-.12, .19, .37), {rz = .3})
	Kit.bake(olive)
	olive.visible = false
	pick = []

func reset_() -> void:
	need = 3
	loose = false
	ans = -9
	if olive: olive.visible = false
	for q in pick: if is_instance_valid(q.n): q.n.queue_free()
	pick = []
	for i in 2:
		var n := Kit.grp(W)
		var c: Color = G.colour(two[i].p)
		# drawn pointing down, with its point at nought
		Kit.add(n, Kit.extrude(Kit.poly([[0, 0], [.085, .34], [.085, 3.4], [-.085, 3.4], [-.085, .34]]), .08), Kit.flat("f2c27a"), Vector3.ZERO, 1.0, {line = .003})
		Kit.add(n, Kit.ball(), Kit.flat(c), Vector3(0, 3.45, 0), .24, {line = .003})
		pick.append({n = n, x = 0.0, y = 0.0, vx = 0.0, vy = 0.0, jab = 0.0, cool = 0.0, hurt = 0.0, got = false, T = Vector2.ZERO, lag = 0.0, wait_ = 1.0})
		_home(i)

## Is a tip at this spot on the red end?
func soft(p: Vector2) -> bool: return absf(angle_difference((p - o).angle(), oa)) < deg_to_rad(tu("soft"))

func _home(i: int) -> void: pick[i].merge({x = -2.1 if i == 0 else 2.1, y = 3.1, vx = 0.0, vy = 0.0, jab = 0.0, cool = 0.0, hurt = 0.0, got = false, wait_ = randf_range(.8, 1.6)}, true)

func bout() -> int:
	while pips.max() < 3: await _olive_()
	return 0 if pips[0] > pips[1] else 1

func _olive_() -> void:
	num += 1
	ans = -9
	Dress.say(top, "Spear the olive" if maxi(pips[0], pips[1]) < 2 else "Next olive could win it")
	var a: Array = await N.agree("olive", [randf_range(-1.1, 1.1), randf() * TAU, [-1.0, 1.0].pick_random() * randf_range(.8, 1.5)])
	await N.meet("drop")
	for i in 2: _home(i)
	o = Vector2(a[0], 4.8)
	o_to = o
	ov = Vector2(0, -3)
	goal = Vector2(-a[0], 2.4)
	oa = a[1]
	oa_to = oa
	os_ = a[2]
	t_olive = 0.0
	turn_on = .8
	olive.visible = true
	loose = true
	G.sfx("blip", .8)
	while ans == -9: await get_tree().process_frame
	loose = false
	if ans < 0:
		Dress.say(top, "It sank!")
		G.sfx("sink")
		create_tween().tween_property(olive, "scale", Vector3.ONE * .02, .25)
		await wait(.8)
	else:
		var s: Dictionary = two[ans]
		pick[ans].got = true
		pips[ans] += 1
		Dress.say(top, "%s got it" % name_(s))
		G.sfx("pluck")
		G.sfx("ding", 1 + pips[ans] * .1)
		Fx.burst(W, Vector3(o.x, o.y, 1.4), ["ffc46a", "ffe2a6", "9ac42a"], 14, 5.0, .12, .05)
		s.g.pop(10)
		s.g.mood = "happy"
		kick(.12)
		for q in locals(): if q == two[1 - ans]: G.buzz(q.p)
		await wait(1.05)
		s.g.mood = "idle"
	olive.visible = false
	olive.scale = Vector3.ONE

func world() -> Array: return [snappedf(o.x, .001), snappedf(o.y, .001), num, snappedf(oa, .01)]
func on_world(_t: float, a: Array) -> void: if a[2] == num:
		o_to = Vector2(a[0], a[1])
		oa_to = a[3]
func pack(s: Dictionary) -> Array:
	var i := side_in(s)
	if i < 0 or pick.size() < 2: return []
	return [snappedf(pick[i].x, .001), snappedf(pick[i].y, .001), int(pick[i].jab > 0)]
func _ghost(s: Dictionary, dt: float) -> void:
	var i := side_in(s)
	if i < 0 or pick.size() < 2: return
	var r := N.read(s.p.slot, dt)
	if r.is_empty() or r[0].size() < 3 or r[1].size() < 3: return
	pick[i].x = lerpf(r[0][0], r[1][0], r[2])
	pick[i].y = lerpf(r[0][1], r[1][1], r[2])
	pick[i].jab = .1 if r[1][2] else 0.0

func tick() -> void:
	super()
	if pick.size() < 2 or two.size() < 2 or olive == null: return
	if loose: t_olive += STEP
	# the olive: drifts about, shies from anything near it, and slowly goes down
	if N.boss or practice:
		if loose:
			turn_on -= STEP
			if turn_on <= 0:
				turn_on = randf_range(.5, 1.2)
				goal.x = randf_range(-1, 1) * half_at(2.7) * .8
			var low_: float = lerpf(2.85, TIP + .3, clampf(t_olive / tu("sink"), 0, 1.1))
			goal.y = low_ + sin(t_olive * 2.6) * .22
			var f := (goal - o) * 3.4 - ov * 2.2
			for q in pick:
				var d := o - Vector2(q.x, q.y)
				if d.length() < 1.25 and q.jab <= 0: f += d.normalized() * (1.25 - d.length()) * tu("shy")
			ov += f * STEP
			# it keeps rolling over, faster after a knock
			os_ = move_toward(os_, signf(os_ + .001) * tu("roll"), STEP * 4)
			oa = wrapf(oa + os_ * STEP, -PI, PI)
			o += ov * STEP
			var w := maxf(0, half_at(o.y) - .5)
			if absf(o.x) > w:
				o.x = signf(o.x) * w
				ov.x *= -.5
			if t_olive > tu("sink") and ans == -9: ask("sank%d" % num, "sank", [num])
	elif loose:
		o = o.lerp(o_to, minf(1, STEP * 16))
		oa = lerp_angle(oa, oa_to, minf(1, STEP * 16))
	for i in 2:
		var s: Dictionary = two[i]
		var q: Dictionary = pick[i]
		if not N.drives(s.p): continue
		q.jab = maxf(0, q.jab - STEP)
		q.cool = maxf(0, q.cool - STEP)
		q.hurt = maxf(0, q.hurt - STEP)
		if q.got: continue
		var v := Vector2.ZERO
		var go_ := false
		if loose and q.hurt <= 0:
			if s.p.human and not G.auto:
				v = Vector2(lean(s, "left", "right"), -lean(s, "fwd", "back")).limit_length(1)
				go_ = q.has("press")
				q.erase("press")
			else:
				var b := _bot_pick(i)
				v = b[0]
				go_ = b[1]
		if go_ and q.cool <= 0:
			var to: Vector2 = v.normalized() if v.length() > .3 else (o - Vector2(q.x, q.y)).normalized()
			q.vx = to.x * 11.5
			q.vy = to.y * 11.5
			q.jab = .17
			q.cool = .5
			G.sfx("swish", 1.3)
		if q.jab <= 0:
			q.vx += (v.x * 32 - q.vx * 6.5) * STEP
			q.vy += (v.y * 32 - q.vy * 6.5) * STEP
		q.x += q.vx * STEP
		q.y = clampf(q.y + q.vy * STEP, TIP + .3, TOP + .3)
		var w: float = maxf(.05, half_at(q.y) - .16)
		q.x = clampf(q.x, -w, w)
		if q.jab > 0 and loose and ans == -9:
			if Vector2(q.x, q.y).distance_to(o) < REACH + (.16 if soft(Vector2(q.x, q.y)) else 0.0):
				if soft(Vector2(q.x, q.y)): ask("got%d" % num, "got", [num, i])
				else:
					# the skin is too tough: it skids off and the toothpick bounces back
					var v2 := Vector2(q.vx, q.vy).normalized()
					q.jab = 0.0
					q.hurt = .22
					q.vx = -v2.x * 4.5
					q.vy = -v2.y * 4.5
					toks += 1
					N.req("tok", [num, i, snappedf(v2.x, .01), snappedf(v2.y, .01)])
			var e: Dictionary = pick[1 - i]
			if e.hurt <= 0 and Vector2(q.x - e.x, q.y - e.y).length() < .5: ask("clash%d" % i, "clash", [i, signf(e.x - q.x) if absf(e.x - q.x) > .02 else (1.0 if i == 0 else -1.0)])

func pointed(s: Dictionary) -> Vector2:
	var q: Dictionary = pick[side_in(s)]
	var v := mouse_() - at(Vector3(q.x, q.y, 1.0))
	return Vector2.ZERO if v.length() < 6 else (v / 42).limit_length(1)

func _bot_pick(i: int) -> Array:
	var q: Dictionary = pick[i]
	q.wait_ -= STEP
	q.lag -= STEP
	if q.lag <= 0:
		q.lag = skill01(.3, .1)
		# round to the red end first, then straight in
		var r_ := Vector2.from_angle(oa + os_ * .16)
		q.near_ = absf(angle_difference((Vector2(q.x, q.y) - o).angle(), oa)) < deg_to_rad(skill01(75, 48))
		q.T = o + ov * .1 + r_ * (.35 if q.near_ else 1.15) + Vector2(randf_range(-.4, .4), randf_range(-.4, .4)) * skill01(1.0, .4)
	var d: Vector2 = q.T - Vector2(q.x, q.y)
	var go_: bool = q.wait_ <= 0 and (q.get("near_", false) or randf() < .004) and Vector2(q.x, q.y).distance_to(o) < 1.5
	if go_: q.wait_ = skill01(1.5, .8) * randf_range(.7, 1.3)
	return [d.normalized() if d.length() > .8 or go_ else d.normalized() * .3, go_]

func allow(n: String, a: Array) -> bool:
	match n:
		"got", "sank": return a[0] == num and ans == -9 and loose
		"clash", "tok": return loose
	return super(n, a)

func on_ev(n: String, a: Array) -> void:
	super(n, a)
	match n:
		"got": if a[0] == num: ans = a[1]
		"sank": if a[0] == num: ans = -1
		"tok":
			if a[0] != num or not loose: return
			ov = Vector2(a[2], a[3]) * 5.5
			os_ = (4.5 + randf() * 2) * (1.0 if fposmod(a[2] * 7.3 + a[3] * 3.1, 1.0) > .5 else -1.0)
			G.sfx("pong", .8)
			pop("Tok!", o.x, 1.2, Color("d8f07a"), o.y - 1.0)
		"clash":
			if pick.size() < 2 or two.size() < 2: return
			var e: Dictionary = pick[1 - a[0]]
			e.hurt = .5
			e.jab = 0.0
			e.vx = a[1] * 8.5
			e.vy = 3.0
			G.sfx("hit", 1.6)
			two[1 - a[0]].g.pop(-6)
			pop("Clack!", e.x, 1.2, Color("fff0d0"), e.y - 1.2)
			for s in locals(): if s == two[1 - a[0]]: G.buzz(s.p)

func may_jeer() -> bool: return loose and t_olive > .4
func heckle(_by: Dictionary, side: int) -> void:
	G.sfx("glass")
	kick(.25)
	ov += Vector2(randf_range(-3, 3), 2.5)
	pick[side].hurt = .55
	pick[side].vx = -signf(pick[side].x) * 8.0
	two[side].g.pop(-7)
	pop("Bumped!", pick[side].x, 1.2, Color("ff9ac4"), pick[side].y - 1.2)

func _process(dt: float) -> void:
	super(dt)
	if live and not G.auto and fight:
		for s in locals(): if s in two and tapped(s): pick[side_in(s)].press = true
	if pick.size() < 2 or olive == null: return
	for i in 2:
		var q: Dictionary = pick[i]
		if not is_instance_valid(q.n): continue
		if fight: two[i].g.air = true
		var lift: float = q.get("lift", 0.0)
		q.lift = move_toward(lift, 1.0 if q.got else 0.0, dt * 3.5)
		var tip := Vector2(q.x, q.y).lerp(Vector2(-3.3 if i == 0 else 3.3, 4.2), smoothstep(0, 1, q.lift))
		# held from above, over the rim
		var hold := Vector2(-4.75 if i == 0 else 4.75, 4.35)
		q.n.position = Vector3(tip.x, tip.y, .95 + i * .1)
		q.n.rotation.z = -atan2(hold.x - tip.x, hold.y - tip.y)
		if q.got:
			olive.position = Vector3(tip.x, tip.y + .12, .8)
			olive.rotation.z = lerp_angle(olive.rotation.z, -PI / 2 - .1, minf(1, dt * 10))
	if ans < 0 or loose:
		olive.position = Vector3(o.x, o.y, .72)
		olive.rotation.z = oa

func draw_on() -> void:
	if not loose: return
	# how far the olive still has to sink
	var u := clampf(t_olive / tu("sink"), 0, 1)
	if u > .72 and fmod(now, .4) < .24: UI.small(ui, "Sinking!", at(Vector3(0, TIP - .1, 1.3)) + Vector2(0, 26), 22)
