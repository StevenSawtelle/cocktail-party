extends Arena
## Hedge Bets. The whole hedge maze is on one screen and the camera never moves.
## Grab the golden shaker, carry it home to your own corner, and mind the hedges: they rearrange themselves.
const NX := 11
const NZ := 7
const C := 1.95
const THICK := .46
var TIME: float:
	get: return tu("time")
var SHIFT: float: ## how long each layout lasts
	get: return tu("shift")
var WARN: float: ## the ground shakes this long before
	get: return tu("warn")
var GOAL: int:
	get: return int(tu("goal"))
var plans := []          ## one set of standing hedges for each layout
var hedges := []         ## {a, b, x0, x1, z0, z1, n, lift, mat}
var clock := 0.0
var plan := 0
var holder := -1
var at_ := Vector2.ZERO  ## where the shaker lies
var free_at := 0.0       ## nobody can grab it again until then
var prize: Node3D
var homes := []
var REST: float: ## between one shove and the next
	get: return tu("rest")
var KEEP: float: ## nobody can take it off you for this long after you pick it up
	get: return tu("keep")
var got_at := -9.0

func _ready() -> void:
	jumps = false
	scene(25, 16.4, 17, 14, Vector3(0, .4, .75))
	half = Vector2(NX * C / 2 - .5, NZ * C / 2 - .5)
	run = 5.4
	_begin()

func _play() -> void:
	await deal()
	_build()
	for i in 4:
		S[i].merge({score = 0, card = "0 home", way = Vector2i(-1, -1), think_ = 0.0}, true)
		S[i].g.mood = "idle"
		var h: Vector2 = homes[i]
		put(S[i], h.x, h.y)
		S[i].big = .86
	await countdown("Bring the shaker home")
	live = true
	while live: await get_tree().process_frame
	await wait(1.0)
	var o := S.duplicate()
	o.sort_custom(func(a, b): return a.score > b.score if a.score != b.score else _far(a) < _far(b))
	for s in S: s.late_ = -_far(s)
	finish(o)

func _far(s: Dictionary) -> float: return Vector2(s.x, s.z).distance_to(at_)
func _mid(c: Vector2i) -> Vector2: return Vector2((c.x - (NX - 1) / 2.0) * C, (c.y - (NZ - 1) / 2.0) * C)
func _cell(p: Vector2) -> Vector2i: return Vector2i(clampi(roundi(p.x / C + (NX - 1) / 2.0), 0, NX - 1), clampi(roundi(p.y / C + (NZ - 1) / 2.0), 0, NZ - 1))
func _key(a: Vector2i, b: Vector2i) -> String:
	if b < a: return _key(b, a)
	return "%d %d %d %d" % [a.x, a.y, b.x, b.y]

## Can you still get everywhere?
func _whole(up_: Dictionary) -> bool:
	var seen := {Vector2i.ZERO: true}
	var line := [Vector2i.ZERO]
	while line:
		var c: Vector2i = line.pop_back()
		for d in [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.UP, Vector2i.DOWN]:
			var q: Vector2i = c + d
			if q.x < 0 or q.y < 0 or q.x >= NX or q.y >= NZ or seen.has(q) or up_.has(_key(c, q)): continue
			seen[q] = true
			line.append(q)
	return seen.size() == NX * NZ

