extends Arena
## Keg King. One against three. The king holds the top of a round bar and hurls kegs down it.
## The rebels climb up and shove the king off. Three falls and the crown is theirs.
var TIME: float:
	get: return tu("time")
const TOP := 2.5         ## how wide the top is
const MID := 4.3
const RISE := 1.12       ## how high each level is
var ROLL: float: ## how fast a keg goes
	get: return 7.6 * tu("roll")
var LIVES: int:
	get: return int(tu("lives"))
var SLAM: float: ## how far the king's landing reaches
	get: return tu("slam")
var clock := 0.0
var king := {}
var lives := LIVES
var kegs := []           ## {x, z, y, vy, dx, dz, n, t, hit, id}
var crown: Node3D
var count := 0
var slam_ := 0.0         ## until the king can slam again
var flying := false      ## the king jumped, and will land hard
var last := -1           ## who shoved the king last
var gap := 0.0           ## the king is climbing back up
var shaken := 0          ## shoves since the last fall

func _ready() -> void:
	steps = true
	scene(22, 13.2, 13.2, 16.4, Vector3(0, 1.0, -.2))
	_begin()

func controls() -> Array:
	if one < 0: return super()
	if G.duo and one >= 0 and S[one].p.human: return [KEY_MOVE, KEY_HOP, ["X or click", "X", "Shove. King: hurl a keg"]]
	return [KEY_MOVE, ["Space", "A", "Jump and slam"], ["X or click", "X", "Hurl a keg"]] if one == me.p.slot else [KEY_MOVE, KEY_HOP, KEY_SHOVE]

func floor_at(x: float, z: float) -> float:
	var r := Vector2(x, z).length()
	return RISE * 2 if r < TOP else RISE if r < MID else 0.0

func _play() -> void:
	await deal()
	await draw_sides()
	level()
	clock = 0
	lives = LIVES
	shaken = 0
	kegs.clear()
	slam_ = 0
	flying = false
	last = -1
	gap = 0
	half = Vector2(9.6, 5.9)
	king = S[one]
	_room()
	put(king, 0, 0, RISE * 2)
	king.merge({big = 1.45, fast = .72, score = 0, card = "The king", dz = 1.0, dx = 0.0, on = true}, true)
	var i := 0
	for s in on_side(1):
		put(s, [-7.6, 7.6, 0][i], [2.6, 2.6, 5.4][i])
		s.merge({score = 0, card = "Rebel", dx = [1.0, -1.0, 0.0][i], dz = [0.0, 0.0, -1.0][i]}, true)
		i += 1
	_crown()
	tags = me != king
	await versus(["The King", "The Rebels"], ["Stay on top. You have three crowns", "Shove the king off three times"])
	_count()
	await countdown("%s is the king" % king.p.name if not you(king) else "You are the king")
	live = true
	while live: await get_tree().process_frame
	phase = "wait"
	G.sfx("go", .7)
	Dress.say(top, "The king is down!" if lives <= 0 else "The king stands!")
	await wait(1.4)
	if lives > 0: king.score = lives
	finish_sides(1 if lives <= 0 else 0)

func _count() -> void: tally[0] = "%d crown%s left" % [lives, "" if lives == 1 else "s"]

