extends Mini
## Rack 'Em. Beer pong, two against two, at a long table. Both of you throw, then both of them.
## Sink a cup and they drink it. Cups are pulled once both have thrown.
## Both of you sink: balls back, go again. Both in the same cup: three cups go. Clear their rack to win.
const STEP := 1.0 / 240   ## the ball always moves in steps this long, so it flies the same on every computer
const LONG := 5.9        ## half the table
const WIDE := 2.75
const LIP := 1.03         ## how high the rim is
const CUP := .49         ## radius at the lip
const FOOT := .34        ## and at the table
const EDGE := .035       ## how thick the rolled lip is
const BEER := .78        ## how high the beer stands
const FELT := .04        ## the top of the table
const BALL := .17
var PULL: float:
	get: return 15.0 * tu("grav")
var RISE: float: ## every throw goes up this hard
	get: return 7.6 * tu("arc")
const SWING := 2.9       ## sideways speed at full aim
const SOFT := 4.6        ## forward speed with no power, and with all of it
var HARD: float:
	get: return 12.2 * tu("reach")
var SHOT: float: ## seconds you have to throw
	get: return tu("shot")
var MOST: int: ## turns before the bar closes
	get: return int(tu("most"))
const RACK := [[-1, 0], [0, 0], [1, 0], [-.5, 1], [.5, 1], [0, 2]]  ## column, row toward the other side
var W: Node3D
var table: Node3D        ## everything on the table, turned so your own end is near
var cups := [[], []]     ## one rack a side: {x, z, n, gone}
var balls := {}          ## by seat
var turnn := 0           ## whose turn
var n_turn := -1
var t0 := 0.0
var res := {}            ## this turn's throws that have landed: seat to cup number or -1
var sent := {}           ## seats that have thrown this turn
var live := false
var pops := []
var zoom_ := 0.0
var spare := 0.0         ## time not yet used up by a whole step
var moving := false      ## host: the next turn is on its way

func _ready() -> void:
	together = true
	set_meta("pausable", true)
	cam = Camera3D.new()
	cam.near = .5
	cam.far = 200.0
	add_child(cam)
	cam.make_current()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("5e1530")
	cam.environment = e
	ui = UI.layer(self)
	var hidden := Kit.grp(self)
	hidden.visible = false
	top = {label = Kit.text3(hidden, "", 1, "cream"), under = Kit.text3(hidden, "", 1, "cream")}
	ui.draw.connect(_paint)
	Garnish.shade = false
	for p in G.players:
		var s := {p = p, g = Garnish.make(self, p.ch, Vector3.ZERO, .8), score = 0, card = "", i = 0, thrown = 0}
		if p.human and me.is_empty(): me = s
		S.append(s)
	Garnish.shade = true
	get_viewport().size_changed.connect(frame)
	frame()
	_begin()

func frame() -> void:
	if not cam: return
	cam.position = Vector3(0, 6.9, 13.2)
	cam.look_at(Vector3(0, .3, -1.2))
	var v := get_viewport().get_visible_rect().size
	cam.fov = (40.0 if v.x / v.y > 1.6 else 40.0 * 1.6 / (v.x / v.y)) - zoom_

## Side 0 stands at +z, side 1 at -z. Your own screen turns the table so you are always near.
func dirn(k: int) -> float: return 1.0 if k == 0 else -1.0
func here(k: int) -> Vector3: return Vector3(0, 0, dirn(k))
func seen(p: Vector3) -> Vector3: return p * Vector3(dirn(side_of(me)), 1, dirn(side_of(me)))