func _build() -> void:
	level()
	clock = 0
	plan = 0
	holder = -1
	at_ = Vector2.ZERO
	free_at = 0
	got_at = -9.0
	hedges.clear()
	plans.clear()
	homes = [Vector2i(0, 0), Vector2i(NX - 1, NZ - 1), Vector2i(NX - 1, 0), Vector2i(0, NZ - 1)].map(_mid)
	Places.garden(W, cam, NX * C + .9, NZ * C + .9)
	for i in 4:
		var h: Vector2 = homes[i]
		flat(Kit.rrect(1.7, 1.7, .4), Color(G.colour(S[i].p)).darkened(.25), Vector3(h.x, .015, h.y), 0.0, 0.0)
		flat(Kit.rrect(1.4, 1.4, .32), G.colour(S[i].p), Vector3(h.x, .035, h.y), 0.0, 0.0)
	flat(Kit.ell(.82, .82, 32), "ffb81c", Vector3(0, .015, 0), 0.0, 0.0)
	flat(Kit.ell(.6, .6, 32), "fff0d0", Vector3(0, .035, 0), 0.0, 0.0)
	# every place a hedge could stand
	var all := []
	for x in NX: for z in NZ:
		if x < NX - 1: all.append([Vector2i(x, z), Vector2i(x + 1, z)])
		if z < NZ - 1: all.append([Vector2i(x, z), Vector2i(x, z + 1)])
	var up_ := {}
	var hub := Vector2i(NX / 2, NZ / 2)
	var order := all.duplicate()
	order.shuffle()
	for e in order:
		if up_.size() >= int(tu("walls")): break
		if hub in e: continue
		up_[_key(e[0], e[1])] = true
		if not _whole(up_): up_.erase(_key(e[0], e[1]))
	for k in int(TIME / SHIFT) + 2:
		plans.append(up_.duplicate())
		var gone_ := up_.keys()
		gone_.shuffle()
		for q in gone_.slice(0, int(tu("moves"))): up_.erase(q)
		order.shuffle()
		var n := 0
		for e in order:
			var q := _key(e[0], e[1])
			if n >= int(tu("moves")): break
			if up_.has(q) or q in gone_.slice(0, int(tu("moves"))) or hub in e: continue
			up_[q] = true
			if _whole(up_): n += 1
			else: up_.erase(q)
	for e in all:
		var p := (_mid(e[0]) + _mid(e[1])) / 2
		var side: bool = e[0].x != e[1].x
		var g := Kit.grp(W, p.x, 0, p.y)
		var l := C + .1
		var m := flat(Kit.rrect(THICK if side else l, l if side else THICK, .2), "d9803a", Vector3(p.x, .02, p.y), 0.0, 0.0)
		m.visible = false
		var tall := Kit.rrect(THICK if side else l, l if side else THICK, .2)
		# every piece goes by the same number: where two meet they are one hedge, with no line across the join
		Kit.one(Kit.add(g, Kit.extrude(tall, .85), Kit.paint("3f9a3a", "1f6a42"), Vector3(0, .42, 0), 1.0, {line = .003, rx = -PI / 2}), 7, 4.0)
		Kit.add(g, Kit.extrude(Kit.rrect((THICK if side else l) - .16, (l if side else THICK) - .16, .14), 0), Kit.flat("6cc04a"), Vector3(0, .87, 0), 1.0, {line = 0.0, rx = -PI / 2})
		Kit.bake(g)
		var w := (THICK if side else C + THICK) / 2
		var d := (C + THICK if side else THICK) / 2
		var stands: bool = plans[0].has(_key(e[0], e[1]))
		hedges.append({key = _key(e[0], e[1]), x0 = p.x - w, x1 = p.x + w, z0 = p.y - d, z1 = p.y + d, n = g, m = m, lift = 1.0 if stands else 0.0, up = stands})
	prize = Kit.grp(W)
	Props.shaker(prize, Vector3.ZERO, .62)
	_show(0.0)

func _show(dt: float) -> void:
	for h in hedges:
		h.lift = move_toward(h.lift, 1.0 if h.up else 0.0, dt * 3.2)
		h.n.visible = h.lift > .02
		h.n.scale.y = maxf(.02, h.lift)
	var p := Vector3(at_.x, .1 + absf(sin(now * 3)) * .15, at_.y)
	if holder >= 0:
		var s: Dictionary = S[holder]
		p = spot(s) + Vector3(0, 1.7 + sin(now * 9) * .06, .05)
	prize.position = prize.position.lerp(p, minf(1, dt * 22) if holder >= 0 else 1.0)

func _process(dt: float) -> void:
	super(dt)
	if prize and is_instance_valid(prize): _show(dt)

