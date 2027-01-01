extends Table
## Rage Cage. Two balls, two cups, four players. Bounce your ball into your cup, and both go to the next player.
## If they are still trying with theirs, your cup is stacked onto it. That whole stack goes on to the player after
## them, and they drink one from the middle and start again with that single empty cup.
## Sink it on the ball's very first drop and it stops, so you can choose who gets it. Only the player
## right after you can ever be stacked. The middle runs down to the death cup. Whoever drinks that is out, the middle
## is set again with fewer cups, and it goes on until one player is left.
const TIME := 75.0       ## if a round goes on this long, whoever has the taller stack gets the death cup
var MIDDLE: int: ## cups round the death cup
	get: return int(tu("cups"))
var CHOOSE: float: ## seconds to choose
	get: return tu("choose")
var GAP: float: ## how long a pass takes
	get: return tu("pass")
const LIFT := .2         ## how much a stack grows with each cup
const STACK := .62       ## seconds until your cup is on theirs
const ONWARD := .95     ## and until the stack sets off again
var DRINK: float: ## and until the stacked player has emptied one from the middle and put it down
	get: return tu("drink")
var clock := 0.0
var turnn := [0, 2]      ## who has each ball
var tries := [0, 0]      ## goes so far with this ball
var since := [0.0, 0.0]  ## when each ball arrived
var homes := []          ## where each player's cup stands
var cs := [{}, {}]       ## the cup that goes with each ball: {n, node, path, till}. A tower grows as it is stacked
var ballsn := []
var mid := []            ## the cups left in the middle
var death: Node3D
var doomed := -1         ## who got the death cup
var gone := []           ## who is out, first out first
var spent := 0.0         ## how long this round has been going
var pickn := [{}, {}]    ## a ball waiting for its thrower to choose: {by, till}

func _ready() -> void:
	shoves = false
	jumps = false
	scene(24, 13.8, 12.5, 17, Vector3(0, 1.0, .3))
	tags = false
	_begin()

func _play() -> void:
	await deal()
	level()
	clock = 0
	tries = [0, 0]
	Places.yard(W, cam)
	Kit.add(W, Kit.lathe([[0, 0], [5.6, 0], [5.75, .25], [5.6, .5], [0, .5]], 56), Kit.flat("8a3a1a"), Vector3(0, 0, .5), Vector3(1, 1, .58), {line = .003})
	Kit.add(W, Kit.lathe([[0, .51], [5.3, .51]], 56), Kit.flat("8f1030"), Vector3(0, 0, .5), Vector3(1, 1, .58), {line = 0.0})
	Kit.add(W, Kit.lathe([[1.95, .52], [2.08, .52]], 56), Kit.flat("ffb81c"), Vector3(0, 0, .5), Vector3(1, 1, .58), {line = 0.0})
	gone.clear()
	death = null
	mid.clear()
	_middle(MIDDLE)
	homes.clear()
	for i in 4:
		var a := _angle(i)
		put(S[i], cos(a) * 6.9, .5 + sin(a) * 4.0)
		S[i].merge({still = true, score = 0, stack = 0, card = "", sent = 0, big = 1.3, pick = 1, go_ = 0.0, off = Vector3.ZERO, dx = -signf(cos(a)) * .6, dz = .5, next = 0.0}, true)
		S[i].g.mood = "idle"
		homes.append(Vector3(cos(a) * 3.9, .52, .5 + sin(a) * 2.2))
	ballsn = [Kit.grp(W), Kit.grp(W)]
	for b in ballsn: Kit.add(b, Kit.ball(), Kit.flat("ffffff"), Vector3.ZERO, .2, {line = .003})
	cs = [{}, {}]
	var run_ := W
	while true:
		# two balls, always with two different players
		var in_: Array = _in()
		var k: int = await N.agree("first%d" % gone.size(), randi() % in_.size())
		if W != run_: return
		turnn = [in_[k].p.slot, in_[(k + in_.size() / 2) % in_.size()].p.slot]
		tries = [0, 0]
		pickn = [{}, {}]
		since = [0.0, 0.0]
		for b in 2:
			cs[b] = {n = 1, node = cs[b].get("node"), till = -9.0, path = []}
			_cups(b, 1)
		await countdown("Press as the ball drops in" if gone.is_empty() else "%d left" % in_.size())
		var t: float = N.clock()
		since = [t, t]
		spent = 0.0
		for s in S: s.next = t + randf_range(.5, 1.0)
		live = true
		while live: await get_tree().process_frame
		phase = "wait"
		G.sfx("go", .7)
		Dress.say(top, "Death cup!")
		await wait(1.0)
		var d: Dictionary = S[doomed]
		d.g.mood = "sad"
		d.g.pouring = true
		G.sfx("gulp")
		await wait(.8)
		if W != run_: return
		d.g.pouring = false
		gone.append(d)
		d.card = "Out"
		for s in _in(): s.score += 1
		Dress.say(top, "You're out!" if you(d) else "%s is out!" % d.p.name)
		G.sfx("sad")
		var tw := create_tween()
		tw.tween_property(death, "scale", Vector3.ONE * .02, .25)
		await wait(1.5)
		if W != run_: return
		if _in().size() < 2: break
		await _shuffle_up(d)
		if W != run_: return
		await N.meet("out%d" % gone.size())
		if W != run_: return
		# set the table again, with fewer in the middle each time
		_middle(maxi(1, ceili(MIDDLE * (.55 if gone.size() == 1 else .3))))
		G.sfx("deal")
	var o := _in()
	for i in gone.size(): o.append(gone[-1 - i])
	finish(o)

