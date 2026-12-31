extends Parlor
## Baseball. Two against two. The pitcher picks a pitch in secret and the ball runs past four cups on its way to the bat:
## home run, triple, double, single. Swing as it goes over one. Miss and you are out.
const CUPS := [[-3.9, .6, "Single!"], [-1.2, .46, "Double!"], [1.4, .36, "Triple!"], [3.9, .28, "Home run!"]]
const FROM := 7.6
const LANE := 3.0
const BASES := [Vector2(0, .1), Vector2(3.0, -1.9), Vector2(0, -3.9), Vector2(-3.0, -1.9)]
var runs := [0, 0]
var hits := [0, 0]
var side := 0
var out_ := 0
var inning := 1
var bat := {}
var arm := {}
var runners := []         ## {base, n}
var ball: Node3D
var pitch := 0
var flying := false
var begun := 0.0
var bat_n: Node3D
var line := [{}, {}]        ## runs by inning, for the scoreboard
var sign_: Node3D
var wind := 0.0            ## the pitcher winding up, 0 to 1
var what := ""             ## what the pitcher is doing

func _ready() -> void:
	shoves = false
	jumps = false
	scene(24.6, 13.6, 11.5, 17.2, Vector3(0, 1.1, .2))
	board_y = .4
	tags = false
	_begin()

func _play() -> void:
	await deal()
	level()
	draw_sides_()
	await draw_sides()
	_room()
	runs = [0, 0]
	hits = [0, 0]
	line = [{}, {}]
	wind = 0.0
	what = ""
	board = {}
	for r in runners: if is_instance_valid(r.n): r.n.queue_free()
	runners.clear()
	flying = false
	for s in S: s.merge({score = 0, card = "0 hits", hits_ = 0, still = true, big = 1.25, sip_ = 0.0, hot = false}, true)
	inning = 1
	side = 0
	_line_up(0)
	_tally()
	await versus([TEAMS[0][0], TEAMS[1][0]], ["You bat first", "You bat last"])
	await countdown("Swing as it passes a cup")
	live = true
	var n := int(tu("innings"))
	for k in n:
		inning = k + 1
		for h in 2:
			# no need to bat again when you are already ahead
			if k == n - 1 and h == 1 and runs[1] > runs[0]: break
			await _half(h, 99)
	var extra_ := 0
	while runs[0] == runs[1] and extra_ < 3:
		extra_ += 1
		inning = int(tu("innings")) + extra_
		Dress.say(top, "Extra innings!")
		G.sfx("drum")
		await wait(1.2)
		var far := [0, 0]
		for h in 2: far[h] = await _half(h, 1)
		# one batter each: with nobody home, the longest hit takes it
		if runs[0] == runs[1] and far[0] != far[1]:
			var k_ := 0 if far[0] > far[1] else 1
			runs[k_] += 1
			line[k_][inning] += 1
		_tally()
	live = false
	var w := 0 if runs[0] > runs[1] else 1 if runs[1] > runs[0] else 0 if hits[0] > hits[1] else 1
	Dress.say(top, "That's the game!")
	await wait(1.1)
	finish_sides(w)

func draw_sides_() -> void: together = false

func _tally() -> void:
	for k in 2: tally[k] = "%d run%s" % [runs[k], "" if runs[k] == 1 else "s"]
	_score()

