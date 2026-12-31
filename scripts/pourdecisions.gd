extends Parlor
## Pour Decisions. One glass, and everybody pours into it at the same time. What you pour is yours if you let go before it
## spills. If it spills while you are still pouring you get nothing. Whoever lets go last gets a bonus. It holds a little more
## than it looks, but nobody knows how much, and every glass is a different shape.
const BONUS := 3
const WORTH := 20.0       ## points in a full glass
const LATE := .9          ## start pouring within this long, or sit this one out
const LOW := 1.55         ## the inside of the glass, bottom and top
const HIGH := 4.3
const BANDS := 44
const SEATS := [Vector2(-7.0, -.9), Vector2(-4.5, -1.3), Vector2(4.5, -1.3), Vector2(7.0, -.9)]
const KIND := [4, 0, 7, 3]     ## which bottle each of them has
var num := 0
var limit := 1.04
var t_go := INF           ## when everybody may pour
var from := {}            ## seat to when they started
var off := {}             ## seat to when they let go
var spilt := -1.0         ## when it went over
var over_ := false        ## this glass is finished
var stage_ := 0           ## which glass is out
var glasses := []         ## {n, bands, top, hump, sheets, map}
var pool_: Node3D
var flood := 0.0
var show_ := 0.0
var jug := []
var tilt := [0.0, 0.0, 0.0, 0.0]
var jet := []
var plan := {}
var won_ := {}            ## seat to what they got from this glass

func _ready() -> void:
	close_up(18.6, 11.0, Vector3(0, 2.7, .8))
	_begin()

## How wide the inside is, half of it, at h from 0 at the bottom to 1 at the rim.
static func wide_(k: int, h: float) -> float:
	match k:
		1: return .32 + 1.2 * h
		2: return .98 + .3 * cos(h * TAU * .92 + .25)
		3: return .42 + 1.02 * sin(PI * (.1 + h * .72))
	return 1.12

func _play() -> void:
	await deal()
	level()
	low = false
	Rooms.backbar(W)
	for i in S.size():
		put(S[i], SEATS[i].x, SEATS[i].y)
		S[i].merge({score = 0, card = "", still = true, big = 1.55, dx = -signf(SEATS[i].x) * .8, dz = .5, sip_ = 0.0, hot = false, quick_ = 0.0, last_ = 0}, true)
		S[i].g.mood = "idle"
	glasses = []
	for k in 4: glasses.append(_make(k))
	pool_ = Kit.grp(W, 0, 1.416, 1.7)
	Places.lay(pool_, Kit.bez(-1, 0, [[-1.05, .5, -.4, .52, 0, .46], [.5, .54, 1.06, .44, 1, 0], [1.05, -.42, .4, -.5, 0, -.45], [-.5, -.52, -1.06, -.45, -1, 0]]), "ffb347", 0, 0, 0)
	pool_.visible = false
	jug = []
	jet = []
	for i in S.size():
		var n := Kit.grp(W)
		Props.bottle(n, Vector3.ZERO, KIND[i], .62)
		Kit.bake(n)
		jug.append(n)
		var j := Kit.grp(W)
		Kit.paper(j, Sets.slab(-.075, -1, .075, 0), "ffb347")
		j.visible = false
		jet.append(j)
	_glass(0)
	await countdown("Everybody pours")
	live = true
	var rounds := 2 if practice else int(tu("glasses"))
	for k in rounds:
		stands(k + 1, rounds, "Glass")
		await _one(k)
	live = false
	rank()

