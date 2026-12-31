extends Arena
## Shopping Cart Derby. Two teams, two carts, the same hill. One rides in the cart and steers, the other pushes and hops.
## Halfway down they change places. The most shopping at the bottom wins.
## Whoever steers works out where their own cart is, so it never feels late. The host says who got what.
const MIDS := [-4.45, 4.45]
const SIDE := 2.75        ## how far a cart can go from the middle of its road
const HERE := -.4         ## where the carts are on the screen, however far they have come
const SEE := 46.0         ## things further off than this are not there yet
const WORTH := [1, 2, 3]  ## ice, limes, a golden bottle
enum {ICE, LIME, GOLD, CONES, BUMP, CAR, LOOSE}
var LONG: float:
	get: return tu("long")
var C := []               ## one entry for each cart
var things := []          ## [how far, side, what]
var clock := 0.0
var done_at := [INF, INF]
var shut_ := false

func _ready() -> void:
	together = true
	shoves = false
	jumps = false
	bumps = false
	keep = false
	scene(18.6, 11.0, 7.4, 15.0, Vector3(0, 2.3, -3.6))
	_begin()

func _play() -> void:
	await deal()
	await draw_sides()
	level()
	var sd: int = await N.agree("hill", randi())
	things = []
	_chart(sd)
	Rooms.hill(W, cam, -SEE)
	C.clear()
	shut_ = false
	done_at = [INF, INF]
	clock = 0.0
	for t in 2:
		var m := on_side(t)
		C.append({m = m, turn = 0, d = 0.0, x = 0.0, vx = 0.0, v = 0.0, y = 0.0, vy = 0.0, down = 0.0, safe = 0.0, bag = 0, got = {}, shown = {}, push = false, lane = null, cart = null, T = 0.0, lag = 0.0, hold = 0.0, to = 0.0, heap = []})
		_lane(t)
		_cart(t)
		for i in 2: m[i].merge({still = true, score = 0, card = "", big = .95, mark = 0, hop_t = 0.0}, true)
		_seats(t)
	_ends()
	_count()
	await versus([TEAMS[0][0], TEAMS[1][0]], ["%s steers, %s pushes" % [C[0].m[0].p.name, C[0].m[1].p.name], "%s steers, %s pushes" % [C[1].m[0].p.name, C[1].m[1].p.name]])
	await countdown("Fill the cart. Do not crash")
	await N.meet("off")
	live = true
	Dress.say(top, _job())
	while not shut_: await get_tree().process_frame
	live = false
	phase = "wait"
	for s in S: s.score = C[side_of(s)].bag
	var w := 0
	if C[0].bag != C[1].bag: w = 0 if C[0].bag > C[1].bag else 1
	else: w = 0 if done_at[0] <= done_at[1] else 1
	Dress.say(top, "%s got the most" % tabs[w])
	G.sfx("cheer")
	for s in on_side(w): s.g.mood = "happy"
	for s in on_side(1 - w): s.g.mood = "sad"
	await wait(1.8)
	finish_sides(w)

func steerer(t: int) -> Dictionary: return C[t].m[C[t].turn]
func pusher(t: int) -> Dictionary: return C[t].m[1 - C[t].turn]
func _count() -> void: for t in 2: tally[t] = "%d in the cart" % C[t].bag
func _job() -> String:
	if G.duo or C.is_empty(): return "Downhill!"
	return "You steer" if steerer(side_of(me)) == me else "You push"

func _seats(t: int) -> void:
	var a := steerer(t)
	var b := pusher(t)
	for s in [a, b]: s.g.mood = "idle"
	a.merge({dx = 0.0, dz = .5}, true)
	b.merge({dx = 0.0, dz = .5}, true)

