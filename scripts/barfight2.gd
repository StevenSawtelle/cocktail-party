extends "res://scripts/barfight.gd"
## Bar Fight 2. The same scrap on the same roof, but every character brings a power of their own.
## Whoever uses a power decides whom it hit, just like a shove. Everybody else only sees it happen.

## By character: what it is called, what it does, and how long it rests afterwards.
const POWERS := [
	["Toothpick", "A long lunge, straight ahead", 4.0],
	["Cherry Bomb", "Lob one. It fizzes, then goes off", 5.0],
	["Sour Spray", "A jet of juice that shoves everyone back", 4.5],
	["Deep Freeze", "Freezes anybody standing near you", 6.5],
	["Updraft", "Whoosh up, then float back down", 5.0],
	["Boomerang", "Out, and back. It hits both ways", 4.5],
	["Thorns", "For a moment, whoever touches you flies", 6.5],
	["Pop!", "Fires you into the air. Stand clear", 5.0],
	["Vanish", "Gone. Then behind somebody else", 6.0],
	["Double Shot", "Everything faster for four seconds", 8.0],
	["Egg Roll", "Curl up and bowl them over", 5.0],
	["Hot Breath", "A blast of flame, right in front", 4.5],
]
enum {POKE, BOMB, SPRAY, FREEZE, RISE, SPIN, THORNS, POP, VANISH, SHOTS, ROLL, FLAME}
const LAST := [.24, 1.15, .4, .3, 2.6, 1.5, 2.5, .3, .25, 4.0, 1.1, .38]   ## how long each one goes on

var on_ := []            ## powers going on now: {s, k, t, x, y, f, n, hit}
var cloud := {}          ## the cloud explaining a power: {s, t, most}

func _before() -> void:
	on_.clear()
	cloud = {}
	for s in S: s.merge({rest_ = 0.0, ice = 0.0, icen = null, spin_ = 0.0, p_ = false}, true)
	var most: float = tu("tell")
	if most <= 0 or round_no > 1: return
	if practice:
		# you are already playing, so only your own, over your head
		_tell_mine()
		return
	built()
	phase = "intro"
	Dress.say(top, "Know your powers")
	await wait(.5)
	for s in locals() + S.filter(func(q): return not q.p.human):
		cloud = {s = s, t = 0.0, most = most}
		s.g.pop(8)
		G.sfx("join", 1.0 + s.p.slot * .06)
		var u := 0.0
		while u < most:
			await get_tree().process_frame
			u += get_process_delta_time()
			if not N.on and u > .35 and G.any_hit(): break
	cloud = {}

func _tell_mine() -> void:
	for s in locals():
		cloud = {s = s, t = 0.0, most = 3.6}
		await wait(3.6)
	cloud = {}

func power_of(s: Dictionary) -> Array: return POWERS[s.p.ch]
func front(s: Dictionary, o: Dictionary) -> float: return (o.x - s.x) * s.face
func _rivals(s: Dictionary) -> Array: return S.filter(func(o): return o != s and o.g.visible and o.out <= 0 and not o.done)

# ---------- pressing it ----------
func _process(dt: float) -> void:
	for s in locals(): s.p_ = live and (s.get("p_", false) or pressed(s, "power"))
	super(dt)
	if cloud: cloud.t += dt

func _me_pad(s: Dictionary) -> Dictionary:
	var o := super(s)
	if not G.auto:
		o.power = s.get("p_", false) and not G._pause
		s.p_ = false
	return o

func _doing(s: Dictionary, k: int) -> bool: return on_.any(func(q): return q.s == s and q.k == k)

func _move(s: Dictionary, i: Dictionary) -> void:
	s.rest_ = maxf(0, s.get("rest_", 0.0) - STEP)
	if s.get("ice", 0.0) > 0: i = {}
	if live and i.get("power", false) and s.rest_ <= 0 and s.stun <= 0 and not s.done: _use(s)
	if _doing(s, SHOTS):
		s.cd = maxf(0, s.cd - STEP)
		if s.stun <= 0: s.x += s.vx * .55 * STEP
	if _doing(s, ROLL):
		# you can steer it, but not stop it
		var x: float = i.get("x", 0.0)
		if x: s.face = x
		s.vx = move_toward(s.vx, s.face * 14, 70 * STEP)
		i = i.merged({x = s.face, shove = false}, true)
	elif _doing(s, POKE):
		s.vx = s.face * 21
		s.vy = maxf(s.vy, 0)
	super(s, i)
	if _doing(s, RISE) and s.vy < -2.4: s.vy = -2.4

