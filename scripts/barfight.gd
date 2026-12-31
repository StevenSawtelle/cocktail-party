extends Plat
## Bar Fight. A scrap on the motel roof. Every hit makes you drunker, and drunker means you fly further.
var TIME: float:
	get: return tu("time")
var LIVES: int:
	get: return int(tu("lives"))
const ARM := 9.7         ## how long the neon sign's chains are
const HANG := 11.6
const RATE := 2.2
var roof := {}
var items := {}          ## things to pick up: id -> {x, y, top, brand, n}
var next_id := 0
var sign_: Node3D
var swing := {}          ## {at, dir}
var clock := 0.0
var drop_t := 3.0
var swing_t := 9.0
var outs := []

func _ready() -> void:
	scene(27, 15.4)
	edge = 99.0
	for s in S: s.merge({lives = LIVES, drunk = 0, kos = 0, dbl = true, held = -9, item = null, last = -1, home = 0.0}, true)
	_begin()

func _play() -> void:
	level()
	items.clear()
	outs.clear()
	swing = {}
	clock = 0
	drop_t = 2.5
	swing_t = 9.0
	next_id = 0
	eye = Vector2(0, 3.4)
	_outside()
	# the motel under the roof
	var b := Kit.grp(W, 0, 0, -1.2)
	Kit.paper(b, Kit.poly([[-6.7, -20], [6.7, -20], [6.7, -.5], [-6.7, -.5]]), "0b4a58")
	for i in 5:
		Kit.paper(b, Kit.poly([[-.72, -3.4], [.72, -3.4], [.72, -1.5], [-.72, -1.5]]), Kit.INK, Vector3((i - 2) * 2.6, 0, .02))
		Kit.paper(b, Kit.poly([[-.6, -3.3], [.6, -3.3], [.6, -1.6], [-.6, -1.6]]), "ffc85a" if i != 1 else "125e6c", Vector3((i - 2) * 2.6, 0, .04))
	Kit.bake(b)
	roof = ledge(0, 0, 7.4, "roof", {solid = true, h = .9})
	for d in [-1, 1]: ledge(d * 5.0, 2.9, 1.7, "wood")
	ledge(0, 5.0, 1.3, "tray", {sway = 3.4, rate = .8, cable = true})
	sign_ = Kit.grp(W, 0, HANG, 1.2)
	for d in [-1, 1]: Kit.stick(sign_, Vector2(d * 1.1, 0), Vector2(d * 1.1, -ARM + .8), .06, .06)
	Props.cut(sign_, Kit.poly([[-1.9, -.95], [1.8, -1.0], [1.95, .95], [-1.8, 1.0]]), "tomato", Vector3(0, -ARM, 0), .5, {inset = .07})
	Kit.paper(sign_, Kit.poly([[-1.55, -.7], [1.5, -.74], [1.6, .7], [-1.5, .74]]), "8f1030", Vector3(0, -ARM, .28))
	Letters.write(sign_, "Bar", "western", 2.7, 1.16, "ffe9a8", Vector3(0, -ARM, .29), {drop = "4a0a1c", by = .02, bend = {flare = .15}})
	sign_.visible = false
	for i in S.size():
		var s: Dictionary = S[i]
		if s.item: s.item = null
		s.merge({score = LIVES, card = "Sober", lives = LIVES, drunk = 0, kos = 0, dbl = true, held = -9, last = -1}, true)
		s.g.mood = "idle"
		s.g.rotation.z = 0
		put(s, across(i, 3.1, 12.4), 0)
		s.face = 1.0 if i < S.size() / 2.0 else -1.0
	await _before()
	await countdown("Knock them off the roof")
	live = true

## Anything to say before the count.
func _before() -> void: pass

func _skin(p: Dictionary) -> void:
	if p.kind != "roof":
		super(p)
		return
	var n: Node3D = p.node
	var w: float = p.w
	Props.cut(n, Kit.poly([[-w - .3, -.9], [w + .3, -.86], [w + .05, .02], [-w - .05, 0]]), "orange", Vector3.ZERO, 1.9, {inset = .06})
	for i in 18: Kit.paper(n, Kit.poly([[-.2, -.8], [.16, -.8], [.2, -.2], [-.16, -.2]]), "ffb81c", Vector3((i - 8.5) * .82, 0, .97))
	Kit.bake(n)