## Where somebody sits: clockwise round the table, seat by seat, with you at the front. Four make a square, three a
## triangle, and two face each other.
func _angle(i: int) -> float:
	var l := _in()
	var n := l.size()
	var mine_: int = maxi(0, l.find(me))
	var k := posmod(l.find(S[i]) - mine_, n)
	return [0.0, 0.0, PI, PI * 5 / 6, PI * 3 / 4][n] + k * TAU / n

## Somebody is out: they go and stand by the fence, and everybody else spreads out round the table.
func _shuffle_up(d: Dictionary) -> void:
	for b in 2: if is_instance_valid(cs[b].get("node")): cs[b].node.visible = false
	for b in ballsn: b.visible = false
	var go_ := {}
	for s in _in():
		var a := _angle(s.p.slot)
		go_[s.p.slot] = Vector2(cos(a) * 6.9, .5 + sin(a) * 4.0)
		# at the back of a triangle the cup stands to one side, or it would hide them
		homes[s.p.slot] = Vector3(cos(a) * 3.9 if absf(cos(a)) > .3 else 1.75, .52, .5 + sin(a) * (2.2 if absf(cos(a)) > .3 else 1.75))
		s.dx = -signf(roundf(cos(a) * 10)) * .6
	# a line of them along the fence, first one out on the left
	go_[d.p.slot] = Vector2([-3.1, 3.1, 0.0][gone.size() - 1], -6.3)
	d.big = 1.0
	d.dx = .1
	var from := {}
	for i in go_: from[i] = Vector2(S[i].x, S[i].z)
	G.sfx("whoosh")
	var walk := func(u: float) -> void:
		for i in go_:
			var s: Dictionary = S[i]
			var p: Vector2 = from[i].lerp(go_[i], u)
			# round the outside of the table, never through it
			var v := Vector2(p.x / 6.9, (p.y - .5) / 4.0)
			if v.length() < 1: v = v.normalized() if v.length() > .01 else Vector2(0, -1)
			s.x = v.x * 6.9
			s.z = .5 + v.y * 4.0
			s.y = absf(sin(u * PI * 3)) * .35 * (1 - u)
	var tw := create_tween()
	tw.tween_method(walk, 0.0, 1.0, .75).set_trans(Tween.TRANS_SINE)
	await tw.finished
	for i in go_: put(S[i], go_[i].x, go_[i].y)
	for b in ballsn: b.visible = true

