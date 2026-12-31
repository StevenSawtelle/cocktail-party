extends Parlor
## Mexico. Two dice, high one first. Roll up to three times and keep the last. Doubles beat numbers, and 2 with 1 beats the
## lot. Every round the best roll scores 3, the next 2, then 1, and the lowest nothing. Mexico is worth 3 more, and the last
## round counts double. The board on the wall has every roll in order, climbing from the worst to the best.
var dice := []
var rolls := {}            ## seat: [high, low] this round
var left := 0
var face_ := []            ## what is on the table now
var saying := ""
var tag_ := {}             ## what each roll was worth, once the round is over
var cell := {}             ## worth of a roll: where it is on the wall

func _ready() -> void:
	close_up(20.0, 12.4, Vector3(0, 1.95, .7))
	_begin()

func _play() -> void:
	await deal()
	level()
	_room()
	sit()
	tag_ = {}
	rolls.clear()
	face_ = []
	saying = ""
	turn_ = -1
	board = {}
	for s in S: s.merge({score = 0, card = ""}, true)
	var who: int = await N.agree("first", randi() % 4)
	await countdown("Roll high")
	live = true
	var n := int(tu("rounds"))
	for k in n:
		var l := range(4).map(func(j): return S[(who + j) % 4])
		stands(k + 1, n)
		Dress.say(top, "Last round. Double points!" if k == n - 1 and n > 1 else "Highest roll wins")
		G.sfx("ding")
		await wait(1.1)
		rolls.clear()
		tag_ = {}
		for s in l: await _turn(s, int(tu("rolls")))
		await _judge(2 if k == n - 1 and n > 1 else 1)
		who = (who + 1) % 4
	await wrap_up("That's the last roll!")

static func worth(q: Array) -> int:
	var hi := maxi(q[0], q[1])
	var lo := mini(q[0], q[1])
	return 1000 if hi == 2 and lo == 1 else 100 + hi if hi == lo else hi * 10 + lo
static func called(q: Array) -> String:
	var w := worth(q)
	return "Mexico!" if w == 1000 else "Double %d" % q[0] if w > 100 else str(w)

func _turn(s: Dictionary, most: int) -> void:
	turn_ = s.p.slot
	face_ = []
	saying = ""
	for d in dice: d.visible = false
	left = most
	var used := 0
	while left > 0:
		Dress.say(top, ("Your roll" if you(s) else "%s rolls" % s.p.name) if used == 0 else "Again!")
		if used == 0: await N.decide(s.p, "go", _bot_go if G.auto else _my_go, _bot_go)
		var v: Array = await N.agree("dice", [randi_range(1, 6), randi_range(1, 6)])
		left -= 1
		used += 1
		saying = ""
		rolls.erase(s.p.slot)
		G.sfx("card", .8)
		s.g.pop(8)
		for i in 2: throw_(dice[i], v[i], Vector3(s.x * .75, 1.6, s.z + .6), Vector3(-.95 + i * 1.9, 1.19, 1.0 + (i % 2) * .15), .6 + i * .08)
		await wait(.3)
		G.sfx("hit", 1.6)
		await wait(.5)
		face_ = [maxi(v[0], v[1]), mini(v[0], v[1])]
		rolls[s.p.slot] = face_
		saying = called(face_)
		var w := worth(face_)
		if w == 1000:
			G.sfx("win", 1.2)
			kick(.2)
			Fx.burst(W, Vector3(0, 1.6, .8), ["f03a22", "0fa39a", "ffb81c", "ff6f9f"], 20, 5.5, .15, .45)
			s.g.mood = "happy"
			await wait(1.3)
			s.g.mood = "idle"
			break
		G.sfx("ding" if w > 60 else "blip")
		await wait(.55)
		if left == 0: break
		Dress.say(top, "Keep it?" if you(s) else "%s is thinking" % s.p.name)
		if await N.decide(s.p, "keep", _bot_keep if G.auto else _my_keep, _bot_keep) == 0: break
	await wait(.35)

func _my_go() -> int:
	await choose([{at = Vector2(ui.size.x / 2, ui.size.y * .785), size = Vector2(230, 70), text = "Roll"}], 0, tu("think"))
	return 0
func _bot_go() -> int:
	await wait(randf_range(.35, .7))
	return 0

func _my_keep() -> int:
	var c := Vector2(ui.size.x / 2, ui.size.y * .785)
	return await choose([{at = c - Vector2(140, 0), size = Vector2(260, 76), text = "Keep %s" % called(face_)}, {at = c + Vector2(140, 0), size = Vector2(260, 76), text = "Roll again", sub = "1 roll left" if left == 1 else "%d rolls left" % left}], 0, tu("think"))

func _bot_keep() -> int:
	await wait(randf_range(.6, 1.1))
	var w := worth(face_)
	var others := rolls.keys().filter(func(k): return k != turn_).map(func(k): return worth(rolls[k]))
	if others: return 0 if w > others.max() or w >= 61 or randf() < .08 else 1
	return 0 if w >= (54 if skill() > .3 else 43) else 1