func _use(s: Dictionary) -> void:
	var k: int = s.p.ch
	s.rest_ = POWERS[k][2] * tu("rest")
	var l := [s.p.slot, k, snappedf(s.x, .01), snappedf(s.y, .01), s.face, -1.0, 0.0]
	match k:
		RISE: s.merge({vy = 17.0, on = {}, jmp = false, dbl = true}, true)
		POP: s.merge({vy = 22.0, on = {}, jmp = false, dbl = true}, true)
		VANISH:
			# behind the nearest rival, or a few steps on when there is nobody about. Off the edge, always back to the roof
			var near := {}
			for o in _rivals(s): if o.y > -1 and (near.is_empty() or absf(o.x - s.x) + absf(o.y - s.y) < absf(near.x - s.x) + absf(near.y - s.y)): near = o
			var to := Vector2(clampf(s.x + s.face * 5, -6.8, 6.8), maxf(s.y, .4))
			if near and absf(near.x) < 7.2:
				to = Vector2(clampf(near.x - near.face * 1.15, -7.2, 7.2), near.y + .1)
				s.face = signf(near.x - to.x) if near.x != to.x else near.face
			l[5] = to.x
			l[6] = to.y
			put(s, to.x, to.y)
			s.dbl = true
			l[4] = s.face
	if N.wired and not N.boss: _begin_power(l)
	N.req("power", l)

func allow(n: String, a: Array) -> bool:
	if n == "power": return live and not S[a[0]].done
	return super(n, a)

func on_ev(n: String, a: Array) -> void:
	if n == "power":
		# whoever pressed it has started already
		var mine: bool = N.wired and not N.boss and N.drives(S[a[0]].p)
		if not mine: _begin_power(a)
		return
	if n == "hurt" and a[5] == "freeze":
		var f: Dictionary = S[a[0]]
		f.ice = a[3]
		_ice(f)
	super(n, a)

