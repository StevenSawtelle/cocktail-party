extends Parlor
## Tap the Keg. A keg and a tap each. Hold to lift the mallet: higher hits harder, but it starts to wander.
## Let go while it is over the tap. Miss and it goes crooked, and a crooked tap only goes in half as far until you hit it true.
## Once it is home the beer comes out.
const TALL_ := 1.55        ## how much of the tap sticks out at the start
const HEAD := 2.3          ## from where it goes in to the top of it
const TOL := .3
var stumps := []
var home_ := []            ## who has finished, first one first
var over_ := false
var beer := [0.0, 0.0, 0.0, 0.0]     ## until when each one is running

func _ready() -> void:
	shoves = false
	jumps = false
	scene(24, 13.4, 9.5, 19, Vector3(0, 2.3, 0))
	tags = false
	_begin()

func _play() -> void:
	await deal()
	level()
	_room()
	home_ = []
	over_ = false
	beer = [0.0, 0.0, 0.0, 0.0]
	for i in 4:
		put(S[i], -8.5 + i * 5.2 - 1.35, -.6)
		S[i].merge({score = 0, card = "Keg 1 of %d" % int(tu("nails")), still = true, big = 1.45, dx = .5, dz = .4, sip_ = 0.0, nail = 0, deep = 0.0, bent = false, lift = 0.0, up = false, off = 0.0, rest = 0.0, seed_ = randf() * 9, slam = 0.0, go = 0.0, plan = 0.0, hot = false}, true)
		S[i].g.mood = "idle"
		_nail(i)
	await countdown("Lift it. Let go over the tap")
	live = true
	while not over_:
		await get_tree().process_frame
		Dress.say(top, "" if home_.is_empty() else "%s is done!" % S[home_[-1]].p.name)
		drain(tu("time") - now, tu("time"))
		if N.boss and (home_.size() >= 3 or now > tu("time")): N.tell("end")
	live = false
	Dress.say(top, "Mallets down!")
	G.sfx("go", .7)
	await wait(1.2)
	var o := S.duplicate()
	o.sort_custom(func(a, b): return home_.find(a.p.slot) < home_.find(b.p.slot) if a.p.slot in home_ and b.p.slot in home_ else a.p.slot in home_ if a.p.slot in home_ or b.p.slot in home_ else a.score > b.score if a.score != b.score else a.p.slot < b.p.slot)
	finish(o)

func tied(a: Dictionary, b: Dictionary) -> bool: return a.score == b.score and a.p.slot not in home_ and b.p.slot not in home_

## How far the head has wandered from the tap right now.
func _drift(s: Dictionary) -> float:
	var l: float = s.lift
	return sin(now * 5.2 + s.seed_) * .82 * pow(l, 1.7) * tu("shake") + sin(now * 11.3 + s.seed_ * 2) * .12 * l * tu("shake")

func tick() -> void:
	for s in S:
		s.slam = maxf(0, s.slam - STEP * 5)
		if not N.drives(s.p) or not live or s.p.slot in home_: continue
		var hold := false
		if s.rest > now or phase != "play": hold = false
		elif s.p.human and not G.auto: hold = holding_(s) and not swept()
		else: hold = _bot(s)
		if hold:
			s.up = true
			s.lift = minf(1, s.lift + STEP / .95 * tu("lift"))
		elif s.up:
			s.up = false
			_hit(s)
		else: s.lift = move_toward(s.lift, 0, STEP * 4)
		s.off = _drift(s)

func _bot(s: Dictionary) -> bool:
	if not s.up:
		s.plan = randf_range(.55, .95)
		s.sure = skill01(.75, .35) * TOL * randf_range(.7, 1.7)
		return now > s.go
	if s.lift < s.plan: return true
	if absf(_drift(s)) > s.sure: return true
	s.go = now + randf_range(.15, skill01(.6, .3))
	return false

func _hit(s: Dictionary) -> void:
	if s.lift < .12:
		s.lift = 0.0
		return
	var off := _drift(s)
	var clean := absf(off) < TOL
	var d := 0.0
	if clean: d = .31 * s.lift * (1 - .45 * absf(off) / TOL) * tu("deep") * (.5 if s.bent else 1.0)
	s.rest = now + (.22 if clean else tu("rest"))
	N.req("hit", [s.p.slot, snappedf(d, .001), snappedf(off, .01), clean])