func _play() -> void:
	await deal()
	await draw_sides()
	if W: W.free()
	W = Kit.grp(self)
	balls.clear()
	pops.clear()
	sent.clear()
	res.clear()
	n_turn = -1
	live = false
	moving = false
	zero = N.clock()
	Places.den(W)
	table = Kit.grp(W)
	table.rotation.y = 0.0 if side_of(me) == 0 else PI
	var b := Kit.grp(table)
	Kit.add(b, Kit.extrude(Kit.rrect(WIDE * 2 + .3, LONG * 2 + .3, .5), .34), Kit.flat("8a3a1a"), Vector3(0, -.2, 0), 1.0, {line = .003, rx = -PI / 2})
	Kit.add(b, Kit.extrude(Kit.rrect(WIDE * 2, LONG * 2, .4), 0), Kit.flat("ffb81c"), Vector3(0, 0, 0), 1.0, {line = 0.0, rx = -PI / 2})
	Kit.add(b, Kit.extrude(Kit.rrect(WIDE * 2 - .3, LONG * 2 - .3, .3), 0), Kit.flat("e8681a"), Vector3(0, .02, 0), 1.0, {line = 0.0, rx = -PI / 2})
	# painted ends in each side's colour, and a sunburst where they meet
	for k in 2:
		var z := dirn(k)
		Kit.add(b, Kit.extrude(Kit.poly([[-2.45, 0], [2.45, 0], [0, 3.6]]), 0), Kit.flat(tint(k).lightened(.12)), Vector3(0, .04, z * 5.7), 1.0, {line = 0.0, rx = -PI / 2, rz = 0.0 if k == 0 else PI})
	Kit.add(b, Kit.extrude(Sets.spark(1.5, .5, 10), 0), Kit.flat("fff0d0"), Vector3(0, .04, 0), 1.0, {line = 0.0, rx = -PI / 2})
	for x in [-1, 1]: for z in [-1, 1]: Kit.add(b, Kit.cyl(.16, .1, 3.0, 14), Kit.flat("4a1226"), Vector3(x * 2.3, -1.8, z * 5.0), 1.0, {line = .003})
	Kit.bake(b)
	for k in 2:
		cups[k] = []
		var l := on_side(k)
		for i in 2:
			var s: Dictionary = l[i]
			s.merge({score = 0, card = "", thrown = 0, i = i}, true)
			var near: bool = k == side_of(me)
			var x: float = (i * 2 - 1) * (4.35 if near else 1.75)
			s.g.position = Vector3(x, -1.5 if near else -1.1, 4.0 if near else -7.6)
			s.g.face = -signf(x) * (.6 if near else .15)
			s.g.scale = Vector3.ONE * (.86 if near else .95)
			s.g.mood = "idle"
		for i in RACK.size():
			var x: float = RACK[i][0] * 1.07
			var z: float = dirn(k) * (5.05 - RACK[i][1] * .93)
			var c := {x = x, z = z, n = Props.party_cup(table, Vector3(x, .04, z), 1.0, "tomato" if k == 0 else "teal", .62), gone = false, solid = true}
			cups[k].append(c)
	_count()
	for s in locals():
		s.merge({aim = _start_aim(s), held = -1.0, last_k = -1.0, hand = _ball_node(), guide = []}, true)
		s.hand.visible = false
		for i in 13: s.guide.append(Kit.add(table, Kit.ball(), Kit.flat("fff0d0"), Vector3(0, -9, 0), .07 - i * .002, {line = .0016}))
	await versus([TEAMS[0][0], TEAMS[1][0]], ["Clear their six cups", "Clear their six cups"])
	await countdown("Sink their cups")
	live = true
	if N.boss: N.tell("turn", [randi() % 2, 0, false])
	while live: await get_tree().process_frame
	await wait(1.0)
	var left := [_left(0), _left(1)]
	finish_sides(0 if left[1] < left[0] else 1)

func _left(k: int) -> int: return cups[k].filter(func(c): return not c.gone).size()
func _count() -> void: for k in 2: tally[k] = "%d left" % _left(k)

func _ball_node() -> Node3D:
	var n := Kit.grp(table)
	Kit.add(n, Kit.ball(), Kit.flat("ffffff"), Vector3.ZERO, BALL, {line = .003})
	return n

func _start_aim(s: Dictionary) -> float: return -(s.i * 2 - 1) * .36