func _begin_power(a: Array) -> void:
	var s: Dictionary = S[a[0]]
	var k: int = a[1]
	var q := {s = s, k = k, t = 0.0, x = a[2], y = a[3], f = a[4], n = null, hit = [], vy = 0.0, back = false, puff = 0.0}
	if not N.drives(s.p): s.rest_ = POWERS[k][2] * tu("rest")
	on_.append(q)
	s.punch = .2
	s.g.pop(-7)
	pop(POWERS[k][0], s.x, s.y + .5, G.loud(s.p))
	var mid := Vector3(q.x, q.y + .8, .8)
	match k:
		POKE:
			q.n = Kit.grp(W)
			Kit.stick(q.n, Vector2(-.6, 0), Vector2(2.3, 0), .12, .05, Kit.INK)
			Kit.stick(q.n, Vector2(-.55, 0), Vector2(2.18, 0), .075, .02, "ffb81c", .1)
			Kit.add(q.n, Kit.ball(), "tomato", Vector3(-.6, 0, .1), .22, {line = .003})
			G.sfx("whoosh", 1.2)
		BOMB:
			q.n = Kit.grp(W)
			Kit.add(q.n, Kit.ball(), "cherry", Vector3.ZERO, .52, {line = .0035})
			Kit.paper(q.n, Kit.ell(.12, .09, 14), "ffd0d8", Vector3(-.2, .2, .5))
			Kit.stick(q.n, Vector2(.05, .45), Vector2(.35, 1.0), .06, .045)
			Kit.paper(q.n, Sets.spark(.3, .1, 6), "ffd35c", Vector3(.36, 1.05, .1))
			q.x += q.f * .7
			q.y += 1.0
			q.vy = 6.0
			G.sfx("whoosh", .9)
		SPRAY:
			q.n = Kit.grp(W, q.x, q.y + .85, .9)
			q.n.scale.x = q.f
			Kit.paper(q.n, Kit.poly([[.3, -.16], [5.4, -1.0], [5.9, -.4], [5.5, 0], [6.0, .45], [5.4, 1.0], [.3, .16]]), Kit.INK)
			Kit.paper(q.n, Kit.poly([[.38, -.1], [5.25, -.84], [5.7, -.36], [5.3, 0], [5.8, .4], [5.25, .84], [.38, .1]]), "ffd21f", Vector3(0, 0, .02))
			Kit.paper(q.n, Kit.poly([[.5, -.03], [4.9, -.28], [5.0, .2], [.5, .04]]), "fff3a8", Vector3(0, 0, .04))
			G.sfx("splash", 1.3)
		FREEZE:
			Fx.ring(W, mid, "b8f1ff", 2.7, .45, true)
			Fx.burst(W, mid, ["b8f1ff", "ffffff", "6fd0f0"], 18, 6.0, .16)
			G.sfx("ding", 1.6)
		RISE:
			Fx.ring(W, mid, "ff8fb4", 2.0, .4, true)
			dust(q.x, q.y, 9, "ffd0de", 4.0)
			G.sfx("whoosh", 1.5)
		SPIN:
			q.n = Kit.grp(W)
			Props.cut(q.n, Kit.bez(-.85, -.2, [[-.85, .5, -.45, .8, 0, .8], [.45, .8, .85, .5, .85, -.2]]), "peel", Vector3.ZERO, .25, {inset = .03})
			Kit.paper(q.n, Kit.bez(-.64, -.1, [[-.62, .4, -.35, .6, 0, .6], [.35, .6, .62, .4, .64, -.1]]), "ffd9a0", Vector3(0, 0, .15))
			for a_ in [.6, 1.57, 2.54]: Kit.stick(q.n, Vector2(0, -.06), Vector2(cos(a_) * .55, sin(a_) * .52), .02, .035, "ff8a1f", .18)
			q.y += .8
			G.sfx("whoosh", 1.1)
		THORNS:
			q.n = Kit.grp(W)
			Kit.paper(q.n, Kit.star(13, 1.62, .95), Kit.INK, Vector3(0, 0, 0))
			Kit.paper(q.n, Kit.star(13, 1.48, .92), "8a4cc4", Vector3(0, 0, .02))
			Kit.paper(q.n, Kit.star(13, 1.18, .8), "4fae3d", Vector3(0, 0, .04))
			G.sfx("hit", 1.5)
		POP:
			Fx.ring(W, mid, "ffe0a0", 3.0, .4, true)
			Fx.burst(W, mid, ["e6ab6c", "fff0d0", "ffb81c"], 20, 7.0, .15)
			G.sfx("pop", .8)
			kick(.14)
		VANISH:
			for v in [Vector3(q.x, q.y + .8, .8), Vector3(a[5], a[6] + .8, .8)]: Fx.burst(W, v, ["4a7bf0", "c8dafd", "86aef8"], 16, 5.0, .2)
			G.sfx("fizz", 1.4)
			q.x = a[5]
			q.y = a[6]
		SHOTS: G.sfx("gulp", 1.4)
		ROLL: G.sfx("whoosh", .8)
		FLAME:
			q.n = Kit.grp(W, q.x, q.y + .9, .9)
			q.n.scale.x = q.f
			for e in [[1.0, "12102a", 0.0], [.92, "f03a22", .02], [.7, "ff8a1f", .04], [.42, "ffd35c", .06]]:
				var p := Kit.poly([[.3, -.1], [1.3, -.85], [2.0, -.62], [2.5, -.8], [2.75, -.3], [3.3, .1], [2.7, .3], [2.9, .85], [2.1, .72], [1.5, 1.05], [.3, .12]])
				for j in p.size(): p[j] = Vector2(.3 + (p[j].x - .3) * e[0], p[j].y * e[0])
				Kit.paper(q.n, p, e[1], Vector3(0, 0, e[2]))
			G.sfx("whoosh", .6)

