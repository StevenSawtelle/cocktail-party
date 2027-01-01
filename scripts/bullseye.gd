extends Parlor
## Bullseye. A dartboard each and one clock for everybody. A line slides across your board: press to stop it. Another slides
## up and down: press again, and the dart flies to where they cross. You get so many darts, so make them count.
const R := 1.72          ## how big a board is
const Y := 3.75          ## and how high it hangs
const Z := -3.4
const RINGS := [[.17, 5], [.42, 3], [.7, 2], [1.0, 1]]      ## how far out, and what it is worth
const STUCK := 5         ## darts left in a board before the oldest drops out
var bars := []           ## the two lines on each board
var began := 0.0
var over_ := false

func _ready() -> void:
	shoves = false
	jumps = false
	keep = false
	scene(19.4, 9.2, 5.2, 18.5, Vector3(0, 2.95, 0))
	tags = false
	_begin()

func bx(i: int) -> float: return (i - 1.5) * 4.75

func _play() -> void:
	await deal()
	level()
	over_ = false
	_room()
	for i in 4:
		put(S[i], bx(i), 1.7)
		S[i].merge({score = 0, card = "", still = true, big = 1.2, dx = .1, dz = .6, sip_ = 0.0, hot = false, near_ = 0.0, ax = null, ay = null, n = 0, thrown = 0, stuck_ = [], ready_ = 0.0, move_ = [], since = 0.0, bot_ = null}, true)
		S[i].g.mood = "idle"
	for s in S: _next(s)
	await countdown("%d darts each" % _each())
	began = await N.meet("throw")
	for s in S: s.since = N.clock()
	live = true
	Dress.say(top, "Throw!")
	while not over_:
		await get_tree().process_frame
		var left: float = tu("time") - (N.clock() - began)
		# the clock only shows itself near the end, for anybody who is still thinking about it
		if left < 10: drain(maxf(0, left), 10)
		if N.boss and (left <= 0 or S.all(func(s): return s.thrown >= _each())): N.tell("shut", [])
	live = false
	Dress.say(top, "That's all the darts!")
	G.sfx("ding", .8)
	await wait(1.5)
	var most: int = S.map(func(s): return s.score).max()
	for s in S: s.g.mood = "happy" if s.score == most and most > 0 else "idle"
	await wait(.6)
	rank()

func _each() -> int: return int(tu("darts"))

## New lines for the next dart: never the same speed or starting place twice.
func _next(s: Dictionary) -> void:
	s.ax = null
	s.ay = null
	s.move_ = [randf_range(.85, 1.2), randf() * TAU, randf_range(.85, 1.2), randf() * TAU]
	s.since = N.clock()
	s.bot_ = null

static func worth(p: Vector2) -> int:
	for q in RINGS: if p.length() <= q[0]: return q[1]
	return 0

## Where a line is now, from -1.12 to 1.12 across the board. A little faster with every dart, up to a point.
func slide(s: Dictionary, up_: bool) -> float:
	var q := 2 if up_ else 0
	var t: float = N.clock() - s.since
	var w: float = s.move_[q] * 2.5 * tu("fast") * (1 + .035 * mini(s.n, 14) * tu("ramp"))
	return sin(t * w + s.move_[q + 1]) * .78 + sin(t * w * 1.73 + s.move_[q + 1] * 2.1) * .34

func _press(s: Dictionary) -> void:
	if s.ax == null:
		s.ax = slide(s, false)
		if s.p.human: G.sfx("tick", 1.3)
		return
	s.ay = slide(s, true)
	N.req("fly", [s.p.slot, s.n, snappedf(s.ax, .001), snappedf(s.ay, .001)])
	s.n += 1
	s.ready_ = N.clock() + tu("gap")
	_next(s)

func allow(n: String, a: Array) -> bool:
	if n == "fly": return live and not over_
	return super(n, a)

## Pick a spot, wait for the line to come round to it, and stop it more or less there.
func _bot_play(s: Dictionary) -> void:
	if s.bot_ == null: s.bot_ = [clampf(randfn(0, skill01(.5, .17)), -1.05, 1.05), N.clock() + randf_range(.2, .75)]
	if N.clock() < s.bot_[1]: return
	if absf(slide(s, s.ax != null) - s.bot_[0]) < .1 or N.clock() > s.bot_[1] + 2.2:
		_press(s)
		s.bot_ = null