func _in() -> Array: return S.filter(func(s): return s not in gone)

## How many seats round to the next player who is still in.
func _next(slot: int) -> int:
	for i in [1, 2, 3]: if S[(slot + i) % 4] not in gone: return i
	return 1

## Everyone this ball may go to.
func _open(by: int, b: int) -> Array: return [1, 2, 3].filter(func(i): return _may(by, b, i))

func _middle(n: int) -> void:
	for c in mid: if is_instance_valid(c): c.queue_free()
	mid.clear()
	if is_instance_valid(death): death.queue_free()
	doomed = -1
	for i in n:
		var a := i * TAU / n + .2
		mid.append(Props.party_cup(W, Vector3(cos(a) * 1.42, .52, .5 + sin(a) * 1.02), .56, "tomato", .7))
	death = Props.party_cup(W, Vector3(0, .52, .5), 1.18, "plum", .8, "8fe04a")
	Kit.paper(death, Kit.ell(.2, .19, 20), "fff0d0", Vector3(0, .58, .52))
	Kit.paper(death, Kit.rrect(.2, .16, .04), "fff0d0", Vector3(0, .42, .51))
	for x in [-.075, .075]: Kit.paper(death, Kit.ell(.05, .06, 12), Kit.INK, Vector3(x, .57, .54))

## The order somebody went out in is the order. There are no ties.
func tied(_a: Dictionary, _b: Dictionary) -> bool: return false

## So many cups, one inside the other. Every other one is orange, so you can count them.
func _cups(b: int, n: int) -> void:
	var c: Dictionary = cs[b]
	if is_instance_valid(c.node): c.node.queue_free()
	c.n = n
	c.node = Kit.grp(W)
	for k in n: Props.party_cup(c.node, Vector3(0, k * LIFT, 0), 1.0, "orange" if k % 2 else "tomato", 0)
	c.node.position = homes[turnn[b]]

func _top(b: int) -> float: return 1.05 + (cs[b].n - 1) * LIFT

## Nothing can be pressed while a cup is on its way.
func _moving(b: int) -> bool: return N.clock() < cs[b].till

## Whoever is stacking leans right in to do it.
func spot(s: Dictionary) -> Vector3: return super(s) + s.get("off", Vector3.ZERO)

## The ball bobs over your cup. Press when it is at the bottom: the window shrinks as the stack grows.
func beat_(b: int) -> float: return fposmod(_beats(b), 1.0)
## Bounces since it landed. Some are long and some are short, so you have to watch it, not count.
func _beats(b: int) -> float:
	var u: float = (N.clock() - since[b]) / _pace(b)
	var f: float = cs[b].n * 1.7 + turnn[b] * 2.3 + b
	return u + .16 * tu("wobble") * (sin(u * 2.6 + f) - sin(f))
func _pace(b: int) -> float: return (.86 - minf(minf(.34 * maxf(1, tu("ramp")), .6), (.05 * (cs[b].n - 1) + .004 * clock) * tu("ramp"))) / tu("speed")
## How far either side of the drop still counts. Every cup on the stack takes a slice off it.
func _width(b: int) -> float: return maxf(.034, .078 * pow(.86, (cs[b].n - 1) * tu("ramp"))) * tu("window")
func _good(b: int) -> bool: return absf(beat_(b) - .5) < _width(b)

## Still on the very first drop, with nothing missed? One extra bounce and the choice is gone.
func _first(b: int) -> bool: return tries[b] == 0 and _beats(b) < 1.0 and _open(turnn[b], b).size() > 1

## May this ball go that many seats on? Only the next player along can be caught holding the other one.
func _may(by: int, b: int, to: int) -> bool: return S[(by + to) % 4] not in gone and (to == _next(by) or (by + to) % 4 != turnn[1 - b])

func _mine_ball(slot: int) -> int:
	for b in 2: if turnn[b] == slot and not _moving(b) and pickn[b].is_empty(): return b
	return -1