## One of the four glasses, with its drink in thin bands so it fits whatever shape it is.
func _make(k: int) -> Dictionary:
	var n := Kit.grp(W, 0, 0, 1.6)
	Places.lay(n, Kit.ell(1.75, .8, 44), "2a1024", 0, 1.396, .06)
	Places.lay(n, Kit.ell(1.67, .73, 44), "e8b878", 0, 1.402, .06)
	Places.lay(n, Kit.ell(1.46, .61, 44), "d99c58", 0, 1.408, .06)
	var tall := HIGH - LOW
	var skin := func(e: float, h0: float, h1: float, lift: float) -> PackedVector2Array:
		var l := []
		for i in 21:
			var h := lerpf(h0, h1, i / 20.0)
			l.append([wide_(k, h) + e, LOW + h * tall + (lift if i == 20 else 0.0)])
		for i in range(20, -1, -1):
			var h := lerpf(h0, h1, i / 20.0)
			l.append([-wide_(k, h) - e, LOW + h * tall + (lift if i == 20 else 0.0)])
		l.append([-wide_(k, 0) - e, LOW - .1 - e * .5])
		l.append([wide_(k, 0) + e, LOW - .1 - e * .5])
		return Kit.poly(l)
	var b := Kit.grp(n)
	# a little foot for the ones that need it
	Kit.paper(b, skin.call(.21, 0, 1, .1), Kit.INK, Vector3(0, 0, -.4))
	Kit.paper(b, skin.call(.14, 0, 1, .06), "e9f8f4", Vector3(0, 0, -.39))
	var l := []
	for i in 21: l.append([wide_(k, i / 20.0), LOW + i / 20.0 * tall + (.12 if i == 20 else 0.0)])
	for i in range(20, -1, -1): l.append([-wide_(k, i / 20.0), LOW + i / 20.0 * tall + (.12 if i == 20 else 0.0)])
	Kit.paper(b, Kit.poly(l), "9fd6da", Vector3(0, 0, -.38))
	Kit.bake(b)
	var bands := []
	var map := [0.0]
	for i in BANDS:
		var a := i / float(BANDS)
		var c := (i + 1) / float(BANDS)
		bands.append(Kit.paper(n, Kit.poly([[-wide_(k, a), LOW + a * tall], [wide_(k, a), LOW + a * tall], [wide_(k, c), LOW + c * tall + .004], [-wide_(k, c), LOW + c * tall + .004]]), "ff8a1f", Vector3(0, 0, -.36)))
		map.append(map[-1] + wide_(k, (a + c) / 2))
	for i in map.size(): map[i] /= map[-1] if i < BANDS else 1.0
	var full: float = map[-1]
	if full != 1.0: for i in map.size(): map[i] = map[i] / full
	# the pale top is a piece of its own, one unit wide
	var top_ := Kit.grp(n, 0, LOW, -.34)
	Kit.paper(top_, Sets.slab(-1, -.13, 1, .012), "ffd27a")
	var hump := Kit.grp(n, 0, HIGH, -.34)
	Kit.paper(hump, Kit.bez(-wide_(k, 1), 0, [[-wide_(k, 1) * .7, 1, wide_(k, 1) * .7, 1, wide_(k, 1), 0]]), "ffd27a")
	var f := Kit.grp(n)
	for q in [[.74, .1], [.56, .045]]:
		var s := []
		for i in 11: s.append([-wide_(k, .25 + i * .055) * q[0] - q[1], LOW + (.25 + i * .055) * tall])
		for i in range(10, -1, -1): s.append([-wide_(k, .25 + i * .055) * q[0] + q[1], LOW + (.25 + i * .055) * tall])
		Kit.paper(f, Kit.poly(s), "ffffff", Vector3(0, 0, -.2), {a = .55})
	Kit.bake(f)
	var sheets := []
	for d in [-1, 1]:
		var s := Kit.grp(n, d * (wide_(k, 1) + .12), HIGH + .06, -.05)
		Kit.paper(s, Kit.bez(-.13, 0, [[.13, 0], [.16, -.5, .06, -.7, .13, -1], [-.13, -1], [-.06, -.6, -.16, -.4, -.13, 0]]), "ffb347")
		s.visible = false
		sheets.append(s)
	n.visible = false
	return {n = n, bands = bands, map = map, top = top_, hump = hump, sheets = sheets, k = k}

