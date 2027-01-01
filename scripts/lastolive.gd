extends Duel
## Last Olive. One enormous martini, one olive, two toothpicks. Only the red end is soft. Jab the skin and it skids off, but
## the red end swings round to you. Hook it, and it still has to come out: two good jabs from across the glass knock it
## back in. Every time it falls back the next lift is quicker, so somebody always gets it. First to four.
const TIP := 1.95         ## the point of the glass
const TOP := 4.35         ## the drink comes up to here
const WIDE := 1.36        ## how fast the sides open
const REACH := .44
const RIM := 4.8          ## the top of the glass
const OUT := 5.4          ## lift it to here and it is yours
var pick := []            ## each side: {n, x, y, vx, vy, jab, cool, hurt, got}
var olive: Node3D
var o := Vector2(0, 4)
var ov := Vector2.ZERO
var o_to := Vector2(0, 3)
var goal := Vector2(0, 3)
var t_olive := 0.0
var turn_on := 0.0
var num := 0              ## which olive this is
var ans := -9             ## who got it. -9 still in play
var loose := false        ## there is an olive in play
var held := -1            ## which side has it on a toothpick, or nobody
var held_t := 0.0
var hold_ := 2             ## knocks it takes to shake it loose
var fizz := []            ## bubbles
var oa := 0.0             ## which way the red end points, and how fast it is turning
var os_ := 0.0
var oa_to := 0.0
var toks := 0
var falls := 0             ## how often this one has been knocked back in
var to_i := -1            ## after a knock on the skin: who the red end is swinging round to, and for how long
var to_t := 0.0

func _ready() -> void:
	spots = [Vector2(-6.0, 1.3), Vector2(6.0, 1.3), Vector2(-9.3, -2.0), Vector2(9.3, -2.0)]
	opener = "Get the olive out"
	job = "First to %d olives"
	jeer_line = "Bump the glass"
	big_ = 1.75
	close_up(19, 11, Vector3(0, 2.75, .6))
	_begin()

func half_at(y: float) -> float: return maxf(0, (y - TIP) * WIDE)

func room_() -> void:
	Rooms.velvet(W)
	_glass()
	olive = Kit.grp(W)
	Kit.add(olive, Kit.ball(), Kit.flat("9ac42a"), Vector3.ZERO, Vector3(.42, .36, .36), {line = .0036})
	# the pimento sticks well out of one end, so you can always see which end that is
	Kit.paper(olive, Kit.bez(.2, .26, [[.5, .34, .74, .2, .74, 0], [.74, -.2, .5, -.34, .2, -.26], [.32, -.1, .32, .1, .2, .26]]), Kit.INK, Vector3(0, 0, .37))
	Kit.paper(olive, Kit.bez(.27, .18, [[.5, .24, .66, .14, .66, 0], [.66, -.14, .5, -.24, .27, -.18], [.37, -.07, .37, .07, .27, .18]]), "ff3b22", Vector3(0, 0, .375))
	Kit.paper(olive, Kit.ell(.13, .055, 14), "d8f07a", Vector3(-.12, .19, .37), {rz = .3})
	Kit.bake(olive)
	olive.visible = false
	pick = []

## Everything in the glass is drawn as if it were on the glass itself, wherever it really is: the same spot on your screen,
## brought forward to z. That way nothing in the drink ever seems to hang below it.
const FACE := .22
func k_(z: float) -> float: return (cam.global_position.z - z) / (cam.global_position.z - FACE)
func face_(x: float, y: float, z: float) -> Vector3:
	var c := cam.global_position
	var k := k_(z)
	return Vector3(c.x + (x - c.x) * k, c.y + (y - c.y) * k, z)

## A slice of the bowl: the point at the bottom, sides up to y, and a round top. e makes it bigger all round.
func _bowl(y: float, e: float, dome: float, x0 := -1.0, x1 := 1.0) -> PackedVector2Array:
	var l := [[(x0 + x1) * .05, TIP - e * 1.25]]
	var h := half_at(y) + e * 1.35
	for i in 25:
		var u := lerpf(x1, x0, i / 24.0)
		l.append([u * h, y + sqrt(maxf(0, 1 - u * u)) * (dome + (e if dome > 0 else 0.0))])
	return Kit.poly(l)

