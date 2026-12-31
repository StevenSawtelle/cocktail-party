extends Arena
## Shake It. Holding the shaker scores, but it fizzes faster and faster until it bursts.
var TIME: float:
	get: return tu("time")
var clock := 0.0
var can: Node3D
var mode := "drop"       ## held, fly, drop
var who := -1
var from := -1
var pos := Vector3(0, 6, 0)
var vel := Vector3.ZERO
var heat := 0.0          ## 0 calm, 1 bursting
var fuse := 8.0
var age := 0.0
var bank := 0.0
var took := 0.0
var splats := []
const TABLES := [[-4.6, -1.6], [4.6, -1.6], [0, 2.4]]
const WIDE := 1.45       ## a table top
const TALL_ := .95       ## and how high it is

func _ready() -> void:
	steps = true
	scene(24, 13.8, 15, 17, Vector3(0, .6, .7))
	_begin()

func _play() -> void:
	await deal()
	level()
	Places.lagoon(W, cam)
	for q in TABLES:
		var t := Kit.grp(W, q[0], 0, q[1])
		flat(Kit.ell(WIDE * 1.02, WIDE * .8, 36), "a8481c", Vector3(q[0], .012, q[1] + .3), 0.0, 0.0)
		Kit.add(t, Kit.lathe([[0, 0], [WIDE - .12, 0], [WIDE - .05, TALL_ * .5], [WIDE - .12, TALL_ - .2], [0, TALL_ - .2]], 44), "tomato", Vector3.ZERO, 1.0, {line = .003})
		Kit.add(t, Kit.lathe([[0, TALL_ - .2], [WIDE, TALL_ - .2], [WIDE + .06, TALL_ - .1], [WIDE, TALL_], [0, TALL_]], 44), "cream", Vector3.ZERO, 1.0, {line = .003})
		Kit.add(t, Kit.lathe([[0, TALL_ + .012], [WIDE - .2, TALL_ + .012]], 44), Kit.flat("ffb81c"), Vector3.ZERO, 1.0, {line = 0.0})
		# two chevrons: hop up
		for k in 2: Kit.add(t, Kit.extrude(Kit.poly([[-.55, -.22], [0, .2], [.55, -.22], [.55, .06], [0, .48], [-.55, .06]]), 0), Kit.flat("c4602a"), Vector3(0, TALL_ + .024, .3 - k * .55), 1.0, {line = 0.0, rx = -PI / 2})
		Kit.bake(t)
	can = Kit.grp(self) if not can else can
	if can.get_child_count() == 0: Props.shaker(can, Vector3(0, -.2, 0), .5)
	clock = 0
	bank = 0
	splats.clear()
	for i in S.size():
		S[i].merge({score = 0, card = "", burst = 0}, true)
		S[i].g.mood = "idle"
		var h := Vector2([-8, 8, -8, 8][i], [-4, -4, 4, 4][i]) if S.size() == 4 else ringed(i, 8.6, 4.4)
		put(S[i], h.x, h.y)
	_fresh(_anywhere(7.0))
	await countdown("Hold it. But not too long")
	live = true

func floor_at(x: float, z: float) -> float:
	for q in TABLES: if Vector2(x - q[0], z - q[1]).length() < WIDE: return TALL_
	return 0.0

## Somewhere on the floor or a table, and never right on top of anybody.
func _anywhere(high: float) -> Vector3:
	var best := Vector3(0, high, 0)
	var far := -1.0
	for i in 6:
		var p := Vector3(randf_range(-8.0, 8.0), high, randf_range(-4.2, 4.2))
		var near: float = S.map(func(s): return Vector2(s.x - p.x, s.z - p.z).length()).min()
		if near > far:
			far = near
			best = p
		if near > 3.0: break
	return best

func _fresh(p: Vector3) -> void:
	mode = "drop"
	who = -1
	from = -1
	pos = p
	vel = Vector3.ZERO
	heat = 0
	age = 0
	fuse = randf_range(minf(tu("fuse0"), tu("fuse1")), tu("fuse1")) * (.65 if clock > TIME - 12 else 1.0)