## Best roll 3, then 2, then 1, then nothing. The same roll scores the same.
func _judge(times: int) -> void:
	turn_ = -1
	face_ = []
	saying = ""
	for d in dice: d.visible = false
	Dress.say(top, "And the best is...")
	G.sfx("drum")
	await wait(1.1)
	var best := []
	var low_ := []
	for s in S:
		var w := worth(rolls[s.p.slot])
		var over := S.filter(func(o): return worth(rolls[o.p.slot]) > w).size()
		var got: int = ((3 - over) + (3 if w == 1000 else 0)) * times
		s.score += got
		tag_[s.p.slot] = got
		if over == 0: best.append(s)
		if got == 0: low_.append(s)
		s.g.pop(8 if got else -8)
		s.g.mood = "happy" if over == 0 else "sad" if got == 0 else "idle"
		pop("+%d" % got if got else "Nothing", s.x, s.z, G.loud(s.p) if got else Color("ff8d74"), .8)
		if got == 0:
			s.hot = true
			if s.p.human: G.buzz(s.p)
	Dress.say(top, "%s rolled best" % ("You" if best.size() == 1 and you(best[0]) else best[0].p.name if best.size() == 1 else "%s and %s" % [best[0].p.name, best[1].p.name] if best.size() == 2 else "Everybody"))
	G.sfx("coin")
	await wait(2.0)
	for s in S:
		s.hot = false
		s.g.mood = "idle"

func draw_on() -> void:
	var seen := {}
	for s in S:
		if not rolls.has(s.p.slot): continue
		var w := worth(rolls[s.p.slot])
		if s.p.slot != turn_: tag(s, called(rolls[s.p.slot]), Color("ffd84a") if w > 100 else UI.CREAM, 2.25)
		# a counter in their colour beside their roll on the wall
		var a := at(cell[w]) + Vector2(seen.get(w, 0) * 13, 0)
		seen[w] = seen.get(w, 0) + 1
		var k: float = 1 + (.12 * sin(now * 7) if s.p.slot == turn_ else 0.0)
		ui.draw_circle(a, 13 * k, UI.INK, true, -1, true)
		ui.draw_circle(a, 9 * k, G.colour(s.p), true, -1, true)
	if saying != "" and turn_ >= 0: UI.big(ui, saying, at(Vector3(0, 2.7, .6)), 68, Color("ffd84a") if face_ and worth(face_) > 100 else UI.CREAM, Color("8f1030"))
	if turn_ >= 0 and opts.is_empty():
		var o := rolls.keys().filter(func(k): return k != turn_)
		if o:
			o.sort_custom(func(a, b): return worth(rolls[a]) < worth(rolls[b]))
			tip("Best so far: %s" % called(rolls[o[-1]]).trim_suffix("!"))

func _room() -> void:
	Places.plaza(W, cam)
	var g := Kit.grp(W)
	table("0f8f56", "e02a1e")
	# a round of red inside white inside green
	for e in [[4.1, 2.45, "fff0d0", .425], [3.75, 2.2, "e02a1e", .43], [2.9, 1.65, "c92318", .435]]: Kit.add(g, Kit.extrude(Kit.ell(e[0], e[1], 56), 0), Kit.flat(e[2]), Vector3(0, e[3], .5), 1.0, {line = 0.0, rx = -PI / 2})
	_ladder(g)
	for x in [-10.8, 10.8]: Sets.cactus(g, Vector3(x, .7, -5.6), 1.15)
	for x in [-10.8, 10.8]: Props.cut(g, Kit.bez(-.8, 1.2, [[.8, 1.2], [.6, 0], [-.6, 0]]), "tomato", Vector3(x, 0, -5.3), .5, {inset = .08})
	Kit.bake(g)
	dice = [die(W, Vector3(-.95, .98, 1), 1.12, "1fa862", "fff0d0"), die(W, Vector3(.95, .98, 1), 1.12, "fff0d0", "e02a1e")]
	for d in dice: d.visible = false

## Every roll there is, one stair each. Worst at the bottom left in red, best at the top right in green.
func _ladder(g: Node3D) -> void:
	var o := Vector3(0, 3.35, -6.5)
	Props.cut(g, Kit.rrect(14.9, 3.8, .25), "mustard", o, .2, {inset = .09})
	Kit.paper(g, Kit.rrect(14.4, 3.3, .15), "12263a", o + Vector3(0, 0, .13))
	cell.clear()
	var l := []
	for hi in range(3, 7): for lo in range(1, hi): l.append([hi, lo])
	for i in range(1, 7): l.append([i, i])
	l.append([2, 1])
	var n := l.size()
	for i in n:
		var u := i / (n - 1.0)
		var x := (i - (n - 1) / 2.0) * .67
		var y := -1.12 + u * 1.12
		var c := Color("e02a1e").lerp(Color("fff0d0"), u * 2) if u < .5 else Color("fff0d0").lerp(Color("1fa862"), u * 2 - 1)
		Kit.paper(g, Kit.poly([[x - .315, -1.56], [x + .315, -1.56], [x + .315, y], [x - .315, y]]), c.to_html(false), o + Vector3(0, 0, .14))
		for k in 2:
			var p := o + Vector3(x, y + .33 + (1 - k) * .54, .15)
			Kit.paper(g, Kit.rrect(.5, .5, .1), "ffd84a" if i == n - 1 else "fff0d0", p)
			for e in PIPS[l[i][k]]: Kit.paper(g, Kit.ell(.052, .052, 10), "e02a1e" if i < n - 1 else "0a6b46", p + Vector3(e[0] * .14, e[1] * .14, .01))
		cell[worth(l[i])] = o + Vector3(x, y - .2, .2)
	Kit.text3(g, "Worst", .46, "ff8d74", o + Vector3(-5.9, 1.12, .16))
	Kit.paper(g, Kit.poly([[-4.6, 1.06], [1.2, 1.06], [1.2, .88], [1.75, 1.12], [1.2, 1.36], [1.2, 1.18], [-4.6, 1.18]]), "fff0d0", o + Vector3(0, 0, .16))
	Kit.text3(g, "Best", .46, "7fe0a8", o + Vector3(2.75, 1.14, .16))