## The scoreboard out in the field: every inning, the runs, whose turn it is and how many are out.
func _score() -> void:
	if not is_instance_valid(sign_): return
	for c in sign_.get_children(): c.free()
	var n := maxi(int(tu("innings")), inning)
	var step := minf(1.05, 3.6 / n)
	var x0 := -.55
	var cream := "fff0d0"
	for i in n:
		var here: bool = i + 1 == inning
		Kit.text3(sign_, str(i + 1) if i < int(tu("innings")) else "+", .5, "ffd84a" if here else "a99bc8", Vector3(x0 + i * step, 1.0, .02))
	Kit.text3(sign_, "Runs", .46, "a99bc8", Vector3(3.35, 1.0, .02))
	for k in 2:
		var y := .34 - k * .68
		if live and k == side: Kit.paper(sign_, Kit.rrect(8.1, .64, .1), "5a3a8a", Vector3(0, y, 0))
		Kit.paper(sign_, Kit.rrect(2.6, .5, .08), tint(k), Vector3(-2.7, y, .01))
		var l := Kit.text3(sign_, tabs[k] if tabs[k] else TEAMS[k][0], .32, cream if tint(k).get_luminance() < .4 else Kit.INK, Vector3(-2.7, y, .03))
		var w: float = l.get_aabb().size.x
		if w > 2.4: l.scale = Vector3.ONE * 2.4 / w
		for i in n:
			var been: bool = line[k].has(i + 1)
			Kit.text3(sign_, str(line[k][i + 1]) if been else "-", .56, cream if been else "7a6a9a", Vector3(x0 + i * step, y, .03))
		Kit.text3(sign_, str(runs[k]), .72, "ffd84a", Vector3(3.35, y, .03))
	Kit.text3(sign_, "Outs", .46, cream, Vector3(-3.25, -1.04, .02))
	for i in int(tu("outs")):
		Kit.paper(sign_, Kit.ell(.2, .2, 20), "f03a22" if i < out_ else "1c1240", Vector3(-2.3 + i * .52, -1.04, .03))
		Kit.paper(sign_, Kit.ell(.24, .24, 20), "fff0d0", Vector3(-2.3 + i * .52, -1.04, .02))
	Kit.text3(sign_, "Extra inning" if inning > int(tu("innings")) else "%s of inning %d" % ["Bottom" if side else "Top", inning], .46, cream, Vector3(2.0, -1.04, .02))

## Who stands where: the batting pair on the left, the others on the right.
func _line_up(k: int) -> void:
	side = k
	var a := on_side(k)
	var b := on_side(1 - k)
	bat = a[a[0].get("ups", 0) + a[1].get("ups", 0) & 1]
	arm = b[bat.get("ups", 0) & 1]
	for s in S:
		var home: bool = s in a
		var at_ := Vector2(-9.0, LANE + .1) if s == bat else Vector2(9.0, LANE + .1) if s == arm else Vector2(-8.8, -1.6) if home else Vector2(8.8, -1.6)
		# across the field it is a long way round: behind the diamond, never through the cups
		s.path = [at_] if phase != "play" or absf(s.x - at_.x) < 9 else [Vector2(s.x, -5.3), Vector2(at_.x, -5.3), at_]
		s.dx = .6 if home else -.6
		if s.x == 0 and s.z == 0 or phase != "play": put(s, at_.x, at_.y)

func _half(k: int, most: int) -> int:
	out_ = 0
	var ups := 0
	var best := 0
	for r in runners: r.n.queue_free()
	runners.clear()
	_line_up(k)
	if not line[k].has(inning): line[k][inning] = 0
	_tally()
	Dress.say(top, "%s to bat" % tabs[k] if k == 0 and inning == 1 else "Swap! %s to bat" % tabs[k])
	G.sfx("ding")
	await wait(1.6)
	while out_ < int(tu("outs")) and ups < mini(most, 4):
		var got_: int = await _up()
		best = maxi(best, got_)
		ups += 1
		if inning >= int(tu("innings")) and k == 1 and runs[1] > runs[0] and most > 1: break
	return best

func _up() -> int:
	_line_up(side)
	Dress.say(top, "You are batting" if you(bat) else "Pick a pitch" if you(arm) else "%s is up to bat" % bat.p.name)
	var o: Node3D = ball
	o.visible = true
	wind = 0.0
	what = "Choosing a pitch"
	board = {}
	await wait(.5)
	pitch = await N.decide(arm.p, "pitch", _bot_pitch if G.auto else _my_pitch, _bot_pitch)
	board = {}
	# the wind-up, so everybody can see it coming
	what = "Winding up"
	Dress.say(top, "Get ready!" if you(bat) else "Here comes the pitch")
	G.sfx("tick")
	begun = await N.meet("pitch", 1.0)
	create_tween().tween_property(self, "wind", 1.0, .8)
	while N.clock() < begun: await get_tree().process_frame
	arm.g.pop(8)
	G.sfx("whoosh", 1.2)
	what = ""
	wind = 0.0
	flying = true
	o.visible = true
	var c: int = await N.decide(bat.p, "swing", _bot_swing if G.auto else _my_swing, _bot_swing)
	flying = false
	bat.ups = bat.get("ups", 0) + 1
	bat.g.pop(9)
	create_tween().tween_property(bat_n, "rotation:z", -1.9, .1)
	create_tween().tween_property(bat_n, "rotation:z", -.3, .3).set_delay(.25)
	if c < 0:
		G.sfx("swish", .8)
		out_ += 1
		_score()
		pop("Out!", bat.x + 1.5, bat.z, Color("ff8d74"), .3)
		Dress.say(top, "Out!")
		bat.g.mood = "sad"
		if bat.p.human: G.sfx("lose")
		create_tween().tween_property(o, "position", Vector3(-11, 1, LANE + 2), .25)
		await wait(1.2)
		bat.g.mood = "idle"
		return 0
	G.sfx("hit", 1.5)
	kick(.08 + c * .06)
	var to := Vector3(CUPS[c][0], 1.5, LANE - .1)
	var from := o.position
	var tw := create_tween()
	tw.tween_method(func(k: float): o.position = from.lerp(to, k) + Vector3(0, sin(k * PI) * (1.6 + c * .5), 0), 0.0, 1.0, .38)
	await wait(.38)
	G.sfx("sink")
	Fx.burst(W, to + Vector3(0, .3, 0), ["ffb81c", "fff0d0"], 10 + c * 6, 4.5 + c, .13, .5)
	o.visible = false
	Dress.say(top, CUPS[c][2])
	pop(CUPS[c][2], CUPS[c][0], LANE - .6, G.loud(bat.p), .5)
	bat.hits_ += 1
	hits[side] += 1
	bat.card = "%d hit%s" % [bat.hits_, "" if bat.hits_ == 1 else "s"]
	if c == 3: G.sfx("win", 1.2)
	await _advance(c + 1)
	await wait(.5)
	return c + 1