# ---------- the hill ----------
## The same things on both sides. It starts kind and ends mean, with a clear stretch in the middle to change places.
func _chart(sd: int) -> void:
	var r := Sets.rng(sd)
	var d := 26.0
	while d < LONG - 14:
		var u := d / LONG
		if absf(d - LONG / 2) < 24:
			d += 6
			continue
		var x := r.randf_range(-1, 1) * SIDE
		var k := r.randf()
		if k < .4:
			# a run of ice or limes, on a slant
			var n := 3 + r.randi() % 2
			var to := clampf(x + r.randf_range(-2.4, 2.4), -SIDE, SIDE)
			for i in n: things.append([d + i * 3.4, lerpf(x, to, i / float(n - 1)), ICE if r.randf() < .62 else LIME])
			d += n * 3.4 + 2
		elif k < .4 + .26 * (.5 + u):
			# a parked car with something good right beside it
			x = signf(x if x else 1.0) * r.randf_range(.5, 1.7)
			things.append([d, x, CAR])
			things.append([d + 1.0, clampf(x - signf(x) * 2.6, -SIDE, SIDE), GOLD if r.randf() < .45 else LIME])
			d += 9.5
		elif k < .86:
			# hop these. What is just behind them is worth it
			var what: int = [CONES, BUMP, CONES][r.randi() % 3]
			things.append([d, 0.0 if what == BUMP else x * .7, what])
			things.append([d + 5.4, x * .7, LIME if r.randf() < .7 else GOLD])
			d += 10.5
		else:
			things.append([d, r.randf_range(-1, 1), LOOSE])
			d += 9.0
		d += lerpf(3.4, 1.0, u)

func _sheet(g: Node3D, w: float, d: float, c, x: float, y: float, z: float) -> void:
	Kit.add(g, Kit.extrude(Sets.slab(-w / 2, -d / 2, w / 2, d / 2), 0), Kit.flat(c), Vector3(x, y, z), 1.0, {line = 0.0, rx = -PI / 2})

## One side of the hill. It all slides toward you together, so nothing on it can drift apart.
func _lane(t: int) -> void:
	var q: Dictionary = C[t]
	var far := LONG + SEE + 30
	# what does not move: the ground either side
	var still_ := Kit.grp(W)
	_sheet(still_, 40, 90, ["e0783a", "e0783a"][t], MIDS[t] + (-24.0 if t == 0 else 24.0), -.06, -SEE + 15)
	_sheet(still_, 8.1, 90, tint(t), MIDS[t], -.04, -SEE + 15)
	_sheet(still_, 7.4, 90, "4d2356", MIDS[t], -.03, -SEE + 15)
	Kit.bake(still_)
	q.lane = Kit.grp(W, MIDS[t], 0, 0)
	q.marks = []
	# parking bays, painted, one length after another. Only those in sight are moved
	for i in 14:
		var n := Kit.grp(W, MIDS[t], 0, 0)
		for d in [-1, 1]: Kit.add(n, Kit.extrude(Kit.rrect(1.7, .16, .05), 0), Kit.flat("8a5a9a"), Vector3(d * 2.75, 0, 0), 1.0, {line = 0.0, rx = -PI / 2})
		Kit.add(n, Kit.extrude(Kit.rrect(.16, 1.7, .05), 0), Kit.flat("ffb81c"), Vector3(0, 0, -1.8), 1.0, {line = 0.0, rx = -PI / 2})
		Kit.bake(n)
		q.marks.append(n)
	q.side = []
	var out := -1.0 if t == 0 else 1.0
	for i in 7:
		var n := Kit.grp(W, MIDS[t] + out * 6.3, 0, 0)
		match i % 4:
			0: Sets.cactus(n, Vector3.ZERO, .95)
			1:
				# a tall lamp with a warm pool under it
				Kit.add(n, Kit.lathe([[1.4, 0], [0, 0]], 30), Kit.flat("f09a4c"), Vector3(0, -.05, 0), 1.0, {line = 0.0})
				Kit.add(n, Kit.lathe([[0, 0], [.22, 0], [.1, .2], [.08, 4.2], [0, 4.2]], 14), Kit.flat("2a1024"), Vector3.ZERO, 1.0, {line = .0026})
				Kit.add(n, Kit.lathe([[0, 4.15], [.62, 4.15], [.26, 4.75], [0, 4.85]], 24), Kit.flat("ffd84a"), Vector3.ZERO, 1.0, {line = .003})
			2: Sets.plant(n, Vector3.ZERO, .8, i % 3)
			3: Places.parasol(n, Vector3(out * .5, 0, 0), ["f03a22", "0fa39a"][t])
		Kit.bake(n)
		q.side.append(n)
	q.nodes = {}

