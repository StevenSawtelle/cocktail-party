extends Parlor
## Chandelier. Everybody's cup rides round on a turntable with a gold one, and slides in and out as it goes. Hold to charge a
## bounce, lean to aim it, let go. Whoever's cup it lands in takes one. In the gold one, everybody else does.
const FLY := .75
const SPOTS := 5
const FEET := [200.0, 247.0, 293.0, 340.0]
const MID := Vector2(0, .4)
const NEAR := 1.7          ## how far the softest and the hardest throw go, from the edge of the table
const FAR := 8.2
var plate: Node3D
var cups := {}
var balls := []            ## {n, from, to, t, s}
var over_ := false
var flips := 0.0
var turned := false

func _ready() -> void:
	close_up(18.4, 11.4, Vector3(0, 1.2, .8))
	_begin()

func _play() -> void:
	await deal()
	level()
	_room()
	over_ = false
	turned = false
	balls.clear()
	stock()
	for i in 4:
		var a := deg_to_rad(FEET[i])
		put(S[i], cos(a) * 6.6, sin(a) * 4.9 + .9)
		S[i].merge({still = true, big = 1.35, dx = -signf(S[i].x) * .5, dz = .6, sip_ = 0.0, hot = false, busy = 0.0, power = 0.0, up = false, aim = 0.0, clock = 0.0, want = -9, next = randf_range(.4, 1.6), off = Vector2.ZERO}, true)
		S[i].g.mood = "idle"
	flips = tu("time") / 2
	await countdown("Hold, aim, let go")
	live = true
	while not over_:
		await get_tree().process_frame
		var left := tu("time") - now
		Dress.say(top, "")
		drain(left, tu("time"))
		if not turned and now > flips:
			turned = true
			G.sfx("whoosh", .8)
			pop("Other way!", 0, .4, Color("ffd84a"), .6)
		if N.boss and left <= 0 and balls.is_empty(): N.tell("end")
	live = false
	await wait(.9)
	for s in S: s.hot = false
	await wrap_up("Time!")

func _angle(t: float) -> float:
	var f := func(u: float) -> float: return (.5 * u + .005 * u * u * tu("ramp") + .75 * sin(u * .7)) * tu("spin")
	return f.call(t) if t < flips else 2 * f.call(flips) - f.call(flips + (t - flips))

## Where somebody's cup is on the table at that time.
func _cup(i: int, t: float) -> Vector2:
	var a := i * TAU / SPOTS + _angle(t)
	return MID + Vector2(cos(a), sin(a)) * _out(i, t)

## How far from the middle. They slide along their slots, each in its own time, so no two throws are the same length.
func _out(i: int, t: float) -> float: return 2.35 + .72 * sin(t * (1.15 if i == 4 else .7 + .08 * i) + i * 2.1)

## Whose cup a ball coming down here lands in: a seat, 4 for gold, -1 for the table.
func _under(p: Vector2, t: float) -> int:
	for i in SPOTS: if p.distance_to(_cup(i, t)) < .74 * tu("window"): return i
	return -1

## A throw starts at the edge of the table in front of you and goes toward the middle, give or take your aim.
func _from(s: Dictionary) -> Vector2: return Vector2(s.x, s.z) + (MID - Vector2(s.x, s.z)).normalized() * 1.1
func _way(s: Dictionary) -> Vector2: return (MID - Vector2(s.x, s.z)).normalized().rotated(s.aim)
func _spot(s: Dictionary) -> Vector2: return _from(s) + _way(s) * lerpf(NEAR, FAR, s.power) * .8

