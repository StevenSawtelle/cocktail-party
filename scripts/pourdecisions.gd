extends Duel
## Pour Decisions. One glass between two. Take turns to pour as much or as little as you like. It holds a little more
## than you would think, but nobody knows how much. Every line you fill past is a point, and spilling it gives three away.
## Two glasses, so each of them starts one. Once a glass each, slide it back and make them go again.
const LINES := [[.35, 1], [.7, 1], [1.0, 2]]    ## how full, and what it is worth
const SPILT := 3
const LOW := 1.41         ## the inside of the glass, bottom and top
const HIGH := 4.25
const HALF := 1.18
var lv := 0.0             ## how full. 1 is level with the rim
var show_ := 0.0
var limit := 1.04
var turn := -1            ## whose go it is
var pouring := false
var since := 0.0          ## when this pour started
var from_ := 0.0
var done_ := false        ## this go is over: [new level, spilled, slid]
var out := []
var goes := 0
var slid := [false, false]
var pts := [0, 0]         ## this match
var lines_ := []          ## the tags on the glass
var sheet := []           ## drink running down the outside
var pool_: Node3D
var flood := 0.0
var open_t := 0.0
var bots_ := {}
var jug := []
var tilt := [0.0, 0.0]
var drink: Node3D
var dome: Node3D
var stream: Node3D
var glass_: Node3D
var gx := 0.0             ## the glass slides across the bar

func _ready() -> void:
	spots = [Vector2(-4.7, -.9), Vector2(4.7, -.9), Vector2(-9.2, -2.2), Vector2(9.2, -2.2)]
	opener = "Do not spill it"
	jeers = false
	big_ = 1.75
	close_up(17.5, 10.4, Vector3(0, 2.55, .8))
	_begin()

func room_() -> void:
	Rooms.backbar(W)
	glass_ = Kit.grp(W, 0, 0, 1.6)
	# it stands on a cork mat, and the mat slides with it
	Places.lay(glass_, Kit.ell(1.75, .8, 44), "2a1024", 0, 1.396, .06)
	Places.lay(glass_, Kit.ell(1.67, .73, 44), "e8b878", 0, 1.402, .06)
	Places.lay(glass_, Kit.ell(1.46, .61, 44), "d99c58", 0, 1.408, .06)
	var b := Kit.grp(glass_)
	Kit.paper(b, Kit.rrect(HALF * 2 + .42, HIGH - LOW + .42, .2), Kit.INK, Vector3(0, (LOW + HIGH) / 2 - .05, -.4))
	Kit.paper(b, Kit.rrect(HALF * 2 + .28, HIGH - LOW + .28, .15), "e9f8f4", Vector3(0, (LOW + HIGH) / 2 - .05, -.39))
	Kit.paper(b, Sets.slab(-HALF, LOW + .16, HALF, HIGH + .1), "9fd6da", Vector3(0, 0, -.38))
	Kit.bake(b)
	# the drink grows from the bottom. Its pale top is a piece of its own, so it never stretches
	drink = Kit.grp(glass_, 0, LOW + .16, -.36)
	Kit.paper(drink, Sets.slab(-HALF, 0, HALF, 1), "ff8a1f")
	dome = Kit.grp(glass_, 0, LOW, -.34)
	Kit.paper(dome, Sets.slab(-HALF, -.16, HALF, 0), "ffd27a")
	var hump := Kit.grp(dome)
	hump.name = "hump"
	Kit.paper(hump, Kit.bez(-HALF, 0, [[-HALF * .7, 1, HALF * .7, 1, HALF, 0]]), "ffd27a")
	var f := Kit.grp(glass_)
	for x in [-HALF * .72, -HALF * .5]: Kit.paper(f, Kit.rrect(.16 if x < -.8 else .07, 1.9, .03), "ffffff", Vector3(x, 2.9, -.2), {a = .55})
	Kit.bake(f)
	# a gold line for every point, right across the glass, with what it is worth beside it
	lines_ = []
	for q in LINES:
		var n := Kit.grp(glass_, 0, LOW + .16 + (HIGH - LOW - .16) * q[0], 0)
		var on_ := Kit.grp(n)
		for k in 9: Kit.paper(on_, Kit.rrect(.17, .055, .02), Kit.INK if q[0] < 1 else "f03a22", Vector3((k - 4) * .255, 0, -.21))
		var t_ := Kit.grp(on_, HALF + .62, 0, -.1)
		Kit.paper(t_, Kit.poly([[-.42, 0], [-.22, .23], [.4, .23], [.4, -.23], [-.22, -.23]]), Kit.INK)
		Kit.paper(t_, Kit.poly([[-.35, 0], [-.19, .175], [.345, .175], [.345, -.175], [-.19, -.175]]), "ffd84a" if q[1] == 1 else "ff6a4a", Vector3(0, 0, .01))
		Kit.text3(t_, "+%d" % q[1], .3, Kit.INK, Vector3(.08, 0, .02))
		lines_.append(on_)
	# what runs over: a sheet down each side, and a puddle on the towel
	sheet = []
	for d in [-1, 1]:
		var n := Kit.grp(glass_, d * (HALF + .16), HIGH + .06, -.05)
		Kit.paper(n, Kit.bez(-.13, 0, [[.13, 0], [.16, -.5, .06, -.7, .13, -1], [-.13, -1], [-.06, -.6, -.16, -.4, -.13, 0]]), "ffb347")
		sheet.append(n)
	pool_ = Kit.grp(W, 0, 1.416, 1.7)
	Places.lay(pool_, Kit.bez(-1, 0, [[-1.05, .5, -.4, .52, 0, .46], [.5, .54, 1.06, .44, 1, 0], [1.05, -.42, .4, -.5, 0, -.45], [-.5, -.52, -1.06, -.45, -1, 0]]), "ffb347", 0, 0, 0)
	stream = Kit.grp(W)
	Kit.paper(stream, Sets.slab(-.1, -1, .1, 0), "ffb347")
	stream.visible = false
	jug = []