func tick() -> void:
	if not live: return
	clock += STEP
	var k := mini(int(now_run() / SHIFT), plans.size() - 1)
	var part := fmod(now_run(), SHIFT)
	var warn := part > SHIFT - WARN and k + 1 < plans.size()
	for h in hedges:
		var will: bool = warn and plans[k + 1].has(h.key) != plans[k].has(h.key)
		h.m.visible = will and not h.up and fmod(part, .3) < .2
		h.n.position.y = absf(sin(now * 40)) * .05 if will and h.up else 0.0
	if k != plan:
		plan = k
		for h in hedges: h.up = plans[k].has(h.key)
		G.sfx("whoosh", .6)
		kick(.12)
	Dress.say(top, "Hedges are moving!" if warn else "%s has it!" % S[holder].p.name if holder >= 0 and not you(S[holder]) else "Take it home!" if holder >= 0 else "")
	drain(TIME - now_run(), TIME)
	for s in S:
		s.fast = tu("carry") if holder == s.p.slot else 1.0
		if not N.drives(s.p): continue
		if holder < 0 and s.stun <= 0 and now > free_at and Vector2(s.x, s.z).distance_to(at_) < .8: ask("grab%d" % s.p.slot, "grab", [s.p.slot])
		elif holder == s.p.slot and Vector2(s.x, s.z).distance_to(homes[s.p.slot]) < .75: ask("home%d" % s.p.slot, "home", [s.p.slot])
	if N.boss and now_run() > TIME: N.tell("end")

## Time since the start, the same on every screen.
var began := 0.0
func now_run() -> float: return maxf(0, now - began)

func countdown(how: String) -> void:
	await super(how)
	began = await N.agree("began", N.clock() - zero)
	if now < began: began = now

## Hedges stop you at any height, so there is no climbing out.
func _move(s: Dictionary, i: Dictionary) -> void:
	super(s, i)
	for h in hedges:
		if not h.up: continue
		var near := Vector2(clampf(s.x, h.x0, h.x1), clampf(s.z, h.z0, h.z1))
		var away := Vector2(s.x, s.z) - near
		var r := .3
		if away.length() < .0001:
			var e := [s.x - h.x0, h.x1 - s.x, s.z - h.z0, h.z1 - s.z]
			match e.find(e.min()):
				0: s.x = h.x0 - r
				1: s.x = h.x1 + r
				2: s.z = h.z0 - r
				3: s.z = h.z1 + r
		elif away.length() < r:
			var n := away.normalized()
			s.x = near.x + n.x * r
			s.z = near.y + n.y * r
			var into: float = s.vx * n.x + s.vz * n.y
			if into < 0:
				s.vx -= n.x * into
				s.vz -= n.y * into

func allow(n: String, a: Array) -> bool:
	match n:
		"grab": return live and holder < 0 and now > free_at
		"home": return live and holder == a[0]
	return super(n, a)

## One good shove, then catch your breath.
func act(s: Dictionary) -> void:
	if s.cd > 0: return
	super(s)
	s.cd = REST

func hurt(by: Dictionary, s: Dictionary, vx: float, vz: float, vy: float, stun: float, how: String) -> void:
	if how == "shove":
		if holder == s.p.slot and N.clock() - got_at < KEEP: return
		# arms do not go through hedges, and they are not that long either
		var a := Vector2(by.x, by.z)
		var b := Vector2(s.x, s.z)
		if a.distance_to(b) > 1.45: return
		for h in hedges: if h.up and Geometry2D.segment_intersects_segment(a, b, Vector2(h.x0, (h.z0 + h.z1) / 2), Vector2(h.x1, (h.z0 + h.z1) / 2)) != null or h.up and Geometry2D.segment_intersects_segment(a, b, Vector2((h.x0 + h.x1) / 2, h.z0), Vector2((h.x0 + h.x1) / 2, h.z1)) != null: return
	super(by, s, vx * .7, vz * .7, vy, stun, how)

func on_hit(_by: Dictionary, s: Dictionary, _how: String) -> void:
	if holder == s.p.slot and N.boss: N.tell("drop", [snappedf(s.x, .01), snappedf(s.z, .01)])

func on_ev(n: String, a: Array) -> void:
	super(n, a)
	match n:
		"grab":
			holder = a[0]
			got_at = N.clock()
			S[holder].g.pop(6)
			G.sfx("pick", 1.2)
		"drop":
			holder = -1
			at_ = Vector2(a[0], a[1])
			free_at = now + .75
		"home":
			var s: Dictionary = S[a[0]]
			holder = -1
			at_ = Vector2.ZERO
			free_at = now + .8
			s.score += 1
			s.card = "%d home" % s.score
			s.g.pop(9)
			G.sfx("win" if s == me else "ding")
			pop("Home!", s.x, s.z, Color("ffc53d"))
			if s.score >= GOAL: live = false
		"end": live = false

