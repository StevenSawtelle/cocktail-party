extends Plat
## On the Rocks. The floor is ice cubes, and every cube you touch melts. Four floors, then the drink.
var ROWS: int:
	get: return int(tu("rows"))
const PITCH := 1.5
const RISE := 2.6
var ROUNDS: int:
	get: return int(tu("rounds"))
var MELT: float:
	get: return tu("melt")
var clock := 0.0
var fell := []
var sea: Node3D
var melt_t := 9.0
var over_ := false

func _ready() -> void:
	edge = 40.0          # no walls: you can be pushed off either end
	scene(31, 18.2)      # tall enough for the top floor and a jump, clear of the sign
	for s in S: s.merge({total = 0.0}, true)
	_begin()

func _play() -> void:
	for s in S: s.merge({score = 0, card = "", total = 0.0}, true)
	for k in ROUNDS:
		stands(k + 1, ROUNDS)
		await deal()
		_build(k)
		if k:
			unsweep()
			phase = "count"
			Dress.say(top, "Last round" if k == ROUNDS - 1 else "Fresh ice")
			await wait(1.0)
			phase = "play"
			G.sfx("go")
		else: await countdown("Keep moving. It melts")
		await N.meet("ice")
		live = true
		while not over_: await get_tree().process_frame
		live = false
		await wait(1.5)
		await N.meet("rest")
		if k < ROUNDS - 1: await sweep()
	var o := S.duplicate()
	o.sort_custom(func(a, b): return a.score > b.score if a.score != b.score else a.total > b.total if a.total != b.total else a.p.slot < b.p.slot)
	finish(o)

func _build(k: int) -> void:
	level()
	for q in S: q.wet = false
	fell.clear()
	over_ = false
	clock = 0
	melt_t = tu("calm")
	Places.icebox(W)
	for r in ROWS:
		var y := r * RISE
		var n := 14 if (r + k) % 2 else 15
		for i in n:
			# later rounds start with holes in the lower floors
			if k and r < ROWS - 1 and randf() < tu("holes"): continue
			ledge((i - (n - 1) / 2.0) * PITCH, y, PITCH / 2 - .04, "cube", {h = .9})
	sea = wave("ff8a1f")
	var seats := range(S.size())
	seats.shuffle()
	for i in S.size():
		S[i].g.mood = "idle"
		S[i].card = "Still dry"
		put(S[i], across(seats[i], 5.0, 17.5), (ROWS - 1) * RISE)
	eye = Vector2(0, 4.5)

func _skin(p: Dictionary) -> void:
	if p.kind != "cube":
		super(p)
		return
	var n: Node3D = p.node
	var w: float = p.w
	Props.cut(n, Kit.poly([[-w + .02, -.98], [w - .03, -.95], [w, .01], [-w, 0]]), "ice", Vector3.ZERO, 1.2, {inset = .06})
	Kit.paper(n, Kit.poly([[-w + .14, -.14], [w * .3, -.14], [-w + .16, -.58]]), "ffffff", Vector3(0, 0, .63))
	Kit.bake(n)

func _start(p: Dictionary) -> void:
	if p.t > 0 or p.gone > 0: return
	p.t = MELT
	if N.wired: N.req("ledge", [p.i])

func tick() -> void:
	sea.position = Vector3(sin(now * 1.1) * 1.2, -2.7, 1.6)
	eye = Vector2(0, 4.5)
	for p in plats:
		if p.t > 0: p.node.scale = Vector3.ONE * lerpf(.72, 1.0, p.t / MELT)
		if p.gone > 0 and p.gone < 50:
			p.gone = 1e6
			dust(p.x, p.y - .3, 3, "b8f1ff", 2.6)
		if p.node.position.y < -8: p.node.visible = false
	for s in S: if s.g.visible and s.y < -2.75 and not s.get("wet", false):
		s.wet = true
		dust(clampf(s.x, -11, 11), -2.55, 12, "ffd9a0", 5.0)
		dust(clampf(s.x, -11, 11), -2.55, 6, "fff0d0", 3.0)
		pop("Splash!", s.x, -3.1, Color("ff8d74"))
		G.sfx("splash")
	if not live: return
	clock += STEP
	for s in S:
		if s.done or not N.drives(s.p): continue
		if s.on: _start(s.on)
		if s.y < -4.2: ask("fell%d" % s.p.slot, "fell", [s.p.slot])
	Dress.say(top, "It is getting warm" if clock > 9 and clock < 11 else "%d left" % (S.size() - fell.size()))
	if not N.boss: return
	melt_t -= STEP
	if melt_t < 0:
		# the longer it goes on, the faster the ice goes by itself
		melt_t = maxf(.12, .9 - (clock - tu("calm")) * .035) / tu("rate")
		var l := plats.filter(func(p): return p.gone <= 0 and p.t < 0)
		if l: N.tell("ledge", [l.pick_random().i])