func _try(s: Dictionary) -> void:
	var b := _mine_ball(s.p.slot)
	if b < 0 or N.clock() < s.next: return
	if _good(b):
		s.next = N.clock() + .3
		ask("in%d" % s.p.slot, "in", [s.p.slot, b, _first(b)])
	else:
		s.next = N.clock() + tu("miss")
		s.g.pop(-5)
		N.req("miss", [s.p.slot, b])
		if s.p.human: G.sfx("lose", 1.5)

func tick() -> void:
	if not live: return
	clock += STEP
	spent += STEP
	if N.clock() > said: Dress.say(top, "Only the death cup is left!" if mid.is_empty() else "")
	# whoever got it first time chooses. Dither and it goes to the player on the left
	for b in 2:
		if not pickn[b]: continue
		var s: Dictionary = S[pickn[b].by]
		if not _may(s.p.slot, b, s.pick): s.pick = _next(s.p.slot)
		if not s.p.human or G.auto:
			if N.drives(s.p) and N.clock() > pickn[b].bot: _choose(s, b, _bot_pick(s, b))
		elif N.clock() > pickn[b].till: _choose(s, b, s.pick)
	for s in S:
		if s.p.human and not G.auto or not N.drives(s.p): continue
		var b := _mine_ball(s.p.slot)
		if b < 0:
			s.wait_ = 0.0
			continue
		# now and then a bot is ready for the very first drop
		if s.get("wait_", 0.0) == 0: s.sharp = randf() < .12 + .28 * skill()
		s.wait_ = s.get("wait_", 0.0) + STEP
		if s.wait_ < (.25 if s.sharp else .6): continue
		var off := absf(beat_(b) - .5)
		# press near the drop, sometimes early
		if off < _width(b) + lerpf(.1, .02, skill()) and randf() < STEP * 6:
			_try(s)
	if N.boss and spent >= TIME and not _moving(0) and not _moving(1): N.tell("end", [turnn[1 if cs[1].n > cs[0].n else 0]])

func _process(dt: float) -> void:
	if live and not G.auto and not G._pause:
		for s in locals():
			var b := _picking(s)
			if b >= 0:
				for q in [["left", Vector2(-1, 0)], ["right", Vector2(1, 0)], ["fwd", Vector2(0, -1)], ["back", Vector2(0, 1)]]: if pressed(s, q[0]): _point(s, q[1])
			if tapped(s):
				if b < 0: _try(s)
				elif N.clock() > pickn[b].from: _choose(s, b, s.pick)
	super(dt)
	if not W or ballsn.is_empty() or not is_instance_valid(ballsn[0]): return
	for s in S:
		if not s.has("go_"): continue
		# lean in, set the cup down, and back again
		var u: float = (N.clock() - s.go_) / STACK
		s.off = s.get("to_", Vector3.ZERO) * sin(clampf(u, 0, 1) * PI) if u < 1 else Vector3.ZERO
	for b in 2:
		var c: Dictionary = cs[b]
		if not is_instance_valid(c.get("node")): continue
		var now_: float = N.clock()
		var at_: Vector3 = c.path[0][2] if c.path else homes[turnn[b]]
		# where the cup is along its way: a list of [from when, until when, from, to, how high it is lifted]
		for q in c.path:
			if now_ < q[0]: break
			var k := smoothstep(0, 1, clampf((now_ - q[0]) / (q[1] - q[0]), 0, 1))
			at_ = q[2].lerp(q[3], k) + Vector3(0, sin(k * PI) * q[4], 0)
		c.node.position = at_
		if pickn[b]: ballsn[b].position = at_ + Vector3(0, _top(b) + .9 + sin((now_ - pickn[b].from) * 7) * .12, 0)
		elif now_ < c.till: ballsn[b].position = at_ + Vector3(0, _top(b) + (.75 + sin(now_ * 6) * .06 if c.get("held", false) else -.12), 0)
		else: ballsn[b].position = at_ + Vector3(0, _top(b) + .1 + 1.6 * absf(cos(beat_(b) * PI)), 0)

