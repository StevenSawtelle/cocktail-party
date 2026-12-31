class_name Parlor extends Table
## Shared by the drinking games played round a table: seats, glasses you can lose, answers everybody gives at once,
## dice, and the spotlight on whoever drinks. Nothing here is secret, so it all works with four people on one screen.
var t0 := 0.0             ## when this question opened, on everybody's clock
var most_ := 0.0          ## how long it stays open
var open_ := false        ## answers are being taken
var mine := {}            ## seats on this computer that have answered
var said := {}            ## seats that have answered, as everybody sees it
var got := {}             ## host: seat to [answer, seconds]
var res := []             ## the referee's list
var ask_ := 0             ## which question this is
var board := {}           ## the big notice: {title, sub, keys, hot}
var board_y := .785
var wet_ := []            ## who is drinking right now: [seat, why, how many]
var wet_t := 0.0

# ---------- seats and glasses ----------
## Everyone behind the table, facing you.
func sit(far := 3.2, wide := 6.4, z := .8, big := 1.35) -> void:
	for i in S.size():
		var a := lerpf(-2.6, 2.6, i / (S.size() - 1.0)) if S.size() > 4 else [-2.6, -.95, .95, 2.6][i] as float
		put(S[i], sin(a) * wide, -cos(a) * far + z)
		S[i].merge({still = true, big = big, dx = -signf(S[i].x) * .5, dz = .6, sip_ = 0.0, quick = 0.0, hot = false}, true)
		S[i].g.mood = "idle"

## The usual seat for watching a table: close, and with room under it for the notice.
func close_up(w := 20.0, h := 11.6, aim_ := Vector3(0, 1.45, .7)) -> void:
	shoves = false
	jumps = false
	scene(w, h, 10.6, 17.2, aim_)
	tags = false

## Everybody starts on nothing, and every drink on the table counts up. Fewest wins.
var low := false
func stock() -> void:
	low = true
	for s in S: s.merge({score = 0, few = true, card = "", quick_ = 0.0, turns_ = 0, hits_ = 0, caught_ = 0}, true)

func table(c := "0fa39a", rim := "8a3a1a", w := 5.0, deep := .62, z := .4) -> Node3D:
	var g := Kit.grp(W, 0, 0, z)
	Kit.add(g, Kit.lathe([[0, 0], [w - .1, 0], [w, .2], [w - .1, .4], [0, .4]], 56), Kit.flat(rim), Vector3.ZERO, Vector3(1, 1, deep), {line = .003})
	Kit.add(g, Kit.lathe([[0, .41], [w - .4, .41]], 56), Kit.flat(c), Vector3.ZERO, Vector3(1, 1, deep), {line = 0.0})
	return g

func name_(s: Dictionary) -> String: return "You" if you(s) else s.p.name

## They drink, and you can see them do it.
func lose(l: Array, why: String, n := 1, secs := 1.9) -> void:
	for s in l:
		s.score += n
		s.g.pop(-9)
		s.sip_ = 1.0
		s.hot = true
	wet_ = l.map(func(s): return [s, why, n])
	wet_t = now
	if l.is_empty(): Dress.say(top, "Nobody this time")
	else: Dress.say(top, "+%d for %s" % [n, "you" if l.size() == 1 and you(l[0]) else l[0].p.name if l.size() == 1 else "%s and %s" % [l[0].p.name, l[1].p.name] if l.size() == 2 else "all of you" if l.size() == S.size() else "three of you" if l.size() == 3 else "%d of you" % l.size()])
	G.sfx("gulp" if l else "ding")
	if l.any(func(s): return s.p.human):
		G.sfx("lose")
		kick(.12)
	for s in l: G.buzz(s.p)
	await wait(secs if l else 1.1)
	wet_ = []
	for s in S: s.hot = false

## Everyone in order of score. Equal is a tie.
func wrap_up(last := "That's the last one!") -> void:
	live = false
	board = {}
	turn_ = -1
	Dress.say(top, last)
	G.sfx("drum")
	await wait(1.6)
	rank()

func rank() -> void:
	var o := S.duplicate()
	o.sort_custom(func(a, b): return (a.score < b.score if low else a.score > b.score) if a.score != b.score else a.p.slot < b.p.slot)
	finish(o)

# ---------- everybody answers at once ----------
## Who a bot plays for on this computer.
func bots() -> Array: return S.filter(func(s): return N.drives(s.p) and (not s.p.human or G.auto))