func _room() -> void:
	var g := Places.castle(W, cam)
	for q in [[MID, 0.0, "tomato", "ffb81c", "e0401c"], [TOP, RISE, "orange", "fff0d0", "0fa39a"]]:
		var r: float = q[0]
		var y: float = q[1]
		Kit.add(g, Kit.lathe([[0, y], [r - .08, y], [r - .02, y + RISE * .5], [r - .1, y + RISE - .16], [r + .06, y + RISE - .14], [r + .06, y + RISE - .01], [0, y + RISE - .01]], 64), q[2], Vector3.ZERO, 1.0, {line = .003})
		Kit.add(g, Kit.lathe([[r - .28, y + RISE + .012], [r - .02, y + RISE + .012]], 64), Kit.flat(q[3]), Vector3.ZERO, 1.0, {line = 0.0})
		if y == 0: Kit.add(g, Kit.lathe([[0, y + RISE + .012], [r - .28, y + RISE + .012]], 64), Kit.flat("a8261f"), Vector3.ZERO, 1.0, {line = 0.0})
		else: Kit.add(g, Kit.lathe([[0, y + RISE + .012], [r - .28, y + RISE + .012]], 64), Kit.flat(q[4]), Vector3.ZERO, 1.0, {line = 0.0})
		# staves, so it reads as a giant keg
		var n := int(r * 7)
		for i in n:
			var a := i * TAU / n
			if sin(a) < -.25: continue
			Kit.add(g, Kit.extrude(Kit.rrect(.1, RISE - .34, .04), 0), Kit.flat(Kit.col(q[2]).darkened(.22)), Vector3(cos(a) * (r + .0), y + RISE * .45, sin(a) * (r + .0)), 1.0, {line = 0.0, ry = PI / 2 - a})
	Kit.add(g, Kit.extrude(Kit.star(5, 1.5, .66), 0), Kit.flat("ffb81c"), Vector3(0, RISE * 2 + .03, 0), 1.0, {line = 0.0, rx = -PI / 2, rz = PI / 2})
	var m := Sets.mover(W)
	for d in [-1, 1]:
		Sets.barrel(g, Vector3(d * 7.6, .1, -7.1), 1.3, "7d2a1c", "a8481c")
		# the court: banners, torches, and everybody who came to see him fall
		var b := Kit.grp(m, d * 4.7, 5.6, -7.2)
		Props.cut(b, Kit.poly([[-1.1, 0], [1.1, 0], [1.1, -3.4], [0, -2.7], [-1.1, -3.4]]), "berry", Vector3.ZERO, .1, {inset = .08})
		Sets.icon(b, "crown", "ffb81c", Vector3(0, -1.75, .1), .75)
		m.add(b, "swing", .03, 1.1, d)
		Sets.torch(m, g, Vector3(d * 9.8, 0, -7.0), .8)
	Kit.bake(g)

func _crown() -> void:
	crown = Kit.grp(W)
	Kit.add(crown, Kit.extrude(Kit.poly([[-.55, 0], [.55, 0], [.66, .62], [.3, .32], [0, .78], [-.3, .32], [-.66, .62]]), .16), "mustard", Vector3.ZERO, 1.0, {line = .003})
	for q in [[-.3, "f03a22"], [0, "0fa39a"], [.3, "f03a22"]]: Kit.paper(crown, Kit.ell(.08, .08, 12), q[1], Vector3(q[0], .15, .1))

## A keg on its side. Its axle lies across the way it rolls.
func _keg(a: Array) -> void:
	var n := Kit.grp(W, a[1], 0, a[2])
	n.rotation.y = atan2(a[3], a[4])
	var b := Kit.grp(n)
	Kit.add(b, Kit.lathe([[0, -.62], [.38, -.62], [.52, 0], [.38, .62], [0, .62]], 22), "wood", Vector3.ZERO, 1.0, {line = .003, rz = PI / 2})
	for x in [-.36, .36]: Kit.add(b, Kit.lathe([[.47, -.07], [.47, .07]], 22), Kit.flat("ffb81c"), Vector3(x, 0, 0), 1.0, {line = 0.0, rz = PI / 2})
	for x in [-1, 1]: Kit.add(b, Kit.extrude(Kit.star(4, .26, .1), 0), Kit.flat("ffb81c"), Vector3(x * .63, 0, 0), 1.0, {line = 0.0, ry = x * PI / 2})
	kegs.append({x = a[1], z = a[2], y = floor_at(a[1], a[2]) + .9, vy = 3.0, dx = a[3], dz = a[4], n = n, b = b, t = 0.0, hit = [], id = a[0]})