## Half of an oval band, for the near or the far side of a rim.
func _band(a: float, b: float, w: float, near: bool) -> PackedVector2Array:
	var l := []
	for i in 33:
		var q := PI * i / 32.0 * (-1 if near else 1)
		l.append([cos(q) * a, sin(q) * b])
	for i in range(32, -1, -1):
		var q := PI * i / 32.0 * (-1 if near else 1)
		l.append([cos(q) * (a - w), sin(q) * (b - w * .62)])
	return Kit.poly(l)

## The martini. A paper mat, a round foot, a stem with a knot in it, and a bowl cut open so you can see in: the far side of
## the rim behind the olive, the near side in front of it.
func _glass() -> void:
	var g := Kit.grp(W, 0, 0, .8)
	Kit.add(g, Kit.lathe([[0, 0], [2.3, 0], [2.3, .07], [0, .07]], 60), Kit.flat("f03a22"), Vector3.ZERO, 1.0, {line = .0034})
	Kit.add(g, Kit.extrude(Kit.ell(2.02, 2.02, 56), 0), Kit.flat("fff0d0"), Vector3(0, .078, 0), 1.0, {line = 0.0, rx = -PI / 2})
	Kit.add(g, Kit.extrude(Kit.ell(1.92, 1.92, 56), 0), Kit.flat("f03a22"), Vector3(0, .086, 0), 1.0, {line = 0.0, rx = -PI / 2})
	for i in 12: Kit.add(g, Kit.extrude(Kit.poly([[-.1, 1.84], [.1, 1.84], [0, 1.64]]), 0), Kit.flat("ffb81c"), Vector3(0, .094, 0), 1.0, {line = 0.0, rx = -PI / 2, ry = i * TAU / 12})
	var f := Kit.grp(g, 0, .1, 0)
	Kit.add(f, Kit.lathe([[0, 0], [1.42, 0], [1.45, .05], [1.38, .1], [.5, .2], [.2, .36], [.14, .56], [.13, .86], [.29, .98], [.31, 1.08], [.29, 1.18], [.14, 1.3], [.13, 1.6], [.2, 1.9], [0, 1.9]], 52), Kit.flat("d8f0ec"), Vector3.ZERO, 1.0, {line = .0036})
	Kit.add(f, Kit.extrude(Kit.arc(1.16, .1, PI * 1.12, PI * 1.62), 0), Kit.flat("ffffff"), Vector3(0, .155, 0), 1.0, {line = 0.0, rx = -PI / 2})
	var h := half_at(RIM)
	# the far side, and what is in it
	Kit.paper(g, _bowl(RIM, .13, .46), Kit.INK, Vector3(0, 0, -.6))
	Kit.paper(g, _bowl(RIM, .06, .46), "d8f0ec", Vector3(0, 0, -.59))
	Kit.paper(g, Kit.ell(h - .02, .44, 60), "a9d8d6", Vector3(0, RIM, -.58))
	Kit.paper(g, _bowl(RIM - .08, -.05, 0), "bfe4e0", Vector3(0, 0, -.57))
	Kit.paper(g, _bowl(TOP, -.05, .3), "ffb03a", Vector3(0, 0, -.56))
	# the drink: darker down one side, paler toward the top, and a bright oval for its surface
	Kit.paper(g, Kit.poly([[.02, TIP + .08], [half_at(TOP) - .07, TOP], [half_at(TOP) * .5, TOP], [.02, TIP + .5]]), "f5922a", Vector3(0, 0, -.55))
	Kit.paper(g, Kit.poly([[-.02, TIP + .5], [-half_at(TOP) * .62, TOP], [-half_at(TOP) * .3, TOP]]), "ffc45e", Vector3(0, 0, -.55))
	Kit.paper(g, Kit.ell(half_at(TOP) - .06, .3, 60), "ffe2a0", Vector3(0, TOP, -.54))
	Kit.paper(g, Kit.ell(half_at(TOP) - .5, .2, 60), "fff0c8", Vector3(-.2, TOP + .02, -.53))
	Kit.bake(g)
	# the near side, in front of the olive and both toothpicks
	var n := Kit.grp(W)
	n.position = face_(0, 0, 1.35)
	n.scale = Vector3.ONE * k_(1.35)
	Kit.paper(n, _band(h + .1, .5, .2, true), Kit.INK, Vector3(0, RIM, 0))
	Kit.paper(n, _band(h + .03, .43, .085, true), "ffffff", Vector3(0, RIM, .01))
	Kit.paper(n, Kit.poly([[-half_at(4.2) + .4, 4.2], [-half_at(4.2) + .8, 4.2], [-half_at(2.9) + .4, 2.9], [-half_at(2.9) + .26, 2.9]]), "ffffff", Vector3(0, 0, .0), {a = .55})
	Kit.paper(n, Kit.poly([[-half_at(4.2) + 1.0, 4.2], [-half_at(4.2) + 1.14, 4.2], [-half_at(3.5) + .8, 3.5], [-half_at(3.5) + .72, 3.5]]), "ffffff", Vector3(0, 0, .0), {a = .4})
	Kit.bake(n)
	fizz = []
	for i in 7:
		var b := Kit.paper(W, Kit.ell(.055, .055, 14), "fff3d0", Vector3(0, 2, .3))
		fizz.append({n = b, x = randf_range(-1, 1), t = randf(), v = randf_range(.16, .3), s = randf_range(.6, 1.5)})