# ---------- things to throw ----------
func _thing(par: Node, brand: int) -> Node3D:
	var n := Kit.grp(par)
	if brand >= 0: Props.bottle(n, Vector3(0, -.6, 0), brand, BOTTLE)
	else:
		for d in [-1, 1]: Kit.stick(n, Vector2(d * .5, -.75), Vector2(d * .28, .3), .07, .07, "8a3a1a")
		Kit.stick(n, Vector2(-.4, -.35), Vector2(.4, -.35), .05, .05, "8a3a1a")
		Props.cut(n, Kit.poly([[-.6, .22], [.62, .2], [.56, .58], [-.54, .6]]), "cherry", Vector3.ZERO, .6, {inset = .04})
	Kit.bake(n)
	return n

func _floor_under(x: float, y: float) -> float:
	var t := -99.0
	for p in plats: if p.sway == 0 and absf(x - p.x) < p.w and p.y <= y: t = maxf(t, p.y)
	return t

func _hold(s: Dictionary, brand: int) -> void:
	if s.item: s.item.queue_free()
	s.item = _thing(W, brand) if brand > -9 else null
	s.held = brand

func _move(s: Dictionary, i: Dictionary) -> void:
	i = i.duplicate()
	if s.on: s.dbl = true
	elif i.get("jump", false) and s.dbl and s.coy <= 0 and s.stun <= 0:
		# one more jump in the air, to get back to the roof
		s.dbl = false
		s.vy = JUMP * .95
		s.jmp = true
		i.jump = false
		s.g.pop(7)
		dust(s.x, s.y, 4)
		if s.p.human: G.sfx("hop")
	if i.get("shove", false) and s.held > -9 and s.stun <= 0:
		i.shove = false
		ask("toss%d" % s.p.slot, "toss", [s.p.slot, s.x, s.y, s.face])
	# drink makes your feet wander
	if s.on and live and s.drunk > 2: s.x += sin(now * 2.1 + s.p.slot * 2) * (s.drunk - 2) * .13 * STEP
	super(s, i)
	if not live or s.done: return
	if s.held <= -9 and s.stun <= 0:
		for id in items:
			var q: Dictionary = items[id]
			if absf(q.x - s.x) < .9 and absf(q.y - s.y - .5) < 1.1:
				ask("grab%d" % s.p.slot, "grab", [s.p.slot, id])
				break
	if s.y < -5.2 or absf(s.x) > 14.5: ask("fell%d" % s.p.slot, "fell", [s.p.slot])

func _swing_now() -> Array:
	if swing.is_empty(): return []
	var t: float = N.clock() - swing.at
	var a: float = 1.3 * swing.dir
	if t < 0: return [a + sin(t * 38) * .03, 0.0, false]
	if t * RATE < PI: return [a * cos(t * RATE), -a * sin(t * RATE) * RATE, true]
	return []

func tick() -> void:
	for id in items:
		var q: Dictionary = items[id]
		if q.y > q.top + .6: q.y = maxf(q.top + .6, q.y - 9 * STEP)
		q.n.position = Vector3(q.x, q.y + (sin(now * 4 + q.x) * .06 if q.y <= q.top + .6 else 0.0), .9)
	var w := _swing_now()
	sign_.visible = not w.is_empty()
	if w:
		sign_.rotation.z = w[0]
		if w[2] and live:
			var c := Vector2(sin(w[0]) * ARM, HANG - cos(w[0]) * ARM)
			for s in S:
				if N.drives(s.p) and s.g.visible and s.out <= 0 and not s.done and s.safe <= 0 and absf(s.x - c.x) < 1.8 + HALF and s.y < c.y + .95 and s.y + TALL > c.y - .95: hurt({}, s, signf(w[1]) * 12, 7.5, .5, "sign")
	if not live: return
	clock += STEP
	for s in S:
		if s.out > 0 and N.drives(s.p) and not s.done:
			s.out -= STEP
			if s.out <= 0:
				put(s, across(s.p.slot, 2.0, 9.0), 7.6)
				s.safe = tu("safe")
				s.dbl = true
	var left := maxf(0, TIME - clock)
	Dress.say(top, "Everyone is hammered!" if left < 10 else "")
	drain(left, TIME)
	if not N.boss: return
	drop_t -= STEP
	if drop_t <= 0:
		drop_t = randf_range(.76, 1.24) * tu("drops")
		if items.size() < S.size(): N.tell("item", [next_id, randf_range(-6.4, 6.4), -1 if randf() < .35 else randi() % Props.BRANDS.size()])
	swing_t -= STEP
	if swing_t <= 0:
		swing_t = randf_range(.84, 1.16) * tu("sign")
		N.tell("swing", [N.clock() + 1.5, [-1, 1].pick_random()])
	if clock >= TIME: N.tell("end")