func tick() -> void:
	for s in S:
		if not N.drives(s.p) or not live or over_: continue
		if s.busy > now or tu("time") - now < 0:
			s.power = 0.0
			s.up = false
			continue
		var hold := false
		var turn_to := 0.0
		if s.p.human and not G.auto:
			hold = holding_(s) and not swept()
			var v := Vector2(lean(s, "left", "right"), lean(s, "fwd", "back"))
			var side := _way(s).orthogonal() * -1.0
			# whichever way the mark would move for the key you press
			if v.length() > .3 and absf(side.dot(v)) > (.12 if not steers(s) else .035): turn_to = signf(side.dot(v))
		else:
			var b := _bot(s)
			hold = b[0]
			turn_to = b[1]
		s.aim = clampf(s.aim + turn_to * STEP * 1.1, -.62, .62)
		if hold:
			if not s.up: s.clock = 0.0
			s.up = true
			s.clock += STEP / 1.15 * tu("charge")
			# up to the top and back down again, for as long as you hold it
			s.power = pingpong(s.clock, 1.0)
		elif s.up:
			s.up = false
			_throw(s)

## Pick a cup, work out where it will be, and let go when the mark is on it.
func _bot(s: Dictionary) -> Array:
	if s.want == -9:
		if now < s.next: return [false, 0.0]
		var l := S.filter(func(o): return o != s)
		l.sort_custom(func(a, b): return a.score < b.score)
		s.want = 4 if randf() < skill01(.12, .3) else l[0 if randf() < .3 + .3 * skill() else randi() % 3].p.slot
		s.off = Vector2.from_angle(randf() * TAU) * absf(randfn(0, skill01(.75, .42)))
		s.stop = now + 3.2
	var to: Vector2 = _cup(s.want, now + FLY) + s.off
	var want := wrapf((to - _from(s)).angle() - (MID - Vector2(s.x, s.z)).angle(), -PI, PI)
	var d: float = want - s.aim
	if s.up and s.clock > .12 and _spot(s).distance_to(to) < .24 or now > s.stop:
		s.want = -9
		s.next = now + randf_range(.2, skill01(1.7, .8))
		return [false, 0.0]
	return [true, signf(d) if absf(d) > .03 else 0.0]

func _throw(s: Dictionary) -> void:
	s.busy = now + FLY + tu("wait")
	var p := _spot(s)
	N.req("throw", [s.p.slot, snappedf(now, .001), snappedf(p.x, .01), snappedf(p.y, .01)])

func _process(dt: float) -> void:
	super(dt)
	if not is_instance_valid(plate): return
	plate.rotation.y = -_angle(now)
	for i in cups:
		var a: float = i * TAU / SPOTS
		cups[i].position = Vector3(cos(a), 0, sin(a)) * _out(i, now) + Vector3(0, .16, 0)
	for b in balls.duplicate():
		var k: float = (now - b.t) / FLY
		if k < 1:
			# one bounce on the table, then up and in
			var h := sin(minf(1, k / .45) * PI / 2 + PI / 2) * 1.8 if k < .45 else sin((k - .45) / .55 * PI) * 2.1 + (k - .45) * 1.2
			b.n.position = b.from.lerp(b.to, k) + Vector3(0, h, 0)
			if k > .45 and not b.has("hit"):
				b.hit = true
				G.sfx("blip", 1.5)
			continue
		balls.erase(b)
		b.n.queue_free()
		if N.drives(b.s.p) and live: N.req("land", [b.s.p.slot, _under(Vector2(b.to.x, b.to.z), b.t + FLY), snappedf(b.to.x, .01), snappedf(b.to.z, .01)])

func allow(n: String, a: Array) -> bool:
	if n in ["land", "throw"]: return live and not over_
	return super(n, a)

