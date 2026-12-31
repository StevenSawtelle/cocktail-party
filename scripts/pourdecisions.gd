extends Duel
## Pour Decisions. One glass between two. Take turns to pour as much or as little as you like. It holds a little more
## than you would think, but nobody knows how much. Whoever spills it loses. Once each, slide it back and make them go again.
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
var ice := [false, false]
var open_t := 0.0
var bots_ := {}
var jug := []
var tilt := [0.0, 0.0]
var drink: Node3D
var dome: Node3D
var stream: Node3D
var glass_: Node3D
var gx := 0.0             ## the glass slides across the bar
var cubes := []

func _ready() -> void:
	spots = [Vector2(-4.7, -.9), Vector2(4.7, -.9), Vector2(-9.2, -2.2), Vector2(9.2, -2.2)]
	opener = "Do not spill it"
	jeer_line = ["Drop in some ice", "Fill it up for whoever you did not back"]
	big_ = 1.75
	close_up(17.5, 10.4, Vector3(0, 2.55, .8))
	_begin()

func room_() -> void:
	Rooms.backbar(W)
	glass_ = Kit.grp(W, 0, 0, 1.6)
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
	# the line to beat, scratched into the glass
	for k in 3: Kit.paper(f, Sets.slab(HALF - .4 + k * .06, 0, HALF, .05), Kit.INK, Vector3(0, LOW + .16 + (HIGH - LOW - .16) * (.25 + k * .25), -.2), {a = .5})
	Kit.bake(f)
	stream = Kit.grp(W)
	Kit.paper(stream, Sets.slab(-.1, -1, .1, 0), "ffb347")
	stream.visible = false
	jug = []

func reset_() -> void:
	for q in jug: if is_instance_valid(q): q.queue_free()
	for q in cubes: if is_instance_valid(q): q.queue_free()
	jug = []
	cubes = []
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
	ice = [false, false]
	goes = 0
	gx = 0.0
	pouring = false

func rate(t: float) -> float: return tu("flow") * (t + 1.1 * t * t)    ## how much has come out after t seconds
func least() -> float: return tu("splash")

func bout() -> int:
	var a: Array = await N.agree("glass", [randf_range(1.0, 1.085), randi() % 2, randf_range(.22, .36)])
	limit = a[0]
	lv = a[2]
	turn = a[1]
	G.sfx("glass")
	while true:
		await _go()
		if out[1]: break
		turn = 1 - turn
		await wait(.28)
	var l := turn
	turn = -1
	await _spill(l)
	return 1 - l

func _go() -> void:
	goes += 1
	out = []
	pouring = false
	lv = await N.agree("level", lv)
	if ice[turn]:
		ice[turn] = false
		_cube()
		await wait(.6)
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
	lv = out[0]

func _start() -> void: ask("start%d" % goes, "start", [goes, N.clock()])

func _plan(s: Dictionary) -> Dictionary:
	var room_left := 1.0 - lv
	var p := {at = randf_range(.5, 1.4), slide = false, to = lv + randf_range(.08, .26)}
	if room_left < .3: p.to = lv + randf_range(.05, .13)
	if room_left < .12: p.to = lv + least()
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

func _cube() -> void:
	lv = maxf(lv, minf(lv + .05, limit - .012))
	G.sfx("splash", 1.5)
	var n := Kit.grp(glass_, [-.45, .4, -.1, .55][cubes.size() % 4], 0, -.3)
	Kit.paper(n, Kit.rrect(.62, .62, .12), Kit.INK)
	Kit.paper(n, Kit.rrect(.54, .54, .09), "dff4f2", Vector3(0, 0, .01))
	Kit.paper(n, Kit.poly([[-.16, -.08], [-.08, -.16], [.16, .1], [.08, .18]]), "ffffff", Vector3(0, 0, .02))
	n.rotation.z = .3 - cubes.size() * .35
	cubes.append(n)
	Fx.burst(W, Vector3(gx + n.position.x, _top() + .1, 1.7), ["ffd27a", "ff8a1f"], 8, 3.5, .1, 1.4)

func may_jeer() -> bool: return turn >= 0
func heckle(by: Dictionary, side: int) -> void:
	lob(by, Vector3(gx, HIGH + .5, 1.5), func(n): Kit.add(n, Kit.soft_cube(), Kit.flat("dff4f2"), Vector3.ZERO, .26, {line = .003}), func():
		if turn < 0: return
		if turn == side and not pouring: _cube()
		else: ice[side] = true)

func _spill(l: int) -> void:
	var s: Dictionary = two[l]
	Dress.say(top, "%s spilled it!" % name_(s))
	G.sfx("splash")
	G.sfx("glass", .8)
	kick(.3)
	lv = limit
	for k in 3:
		for d in [-1, 1]: Fx.burst(W, Vector3(gx + d * HALF, HIGH + .1, 1.7), ["ffd27a", "ff8a1f", "ffb347"], 12, 5.5 - k, .17, 1.45)
		await wait(.12)
	s.g.pop(-11)
	for q in locals(): if q == s: G.buzz(q.p)
	await wait(.7)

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
	hump.scale.y = maxf(.01, full * .3 + sin(now * 9) * .02 * full)
	for k in cubes.size(): cubes[k].position.y = maxf(LOW + .55, _top() - .16) + sin(now * 2 + k * 2) * .03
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
	if s in locals(): notice("Hold to pour", "A tap is a splash. Slide it back once with X" if not slid[turn] else "A tap is a splash", ["Space", "A", ""])

func draw_on() -> void:
	if turn < 0: return
	for i in 2:
		if slid[i]: continue
		tag(two[i], "1 slide back", UI.CREAM, 2.0)