func on_ev(n: String, a: Array) -> void:
	super(n, a)
	if n == "shut": over_ = true
	if n != "fly": return
	var s: Dictionary = S[a[0]]
	var p := Vector2(a[2], a[3])
	s.score += worth(p)
	s.thrown += 1
	s.near_ += maxf(0, 1.2 - p.length())
	var d := _dart_in(s)
	s.stuck_.append(d)
	if s.stuck_.size() > maxi(STUCK, _each()):
		var old: Node3D = s.stuck_.pop_front()
		var fall := create_tween()
		fall.tween_property(old, "position:y", old.position.y - 7, .45).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		fall.tween_callback(old.queue_free)
	var from := Vector3(s.x + .7, 1.9, 1.6)
	var to := Vector3(bx(a[0]) + p.x * R, Y + p.y * R, Z + .32)
	s.g.pop(-6)
	s.punch = .2
	if s.p.human: G.sfx("whoosh", 1.6)
	var f := func(k: float) -> void: if is_instance_valid(d): d.position = from.lerp(to, k) + Vector3(0, sin(k * PI) * .5, 0)
	var tw := create_tween()
	tw.tween_method(f, 0.0, 1.0, .22)
	tw.tween_callback(_stuck.bind(s, p, to))

func _stuck(s: Dictionary, p: Vector2, to: Vector3) -> void:
	var w := worth(p)
	if s.p.human: G.sfx("hit" if w == 5 else "tick", 1.2 if w == 5 else .7)
	pop("Bullseye!" if w == 5 else "+%d" % w if w else "Missed!", s.x, Z + .5, G.loud(s.p) if w else Color("c9b0b0"), Y + (p.y * R - 3.9 if p.y > .1 else p.y * R - 1.5))
	if w == 5:
		Fx.burst(W, to, ["ffd84a", "fff0d0", "f03a22"], 16, 5, .13, 0)
		if s.p.human: G.sfx("ding", 1.5)

func _process(dt: float) -> void:
	super(dt)
	if bars.size() < 4 or not is_instance_valid(bars[0][0]): return
	for i in 4:
		var s: Dictionary = S[i]
		if s.get("move_", []).is_empty(): continue
		var on_: bool = live and not over_ and N.drives(s.p) and s.n < _each() and N.clock() >= s.ready_
		if on_ and s.ready_ > 0 and s.since < s.ready_: s.since = s.ready_
		if on_ and not G._pause:
			if not s.p.human or G.auto: _bot_play(s)
			elif not swept() and tapped(s) and N.clock() - began > .25: _press(s)
			on_ = N.clock() >= s.ready_ and s.n < _each()
		bars[i][0].visible = on_
		bars[i][1].visible = on_ and s.ax != null
		if not on_: continue
		bars[i][0].position.x = bx(i) + (slide(s, false) if s.ax == null else s.ax as float) * R
		bars[i][1].position.y = Y + slide(s, true) * R

func arrow(_s: Dictionary, _c: Color) -> void: pass
func draw_on() -> void:
	if live or phase == "count": for i in S.size():
		# the darts you have left, in a row under your board
		var many := _each()
		for k in many:
			var c := at(Vector3(bx(i) + (k - (many - 1) / 2.0) * .36, Y - 2.52, Z + .1))
			var gone_: bool = k >= many - S[i].get("thrown", 0)
			var dart := PackedVector2Array([c + Vector2(-3.5, -13), c + Vector2(3.5, -13), c + Vector2(6, 4), c + Vector2(0, 14), c + Vector2(-6, 4)])
			for q in Geometry2D.offset_polygon(dart, 3.0): ui.draw_colored_polygon(q, UI.INK)
			ui.draw_colored_polygon(dart, Color("6a3326") if gone_ else G.loud(S[i].p))
	if live: for s in locals(): if s.n < _each(): pointer(at(spot(s) + Vector3(0, 1.95 * s.big, 0)) + Vector2(0, sin(now * 6) * 3), s, G.colour(s.p))

## A dart, seen nearly end on: the point goes in and the flights stand up and out toward you.
func _dart_in(s: Dictionary) -> Node3D:
	var n := Kit.grp(W)
	var g := Kit.grp(n)
	g.rotation.z = -.5
	var c := G.colour(s.p)
	var thin := {inset = .02}
	Kit.paper(g, Kit.ell(.11, .11, 16), Kit.INK, Vector3(0, 0, -.02))
	Props.cut(g, Kit.poly([[-.035, 0], [.035, 0], [.05, .2], [-.05, .2]]), "fff0d0", Vector3(0, 0, .02), .04, thin)
	Props.cut(g, Kit.poly([[-.085, .16], [.085, .16], [.085, .62], [-.085, .62]]), ["ffc53d", "c8741c"], Vector3(0, 0, .04), .06, thin)
	Props.cut(g, Kit.poly([[-.05, .56], [.05, .56], [.3, .82], [.3, 1.2], [0, 1.04], [-.3, 1.2], [-.3, .82]]), [c.to_html(false), c.darkened(.3).to_html(false)], Vector3(0, 0, .06), .05, thin)
	Kit.bake(g)
	return n