## Between the two roads, and the line at the bottom.
func _ends() -> void:
	var g := Kit.grp(W)
	_sheet(g, .9, 90, "f4a35c", 0, -.02, -SEE + 15)
	Kit.bake(g)
	for t in 2:
		for e in [[LONG / 2, "Switch", "ffb81c", "8f1030"], [LONG, "Finish", "fff0d0", "f03a22"]]:
			var n := Kit.grp(C[t].lane, 0, 0, -e[0])
			Kit.add(n, Kit.extrude(Kit.rrect(7.0, 2.6, .2), 0), Kit.flat(e[2]), Vector3(0, .012, 0), 1.0, {line = 0.0, rx = -PI / 2})
			Kit.add(n, Kit.extrude(Kit.rrect(6.6, 2.2, .15), 0), Kit.flat(e[3]), Vector3(0, .018, 0), 1.0, {line = 0.0, rx = -PI / 2})
			var w := Letters.write(n, e[1], "stencil", 6.0, 1.3, e[2], Vector3(0, .022, 0), {own = true})
			w.rotation.x = -PI / 2
			for d in [-1, 1]: Kit.add(n, Kit.lathe([[0, 0], [.2, 0], [.12, .2], [.12, 3.0], [0, 3.1]], 16), Kit.flat(e[3]), Vector3(d * 3.75, 0, 0), 1.0, {line = .003})
			Kit.add(n, Kit.extrude(Kit.rrect(7.9, .8, .12), .16), Kit.flat(e[3]), Vector3(0, 3.35, 0), 1.0, {line = .0032})
			Letters.write(n, e[1], "block", 5.0, .5, e[2], Vector3(0, 3.35, .085))

func _thing(par: Node, k: int, i: int) -> Node3D:
	var g := Kit.grp(par)
	match k:
		ICE:
			for q in [[-.3, .3, .1, .3], [.28, .28, -.05, .28], [0, .74, .05, .27]]: Kit.add(g, Kit.soft_cube(), Kit.flat("bfeef6"), Vector3(q[0], q[1], q[2]), q[3], {line = .0028})
			Kit.paper(g, Kit.rrect(.2, .1, .04), "ffffff", Vector3(-.36, .42, .42))
		LIME:
			for q in [[-.26, .34, 0.0], [.3, .32, .1]]: Kit.add(g, Kit.ball(), Kit.flat("8fd13a"), Vector3(q[0], q[1], q[2]), Vector3(.36, .32, .32), {line = .003})
			Kit.paper(g, Kit.ell(.09, .05, 12), "e4f79a", Vector3(-.36, .46, .32), {rz = .5})
		GOLD:
			Kit.add(g, Kit.lathe([[1.0, 0], [0, 0]], 30), Kit.flat("ffd84a", .5), Vector3(0, .03, 0), 1.0, {line = 0.0})
			Props.bottle(g, Vector3.ZERO, 6, .52)
			Kit.paper(g, Kit.star(5, .3, .13), "ffd84a", Vector3(0, .55, .42), {rz = PI / 2})
		CONES:
			for x in [-.62, 0, .62]:
				Kit.add(g, Kit.lathe([[0, 0], [.36, 0], [.36, .09], [.24, .09], [.07, .9], [0, .9]], 20), Kit.flat("ff6a13"), Vector3(x, 0, 0), 1.0, {line = .003})
				Kit.add(g, Kit.lathe([[.2, .3], [.145, .55]], 20), Kit.flat("fff0d0"), Vector3(x, 0, 0), 1.04, {line = 0.0})
		BUMP:
			Kit.add(g, Kit.extrude(Kit.bez(-.5, 0, [[-.4, .42, .4, .42, .5, 0]]), 6.9), Kit.flat("ffb81c"), Vector3.ZERO, 1.0, {line = .003, ry = PI / 2})
			for j in 5: Kit.add(g, Kit.extrude(Kit.bez(-.51, 0, [[-.41, .43, .41, .43, .51, 0]]), .62), Kit.flat("2a1024"), Vector3(-2.72 + j * 1.36, 0, 0), 1.0, {line = 0.0, ry = PI / 2})
		CAR: _parked(g, ["f03a22", "0fa39a", "ffb81c", "8a4cc4"][i % 4])
		LOOSE: _trolley(g, "9fb4c4")
	Kit.bake(g)
	return g