func allow(n: String, a: Array) -> bool:
	if n == "fell":
		if not live or S[a[0]].done: return false
		N.tell("fell", a)
		if S.filter(func(s): return not s.done).size() < 2: N.tell("end")
		return false
	return super(n, a)

func on_ev(n: String, a: Array) -> void:
	if n == "ledge" and plats[a[0]].t < 0 and plats[a[0]].gone <= 0:
		plats[a[0]].t = MELT
		return
	super(n, a)
	match n:
		"fell":
			var s: Dictionary = S[a[0]]
			if s.done: return
			s.done = true
			s.g.visible = false
			s.score += fell.size()
			s.total += clock
			fell.append(s)
			s.card = "Went in"
			if s.p.human: kick(.2); G.buzz(s.p)
		"end":
			if over_: return
			for s in S: if not s.done:
				s.score += S.size() - 1
				s.total += clock + 5
				s.g.mood = "happy"
				Dress.say(top, "%s stays on ice" % s.p.name)
				pop("+%d" % (S.size() - 1), s.x, s.y, G.loud(s.p))
			G.sfx("ding")
			live = false
			over_ = true

func finish(o: Array) -> void:
	for s in S:
		s.done = false
		s.g.visible = true
	level()
	for q in S: q.wet = false
	Places.icebox(W)
	sea = wave("ff8a1f")
	ledge(0, 0, 9, "bar", {h = 5.0})
	for i in S.size(): put(S[i], across(i, 3.4, 15.4), 0)
	super(o)

## Is there something to stand on around here?
func _cube(x: float, y: float) -> Dictionary:
	for p in plats: if p.gone <= 0 and p.t < 0 and absf(p.y - y) < .3 and absf(p.x - x) < PITCH * .55: return p
	return {}

func think(s: Dictionary) -> Dictionary:
	var o := {x = 0.0, jump = false, held = true, shove = false, down = false}
	if s.on.is_empty():
		# steer for the nearest cube below
		var best := 99.0
		for p in plats:
			if p.gone > 0 or p.t > 0 or p.y > s.y + .1: continue
			var d: float = absf(p.x - s.x) + (s.y - p.y) * .5
			if d < best:
				best = d
				o.x = signf(p.x - s.x) if absf(p.x - s.x) > .3 else 0.0
		return o
	var c: Dictionary = s.on
	var d: float = s.get("way", 1.0)
	s.lag -= STEP
	if s.lag <= 0:
		s.lag = randf_range(.25, .6) * (1.4 - .6 * skill())
		var n := [0, 0]
		for k in 5: for q in 2: if _cube(c.x + (q * 2 - 1) * (k + 1) * PITCH, c.y): n[q] += 1
		if n[0] != n[1] and randf() < .55 + .4 * skill(): d = 1.0 if n[1] > n[0] else -1.0
		if absf(s.x) > 9.6: d = -signf(s.x)
		s.way = d
	o.x = d
	var room: float = (c.x + d * c.w - s.x) * d
	if room < .3 and _cube(c.x + d * PITCH, c.y).is_empty() and randf() < .3 + .6 * skill(): o.jump = true
	# with nothing left up here, waiting a moment uses the cube to the full
	if skill() > .6 and c.t > .22 and room > .5 and _cube(c.x + d * PITCH, c.y): o.x = d * .0 if randf() < .4 else d
	o.shove = shove_near(s, .02 + .04 * skill())
	return o