## Everybody on the bases moves up that many.
func _advance(n: int) -> void:
	var h := BASES[0]
	var o := Garnish.make(W, bat.p.ch, Vector3(h.x, .05, h.y), .46)
	runners.append({base = 0, n = o})
	for i in n:
		var home := []
		for r in runners:
			r.base += 1
			var to: Vector2 = BASES[r.base % 4]
			r.n.walk = true
			r.n.face = signf(to.x - r.n.position.x) * .5
			create_tween().tween_property(r.n, "position", Vector3(to.x, .05, to.y), .3)
			if r.base == 4: home.append(r)
		G.sfx("step", 1.2 + i * .1)
		await wait(.32)
		for r in home:
			runners.erase(r)
			runs[side] += 1
			line[side][inning] = line[side].get(inning, 0) + 1
			bat.score += 1
			_tally()
			pop("Run!", 0, .4, Color("9ff0c8"), .1)
			G.sfx("ding", 1.3)
			r.n.queue_free()
			await wait(.12)
	for r in runners: r.n.walk = false

# ---------- the pitch ----------
func _secs() -> float: return [.85, 2.1, 2.1][pitch] / tu("speed")
func _ball_x(t: float) -> float:
	var k := t / _secs()
	if pitch == 2:
		# out to the middle, back again, and then home
		if k < .32: return lerpf(FROM, 0.3, ease(k / .32, .7))
		if k < .52: return lerpf(.3, 3.4, smoothstep(0, 1, (k - .32) / .2))
		return lerpf(3.4, -FROM, (k - .52) / .48)
	# the slow one leaves the hand like a fast one, and then hangs
	if pitch == 1: return lerpf(FROM, -FROM, k / .55 * .42 if k < .55 else .42 + (k - .55) / .45 * .58) if k > .16 else lerpf(FROM, -FROM, k * .764)
	return lerpf(FROM, -FROM, k)

func _over(x: float) -> int:
	for i in 4: if absf(x - CUPS[i][0]) < CUPS[i][1] * tu("window"): return i
	return -1

func _my_pitch() -> int:
	# three ways to press, and nothing on the screen gives it away
	var t := 0.0
	while t < tu("think"):
		await get_tree().process_frame
		if not G._pause: t += get_process_delta_time()
		var w := way(arm)
		if w >= 0:
			G.sfx("pick")
			return [2, 2, 0, 1][w]
	return randi() % 3

func _bot_pitch() -> int:
	await wait(randf_range(.6, 1.2))
	return randi() % 3

func _my_swing() -> int:
	while true:
		await get_tree().process_frame
		var t := N.clock() - begun
		if t > _secs(): return -1
		if t > .05 and tapped(bat): return _over(_ball_x(t))
	return -1

func _bot_swing() -> int:
	var want := 0 if randf() < .4 else [0, 1, 2, 3].pick_random() as int
	var miss := randfn(0, CUPS[want][1] * skill01(1.15, .7)) + (randf_range(-.5, .5) if pitch != 1 else 0.0)
	while true:
		await get_tree().process_frame
		var t := N.clock() - begun
		if t > _secs(): return -1
		if _ball_x(t) <= CUPS[want][0] + miss: return _over(_ball_x(t))
	return -1