func tick() -> void:
	if mode != "held":
		vel.y -= 20 * STEP
		pos += vel * STEP
		var low := floor_at(pos.x, pos.z) + .35
		if pos.y < low:
			pos.y = low
			vel *= .0 if mode == "drop" else .92
			vel.y = 0.0
			if vel.length() < 1.5: mode = "drop"
		if absf(pos.x) > half.x: vel.x *= -.7; pos.x = clampf(pos.x, -half.x, half.x)
		if absf(pos.z) > half.y: vel.z *= -.7; pos.z = clampf(pos.z, -half.y, half.y)
		if live:
			for s in S:
				if N.drives(s.p) and s.stun <= 0 and s.g.visible and not (s.p.slot == from and N.clock() - took < .5) and Vector2(s.x - pos.x, s.z - pos.z).length() < 1.15 and pos.y < s.y + 2.2: ask("take%d" % s.p.slot, "take", [s.p.slot])
	else: pos = spot(S[who]) + Vector3(.1, 2.2, .1)
	if not live: return
	clock += STEP
	if mode != "drop" or heat > 0: age += STEP
	if N.boss: heat = clampf(age / fuse, 0, 1)
	if N.boss and mode == "held":
		bank += STEP * tu("earn") * (1 + heat * 2) * (2 if clock > TIME - tu("double") else 1)
		if bank >= 1:
			bank -= 1
			N.tell("point", [who])
	# time is up: the shaker that is out still has to go off. If nobody has touched it, it starts to fizz by itself
	if clock >= TIME and age <= 0: age = STEP
	if N.boss and heat >= 1:
		var wet := []
		for s in S: if s.p.slot == who or Vector2(s.x - pos.x, s.z - pos.z).length() < (1.5 if mode == "held" else tu("blast")): wet.append(s.p.slot)
		N.tell("burst", [who if mode == "held" else -1, wet, pos, _anywhere(9.0), clock >= TIME])
	Dress.say(top, "Last one!" if clock >= TIME else "Double points!" if TIME - clock < tu("double") else "")
	drain(TIME - clock, TIME)

func world() -> Array: return [snappedf(heat, .01)]
func on_world(_t: float, a: Array) -> void: heat = a[0]

## X always shoves, with the shaker or without it. This is the other button.
func _throw(s: Dictionary) -> void:
	if mode == "held" and who == s.p.slot and s.stun <= 0:
		s.punch = .2
		var p := spot(s) + Vector3(s.dx * .8, 1.6, s.dz * .8)
		# help the throw a little toward whoever you are facing
		var d := Vector2(s.dx, s.dz)
		for o in S:
			var q := Vector2(o.x - s.x, o.z - s.z)
			if o != s and o.g.visible and q.length() > .5 and q.normalized().dot(d.normalized()) > .86: d = q.normalized()
		ask("toss", "toss", [s.p.slot, p, Vector3(d.x * 14 * tu("toss"), 3.6, d.y * 14 * tu("toss"))])

func _my_pad(s: Dictionary) -> Dictionary:
	var o := super(s)
	if not G.auto:
		o.throw = s.get("t_", false) and not G._pause
		s.t_ = false
	return o

func _move(s: Dictionary, i: Dictionary) -> void:
	if live and i.get("throw", false): _throw(s)
	super(s, i)

func on_hit(by: Dictionary, s: Dictionary, how: String) -> void:
	# a good shove takes it off them
	if N.boss and how == "shove" and mode == "held" and who == s.p.slot: N.tell("take", [by.p.slot])

func allow(n: String, a: Array) -> bool:
	match n:
		"take": return live and mode != "held" and S[a[0]].stun <= 0
		"toss": return live and mode == "held" and who == a[0]
	return super(n, a)