## Ask everyone together. `bot` waits as long as it likes and then calls say. Gives back [answer, seconds] for each seat.
## `miss` is what silence counts as. It closes as soon as everybody has answered, unless `full`.
func gather(most: float, bot: Callable, miss = null, full := false) -> Array:
	ask_ += 1
	res = []
	mine.clear()
	said.clear()
	got.clear()
	t0 = await N.meet("ask")
	most_ = most
	open_ = true
	for s in bots(): bot.call(s)
	while N.clock() < t0 + most and (full or res.is_empty()): await get_tree().process_frame
	open_ = false
	for s in S: if N.drives(s.p): say(s, unsaid(s, miss), true)
	var u := 0.0
	while res.is_empty():
		await get_tree().process_frame
		u += get_process_delta_time()
		if N.boss and u > .8 and res.is_empty(): _count(miss)
	for i in S.size(): S[i].quick_ = S[i].get("quick_", 0.0) + minf(res[i][1], most)
	return res

func say(s: Dictionary, v, late_ := false) -> void:
	if mine.has(s.p.slot) or not (open_ or late_): return
	mine[s.p.slot] = true
	if not late_:
		s.g.pop(5)
		if s.p.human: G.sfx("pick", 1.1)
	N.req("did", [ask_, s.p.slot, v, snappedf(N.clock() - t0, .001)])

func _count(miss = null) -> void: N.tell("res", [ask_, range(S.size()).map(func(i): return got.get(i, [miss, 99.0]))])

func allow(n: String, a: Array) -> bool:
	if n == "did":
		if a[0] != ask_ or got.has(int(a[1])) or not res.is_empty(): return false
		got[int(a[1])] = [a[2], a[3]]
		N.tell("in", [ask_, a[1]])
		if got.size() == S.size() or rush and a[2] != null and a[2] is int and a[2] >= 0: _count(-1 if rush else null)
		return false
	return super(n, a)

func on_ev(n: String, a: Array) -> void:
	super(n, a)
	if n == "res" and a[0] == ask_: res = a[1]
	elif n == "in" and a[0] == ask_: said[int(a[1])] = true

## What it counts as when somebody has not answered by the end.
func unsaid(_s: Dictionary, miss) -> Variant: return miss
var rush := false          ## the first real answer closes the question

## What a person has just pressed, or null. Asked on every frame while a question is open.
func heard(_s: Dictionary) -> Variant: return null

const WAYS := ["left", "right", "fwd", "back"]
func way(s: Dictionary) -> int:
	for i in 4: if pressed(s, WAYS[i]): return i
	return -1

func _process(dt: float) -> void:
	super(dt)
	if open_ and not swept(): for s in locals():
		if mine.has(s.p.slot) or G.auto: continue
		var v = heard(s)
		if v != null: say(s, v)
	for s in S:
		s.sip_ = maxf(0, s.get("sip_", 0.0) - dt)
		s.g.pouring = s.sip_ > .2

## Look at the table and find who is that way from here. -1 if nobody is.
func toward_(s: Dictionary, w: int) -> int:
	var v: Vector2 = [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN][w]
	var best := .3
	var to := -1
	for o in S:
		if o == s: continue
		var d := Vector2(o.x - s.x, (o.z - s.z) * 1.25).normalized().dot(v)
		if d > best:
			best = d
			to = o.p.slot
	return to

# ---------- dice ----------
const PIPS := {1: [[0, 0]], 2: [[-1, -1], [1, 1]], 3: [[-1, -1], [0, 0], [1, 1]], 4: [[-1, -1], [1, 1], [-1, 1], [1, -1]],
	5: [[-1, -1], [1, 1], [-1, 1], [1, -1], [0, 0]], 6: [[-1, -1], [1, 1], [-1, 1], [1, -1], [-1, 0], [1, 0]]}
## How a die must lie for each number to face up.
static func up_(v: int) -> Basis:
	match v:
		1: return Basis()
		2: return Basis(Vector3.RIGHT, -PI / 2)
		3: return Basis(Vector3.BACK, PI / 2)
		4: return Basis(Vector3.BACK, -PI / 2)
		5: return Basis(Vector3.RIGHT, PI / 2)
	return Basis(Vector3.RIGHT, PI)

static func die(par: Node, pos: Vector3, s := 1.0, c := "fff0d0", dot := "f03a22") -> Node3D:
	var n := Kit.grp(par, pos.x, pos.y, pos.z)
	n.scale = Vector3.ONE * s
	var b := Kit.grp(n)
	Kit.add(b, Kit.soft_cube(9.0), Kit.paint(c, "e2bf92" if c == "fff0d0" else Kit.col(c).darkened(.25).to_html(false)), Vector3.ZERO, .5, {line = .0034})
	for v in 6:
		var f := Kit.grp(b)
		f.basis = up_(v + 1).inverse()
		for q in PIPS[v + 1]: Kit.add(f, Kit.extrude(Kit.ell(.13 if v else .19, .13 if v else .19, 18), 0), Kit.flat(dot if v else "2a1024"), Vector3(q[0] * .26, .507, q[1] * .26), 1.0, {line = 0.0, rx = -PI / 2})
	n.set_meta("b", b)
	return n