## Hit everybody the test says yes to, once each.
func _strike(q: Dictionary, test: Callable, vx: float, vy: float, stun: float, how := "power") -> void:
	if not live or not N.drives(q.s.p): return
	var k: float = tu("force")
	for o in _rivals(q.s):
		if o in q.hit or o.safe > 0 or o.stun > .9 or not test.call(o): continue
		q.hit.append(o)
		var way: float = q.f if q.k in [POKE, SPRAY, FLAME, ROLL] else signf(o.x - q.x) if absf(o.x - q.x) > .05 else q.f
		hurt(q.s, o, way * vx * k, vy * k, stun, how)

func tick() -> void:
	super()
	for s in S:
		s.ice = maxf(0, s.get("ice", 0.0) - STEP)
		if s.ice <= 0 and is_instance_valid(s.get("icen")):
			dust(s.x, s.y + .5, 8, "b8f1ff", 4.0)
			G.sfx("rim", 1.3)
			s.icen.queue_free()
			s.icen = null
	for q in on_:
		var s: Dictionary = q.s
		q.t += STEP
		var n: Node3D = q.n if is_instance_valid(q.n) else null
		match q.k:
			POKE:
				if n:
					n.position = Vector3(s.x, s.y + .85, 1.0)
					n.scale.x = q.f
				_strike(q, func(o): return front(s, o) > -.4 and front(s, o) < 2.7 and absf(o.y - s.y) < 1.15, 16, 5.5, .45)
			BOMB:
				q.vy -= 24 * STEP
				q.x += q.f * maxf(0, 7.5 - q.t * 5) * STEP
				q.y += q.vy * STEP
				var fl := _floor_under(q.x, q.y + .4)
				if q.y < fl + .5 and q.y > fl - .4:
					q.y = fl + .5
					q.vy = absf(q.vy) * .35 if absf(q.vy) > 3 else 0.0
				if n:
					n.position = Vector3(q.x, q.y, .9)
					n.scale = Vector3.ONE * (1 + .16 * sin(q.t * q.t * 40))
				if q.t >= LAST[BOMB]:
					Fx.ring(W, Vector3(q.x, q.y, .9), "ffd35c", 3.2, .4, true)
					Fx.burst(W, Vector3(q.x, q.y, .9), ["ff2f4a", "ff8a1f", "ffd35c", "fff0d0"], 28, 8.0, .2)
					G.sfx("hit", .6)
					G.sfx("splash", .8)
					kick(.25)
					_strike(q, func(o): return Vector2(o.x - q.x, o.y + .7 - q.y).length() < 2.9, 15, 9, .55)
			SPRAY:
				if n: n.scale = Vector3(q.f * minf(1, q.t * 9), 1 - maxf(0, q.t - .25) * 5, 1)
				_strike(q, func(o): return (o.x - q.x) * q.f > 0 and (o.x - q.x) * q.f < 6.2 * minf(1, q.t * 9) and absf(o.y - q.y) < 1.3, 15.5, 3.5, .3)
			FREEZE: if q.t < .12: _strike(q, func(o): return Vector2(o.x - s.x, o.y - s.y).length() < 2.7, 0, 0, 1.5, "freeze")
			RISE: if q.t < .15: _strike(q, func(o): return Vector2(o.x - q.x, o.y - q.y).length() < 1.8, 7, 10, .35)
			SPIN:
				# out, slowing, and home to wherever its owner is by then
				var v: float = 17.0 * (1 - q.t / .55)
				if q.t < .55: q.x += q.f * v * STEP
				else:
					if not q.back:
						q.back = true
						q.hit.clear()
					var d := Vector2(s.x - q.x, s.y + .8 - q.y)
					var go := d.limit_length((6 + (q.t - .55) * 22) * STEP)
					q.x += go.x
					q.y += go.y
					if d.length() < .5: q.t = 9.0
				if n:
					n.position = Vector3(q.x, q.y, .9)
					n.rotation.z -= STEP * 17 * q.f
				_strike(q, func(o): return Vector2(o.x - q.x, o.y + .75 - q.y).length() < 1.15, 11.5, 6, .4)
			THORNS:
				if n:
					n.position = Vector3(s.x, s.y + .8, s.g.position.z - .4)
					n.rotation.z += STEP * 2.5
					n.scale = Vector3.ONE * (minf(1, q.t * 8) * (1 + .05 * sin(q.t * 20)))
					n.visible = s.g.visible
				q.x = s.x
				if N.drives(s.p): s.safe = maxf(s.safe, .05)
				if fmod(q.t, .8) < STEP: q.hit.clear()
				_strike(q, func(o): return absf(o.x - s.x) < 1.55 and absf(o.y - s.y) < 1.4, 13, 6.5, .45)
			POP: if q.t < .15: _strike(q, func(o): return Vector2(o.x - q.x, o.y - q.y).length() < 2.6, 14, 7.5, .45)
			VANISH: if q.t > .08: _strike(q, func(o): return absf(o.x - s.x) < 1.7 and absf(o.y - s.y) < 1.1, 12, 6, .4)
			SHOTS:
				q.puff -= STEP
				if q.puff < 0 and s.g.visible:
					q.puff = .11
					if bits.size() < 40: dust(s.x - s.face * .4, s.y + randf_range(.1, 1.0), 1, "c89a6a", 1.0)
			ROLL:
				s.spin_ -= s.face * STEP * 15
				q.f = s.face
				if fmod(q.t, .4) < STEP: q.hit.clear()
				_strike(q, func(o): return absf(o.x - s.x) < 1.25 and absf(o.y - s.y) < 1.2, 14.5, 8, .45)
			FLAME:
				if n: n.scale = Vector3(q.f * minf(1, q.t * 12), (1 + .12 * sin(q.t * 60)) * (1 - maxf(0, q.t - .26) * 7), 1)
				_strike(q, func(o): return (o.x - q.x) * q.f > -.2 and (o.x - q.x) * q.f < 3.4 and absf(o.y - q.y) < 1.4, 16, 6.5, .5)
	for q in on_:
		if q.t < LAST[q.k] and q.s.out <= 0 and not (q.s.stun > .05 and q.k in [POKE, ROLL]): continue
		if is_instance_valid(q.n): q.n.queue_free()
		if q.k == ROLL: q.s.spin_ = 0.0
		q.t = 99.0
	on_ = on_.filter(func(q): return q.t < 90)

