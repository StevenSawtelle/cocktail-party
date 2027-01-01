extends Parlor
## Pour Decisions. One glass, and everybody pours into it at the same time. What you pour is yours if you let go before it
## spills. If it spills while you are still pouring you get nothing. Whoever lets go last gets a bonus. It holds a little more
## than it looks, but nobody knows how much, and every glass is a different shape.
const BONUS := 3
const WORTH := 20.0       ## points in a full glass
const LATE := .9          ## start pouring within this long, or sit this one out
const LOW := 1.7         ## the inside of the glass, bottom and top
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
var drop_ := []           ## where each stream lands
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
	pool_ = Kit.grp(W, 0, 1.49, 1.6)
	Places.lay(pool_, Kit.ell(1, 1, 56), "ffb347", 0, 0, 0)
	pool_.visible = false
	jug = []
	jet = []
	drop_ = []
	for i in S.size():
		var n := Kit.grp(W)
		Props.bottle(n, Vector3.ZERO, KIND[i], .62)
		Kit.bake(n)
		jug.append(n)
		var j := Kit.grp(W)
		Kit.paper(j, Sets.slab(-.075, -1, .075, 0), "ff9a2e")
		j.visible = false
		jet.append(j)
		var e := Kit.grp(W)
		Places.lay(e, Kit.ell(.2, .17, 20), "fff6dc", 0, 0, 0)
		Places.lay(e, Kit.ell(.12, .1, 18), "ffc45e", 0, .004, 0)
		e.visible = false
		drop_.append(e)
	_glass(0)
	await countdown("Everybody pours")
	live = true
	var rounds := 2 if practice else int(tu("glasses"))
	for k in rounds:
		stands(k + 1, rounds, "Glass")
		await _one(k)
	live = false
	rank()

## One of the four glasses, and it is round: you look past the near side, at the drink and the far wall behind it. The far
## wall is turned inside out, in three skins, so the pale edge and the ink follow the shape however it bulges.
## The drink is a stack of thin rings, so it fits whatever shape it is.
func _make(k: int) -> Dictionary:
	var n := Kit.grp(W, 0, 0, 1.6)
	var tall := HIGH - LOW
	var b := Kit.grp(n)
	# a cork coaster
	Kit.add(b, Kit.lathe([[0, 1.38], [1.66, 1.38], [1.7, 1.42], [1.66, 1.47], [0, 1.47]], 60), Kit.flat("e8b878"), Vector3.ZERO, 1.0, {line = .003})
	for q in [[1.5, 1.474, "f4cd92"], [1.42, 1.477, "e0a566"]]: Kit.add(b, Kit.lathe([[q[0], q[1]], [0, q[1]]], 56), Kit.flat(q[2]), Vector3.ZERO, 1.0, {line = 0.0})
	# the foot: thick glass, and a wider one under the cone
	var r0 := wide_(k, 0)
	var foot := [[0, 1.48], [r0 + .1, 1.48], [r0 + .15, 1.53], [r0 + .13, LOW], [0, LOW]] if k != 1 else [[0, 1.48], [.95, 1.48], [.97, 1.54], [.5, 1.6], [r0 + .12, LOW], [0, LOW]]
	Kit.add(b, Kit.lathe(foot, 52), Kit.paint("d8f2ee", "a9dcdc"), Vector3.ZERO, 1.0, {line = 0.0})
	# its line: a disc of ink under it, and an inside-out skin round the back
	Kit.add(b, Kit.lathe([[foot[2][0] + .06, 1.479], [0, 1.479]], 56), Kit.flat(Kit.INK), Vector3.ZERO, 1.0, {line = 0.0})
	var back := foot.slice(1, -1).map(func(q): return [q[0] + .055, q[1] + .01])
	back.reverse()
	Kit.add(b, Kit.lathe(back, 56), Kit.paint("12102a", "12102a"), Vector3.ZERO, 1.0, {line = 0.0})
	var skin := func(e: float, lift: float) -> Array:
		var l := [[wide_(k, 1) + e, HIGH + lift]]
		for i in range(20, -1, -1): l.append([wide_(k, i / 20.0) + e, LOW + i / 20.0 * tall])
		return l
	for q in [[.125, .05, "12102a", "12102a"], [.07, .03, "f2fbf8", "d8f2ee"], [0.0, 0.0, "a9dfe0", "8ecdd3"]]:
		Kit.add(b, Kit.lathe(skin.call(q[0], q[1]), 56), Kit.paint(q[2], q[3]), Vector3.ZERO, 1.0, {line = 0.0})
	Kit.bake(b)
	var bands := []
	var map := [0.0]
	for i in BANDS:
		var a := i / float(BANDS)
		var c := (i + 1) / float(BANDS)
		bands.append(Kit.add(n, Kit.lathe([[wide_(k, a) - .01, LOW + a * tall], [wide_(k, c) - .01, LOW + c * tall + .002]], 48), Kit.paint("ff8a1f", "ec6f12"), Vector3.ZERO, 1.0, {line = 0.0}))
		map.append(map[-1] + pow(wide_(k, (a + c) / 2), 2))
	var full: float = map[-1]
	for i in map.size(): map[i] /= full
	# the top of the drink, one unit wide: a pale oval you look down on, and a little wall under it
	var top_ := Kit.grp(n, 0, LOW, 0)
	Kit.add(top_, Kit.lathe([[1, -.07], [1, 0]], 48), Kit.paint("ff8a1f", "ec6f12"), Vector3.ZERO, 1.0, {line = 0.0})
	for q in [[1.0, 0.0, "fff0c0"], [.95, .003, "ffc45e"]]: Kit.add(top_, Kit.lathe([[q[0], q[1]], [0, q[1]]], 48), Kit.flat(q[2]), Vector3.ZERO, 1.0, {line = 0.0})
	# too full: it stands up over the rim
	var hump := Kit.grp(n, 0, HIGH, 0)
	var dome := []
	for i in 11: dome.append([cos(i * PI / 20), sin(i * PI / 20)])
	Kit.add(hump, Kit.lathe(dome, 48, true), Kit.paint("ffc45e", "ff9a2e"), Vector3.ZERO, Vector3(wide_(k, 1) + .02, 1, wide_(k, 1) + .02), {line = .003})
	var f := Kit.grp(n)
	Kit.add(f, Kit.ring(wide_(k, 1) + .035, .062), Kit.flat("ffffff"), Vector3(0, HIGH + .05, 0), 1.0, {line = .003})
	# the shine on the near side bends with the glass
	for q in [[-.98, .075, .16, .9], [-.74, .03, .3, .8], [1.06, .035, .2, .62]]:
		Kit.add(f, _strip(k, [[q[0], q[1]]], q[2], q[3], .05), Kit.flat("ffffff", .6), Vector3.ZERO, 1.0, {line = 0.0})
	Kit.bake(f)
	# what runs down the outside when it spills: tongues of different lengths, a bit further with every piece
	var runs := []
	for j in RUNS:
		var l := []
		for q in [[-1.42, .12, 9], [-1.0, .17, 14], [-.52, .13, 11], [-.1, .18, 14], [.36, .12, 8], [.78, .18, 14], [1.25, .14, 12]]:
			if j < q[2]: l.append([q[0], q[1] * (1.25 if j == 0 else .62 if j == q[2] - 1 and q[2] < RUNS else 1.0)])
		var m := Kit.add(n, _strip(k, l, .91 * (1 - (j + 1) / float(RUNS)), .91 * (1 - j / float(RUNS)), .08), Kit.flat("ffae3d"), Vector3.ZERO, 1.0, {line = 0.0})
		m.visible = false
		runs.append(m)
	# and over the foot, down to the coaster
	var over := foot.slice(1, -1).map(func(q): return [q[0] + .008, q[1]])
	var last := Kit.add(n, Kit.lathe(over, 52), Kit.paint("ffae3d", "ff8f26"), Vector3.ZERO, 1.0, {line = 0.0})
	last.visible = false
	n.visible = false
	return {foot = last, n = n, bands = bands, map = map, top = top_, hump = hump, runs = runs, k = k}