func act(s: Dictionary) -> void:
	if s != king:
		super(s)
		return
	if s.cd > 0: return
	s.cd = tu("kegw")
	s.punch = .22
	s.g.pop(7)
	# anyone within arm's reach is shoved as well
	s.hits = []
	_reach(s)
	count += 1
	N.req("keg", [count, snappedf(s.x + s.dx * .8, .01), snappedf(s.z + s.dz * .8, .01), snappedf(s.dx, .01), snappedf(s.dz, .01)])

func tick() -> void:
	for q in kegs.duplicate():
		q.t += STEP
		q.x += q.dx * ROLL * STEP
		q.z += q.dz * ROLL * STEP
		q.vy -= 26 * STEP
		q.y += q.vy * STEP
		var f := floor_at(q.x, q.z) + .5
		if q.y < f:
			q.y = f
			if q.vy < -4: G.sfx("land", .8)
			q.vy = -q.vy * .32 if q.vy < -2 else 0.0
		q.n.position = Vector3(q.x, q.y, q.z)
		q.b.rotation.x += ROLL / .5 * STEP
		for s in S:
			if s == king or s in q.hit or not N.drives(s.p) or s.safe > 0: continue
			if Vector2(s.x - q.x, s.z - q.z).length() < .85 and absf(s.y - q.y + .5) < .75:
				q.hit.append(s)
				hurt(king, s, q.dx * 9 * tu("keg"), q.dz * 9 * tu("keg"), 5.5 * minf(1, tu("keg")), tu("kegt"), "keg")
		if absf(q.x) > half.x + .5 or absf(q.z) > half.y + .6 or q.t > 4:
			Fx.burst(W, Vector3(q.x, .5, q.z), ["8a3a1a", "ffb81c", "fff0d0"], 10, 4.5, .14, 0)
			G.sfx("crack", 1.2)
			q.n.queue_free()
			kegs.erase(q)
	if not live: return
	clock += STEP
	Dress.say(top, "Dethrone the king" if not you(king) else "Hold the top")
	drain(TIME - clock, TIME)
	slam_ = maxf(0, slam_ - STEP)
	king.fast = tu("king")
	if N.drives(king.p):
		# the king's landing shakes the top
		if not king.on and king.vy > 2: flying = true
		elif king.on and flying:
			flying = false
			if king.y > RISE * 1.9 and slam_ <= 0 and king.stun <= 0:
				slam_ = tu("slamw")
				N.req("slam", [snappedf(king.x, .01), snappedf(king.z, .01)])
		if gap > 0: gap -= STEP
		elif king.y < RISE * 1.5 and king.on: ask("fell", "fell", [lives])
	if N.boss and clock >= TIME: N.tell("end")

func allow(n: String, a: Array) -> bool:
	if n == "fell": return live and a[0] == lives
	if n in ["keg", "slam"]: return live
	return super(n, a)

func hurt(by: Dictionary, s: Dictionary, vx: float, vz: float, vy: float, stun: float, how: String) -> void:
	# a king is heavy, but every shove leaves them less steady
	if s == king: super(by, s, vx * (.57 + .034 * tu("shake") * shaken), vz * (.57 + .034 * tu("shake") * shaken), 2.7, .25, how)
	else: super(by, s, vx, vz, vy, stun, how)

func on_hit(by: Dictionary, s: Dictionary, _how: String) -> void:
	if s == king:
		last = by.p.slot
		shaken += 1
	elif by == king: king.score += 1