func reset_() -> void:
	held = -1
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

## Nothing of the olive ever goes through the glass: how far it reaches toward each side depends on which way it points.
## Give it a place and a way to point, and get back the nearest place where it fits.
func fits_(p: Vector2, a: float) -> Vector2:
	for k in 3: for d in [-1.0, 1.0]:
		var n := Vector2(d, -WIDE).normalized()
		var far: float = maxf(.48, .76 * cos(angle_difference(a, n.angle())) + .12)
		var over_: float = (p - Vector2(0, TIP)).dot(n) + far
		if over_ > 0 and p.y < RIM: p -= n * over_
	return p

## Is a tip at this spot on the red end?
func soft(p: Vector2) -> bool: return absf(angle_difference((p - o).angle(), oa)) < deg_to_rad(tu("soft"))

func _home(i: int) -> void: pick[i].merge({x = -2.1 if i == 0 else 2.1, y = 4.1, vx = 0.0, vy = 0.0, jab = 0.0, cool = 0.0, hurt = 0.0, got = false, wait_ = randf_range(.6, 1.2)}, true)

func bout() -> int:
	while pips.max() < need: await _olive_()
	return 0 if pips[0] > pips[1] else 1

func _olive_() -> void:
	num += 1
	ans = -9
	Dress.say(top, "Get the olive out" if maxi(pips[0], pips[1]) < need - 1 else "This one could win it")
	var a: Array = await N.agree("olive", [randf_range(-.8, .8), randf() * TAU, [-1.0, 1.0].pick_random() * randf_range(.5, .9)])
	await N.meet("drop")
	for i in 2: _home(i)
	o = Vector2(a[0], 6.0)
	o_to = o
	ov = Vector2(0, -3)
	goal = Vector2(-a[0], 3.4)
	oa = a[1]
	oa_to = oa
	os_ = a[2]
	t_olive = 0.0
	turn_on = .8
	falls = 0
	to_i = -1
	to_t = 0.0
	olive.visible = true
	held = -1
	loose = true
	G.sfx("blip", .8)
	while ans == -9: await get_tree().process_frame
	loose = false
	var s: Dictionary = two[ans]
	pick[ans].got = true
	point(ans)
	Dress.say(top, "%s got it out" % name_(s))
	G.sfx("pluck")
	G.sfx("ding", 1 + pips[ans] * .1)
	Fx.burst(W, face_(pick[ans].x, pick[ans].y, 1.4), ["ffc46a", "ffe2a6", "9ac42a"], 14, 5.0, .12, .05)
	s.g.pop(10)
	s.g.mood = "happy"
	kick(.12)
	for q in locals(): if q == two[1 - ans]: G.buzz(q.p)
	await wait(1.05)
	s.g.mood = "idle"
	held = -1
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
	if pick.size() < 2 or two.size() < 2 or olive == null: return
	if loose and held < 0: t_olive += STEP
	if held >= 0:
		held_t += STEP
		o = Vector2(pick[held].x, pick[held].y)
		o_to = o
		ov = Vector2.ZERO
	# the olive: bobs about in the middle of the drink, and drifts out of the way of anything close
	if N.boss or practice:
		if loose and held < 0:
			turn_on -= STEP
			if turn_on <= 0:
				turn_on = randf_range(1.0, 2.0)
				goal.x = randf_range(-1, 1) * 1.1
			goal.y = 3.55 + sin(t_olive * 1.9) * .2
			var f := (goal - o) * 3.4 - ov * 2.2
			for q in pick:
				var d := o - Vector2(q.x, q.y)
				if d.length() < 1.25 and q.jab <= 0: f += d.normalized() * (1.25 - d.length()) * tu("shy")
			ov += f * STEP
			# it rolls over lazily. After a knock on the skin the red end swings round to whoever did it, and waits there
			to_t = maxf(0, to_t - STEP)
			if to_t > 0 and to_i >= 0:
				var off := angle_difference(oa, (Vector2(pick[to_i].x, pick[to_i].y) - o).angle())
				os_ = move_toward(os_, clampf(off * 9, -9, 9), STEP * 90)
			else: os_ = move_toward(os_, signf(os_ + .001) * tu("roll"), STEP * 9)
			oa = wrapf(oa + os_ * STEP, -PI, PI)
			o += ov * STEP
			var in_ := fits_(o, oa)
			if in_ != o:
				ov = ov.slide((o - in_).normalized()) * .8
				o = in_
	elif loose and held < 0:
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
		var mine_ := held == i
		if go_ and q.cool <= 0 and not mine_:
			var at_o := o - Vector2(q.x, q.y)
			var to: Vector2 = v.normalized() if v.length() > .3 else at_o.normalized()
			# near enough right is right
			if at_o.length() < 1.9 and absf(to.angle_to(at_o)) < .9: to = at_o.normalized()
			q.vx = to.x * 11.5
			q.vy = to.y * 11.5
			q.jab = .17
			q.cool = .5
			G.sfx("swish", 1.3)
		if q.jab <= 0:
			# with an olive on the end it is slow going, and slowest straight up
			var g_: float = .5 if mine_ else 1.0
			q.vx += (v.x * 32 * g_ - q.vx * 6.5) * STEP
			q.vy += (v.y * 32 * (g_ * .44 * (1 + .32 * falls) / tu("heavy") if mine_ and v.y > 0 else g_) - q.vy * 6.5) * STEP
		q.x += q.vx * STEP
		q.y = clampf(q.y + q.vy * STEP, TIP + .3, OUT + .1 if mine_ else TOP + .45)
		var w: float = maxf(.05, half_at(minf(q.y, RIM)) - (.5 if mine_ else .16))
		q.x = clampf(q.x, -w, w)
		if mine_:
			var f_ := fits_(Vector2(q.x, q.y + .12), -PI / 2)
			q.x = f_.x
			q.y = f_.y - .12
		if mine_ and loose and ans == -9 and q.y >= OUT: ask("got%d" % num, "got", [num, i])
		if q.jab > 0 and loose and held == 1 - i and held_t > .3:
			# they have it: hit it, or them, and it falls back in
			var h_ := Vector2(pick[held].x, pick[held].y)
			if Vector2(q.x, q.y).distance_to(h_) < .62:
				q.jab = 0.0
				ask("drop%d" % num, "drop", [num, i, signf(q.vx + .001)])
		elif q.jab > 0 and loose and held < 0 and ans == -9:
			if Vector2(q.x, q.y).distance_to(o) < REACH + (.16 if soft(Vector2(q.x, q.y)) else 0.0):
				if soft(Vector2(q.x, q.y)): ask("hook%d" % num, "hook", [num, i])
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
			if held < 0 and e.hurt <= 0 and Vector2(q.x - e.x, q.y - e.y).length() < .5: ask("clash%d" % i, "clash", [i, signf(e.x - q.x) if absf(e.x - q.x) > .02 else (1.0 if i == 0 else -1.0)])