## Stack the next player if they can be stacked, otherwise anyone who is free.
func _bot_pick(s: Dictionary, b: int) -> int:
	var n := _next(s.p.slot)
	if (s.p.slot + n) % 4 == turnn[1 - b] and randf() < .5 + .4 * skill(): return n
	return _open(s.p.slot, b).pick_random()

func _picking(s: Dictionary) -> int:
	for b in 2: if pickn[b] and pickn[b].by == s.p.slot: return b
	return -1

## Point at a rival by where they are sitting, not by counting round the table.
func _point(s: Dictionary, d: Vector2) -> void:
	var best := -1.0
	var from: Dictionary = S[(s.p.slot + s.pick) % 4]
	var to: int = s.pick
	for i in [1, 2, 3]:
		var o: Dictionary = S[(s.p.slot + i) % 4]
		if o == from or not _may(s.p.slot, _picking(s), i): continue
		var v := Vector2(o.x - from.x, o.z - from.z).normalized()
		if v.dot(d) > maxf(.35, best):
			best = v.dot(d)
			to = i
	if to != s.pick:
		s.pick = to
		G.sfx("blip")

func _choose(s: Dictionary, b: int, to: int) -> void: ask("pick%d" % b, "pick", [s.p.slot, b, to])

func allow(n: String, a: Array) -> bool:
	match n:
		"in":
			if not live or turnn[a[1]] != a[0] or _moving(a[1]) or pickn[a[1]]: return false
			if a[2] and tries[a[1]] == 0: N.tell("first", [a[0], a[1]])
			else: _pass_on(a[0], a[1], _next(a[0]))
			return false
		"pick":
			if live and pickn[a[1]] and pickn[a[1]].by == a[0]: _pass_on(a[0], a[1], a[2])
			return false
		"miss": return live and turnn[a[1]] == a[0]
	return super(n, a)

## Host: the ball goes on. If the other ball is already there, they are caught.
func _pass_on(by: int, b: int, step_: int) -> void:
	if not _may(by, b, step_): step_ = _next(by)    # somebody else got a ball while they were choosing
	var to := (by + step_) % 4
	N.tell("caught" if to == turnn[1 - b] else "pass", [by, b, to])

## The ball and its cup go to somebody, leaving at `go`.
func _send(b: int, to: int, go: float) -> void:
	pickn[b] = {}
	cs[b].path.append([go, go + GAP, homes[turnn[b]], homes[to], 1.5])
	cs[b].till = go + GAP
	turnn[b] = to
	tries[b] = 0
	since[b] = go + GAP
	S[to].wait_ = 0.0

var said := 0.0          ## the sign over the table is busy telling you who stacked whom