func allow(n: String, a: Array) -> bool:
	if not live: return false
	match n:
		"grab": return items.has(a[1]) and S[a[0]].held <= -9 and not S[a[0]].done
		"toss": return S[a[0]].held > -9
		"fell":
			var s: Dictionary = S[a[0]]
			if s.done or s.home > N.clock(): return false
			s.home = N.clock() + 1.5
			N.tell("fell", a)
			if S.filter(func(q): return not q.done).size() < 2: N.tell("end")
			return false
	return super(n, a)

func on_ev(n: String, a: Array) -> void:
	if n == "hurt":
		# the drunker you are, the further you go
		var s: Dictionary = S[a[0]]
		var k: float = (.5 + .13 * tu("drunk") * maxi(s.drunk, 7 if clock > TIME - tu("wild") else 0)) * (1.25 if a[5] == "trap" else 1.0)
		if a[5] != "stomp":
			a = a.duplicate()
			a[1] *= k
			a[2] *= .7 + .1 * s.drunk
			a[3] += .04 * s.drunk
		s.drunk = mini(9, s.drunk + (2 if a[5] in ["trap", "sign"] else 1))
		s.card = _state(s)
		if a[4] >= 0: s.last = a[4]
		super(n, a)
		return
	super(n, a)
	match n:
		"item":
			next_id = a[0] + 1
			var t := _floor_under(a[1], 9)
			items[a[0]] = {x = a[1], y = 10.5, top = t, brand = a[2], n = _thing(W, a[2])}
		"grab":
			if not items.has(a[1]): return
			var q: Dictionary = items[a[1]]
			_hold(S[a[0]], q.brand)
			q.n.queue_free()
			items.erase(a[1])
			if S[a[0]].p.human: G.sfx("pick")
		"toss":
			var s: Dictionary = S[a[0]]
			var brand: int = s.held
			_hold(s, -9)
			s.punch = .2
			s.cd = .4
			var q := throw("bottle" if brand >= 0 else "ice", a[1] + a[3] * .7, a[2] + 1.0, a[3] * 17 * tu("toss"), 3.0, s, maxi(0, brand))
			q.skip = s.p.slot
			if brand < 0:
				q.node.queue_free()
				q.node = _thing(W, -1)
			G.sfx("whoosh", 1.1)
		"swing":
			swing = {at = a[0], dir = a[1]}
			G.sfx("tick", .6)
			pop("Look out!", a[1] * 7.5, 5.4, Color("ffc53d"))
		"fell":
			var s: Dictionary = S[a[0]]
			s.lives -= 1
			s.score = s.lives
			_hold(s, -9)
			s.g.visible = false
			var x := clampf(s.x, -11, 11)
			if s.last >= 0 and s.last != s.p.slot:
				var by: Dictionary = S[s.last]
				by.kos += 1
				pop("%s!" % by.p.name, x, -2.6, G.colour(by.p))
			else: pop("Whoops", x, -2.6)
			dust(x, -3.2, 10, "fff0d0", 5.0)
			G.sfx("lose", .7)
			s.last = -1
			s.drunk = 0
			s.card = "Sober"
			if s.lives <= 0:
				s.done = true
				s.card = "Thrown out"
				outs.append(s)
			else: s.out = tu("back")
		"end":
			if not live: return
			live = false
			_end()