## A big finned car, tail toward you.
func _parked(g: Node3D, c: String) -> void:
	for x in [-.92, .92]: for z in [-1.3, 1.3]: Kit.add(g, Kit.lathe([[0, -.14], [.4, -.14], [.4, .14], [0, .14]], 22), Kit.flat("2a1024"), Vector3(x, .4, z), 1.0, {line = .0026, rz = PI / 2})
	Kit.add(g, Kit.extrude(Kit.rrect(2.2, 4.3, .4), .72), Kit.flat(c), Vector3(0, .76, 0), 1.0, {line = .0036, rx = -PI / 2})
	Kit.add(g, Kit.extrude(Kit.poly([[-.95, 1.12], [.95, 1.12], [.74, 1.78], [-.74, 1.78]]), 1.9), Kit.flat("fff0d0"), Vector3(0, 0, -.3), 1.0, {line = .0034})
	Kit.paper(g, Kit.poly([[-.76, 1.2], [.76, 1.2], [.62, 1.66], [-.62, 1.66]]), "2f6a8a", Vector3(0, 0, .66))
	for d in [-1, 1]:
		Kit.add(g, Kit.extrude(Kit.poly([[-1.5, 1.12], [.5, 1.12], [.62, 1.62], [.3, 1.5]]), .14), Kit.flat(c), Vector3(d * .98, 0, 1.5), 1.0, {line = .003, ry = -PI / 2})
		Kit.paper(g, Kit.ell(.17, .17, 18), Kit.INK, Vector3(d * .76, .84, 2.155))
		Kit.paper(g, Kit.ell(.12, .12, 18), "ff5a3a", Vector3(d * .76, .84, 2.16))
	Kit.paper(g, Kit.rrect(.62, .26, .05), "fff0d0", Vector3(0, .8, 2.155))
	Kit.add(g, Kit.extrude(Kit.rrect(2.3, .18, .08), .16), Kit.flat("d5dfe6"), Vector3(0, .48, 2.14), 1.0, {line = .0028})

