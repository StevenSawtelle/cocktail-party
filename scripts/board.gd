extends Node3D
## The board game. Roll, hop round the board, and buy the golden shaker.
## One press rolls. Everything you pass happens as you pass it; nothing asks you to time a button.
## The camera has one angle and three distances: the whole board, whoever's turn it is, and a fork.
signal chosen(i: int)

const PRICE := 12
const ITEMS := {
	double = {name = "Double shot", cost = 5, about = "Roll two dice"},
	spill = {name = "Banana peel", cost = 5, about = "Drop it. Whoever slips pays you 5"},
	cab = {name = "Taxi", cost = 10, about = "Ride to the space before a shaker"},
	brolly = {name = "Umbrella", cost = 4, about = "The next disaster misses you"},
	pick = {name = "Sticky fingers", cost = 6, about = "Take 6 tips from anybody"},
}
static func map_of(id: String) -> GDScript: return Lounge if id == "star" else Pool if id == "pool" else Train if id == "train" else Airport

var B: GDScript = map_of(G.board)     ## the map and its scenery
var st := {}             ## what the board itself remembers from round to round
var world: Node3D
var cam: Camera3D
var ui: Control
var guide := {}          ## {from, n, via}: the way ahead of whoever is moving
var shop_ := []          ## what is on the counter while somebody is buying
var g := []
var die: Node3D
var num := ""            ## the steps left, over whoever is walking
var landed := -1.0       ## how long the die has been down, or -1 while it is in the air
var rolled := 1
const SIDES := [Vector3.ZERO, Vector3(0, PI / 2, 0), Vector3(-PI / 2, 0, 0), Vector3(PI / 2, 0, 0), Vector3(0, -PI / 2, 0), Vector3(0, PI, 0)]  ## where 1 to 6 sit. Opposite sides add up to seven
var pot := 3             ## what is in the register
const FULL := 12         ## and when it pays out
const FEE := 3
var prizes := []         ## the golden shakers: {at, node, shine, halo, fly}
var feet := []           ## a patch of shade for each of them, that stays on the floor
var parts := {}
var traps := {}          ## space: {who, node}
var about := []          ## small print for each choice
var mini_bag := []
var active := -1
var title := ""
var hint := ""
var pops := []
var btns: Array[Btn] = []
var round_no := 1
var t := 0.0
var intro := false       ## the opening: no score cards yet
var rolling := -1        ## whose die is spinning
var spin := 0.0
var purse := [5.0, 5.0, 5.0, 5.0, 5.0, 5.0, 5.0, 5.0]   ## the tips shown on the cards, counting up to the real number
var bump := [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]    ## a card that has just changed jumps a little
var pick_ := -1          ## the card being pointed at
var deal_ := {}          ## the big card in the middle: a coaster turning over, or the next mini game
const SIZE := .96

func _ready() -> void:
	set_meta("pausable", true)
	world = Kit.grp(self)
	parts = B.build(world)
	st = B.fresh()
	cam = Camera3D.new()
	cam.fov = 30
	cam.near = 5.0
	cam.far = 300.0
	world.add_child(cam)
	cam.make_current()
	Garnish.shade = false
	for i in G.players.size():
		g.append(Garnish.make(world, G.players[i].ch, Vector3.ZERO, SIZE))
		feet.append(Kit.add(world, Kit.lathe([[1, 0], [0, 0]], 28), Kit.flat(Kit.INK, .34, 1), Vector3.ZERO, Vector3(.66, 1, .34), {line = 0.0}))
	Garnish.shade = true
	for i in G.players.size():
		g[i].position = _stand(i)
		# leaning back a touch, so they face a camera that looks down
		g[i].rotation.x = -.26
		purse[i] = G.players[i].tips
	die = Kit.grp(world)
	# a chunky red casino die, cream pips, soft corners. All six sides are real
	Kit.add(die, Kit.soft_cube(), Kit.paint("f03a22", "a81c2c"), Vector3.ZERO, .8, {line = .003})
	var P := {1: [[0, 0]], 2: [[-1, 1], [1, -1]], 3: [[-1, 1], [0, 0], [1, -1]], 4: [[-1, 1], [1, 1], [-1, -1], [1, -1]], 5: [[-1, 1], [1, 1], [0, 0], [-1, -1], [1, -1]],
		6: [[-1, 1], [-1, 0], [-1, -1], [1, 1], [1, 0], [1, -1]]}
	for k in 6:
		var f := Kit.grp(die)
		f.rotation = SIDES[k]
		for q in P[k + 1]: Kit.paper(f, Kit.ell(.155, .155, 18), "fff0d0", Vector3(q[0] * .39, q[1] * .39, .815))
	die.visible = false
	for k in 2: prizes.append(_shaker())
	for k in 2: _place(k, B.FIRST[0][k])
	_till()
	B.begin(1, parts, st.duplicate())
	ui = UI.layer(self)
	ui.draw.connect(_paint)
	_tools()
	_wide()
	see = want
	_cam(0)
	_run()

## A golden shaker over a sunburst, so it can be found from the other end of the board.
func _shaker() -> Dictionary:
	var n := Kit.grp(world)
	var shine := Kit.grp(n)
	Dress.shaker(shine, Vector3.ZERO, 1.25)
	shine.rotation.x = -.3
	var halo := Kit.grp(n, 0, .0695, 0)   # over the road, under the line round the space
	Kit.add(halo, Kit.extrude(Kit.star(14, 2.75, 2.15), 0), Kit.flat(Kit.INK), Vector3.ZERO, 1.05, {line = 0.0, rx = -PI / 2})
	Kit.add(halo, Kit.extrude(Kit.star(14, 2.75, 2.15), 0), Kit.flat("ffe14a"), Vector3(0, .0065, 0), 1.0, {line = 0.0, rx = -PI / 2})
	return {at = -1, node = n, shine = shine, halo = halo, fly = false}

func at_prize(id: int) -> int:
	for k in 2: if prizes[k].at == id: return k
	return -1
## How far that space is from the closer shaker, and which one that is.
func far(id: int) -> int: return prizes.map(func(q): return B.steps(id, q.at)).min()
func gap(i: int) -> int: return far(G.players[i].pos)
func near(i: int) -> int:
	var a: int = G.players[i].pos
	return prizes[0].at if B.steps(a, prizes[0].at) <= B.steps(a, prizes[1].at) else prizes[1].at

## Turned so that side n looks straight at you, tipped just enough to see it is a cube.
func _show(n: int) -> Quaternion:
	return (cam.basis.orthonormalized() * Basis.from_euler(Vector3(.17, -.2, 0)) * Basis.from_euler(SIDES[n - 1]).inverse()).get_rotation_quaternion()

func _stand(i: int) -> Vector3:
	var here := []
	for k in G.players.size(): if G.players[k].pos == G.players[i].pos: here.append(k)
	var o := Vector3.ZERO
	if here.size() > 4:
		# a real crowd: rows, the one whose go it is in front
		if active in here: here.erase(active)
		var j := here.find(i)
		if j < 0: o = Vector3(0, 0, 1.2)
		else:
			var front := here.size() / 2
			var row := 0 if j < front else 1
			var many := front if row == 0 else here.size() - front
			o = Vector3(((j if row == 0 else j - front) - (many - 1) / 2.0) * minf(1.05, 3.5 / many) + (.22 if row else 0.0), 0, .15 if row == 0 else -1.0)
	# everybody fits on the one space: whoever is up stands at the front, the rest behind
	elif here.size() > 1:
		if active in here:
			here.erase(active)
			o = Vector3(0, 0, .8) if i == active else Vector3((here.find(i) - (here.size() - 1) / 2.0) * [0, 0, 1.9, 1.15][here.size()], 0, -.55)
			if here.size() == 1 and i != active: o.x = -.85
			if here.size() == 1 and i == active: o.x = .5
		else: o = Vector3((here.find(i) - (here.size() - 1) / 2.0) * [0, 0, 1.6, 1.15, .8][here.size()], 0, -.5 + 1.1 * (here.find(i) % 2))
	if B.kind(G.players[i].pos) == "S": o *= 1.45
	return B.pos(G.players[i].pos) + o + Vector3(0, TOP, 0)
const TOP := .57         ## the top of a space, above the floor it is on

func _place(k: int, id: int) -> void:
	var q: Dictionary = prizes[k]
	q.at = id
	q.node.position = B.pos(id)
	q.node.visible = true
	# on a narrow shelf the star is smaller, so it stays on it
	q.halo.scale = Vector3(.78, 1, .78) if B == Train and id == 26 else Vector3.ONE
	q.halo.visible = true
	q.fly = false
	create_tween().tween_property(q.node, "scale", Vector3.ONE, .5).from(Vector3.ONE * .05).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func wait(s: float) -> void:
	var w := create_tween()
	w.tween_interval(s)
	await w.finished

## Rivals played by the computer do not dawdle.
func beat(i: int, s: float) -> void: await wait(s if G.players[i].owner else s * .6)

func _say(a: String, b := "") -> void:
	title = a
	hint = b

## Good news is in the colour of whoever it happened to.
func _pop(i: int, s: String, c = null) -> void:
	if c == null: c = G.loud(G.players[i])
	pops.append({i = i, s = s, c = c, t = 0.0, n = pops.filter(func(q): return q.i == i and q.t < .9).size()})
	bump[i] = 1.0

# ---------- the camera ----------
const PITCH := .7       ## it always looks down at the same angle
const NEAR := 31.0       ## somebody's turn
const FORK := 40.0       ## which way?
var see := Vector4.ZERO  ## where it is looking, and from how far
var want := Vector4.ZERO
var gone := Vector4.ZERO ## how fast it is moving

func _see(p: Vector3, d: float) -> void: want = Vector4(p.x, p.y, p.z, d)
func _look(p: Vector3, d: float) -> void: _see(p, d)

func _wide() -> void: _see(B.WIDE[0], B.WIDE[1])