## A lump of ice round somebody.
func _ice(s: Dictionary) -> void:
	if is_instance_valid(s.get("icen")): s.icen.queue_free()
	s.icen = Kit.grp(W)
	var p := Kit.poly([[-.88, -.05], [.9, -.08], [.82, 1.85], [-.8, 1.92]])
	Kit.paper(s.icen, p, "9fe6fb", Vector3.ZERO, {a = .62})
	Kit.paper(s.icen, Kit.poly([[-.62, 1.65], [-.2, 1.62], [-.66, .7]]), "ffffff", Vector3(0, 0, .02), {a = .8})
	for i in p.size(): Kit.stick(s.icen, p[i], p[(i + 1) % p.size()], .05, .05, Kit.INK, .03)

func _pose(s: Dictionary) -> void:
	super(s)
	if s.get("spin_", 0.0) != 0.0:
		# rolled up: turn about the middle, not the feet
		var mid := Vector3(0, .72, 0)
		s.g.rotation.z = s.spin_
		s.g.position += mid - mid.rotated(Vector3.BACK, s.spin_)
	if is_instance_valid(s.get("icen")):
		s.icen.position = Vector3(s.x, s.y, s.g.position.z + .4)
		s.icen.visible = s.g.visible

# ---------- picture ----------
func _paint() -> void:
	super()
	if live:
		for s in locals():
			if not s.g.visible or s.done: continue
			# the ring over your head fills as your power comes back
			var a := at(Vector3(s.x, s.y + 1.95, .5)) - Vector2(0, 64 if G.duo else 36)
			var u := 1 - clampf(s.get("rest_", 0.0) / maxf(.01, POWERS[s.p.ch][2] * tu("rest")), 0, 1)
			ui.draw_circle(a, 15, UI.INK)
			if u >= 1:
				ui.draw_circle(a, 10.5 + sin(now * 7) * 1.2, Color("ffd35c"))
			else: ui.draw_arc(a, 8.5, -PI / 2, -PI / 2 + TAU * maxf(.02, u), 26, G.loud(s.p), 6, true)
	if cloud: _cloud()