## Your cup goes on theirs, the whole stack goes on to the next player, and they drink one to get a cup of their own.
func _stack(by: Dictionary, o: Dictionary, b: int) -> void:
	var run_ := W
	var t: float = N.clock()
	var q := 1 - b
	var here: Vector3 = homes[o.p.slot]
	var mine_: int = cs[b].n
	var both: int = mine_ + cs[q].n
	var last := doomed >= 0
	pickn[b] = {}
	pickn[q] = {}
	for k in 2: cs[k].merge({till = t + 60, held = k == q}, true)
	# one: they carry it over and put it on top
	by.go_ = t
	by.to_ = (Vector3(o.x, 0, o.z) - Vector3(by.x, 0, by.z)).limit_length(1.7)
	cs[b].path = [[t + .1, t + STACK, homes[by.p.slot], here + Vector3(0, cs[q].n * LIFT, 0), 1.5]]
	Dress.say(top, "%s stack%s %s!" % ["You" if you(by) else by.p.name, "" if you(by) else "s", "you" if you(o) else o.p.name])
	said = t + 1.9
	await wait(STACK)
	if W != run_: return
	_cups(b, both)
	turnn[b] = o.p.slot
	cs[b].path = []
	cs[q].node.visible = false
	cs[b].node.position = here
	Fx.ring(W, here + Vector3(0, .06, 0), "fff0d0", 1.7)
	pop("Stacked!", o.x, o.z + .1, Color("ff8d74"), .1)
	G.sfx("pong", .7)
	G.sfx("lose", .8)
	o.g.pop(-10)
	if o.p.human: kick(.25)
	if last: return
	# two: the stack leaves them. They hold on to their own ball
	var to: int = (o.p.slot + _next(o.p.slot)) % 4
	_send(b, to, t + ONWARD)
	# three: one from the middle, down in one, and the empty cup is theirs
	var c: Node3D = mid.pop_back()
	var side := -signf(o.x) if o.x else 1.0
	var tw := c.create_tween()
	tw.tween_interval(.2)
	tw.tween_property(c, "position", Vector3(o.x + side * .95, 1.75, o.z + .7), .4).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.parallel().tween_property(c, "scale", Vector3.ONE * .85, .4)
	tw.tween_property(c, "rotation:z", side * 1.25, .16)
	tw.tween_interval(.36)
	tw.tween_property(c, "rotation:z", 0.0, .14)
	tw.parallel().tween_property(c, "position", here, .24).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(c, "scale", Vector3.ONE, .24)
	await wait(.62)
	if W != run_: return
	o.g.pouring = true
	G.sfx("gulp")
	await wait(.5)
	if W != run_: return
	o.g.pouring = false
	c.get_child(0).queue_free()
	Props.party_cup(c, Vector3.ZERO, 1.0, "tomato", 0)
	await wait(maxf(.01, t + DRINK - .15 - N.clock()))
	if W != run_: return
	c.queue_free()
	turnn[q] = o.p.slot
	_cups(q, 1)
	cs[q].merge({path = [], till = t + DRINK, held = false}, true)
	tries[q] = 0
	since[q] = t + DRINK
	o.wait_ = 0.0
	o.g.pop(6)
	G.sfx("rim", .8)

func on_ev(n: String, a: Array) -> void:
	super(n, a)
	match n:
		"first":
			var s: Dictionary = S[a[0]]
			var t: float = N.clock()
			pickn[a[1]] = {by = a[0], from = t + .12, till = t + CHOOSE, bot = t + randf_range(.7, 1.2)}
			s.g.pop(8)
			G.sfx("ding", 1.2)
			pop("First drop!", s.x, s.z, Color("9ff0c8"), -.6)
			s.pick = _next(a[0])
			if s.p.human: s.next = t + .2
		"miss":
			tries[a[1]] += 1
			G.sfx("tick", .8)
		"pass", "caught":
			var s: Dictionary = S[a[0]]
			s.sent += 1
			s.g.pop(7)
			G.sfx("pong")
			if n == "pass":
				cs[a[1]].path = []
				_send(a[1], a[2], N.clock())
				return
			var o: Dictionary = S[a[2]]
			o.stack += 1
			o.card = "%d cup%s drunk" % [o.stack, "" if o.stack == 1 else "s"]
			if mid.is_empty():
				doomed = a[2]
				var tw0 := create_tween()
				tw0.tween_interval(STACK)
				tw0.tween_property(death, "position", Vector3(o.x * .62, 3.0, .5 + (o.z - .5) * .62), .5).set_ease(Tween.EASE_OUT)
			_stack(s, o, a[1])
			if doomed >= 0:
				G.sfx("drum")
				live = false
		"end":
			if not live: return
			doomed = a[0]
			var o: Dictionary = S[doomed]
			create_tween().tween_property(death, "position", Vector3(o.x * .62, 3.0, .5 + (o.z - .5) * .62), .5).set_ease(Tween.EASE_OUT)
			live = false