func _from(s: Dictionary) -> Vector3:
	var d := dirn(side_of(s))
	return Vector3(d * (s.i * 2 - 1) * 1.15, 1.6, d * 6.5)

func _toss(s: Dictionary, a: float, k: float) -> Vector3:
	var d := dirn(side_of(s))
	return Vector3(d * a * SWING, RISE, -d * lerpf(SOFT, HARD, k))

func _power(s: Dictionary) -> float: return 1 - absf(fmod(s.held * tu("meter") / 1.35, 2.0) - 1)

func _throw(s: Dictionary, a: float, k: float) -> void:
	var l := [s.p.slot, snappedf(a, .001), snappedf(k, .001), n_turn]
	if N.wired and not N.boss: _go(l)
	N.req("throw", l)

func _go(a: Array) -> void:
	if a[3] != n_turn or sent.has(a[0]): return
	var s: Dictionary = S[a[0]]
	sent[a[0]] = true
	balls[a[0]] = {s = s, p = _from(s), v = _toss(s, a[1], a[2]), n = _ball_node(), shade = Kit.add(table, Kit.lathe([[1, 0], [0, 0]], 24), Kit.flat(Kit.INK, .32), Vector3(0, -9, 0), .2, {line = 0.0}), hop = 0, t = 0.0, cup = {}, u = 0.0, quiet = 0.0, told = false, still = 0.0, rims = 0, touch = []}
	s.thrown += 1
	s.g.pop(6)
	s.g.punch = true
	get_tree().create_timer(.18).timeout.connect(func(): if is_instance_valid(s.g): s.g.punch = false)
	G.sfx("whoosh", 1.5)

func _process(dt: float) -> void:
	super(dt)
	if not W or not is_instance_valid(table): return
	for s in locals():
		if live: _mine(s, dt)
		elif s.has("hand") and is_instance_valid(s.hand):
			s.hand.visible = false
			for q in s.guide: q.visible = false
	spare += minf(dt, .1)
	while spare >= STEP:
		spare -= STEP
		_sim(STEP)
	for k in balls:
		var b: Dictionary = balls[k]
		b.n.position = b.p if b.cup else b.p + b.v * spare
		b.n.scale = Vector3.ONE * clampf((.55 - b.still) * 6, .01, 1)
		# its shadow says how high it is
		b.shade.visible = b.p.y > 0 and absf(b.p.x) < WIDE and absf(b.p.z) < LONG
		b.shade.position = Vector3(b.n.position.x, FELT + .02, b.n.position.z)
		b.shade.scale = Vector3.ONE * clampf(.24 - b.p.y * .035, .09, .24) * b.n.scale.x
	zoom_ = lerpf(zoom_, 0.0, minf(1, dt * 5))
	if zoom_ > .02: frame()
	for s in S: s.g.alert = live and side_of(s) == turnn and not sent.has(s.p.slot)
	if live and n_turn >= 0:
		var u: float = N.clock() - t0
		Dress.say(top, _sign(u))
		if u >= 0 and not moving: drain(SHOT - u, SHOT)
		for s in S:
			if side_of(s) != turnn or sent.has(s.p.slot) or not N.drives(s.p): continue
			if s.p.human and not G.auto:
				if u > SHOT: _throw(s, s.aim, _power(s) if s.held >= 0 else .5)
			elif u > s.get("when", 1.5): _bot(s)
		# two throws down, or somebody has gone quiet
		if N.boss and not moving and (res.size() == 2 or u > SHOT + 5 or _hits().size() >= _left(1 - turnn)): _next()
	for p in pops: p.t += dt
	pops = pops.filter(func(p): return p.t < 1.2)

func _sign(u: float) -> String:
	if u < 0: return "%s to throw" % tabs[turnn]
	if side_of(me) == turnn: return "Throw!" if not locals().all(func(s): return sent.has(s.p.slot)) else "Your side is up"
	return "%s to throw" % tabs[turnn]