func _state(s: Dictionary) -> String: return "Sober" if s.drunk == 0 else "Tipsy" if s.drunk < 3 else "Drunk" if s.drunk < 6 else "Hammered"

func _end() -> void:
	phase = "wait"
	Dress.say(top, "Break it up!")
	G.sfx("go", .7)
	await wait(1.3)
	var o := S.filter(func(s): return not s.done)
	o.sort_custom(func(a, b): return a.lives > b.lives if a.lives != b.lives else a.kos > b.kos if a.kos != b.kos else a.drunk < b.drunk)
	for s in o:
		if s.g.visible: continue
		s.out = 0.0
		put(s, 0, 0)
	var l := outs.duplicate()
	l.reverse()
	finish(o + l)

func _pose(s: Dictionary) -> void:
	super(s)
	s.g.rotation.z = sin(now * 3.2 + s.p.slot) * .035 * s.drunk
	if s.item:
		s.item.visible = s.g.visible
		s.item.position = Vector3(s.x + s.face * .95, s.y + .95, s.g.position.z + .3)
		s.item.scale = Vector3.ONE * .8

# ---------- bots ----------
func think(s: Dictionary) -> Dictionary:
	var o := {x = 0.0, jump = false, held = true, shove = false, down = false}
	if s.stun > 0: return o
	if s.on.is_empty() and (absf(s.x) > 7.0 or s.y < -.2):
		# get back to the roof
		o.x = -signf(s.x)
		if s.y < -.2 and absf(s.x) < 7.9: o.x = signf(s.x)
		o.jump = s.vy < -2 and s.y < 1.2 and randf() < .1 + .2 * skill()
		return o
	s.lag -= STEP
	if s.lag <= 0:
		s.lag = randf_range(.12, .4) * (1.5 - skill() * .7)
		var best := 99.0
		s.T = {}
		for q in S:
			if q == s or q.done or not q.g.visible or q.out > 0: continue
			var d: float = absf(q.x - s.x) + absf(q.y - s.y) * 1.6 + (3.0 if q.safe > 0 else 0.0) - q.drunk * .35
			if d < best:
				best = d
				s.T = {foe = q}
		if s.held <= -9: for id in items:
			var q: Dictionary = items[id]
			var d: float = absf(q.x - s.x) + absf(q.top - s.y) * 1.6 + 1.0
			if d < best and q.y < q.top + 2:
				best = d
				s.T = {x = q.x, y = q.top}
		s.whim = randf()
	var w := _swing_now()
	if w and absf(s.x) < 4.4 and s.whim < .45 + .5 * skill():
		o.x = 1.0 if s.x >= 0 else -1.0
		return o
	if not s.T: return o
	var foe: Dictionary = s.T.get("foe", {})
	var tx: float = foe.x if foe else s.T.x
	var ty: float = foe.y if foe else s.T.y
	tx = clampf(tx, -6.7, 6.7)
	if s.on and absf(ty - s.y) > 1.4:
		if ty < s.y: 
			o.down = not s.on.solid
			o.x = signf(tx - s.x) if absf(tx - s.x) > .4 else 0.0
			return o
		var p := {}
		for q in plats: if q.y > s.y + 1 and (p.is_empty() or absf(q.x - tx) + absf(q.y - ty) < absf(p.x - tx) + absf(p.y - ty)): p = q
		if p: return seek(s, p)
	var gap: float = tx - s.x
	if foe:
		if absf(gap) > .95: o.x = signf(gap)
		elif signf(gap) != s.face: o.x = signf(gap)
		if s.held > -9: o.shove = absf(ty - s.y) < 1.0 and absf(gap) < 7 and signf(gap) == s.face and randf() < .02 + .03 * skill()
		else: o.shove = shove_near(s, .025 + .06 * skill())
		if s.on and randf() < .006: o.jump = true
	elif absf(gap) > .2: o.x = signf(gap)
	return o

## Level only while both are still in it. The rest went out one at a time.
func tied(a: Dictionary, b: Dictionary) -> bool: return a.lives == b.lives and a.lives > 0

func _outside() -> void: Places.sundown(W)