func _glass(i: int) -> void:
	stage_ = i
	show_ = 0.0
	flood = 0.0
	for k in glasses.size(): glasses[k].n.visible = k == i
	glasses[i].n.scale = Vector3(1, .2, 1)
	glasses[i].n.create_tween().tween_property(glasses[i].n, "scale", Vector3.ONE, .3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	G.sfx("glass")

# ---------- how much is in it ----------
## What one of them has poured by now. It comes faster the longer you hold.
func poured(i: int, c: float) -> float:
	if not from.has(i): return 0.0
	var t: float = maxf(0, minf(minf(c, off.get(i, INF)), spilt if spilt > 0 else INF) - from[i])
	return tu("flow") * (t + .3 * t * t)
func level_(c: float) -> float:
	var v := 0.0
	for i in S.size(): v += poured(i, c)
	return v
func on_tap(i: int) -> bool: return from.has(i) and not off.has(i)

func _one(k: int) -> void:
	num += 1
	var a: Array = await N.agree("glass", [randf_range(1.0, 1.09), (k + randi() % 2 * 2) % 4 if k else randi() % 4])
	limit = a[0]
	from = {}
	off = {}
	won_ = {}
	plan = {}
	spilt = -1.0
	over_ = false
	t_go = INF
	_glass(a[1])
	for s in S: s.g.mood = "idle"
	Dress.say(top, "Get ready")
	await wait(.8)
	t_go = await N.meet("pour") + .25
	Dress.say(top, "Pour!" if k else "Hold to pour!")
	for s in bots(): plan[s.p.slot] = {at = t_go + randf_range(.05, .4), to = randf_range(.62, 1.0) + randf_range(-.06, .03) * skill01(2, 0)}
	while not over_:
		await get_tree().process_frame
		_watch()
	await _pay()

## Look after everybody this computer plays for, and, on the host's, the glass.
func _watch() -> void:
	var c := N.clock()
	if c < t_go or spilt > 0: return
	for i in plan:
		var q: Dictionary = plan[i]
		if not from.has(i):
			if c > q.at: ask("in%d_%d" % [num, i], "in", [num, i, c])
		elif not off.has(i):
			var left := range(S.size()).filter(on_tap).size()
			# alone with it: a bot takes a little more, and a good one knows when to stop
			if left == 1 and not q.has("solo"):
				q.solo = true
				q.to = maxf(level_(c) + randf_range(.01, .05), minf(q.to, skill01(1.05, .97)))
			if level_(c) >= q.to: ask("off%d_%d" % [num, i], "off", [num, i, c])
	if not G.auto: for s in locals():
		var i: int = s.p.slot
		if not from.has(i):
			if holding_(s) and c < t_go + LATE: ask("in%d_%d" % [num, i], "in", [num, i, c])
		elif not off.has(i) and not holding_(s): ask("off%d_%d" % [num, i], "off", [num, i, c])
	if not (N.boss or practice): return
	# somebody may have let go in time, with the news still on its way
	var b := c - (.16 if N.wired else 0.0)
	if level_(b) >= limit: ask("over%d" % num, "over", [num, snappedf(b, .001)])
	elif c > t_go + LATE + .2 and not range(S.size()).any(on_tap): ask("full%d" % num, "full", [num])

func allow(n: String, a: Array) -> bool:
	match n:
		"in": return a[0] == num and not over_ and not from.has(int(a[1]))
		"off": return a[0] == num and not over_ and on_tap(a[1])
		"over", "full": return a[0] == num and not over_
	return super(n, a)

func on_ev(n: String, a: Array) -> void:
	super(n, a)
	if n not in ["in", "off", "over", "full"] or a[0] != num: return
	match n:
		"in":
			from[int(a[1])] = a[2]
			S[a[1]].g.pop(5)
			G.sfx("fizz", .85 + int(a[1]) * .08)
		"off":
			var i := int(a[1])
			off[i] = a[2]
			S[i].g.pop(7)
			G.sfx("pick", .9 + off.size() * .1)
			if not range(S.size()).any(on_tap) and from.size() > 1: S[i].last_ += 1
		"over":
			spilt = a[1]
			over_ = true
		"full": over_ = true

func _pay() -> void:
	var wet: Array = range(S.size()).filter(func(i): return from.has(i) and spilt > 0 and off.get(i, INF) > spilt)
	var safe: Array = range(S.size()).filter(func(i): return from.has(i) and i not in wet)
	for i in safe: won_[i] = maxi(1, roundi(poured(i, INF) * WORTH))
	for i in wet: won_[i] = 0
	var last := -1
	for i in safe: if last < 0 or off[i] > off[last]: last = i
	if spilt > 0:
		flood = .001
		show_ = 1.02
		Dress.say(top, "%s spilled it!" % (name_(S[wet[0]]) if wet.size() == 1 else "Everybody" if wet.size() == S.size() else "%d of you" % wet.size()))
		G.sfx("splash")
		kick(.28)
		var w := wide_(stage_, 1)
		for d in [-1, 1]: Fx.burst(W, Vector3(d * w, HIGH + .1, 1.9), ["ffd27a", "ff8a1f", "ffb347"], 14, 4.5, .15, 1.45)
		for i in wet:
			S[i].g.mood = "sad"
			S[i].g.pop(-10)
			pop("Nothing!", S[i].x, S[i].z, Color("ff8d74"), 1.0)
			if S[i] in locals(): G.buzz(S[i].p)
		await wait(.5)
	elif last >= 0:
		Dress.say(top, "%s let go last" % name_(S[last]))
		won_[last] += BONUS
	for i in safe:
		S[i].score += won_[i]
		S[i].g.mood = "happy" if i == last or spilt > 0 else "idle"
		if i == last or spilt > 0: S[i].g.pop(9)
		pop("+%d" % won_[i], S[i].x, S[i].z, G.loud(S[i].p), 1.0)
	if safe: G.sfx("coin", 1.0 + safe.size() * .06)
	if last >= 0 and spilt < 0: G.sfx("ding")
	await wait(1.5)
	t_go = INF

func _process(dt: float) -> void:
	super(dt)
	if glasses.is_empty() or jug.size() < S.size() or not is_instance_valid(pool_): return
	var c := N.clock()
	var q: Dictionary = glasses[stage_]
	show_ = lerpf(show_, minf(level_(c), 1.09) if spilt < 0 else 1.05, 1 - exp(-dt * 24))
	# how high that comes in a glass of this shape
	var v := minf(show_, 1.0)
	var i_ := 0
	while i_ < BANDS - 1 and q.map[i_ + 1] < v: i_ += 1
	var h: float = clampf((i_ + inverse_lerp(q.map[i_], q.map[i_ + 1], v)) / BANDS, 0, 1)
	for i in BANDS: q.bands[i].visible = i < h * BANDS - .3
	q.top.visible = show_ > .004
	q.top.position.y = LOW + h * (HIGH - LOW)
	q.top.scale.x = wide_(q.k, maxf(0, h - .02))
	var full := clampf((show_ - .96) / .1, 0, 1)
	q.hump.visible = show_ > .975
	q.hump.scale.y = maxf(.01, (full * .3 + sin(now * 9) * .02 * full) * (1.0 if flood <= 0 else maxf(.3, 1 - flood)))
	q.n.rotation.z = sin(now * 40) * .006 * full
	if flood > 0: flood = minf(1.6, flood + dt * 1.9)
	for n in q.sheets:
		n.visible = flood > 0
		n.scale.y = maxf(.01, minf(1, flood * 1.8) * (HIGH - 1.4))
	pool_.visible = flood > .45
	pool_.scale = Vector3.ONE * lerpf(1.0, 2.5, smoothstep(.45, 1.5, flood))
	var w := wide_(q.k, 1)
	for i in jug.size():
		var on_: bool = on_tap(i) and spilt < 0
		tilt[i] = move_toward(tilt[i], 1.0 if on_ else 0.0, dt * (8 if on_ else 5))
		var d := -1.0 if i < 2 else 1.0
		var outer := i in [0, 3]
		var a: float = smoothstep(0, 1, tilt[i])
		var hi: float = Props.BRANDS[KIND[i]].high * .62
		var ang := deg_to_rad(116) * a * d
		# the inner two pour from just over the rim, the outer two from above them
		var mouth := Vector2(d * w * (.72 if outer else .3), HIGH + (1.75 if outer else .62))
		var rest := Vector2(d * (4.55 if outer else 2.75), 1.38)
		var p := rest.lerp(mouth - Vector2(-sin(ang), cos(ang)) * hi, a)
		jug[i].position = Vector3(p.x, p.y, 1.95 + (.0 if outer else .35))
		jug[i].rotation.z = ang
		var run_: bool = on_ and a > .9
		jet[i].visible = run_
		if run_:
			jet[i].position = Vector3(mouth.x - d * .03, mouth.y, 1.5)
			jet[i].scale = Vector3(.7 + minf(1.5, (c - from[i]) * .4), maxf(.05, mouth.y - LOW - h * (HIGH - LOW)), 1)

func draw_on() -> void:
	if t_go == INF: return
	var c := N.clock()
	for s in S:
		var i: int = s.p.slot
		if not from.has(i):
			if c > t_go + LATE + .1: tag(s, "Missed it", Color("ff8d74"), 2.25)
			continue
		var n := maxi(1, roundi(poured(i, c) * WORTH))
		if spilt > 0 and off.get(i, INF) > spilt: tag(s, "0", Color("ff8d74"), 2.25)
		else: tag(s, "+%d" % n, Color("ffd84a") if off.has(i) else UI.CREAM, 2.25)
	board = {}
	if G.auto or over_: return
	for s in locals():
		if not from.has(s.p.slot) and c < t_go + LATE: notice("Hold to pour", "Let go to keep it", ["Space", "A", ""], true)