const RUNS := 14
## Strips that lie on the near side of a glass, from one height to another. Each is [which way round, half its width].
func _strip(k: int, l: Array, h0: float, h1: float, e: float) -> ArrayMesh:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var idx := PackedInt32Array()
	for q in l:
		var o := v.size()
		for i in 9:
			var h := lerpf(h0, h1, i / 8.0)
			for j in 4:
				var a: float = q[0] + q[1] * (j / 1.5 - 1)
				var d := Vector3(sin(a), 0, cos(a))
				v.append(d * (wide_(k, h) + e) + Vector3(0, LOW + h * (HIGH - LOW), 0))
				n.append(d)
		for i in 8: for j in 3:
			var p := o + i * 4 + j
			idx.append_array([p, p + 1, p + 4, p + 1, p + 5, p + 4])
	return Kit._mesh(v, n, idx)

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
	var tw_ := wide_(q.k, h) - .008
	q.top.scale = Vector3(tw_, 1, tw_)
	var full := clampf((show_ - .96) / .1, 0, 1)
	q.hump.visible = show_ > .975
	q.hump.scale.y = maxf(.01, (full * .3 + sin(now * 9) * .02 * full) * (1.0 if flood <= 0 else maxf(.3, 1 - flood)))
	q.n.rotation.z = sin(now * 40) * .006 * full
	if flood > 0: flood = minf(1.6, flood + dt * 1.9)
	for j in RUNS: q.runs[j].visible = flood * 2.2 * RUNS > j + .5
	q.foot.visible = flood > .46
	pool_.visible = flood > .5
	var sp_ := lerpf(1.1, 1.58, smoothstep(.5, 1.4, flood))
	pool_.scale = Vector3(sp_, 1, sp_)     # it stays on the coaster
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
		drop_[i].visible = run_ and h > .01
		if run_:
			# it always lands in the drink, however narrow the glass is on the way down
			var tight := tw_
			for j in 9: tight = minf(tight, wide_(q.k, lerpf(h, 1, j / 8.0)))
			var land := Vector2(d * minf(absf(mouth.x), maxf(.03, tight - .2) * (.95 if outer else .4)), LOW + h * (HIGH - LOW) - .02)
			var run := mouth - Vector2(d * .03, 0) - land
			jet[i].position = Vector3(mouth.x - d * .03, mouth.y, 1.85)
			drop_[i].position = Vector3(land.x, land.y + .03, 1.87)
			drop_[i].scale = Vector3.ONE * (1.0 + .18 * sin(now * 21 + i * 2))
			jet[i].rotation.z = -atan2(run.x, run.y)
			jet[i].scale = Vector3(.7 + minf(1.5, (c - from[i]) * .4), maxf(.05, run.length()), 1)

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