func _follow(i: int, d := NEAR) -> void: _see(B.pos(G.players[i].pos), d)

func _crowd() -> Vector3:
	var c := Vector3.ZERO
	for i in G.players.size(): c += _stand(i) / G.players.size()
	return c

## Glides to where it is wanted and settles there without ever overshooting or changing its mind halfway.
func _cam(dt: float) -> void:
	if ended:
		var v_ := get_viewport().get_visible_rect().size
		cam.position = Vector3(0, .6, 18 + AWAY) + Vector3(0, 1.4, 35.5) * maxf(1.0, 1.6 / (v_.x / v_.y))
		cam.look_at(Vector3(0, -1.6, 18 + AWAY))
		return
	if dt > 0:
		var w := 2 / .5
		var x := w * dt
		var e := 1 / (1 + x + .48 * x * x + .235 * x * x * x)
		var off := see - want
		var j := (gone + off * w) * dt
		gone = (gone - j * w) * e
		see = want + (off + j) * e
	var v := get_viewport().get_visible_rect().size
	var d := see.w * maxf(1.0, 1.7 / (v.x / v.y))
	# the cards cover the foot of the picture, so look a little nearer than the middle
	var f := Vector3(see.x, see.y, see.z + d * .035)
	cam.position = f + Vector3(0, sin(PITCH), cos(PITCH)) * d
	cam.rotation = Vector3(-PITCH, 0, 0)

# ---------- the game ----------
func _run() -> void:
	if G.has_meta("still"): return      # only for taking pictures of it
	var from_ := 0
	var on_: Dictionary = G.resume
	G.resume = {}
	if on_:
		# somebody has come back: straight in, exactly where it was
		round_no = on_.round
		from_ = on_.turn
		pot = on_.pot
		mini_bag = on_.bag
		_till()
		st = on_.st
		B.show(parts, st)
		for k in on_.traps: _trap(k, on_.traps[k])
		B.begin(round_no, parts, st.duplicate())
		B.show(parts, st)
		_settle()
		_say("Everybody back in")
		await N.meet("board")
		for k in 2: _place(k, on_.prize[k])
		await wait(1.0)
	else: await _hello()
	var ahead: Dictionary = {}
	while round_no <= G.rounds:
		if from_ == 0: ahead = await _round(ahead)
		for i in range(from_, G.players.size()): await _turn(i)
		from_ = 0
		active = -1
		_settle()
		await B.after(self, st)
		_wide()
		await _next_mini()
		round_no += 1
	await _favours()
	_say("Closing time")
	G.sfx("win")
	await wait(maxf(1.8, G.say("closing") + .2))
	G.go("results")

func _hello() -> void:
	_say(B.NAME)
	await N.meet("board")
	var two: Array = await N.agree("prize", B.FIRST.pick_random())
	for k in 2: _place(k, two[k])
	intro = true
	await _opening()
	intro = false
	G.hush()
	for q in g: q.mood = "idle"
	_settle()
	_wide()
	await N.meet("tour", .02)
	_say("Good luck")
	await wait(maxf(1.2, G.say("luck") + .1))

func _round(ahead: Dictionary) -> Dictionary:
	active = -1
	_wide()
	var news: String = B.begin(round_no, parts, st)
	_say("Last round" if round_no == G.rounds else "Round %d of %d" % [round_no, G.rounds], "Bills and tips count double" if round_no == G.rounds else news)
	G.sfx("join")
	if round_no == G.rounds: G.say("last")
	else:
		var top_: Dictionary = _leader()
		if round_no > 1 and top_ and ahead and top_ != ahead: G.say("lead")
		elif G.rounds >= 4 and round_no == G.rounds / 2 + 1: G.say("half")
		elif round_no > 1: G.say("round")
		if top_: ahead = top_
	await wait(1.6)
	return ahead

## Meet the players where they stand, then one glide to the golden shaker, then the whole board.
func _opening() -> void:
	var skip_ := G.press() + " to skip"
	_say(B.NAME, skip_)
	if not await _hold(maxf(2.0, G.say(B.HELLO[0]) + .1)): return
	_see(_crowd(), NEAR)
	for i in G.players.size():
		var p: Dictionary = G.players[i]
		var home := _stand(i)
		_say(p.name, UI.who(p) if p.human else "Player" if p.owner else "Bot")
		g[i].mood = "happy"
		_hop(g[i], home + Vector3(0, 0, 1.1), .28, 1.2)
		G.sfx("join", 1 + i * .12)
		if not await _hold(maxf(1.1, G.say("in_%d" % p.ch) + .1)): return
		g[i].mood = "idle"
		_hop(g[i], home, .28, .8)
	_say("Golden shakers", "%d tips buys one. Most shakers wins" % PRICE)
	_see(prizes[0].node.position, NEAR + 5)
	G.say("shaker")
	if not await _hold(2.2): return
	_see(prizes[1].node.position, NEAR + 5)
	await _hold(2.4)

## Wait, unless the player presses to skip.
func _hold(s: float) -> bool:
	var u := 0.0
	while u < s:
		await get_tree().process_frame
		u += get_process_delta_time()
		if u > .3 and G.any_hit(): return false
	return true

func _turn(i: int) -> void:
	var p: Dictionary = G.players[i]
	if N.on and N.host and N.back:
		# somebody is waiting to come back in: start the board again on everybody's screen, from right here
		var t_ := {}
		for k in traps: t_[k] = traps[k].who
		G.resume = {round = round_no, turn = i, prize = prizes.map(func(q): return q.at), pot = pot, bag = mini_bag, traps = t_, st = st}
		await G.settle()
		G.go("board")
		await N._stop()
	await N.meet("turn", .02)
	# the referee's numbers are the ones that count
	var now: Array = await N.agree("sync", G.players.map(func(q): return [q.tips, q.shakers, q.pos, q.sips, q.items.duplicate()]))
	if N.on and not N.host: for k in G.players.size(): G.players[k].merge({tips = now[k][0], shakers = now[k][1], pos = now[k][2], sips = now[k][3], items = now[k][4]}, true)
	active = i
	_settle()
	_follow(i)
	_say("%s's turn" % p.name)
	g[i].pop(5)
	G.sfx("pick", .9 + i * .08)
	if gap(i) <= 5 and p.tips >= PRICE and G.remark("near", .5): pass
	else: G.remark("up_%d" % p.ch, .65)
	await beat(i, .75)
	var dice := 1
	var used := false
	_toss(i)
	while true:
		var c: String = await N.decide(p, "act", _act.bind(p), func():
			await wait(.25)
			var l: Array = p.items.filter(func(q): return q != "brolly")
			return l[-1] if l and not used and randf() < .6 else "")
		if c == "": break
		used = true
		from_bag = p.items.find(c)
		p.items.erase(c)
		if await _use(i, c):
			dice = 2
			G.remark("two", .7)
		_toss(i)
	var n := 0
	var each := []
	for k in dice:
		if k: _toss(i)
		if k: await wait(.35)
		each.append(await _roll(i))
		n += each[k]
	_say("%s rolls %d" % [p.name, n], "%d and %d" % each if dice == 2 else "")
	await _walk(i, n)
	await beat(i, .5)

## The die goes up over their head and spins until they press.
func _toss(i: int) -> void:
	die.visible = true
	die.scale = Vector3.ONE
	num = ""
	spin = 0
	landed = -1
	rolling = i
	_spin(0)
	create_tween().tween_property(die, "scale", Vector3.ONE, .2).from(Vector3.ONE * .1).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	G.sfx("dice")

## Your turn: roll, use something, or look around. Returns the item, or nothing to roll.
func _act(p: Dictionary) -> String:
	while true:
		_say("%s's turn" % p.name if G.duo else "Your turn")
		guide = {from = p.pos, n = pick_n if pick_n else 6}
		var w := ["Roll"]
		about = [_far_off(gap(p.slot))]
		# an umbrella opens by itself
		var bag: Array = p.items.filter(func(q): return q != "brolly")
		for k in bag:
			w.append(ITEMS[k].name)
			about.append(ITEMS[k].about)
		w.append("See the board")
		about.append("Look over the whole board")
		var c := await _ask(w)
		guide = {}
		if c == 0: return ""
		if c < w.size() - 1:
			var it: String = bag[c - 1]
			# picked by accident? Sticky fingers asks who, and has its own way back
			if it == "pick": return it
			_say(ITEMS[it].name, ITEMS[it].about)
			if await _ask(["Use it", "Back"]) == 0: return it
			continue
		_wide()
		_say("The whole board", G.press() + " to go back")
		await wait(.3)
		var u := 0.0
		while not G.any_hit() and not (N.on and u > 8):
			await get_tree().process_frame
			u += get_process_delta_time()
		_follow(p.slot)
	return ""

var from_bag := 0        ## where in the bag the item being used came from
func _use(i: int, it: String) -> bool:
	var p: Dictionary = G.players[i]
	die.visible = false
	rolling = -1
	_say(ITEMS[it].name, "%s uses it" % p.name)
	G.sfx("join", 1.2)
	g[i].pop(7)
	match it:
		"double":
			await beat(i, .9)
			return true
		"spill":
			await wait(.4)
			_trap(p.pos, i)
			await beat(i, .9)
		"pick":
			await wait(.3)
			var k: int = await pick(i, "Whose tips?", true, func(o):
				o.sort_custom(func(x, y): return G.players[x].tips > G.players[y].tips)
				return o, "Back")
			if k < 0:
				# changed their mind: it goes back in the bag
				p.items.insert(clampi(from_bag, 0, p.items.size()), it)
				return false
			var n := mini(6, G.players[k].tips)
			_follow(k)
			await wait(.4)
			fine(k, n)
			g[k].pop(-8)
			await wait(.5)
			_follow(i)
			give(i, n)
			_say("Sticky fingers", "%s takes %d tips from %s" % [p.name, n, G.players[k].name])
			await beat(i, 1.1)
		"cab":
			await wait(.6)
			var to := 0
			var goal: int = near(i)
			for a in B.MAP: if goal in B.next(a): to = a
			G.sfx("whoosh")
			var cab := _taxi()
			cab.position = g[i].position + Vector3(-22, 0, .2)
			var v := create_tween()
			v.tween_property(cab, "position:x", g[i].position.x, .55).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
			await v.finished
			g[i].visible = false
			G.sfx("land")
			await wait(.25)
			G.sfx("whoosh", .9)
			v = create_tween()
			v.tween_property(cab, "position:x", cab.position.x + 24, .5).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_CUBIC)
			await v.finished
			p.pos = to
			var e := _stand(i)
			g[i].position = e
			_follow(i)
			cab.position = e + Vector3(-24, 0, .2)
			await wait(.45)
			v = create_tween()
			v.tween_property(cab, "position:x", e.x, .5).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
			await v.finished
			g[i].visible = true
			g[i].pop(8)
			G.sfx("land")
			v = create_tween()
			v.tween_property(cab, "position:x", e.x + 26, .55).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_CUBIC)
			v.tween_callback(cab.queue_free)
			await wait(.5)
	return false