func allow(n: String, a: Array) -> bool:
	if n == "hit": return live and not over_ and a[0] not in home_
	return super(n, a)

func on_ev(n: String, a: Array) -> void:
	super(n, a)
	if n == "end": over_ = true
	if n != "hit": return
	var s: Dictionary = S[a[0]]
	s.lift = 0.0
	s.slam = 1.0
	s.off = a[2]
	s.g.pop(-6)
	var p := Vector3(s.x + 2.2, 1.9, .4)
	if not a[3]:
		s.bent = true
		pop("Crooked!", p.x - .6, p.z, Color("ff8d74"), .9)
		G.sfx("hit", .7)
		if s.p.human: kick(.12)
		# it sprays out round the side
		Fx.burst(W, p + Vector3(0, .25, 0), ["ffb81c", "fff6da", "fff0d0"], 16, 5.5, .13, 1.7)
		return
	var good: bool = a[1] > .2
	s.bent = false
	s.deep += a[1]
	Fx.burst(W, p + Vector3(0, .2, 0), ["ffd84a", "fff0d0"], 10 if good else 5, 4.5, .1, 1.7)
	G.sfx("hit", 1.5 if good else 1.8)
	if good: pop("Great hit!", p.x - .6, p.z, G.loud(s.p), .9)
	G.buzz(s.p)
	if s.deep >= .985:
		s.deep = 1.0
		s.nail += 1
		G.sfx("ding", 1.1)
		G.sfx("splash", 1.4)
		beer[s.p.slot] = now + 1.6
		pop("Tapped!", p.x - .6, p.z, Color("9ff0c8"), .9)
		if s.nail >= int(tu("nails")):
			home_.append(s.p.slot)
			s.g.mood = "happy"
			s.card = "%s to finish" % ["First", "Second", "Third", "Last"][home_.size() - 1]
			s.score = 100
			return
		s.rest = now + 1.5
		_next_keg(s)
	s.card = "Keg %d of %d" % [s.nail + 1, int(tu("nails"))]
	s.score = mini(99, int(100 * (s.nail + s.deep) / tu("nails")))

func pack(s: Dictionary) -> Array: return [snappedf(s.get("lift", 0.0), .01), snappedf(s.get("off", 0.0), .01)]
func _ghost(s: Dictionary, dt: float) -> void:
	var r := N.read(s.p.slot, dt)
	if r.is_empty() or s.slam > .3: return
	s.lift = lerpf(r[0][0], r[1][0], r[2])
	s.off = lerpf(r[0][1], r[1][1], r[2])

## Let it run for a moment, then the next keg.
func _next_keg(s: Dictionary) -> void:
	await wait(1.3)
	if over_: return
	s.deep = 0.0
	s.lift = 0.0
	_nail(s.p.slot)

func _process(dt: float) -> void:
	super(dt)
	for i in stumps.size():
		var q: Dictionary = stumps[i]
		if not is_instance_valid(q.nail): continue
		var s: Dictionary = S[i]
		if not s.has("lift"): return
		q.nail.position.y = lerpf(q.nail.position.y, 1.9 - s.deep * TALL_, minf(1, dt * 22))
		q.nail.rotation.z = lerpf(q.nail.rotation.z, .3 if s.bent else 0.0, minf(1, dt * 16))
		# down on top of the tap, or up behind it
		var head: float = 1.9 + HEAD - s.deep * TALL_
		var h: Node3D = q.hammer
		var up_: float = s.lift * (1 - s.slam)
		var goal := Vector3(s.off * minf(1, s.lift * 6 + s.slam), head + .62 + up_ * 1.9 + (.4 if s.lift <= 0 and s.slam <= 0 else 0.0), .1)
		h.position = h.position.lerp(goal, minf(1, dt * (30 if s.slam > 0 else 22)))
		h.rotation.z = lerpf(h.rotation.z, .18 + up_ * .35, minf(1, dt * 20))
		h.visible = i not in home_ and beer[i] < now
		# beer into the mug
		var run_: bool = beer[i] > now
		q.stream.visible = run_ and beer[i] - now < 1.45
		var full: float = clampf((s.nail - (clampf((beer[i] - now - .25) / 1.2, 0, 1) if run_ else 0.0)) / tu("nails"), 0, 1)
		q.beer.visible = full > .02
		q.beer.scale.y = maxf(.02, full)
		q.foam.visible = full > .02
		q.foam.position.y = .1 + full * .78