## Throw a die from one place to another so that it lands on v. The top leans toward you a little, to be easy to read.
func throw_(n: Node3D, v: int, from: Vector3, to: Vector3, secs := .55) -> void:
	var b: Node3D = n.get_meta("b")
	var end := Quaternion(Basis(Vector3.RIGHT, .34) * Basis(Vector3.UP, randf_range(-.35, .35)) * up_(v))
	var axis := Vector3(randf_range(-1, 1), randf_range(-.4, .4), randf_range(-1, 1)).normalized()
	var turns := randf_range(9, 13)
	n.visible = true
	# how far its lowest corner hangs below its middle, whichever way up it is
	var hang := func(q: Quaternion) -> float:
		var m := Basis(q)
		return (absf(m.x.y) + absf(m.y.y) + absf(m.z.y)) * .52 * n.scale.y
	var ground_: float = to.y - hang.call(end)
	var f := func(k: float):
		if not is_instance_valid(n): return
		b.quaternion = Quaternion(axis, turns * pow(1 - k, 1.6)) * end
		n.position = from.lerp(to, 1 - pow(1 - k, 2)) + Vector3(0, absf(sin(sqrt(k) * PI * 2)) * 1.7 * (1 - k), 0)
		# no corner ever goes through the table
		n.position.y = maxf(n.position.y, ground_ + hang.call(b.quaternion))
	create_tween().tween_method(f, 0.0, 1.0, secs)

# ---------- picture ----------
## The big notice: what is happening, and what to press.
func notice(title_: String, sub := "", keys := [], hot := false) -> void: board = {title = title_, sub = sub, keys = keys, hot = hot}

func _notice() -> void:
	var keys_: Array = caps(board.keys) if board.keys else []
	var kw := 0.0
	for q in keys_: kw += UI.capw(q, 36) + (14 if kw else 0)
	var sub: String = board.sub
	var tw := maxf(UI.display().get_string_size(Words.t(board.title), HORIZONTAL_ALIGNMENT_LEFT, -1, 40).x, UI.body().get_string_size(Words.t(sub), HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x)
	var w := tw + 66 + (kw + 32 if keys_ else 0.0)
	var c := Vector2(ui.size.x / 2, ui.size.y * board_y)
	var h := 98.0 if sub else 68.0
	UI.cut(ui, Rect2(c - Vector2(w / 2, h / 2), Vector2(w, h)), Color("ffc53d") if board.hot else UI.CREAM, 1, 6)
	var x := c.x - w / 2 + 32
	UI.text(ui, board.title, Vector2(x, c.y - (15 if sub else 0)), 40, UI.INK, null, 0)
	if sub: UI.text(ui, sub, Vector2(x, c.y + 24), 22, UI.INK, UI.body(), 0)
	var kx := c.x + w / 2 - kw - 28
	for q in keys_: kx += UI.keycap(ui, q, Vector2(kx, c.y + (4 if board.hot and fmod(now, .3) < .15 else 0)), 36) + 14

## How long is left to answer, in the sign.
func clock_bar() -> void:
	if open_ and most_ > 0 and not practice: Dress.time(top, most_ - (N.clock() - t0), most_)

## A small tag over somebody's head.
func tag(s: Dictionary, t: String, c := UI.CREAM, up := 2.5) -> void:
	var a := at(spot(s) + Vector3(0, up * s.big, 0))
	# clear of the P1 and P2 markers
	if G.duo and s.p.human and up > 1.5: a.y = minf(a.y, at(spot(s) + Vector3(0, 1.95 * s.big, 0)).y - 62)
	var w := UI.body().get_string_size(Words.t(t), HORIZONTAL_ALIGNMENT_LEFT, -1, 21).x + 28
	a.x = clampf(a.x, w / 2 + 8, ui.size.x - w / 2 - 8)
	UI.cut(ui, Rect2(a.x - w / 2, a.y - 17, w, 34), c, s.p.slot, 4)
	UI.text(ui, t, a, 21, UI.INK, UI.body())

func arrow(s: Dictionary, c: Color) -> void:
	pointer(at(spot(s) + Vector3(0, 1.95 * s.big, 0)) + Vector2(0, sin(now * 6) * 3), s, c)

func extra() -> void:
	super()
	if phase != "play": return
	clock_bar()
	draw_on()
	if wet_: wet(wet_, wet_t)
	elif board: _notice()
	if turn_ >= 0 and wet_.is_empty(): arrow(S[turn_], G.colour(S[turn_].p))
	elif wet_.is_empty(): for s in locals(): arrow(s, G.colour(s.p))

## Whatever else this game draws on the glass.
func draw_on() -> void: pass

func skill01(lo: float, hi: float) -> float: return lerpf(lo, hi, skill())