func _room() -> void:
	Sets.fair(W, cam)
	var g := Kit.grp(W)
	bars.clear()
	# the boards hang from a long beam, out in the open
	Kit.add(g, Kit.extrude(Kit.rrect(21, .42, .12), .7), Kit.paint("c8602a", "8a3a1a"), Vector3(0, 6.55, Z - .65), 1.0, {line = .0034})
	for i in 5: Kit.add(g, Kit.extrude(Kit.rrect(.42, 7.4, .1), .4), Kit.paint("c8602a", "8a3a1a"), Vector3((i - 2) * 4.75, 3.2, Z - 1.1), 1.0, {line = .0034})
	for i in 4: for d in [-1, 1]: Kit.stick(g, Vector2(bx(i) + d * 1.4, 5.7), Vector2(bx(i) + d * 1.4, 6.5), .06, .06, Kit.INK, Z - .2)
	for i in 4:
		var c := G.colour(S[i].p)
		var b := Kit.grp(g, bx(i), Y, Z)
		# a square of cork behind each board, in its owner's colour round the edge
		Kit.add(b, Kit.extrude(Kit.rrect(4.3, 4.3, .4), .16), Kit.flat(c), Vector3(0, 0, -.12), 1.0, {line = .0034})
		Kit.paper(b, Kit.rrect(3.98, 3.98, .28), "b8622e", Vector3(0, 0, -.03))
		for k in 5: Kit.paper(b, Kit.ell(.07, .07, 10), "a35425", Vector3([-1.72, 1.7, -1.66, 1.75, 1.5][k], [1.6, 1.72, -1.7, -1.62, -1.8][k], -.02))
		Kit.add(b, Kit.extrude(Kit.ell(R + .13, R + .13, 60), .16), Kit.flat(Kit.INK), Vector3(0, 0, .06), 1.0, {line = 0.0})
		var cols := [["f03a22", "fff0d0"], ["fff0d0", "0f8f89"], ["f03a22", "fff0d0"]]
		for q in 3:
			var out_: float = RINGS[3 - q][0] * R
			var in_: float = RINGS[2 - q][0] * R
			Kit.paper(b, Kit.ell(out_ + .03, out_ + .03, 60), Kit.INK, Vector3(0, 0, .148 + q * .004))
			for w in 12:
				var p := PackedVector2Array()
				for e in 5: p.append(Vector2.from_angle((w + e / 4.0) * TAU / 12 + .13) * out_)
				for e in 5: p.append(Vector2.from_angle((w + 1 - e / 4.0) * TAU / 12 + .13) * in_)
				Kit.paper(b, p, cols[q][w % 2], Vector3(0, 0, .15 + q * .004))
		Kit.paper(b, Kit.ell(RINGS[0][0] * R + .03, RINGS[0][0] * R + .03, 30), Kit.INK, Vector3(0, 0, .168))
		Kit.paper(b, Kit.ell(RINGS[0][0] * R, RINGS[0][0] * R, 30), "ffb81c", Vector3(0, 0, .172))
		# what each ring is worth, down the middle
		for q in 4:
			var y: float = 0.0 if q == 0 else -(RINGS[q][0] + RINGS[q - 1][0]) / 2 * R
			if q: Kit.paper(b, Kit.ell(.21, .21, 20), Kit.INK, Vector3(0, y, .18))
			Kit.text3(W, str(RINGS[q][1]), .36 if q == 0 else .34, Kit.INK if q == 0 else "fff0d0", Vector3(bx(i) - .01, Y + y, Z + .2))
		var l := []
		for turn_v in [0.0, PI / 2]:
			var n := Kit.grp(W, bx(i), Y, Z + .3 + turn_v * .02)
			var m := Kit.grp(n)
			m.rotation.z = turn_v
			Kit.paper(m, Kit.rrect(.2, 4.0, .08), Kit.INK)
			Kit.paper(m, Kit.rrect(.1, 3.9, .04), "ffd84a", Vector3(0, 0, .01))
			for d in [-1, 1]: Kit.paper(m, Kit.poly([[-.2, 0], [.2, 0], [0, -.3]]), Kit.INK, Vector3(0, d * 2.12, .02), {rz = 0.0 if d > 0 else PI})
			n.visible = false
			l.append(n)
		bars.append(l)
	# the line you stand behind, and a table with somebody's pints on it at each end
	Kit.add(g, Kit.extrude(Kit.rrect(18.6, .3, .1), 0), Kit.flat("fff0d0"), Vector3(0, .03, .55), 1.0, {line = 0.0, rx = -PI / 2})
	Kit.bake(g)