func _process(dt: float) -> void:
	super(dt)
	if not is_instance_valid(ball): return
	if flying:
		var t := maxf(0, N.clock() - begun)
		ball.position = Vector3(_ball_x(minf(t, _secs() * 1.05)), 1.95 + sin(t * 9) * .06, LANE - .1)
		ball.rotation.z += dt * 9
	elif ball.visible and what != "" and arm:
		# in the hand, then back and up as they wind up
		ball.position = Vector3(arm.x - 1.15 + wind * 1.7, 1.5 + wind * 1.5 + sin(now * 5) * .04, LANE + .5)
	for s in S: if s.get("path", []):
		var v: Vector2 = s.path[0] - Vector2(s.x, s.z)
		if v.length() <= .05: s.path.pop_front()
		else:
			var q := v.limit_length(dt * (21 if s.path.size() > 1 or absf(v.y) > 3 else 9))
			s.x += q.x
			s.z += q.y
			s.qx = s.x
			s.qz = s.z
	if bat: bat_n.position = Vector3(bat.x + 1.05, 1.0, bat.z + .35)
	bat_n.visible = live

func draw_on() -> void:
	# what each cup is worth, small, over it; and the shadow of the ball so you can judge it
	for c in CUPS:
		var a := at(Vector3(c[0], .15, LANE + 1.3))
		UI.text(ui, c[2].trim_suffix("!"), a, 21, UI.CREAM, UI.body())
	if bat and live and phase == "play":
		tag(bat, "Batting", tint(side) if tint(side).get_luminance() > .35 else Color("ff8d74"), 2.35)
		tag(arm, what if what else "Pitching", UI.CREAM if what == "" else Color("ffd84a"), 2.35)
		if (what == "Winding up" or flying) and bat in locals(): tip("Swing when the ball is over a cup")
	if flying and bat in locals():
		var b := at(ball.position + Vector3(0, .9, 0))
		ui.draw_colored_polygon(PackedVector2Array([b + Vector2(-13, -14), b + Vector2(13, -14), b + Vector2(0, 5)]), UI.INK)

	UI.pad(ui, ["Curve", "Curve", "Fast", "Slow"], 74)

## The tags say who is who, so only your own arrow is left out here.
func arrow(_s: Dictionary, _c: Color) -> void: pass

func extra() -> void:
	turn_ = -1
	super()