func on_ev(n: String, a: Array) -> void:
	super(n, a)
	match n:
		"keg":
			_keg(a)
			G.sfx("whoosh", .8)
		"slam":
			Fx.ring(W, Vector3(a[0], RISE * 2 + .1, a[1]), "fff0d0", SLAM)
			G.sfx("land", .6)
			G.sfx("hit", .7)
			kick(.18)
			for s in on_side(1):
				if not N.drives(s.p) or s.y < RISE * 1.5: continue
				var d := Vector2(s.x - a[0], s.z - a[1])
				if d.length() < SLAM: hurt(king, s, d.normalized().x * 10, d.normalized().y * 10, 6, .5, "slam")
		"fell":
			lives -= 1
			shaken = 0
			_count()
			G.sfx("splash")
			G.sfx("lose", .8)
			kick(.35)
			pop("Dethroned!", king.x, king.z, Color("ffc53d"), king.y)
			if last >= 0:
				S[last].score += 1
				S[last].card = "%d dethroned" % S[last].score
				S[last].g.pop(10)
			last = -1
			if lives <= 0:
				king.g.mood = "sad"
				if N.boss: N.tell("end")
				return
			_climb()
		"end": live = false

## Back on top, and everyone else is blown off it.
func _climb() -> void:
	gap = tu("back")
	flying = false
	king.safe = tu("safe")
	if N.drives(king.p):
		put(king, 0, 0, RISE * 2 + 1.7)
		king.merge({stun = 0.0, vy = 2.0, on = false}, true)
	Fx.ring(W, Vector3(0, RISE * 2 + .1, 0), "ffb81c", 5.0, .6)
	for s in on_side(1):
		if not N.drives(s.p) or s.y < RISE * .5: continue
		var d := Vector2(s.x, s.z).normalized() if Vector2(s.x, s.z).length() > .1 else Vector2(1, 0)
		s.merge({vx = d.x * 11, vz = d.y * 11, vy = 6.0, stun = .6, on = false, safe = .8}, true)

func _process(dt: float) -> void:
	super(dt)
	if not W or king.is_empty() or not is_instance_valid(crown): return
	crown.position = king.g.position + Vector3(0, 2.05 * king.big, .1)
	crown.rotation.z = lerpf(crown.rotation.z, -king.vx * .05, minf(1, dt * 8))
	crown.scale = Vector3.ONE * (1.0 + .06 * sin(wk * 5))

func think(s: Dictionary) -> Dictionary:
	if s == king:
		var o := {}
		var near := close(s)
		if near:
			var d := Vector2(near.x - s.x, near.z - s.z)
			# look at them without walking off the edge
			o = {x = d.normalized().x, z = d.normalized().y}
			var to := Vector2(s.x, s.z) + d.normalized() * .5
			if to.length() > TOP * .5: o = toward(s, 0, 0, .2) if Vector2(s.x, s.z).length() > TOP * .55 else {x = o.x * .12, z = o.z * .12}
			if absf(o.x) + absf(o.z) < .3:
				s.dx = d.normalized().x
				s.dz = d.normalized().y
			o.act = s.cd <= 0 and randf() < STEP * (1.5 + 2.4 * skill()) and Vector2(s.dx, s.dz).dot(d.normalized()) > .8
			o.jump = near.y > RISE * 1.8 and d.length() < SLAM and slam_ <= 0 and randf() < STEP * (1.2 + 2.5 * skill())
		return o
	# wait a moment at the bottom, then climb from your own side
	var o := toward(s, king.x, king.z, .7)
	var d := Vector2(o.x, o.z)
	var h := floor_at(s.x + d.x * .75, s.z + d.y * .75)
	if h > s.y + .3: o.jump = s.on and randf() < STEP * (7 + 7 * skill())
	for q in kegs:
		var v := Vector2(s.x - q.x, s.z - q.z)
		if v.length() < 2.4 and v.normalized().dot(Vector2(q.dx, q.dz)) > .75 and absf(q.y - .5 - s.y) < 1.6:
			if s.on and v.length() < 1.7 and randf() < STEP * (3 + 10 * skill()): o.jump = true
			var e := Vector2(-q.dz, q.dx)
			if e.dot(v) < 0: e = -e
			o.x = e.x
			o.z = e.y
	o.held = true
	if s.y > RISE * 1.7 and Vector2(king.x - s.x, king.z - s.z).length() < 1.7 and s.cd <= 0: o.act = randf() < STEP * (3 + 5 * skill())
	return o