func on_ev(n: String, a: Array) -> void:
	super(n, a)
	match n:
		"throw":
			var s: Dictionary = S[a[0]]
			var b := Kit.grp(W)
			Kit.add(b, Kit.ball(), Kit.paint("ffffff", "e6cfae"), Vector3.ZERO, .24, {line = .003})
			var f := _from(s)
			balls.append({n = b, from = Vector3(f.x, .9, f.y), to = Vector3(a[2], .62, a[3]), t = a[1], s = s})
			b.position = balls[-1].from
			s.g.pop(6)
			G.sfx("swish", 1.2)
		"land":
			var by: Dictionary = S[a[0]]
			var to: int = a[1]
			var p := Vector3(a[2], .62, a[3])
			if to < 0:
				G.sfx("step", .8)
				Fx.burst(W, p, ["fff0d0"], 4, 2.4, .08, .45)
				return
			Fx.burst(W, p + Vector3(0, .7, 0), ["ffb81c", "fff0d0"], 18 if to == 4 else 9, 6.0 if to == 4 else 4.0, .12, .45)
			G.sfx("sink")
			by.hits_ += 1
			if to == 4:
				pop("Everyone else!", by.x, by.z, G.loud(by.p), .3)
				G.sfx("win", 1.2)
				kick(.16)
			_land(S.filter(func(s): return s != by) if to == 4 else [S[to]])
		"end": over_ = true

func _land(l: Array) -> void:
	for s in l:
		s.score += 1
		s.sip_ = .9
		s.hot = true
		s.lit = now
		s.g.pop(-8)
		if s.p.human: kick(.1)
		pop("+1", s.x, s.z, Color("ff8d74"), .5)
	G.sfx("gulp")
	var stamp := now
	await wait(1.0)
	for s in l: if s.lit <= stamp: s.hot = false

func pack(s: Dictionary) -> Array: return [snappedf(s.get("power", 0.0), .01), snappedf(s.get("aim", 0.0), .01)]
func _ghost(s: Dictionary, dt: float) -> void:
	var r := N.read(s.p.slot, dt)
	if r.is_empty() or not s.has("power"): return
	s.power = lerpf(r[0][0], r[1][0], r[2])
	s.aim = lerpf(r[0][1], r[1][1], r[2])

func draw_on() -> void:
	if not live: return
	for s in S:
		if not s.has("power") or s.busy > now: continue
		var mine: bool = s in locals()
		if not mine and s.power <= .01: continue
		# a dotted line across the table, and a mark where it comes down. The harder you charge the further it goes
		var f := _from(s)
		var p := _spot(s)
		var c := G.loud(s.p)
		var n := maxi(2, int(f.distance_to(p) / .5))
		for i in range(1, n):
			var q := f.lerp(p, i / float(n))
			var o := at(Vector3(q.x, .62, q.y))
			ui.draw_circle(o, 6.0 if mine else 4.0, UI.INK, true, -1, true)
			ui.draw_circle(o, 3.6 if mine else 2.2, c, true, -1, true)
		var a := at(Vector3(p.x, .62, p.y))
		var r: float = (27.0 if mine else 17.0) + 5 * s.power
		ui.draw_set_transform(a, 0, Vector2(1, .62))
		ui.draw_arc(Vector2.ZERO, r, 0, TAU, 40, UI.INK, 10 if mine else 7, true)
		ui.draw_arc(Vector2.ZERO, r, 0, TAU, 40, c, 5 if mine else 3, true)
		ui.draw_set_transform(Vector2.ZERO)