func _room() -> void:
	var g := Kit.grp(W)
	var m := Sets.mover(W)
	Kit.add(g, Kit.extrude(Sets.slab(-40, -25, 40, 7.6), 0), Kit.flat("1f6a48"), Vector3(0, -.06, 0), 1.0, {line = 0.0, rx = -PI / 2})
	for i in 7: Kit.add(g, Kit.extrude(Kit.poly([[-1.6, -20], [1.6, -20], [1.6, 7.5], [-1.6, 7.5]]), 0), Kit.flat("257552"), Vector3((i - 3) * 6.4, -.05, 0), 1.0, {line = 0.0, rx = -PI / 2})
	# the diamond
	var dirt := []
	for q in BASES: dirt.append([q.x * 1.42, -(q.y + 1.9) * 1.42 - .05])
	Kit.add(g, Kit.extrude(Kit.poly(dirt), 0), Kit.flat("d67f40"), Vector3(0, -.02, -1.9), 1.0, {line = .003, rx = -PI / 2})
	var in_ := []
	for q in BASES: in_.append([q.x * .72, -(q.y + 1.9) * .72])
	Kit.add(g, Kit.extrude(Kit.poly(in_), 0), Kit.flat("2f8a5c"), Vector3(0, .0, -1.9), 1.0, {line = 0.0, rx = -PI / 2})
	for q in BASES: Kit.add(g, Kit.extrude(Kit.poly([[-.36, 0], [0, -.36], [.36, 0], [0, .36]]), .1), Kit.flat("fff0d0"), Vector3(q.x, .05, q.y), 1.0, {line = .003, rx = -PI / 2})
	# the lane: a long bar with four cups let into it
	Kit.add(g, Kit.extrude(Kit.rrect(15.6, .5, .16), 1.9), "wood", Vector3(0, .3, LANE), 1.0, {line = .0034})
	Kit.add(g, Kit.extrude(Kit.rrect(15.0, 1.5, .3), 0), Kit.flat("c9743a"), Vector3(0, .56, LANE), 1.0, {line = 0.0, rx = -PI / 2})
	for i in 4:
		var c: Array = CUPS[i]
		Kit.add(g, Kit.extrude(Kit.rrect(c[1] * 2, 1.5, .1), 0), Kit.flat(["ffd35c", "ffb81c", "ff8a1f", "f03a22"][i]), Vector3(c[0], .57, LANE), 1.0, {line = 0.0, rx = -PI / 2})
		Props.party_cup(g, Vector3(c[0], .56, LANE - .1), [1.18, 1.0, .84, .7][i], ["aqua", "mustard", "orange", "tomato"][i], .75)
	# the scoreboard
	for x in [-3.4, 3.4]: Kit.stick(g, Vector2(x, 0), Vector2(x, 1.0), .16, .16, "2a1024", -7.0)
	Props.cut(g, Kit.rrect(9.2, 3.2, .2), "mustard", Vector3(0, 1.95, -6.9), .3, {inset = .09})
	Kit.paper(g, Kit.rrect(8.7, 2.75, .12), "2a1a5a", Vector3(0, 1.95, -6.6))
	sign_ = Kit.grp(W, 0, 1.95, -6.56)
	# night game: the stand, the lights and the crowd
	var q_ := Sets.back(W, cam, ["1c1448", "d2587a", 4.6], 2.6)
	Sets.stars(q_[1], Rect2(-12, 4.6, 24, 2.2), .05, 24)
	Sets.moon(q_[0], Vector3(-6.7, 5.3, .1), .9)
	Sets.rise(q_[0], [[-24, 5.0], [-10.2, 4.9], [-9.3, 4.0], [-5, 3.9], [-4, 3.2], [4.2, 3.2], [5.4, 4.3], [9, 4.4], [10, 5.2], [24, 5.2]], "6a2a6e", .2)
	for x in [-11.0, -4.4, 4.8, 11.2]: Sets.far_palm(q_[0], x, 2.0, .52, .3 if x < 0 else -.3, "3a1a5c", .3)
	Kit.bake(q_[0], [q_[1]])
	Kit.add(g, Kit.extrude(Kit.poly([[-30, 0], [30, 0], [30, 1.5], [-30, 1.5]]), .3), Kit.flat("0f8f89"), Vector3(0, 0, -7.4), 1.0, {line = .003})
	for i in 12: Kit.paper(g, Kit.bez(-1.15, 0, [[-1.1, -.75, 1.1, -.75, 1.15, 0]]), ["f03a22", "fff0d0", "ffb81c"][i % 3], Vector3((i - 5.5) * 2.4, 1.46, -7.22))
	# three rows of seats, each a step further up, and full
	for k in 3:
		var y := 1.5 + k * .95
		Kit.paper(g, Sets.slab(-30, 0, 30, y + .1), ["6a3a8e", "57307c", "452668"][k], Vector3(0, 0, -7.9 - k * .5))
		Sets.crowd(m, -14.5 + k * .4, 14.5, y + .28, -7.86 - k * .5 + .02 - .4, ["2c1450", "35185c", "3f1f68"][k], .56, 4.0 + k, 4 + k)
	for d in [-1, 1]:
		Kit.stick(g, Vector2(d * 9.6, 0), Vector2(d * 9.6, 6.6), .13, .1, "2a1024", -7.8)
		Kit.add(g, Kit.extrude(Kit.rrect(2.7, 1.5, .16), .2), Kit.flat("2a1024"), Vector3(d * 9.6, 6.9, -7.7), 1.0, {line = .002})
		for i in 6: Kit.paper(g, Kit.ell(.29, .29, 18), "fff3b0", Vector3(d * 9.6 + (i % 3 - 1) * .8, 6.58 + i / 3 * .66, -7.5))
	Kit.bake(g)
	ball = Kit.grp(W)
	Kit.add(ball, Kit.ball(), Kit.paint("ffffff", "e6cfae"), Vector3.ZERO, .34, {line = .0034})
	for d in [-1, 1]: Kit.add(ball, Kit.ring(.28, .03), Kit.flat("f03a22"), Vector3(0, 0, d * .2), 1.0, {line = 0.0, rx = PI / 2})
	ball.visible = false
	bat_n = Kit.grp(W)
	bat_n.rotation.z = -.3
	Kit.add(bat_n, Kit.extrude(Kit.bez(-.07, -.2, [[.07, -.2], [.08, .6, .2, 1.0, .2, 1.7], [.2, 2.0, -.2, 2.0, -.2, 1.7], [-.2, 1.0, -.08, .6, -.07, -.2]]), .2), "mustard", Vector3.ZERO, 1.0, {line = .003})