## The cups somebody has hit this turn.
func _hits() -> Array:
	var l := []
	for c in res.values(): if c >= 0 and c not in l: l.append(c)
	return l

func _next() -> void:
	moving = true
	var both: bool = tu("again") > .5 and res.size() == 2 and res.values().all(func(c): return c >= 0)
	var l := _hits()
	if l:
		await wait(.45)
		if not live: return
		var same: bool = res.size() == 2 and l.size() == 1 and res.values().all(func(c): return c >= 0)
		if same:
			# both in one cup: the two nearest go with it
			var rack: Array = cups[1 - turnn]
			var c: Dictionary = rack[l[0]]
			var rest := range(rack.size()).filter(func(q): return not rack[q].gone and q != l[0])
			rest.sort_custom(func(p, q): return Vector2(rack[p].x - c.x, rack[p].z - c.z).length() < Vector2(rack[q].x - c.x, rack[q].z - c.z).length())
			l.append_array(rest.slice(0, 2))
		N.tell("pull", [1 - turnn, l, same])
	await wait(1.15 if res.values().any(func(c): return c >= 0) else .55)
	if not live: return
	if _left(0) == 0 or _left(1) == 0: N.tell("end")
	elif n_turn >= MOST and _left(0) != _left(1) or n_turn >= MOST + 8: N.tell("end")
	else: N.tell("turn", [turnn if both else 1 - turnn, n_turn + 1, both])

## The mouse: turn until the throw comes down in line with the pointer.
func pointed(s: Dictionary) -> Vector2:
	if not s.has("hand"): return Vector2.ZERO
	var v := _toss(s, s.aim, .5)
	return Vector2(clampf((mouse_().x - at(seen(_from(s) + v * .7 + Vector3(0, -.5 * PULL * .49, 0))).x) / 55, -1, 1), 0)

func _mine(s: Dictionary, dt: float) -> void:
	if not s.has("hand") or not is_instance_valid(s.hand): return
	var can: bool = side_of(s) == turnn and n_turn >= 0 and not sent.has(s.p.slot) and N.clock() > t0 and not G.auto
	s.hand.visible = can
	if not can:
		s.held = -1.0
		for q in s.guide: q.visible = false
		return
	# from the far end, right on the screen is the other way
	var way := 1.0 if side_of(s) == side_of(me) else -1.0
	s.aim = clampf(s.aim + way * lean(s, "left", "right") * dt * tu("aim") * (.42 if s.held >= 0 else .8), -1, 1)
	if s.held < 0 and tapped(s): s.held = 0.0
	if s.held >= 0:
		s.held += dt
		if not holding_(s) and s.held > .06 and not G._pause:
			s.last_k = _power(s)
			_throw(s, s.aim, s.last_k)
			s.held = -1.0
			s.hand.visible = false
			for q in s.guide: q.visible = false
			return
	var k := _power(s) if s.held >= 0 else 0.0
	var p := _from(s)
	s.hand.position = p + Vector3(0, -.12 * k, dirn(side_of(s)) * .5 * k)
	var v := _toss(s, s.aim, k if s.held >= 0 else .5)
	for i in s.guide.size():
		var t: float = .043 * (i + 1)
		s.guide[i].visible = i < (tu("dots") if s.held >= 0 else tu("dots") * .54)
		s.guide[i].position = p + v * t + Vector3(0, -.5 * PULL * t * t, 0)

func _sim(d: float) -> void:
	for id in balls.keys():
		var b: Dictionary = balls[id]
		b.quiet = maxf(0, b.quiet - d)
		if b.cup:
			_fetch(id, b, d)
			continue
		var in_ := _fly(b, d)
		for q in b.touch:
			if q is String: _tap(b, q)
			else:
				_tap(b, "rim")
				_wobble(q[0], q[1])
		b.touch.clear()
		if in_:
			_splash(id, b, in_[0], in_[1])
			continue
		if b.p.y < -.6 or b.t > 5.0 or b.still > .3: _land(b, -1)
		if b.p.y < -3 or b.t > 5.4 or b.still > .55:
			b.n.queue_free()
			b.shade.queue_free()
			balls.erase(id)