## A shopping cart, seen from behind.
func _trolley(g: Node3D, c: String) -> void:
	for x in [-.62, .62]: for z in [-.7, .6]: Kit.add(g, Kit.lathe([[0, -.09], [.17, -.09], [.17, .09], [0, .09]], 16), Kit.flat("2a1024"), Vector3(x, .17, z), 1.0, {line = .0024, rz = PI / 2})
	Kit.add(g, Kit.extrude(Kit.rrect(1.3, 1.7, .1), .1), Kit.flat("5a6a7c"), Vector3(0, .4, -.05), 1.0, {line = .0028, rx = -PI / 2})
	# the basket: two sides, a front and a back, all slats
	for x in [-.78, .78]:
		Kit.add(g, Kit.extrude(Kit.poly([[-.95, .56], [.8, .56], [.95, 1.3], [-1.05, 1.3]]), .08), Kit.flat(c), Vector3(x, 0, -.05), 1.0, {line = .003, ry = PI / 2})
	Kit.add(g, Kit.extrude(Kit.poly([[-.74, .56], [.74, .56], [.78, 1.3], [-.78, 1.3]]), .08), Kit.flat(c), Vector3(0, 0, .82), 1.0, {line = .003})
	Kit.add(g, Kit.extrude(Kit.poly([[-.74, .56], [.74, .56], [.78, 1.3], [-.78, 1.3]]), .08), Kit.flat(c), Vector3(0, 0, -1.02), 1.0, {line = .003})
	for i in 4: Kit.paper(g, Kit.rrect(.16, .46, .05), "2a1024", Vector3(-.48 + i * .32, .93, .87))
	Kit.add(g, Kit.extrude(Kit.rrect(1.9, .16, .07), .14), Kit.flat("ffd84a"), Vector3(0, 1.46, 1.0), 1.0, {line = .003})

func _cart(t: int) -> void:
	var g := Kit.grp(W)
	_trolley(g, tint(t).to_html(false))
	Kit.bake(g)
	C[t].cart = g
	# shopping that piles up in front of whoever rides
	for i in 8:
		var n := Kit.grp(g, [-.5, .5, -.52, .5, -.2, .22, -.5, .5][i], .72 + (i / 2) * .2, [.55, .56, .2, .15, .6, .58, .5, .45][i])
		if i % 2: Kit.add(n, Kit.ball(), Kit.flat("8fd13a"), Vector3.ZERO, .2, {line = .0026})
		else: Kit.add(n, Kit.soft_cube(), Kit.flat("bfeef6"), Vector3.ZERO, .17, {line = .0026})
		Kit.bake(n)
		n.visible = false
		C[t].heap.append(n)

# ---------- driving ----------
func pack(s: Dictionary) -> Array:
	if C.size() < 2: return []
	var t := side_of(s)
	var q: Dictionary = C[t]
	if s == steerer(t): return [snappedf(q.x, .001), snappedf(q.d, .001), snappedf(q.v, .01), snappedf(q.y, .001), int(q.down > 0)]
	return [int(q.push)]

func _ghost(s: Dictionary, dt: float) -> void:
	if C.size() < 2: return
	var t := side_of(s)
	var q: Dictionary = C[t]
	var r := N.read(s.p.slot, dt)
	if r.is_empty(): return
	if s != steerer(t):
		q.push = bool(r[1][0]) if r[1].size() == 1 else q.push
		return
	if r[0].size() < 5 or r[1].size() < 5: return
	q.x = lerpf(r[0][0], r[1][0], r[2])
	q.d = lerpf(r[0][1], r[1][1], r[2]) + r[1][2] * r[3]
	q.v = r[1][2]
	q.y = lerpf(r[0][3], r[1][3], r[2])
	q.down = .1 if r[1][4] else 0.0