func draw_on() -> void:
	for s in S:
		if s.p.slot in home_ or not s.has("lift") or not live: continue
		var k: float = s.lift
		if k <= .02: continue
		# how hard: a bar beside the hammer that fills as it lifts
		var a := at(Vector3(s.x + 4.45, 2.9, .4))
		var b := at(Vector3(s.x + 4.45, 5.0, .4))
		var r := Rect2(a.x - 8, b.y, 16, a.y - b.y)
		ui.draw_style_box(UI._box(UI.INK, 12), r.grow(8))
		ui.draw_style_box(UI._box(G.colour(s.p), 10), r.grow(5))
		ui.draw_style_box(UI._box(UI.INK, 8), r)
		ui.draw_style_box(UI._box(Color("ffc53d").lerp(Color("f03a22"), k), 7), Rect2(r.position + Vector2(0, r.size.y * (1 - k)), Vector2(16, r.size.y * k)))

func _nail(i: int) -> void:
	var n: Node3D = stumps[i].nail
	n.position.y = 1.9 + 1.4
	n.rotation.z = 0
	create_tween().tween_property(n, "scale", Vector3.ONE, .2).from(Vector3(.2, .2, .2)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _room() -> void:
	Places.barn(W, cam)
	var g := Kit.grp(W)
	Kit.bake(g)
	stumps.clear()
	for i in 4:
		var x := -8.5 + i * 5.2 + .85
		var b := Kit.grp(W, x, 0, .4)
		var c := G.colour(S[i].p).to_html(false)
		# a keg standing on its end, with two hoops in their colour
		Kit.add(b, Kit.lathe([[0, 0], [1.22, 0], [1.42, .55], [1.45, .95], [1.42, 1.35], [1.22, 1.86], [0, 1.86]], 34), "wood", Vector3.ZERO, 1.0, {line = .0034})
		for y in [[.26, 1.33, 1.38], [1.42, 1.41, 1.36]]: Kit.add(b, Kit.lathe([[y[1] + .02, y[0]], [y[2] + .03, y[0] + .24]], 34), Kit.flat(c), Vector3.ZERO, 1.0, {line = .002})
		Kit.add(b, Kit.lathe([[0, 1.87], [1.14, 1.87]], 34), Kit.flat("d98a4c"), Vector3.ZERO, 1.0, {line = 0.0})
		for k in 3: Kit.add(b, Kit.extrude(Kit.rrect(.05, 2.0 - absf(k - 1) * .25, .02), 0), Kit.flat("a8602a"), Vector3((k - 1) * .58, 1.88, 0), 1.0, {line = 0.0, rx = -PI / 2})
		Kit.add(b, Kit.lathe([[.34, 1.89], [0, 1.89]], 24), Kit.flat("2a1024"), Vector3.ZERO, 1.0, {line = 0.0})
		# a crate with the mug on it
		Kit.add(b, Kit.extrude(Kit.rrect(1.15, .8, .06), .9), Kit.flat("a85a28"), Vector3(2.0, .4, .5), 1.0, {line = .003})
		for y in [.27, .55]: Kit.paper(b, Kit.rrect(1.0, .06, .02), "6a2f1a", Vector3(2.0, y, .96))
		Kit.bake(b)
		var mug := Kit.grp(b, 2.0, .81, .5)
		Kit.add(mug, Kit.extrude(Kit.arc(.24, .11, -PI / 2, PI / 2), .12), Kit.flat("dff4f2"), Vector3(.42, .5, 0), 1.0, {line = .003})
		Kit.add(mug, Kit.lathe([[0, 0], [.42, 0], [.44, .08], [.42, 1.0], [0, 1.0]], 28), Kit.flat("dff4f2"), Vector3.ZERO, 1.0, {line = .0034})
		var beer_ := Kit.grp(mug, 0, .1, 0)
		Kit.add(beer_, Kit.lathe([[.36, 0], [.36, .8]], 28), Kit.flat("ffb81c"), Vector3(0, 0, .1), 1.0, {line = 0.0})
		var foam := Kit.grp(mug, 0, .5, 0)
		Kit.add(foam, Kit.lathe([[0, -.06], [.4, -.06], [.46, .06], [.38, .16], [0, .2]], 28), Kit.flat("fffaf0"), Vector3(0, 0, .06), 1.0, {line = .002})
		var st := Kit.grp(b, 2.0, 0, .5)
		Kit.add(st, Kit.lathe([[.075, 1.0], [.09, 2.62]], 12), Kit.flat("ffb81c"), Vector3(0, 0, .12), 1.0, {line = .002})
		stumps.append({nail = _tap(b), hammer = _mallet(b, Vector3(0, 4.9, .1), c), beer = beer_, foam = foam, stream = st})

## A brass tap: a spike that goes in, a flat top to hit, and a swan neck that reaches out over the mug.
static func _tap(b: Node3D) -> Node3D:
	var n := Kit.grp(b, 0, 1.9, 0)
	Kit.add(n, Kit.lathe([[0, -1.5], [.12, -1.2], [.14, 1.7], [0, 1.7]], 14), Kit.flat("d98a2c"), Vector3.ZERO, 1.0, {line = .003})
	Kit.add(n, Kit.lathe([[0, 1.62], [.36, 1.62], [.36, 1.74], [.24, 1.8], [.24, 2.12], [.4, 2.16], [.4, 2.3], [0, 2.3]], 24), Kit.flat("ffc53d"), Vector3.ZERO, 1.0, {line = .0034})
	var neck := Kit.bez(.1, 1.84, [[1.4, 1.84], [2.0, 1.84, 2.12, 1.7, 2.12, 1.2], [2.12, 1.02], [1.88, 1.02], [1.88, 1.2], [1.88, 1.5, 1.82, 1.6, 1.4, 1.6], [.1, 1.6]])
	var a := Kit.grp(n, 0, .22, .1)
	a.rotation.y = -.22
	Kit.add(a, Kit.extrude(neck, .22), Kit.flat("ffc53d"), Vector3.ZERO, 1.0, {line = .0034})
	Kit.add(a, Kit.extrude(Kit.rrect(.1, .5, .04), .1), Kit.flat("d98a2c"), Vector3(1.0, 2.0, 0), 1.0, {line = .003})
	Kit.add(a, Kit.extrude(Kit.rrect(.5, .16, .07), .16), Kit.flat("f03a22"), Vector3(1.0, 2.28, 0), 1.0, {line = .003})
	return n

## A cooper's mallet: a fat wooden head with a band round each end.
static func _mallet(par: Node, pos: Vector3, c: String) -> Node3D:
	var h := Kit.grp(par, pos.x, pos.y, pos.z)
	var b := Kit.grp(h)
	Kit.add(b, Kit.extrude(Kit.poly([[.3, .1], [.3, .42], [2.6, .48], [2.6, .06]]), .28), "wood", Vector3.ZERO, 1.0, {line = .003})
	Kit.add(b, Kit.extrude(Kit.rrect(.8, .46, .1), .38), Kit.flat(c), Vector3(2.3, .27, 0), 1.0, {line = .003})
	Kit.add(b, Kit.lathe([[0, -.55], [.5, -.55], [.6, -.2], [.6, .75], [.5, 1.1], [0, 1.1]], 28), Kit.paint("e8a45c", "b4622a"), Vector3.ZERO, 1.0, {line = .0034})
	for y in [-.36, .82]: Kit.add(b, Kit.lathe([[.57, y], [.6, y + .1], [.57, y + .2]], 28), Kit.flat("ffc53d"), Vector3.ZERO, 1.02, {line = .002})
	Kit.bake(b)
	return h