func reset_() -> void:
	for q in jug: if is_instance_valid(q): q.queue_free()
	jug = []
	for i in 2:
		var n := Kit.grp(W)
		Props.bottle(n, Vector3.ZERO, [4, 7][i], .82)
		Kit.bake(n)
		jug.append(n)
	tilt = [0.0, 0.0]
	lv = 0.0
	show_ = 0.0
	turn = -1
	slid = [false, false]
	pts = [0, 0]
	flood = 0.0
	goes = 0
	gx = 0.0
	pouring = false

func rate(t: float) -> float: return tu("flow") * (t + 1.1 * t * t)    ## how much has come out after t seconds
func least() -> float: return tu("splash")

func bout() -> int:
	var a: Array = await N.agree("glass", [randf_range(1.0, 1.085), randi() % 2, 0.0, randf_range(1.0, 1.085)])
	var l := 0
	for k in 1 if practice else 2:
		limit = a[0] if k == 0 else a[3]
		lv = 0.0
		show_ = 0.0
		flood = 0.0
		slid = [false, false]
		turn = a[1] if k == 0 else 1 - a[1]
		Dress.say(top, "Fill past a line to score" if match_ == 0 and k == 0 else "First glass" if k == 0 else "Last glass")
		G.sfx("glass")
		await wait(.5)
		while true:
			await _go()
			if out[1]: break
			turn = 1 - turn
			await wait(.22)
		l = turn
		turn = -1
		await _spill(l)
	pips = [int(pts[0] > pts[1]), int(pts[1] > pts[0])]
	# level: whoever spilled the last one loses it
	return 1 - l if pts[0] == pts[1] else 0 if pts[0] > pts[1] else 1