func tick() -> void:
	if C.size() < 2: return
	if live: clock += STEP
	for t in 2:
		var q: Dictionary = C[t]
		var a := steerer(t)
		var b := pusher(t)
		if N.drives(b.p):
			var on_ := false
			if live and q.d < LONG:
				if b.p.human and not G.auto: on_ = holds(b, "hop")
				else: on_ = _bot_push(t, b)
			q.push = on_
		if not N.drives(a.p): continue
		q.down = maxf(0, q.down - STEP)
		q.safe = maxf(0, q.safe - STEP)
		var goal := 0.0
		if live or q.d >= LONG: goal = (tu("speed") * 8.2 + (4.6 * tu("push") if q.push else 0.0)) if q.down <= 0 and q.d < LONG + 3 else 0.0
		q.v = move_toward(q.v, goal, STEP * (9.0 if goal > q.v else 24.0))
		q.d += q.v * STEP
		var w := 0.0
		if live and q.d < LONG and q.down <= 0:
			if a.p.human and not G.auto: w = lean(a, "left", "right")
			else: w = _bot_steer(t)
		q.vx += (w * 7.2 * tu("steer") - q.vx) * minf(1, STEP * 7)
		q.x = clampf(q.x + q.vx * STEP, -SIDE, SIDE)
		if absf(q.x) >= SIDE: q.vx = 0.0
		if q.y > 0 or q.vy > 0:
			q.vy -= 21 * STEP
			q.y = maxf(0, q.y + q.vy * STEP)
			if q.y == 0:
				q.vy = 0.0
				if _ours(t): G.sfx("land", 1.2)
		if not live: continue
		_touch(t)
		if q.turn == 0 and q.d > LONG / 2: ask("swap%d" % t, "swap", [t])
		if q.d >= LONG and done_at[t] == INF: ask("home%d" % t, "home", [t, snappedf(clock, .01)])
	if live and N.boss and not shut_:
		var best: float = minf(done_at[0], done_at[1])
		if done_at.max() < INF or clock > best + 12 or clock > 100: ask("over", "over")

func _loose(k: int) -> float: return clampf(things[k][1] + sin(clock * 1.7 + k) * 1.9, -SIDE, SIDE)

func _touch(t: int) -> void:
	var q: Dictionary = C[t]
	for k in things.size():
		var e: Array = things[k]
		if e[0] < q.d - 4: continue
		if e[0] > q.d + 5: break
		if q.got.has(k): continue
		var dd := absf(e[0] - q.d)
		var x: float = _loose(k) if e[2] == LOOSE else e[1]
		var dx := absf(x - q.x)
		if e[2] <= GOLD:
			if dd < 1.1 and dx < 1.15 and q.y < 1.0:
				q.got[k] = true
				N.req("get", [t, k])
		elif q.safe <= 0 and q.down <= 0:
			var hit := false
			match e[2]:
				CONES: hit = dd < .9 and dx < 1.55 and q.y < .55
				BUMP: hit = dd < .7 and q.y < .22
				CAR: hit = dd < 2.5 and dx < 1.75
				LOOSE: hit = dd < 1.6 and dx < 1.35 and q.y < 1.0
			if hit:
				q.down = tu("crash")
				q.safe = tu("crash") + 1.5
				q.v = 0.0
				if e[2] == CAR:
					# off to the open side, so you never sit inside it
					q.x = clampf(x + (signf(q.x - x) if absf(q.x - x) > .5 else -signf(x)) * 2.0, -SIDE, SIDE)
				N.req("crash", [t, k])

func _bot_steer(t: int) -> float:
	var q: Dictionary = C[t]
	q.lag -= STEP
	if q.lag <= 0:
		q.lag = randf_range(.12, .26)
		var best := -99.0
		for i in 9:
			var x := lerpf(-SIDE, SIDE, i / 8.0)
			var v := -absf(x - q.x) * .12
			for k in things.size():
				var e: Array = things[k]
				if e[0] < q.d or q.got.has(k): continue
				if e[0] > q.d + 19: break
				var near_: float = 1.0 - (e[0] - q.d) / 24.0
				var ex: float = _loose(k) if e[2] == LOOSE else e[1]
				if e[2] <= GOLD: v += (WORTH[e[2]] * near_ if absf(ex - x) < .9 else 0.0)
				elif e[2] == CAR and absf(ex - x) < 2.2: v -= 6 * near_
				elif e[2] == LOOSE and absf(ex - x) < 1.6: v -= 3 * near_
			v += randf() * (.8 - skill() * .5)
			if v > best:
				best = v
				q.to = x
	return clampf((q.to - q.x) * 1.6, -1, 1)