func pointed(s: Dictionary) -> Vector2:
	var q: Dictionary = pick[side_in(s)]
	var v := mouse_() - at(Vector3(q.x, q.y, 1.0))
	return Vector2.ZERO if v.length() < 6 else (v / 42).limit_length(1)

func _bot_pick(i: int) -> Array:
	var q: Dictionary = pick[i]
	if held == i:
		# up and out, leaning away from the other one
		var e: Dictionary = pick[1 - i]
		var d_ := q.x - e.x as float
		return [Vector2(signf(d_ + .001) * (.55 if absf(d_) < 1.3 and absf(q.x) < 1.6 else 0.0), 1.0).normalized() * skill01(.75, 1.0), false]
	q.wait_ -= STEP
	q.lag -= STEP
	if held == 1 - i:
		var to_ := o - Vector2(q.x, q.y)
		var hit_: bool = q.wait_ <= 0 and to_.length() < 1.3
		if hit_: q.wait_ = skill01(1.1, .5) * randf_range(.8, 1.4)
		return [to_.normalized(), hit_]
	if q.lag <= 0:
		q.lag = skill01(.3, .1)
		# round to the red end first, then straight in
		var r_ := Vector2.from_angle(oa + os_ * .16)
		q.near_ = absf(angle_difference((Vector2(q.x, q.y) - o).angle(), oa)) < deg_to_rad(skill01(75, 48))
		q.T = o + ov * .1 + r_ * (.35 if q.near_ else 1.15) + Vector2(randf_range(-.4, .4), randf_range(-.4, .4)) * skill01(1.0, .4)
	var d: Vector2 = q.T - Vector2(q.x, q.y)
	var go_: bool = q.wait_ <= 0 and (q.get("near_", false) or randf() < .02) and Vector2(q.x, q.y).distance_to(o) < 1.5
	if go_: q.wait_ = skill01(1.35, .6) * randf_range(.7, 1.3)
	return [d.normalized() if d.length() > .8 or go_ else d.normalized() * .3, go_]