func extra() -> void:
	if phase in ["count", "play", "wait"]: for s in gone:
		var c := at(spot(s) + Vector3(0, 2.5, 0))
		UI.cut(ui, Rect2(c.x - 34, c.y - 18, 68, 36), UI.CREAM, s.p.slot, 4)
		UI.text(ui, "Out", c, 23, UI.INK)
	if phase != "play" or not live: return
	var low := ""
	# how tall it has got, beside any stack
	for b in 2: if cs[b].n > 1 and is_instance_valid(cs[b].node) and cs[b].node.visible: UI.big(ui, "%d" % cs[b].n, at(cs[b].node.position + Vector3(.95, .5, 0)), 40, Color("ffd84a"), Color("8f1030"))
	for s in locals():
		var i: int = s.p.slot
		var have := _mine_ball(i)
		if have >= 0:
			var c := at(homes[i] + Vector3(0, .5, 0))
			# the ring closes as the ball drops. Press when it meets the cup
			var off := absf(beat_(have) - .5) * 2
			ui.draw_arc(c, 62, 0, TAU, 48, UI.INK, 12, true)
			ui.draw_arc(c, 62, 0, TAU, 48, Color("9ff0c8") if _good(have) else UI.CREAM, 6, true)
			ui.draw_arc(c, 62 + 90 * off, 0, TAU, 48, Color("ffb81c"), 5, true)
			if low == "": low = "Sink it on this drop and you pick who gets it" if _first(have) else "Too late to pick. Sink it!" if tries[have] == 0 else "Again!"
		var b := _picking(s)
		if b >= 0: _ask_who(s, b)
	if low != "" and locals().all(func(s): return _picking(s) < 0): tip(low)

func _ask_who(s: Dictionary, b: int) -> void:
	# everyone else dims, and the one you are pointing at is unmistakable
	var slot: int = s.p.slot
	var secs := maxf(0, pickn[b].till - N.clock())
	for i in [1, 2, 3]:
		var o: Dictionary = S[(slot + i) % 4]
		if o in gone: continue
		var c := at(spot(o) + Vector3(0, 1.0, 0))
		var on_: bool = i == s.pick
		if not _may(slot, b, i):
			UI.text(ui, "Has a ball", c, 22, UI.CREAM)
			continue
		ui.draw_arc(c, 76 if on_ else 58, 0, TAU, 48, UI.INK, 16 if on_ else 9, true)
		ui.draw_arc(c, 76 if on_ else 58, 0, TAU, 48, Color("ffc53d") if on_ else Color(UI.CREAM, .7), 9 if on_ else 4, true)
		if on_:
			var from := at(ballsn[b].position)
			var d := (c - from).normalized()
			ui.draw_line(from + d * 26, c - d * 100, UI.INK, 15, true)
			ui.draw_line(from + d * 26, c - d * 100, Color("ffc53d"), 8, true)
			var h := c - d * 84
			var n := Vector2(-d.y, d.x)
			ui.draw_colored_polygon(PackedVector2Array([h, h - d * 34 + n * 24, h - d * 34 - n * 24]), UI.INK)
			ui.draw_colored_polygon(PackedVector2Array([h - d * 6, h - d * 29 + n * 16, h - d * 29 - n * 16]), Color("ffc53d"))
	var w := 620.0
	var q := Vector2(ui.size.x / 2, ui.size.y * .235)
	for o in locals():
		if o == s: break
		if _picking(o) >= 0: q.y += 76
	UI.cut(ui, Rect2(q - Vector2(w / 2, 32), Vector2(w, 64)), Color("ffb81c"), 1, 6)
	var them: Dictionary = S[(slot + s.pick) % 4]
	var say := ("Stack %s?" if them.p.slot == turnn[1 - b] else "Who gets it?  %s") % them.p.name
	if G.duo: say = "%s: " % s.p.name + say
	UI.text(ui, say, q - Vector2(0, 4), UI.fit(say, 38, w - 50), UI.INK)
	ui.draw_rect(Rect2(q + Vector2(-w / 2 + 24, 20), Vector2((w - 48) * secs / CHOOSE, 5)), Color("8f1030"))