# ---------- bots ----------
func think(s: Dictionary) -> Dictionary:
	var o := {x = 0.0, z = 0.0, jump = false, act = false}
	s.think_ -= STEP
	var goal: Vector2 = homes[s.p.slot] if holder == s.p.slot else at_ if holder < 0 else Vector2(S[holder].x, S[holder].z)
	var here := Vector2(s.x, s.z)
	if s.think_ <= 0:
		s.think_ = randf_range(.18, .4) * (1.6 - skill() * .7)
		s.way = _step(_cell(here), _cell(goal))
	var t := goal if _cell(here) == _cell(goal) else _mid(s.way)
	var d := t - here
	# line up with the middle of the lane before turning into it
	if absf(d.x) > .25 and absf(d.y) > .25 and _cell(here) != _cell(goal):
		var c := _mid(_cell(here))
		d = Vector2(d.x, (c.y - here.y) * 3) if s.way.y == _cell(here).y else Vector2((c.x - here.x) * 3, d.y)
	if d.length() > .12:
		d = d.normalized() * [.8, .9, 1.0][G.opt.bots]
		o.x = d.x
		o.z = d.y
	o.act = holder >= 0 and holder != s.p.slot and shove_near(s, .02 + .03 * skill())
	return o

func _step(a: Vector2i, b: Vector2i) -> Vector2i:
	if a == b: return a
	var from := {b: b}
	var line := [b]
	while line:
		var c: Vector2i = line.pop_front()
		if c == a: return from[c]
		for d in [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.UP, Vector2i.DOWN]:
			var q: Vector2i = c + d
			if q.x < 0 or q.y < 0 or q.x >= NX or q.y >= NZ or from.has(q) or plans[plan].has(_key(c, q)): continue
			from[q] = c
			line.append(q)
	return a

func extra() -> void:
	if phase != "play": return
	for s in locals():
		# your arm, filling up again
		if s.cd > 0:
			var c := at(spot(s)) + Vector2(0, 22)
			ui.draw_line(c - Vector2(27, 0), c + Vector2(27, 0), UI.INK, 13, true)
			ui.draw_line(c - Vector2(23, 0), c + Vector2(-23 + 46 * (1 - s.cd / REST), 0), Color("ffc53d"), 6, true)
		# with two of you, whoever holds it is shown the way home
		if G.duo and holder != s.p.slot: continue
		_way(homes[s.p.slot] if holder == s.p.slot else at_ if holder < 0 else Vector2(S[holder].x, S[holder].z), holder >= 0 and holder != s.p.slot, G.colour(s.p) if G.duo else Color("ffb81c"))
	if G.duo and (holder < 0 or not S[holder].p.human): _way(at_ if holder < 0 else Vector2(S[holder].x, S[holder].z), holder >= 0, Color("ffb81c"))
	if holder >= 0 and N.clock() - got_at < KEEP:
		# safe for a moment
		var c := at(spot(S[holder]) + Vector3(0, .9, 0))
		ui.draw_arc(c, 44, -PI / 2, -PI / 2 + TAU * (1 - (N.clock() - got_at) / KEEP), 40, UI.INK, 10, true)
		ui.draw_arc(c, 44, -PI / 2, -PI / 2 + TAU * (1 - (N.clock() - got_at) / KEEP), 40, Color("ffc53d"), 5, true)

## An arrow over whatever you should go for next.
func _way(t: Vector2, high_: bool, c: Color) -> void:
	var a := at(Vector3(t.x, 2.6 if high_ else 1.5, t.y)) + Vector2(0, sin(now * 6) * 5)
	ui.draw_colored_polygon(PackedVector2Array([a + Vector2(-20, -40), a + Vector2(20, -40), a + Vector2(0, -8)]), UI.INK)
	ui.draw_colored_polygon(PackedVector2Array([a + Vector2(-12, -35), a + Vector2(12, -35), a + Vector2(0, -16)]), c)