func _bot_push(t: int, s: Dictionary) -> bool:
	var q: Dictionary = C[t]
	for k in things.size():
		var e: Array = things[k]
		if e[0] < q.d: continue
		if e[0] > q.d + 12: break
		if e[2] in [CONES, BUMP] and e[0] - q.d < q.v * .26 and q.y <= 0 and s.hop_t < now and (e[2] == BUMP or absf(e[1] - q.x) < 1.7):
			s.hop_t = now + .8
			if randf() < .7 + skill() * .28: N.req("hop", [t])
		if e[2] == CAR and absf(e[1] - q.x) < 2: return false
	return fmod(now + t * 1.3, 4.0) < 2.2 + skill() * 1.2

func _ours(t: int) -> bool: return on_side(t).any(func(s): return s in locals())

func allow(n: String, a: Array) -> bool:
	match n:
		"swap": return C[a[0]].turn == 0
		"home": return done_at[a[0]] == INF
		"over": return not shut_
		"hop", "get", "crash": return live
	return super(n, a)

func on_ev(n: String, a: Array) -> void:
	super(n, a)
	if C.size() < 2: return
	match n:
		"hop":
			var q: Dictionary = C[a[0]]
			if q.y <= 0.02 and q.down <= 0:
				if N.drives(steerer(a[0]).p):
					q.vy = 7.4
					q.y = .01
				for s in q.m: s.g.pop(8)
				if _ours(a[0]): G.sfx("jump")
		"get":
			var q: Dictionary = C[a[0]]
			var k: int = things[a[1]][2]
			q.got[a[1]] = true
			q.bag += WORTH[k]
			_drop(q, a[1])
			for s in q.m: s.score = q.bag
			_count()
			if _ours(a[0]):
				G.sfx(["pick", "pong", "ding"][k], 1 + minf(.5, q.bag * .01))
				pop("+%d" % WORTH[k], MIDS[a[0]] + q.x, HERE - 1, Color("ffd84a"), .9)
			q.m[0].g.pop(4)
		"crash":
			var q: Dictionary = C[a[0]]
			var lost := mini(q.bag, int(tu("drop")))
			q.bag -= lost
			q.got[a[1]] = true
			for s in q.m:
				s.score = q.bag
				s.g.pop(-10)
			_count()
			var p := Vector3(MIDS[a[0]] + q.x, .9, HERE - 1)
			Fx.burst(W, p, ["bfeef6", "8fd13a", "ffb81c"], 14, 6.0, .16, .05)
			G.sfx("crack")
			if lost: pop("-%d" % lost, p.x, p.z, Color("ff8d74"), .9)
			if things[a[1]][2] != CAR: _drop(q, a[1])
			if _ours(a[0]):
				kick(.25)
				for s in locals(): if side_of(s) == a[0]: G.buzz(s.p)
		"swap":
			var q: Dictionary = C[a[0]]
			q.turn = 1
			q.push = false
			_seats(a[0])
			for s in q.m: s.g.pop(12)
			G.sfx("whoosh")
			pop("Switch!", MIDS[a[0]], HERE - 1, Color("ffd84a"), 1.2)
			if side_of(me) == a[0]: Dress.say(top, _job())
		"home":
			done_at[a[0]] = a[1]
			var first: bool = done_at[1 - a[0]] == INF
			if first:
				C[a[0]].bag += 5
				for s in C[a[0]].m: s.score = C[a[0]].bag
				_count()
				pop("First home +5", MIDS[a[0]], HERE - 1, Color("ffd84a"), 1.2)
			G.sfx("ding")
		"over": shut_ = true

func _drop(q: Dictionary, k: int) -> void:
	if q.nodes.has(k):
		q.nodes[k].queue_free()
		q.nodes.erase(k)