## One small step of the ball. Nothing here depends on the picture, so every screen gets the same flight.
## Gives back [side, cup] if it has dropped into a beer.
func _fly(b: Dictionary, d: float) -> Array:
	b.t += d
	b.v.y -= PULL * d
	b.p += b.v * d
	for k in 2: for i in cups[k].size():
		var c: Dictionary = cups[k][i]
		if not c.solid or absf(b.p.z - c.z) > 1 or b.p.y > 1.5: continue
		var q := Vector2(b.p.x - c.x, b.p.z - c.z)
		var l := q.length()
		if l > CUP + BALL + EDGE: continue
		var out := Vector3(q.x / l, 0, q.y / l) if l > .001 else Vector3.RIGHT
		if b.p.y < LIP and l < CUP:
			# inside: down the slope of the wall and into the beer
			if b.p.y <= BEER + BALL * .5: return [k, i]
			var wall := lerpf(FOOT, CUP, b.p.y / LIP) - BALL
			if l > wall:
				b.p -= out * (l - wall)
				if _bounce(b, -out, .3, .9): b.touch.append([c, out])
			continue
		# the lip: a ring, so the ball leaves it at whatever angle it met it
		var lip := Vector3(c.x, LIP, c.z) + out * CUP
		var gap: Vector3 = b.p - lip
		if gap.length() < BALL + EDGE:
			var n := gap.normalized()
			b.p = lip + n * (BALL + EDGE)
			if _bounce(b, n, .46 * tu("rim"), .97):
				b.rims += 1
				b.touch.append([c, out])
		elif b.p.y < LIP:
			var wall := lerpf(FOOT, CUP, clampf(b.p.y / LIP, 0, 1)) + BALL
			if l < wall:
				b.p += out * (wall - l)
				if _bounce(b, out, .5, .95): b.touch.append([c, out])
	var on_: bool = absf(b.p.x) < WIDE and absf(b.p.z) < LONG
	if on_ and b.p.y < FELT + BALL and b.p.y > -.1:
		b.p.y = FELT + BALL
		if b.v.y < -.7:
			b.hop += 1
			b.touch.append("pong")
			b.v = Vector3(b.v.x * .93, -b.v.y * .74 * tu("bounce"), b.v.z * .93)
		else:
			# rolling
			b.v = Vector3(b.v.x, 0, b.v.z) * exp(-1.1 * d)
	b.still = b.still + d if b.v.length() < .35 and b.p.y < FELT + BALL + .02 else 0.0
	return []

## Push back along n. springy: how much of the bang it keeps; slick: how much of the glide. True if it was a real knock.
func _bounce(b: Dictionary, n: Vector3, springy: float, slick: float) -> bool:
	var into: float = b.v.dot(n)
	if into >= 0: return false
	var glide: Vector3 = b.v - n * into
	b.v = glide * (slick if into < -.6 else 1.0) - n * into * (springy if into < -.6 else 0.0)
	return into < -.6

## One sound for each touch, and never a buzz of them.
func _tap(b: Dictionary, n: String) -> void:
	if b.quiet > 0: return
	b.quiet = .09
	G.sfx(n, randf_range(.95, 1.08) * (1 - b.hop * .04))

## The cup rocks away from the knock.
func _wobble(c: Dictionary, way: Vector3) -> void:
	if not is_instance_valid(c.n) or c.gone: return
	var a := Vector3(-way.z, 0, way.x) * -.11
	var tw := create_tween()
	tw.tween_property(c.n, "rotation", a, .05)
	tw.tween_property(c.n, "rotation", a * -.5, .07)
	tw.tween_property(c.n, "rotation", Vector3.ZERO, .09)

func _land(b: Dictionary, i: int) -> void:
	if b.told: return
	b.told = true
	if N.drives(b.s.p): N.req("land", [b.s.p.slot, i, n_turn, b.hop > 0])