func _go() -> void:
	goes += 1
	out = []
	pouring = false
	lv = await N.agree("level", lv)
	var s: Dictionary = two[turn]
	Dress.say(top, "Your pour" if you(s) else "%s pours" % s.p.name)
	open_t = await N.meet("pour")
	bots_ = {}
	if N.drives(s.p) and (not s.p.human or G.auto): bots_ = _plan(s)
	while out.is_empty():
		await get_tree().process_frame
		var c := N.clock()
		drain(clampf(tu("turn") - (c - open_t), 0, 99), tu("turn"))
		if not N.drives(s.p): continue
		if not pouring:
			if bots_:
				if c > open_t + bots_.at:
					if bots_.slide: ask("slide%d" % goes, "slide", [goes])
					else: _start()
			elif c > open_t + tu("turn"): _start()
		else:
			var v: float = from_ + rate(c - since)
			var stop: bool = (v >= bots_.to) if bots_ else not (holding_(s) and not G.auto)
			if v > limit: ask("over%d" % goes, "end", [goes, limit + .02, true])
			elif stop and v >= from_ + least(): ask("stop%d" % goes, "end", [goes, snappedf(v, .001), false])
	pouring = false
	if out.size() > 2 and out[2]: return
	var was := lv
	lv = out[0]
	if not out[1]: _score(turn, was, lv)

## Everything this pour went past.
func _score(i: int, a: float, b: float) -> void:
	var n := 0
	for q in LINES: if a < q[0] and b >= q[0]: n += q[1]
	if n == 0: return
	pts[i] += n
	two[i].g.mood = "happy"
	two[i].g.pop(7 + n)
	G.sfx("coin", 1 + n * .1)
	pop("+%d" % n, two[i].x, two[i].z, G.loud(two[i].p), 1.0)

func _start() -> void: ask("start%d" % goes, "start", [goes, N.clock()])

func _plan(s: Dictionary) -> Dictionary:
	var room_left := 1.0 - lv
	# for the next line or the one after, now and then right for the rim
	var next := LINES.filter(func(q): return q[0] > lv)
	var p := {at = randf_range(.4, 1.1), slide = false, to = lv + least()}
	if next: p.to = next[mini(randi() % 2, next.size() - 1)][0] + randf_range(.0, skill01(.09, .04))
	if room_left < .16 and randf() < .3: p.to = lv + least()
	if room_left < skill01(.0, .05) and not slid[turn] and randf() < .8: p.slide = true
	return p

func allow(n: String, a: Array) -> bool:
	match n:
		"start": return a[0] == goes and not pouring and out.is_empty()
		"end": return a[0] == goes and out.is_empty()
		"slide": return a[0] == goes and not pouring and out.is_empty() and turn >= 0 and not slid[turn]
	return super(n, a)

func on_ev(n: String, a: Array) -> void:
	super(n, a)
	if n in ["start", "end", "slide"] and a[0] != goes: return
	match n:
		"start":
			pouring = true
			since = a[1]
			from_ = lv
			G.sfx("fizz", .9)
		"end": if out.is_empty(): out = [a[1], a[2], false]
		"slide":
			if out.size(): return
			slid[turn] = true
			out = [lv, false, true]
			Dress.say(top, "Slid it back!")
			G.sfx("whoosh")
			two[turn].g.pop(9)
			two[1 - turn].g.pop(-8)
			pop("Your turn again", two[1 - turn].x, two[1 - turn].z, Color("ffd84a"), .9)

func _spill(l: int) -> void:
	var s: Dictionary = two[l]
	pts[1 - l] += SPILT
	Dress.say(top, "%s spilled it!" % name_(s))
	G.sfx("splash")
	kick(.3)
	lv = limit
	flood = .001
	s.g.mood = "sad"
	s.g.pop(-11)
	for k in 3:
		for d in [-1, 1]: Fx.burst(W, Vector3(gx + d * HALF, HIGH + .1, 1.9), ["ffd27a", "ff8a1f", "ffb347"], 9, 4.5 - k, .15, 1.45)
		await wait(.12)
	for q in locals(): if q == s: G.buzz(q.p)
	two[1 - l].g.mood = "happy"
	two[1 - l].g.pop(9)
	G.sfx("ding")
	pop("+%d" % SPILT, two[1 - l].x, two[1 - l].z, G.loud(two[1 - l].p), 1.0)
	await wait(1.0)
	for q in two: q.g.mood = "idle"

func heard(s: Dictionary) -> Variant: return super(s)

func _top() -> float: return LOW + .16 + (HIGH - LOW - .16) * minf(show_, 1.0)