func _process(dt: float) -> void:
	super(dt)
	if C.size() < 2: return
	for t in 2:
		var q: Dictionary = C[t]
		if not is_instance_valid(q.cart): continue
		if live and not G.auto:
			var b := pusher(t)
			if b in locals() and pressed(b, "shove"): N.req("hop", [t])
		q.sd = lerpf(q.get("sd", q.d), q.d, 1 - exp(-dt * 40)) if absf(q.get("sd", q.d) - q.d) < 3 else q.d
		var d: float = q.sd
		q.lane.position.z = HERE + d
		for i in q.marks.size(): q.marks[i].position = Vector3(MIDS[t], -.02, HERE + 7 - fposmod(i * 4.0 - d, 14 * 4.0))
		for i in q.side.size(): q.side[i].position.z = HERE + 6 - fposmod(i * 8.0 - d, 7 * 8.0)
		for k in things.size():
			var e: Array = things[k]
			var on_: bool = e[0] > d - 8 and e[0] < d + SEE and not (q.got.has(k) and e[2] != CAR)
			if not on_:
				if q.nodes.has(k): _drop(q, k)
				continue
			if not q.nodes.has(k): q.nodes[k] = _thing(W, e[2], k)
			var n: Node3D = q.nodes[k]
			var x: float = _loose(k) if e[2] == LOOSE else e[1]
			n.position = Vector3(MIDS[t] + x, (absf(sin(now * 3 + k)) * .16 if e[2] <= GOLD else 0.0), HERE + d - e[0])
			# they grow out of the distance rather than blink on
			n.scale = Vector3.ONE * clampf((SEE - (e[0] - d)) / 5.0, .02, 1)
		var wob: float = sin(now * 34) * .03 * clampf(q.v / 12.0, 0, 1)
		var p := Vector3(MIDS[t] + q.x, q.y, HERE)
		q.cart.position = p
		q.cart.rotation = Vector3(-q.vy * .02, -q.vx * .045 + (sin(now * 24) * .25 if q.down > 0 else 0.0), wob)
		for i in q.heap.size(): q.heap[i].visible = q.bag > i * 5
		var a := steerer(t)
		var b := pusher(t)
		a.merge({x = p.x, z = p.z - .35, y = p.y + .55, qx = p.x, qz = p.z - .35, qy = p.y + .55, dx = q.vx * .12}, true)
		b.merge({x = p.x, z = p.z + 1.75, y = p.y, qx = p.x, qz = p.z + 1.75, qy = p.y, dx = 0.0}, true)
		a.g.position = Vector3(a.x, a.y, a.z)
		b.g.position = Vector3(b.x, b.y, b.z)
		a.g.air = q.y > .1 or q.down > 0
		b.g.air = q.y > .1
		b.g.walk = q.v > 1 and q.y <= .1
		a.shadow.visible = false
		b.shadow.position = Vector3(b.x, .015, b.z)
	if live: drain(maxf(0, (LONG - C[side_of(me)].d) / 10.5), LONG / 10.5)

func extra() -> void:
	super()
	if phase != "play" or C.size() < 2: return
	# how far down the hill each cart is
	var w := 360.0
	var o := Vector2(ui.size.x / 2 - w / 2, 92)
	ui.draw_line(o, o + Vector2(w, 0), UI.INK, 12, true)
	ui.draw_line(o, o + Vector2(w, 0), UI.CREAM, 5, true)
	ui.draw_circle(o + Vector2(w / 2, 0), 7, UI.INK, true, -1, true)
	for t in 2:
		var c := o + Vector2(w * clampf(C[t].d / LONG, 0, 1), -9 if t == 0 else 9)
		ui.draw_circle(c, 13, UI.INK, true, -1, true)
		ui.draw_circle(c, 9, Color(tint(t)), true, -1, true)

## The mouse: steer the cart until it is under the pointer.
func pointed(s: Dictionary) -> Vector2:
	var q: Dictionary = C[side_of(s)]
	return Vector2(clampf((mouse_().x - at(q.cart.global_position).x) / 45, -1, 1), 0) if q.has("cart") else Vector2.ZERO