## A yellow cab, side on.
func _taxi() -> Node3D:
	var c := Kit.grp(world)
	Props.cut(c, Kit.bez(-2.6, .5, [[-2.7, 1.3, -2.3, 1.5, -1.6, 1.55], [-1.2, 2.5, -.9, 2.7, 0, 2.7], [.9, 2.7, 1.2, 2.5, 1.7, 1.6], [2.5, 1.55, 2.8, 1.3, 2.7, .5]]), "mustard", Vector3.ZERO, 1.5, {inset = .08})
	Kit.paper(c, Kit.poly([[-1.15, 1.6], [-.8, 2.35], [-.08, 2.4], [-.08, 1.6]]), "0b4a58", Vector3(0, 0, .78))
	Kit.paper(c, Kit.poly([[.12, 1.6], [.12, 2.4], [.8, 2.35], [1.2, 1.6]]), "0b4a58", Vector3(0, 0, .78))
	for k in 9: Kit.paper(c, Kit.poly([[0, 0], [.26, 0], [.26, .2], [0, .2]]), Kit.INK if k % 2 == 0 else "fff0d0", Vector3(-1.17 + k * .26, 1.12, .78))
	for x in [-1.6, 1.6]:
		Kit.add(c, Kit.extrude(Kit.ell(.52, .52, 26), .3), Kit.flat("2a1024"), Vector3(x, .5, .7), 1.0, {line = .003})
		Kit.paper(c, Kit.ell(.24, .24, 20), "fff0d0", Vector3(x, .5, .87))
	Props.cut(c, Kit.rrect(1.1, .42, .1), "cream", Vector3(0, 2.95, 0), .5, {inset = .04})
	Letters.write(c, "Taxi", "block", .86, .26, "f03a22", Vector3(0, 2.95, .275))
	c.rotation.x = -.2
	return c

func _trap(at_: int, who: int) -> void:
	if traps.has(at_): traps[at_].node.queue_free()
	var n := Kit.grp(world)
	n.position = B.pos(at_) + Vector3(0, TOP + .16, .2)
	for a in [-.5, .7, 1.57, 2.5, 3.6]: Kit.add(n, Kit.extrude(Kit.bez(0, -.1, [[.3, .12, .6, .1, .85, -.14], [.5, .24, .2, .24, 0, .14]]), .12), "zest", Vector3(0, 0, a * .02), 1.0, {rz = a})
	Kit.bake(n)
	n.rotation.x = -.5
	create_tween().tween_property(n, "scale", Vector3.ONE * 1.25, .3).from(Vector3.ONE * .1).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	traps[at_] = {who = who, node = n}
	G.sfx("step", .7)

## The number is settled the moment they press.
func _roll(i: int) -> int:
	var p: Dictionary = G.players[i]
	var stop := func():
		if not (p.human and not G.auto): await wait(randf_range(.1, .4))
		var n := pick_n if pick_n and G.dev() else randi_range(1, 6)
		_choose(0)
		return n
	var n: int = await N.decide(p, "roll", stop, stop)
	rolled = clampi(n, 1, 6)      # a die has no more than six sides, whatever dev mode asked for
	landed = 0
	await wait(LAND)
	rolling = -1
	G.sfx("ding", .8 + n * .07)
	g[i].pop(8)
	if n in [1, 6]: G.remark("roll%d" % n, .7)
	create_tween().tween_property(die, "scale", Vector3.ONE, .3).from(Vector3.ONE * 1.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await beat(i, .6)
	return n

# ---------- dev mode: choose the next roll, leave out the mini games ----------
const FAR := 20
static var no_minis := false
var pick_n := 0          ## what the next die will say, or 0 to leave it to luck
var tools: Array[Btn] = []

func _tools() -> void:
	tools.append(Btn.make(ui, "", Vector2(20, 100), Vector2(250, 44), func(): _choose(0), 0, 21))
	tools[0].steps(func(d: int): _choose(posmod(pick_n + d, FAR + 1)))
	tools.append(Btn.make(ui, "", Vector2(20, 152), Vector2(250, 44), func(): no_minis = not no_minis, 1, 21))
	for b in tools: b.focus_mode = Control.FOCUS_NONE
	_tool_words()

func _tool_words() -> void:
	for b in tools: b.visible = G.dev() and not intro and not ended and deal_.is_empty()
	tools[0].text = "Next roll: %s" % (str(pick_n) if pick_n else "any")
	tools[1].text = "Mini games: %s" % ("off" if no_minis else "on")
	tools[0].lit = pick_n > 0
	tools[1].lit = no_minis

func _choose(n: int) -> void:
	pick_n = n
	if guide and btns: guide.n = n if n else 6

## 1 to 9 choose the next roll, 0 leaves it to luck again, M turns the mini games off and on.
func _unhandled_key_input(e: InputEvent) -> void:
	if not e.pressed or e.echo or G.notes or G._pause or G.sheet or not world.visible or not tools[0].visible: return
	if e.physical_keycode >= KEY_0 and e.physical_keycode <= KEY_9: _choose(e.physical_keycode - KEY_0)
	elif e.physical_keycode == KEY_M: no_minis = not no_minis
	else: return
	G.sfx("pick")

const LAND := .34        ## seconds from stopping it to lying still

func _spin(dt: float) -> void:
	if landed >= 0:
		# rolls the last of the way round and stops dead on its number
		landed += dt
		var k := pow(1 - clampf(landed / LAND, 0, 1), 1.6)
		die.quaternion = _show(rolled) * Quaternion(Vector3(.6, .7, .4).normalized(), k * 4.2)
		if rolling >= 0: die.position = g[rolling].position + UP + Vector3(0, absf(sin(k * PI * 1.5)) * .35 * k, 0)
		return
	if rolling < 0: return
	spin += dt
	die.position = g[rolling].position + UP + Vector3(0, sin(spin * 7) * .08, 0)
	die.quaternion = Quaternion.from_euler(Vector3(spin * 11, spin * 7.3, spin * 4.1))
const UP := Vector3(0, 4.3, .3)     ## over their head

## One hop, the way a counter is moved: up, over, and down with a tap.
func _hop(n: Garnish, to: Vector3, secs: float, high: float) -> Tween:
	var from: Vector3 = n.position
	if absf(to.x - from.x) > .3: n.face = signf(to.x - from.x) * .45
	n.air = true
	var tw := create_tween()
	tw.tween_method(func(u: float): n.position = from.lerp(to, u) + Vector3(0, 4 * high * u * (1 - u), 0), 0.0, 1.0, secs)
	tw.tween_callback(func():
		n.air = false
		n.pop(-5))
	return tw

func _walk(i: int, n: int) -> void:
	var p: Dictionary = G.players[i]
	# the die has done its job. From here it is only the number of steps left
	die.visible = false
	while n > 0:
		num = str(n)
		guide = {from = p.pos, n = n}
		var ways: Array = B.next(p.pos)
		var to: int = ways[0]
		if ways.size() > 1: to = await _fork(i, ways)
		guide = {from = to, n = n - 1}
		var from_: int = p.pos
		var way := "%d-%d" % [from_, to]
		p.pos = to
		n -= 1
		var e := _stand(i)
		_follow(i)
		if B.RIDES.has(way) and not B.RIDES[way] in ["hop", "walk"]: await _ride(i, B.ride(from_, to), B.RIDES[way], e)
		else:
			await _hop(g[i], e, .3 if absf(e.y - g[i].position.y) < 1 else .5, 1.15 if absf(e.y - g[i].position.y) < 1 else 2.6).finished
			G.sfx("step", 1 + (n % 6) * .07)
		_press(to)
		num = str(n) if n else ""
		if way == B.TILL: await _register(i)
		if to == 0:
			p.tips += 5
			_coins(i, 5)
			_pop(i, "+5")
		if traps.has(to) and traps[to].who != i:
			var o: int = traps[to].who
			traps[to].node.queue_free()
			traps.erase(to)
			num = ""
			G.sfx("splash")
			guide = {}
			await _slip(i)
			var f := mini(5, p.tips)
			p.tips -= f
			G.players[o].tips += f
			G.say("peel")
			_say("Banana peel!", "%s pays %s %d tips" % [p.name, G.players[o].name, f])
			_pop(i, "-%d" % f, BAD)
			bump[o] = 1.0
			await wait(1.1)
			break
		if at_prize(to) >= 0: await _offer(i, at_prize(to))
		if B.kind(to) == "H" and n > 0: await _shop(i)
		await wait(.05)
	num = ""
	guide = {}
	_settle()
	await _land(i)

const SPEED := {escalator = 11.0, ladder = 8.5, slide = 21.0, zip = 24.0, belt = 13.0, stairs = 10.0, dive = 24.0, float = 12.0, climb = 9.0}
## Somewhere you are carried, or climb, instead of hopping.
func _ride(i: int, pts: Array, how: String, e: Vector3) -> void:
	var n: Garnish = g[i]
	pts = pts.duplicate()
	for k in range(1, pts.size() - 1): pts[k] += Vector3(0, .12, 0)
	pts[0] = n.position
	pts[-1] = e
	var secs: float = maxf(.35, Way.long(pts) / SPEED[how])
	G.sfx({escalator = "ding", ladder = "hop", slide = "whoosh", zip = "whoosh", dive = "whoosh"}.get(how, "swish"), {slide = .8, dive = .6}.get(how, 1.2))
	n.air = how in ["slide", "zip", "dive"]
	riding = i
	var last := [0]
	var tw := create_tween()
	tw.tween_method(func(u: float):
		var p := Way.along(pts, u)
		var q := Way.along(pts, minf(1, u + .03))
		if absf(q.x - p.x) > .02: n.face = signf(q.x - p.x) * .45
		match how:
			"ladder", "climb":
				n.rotation.z = sin(u * secs * 13) * .13
				p.y += absf(sin(u * secs * 13)) * .14
				if int(u * secs * 4) != last[0]:
					last[0] = int(u * secs * 4)
					G.sfx("step", .9 + u * .6)
			"stairs":
				p.y += absf(sin(u * secs * 9)) * .4
				if int(u * secs * 2.9) != last[0]:
					last[0] = int(u * secs * 2.9)
					G.sfx("step", 1.2 - u * .3)
			"zip":
				p.y += .1
				n.rotation.z = sin(u * 14) * .22 * (1 - u * .4)
			"dive": n.rotation.z = -TAU * 2 * u
			"slide": n.rotation.z = -.35 * sin(u * PI)
		n.position = p, 0.0, 1.0, secs)
	if how in ["slide", "zip", "dive"]: tw.set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_SINE)
	await tw.finished
	riding = -1
	n.air = false
	n.rotation.z = 0
	n.pop(-7)
	if how in ["slide", "dive"] and B.wet(G.players[i].pos):
		G.sfx("splash")
		Fx.burst(world, e, ["bff4f2", "7fe0dc", "ffffff"], 26 if how == "dive" else 16, 8.0 if how == "dive" else 6.0, .22, .1)
		Fx.ring(world, e - Vector3(0, TOP - .1, 0), "ffffff", 4.0, .6)
	else: G.sfx("land")