func _process(dt: float) -> void:
	super(dt)
	if not drink or not is_instance_valid(drink) or jug.size() < 2: return
	if live and fight and turn >= 0 and not G.auto and out.is_empty():
		var s: Dictionary = two[turn]
		if s in locals() and N.clock() > open_t:
			if not pouring and pressed(s, "hop"): _start()
			elif not pouring and pressed(s, "shove") and not slid[turn]: ask("slide%d" % goes, "slide", [goes])
	var v := from_ + rate(maxf(0, N.clock() - since)) if pouring else lv
	show_ = lerpf(show_, minf(v, limit + .02), 1 - exp(-dt * (30 if pouring else 9)))
	gx = lerpf(gx, 0.0 if turn < 0 else (-.75 if turn == 0 else .75), 1 - exp(-dt * 9))
	var full := clampf((show_ - .94) / .13, 0, 1)
	glass_.position.x = gx
	glass_.rotation.z = sin(now * 40) * .006 * full
	drink.scale.y = maxf(.01, _top() - LOW - .16)
	dome.position.y = _top()
	var hump: Node3D = dome.get_node("hump")
	hump.visible = show_ > .94
	hump.scale.y = maxf(.01, (full * .3 + sin(now * 9) * .02 * full) * (1.0 if flood <= 0 else maxf(.3, 1 - flood)))
	for k in LINES.size(): lines_[k].visible = lv < LINES[k][0] and turn >= 0
	# over the rim, down both sides and out across the bar
	if flood > 0: flood = minf(1.6, flood + dt * 1.9)
	for n in sheet:
		n.visible = flood > 0
		n.scale.y = maxf(.01, minf(1, flood * 1.8) * (HIGH - LOW + .1))
	pool_.visible = flood > .45
	pool_.position.x = gx
	pool_.scale = Vector3.ONE * lerpf(1.0, 2.5, smoothstep(.45, 1.5, flood))
	for i in 2:
		var on_ := turn == i and pouring and out.is_empty()
		tilt[i] = move_toward(tilt[i], 1.0 if on_ else .32 if turn == i else 0.0, dt * 6)
		var d := -1.0 if i == 0 else 1.0
		var a: float = smoothstep(0, 1, tilt[i])
		var h: float = Props.BRANDS[[4, 7][i]].high * .82
		var ang := deg_to_rad(112) * a * -d * -1
		# the mouth ends up just over the glass; the bottle hangs from it
		var mouth := Vector2(gx + d * .42, HIGH + .75)
		var off := Vector2(-sin(ang), cos(ang)) * h
		var rest := Vector2(d * 3.3, 1.38)
		var p := rest.lerp(mouth - off, a)
		jug[i].position = Vector3(p.x, p.y, 1.95)
		jug[i].rotation.z = ang
		if on_ and a > .9:
			stream.visible = true
			stream.position = Vector3(mouth.x - d * .04, mouth.y, 1.55)
			stream.scale = Vector3(.7 + minf(1.6, (N.clock() - since) * .8), maxf(.05, mouth.y - _top()), 1)
	if not pouring or not out.is_empty(): stream.visible = false

func _prompt() -> void:
	super()
	if turn < 0 or not fight or not out.is_empty() or pouring or G.auto: return
	var s: Dictionary = two[turn]
	if s in locals(): notice("Hold to pour", "Every line is a point. X slides it back, once" if not slid[turn] else "Every line is a point", ["Space", "A", ""])

func draw_on() -> void:
	if not fight: return
	# what each of them has scored in this match, on the front of the bar
	for i in 2:
		var c := at(Vector3(-5.2 if i == 0 else 5.2, .75, 3.1))
		UI.cut(ui, Rect2(c - Vector2(40, 32), Vector2(80, 64)), G.colour(two[i].p), i, 6)
		UI.text(ui, str(pts[i]), c, 46, UI.INK)
		if turn < 0 or slid[i]: continue
		# the slide back they still have, beside it
		var d := c + Vector2(118 if i == 0 else -118, 4)
		UI.cut(ui, Rect2(d - Vector2(66, 17), Vector2(132, 34)), UI.CREAM, i, 4)
		UI.text(ui, "1 slide back", d, 19, UI.INK, UI.body())
	if turn < 0: return