func _room() -> void:
	Sets.hall(W, 23, 12.6, {floor = "7a2c86", alt = "862f92", style = "boom", wall = "2a1250", glow = "5a1f7a", wall2 = "38186a", paper = "none", trim = "ffb81c", rim = "4a1a5a", skirt = "ffb81c", carpet = "24103f", carpet2 = "2c144a"})
	var g := Kit.grp(W)
	var m := Sets.mover(W)
	# tall windows, with the lights of the strip outside
	for i in 5:
		var x := (i - 2) * 5.2
		var arch := func(w: float, h: float) -> PackedVector2Array: return Kit.bez(-w, 0, [[w, 0], [w, h], [w, h + w * 1.3, -w, h + w * 1.3, -w, h]])
		var n := Kit.grp(g, x, .9, -7.16)
		Kit.paper(n, arch.call(1.95, 3.0), Kit.INK)
		Kit.paper(n, arch.call(1.86, 3.0), "ffb81c", Vector3(0, 0, .01))
		Kit.paper(n, arch.call(1.64, 3.0), "35206e", Vector3(0, 0, .02))
		Kit.paper(n, Sets.slab(-1.64, 0, 1.64, 1.9), "7a2f7e", Vector3(0, 0, .022))
		var r := Sets.rng(i + 3)
		for k in 5:
			var w := .66
			var h := r.randf_range(.7, 2.7)
			var c := Kit.grp(n, -1.31 + k * .655, 0, .03 + (k % 2) * .004)
			Kit.paper(c, Sets.slab(-w / 2, 0, w / 2, h), ["241250", "1c0e40"][k % 2])
			for y in int(h / .36): for d in [-.16, .02, .2]: if r.randf() < .5: Kit.paper(c, Sets.slab(d - .05, 0, d + .05, .14), "ffc56a", Vector3(0, .16 + y * .36, .003))
		if i == 1: Kit.paper(n, Kit.ell(.5, .5, 30), "ffe9a8", Vector3(.5, 3.5, .025))
		for k in 4: Kit.paper(n, Sets.spark(.12, .035, 4), "ffe9a8", Vector3(r.randf_range(-1.2, 1.2), r.randf_range(3.0, 4.2), .025))
		Kit.paper(n, Sets.slab(-.05, 0, .05, 5.0), "ffb81c", Vector3(0, 0, .05))
		for y in [1.5, 3.0]: Kit.paper(n, Sets.slab(-1.64, -.04, 1.64, .04), "ffb81c", Vector3(0, y, .05))
		Kit.trim(n)
		# heavy drapes tied back on either side
		for d in [-1, 1]: Kit.paper(n, Kit.bez(d * 2.35, 5.6, [[d * .75, 5.6], [d * 1.0, 4.0, d * 1.5, 2.7, d * 2.0, 2.2], [d * 1.8, 1.4, d * 1.75, .7, d * 1.7, -.2], [d * 2.6, -.2], [d * 2.5, 2.0, d * 2.5, 4.0, d * 2.35, 5.6]]), "b8261f" if d < 0 else "a01f1c", Vector3(0, 0, .07))
	table("b8261f", "ffb81c", 4.6, 1.0)
	# the chandelier itself, just over everybody's heads
	for d in [-1, 1]: _lamp(m, d * 6.3)
	for x in [-10.8, 10.8]: Sets.plant(g, Vector3(x, 0, -5.8), .95, 0)
	# the turntable
	plate = Kit.grp(W, 0, .42, .4)
	var b := Kit.grp(plate)
	Kit.add(b, Kit.lathe([[0, 0], [3.75, 0], [3.8, .08], [3.75, .16], [0, .16]], 64), Kit.flat("2a1434"), Vector3.ZERO, 1.0, {line = .003})
	for i in SPOTS:
		# the slot each one slides in
		var a := i * TAU / SPOTS
		for e in [[2.3, .3, Kit.INK, .165], [2.2, .2, "5a3a78", .172]]: Kit.add(b, Kit.extrude(Kit.rrect(e[0], e[1], e[1] * .49), 0), Kit.flat(e[2]), Vector3(cos(a) * 2.35, e[3], sin(a) * 2.35), 1.0, {line = 0.0}).rotation = Vector3(-PI / 2, -a, 0)
	Kit.add(b, Kit.lathe([[0, .16], [.62, .16], [.5, .34], [.2, .42], [.2, .62], [0, .7]], 30), "mustard", Vector3.ZERO, 1.0, {line = .003})
	Kit.bake(b)
	cups.clear()
	for i in 4:
		var n := Kit.grp(plate, 0, .16, 0)
		var col := G.colour(S[i].p).to_html(false)
		Kit.add(n, Kit.lathe([[0, 0], [.4, 0], [.611, .96], [.531, .96], [.36, .12], [0, .12]], 30, true, [[0, 0], [.4, 0], [.6, .92], [.67, .96], [.6, 1.03], [0, 1.03]]), Kit.flat(col), Vector3.ZERO, 1.1, {line = .0034})
		Kit.add(n, Kit.lathe([[.6, .9], [.67, .96], [.6, 1.03], [.5, .97], [.5, .92], [.6, .9]], 30), Kit.flat("fff0d0"), Vector3.ZERO, 1.1, {line = 0.0})
		Kit.add(n, Kit.lathe([[0, .86], [.52, .86]], 26), Kit.flat("ffd35c"), Vector3.ZERO, 1.1, {line = 0.0})
		cups[i] = n
	# the gold one rides round with the rest
	var t := Kit.grp(plate, 0, .16, 0)
	Kit.add(t, Kit.lathe([[0, 0], [.46, 0], [.69, 1.08], [.59, 1.08], [.42, .14], [0, .14]], 30, true, [[0, 0], [.46, 0], [.68, 1.05], [.76, 1.09], [.68, 1.17], [0, 1.17]]), Kit.flat("ffc53d"), Vector3.ZERO, 1.0, {line = .0034})
	Kit.add(t, Kit.lathe([[.68, 1.04], [.76, 1.09], [.68, 1.17], [.6, 1.1], [.68, 1.04]], 30), Kit.flat("fff0d0"), Vector3.ZERO, 1.0, {line = 0.0})
	Kit.add(t, Kit.lathe([[0, .97], [.59, .97]], 26), Kit.flat("ff8a1f"), Vector3.ZERO, 1.0, {line = 0.0})
	for k in 5: Kit.add(t, Kit.extrude(Sets.spark(.2, .08, 5), 0), Kit.flat("fff0d0"), Vector3(sin(k * TAU / 5) * .605, .56, cos(k * TAU / 5) * .605), 1.0, {line = 0.0, ry = k * TAU / 5, rx = .21})
	cups[4] = t