func allow(n: String, a: Array) -> bool:
	match n:
		"got": return a[0] == num and ans == -9 and loose and held == a[1]
		"hook": return a[0] == num and ans == -9 and loose and held < 0
		"drop": return a[0] == num and ans == -9 and loose and held == 1 - a[1]
		"clash", "tok": return loose
	return super(n, a)

func on_ev(n: String, a: Array) -> void:
	super(n, a)
	match n:
		"got": if a[0] == num: ans = a[1]
		"hook":
			if a[0] != num or pick.size() < 2: return
			held = a[1]
			held_t = 0.0
			hold_ = 2
			pick[held].jab = 0.0
			pick[held].vx *= .1
			# a bot across the glass needs a moment to notice
			pick[1 - held].wait_ = skill01(.8, .2) * randf_range(.8, 1.4)
			pick[held].vy *= .1
			G.sfx("pluck")
			two[held].g.pop(6)
			Dress.say(top, "Lift it out!" if you(two[held]) else "Knock it back in!" if you(two[1 - held]) else "%s has it" % two[held].p.name)
		"drop":
			if a[0] != num or held < 0: return
			var e: Dictionary = pick[held]
			var by: Dictionary = pick[1 - held]
			by.vx = -a[2] * 4.0
			by.hurt = .2
			hold_ -= 1
			if hold_ > 0:
				# one more and it is gone
				held_t = 0.0
				e.vx = a[2] * 5.0
				e.vy = -3.0
				two[held].g.pop(-5)
				G.sfx("hit", 1.6)
				for s in locals(): if s == two[held]: G.buzz(s.p)
				pop("Slipping!", o.x, 1.4, Color("ff9ac4"), o.y - 1.6)
				return
			falls += 1
			o = fits_(Vector2(e.x, minf(e.y, TOP)), PI / 2)
			o_to = o
			ov = Vector2(a[2] * 3.5, -3.5)
			os_ = 3.0 * a[2]
			to_t = 0.0
			oa = PI / 2
			oa_to = oa
			e.hurt = .45
			e.vx = a[2] * 4.0
			e.vy = 2.0
			two[held].g.pop(-8)
			for s in locals(): if s == two[held]: G.buzz(s.p)
			held = -1
			G.sfx("splash")
			kick(.12)
			Fx.burst(W, face_(o.x, o.y, 1.4), ["ffc46a", "ffe2a6"], 12, 4.0, .11, .05)
			Dress.say(top, "Back in it goes!")
			pop("Plop!", o.x, 1.4, Color("ffd84a"), o.y - 1.6)
		"tok":
			if a[0] != num or not loose: return
			ov = Vector2(a[2], a[3]) * 3.6
			to_i = a[1]
			to_t = 1.5
			G.sfx("pong", .8)
			pop("Tok!", o.x, 1.2, Color("d8f07a"), o.y - 1.6)
		"clash":
			if pick.size() < 2 or two.size() < 2: return
			var e: Dictionary = pick[1 - a[0]]
			e.hurt = .22
			e.jab = 0.0
			e.vx = a[1] * 5.5
			e.vy = 2.0
			G.sfx("hit", 1.6)
			two[1 - a[0]].g.pop(-6)
			pop("Clack!", e.x, 1.2, Color("fff0d0"), e.y - 1.8)
			for s in locals(): if s == two[1 - a[0]]: G.buzz(s.p)