func on_ev(n: String, a: Array) -> void:
	super(n, a)
	match n:
		"take":
			if mode == "fly" and from >= 0 and from != a[0]: pop("Yours!", pos.x, pos.z, Color("ffc53d"))
			mode = "held"
			who = a[0]
			S[who].g.pop(6)
			# nobody can take it straight back
			S[who].safe = maxf(S[who].safe, tu("grace"))
			G.sfx("pick")
		"toss":
			mode = "fly"
			from = a[0]
			who = -1
			pos = a[1]
			vel = a[2]
			took = N.clock()
			G.sfx("whoosh", 1.3)
		"point":
			S[a[0]].score += 1
			if S[a[0]].p.human: G.sfx("tick", 1.4 + heat)
		"burst":
			G.sfx("splash")
			G.sfx("lose", .7)
			kick(.3)
			for i in a[1]:
				var s: Dictionary = S[i]
				s.burst += 1
				var lost: int = mini(s.score, int(tu("cost")) if i == a[0] else int(tu("splash")))
				s.score -= lost
				s.card = "Soaked %d time%s" % [s.burst, "" if s.burst == 1 else "s"]
				pop("Soaked! -%d" % lost if lost else "Soaked!", s.x, s.z, Color("ff8d74"))
				if N.drives(s.p):
					var d := Vector2(s.x - a[2].x, s.z - a[2].z).normalized()
					s.merge({vy = 7.0, vx = d.x * 6, vz = d.y * 6, stun = tu("soak"), on = false}, true)
			var c := flat(Kit.star(11, 2.4, 1.5), "fff6da", Vector3(a[2].x, floor_at(a[2].x, a[2].z) + .04, a[2].z), 0.0, 0.0)
			splats.append(c)
			create_tween().tween_property(c, "scale", Vector3.ONE, .25).from(Vector3.ONE * .2).set_trans(Tween.TRANS_BACK)
			if splats.size() > 4: splats.pop_front().queue_free()
			_fresh(a[3])
			if not a[4]: return
			live = false
			can.visible = false
			await wait(1.0)
			phase = "wait"
			G.sfx("go", .7)
			Dress.say(top, "Bar is closed!")
			await wait(1.2)
			var o := S.duplicate()
			o.sort_custom(func(x, y): return x.score > y.score if x.score != y.score else x.burst < y.burst)
			finish(o)

func _process(dt: float) -> void:
	for s in locals(): s.t_ = live and (s.get("t_", false) or pressed(s, "power"))
	super(dt)
	if not can or not W: return
	var k := heat * heat
	can.position = pos + Vector3(sin(now * 61), cos(now * 53), 0) * k * .13
	can.rotation.z = sin(now * (8 + 40 * k)) * (.06 + .22 * k)
	can.scale = Vector3.ONE * (1 + .5 * k + .08 * k * sin(now * 30))
	for s in S: s.fast = tu("hold") if mode == "held" and who == s.p.slot else 1.0

func extra() -> void:
	if mode == "held" and phase == "play":
		if S[who].safe > 0 and S[who].g.visible:
			# a ring round whoever cannot be shoved yet
			var c := at(spot(S[who]) + Vector3(0, .8, 0))
			ui.draw_arc(c, 58, 0, TAU, 40, UI.INK, 9, true)
			ui.draw_arc(c, 58, 0, TAU, 40, Color("fff0d0"), 4, true)
		var a := at(pos + Vector3(0, 1.5, 0))
		ui.draw_arc(a, 19, 0, TAU, 32, UI.INK, 12, true)
		ui.draw_arc(a, 19, -PI / 2, -PI / 2 + TAU * maxf(.02, heat), 32, Color("ffd84a").lerp(Color("f03a22"), heat), 7, true)

func think(s: Dictionary) -> Dictionary:
	if s.lag <= 0:
		s.lag = randf_range(.15, .4) * (1.4 - skill() * .6)
		var hot := heat > .55 + .2 * sin(s.p.slot * 4.0)
		var o := close(s)
		if mode == "held" and who == s.p.slot:
			# keep away from everyone, then line up a throw
			if hot and o: s.T = Vector2(o.x, o.z)
			elif o: s.T = Vector2(clampf(s.x + (s.x - o.x) * 2, -9, 9), clampf(s.z + (s.z - o.z) * 2 + randf_range(-3, 3), -4.8, 4.8))
		elif mode == "held":
			var h: Dictionary = S[who]
			s.T = Vector2(clampf(s.x * 2 - h.x, -9, 9), clampf(s.z * 2 - h.z, -4.8, 4.8)) if hot else Vector2(h.x, h.z)
		elif heat < .7: s.T = Vector2(pos.x, pos.z)
		else: s.T = Vector2(-signf(pos.x) * 8, -signf(pos.z) * 4)
	var r := toward(s, s.T.x, s.T.y)
	# hop up when there is a table in the way
	r.jump = s.on and floor_at(s.x + r.x * .7, s.z + r.z * .7) > s.y + .3
	r.held = true
	if mode == "held" and who == s.p.slot:
		r.act = shove_near(s, .02 + .03 * skill())
		r.throw = heat > .55 + .2 * sin(s.p.slot * 4.0) and randf() < .04
	else: r.act = mode == "held" and heat < .6 and shove_near(s, .03 + .04 * skill())
	return r