## Into the beer. Your own beer is nobody's point.
func _splash(id: int, b: Dictionary, k: int, i: int) -> void:
	var c: Dictionary = cups[k][i]
	var good: bool = k != side_of(b.s)
	var at_ := Vector3(c.x, BEER + .05, c.z)
	b.n.queue_free()
	b.shade.queue_free()
	balls.erase(id)
	Fx.burst(table, at_, ["ffb81c", "fff0d0", "ffd86a"], 18 if good else 8, 5.6 if good else 3.0, .13, .04)
	Fx.ring(table, at_ + Vector3(0, .3, 0), "fff0d0", 1.5)
	G.sfx("sink", 1.0 + .08 * b.s.score if good else .7)
	if good:
		kick(.16)
		zoom_ = 2.6
	_land(b, i if good else -1)

## The thrower's own screen says it went in, but ours had it a hair wide: bring it over quickly.
func _fetch(id: int, b: Dictionary, d: float) -> void:
	b.u += d
	var k := minf(1, b.u / .16)
	b.p = b.from.lerp(Vector3(b.cup.x, BEER, b.cup.z), k) + Vector3(0, sin(k * PI) * .35, 0)
	if k < 1: return
	b.told = true
	_splash(id, b, 0 if cups[0].has(b.cup) else 1, 0)

## The cup jumps, then goes to whoever has to drink it.
func _drink_up(c: Dictionary) -> void:
	if not is_instance_valid(c.n): return
	var n: Node3D = c.n
	c.gone = true
	var k := 0 if cups[0].has(c) else 1
	var l := on_side(k)
	var s: Dictionary = l[_left(k) % 2]
	var to: Vector3 = table.to_local(s.g.position + Vector3(0, 1.7, .6))
	var tw := create_tween()
	tw.tween_property(n, "scale", Vector3(1.25, .8, 1.25), .07)
	tw.tween_property(n, "scale", Vector3(.92, 1.15, .92), .09)
	tw.tween_property(n, "scale", Vector3.ONE, .08)
	tw.tween_interval(.12)
	tw.tween_callback(func(): c.solid = false)
	tw.tween_property(n, "position", to + Vector3(0, .5, 0), .38).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(func():
		G.sfx("gulp")
		if is_instance_valid(s.g): s.g.pouring = true)
	tw.tween_property(n, "rotation:x", 1.9 * dirn(k), .3)
	tw.tween_interval(.2)
	tw.tween_property(n, "scale", Vector3.ONE * .01, .14)
	tw.tween_callback(func():
		n.visible = false
		if is_instance_valid(s.g): s.g.pouring = false)

func allow(n: String, a: Array) -> bool:
	match n:
		"throw": return live and a[3] == n_turn and side_of(S[a[0]]) == turnn and not sent.has(a[0])
		"land":
			if not live or a[2] != n_turn or res.has(a[0]): return false
			N.tell("landed", [a[0], a[1], a[2], a[3]])
			return false
	return true