## A puffy cloud over somebody's head, saying what their power is.
func _cloud() -> void:
	var s: Dictionary = cloud.s
	if not s.g.visible: return
	var p := power_of(s)
	var k := minf(1, cloud.t * 7) * minf(1, maxf(0, cloud.most - cloud.t) * 8 + .001)
	k *= 1 + .12 * exp(-cloud.t * 7) * sin(cloud.t * 26)
	if k < .02: return
	var body := UI.body()
	var w: float = maxf(UI.display().get_string_size(Words.t(p[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, 40).x, body.get_string_size(Words.t(p[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, 21).x) + 30
	var head := at(Vector3(s.x, s.y + TALL + .35, .5))
	var c := head + Vector2(0, -126)
	c.x = clampf(c.x, w / 2 + 70, ui.size.x - w / 2 - 70)
	c.y = maxf(c.y, 176)
	var puffs := []
	var n := maxi(4, int(w / 58))
	for i in n:
		var u := i / float(n - 1) - .5
		puffs.append([Vector2(u * w, -34 - 13 * cos(u * PI)), 33.0 + 7 * (i % 2)])
		puffs.append([Vector2(u * w, 34 + 10 * cos(u * PI)), 31.0 + 7 * ((i + 1) % 2)])
	for d in [-1, 1]: puffs.append([Vector2(d * (w / 2 + 14), 0), 42.0])
	var tail := [[head.lerp(c + Vector2(0, 60), .1), 8.0], [head.lerp(c + Vector2(0, 60), .55), 13.0]]
	for pass_ in 2:
		var grow := 5.0 if pass_ == 0 else 0.0
		var col: Color = UI.INK if pass_ == 0 else UI.CREAM
		for q in puffs: ui.draw_circle(c + q[0] * k, (q[1] + grow) * k, col)
		ui.draw_rect(Rect2(c - Vector2(w / 2, 40) * k, Vector2(w, 80) * k), col)
		for q in tail: ui.draw_circle(q[0], (q[1] + grow * .8) * k, col)
	if k < .6: return
	UI.text(ui, p[0], c + Vector2(0, -15), int(40 * minf(1, k)), Kit.col(Kit.C[Garnish.CAST[s.p.ch].c][1]))
	UI.text(ui, p[1], c + Vector2(0, 24), int(21 * minf(1, k)), UI.INK, body)

# ---------- bots ----------
func think(s: Dictionary) -> Dictionary:
	var o := super(s)
	if s.stun > 0 or s.get("rest_", 0.0) > 0: return o
	var k: int = s.p.ch
	# off the edge: some powers will save you
	if s.on.is_empty() and (absf(s.x) > 7.2 or s.y < -.3):
		if k in [RISE, POP, VANISH] and s.vy < -3 and s.y < .5 and randf() < .05 + .2 * skill(): o.power = true
		return o
	var chance := .012 + .035 * skill()
	for f in _rivals(s):
		if f.safe > 0: continue
		var d := absf(f.x - s.x)
		var near: bool = absf(f.y - s.y) < 1.1
		var ahead := front(s, f) > 0
		var good := false
		match k:
			POKE: good = near and ahead and d < 3.4 and absf(s.x + s.face * 5) < 7.2
			BOMB: good = ahead and d > 1.5 and d < 5
			SPRAY: good = near and ahead and d < 5.5
			FREEZE: good = near and d < 2.2
			RISE: good = near and d < 1.4
			SPIN: good = near and ahead and d < 5
			THORNS: good = near and d < 1.8
			POP: good = near and d < 1.9
			VANISH: good = d > 3 and f.y > -.5
			SHOTS: good = d < 5
			ROLL: good = near and ahead and d < 4.5 and absf(s.x + s.face * 6) < 9
			FLAME: good = near and ahead and d < 2.8
		if good and randf() < chance:
			o.power = true
			break
	return o

func _outside() -> void: Places.uptown(W)