func may_jeer() -> bool: return loose and t_olive > .4
func heckle(_by: Dictionary, side: int) -> void:
	G.sfx("glass")
	kick(.25)
	ov += Vector2(randf_range(-3, 3), 2.5)
	for i in 2:
		pick[i].hurt = .35
		pick[i].vx = (4.0 if side else -4.0)
	pop("Bump!", 0, 1.4, Color("ff9ac4"), 3.2)

func _process(dt: float) -> void:
	super(dt)
	for q in fizz:
		if not is_instance_valid(q.n): continue
		q.t = fmod(q.t + dt * q.v, 1.0)
		var y := lerpf(TIP + .5, TOP - .1, q.t)
		q.n.position = face_(q.x * (half_at(y) - .3) * .8 + sin(now * 3 + q.x * 9) * .04, y, .32)
		q.n.scale = Vector3.ONE * q.s * minf(1, minf(q.t, 1 - q.t) * 9)
	if live and not G.auto and fight:
		for s in locals(): if s in two and tapped(s): pick[side_in(s)].press = true
	if pick.size() < 2 or olive == null: return
	for i in 2:
		var q: Dictionary = pick[i]
		if not is_instance_valid(q.n): continue
		if fight: two[i].g.air = true
		var lift: float = q.get("lift", 0.0)
		q.lift = move_toward(lift, 1.0 if q.got else 0.0, dt * 3.5)
		var tip := Vector2(q.x, q.y).lerp(Vector2(-3.8 if i == 0 else 3.8, 6.0), smoothstep(0, 1, q.lift))
		# held from above, over the rim
		var hold := Vector2(-5.3 if i == 0 else 5.3, 6.0)
		q.n.position = face_(tip.x, tip.y, .95 + i * .12)
		q.n.rotation.z = -atan2(hold.x - tip.x, hold.y - tip.y)
		if q.got or held == i:
			olive.position = face_(tip.x, tip.y + .12, .72)
			olive.rotation.z = lerp_angle(olive.rotation.z, -PI / 2 - .1 + (sin(now * 22) * .3 if hold_ < 2 and not q.got else 0.0), minf(1, dt * 10))
	if held < 0 and (ans < 0 or loose):
		olive.position = face_(o.x, o.y, .72)
		olive.rotation.z = oa