var riding := -1

## The space gives a little under whoever lands on it.
func _press(id: int) -> void:
	var n: Node3D = parts.spaces.get(id)
	if n == null: return
	var tw := create_tween()
	tw.tween_property(n, "scale:y", .35, .05)
	tw.tween_property(n, "scale:y", 1.0, .28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

## Tips fly up out of the space.
func _coins(i: int, n: int) -> void:
	G.sfx("coin")
	Fx.burst(world, B.pos(G.players[i].pos) + Vector3(0, 1.1, .2), ["ffd84a", "ffb81c"], mini(18, 6 + n), 6.5, .24)

## Everyone who goes by feeds the register, without stopping. Whoever fills it gets the lot.
func _register(i: int) -> void:
	var p: Dictionary = G.players[i]
	var n := mini(FEE, p.tips)
	if n == 0: return
	p.tips -= n
	pot += n
	_till()
	G.sfx("coin", .8)
	_pop(i, "-%d" % n, BAD)
	var u := create_tween()
	u.tween_property(parts.till, "scale", Vector3.ONE * 2.0, .1)
	u.tween_property(parts.till, "scale", Vector3.ONE * 1.8, .25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if pot < FULL:
		_say("The register", "%d in the drawer. It pays out at %d" % [pot, FULL])
		if not told.has("till"): G.remark("star_till")
		told.till = true
		return
	G.sfx("register")
	G.say("till")
	p.tips += pot
	g[i].mood = "happy"
	g[i].pop(9)
	Fx.burst(world, parts.till.position + Vector3(0, 3.2, 1), ["ffd84a", "ffb81c", "fff0d0"], 26, 7.0, .2, .2)
	_say("The register is full!", "%s takes all %d" % [p.name, pot])
	_pop(i, "+%d" % pot, Color("ffd84a"))
	pot = 3
	_till()
	await beat(i, 1.6)
	g[i].mood = "idle"
var told := {}           ## things the host has explained once

func _till() -> void:
	if not parts.has("till"): return
	parts.till.get_meta("sign").text = "$%d" % pot
	parts.till.get_meta("sign").set_meta("words", "$%d" % pot)

var ways_ := []          ## where each choice at a fork leads, while choosing
## The next few spaces, as beads of light moving the way you will go. A fork shows every way out, or only the one you are looking at.
func _ahead() -> void:
	var via: int = guide.get("via", 0)
	if via == -1:
		for k in btns.size(): if k < ways_.size() and btns[k].has_focus(): via = ways_[k]
	var todo := [[guide.from, int(guide.n)]]
	var had := {}
	var ends := []
	while todo:
		var q: Array = todo.pop_front()
		if q[1] <= 0:
			ends.append(q[0])
			continue
		for b in B.next(q[0]):
			if via > 0 and q[0] == guide.from and b != via: continue
			var key := "%d-%d" % [q[0], b]
			if had.has(key): continue
			had[key] = true
			_beads(B.ride(q[0], b) if B.RIDES.has(key) else [B.pos(q[0]), B.pos(b)])
			todo.append([b, q[1] - 1])
	# where that leaves you
	if num != "" and ends.size() == 1 and int(guide.n) > 0:
		var a := cam.unproject_position(B.pos(ends[0]) + Vector3(0, TOP, 0))
		var r := 52 + sin(t * 6) * 4
		var z: float = cam.unproject_position(B.pos(ends[0]) + Vector3(1.95, TOP, 0)).distance_to(a) / 52
		ui.draw_set_transform(a, 0, Vector2(1, .66) * z)
		ui.draw_arc(Vector2.ZERO, r, 0, TAU, 48, UI.INK, 15, true)
		ui.draw_arc(Vector2.ZERO, r, 0, TAU, 48, Color("ffd84a"), 8, true)
		ui.draw_set_transform(Vector2.ZERO)

func _beads(pts: Array) -> void:
	var l := Way.long(pts)
	var n := maxi(1, roundi((l - 3.2) / .95))
	for i in n:
		var u := fposmod((i + t * 1.5) / n, 1.0)
		var q := cam.unproject_position(Way.along(pts, lerpf(1.7 / l, 1 - 1.7 / l, u)) + Vector3(0, .25, 0))
		var k := minf(1, minf(u, 1 - u) * n * 1.6)
		ui.draw_circle(q, 9.5 * k, UI.INK, true, -1, true)
		ui.draw_circle(q, 6.2 * k, Color("ffe14a"), true, -1, true)

func _far_off(n: int) -> String: return "%d step%s to a golden shaker" % [n, "" if n == 1 else "s"]

func _fork(i: int, ways: Array) -> int:
	var p: Dictionary = G.players[i]
	var ok := ways.filter(func(w): return p.tips >= B.TOLLS.get(w, 0))
	var mid: Vector3 = B.pos(p.pos)
	for w in ways: mid += B.pos(w)
	mid /= ways.size() + 1
	# room for both ways out, clear of the buttons along the bottom
	var far_ := FORK
	for w in ways: far_ = maxf(far_, mid.distance_to(B.pos(w)) * 3.4 + 16)
	_see(mid + Vector3(0, 0, far_ * .08), far_ * 1.06)
	_say("Which way?")
	if not told.has("fork"): G.remark(B.FORK)
	told.fork = true
	# in the order they lie on the screen, so left means left
	ok.sort_custom(func(a, b): return B.pos(a).x < B.pos(b).x)
	var mine := func():
		about = ok.map(func(w): return _far_off(far(w) + 1) + (". Costs %d tips" % B.TOLLS[w] if B.TOLLS.has(w) else ""))
		var no: Array = ways.filter(func(w): return not w in ok)
		_say("Which way?", "" if no.is_empty() else "%s costs %d tips" % [B.TOLL_NAMES[no[0]], B.TOLLS[no[0]]])
		ways_ = ok
		guide.via = -1
		var short_ := 0
		for k in ok.size(): if far(ok[k]) < far(ok[short_]): short_ = k
		var r: int = ok[await _ask(ok.map(func(w): return B.ROUTES[w]), Callable(), short_)]
		ways_ = []
		return r
	var bot := func():
		await wait(.45)
		var o := ok.duplicate()
		o.sort_custom(func(a, b): return far(a) < far(b))
		return o[0] if p.tips >= PRICE or randf() < .75 else o.pick_random()
	var to: int = await N.decide(p, "fork", mine, bot)
	ways_ = []
	if B.TOLLS.has(to): fine(i, B.TOLLS[to])
	_say(B.ROUTES[to])
	return to

## The board needs nothing refereed: dice and choices are shared as they happen.
func allow(_n: String, _a: Array) -> bool: return true
func on_ev(_n: String, _a: Array) -> void: pass

const BAD := Color("ffb09a")

func _slip(i: int) -> void:
	g[i].mood = "sad"
	g[i].pop(-9)
	var t_ := create_tween()
	t_.tween_property(g[i], "rotation:z", TAU, .5).from(0.0)
	await t_.finished
	g[i].rotation.z = 0
	await wait(.2)

# ---------- what the boards use to make trouble ----------
## Everyone standing on one of these spaces.
func on(ids) -> Array: return range(G.players.size()).filter(func(k): return G.players[k].pos in ids)
func give(i: int, n: int) -> void:
	if n <= 0: return
	G.players[i].tips += n
	_coins(i, n)
	g[i].pop(6)
	_pop(i, "+%d" % n)
## Tips gone, without a word.
func take(i: int, n: int) -> int:
	n = mini(n, G.players[i].tips)
	G.players[i].tips -= n
	if n: _pop(i, "-%d" % n, BAD)
	return n
func fine(i: int, n: int) -> int:
	g[i].mood = "sad"
	G.sfx("coin", .8)
	return take(i, n)
## An umbrella opens, once.
func spared(i: int) -> bool:
	if not "brolly" in G.players[i].items: return false
	G.players[i].items.erase("brolly")
	G.sfx("ding", 1.3)
	_pop(i, "Umbrella!", Color("7fe3d4"))
	g[i].pop(10)
	return true
## Somebody chooses somebody else. -1 for nobody, when that is allowed. order puts the bot's favourites first.
func pick(i: int, ask_: String, none: bool, order := Callable(), no := "Nobody") -> int:
	var p: Dictionary = G.players[i]
	var who := range(G.players.size()).filter(func(k): return k != i)
	var mine := func():
		_say(title, ask_)
		about = []
		var w: Array = who.map(func(q): return G.players[q].name)
		if none: w.append(no)
		var r: int = await _ask(w, func(k): pick_ = who[k] if k < who.size() else -1)
		pick_ = -1
		return who[r] if r < who.size() else -1
	var bot := func():
		await wait(.6)
		var o: Array = order.call(who.duplicate()) if order.is_valid() else who
		return o[0] if order.is_valid() and o else who.pick_random() if not none else -1
	var k: int = await N.decide(p, "who", mine, bot)
	pick_ = -1
	return k
## Two of them change places.
func trade(i: int, k: int) -> void:
	var a: int = G.players[i].pos
	G.players[i].pos = G.players[k].pos
	G.players[k].pos = a
	G.sfx("whoosh")
	_say(title, "%s and %s swap places" % [G.players[i].name, G.players[k].name])
	var p: Vector3 = B.pos(a)
	var q: Vector3 = B.pos(G.players[i].pos)
	_see((p + q) / 2, clampf(p.distance_to(q) * 1.5, 40, 110))
	await wait(.5)
	_hop(g[k], _stand(k), .9, 6.0)
	await _hop(g[i], _stand(i), .9, 8.0).finished
	G.sfx("land")
	_settle()
	await wait(.7)

## You only stop here if there is something you can buy.
func _shop(i: int) -> void:
	var p: Dictionary = G.players[i]
	if p.items.size() >= 2: return
	# three things on the counter, never the same three for long
	var all := ITEMS.keys()
	all.shuffle()
	shelf = await N.agree("shelf", all.slice(0, 3))
	var can := shelf.filter(func(k): return p.tips >= ITEMS[k].cost)
	if can.is_empty(): return
	_say("The snack stand")
	G.remark("shop", .5)
	var mine := func():
		return await _browse(p)
	var bot := func():
		await wait(.4)
		# a shaker within reach is worth more than a snack
		return "" if randf() < .3 or p.tips >= PRICE and p.tips - 5 < PRICE else can.pick_random()
	var k: String = await N.decide(p, "shop", mine, bot)
	if k == "": return
	p.tips -= ITEMS[k].cost
	p.items.append(k)
	G.sfx("coin")
	g[i].pop(6)
	_pop(i, ITEMS[k].name)
	_say("%s buys %s" % [p.name, ITEMS[k].name.to_lower() if k == "pick" else "an umbrella" if k == "brolly" else "a " + ITEMS[k].name.to_lower()])
	await beat(i, .9)

var shelf := []
## The counter: everything they sell, what it looks like, what it does and what it costs.
func _browse(p: Dictionary) -> String:
	var all := shelf
	shop_ = all
	var c := ui.size / 2
	var first := -1
	for k in all.size():
		var it: Dictionary = ITEMS[all[k]]
		var b := Btn.make(ui, it.name, Vector2(c.x - 387 + k * 262, c.y - 152), Vector2(250, 300), func(): chosen.emit(k), k, 30)
		b.face = _ware.bind(all[k], p.tips)
		b.disabled = p.tips < it.cost
		if b.disabled: b.focus_mode = Control.FOCUS_NONE
		elif first < 0: first = k
		btns.append(b)
	btns.append(Btn.make(ui, "No thanks", Vector2(c.x - 120, c.y + 172), Vector2(240, 56), func(): chosen.emit(all.size()), 1, 28))
	var on := btns.filter(func(b): return not b.disabled)
	for k in on.size():
		on[k].focus_neighbor_right = on[k].get_path_to(on[(k + 1) % on.size()])
		on[k].focus_neighbor_left = on[k].get_path_to(on[k - 1])
		on[k].focus_neighbor_bottom = on[k].get_path_to(btns[-1])
		on[k].focus_neighbor_top = on[k].get_path_to(btns[first])
	btns[first].grab_focus()
	if N.on:
		var mine_ := btns[0].get_instance_id()
		get_tree().create_timer(20.0).timeout.connect(func(): if btns and btns[0].get_instance_id() == mine_: chosen.emit(all.size()))
	var r: int = await chosen
	for b in btns: b.queue_free()
	btns.clear()
	shop_ = []
	await get_tree().process_frame
	return "" if r == all.size() else all[r]

func _ware(b: Btn, k: String, tips: int) -> void:
	var it: Dictionary = ITEMS[k]
	var m := b.size.x / 2
	b.draw_circle(Vector2(m, 84), 66, Color("0fa39a") if not b.disabled else Color("8a4a34"), true, -1, true)
	Icon.goods(b, k, Vector2(m, 84), 5.6)
	UI.text(b, it.name, Vector2(m, 172), 30, UI.INK)
	var f := UI.body()
	b.draw_multiline_string(f, Vector2(18, 192 + f.get_ascent(18)), Words.t(it.about), HORIZONTAL_ALIGNMENT_CENTER, b.size.x - 36, 18, -1, UI.INK)
	var short_: int = it.cost - tips
	var s := str(it.cost) if short_ <= 0 else "%d short" % short_
	var w := UI.display().get_string_size(Words.t(s), HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x + 34
	Icon.coin(b, Vector2(m - w / 2 + 13, 272), 13)
	UI.text(b, s, Vector2(m - w / 2 + 34, 271), 30, UI.INK, null, 0)

## Behind the goods: the front of the snack stand.
func _counter() -> void:
	ui.draw_rect(Rect2(Vector2.ZERO, ui.size), Color(UI.INK, .45))
	var c := ui.size / 2
	var r := Rect2(c.x - 430, c.y - 232, 860, 478)
	ui.draw_rect(Rect2(r.position + Vector2(10, 12), r.size), UI.INK)
	ui.draw_rect(r.grow(5), UI.INK)
	ui.draw_rect(r, Color("0b4a58"))
	# a striped awning along the top
	var n := 13
	var w := (r.size.x + 40) / n
	for pass_ in 2: for i in n:
		var x := r.position.x - 20 + i * w
		var g_ := 5.0 if pass_ == 0 else 0.0
		var col: Color = UI.INK if pass_ == 0 else Color("f03a22") if i % 2 == 0 else UI.CREAM
		ui.draw_rect(Rect2(x - g_, r.position.y - 20 - g_, w + g_ * 2, 54 + g_), col)
		ui.draw_circle(Vector2(x + w / 2, r.position.y + 34), w / 2 + g_, col, true, -1, true)
	UI.sign_(ui, title)
	_cards()

## Whoever is clearly in front, or nobody if it is a tie.
func _leader() -> Dictionary:
	var l := G.players.duplicate()
	l.sort_custom(func(a, b): return a.shakers * 1000 + a.tips > b.shakers * 1000 + b.tips)
	return {} if l[0].shakers == l[1].shakers and l[0].tips == l[1].tips else l[0]

## Everyone shuffles over to make room.
func _settle() -> void:
	for i in G.players.size():
		if g[i].position.distance_to(_stand(i)) > .05: create_tween().tween_property(g[i], "position", _stand(i), .22).set_ease(Tween.EASE_OUT)

## You can walk past it if you would rather keep your tips.
func _offer(i: int, which: int) -> void:
	var p: Dictionary = G.players[i]
	var q: Dictionary = prizes[which]
	if p.tips < PRICE:
		G.remark("poor", .7)
		_say("The golden shaker", "%s needs %d more tips" % [p.name, PRICE - p.tips])
		_pop(i, "%d short" % (PRICE - p.tips), BAD)
		await beat(i, .8)
		return
	var steps_ := num
	num = ""
	var mine := func():
		_say("The golden shaker", "You have %d tips" % p.tips)
		about = ["Most shakers wins the party", "Keep your tips and walk on"]
		return await _ask(["Buy it: %d tips" % PRICE, "Skip it"])
	var bot := func():
		await wait(.4)
		return 0
	var was := guide
	guide = {}
	var skip_: bool = await N.decide(p, "buy", mine, bot) == 1
	guide = was
	if skip_:
		_say("%s walks on by" % p.name)
		G.sfx("blip", .7)
		await beat(i, .8)
		num = steps_
		return
	p.tips -= PRICE
	p.shakers += 1
	_say("%s takes the shaker!" % p.name)
	G.say("bought")
	G.sfx("win")
	g[i].mood = "happy"
	# up off the board, over to whoever paid for it, and gone
	q.halo.visible = false
	q.fly = true
	var tw := create_tween()
	tw.tween_property(q.node, "position", g[i].position + Vector3(0, 2.6, .2), .5).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	await tw.finished
	Fx.burst(world, q.node.position + Vector3(0, 2, 0), ["ffd84a", "fff0d0", "ffb81c", "f03a22"], 30, 8.0, .22)
	Fx.ring(world, g[i].position + Vector3(0, .1, 0), "ffd84a", 3.4, .6)
	g[i].pop(12)
	_pop(i, "Golden shaker!", Color("ffd84a"))
	await wait(1.0)
	tw = create_tween()
	tw.tween_property(q.node, "scale", Vector3.ONE * .02, .25).set_ease(Tween.EASE_IN)
	await tw.finished
	await wait(.3)
	g[i].mood = "idle"
	var other: int = prizes[1 - which].at
	var free: Array = B.PRIZES.filter(func(a): return a != q.at and a != other)
	var good := free.filter(func(a): return B.steps(p.pos, a) > 5 and B.steps(p.pos, a) <= 18)
	_place(which, await N.agree("prize", (good if good else free).pick_random()))
	_see(q.node.position, NEAR + 4)
	_say("A new shaker appears")
	G.then("fresh")
	await wait(1.9)
	_follow(i)
	await wait(.5)

func _land(i: int) -> void:
	var p: Dictionary = G.players[i]
	var twice := 2 if round_no == G.rounds else 1
	match B.kind(p.pos):
		"T", "M":
			var n: int = (3 if B.kind(p.pos) == "T" else 6) * twice
			give(i, n)
			G.remark("tips", .45)
			_say("Good service" if n < 6 else "Big spender", "%d tips" % n)
		"B":
			var n := mini(3 * twice, p.tips)
			p.tips -= n
			G.sfx("lose")
			g[i].mood = "sad"
			g[i].pop(-6)
			G.remark("bill", .6)
			_say("The bill arrives", "%d tips" % -n if n else "Nothing left to take")
			if n: _pop(i, "-%d" % n, BAD)
		"V": await _showdown(i)
		"E":
			G.sfx("join", .8)
			g[i].pop(9)
			Fx.ring(world, B.pos(p.pos) + Vector3(0, TOP + .05, 0), "f03a22", 5.0, .5)
			await wait(.35)
			await B.event(self, i, p.pos, st)
			B.show(parts, st)
			_settle()
		"G":
			var who := range(G.players.size()).filter(func(k): return k != i)
			_say("Give a drink away", "%s is choosing" % p.name)
			G.remark("give", .8)
			var k: int = await pick(i, "Who is thirsty?", false)
			_follow(k)
			await wait(.35)
			_sip(k, 1)
			await wait(.3)
		"L": await _lucky(i)
		"H": await _shop(i)
	await beat(i, .8)
	for q in g: q.mood = "idle"

func _sip(i: int, n: int) -> void:
	_say(G.drink(G.players[i], n))
	G.sfx("gulp")
	g[i].mood = "sad"
	g[i].pop(-7)
	_pop(i, "Drink!", Color("d9bcf5"))
	G.remark("thirst", .5)

## Two dice, one each. The low one drinks and pays.
func _showdown(i: int) -> void:
	_say("Showdown", "%s picks a rival. Low roll drinks" % G.players[i].name)
	G.remark("duel", .8)
	var k: int = await pick(i, "Roll against who? Low roll drinks", false, func(o):
		o.sort_custom(func(x, y): return G.players[x].shakers * 100 + G.players[x].tips > G.players[y].shakers * 100 + G.players[y].tips)
		return o)
	var d: Array = await N.agree("duel", [1 + randi() % 6, 1 + randi() % 6])
	_say("%s or %s?" % [G.players[i].name, G.players[k].name])
	deal_ = {kind = "duel", t = 0.0, who = [i, k], dice = d}
	for q in 7:
		G.sfx("dice", .9 + q * .05)
		await wait(.13)
	G.sfx("hit", 1.2)
	await wait(1.5)
	deal_.gone = 0.0
	await wait(.25)
	if d[0] == d[1]:
		_say("A tie", "Both of you drink")
		_follow(i)
		for q in [i, k]:
			G.drink(G.players[q], 1)
			_pop(q, "Drink!", Color("d9bcf5"))
			g[q].pop(-7)
		G.sfx("gulp")
		await wait(1.1)
		return
	var lost: int = i if d[0] < d[1] else k
	var won: int = k if lost == i else i
	_follow(lost)
	await wait(.4)
	_sip(lost, 1)
	var n := take(lost, 4)
	await wait(1.1)
	if n:
		_follow(won)
		await wait(.3)
		give(won, n)
		await wait(.6)

const LUCK := [["Happy hour", "6 tips, on the house", "ffb81c"], ["A toast", "Everyone takes a drink", "8a4cc4"], ["Split the bill", "The richest guest pays you 4", "ff6f9c"], ["Wrong stool", "Swap places with somebody", "7fe3d4"], ["Goodie bag", "Something from the snack stand", "ff8a1f"], ["Whip-round", "Everybody gives you 2 tips", "4fd0c2"]]
## A coaster turns over in the middle of the screen. Everyone sees the same side.
func _lucky(i: int) -> void:
	var p: Dictionary = G.players[i]
	_say("Lucky coaster")
	G.say("coaster")
	G.sfx("card")
	var luck: Array = await N.agree("luck", [randi() % 6, range(G.players.size()).filter(func(q): return q != i).pick_random(), ITEMS.keys().pick_random()])
	deal_ = {kind = "coaster", t = 0.0, flip = .75, face = LUCK[luck[0]]}
	await wait(.75)
	G.sfx("flip")
	await beat(i, 1.7)
	deal_.gone = 0.0
	if luck[0] < 4: G.then(["happy", "toast", "split", "stool"][luck[0]])
	match luck[0]:
		0:
			p.tips += 6
			g[i].mood = "happy"
			_coins(i, 6)
			_say("Happy hour", "%s earns 6 tips" % p.name)
			_pop(i, "+6")
		1:
			_wide()
			await wait(.4)
			for k in G.players.size():
				G.drink(G.players[k], 1)
				g[k].pop(6)
				_pop(k, "Cheers!")
			G.sfx("ding")
			_say("A toast", "Everyone takes a drink")
		2:
			var rich := range(G.players.size()).filter(func(k): return k != i)
			rich.sort_custom(func(a, b): return G.players[a].tips > G.players[b].tips)
			var k: int = rich[0]
			var n := mini(4, G.players[k].tips)
			G.players[k].tips -= n
			p.tips += n
			_coins(i, n)
			_say("Split the bill", "%s pays %s %d tips" % [G.players[k].name, p.name, n])
			_pop(i, "+%d" % n)
			bump[k] = 1.0
		3:
			_say("Wrong stool")
			await trade(i, luck[1])
		4:
			if p.items.size() < 2:
				p.items.append(luck[2])
				g[i].mood = "happy"
				G.sfx("join", 1.3)
				_pop(i, ITEMS[luck[2]].name)
				_say("Goodie bag", ITEMS[luck[2]].about)
			else:
				_say("Goodie bag", "Your hands are full. 5 tips instead")
				give(i, 5)
			await beat(i, .6)
		5:
			var n := 0
			for k in G.players.size(): if k != i: n += take(k, 2)
			await wait(.4)
			give(i, n)
			_say("Whip-round", "%s gets %d tips" % [p.name, n])
	await beat(i, .6)

## A row of choices, always in the same place. What the lit one does is written above it.
func _ask(words: Array, on_focus := Callable(), start := 0) -> int:
	var w := minf(270.0, (ui.size.x - 60) / words.size() - 16)
	var x := ui.size.x / 2 - (words.size() * (w + 16) - 16) / 2
	for k in words.size():
		var b := Btn.make(ui, words[k], Vector2(x + k * (w + 16), ui.size.y - 184), Vector2(w, 66), func(): chosen.emit(k), k, 30)
		if on_focus.is_valid(): b.focus_entered.connect(on_focus.bind(k))
		btns.append(b)
	for k in btns.size():
		btns[k].focus_neighbor_right = btns[k].get_path_to(btns[(k + 1) % btns.size()])
		btns[k].focus_neighbor_left = btns[k].get_path_to(btns[k - 1])
	btns[start].grab_focus()
	# somebody is taking their time
	var mine_ := btns[0].get_instance_id()
	for s in [11.0, 26.0]: get_tree().create_timer(s).timeout.connect(func(): if btns and btns[0].get_instance_id() == mine_: G.remark("idle"))
	if N.on:
		# nobody is kept waiting for long
		var late := get_tree().create_timer(20.0)
		late.timeout.connect(func(): if btns and btns[0].get_instance_id() == mine_: chosen.emit(start))
	var r: int = await chosen
	for b in btns: b.queue_free()
	btns.clear()
	about = []
	await get_tree().process_frame
	return r

## The end of a round. The game cards riffle past and stop on the one you are about to play.
func _next_mini() -> void:
	if await N.agree("nomini", no_minis and G.dev()):
		_say("Mini game skipped")
		await wait(1.0)
		return
	if mini_bag.is_empty():
		mini_bag = Mini.fits().map(func(q): return q.id)
		mini_bag.shuffle()
		mini_bag = await N.agree("bag", mini_bag)
	var next: String = mini_bag.pop_back()
	var m: Dictionary = Mini.LIST.filter(func(q): return q.id == next)[0]
	_say("Mini game time")
	G.say("mini")
	deal_ = {kind = "game", t = 0.0, id = next, face = [m.name, m.how]}
	var gap := .06
	while gap < .3:
		deal_.id = Mini.fits()[G._dice.randi() % Mini.fits().size()].id
		deal_.on = false
		G.sfx("tick", 1.3)
		await wait(gap)
		gap *= 1.22
	deal_.id = next
	deal_.on = true
	deal_.t = 0.0
	G.sfx("join")
	await wait(2.0)
	await _mini(m.id)

func _mini(id: String) -> void:
	Engine.time_scale = G.pace
	await G.cover()
	deal_ = {}
	world.visible = false
	ui.get_parent().visible = false
	await N.meet("mini")
	G.tune_for(id)
	var m := Mini.make(id)
	m.embedded = true
	m.round_no = round_no
	add_child(m)
	G.uncover()
	var order: Array = await m.over
	await G.cover()
	var pay := m.tips.duplicate()
	m.free()
	N.game = self
	N.turn_page()
	await N.meet("back")
	G.tune_for("board")
	world.visible = true
	ui.get_parent().visible = true
	cam.make_current()
	see = want
	gone = Vector4.ZERO
	_say("Tips are in" if order else "Game skipped")
	G.uncover()
	await wait(.7)
	if order.is_empty(): return
	for k in G.players.size():
		var n: int = pay[k]
		var i := G.players.find(order[k])
		order[k].tips += n
		if n:
			_pop(i, "+%d" % n)
			G.sfx("coin", 1.0 + k * .08)
			g[i].pop(5)
			await wait(.22)
	await wait(1.5)

## Two last shakers, so nobody has won until the lights go up. Not on the board: everybody gets down and lines up beside it.
var ended := false
const AWAY := 400.0
const LOW := -6.6        ## the floor down there
func _favours() -> void:
	active = -1
	await G.cover()
	ended = true
	guide = {}
	title = ""
	hint = ""
	var c := Kit.grp(world, 0, 0, AWAY)
	# behind them, a sunburst as big as the room
	Kit.paper(c, Kit.poly([[-90, -40], [90, -40], [90, 60], [-90, 60]]), "ff8a1f", Vector3(0, 0, 6))
	for i in 18: if i % 2 == 0: Kit.paper(c, Kit.poly([[0, 0], [cos(i * TAU / 36 - .1) * 110, sin(i * TAU / 36 - .1) * 110], [cos((i + 1) * TAU / 36 - .1) * 110, sin((i + 1) * TAU / 36 - .1) * 110]]), "ffa63e", Vector3(0, LOW, 6.1))
	Kit.paper(c, Kit.ell(9, 9, 64), "ffd84a", Vector3(0, LOW + 1.5, 6.2))
	# a floor, a carpet, and a plinth for the two that are left
	Kit.add(c, Kit.extrude(Kit.rrect(120, 40, .2), 0), Kit.flat("7d1f44"), Vector3(0, LOW - .06, 32), 1.0, {line = 0.0, rx = -PI / 2})
	for e in [[33.0, 11.0, 5.4, Kit.INK, -.04], [32.6, 10.6, 5.2, "ffb81c", -.03], [31.6, 9.6, 4.7, "d42a4a", -.02]]: Kit.add(c, Kit.extrude(Kit.rrect(e[0], e[1], e[2]), 0), Kit.flat(e[3]), Vector3(0, LOW + e[4], 19.2), 1.0, {line = 0.0, rx = -PI / 2})
	Kit.add(c, Kit.lathe([[0, 0], [3.3, 0], [3.3, .5], [2.8, .7], [2.6, 2.2], [3.0, 2.5], [3.0, 2.8], [0, 2.8]], 48), "cream", Vector3(0, LOW, 16.4), 1.0, {line = .004})
	Kit.add(c, Kit.lathe([[2.66, 1.2], [2.76, 1.3], [2.72, 1.75], [2.62, 1.8]], 48), Kit.flat("f03a22"), Vector3(0, LOW, 16.4), 1.0, {line = 0.0})
	Kit.bake(c)
	var left := []
	for d in [-1, 1]: left.append(Dress.shaker(c, Vector3(d * 1.35, LOW + 2.8, 16.4), 1.15))
	var bar_ := Sets.mover(c)
	Sets.bulbs(bar_, Vector3(-24, 9.4, 13.6), Vector3(24, 9.4, 13.6), 23, 2.6, .34)
	for q in prizes: q.node.visible = false
	die.visible = false
	for q in traps.values(): if is_instance_valid(q.node): q.node.visible = false
	var spots := [-12.0, -6.1, 6.1, 12.0]
	var full := G.players.size() > 4
	if full: spots = range(G.players.size()).map(func(i):
		var half_ := ceili(G.players.size() / 2.0)
		return -4.9 - (half_ - 1 - i) * 3.15 if i < half_ else 4.9 + (i - half_) * 3.15)
	for i in G.players.size():
		g[i].position = Vector3(spots[i], LOW, AWAY + 18.2 + (.9 if (i % 2 == 0 if full else i in [1, 2]) else 0.0))
		g[i].rotation = Vector3.ZERO
		g[i].scale = Vector3.ONE * (2.1 if not full else 1.55)
		g[i].face = -signf(spots[i]) * .35
		g[i].mood = "idle"
	G.uncover()
	_say("One last thing", "Two golden shakers left")
	G.sfx("join")
	await wait(2.0)
	for q in [["wins", "Mini game champion", "Most mini games won"], ["sips", "Thirstiest guest", "Most drinks"]]:
		var most: int = G.players.map(func(p): return p[q[0]]).max()
		_say(q[1], q[2])
		G.sfx("drum")
		await wait(1.7)
		var from: Node3D = left.pop_front()
		if most == 0:
			_say(q[1], "Nobody this time")
			from.queue_free()
			await wait(1.0)
			continue
		var who := range(G.players.size()).filter(func(i): return G.players[i][q[0]] == most)
		_say(q[1], "%s takes a golden shaker" % G.players[who[0]].name if who.size() == 1 else "%d of you take a golden shaker" % who.size())
		# up off the plinth and over to whoever earned it
		var won_ := []
		for i in who:
			var n := Dress.shaker(c, from.position, 1.15)
			won_.append(n)
			_hop(g[i], g[i].position + Vector3(0, 0, 2.4), .4, 2.2)
			g[i].mood = "happy"
			create_tween().tween_property(n, "position", Vector3(g[i].position.x, LOW + 5.6, g[i].position.z + 2.4 - AWAY), .55).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		from.queue_free()
		G.sfx("win")
		await wait(.6)
		for i in who:
			G.players[i].shakers += 1
			g[i].pop(10)
			_pop(i, "Golden shaker!", Color("ffd84a"))
			Fx.burst(world, g[i].position + Vector3(0, 6, 0), ["ffd84a", "fff0d0", "ffb81c"], 24, 9.0, .3)
		await wait(2.0)
		for n in won_: create_tween().tween_property(n, "scale", Vector3.ONE * .02, .25).set_ease(Tween.EASE_IN)
		for i in who:
			_hop(g[i], g[i].position - Vector3(0, 0, 2.4), .4, 1.6)
			g[i].mood = "idle"
		await wait(.6)
	for q in g: q.mood = "happy"

# ---------- picture ----------
func _exit_tree() -> void: Engine.time_scale = G.pace

func _rush() -> bool: return not N.on and active >= 0 and not G.players[active].human

func _process(dt: float) -> void:
	t += dt
	B.move(parts, t, dt)
	_tool_words()
	if world.visible:
		var rush: bool = _rush() and Input.is_action_pressed("hit0") and not get_tree().paused
		Engine.time_scale = G.pace * (2.6 if rush else 1.0)
	_spin(dt)
	_cam(minf(dt, .1))
	for q in prizes:
		if q.fly: continue
		q.shine.rotation.y = sin(t * 1.7) * .3
		# somebody is standing there: it floats beside them instead of in front of their face
		var here_ := range(G.players.size()).any(func(i): return G.players[i].pos == q.at and g[i].position.distance_to(q.node.position) < 3)
		q.shine.position = q.shine.position.lerp(Vector3(2.7 if here_ else 0.0, 1.5 + sin(t * 2.4) * .14 + (.5 if here_ else 0.0), -1.5 if here_ else -.5), minf(1, dt * 9))
		q.halo.rotation.y = t * .5
	_feet()
	for p in pops: p.t += dt
	pops = pops.filter(func(p): return p.t < 1.5)
	if deal_:
		deal_.t += dt
		if deal_.has("gone"):
			deal_.gone += dt
			if deal_.gone > .22: deal_ = {}
	for i in G.players.size():
		purse[i] = move_toward(purse[i], G.players[i].tips, dt * maxf(9, absf(G.players[i].tips - purse[i]) * 4))
		bump[i] = move_toward(bump[i], 0, dt * 4)
	ui.queue_redraw()

## Shade under everybody's feet. It stays on whatever is below them while they are in the air, and is gone over a drop.
func _feet() -> void:
	for i in G.players.size():
		var p: Vector3 = g[i].position
		var y := -99.0
		if ended: y = LOW
		else:
			for id in B.MAP:
				var q: Vector3 = B.pos(id)
				var d := Vector2(p.x - q.x, p.z - q.z).length()
				if d < (2.35 if B.kind(id) == "S" else 1.6) and q.y + TOP < p.y + .25: y = maxf(y, q.y + TOP)
				# over the road between two spaces on the same floor
				elif d < 6.5 and riding != i and q.y <= p.y and p.y - q.y < 3.0: y = maxf(y, q.y + .08)
		var n: Node3D = feet[i]
		n.visible = g[i].visible and y > -90 and p.y - y < 6
		if not n.visible: continue
		n.position = Vector3(p.x + .12, y + .02, p.z + .02)
		n.scale = Vector3(.72, 1, .36) * g[i].scale.x * clampf(1 - (p.y - y) * .13, .35, 1)

func _paint() -> void:
	if shop_:
		_counter()
		return
	if guide: _ahead()
	if ways_:
		for k in ways_.size():
			var on_: bool = k < btns.size() and btns[k].has_focus()
			var a := cam.unproject_position(B.pos(ways_[k]) + Vector3(0, 1.3, 0)) + Vector2(0, (sin(t * 7) * 6 if on_ else 0.0) - 26)
			var z := 1.5 if on_ else 1.0
			ui.draw_colored_polygon(PackedVector2Array([a + Vector2(-25, -25) * z, a + Vector2(25, -25) * z, a + Vector2(0, 14) * z]), UI.INK)
			ui.draw_colored_polygon(PackedVector2Array([a + Vector2(-16, -20) * z, a + Vector2(16, -20) * z, a + Vector2(0, 5) * z]), Color("ffb81c") if on_ else UI.CREAM)
	if num != "" and active >= 0: UI.big(ui, num, cam.unproject_position(g[active].position + Vector3(0, 3.5, 0)), 72, Color("ffd84a"), Color("8f1030"))
	var put := []
	for p in pops:
		var a := cam.unproject_position(g[p.i].position + Vector3(0, (6.4 if ended else 3.3) + minf(p.t * 2, 1) * .9 + p.n * 1.3, 0))
		if num != "" and p.i == active: a.y -= 58
		# never half off the screen
		var half := UI.display().get_string_size(Words.t(p.s), HORIZONTAL_ALIGNMENT_LEFT, -1, 44).x / 2 + 34
		a.x = clampf(a.x, half, maxf(half, ui.size.x - half))
		var box := Rect2(a.x - half + 20, a.y - 24, half * 2 - 40, 48)
		for q in 4:
			for o in put: if box.intersects(o): box.position.y = o.position.y - 50
		put.append(box)
		a.y = box.position.y + 24
		UI.big(ui, p.s, a, int(44 * minf(1, .4 + p.t * 5)), p.c, Color("8f1030"))
	for k in btns.size(): if k < about.size() and btns[k].has_focus(): UI.strip(ui, about[k], ui.size.y - 214)
	if title != "": UI.sign_(ui, title, hint)
	if intro: return
	var keys := [["Esc", "Start", "Menu"]]
	if _rush(): keys.push_front(["Hold Space", "Hold A", "Speed up"])
	UI.legend(ui, keys)
	_corner()
	_cards()
	if deal_: _big_card()

## Where the game stands: the round, and how far the shaker is for whoever is up.
func _corner() -> void:
	UI.corner(ui, Words.t("Last round" if round_no >= G.rounds else "Round %d of %d" % [round_no, G.rounds]), round_no >= G.rounds)

func _rank(p: Dictionary) -> int: return G.players.filter(func(q): return q.shakers * 1000 + q.tips > p.shakers * 1000 + p.tips).size()

func _cards() -> void:
	var n := G.players.size()
	var slim := n > 4
	var space := 14.0 if not slim else 7.0
	var cw := minf(276, (ui.size.x - (40 if not slim else 24)) / n - space)
	var x0 := ui.size.x / 2 - (cw + space) * n / 2.0 + space / 2
	for i in n:
		var p: Dictionary = G.players[i]
		var up: float = (12.0 if i == active else 0.0) + 9 * bump[i]
		var r := Rect2(x0 + i * (cw + space), ui.size.y - (92 if not slim else 98) - up, cw, 78 if not slim else 88)
		if slim:
			if i == pick_: UI.cut(ui, r.grow(7), Color("ffd84a"), i, 6)
			UI.cut(ui, r, G.colour(p), i, 6 if i == active or i == pick_ else 4)
			UI.text(ui, p.name, r.position + Vector2(12, 20), UI.fit(p.name, 22, cw - 50), UI.INK, null, 0)
			if range(n).any(func(k): return _rank(G.players[k]) > 0): UI.text(ui, Verdict.NTH[_rank(p)], r.position + Vector2(cw - 12, 20), 15, UI.INK, UI.body(), 2)
			var y_ := r.position.y + 43
			Icon.coin(ui, Vector2(r.position.x + 21, y_), 9)
			UI.text(ui, "%d" % roundi(purse[i]), Vector2(r.position.x + 34, y_), 19, UI.INK, UI.body(), 0)
			Icon.shaker(ui, Vector2(r.position.x + cw - 42, y_), 11)
			UI.text(ui, "%d" % p.shakers, Vector2(r.position.x + cw - 27, y_), 19, UI.INK, UI.body(), 0)
			y_ += 25
			Icon.glass(ui, Vector2(r.position.x + 21, y_), 10)
			UI.text(ui, "%d" % p.sips, Vector2(r.position.x + 34, y_), 19, UI.INK, UI.body(), 0)
			for q in p.items.size(): Icon.item(ui, p.items[q], Vector2(r.position.x + cw - 22 - q * 25, y_), 10)
			continue
		if i == pick_: UI.cut(ui, r.grow(11), Color("ffd84a"), i, 6)
		UI.cut(ui, r, G.colour(p), i, 6 if i == active or i == pick_ else 4)
		UI.text(ui, p.name, r.position + Vector2(18, 25), UI.fit(p.name, 28, cw - 110), UI.INK, null, 0)
		var place_: String = "" if range(G.players.size()).all(func(k): return _rank(G.players[k]) == 0) else Verdict.NTH[_rank(p)]
		var who_: String = (UI.who(p) + ("  " if place_ else "") if p.owner else "") + place_
		UI.text(ui, who_, r.position + Vector2(cw - 18, 23), 17, UI.INK, UI.body(), 2)
		var y := r.position.y + 55
		var x := r.position.x + 30
		Icon.coin(ui, Vector2(x, y), 11)
		UI.text(ui, "%d" % roundi(purse[i]), Vector2(x + 18, y), 23, UI.INK, UI.body(), 0)
		x += cw * .27
		Icon.shaker(ui, Vector2(x, y), 13)
		UI.text(ui, "%d" % p.shakers, Vector2(x + 18, y), 23, UI.INK, UI.body(), 0)
		x += cw * .22
		Icon.glass(ui, Vector2(x, y), 12)
		UI.text(ui, "%d" % p.sips, Vector2(x + 18, y), 23, UI.INK, UI.body(), 0)
		for q in p.items.size(): Icon.item(ui, p.items[q], Vector2(r.position.x + cw - 30 - q * 32, y), 13)

func _big_card() -> void:
	var c := Vector2(ui.size.x / 2, ui.size.y * .45)
	var u: float = deal_.t
	var in_ := minf(1, u * 5)
	var k := in_ * (1 + .25 * exp(-u * 8) * sin(u * 22))
	if deal_.has("gone"): k = maxf(.01, 1 - deal_.gone / .22)
	if deal_.kind == "game":
		k = 1.0 + (.18 * exp(-u * 9) if deal_.on else 0.0)
		ui.draw_rect(Rect2(Vector2.ZERO, ui.size), Color(UI.INK, .55))
		ui.draw_set_transform(c, 0, Vector2.ONE * k)
		UI.cut(ui, Rect2(-210, -170, 420, 330), Color("0b4a58") if not deal_.on else Color("f03a22"), 1, 8)
		ui.draw_circle(Vector2(0, -52), 98, Color("ffb81c"))
		ui.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		ui.draw_texture_rect(Mini.icon(deal_.id), Rect2(-108, -160, 216, 216), false)
		if deal_.on: UI.text(ui, deal_.face[0], Vector2(0, 102), UI.fit(deal_.face[0], 46, 380), UI.CREAM)
		ui.draw_set_transform(Vector2.ZERO)
		if deal_.on: UI.strip(ui, deal_.face[1], c.y + 214)
		return
	if deal_.kind == "duel":
		_dice_card(c, k, u)
		return
	# a coaster: one side a question, the other what you get
	var half: float = deal_.flip
	var turn := clampf((u - half) / .3, 0, 1)
	var sx := absf(cos(turn * PI))
	ui.draw_set_transform(c, 0, Vector2(maxf(.02, sx), 1) * k)
	var face: Array = deal_.face
	for q in [[176, UI.INK], [168, Color(face[2]) if turn > .5 else Color("7fe3d4")], [146, UI.CREAM], [138, Color(face[2]) if turn > .5 else Color("7fe3d4")]]: ui.draw_circle(Vector2.ZERO, q[0], q[1], true, -1, true)
	if turn > .5:
		UI.text(ui, face[0], Vector2(0, -14), UI.fit(face[0], 48, 236), UI.INK)
		UI.text(ui, face[1], Vector2(0, 34), UI.fit(face[1], 20, 226, UI.body()), UI.INK, UI.body())
	else: UI.text(ui, "?", Vector2(0, 0), 170, UI.INK)
	ui.draw_set_transform(Vector2.ZERO)


## Two dice the size of dinner plates, each on its owner's colour.
func _dice_card(c: Vector2, k: float, u: float) -> void:
	ui.draw_rect(Rect2(Vector2.ZERO, ui.size), Color(UI.INK, .5 * minf(1, k)))
	var down := u > .95
	for q in 2:
		var p: Dictionary = G.players[deal_.who[q]]
		var n: int = deal_.dice[q]
		var low: bool = down and n <= deal_.dice[1 - q]
		var at_ := c + Vector2(-190 if q == 0 else 190, 0)
		ui.draw_set_transform(at_, 0, Vector2.ONE * k * (1.0 if not down or low else 1.08))
		UI.cut(ui, Rect2(-158, -176, 316, 366), G.colour(p), q, 8)
		UI.text(ui, p.name, Vector2(0, -136), UI.fit(p.name, 40, 280), UI.INK)
		var turn := 0.0 if down else sin(u * 21 + q * 2) * .5
		var up := 0.0 if down else -absf(sin(u * 12 + q)) * 34
		ui.draw_set_transform(at_ + Vector2(0, 6 + up) * k, turn, Vector2.ONE * k)
		ui.draw_style_box(UI._box(UI.INK, 30), Rect2(-87, -87, 174, 174))
		ui.draw_style_box(UI._box(Color("a81c2c"), 24), Rect2(-78, -78, 156, 156))
		ui.draw_style_box(UI._box(Color("f03a22"), 24), Rect2(-78, -78, 156, 144))
		var see_: int = n if down else 1 + (int(u * 16) + q * 3) % 6
		for d in {1: [[0, 0]], 2: [[-1, 1], [1, -1]], 3: [[-1, 1], [0, 0], [1, -1]], 4: [[-1, 1], [1, 1], [-1, -1], [1, -1]], 5: [[-1, 1], [1, 1], [0, 0], [-1, -1], [1, -1]], 6: [[-1, 1], [-1, 0], [-1, -1], [1, 1], [1, 0], [1, -1]]}[see_]: ui.draw_circle(Vector2(d[0] * 38, d[1] * 38 - 5), 14, UI.CREAM, true, -1, true)
		ui.draw_set_transform(at_, 0, Vector2.ONE * k)
		if down and low: UI.text(ui, "Drinks", Vector2(0, 126), 34, Color("8f1030"))
	ui.draw_set_transform(Vector2.ZERO)