func on_ev(n: String, a: Array) -> void:
	match n:
		"throw": _go(a)
		"turn":
			turnn = a[0]
			n_turn = a[1]
			moving = false
			sent.clear()
			res.clear()
			t0 = N.clock() + (1.0 if a[2] else .45)
			for s in locals(): s.held = -1.0
			for s in S: s.when = randf_range(1.2, 2.6) + (s.i * .7)
			if a[2]:
				pops.append({s = "Balls back!", p = Vector3(0, 1.6, 0), c = Color("ffc53d"), t = 0.0, big = true})
				G.sfx("cheer")
			elif side_of(me) == turnn: G.sfx("pick")
		"landed":
			var s: Dictionary = S[a[0]]
			res[a[0]] = a[1]
			var k := 1 - side_of(s)
			if a[1] < 0:
				if s.p.human: s.g.pop(-5)
				return
			var c: Dictionary = cups[k][a[1]]
			var again_: bool = c.get("hit", 0) > 0
			c.hit = c.get("hit", 0) + 1
			s.score += 1
			s.card = "%d of %d in" % [s.score, s.thrown]
			s.g.pop(9)
			if balls.has(a[0]) and not balls[a[0]].cup:
				balls[a[0]].merge({told = true, cup = c, u = 0.0, from = balls[a[0]].p}, true)
			# the ball stays in the beer until both have thrown
			Kit.add(c.n, Kit.ball(), Kit.flat("ffffff"), Vector3(-.14 if again_ else .1, BEER, .06 if again_ else -.04), BALL, {line = .003})
			pops.append({s = "Same cup!" if again_ else "Off the bounce!" if a[3] else ["In!", "Splash!", "Sunk!"].pick_random() if _left(k) > 1 else "Last cup!", p = Vector3(c.x, 1.3, c.z), c = G.colour(s.p) if not s.p.human else Color("ffc53d"), t = 0.0})
			_joy(s)
		"pull":
			for i in a[1]:
				cups[a[0]][i].gone = true
				_drink_up(cups[a[0]][i])
			_count()
			if a[2]:
				pops.append({s = "Three cups!" if a[1].size() == 3 else "Same cup!", p = Vector3(0, 1.3, cups[a[0]][a[1][0]].z), c = Color("ffc53d"), t = 0.0, big = true})
				G.sfx("cheer")
		"end":
			live = false
			G.sfx("go", .7)

func _joy(s: Dictionary) -> void:
	for o in S: o.g.mood = "happy" if side_of(o) == side_of(s) else "sad"
	await wait(1.3)
	if live: for o in S: o.g.mood = "idle"

func _bot(s: Dictionary) -> void:
	var l := (cups[1 - side_of(s)] as Array).filter(func(c): return not c.gone)
	if l.is_empty(): return
	var c: Dictionary = l.pick_random()
	var p := _from(s)
	var t := (RISE + sqrt(RISE * RISE + 2 * PULL * (p.y - LIP))) / PULL
	var d := dirn(side_of(s))
	var miss: float = [.056, .041, .03][G.opt.bots]
	_throw(s, clampf((c.x - p.x) / t / SWING * d + randfn(0, miss * 1.4), -1, 1), clampf(inverse_lerp(SOFT, HARD, absf(c.z - p.z) / t) + randfn(0, miss), 0, 1))

func _paint() -> void:
	UI.sign_(ui, top.label.text, "", top, tint(turnn).darkened(.12) if live and tabs[0] != "" else Color("0b4a58"))
	for s in locals():
		if not live or not s.has("hand") or not is_instance_valid(s.hand) or not s.hand.visible: continue
		var r := Rect2(ui.size.x / 2 - 170 + (0.0 if not G.duo else (s.i * 2 - 1) * 195.0), ui.size.y - 176, 340, 30)
		if G.duo: UI.text(ui, s.p.name, r.position + Vector2(170, -16), 22, UI.CREAM)
		UI.cut(ui, r, UI.CREAM, 1, 4)
		var k := _power(s) if s.held >= 0 else 0.0
		ui.draw_rect(Rect2(r.position + Vector2(7, 7), Vector2((r.size.x - 14) * k, 16)), Color("ffb81c").lerp(Color("f03a22"), k))
		# where you let go last time
		if s.last_k >= 0: ui.draw_rect(Rect2(r.position + Vector2(5 + (r.size.x - 14) * s.last_k, 1), Vector2(5, 28)), UI.INK)
	for p in pops: UI.big(ui, p.s, at(seen(p.p) + Vector3(0, .6 + p.t * .9, 0)), int((62 if p.has("big") else 42) * minf(1, .5 + p.t * 5)), p.c, Color("8f1030"))
	if phase in ["count", "play"]: for s in locals(): if s.g.visible: pointer(at(s.g.position + Vector3(0, 2.7, 0)) + Vector2(0, sin(wk * 6) * 3), s, G.colour(s.p))
	paint_cards()
	paint_words()