func _lamp(m: Sets.Mover, x: float) -> void:
	var c := Kit.grp(m, x, 5.7, -5.4)
	c.scale = Vector3.ONE * .62
	Kit.stick(c, Vector2(0, 0), Vector2(0, 6), .07, .07, "2a1024")
	for q in [[3.4, -.4], [2.0, .7]]:
		Kit.add(c, Kit.lathe([[q[0], 0], [q[0] + .12, .1], [q[0], .2], [q[0] - .12, .1], [q[0], 0]], 40), "mustard", Vector3(0, q[1], 0), Vector3(1, 1, .4), {line = .003})
		for i in 8:
			var a := i * TAU / 8 + .2
			Kit.add(c, Kit.lathe([[0, 0], [.12, 0], [.12, .5], [0, .5]], 10), Kit.flat("fff0d0"), Vector3(cos(a) * q[0], q[1] + .15, sin(a) * q[0] * .4), 1.0, {line = .002})
			Kit.paper(c, Kit.bez(-.1, 0, [[.1, 0], [.16, .2, .02, .3, 0, .46], [-.02, .3, -.16, .2, -.1, 0]]), "ffd35c", Vector3(cos(a) * q[0], q[1] + .68, sin(a) * q[0] * .4 + .05))
			Kit.paper(c, Kit.poly([[0, .1], [.13, -.12], [0, -.45], [-.13, -.12]]), "bfeef4", Vector3(cos(a) * q[0], q[1] - .1, sin(a) * q[0] * .4 + .1))
	for d in [-1, 1]: Kit.stick(c, Vector2(d * 3.3, -.3), Vector2(0, 3.0), .04, .04, "2a1024")
	Kit.bake(c)
	m.add(c, "swing", .03, .8, x)
