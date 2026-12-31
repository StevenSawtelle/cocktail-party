extends Mini
## The Usual. A regular gives you an order. Everyone's is different but just as long.
## Make it from memory, then all the drinks are judged side by side and the worst maker is out.
## Every regular orders in their own way: some chatter, some mumble, some only point, some cannot decide.
## The last thing you do is shake it, as fast as you can.
const ASK := {
	glass = {q = "Which glass?", say = "In a %s", o = ["martini glass", "tall glass", "coupe", "short glass"]},
	ice = {q = "How much ice?", say = "%s", o = ["no ice", "one ice cube", "two ice cubes", "three ice cubes"]},
	spirit = {q = "Which bottle?", say = "A good pour of %s", o = ["gin", "rum", "bitters", "melon"]},
	mixer = {q = "Topped with what?", say = "Topped with %s", o = ["lime", "orange", "cola", "cream"]},
	rim = {q = "What on the rim?", say = "%s on the rim", o = ["salt", "chili", "sugar", "nothing"]},
	garnish = {q = "Which garnish?", say = "Garnish it with %s", o = ["an olive", "a cherry", "a lemon", "mint"]},
	extra = {q = "Anything else?", say = "And %s", o = ["a paper umbrella", "a stripy straw", "a sparkler", "a tiny sword"]},
}
const STEPS := ["glass", "ice", "spirit", "mixer", "rim", "garnish", "extra"]
const SPIRIT := [["b8f1ff", "2f9bd0", "e2faff"], ["b5561f", "6e2a12", "d98a4a"], ["ff2f4a", "980a3c", "ff8f9d"], ["a8c92f", "467a22", "dcee8c"]]
const ORDER_MIX := ["lime", "orange", "cola", "cream"]
const MIXER := [["7fd15a", "2b7d3a", "c5f0a8"], ["ff8a1f", "cc3d0c", "ffc27a"], ["6b2f1a", "35121a", "a86a48"], ["fff0d0", "e8b98a", "ffffff"]]
const RIM := ["ffffff", "f03a22", "ff9fc0"]
## How each regular talks. Everyone gets the same sort of customer, so it is fair.
const WAYS := {plain = "%s orders", chat = "%s talks too much", rush = "%s is in a hurry", show = "%s only points", mind = "%s can't decide", mumble = "%s mumbles"}
const CHAT := ["My ex always had %s", "Last week it was %s. Never again", "My doctor says no more %s", "I once knew a parrot who liked %s", "Not %s. I hate that"]

var front: Node3D
var bench: Node3D
var guest: Garnish
var drink: Node3D
var glass: Glass
var props := []
var order := {}
var made := {}
var lines := []          ## {s, struck, tick}
var opts := []
var cur := 0
var step := ""
var clock := 0.0
var limit := 1.0
var used := 0.0
var picking := false
var going := []
var gone := []
var judged := []         ## the maker of each drink on show
var shown := 0           ## how many parts have been judged so far
var night := 0
var pour_to := 0.0
var shake := -1.0           ## how shaken the drink is, 0 to 1, or -1 when it is not being shaken
var shake_side := 0
var way := "plain"
var shown_ := {}            ## what a pointing customer is holding up
var repeated := false       ## you may ask the customer to repeat one thing, once
signal picked(i: int)

func _ready() -> void:
	view = Vector2(17.2, 9.7)
	aim = Vector3(0, 3.05, .9)
	stage(true, "kitchen")
	set_meta("pausable", true)
	top = Dress.canopy(self, 6.75)
	top.node.scale = Vector3.ONE * .74
	front = Kit.grp(self)
	bench = Kit.grp(self)
	bench.visible = false
	for p in G.players:
		var s := {p = p, score = 0, right = 0, used = 0.0, card = ""}
		s.g = Garnish.make(self, p.ch, Vector3(-6.6, 0, -.6), 1.15)
		s.g.visible = p.human
		if p.human and me.is_empty(): me = s
		S.append(s)
	ui.draw.connect(_paint)
	_begin()

func _play() -> void:
	used = 0
	repeated = false
	going = S.duplicate()
	gone.clear()
	for s in S:
		s.merge({score = 0, right = 0, r = 0, used = 0.0, card = "", want = {}, sheet = {}}, true)
	_home()
	await deal()
	var plans := []
	for n in 3: plans.append(_think_up(n))
	await countdown("Remember your order")
	for n in 3:
		stands(n + 1, 3, "Order")
		await _serve(n, plans[n])
	gone.reverse()
	finish(going + gone)

## Just you at the bar, waiting for a customer.
func _home() -> void:
	judged = []
	lines.clear()
	bench.visible = false
	front.visible = true
	for s in S:
		s.g.mood = "idle"
		s.g.position = Vector3(-6.6, 0, -.6)
		s.g.visible = s == me

func _name(k: String, i: int) -> String: return ASK[k].o[i]

func _cap(s: String) -> String: return s[0].to_upper() + s.substr(1)

## All the orders are settled before the round. Same parts and same length for everyone, different answers.
func _think_up(n: int) -> Dictionary:
	# always a glass and a bottle, then whatever fits
	var rest := STEPS.filter(func(k): return k not in ["glass", "spirit"])
	rest.shuffle()
	var want := ["glass", "spirit"] + rest.slice(0, int(tu("parts")) + n - 2)
	var ks := STEPS.filter(func(k): return k in want)
	# deal each question's four answers out, so no two players share one
	var a := range(4).map(func(_i): return {})
	for k in ks:
		var deck := range(4)
		deck.shuffle()
		for i in 4: a[i][k] = deck[i]
	var how: String = [["chat", "rush"], ["show", "mumble"], ["mind", "chat"]][n].pick_random()
	return {ks = ks, a = a, swap = ks.pick_random(), by = randi_range(1, 3), who = randi() % 4, way = how, talk = CHAT.duplicate(), at = [1, ks.size() - 1], decoy = randi_range(1, 3), pick = randi() % CHAT.size()}

func _serve(n: int, pre: Dictionary) -> void:
	night = n
	var ks: Array = pre.ks
	for s in going:
		s.want = pre.a[s.p.slot].duplicate()
		if pre.way == "mind": s.want[pre.swap] = (s.want[pre.swap] + pre.by) % 4
		s.card = "Mixing"
	for s in going: if s != me and N.drives(s.p): _bot(s)
	if me in going: await _mine(n, pre)
	else:
		Dress.say(top, "%d still in" % going.size())
		await wait(1.2)
	if N.wired:
		Dress.say(top, "Waiting for the others")
		await N.meet("made", .1, 60)
		# somebody left halfway through: a bot finishes their drink
		if N.boss: for s in going: if not s.sheet.has(n): _bot(s)
	var worst: int = await N.agree("out", _worst(n))
	await _judge(n, ks, S[worst])

func _right(s: Dictionary, n: int) -> int:
	var m: Dictionary = s.sheet.get(n, {})
	return s.want.keys().filter(func(k): return m.get(k, -1) == s.want[k]).size()

## Fewest right is out. If that is a tie, the slower one.
func _worst(n: int) -> int:
	var l := going.duplicate()
	l.sort_custom(func(a, b): return _right(a, n) < _right(b, n) if _right(a, n) != _right(b, n) else a.used > b.used)
	return l[0].p.slot

func _bot(s: Dictionary) -> void:
	var m := {}
	for k in s.want: m[k] = s.want[k] if randf() < [.6, .74, .88][G.opt.bots] - night * .05 else (s.want[k] + randi_range(1, 3)) % 4
	N.req("made", [s.p.slot, night, m, s.used + randf_range(8, 16)])

## Your own customer, then your workbench.
func _mine(n: int, pre: Dictionary) -> void:
	var ks: Array = pre.ks
	made.clear()
	lines.clear()
	order = pre.a[me.p.slot].duplicate()
	var pool := range(Garnish.CAST.size()).filter(func(i): return not G.players.any(func(p): return p.ch == i))
	var who: int = pool[(pre.who + me.p.slot + n) % pool.size()]
	guest = Garnish.make(front, who, Vector3(11, 0, .6), 1.5)
	guest.walk = true
	var t := create_tween()
	t.tween_property(guest, "position:x", 4.9, .7).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	await t.finished
	guest.walk = false
	me.g.alert = 1.0
	way = pre.way
	Dress.say(top, WAYS[way] % guest.CAST[who].n)
	G.sfx("join", .8)
	await wait(1.0)
	var slow: float = 1.15 - .1 * n
	if way == "rush": slow = .55
	if way == "show": slow = 1.25
	slow *= tu("talk")
	var said := 0
	for k in ks:
		var s: String = _cap(ASK[k].say % _name(k, order[k]))
		if way == "chat" and ks.find(k) in pre.at:
			# a perfectly good wrong answer, said with confidence
			_line(CHAT[(pre.pick + said) % CHAT.size()] % _name(k, (order[k] + pre.decoy) % 4), "")
			lines[-1].aside = true
			said += 1
			await wait(slow)
		if way == "show": _hold_up(k, order[k])
		else: _line(_mumble(s) if way == "mumble" else s, k)
		await wait(slow)
	_put_down()
	if way == "mind":
		await wait(.4)
		var k: String = pre.swap
		order[k] = me.want[k]
		for l in lines: if l.k == k: l.struck = true
		_line("No, wait. Make that %s" % _name(k, order[k]), k)
		await wait(slow + .4)
	Dress.say(top, "Got all that?")
	await wait(1.1)
	await sweep()
	lines.clear()
	_put_down()
	guest.queue_free()
	me.g.alert = 0.0
	front.visible = false
	bench.visible = true
	_bench()
	unsweep()
	limit = ks.size() * tu("each")
	clock = 0
	for k in ks:
		if clock >= limit: break
		await _choose(k)
	picking = false
	await _shake()
	used += clock
	Dress.say(top, "Order up!")
	G.sfx("join")
	N.req("made", [me.p.slot, n, made.duplicate(), used])
	await wait(.6)

## Vowels are for people with time.
func _mumble(s: String) -> String:
	var o := ""
	for i in s.length():
		var c := s[i]
		if i and c in "aeiou" and s[i - 1] != " ": continue
		o += c
	return o + "..."

func _hold_up(k: String, i: int) -> void:
	_put_down()
	var g := Kit.grp(front, 1.5, .5, 1.6)
	_prop(g, k, i)
	shown_ = {n = g, none = k == "rim" and i == 3, k = k}
	create_tween().tween_property(g, "scale", Vector3.ONE * 1.35, .22).from(Vector3.ONE * .05).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	G.sfx("pop", 1.2)
	guest.pop(6)
	guest.punch = true
	await wait(.2)
	if is_instance_valid(guest): guest.punch = false

func _put_down() -> void:
	if shown_ and is_instance_valid(shown_.n): shown_.n.queue_free()
	shown_ = {}

## Left, right, left, right. The clock is still running, and ties go to the quicker barkeep.
func _shake() -> void:
	if not glass or clock >= limit: return
	for p in props: p.queue_free()
	props.clear()
	Dress.say(top, "Shake it!")
	shake = 0.0
	shake_side = 0
	while shake < 1 and clock < limit:
		await get_tree().process_frame
		if G._pause: continue
		var d := get_process_delta_time()
		clock += d
		shake = maxf(0, shake - d * .12)
		var hit := 0
		if G.auto: hit = (-1 if shake_side >= 0 else 1) if randf() < d * 7 else 0
		elif Input.is_action_just_pressed("left"): hit = -1
		elif Input.is_action_just_pressed("right"): hit = 1
		elif Input.is_action_just_pressed("shove") or Input.is_action_just_pressed("hop"): hit = -shake_side if shake_side else 1
		if hit and hit != shake_side:
			shake_side = hit
			shake += .085 * tu("shake")
			G.sfx("rim", .9 + shake * .6)
			if is_instance_valid(drink):
				drink.position.x = -4.0 + hit * .32
				drink.rotation.z = hit * -.16
	shake = -1.0
	if is_instance_valid(drink):
		drink.position.x = -4.0
		drink.rotation.z = 0
	Fx.burst(bench, Vector3(-4, 3.4, 1.4), ["ffb81c", "fff0d0", "ff9fc0"], 14, 5.0, .12)

## Every drink on the bar at once, with what was asked for ticked off above it.
func _judge(n: int, ks: Array, worst: Dictionary) -> void:
	await sweep()
	bench.visible = false
	front.visible = true
	for p in props: p.queue_free()
	props.clear()
	if drink: drink.queue_free()
	drink = null
	glass = null
	pour_to = 0
	shown = 0
	judged = going.duplicate()
	var row := Kit.grp(front)
	for s in S: s.g.visible = s in judged
	for i in judged.size():
		var s: Dictionary = judged[i]
		var x := (i - (judged.size() - 1) / 2.0) * 4.1
		s.g.position = Vector3(x - .75, 0, -.6)
		s.g.mood = "idle"
		s.g.alert = 1.0
		_mix(Kit.grp(row, x + .95, 0, 1.0), s.sheet.get(n, {}))
	Dress.say(top, "Let's see them")
	unsweep()
	await wait(.8)
	for k in ks:
		shown += 1
		var all_ := judged.all(func(s): return s.sheet.get(n, {}).get(k, -1) == s.want[k])
		G.sfx("ding" if all_ else "tick", .8 + shown * .06)
		await wait(.42)
	for s in judged:
		s.r = _right(s, n)
		s.score += s.r
		s.card = "%d of %d right" % [s.r, ks.size()]
		s.g.alert = 0.0
	await wait(.5)
	# the regulars have a taste. The worst one comes straight back out
	for s in judged:
		s.g.pouring = true
	G.sfx("gulp")
	await wait(.8)
	for s in judged: s.g.pouring = false
	Fx.burst(front, worst.g.position + Vector3(.5, 2.4, 1.0), ["8fe04a", "fff0d0", "ffb81c"], 22, 5.5, .13)
	G.sfx("splash", 1.2)
	worst.g.mood = "sad"
	worst.g.pop(-10)
	worst.card = "Out in round %d" % (n + 1)
	going.erase(worst)
	gone.append(worst)
	G.sfx("sad")
	Dress.say(top, "You are out" if worst == me else "%s is out" % worst.p.name)
	for s in going: s.g.mood = "happy"
	await wait(2.2)
	await sweep()
	row.queue_free()
	_home()
	if n == 2:
		for s in S:
			s.g.visible = true
			s.g.position = Vector3((s.p.slot - 1.5) * 4.3, 0, -.6)
	unsweep()

## A finished drink, all at once.
func _mix(par: Node3D, m: Dictionary) -> void:
	if not m.has("glass"): return
	var g := Glass.make(par, m.glass, Vector3.ZERO, .95)
	var full := 0.0
	for k in STEPS: if m.has(k) and k != "glass": full = maxf(full, _dress(g, k, m[k], m))
	g.fill(full)

func paint_keys() -> void: if judged.is_empty(): super()

func on_ev(_n: String, a: Array) -> void:
	var s: Dictionary = S[a[0]]
	s.sheet[a[1]] = a[2]
	s.used = a[3]
	if s in going: s.card = "Order up"

func _line(s: String, k: String) -> void:
	lines.append({s = s, k = k, struck = false})
	G.sfx("blip", .7 + lines.size() * .05)
	guest.pop(4)

# ---------- workbench ----------
func _bench() -> void:
	drink = Kit.grp(bench, -4.0, 0, .9)
	drink.scale = Vector3.ONE * 1.45
	glass = null
	pour_to = 0

func _choose(k: String) -> void:
	step = k
	Dress.say(top, ASK[k].q)
	opts = range(4)
	if k != "ice": opts.shuffle()
	for p in props: p.queue_free()
	props.clear()
	for i in 4:
		var g := Kit.grp(bench, -.5 + i * 2.55, 0, .6)
		_prop(g, k, opts[i])
		g.scale = Vector3.ONE * .1
		props.append(g)
	cur = 0
	picking = true
	var i: int = await picked
	picking = false
	if i < 0: return
	made[k] = opts[i]
	_apply(k, opts[i])
	G.sfx("join", 1.1)
	me.g.pop(5)
	await wait(.42)

func _prop(g: Node3D, k: String, i: int) -> void:
	match k:
		"glass": Glass.make(g, i, Vector3.ZERO, 1.1)
		"ice":
			Kit.add(g, Kit.lathe([[0, 0], [.95, 0], [.9, .12], [0, .12]]), "cream")
			for q in i: _cube(g, Vector3([-.42, .42, 0][q], .5 + (.72 if q == 2 else 0.0), 0), .72)
		"spirit": Props.bottle(g, Vector3(0, .2, 0), i, .84)
		"mixer": Props.mixer(g, Vector3(0, .2, 0), ORDER_MIX[i], .92)
		"rim":
			Kit.add(g, Kit.lathe([[0, 0], [.7, 0], [1.05, .3], [0, .3]]), "teal")
			if i < 3: Kit.add(g, Kit.lathe([[0, .3], [.88, .3], [.5, .6], [0, .74]]), Kit.paint(RIM[i], ["f0c9a0", "8f1030", "d9527f"][i]))
		"garnish": _garnish(g, i, Vector3(0, .9, 0), 1.9)
		"extra": _extra(g, i, Vector3(0, .1, 0), 1.35)
	if k in ["garnish"]: Kit.add(g, Kit.lathe([[0, 0], [.8, 0], [.75, .1], [0, .1]]), "cream")

func _cube(g: Node3D, p: Vector3, s: float) -> void:
	Kit.add(g, Kit.extrude(Kit.rrect(1, 1, .14), .8), "ice", p, s, {rz = p.x * .3 + .1, line = .0018})
	Kit.paper(g, Kit.poly([[-.36, .38], [-.06, .36], [-.34, .06]]), "ffffff", p + Vector3(0, 0, .42 * s), {s = s, rz = p.x * .3 + .1})

func _garnish(g: Node3D, i: int, p: Vector3, s: float) -> void:
	var n := Kit.grp(g, p.x, p.y, p.z)
	n.scale = Vector3.ONE * s
	match i:
		0:
			Kit.add(n, Kit.ball(), "olive", Vector3.ZERO, Vector3(.3, .36, .3))
			Kit.add(n, Kit.ball(), "tomato", Vector3(-.08, .28, .12), .1, {line = 0.0})
		1:
			Kit.add(n, Kit.ball(), "cherry", Vector3.ZERO, .32)
			Kit.stick(n, Vector2(.02, .28), Vector2(.26, .78), .03, .03, "8a3a1a")
		2:
			Kit.add(n, Kit.extrude(Kit.ell(.4, .4, 32), .12), "zest")
			Kit.paper(n, Kit.ell(.32, .32, 32), "fff6c8", Vector3(0, 0, .08))
			for a in 3: Kit.stick(n, Vector2.from_angle(a * PI / 3) * .3, Vector2.from_angle(a * PI / 3 + PI) * .3, .02, .02, "ffd21f", .1)
		3:
			for a in [.5, 1.57, 2.6]: Kit.add(n, Kit.extrude(Kit.bez(0, 0, [[.2, .22, .45, .2, .66, 0], [.45, -.2, .2, -.22, 0, 0]]), .06), "leaf", Vector3(0, -.2, a * .05), 1.0, {rz = a})

func _extra(g: Node3D, i: int, p: Vector3, s: float) -> void:
	var n := Kit.grp(g, p.x, p.y, p.z)
	n.scale = Vector3.ONE * s
	n.rotation.z = -.22
	match i:
		0:
			Kit.stick(n, Vector2(0, 0), Vector2(0, 1.7), .03, .03, "8a3a1a")
			Kit.add(n, Kit.lathe([[0, 1.2], [.72, 1.15], [.36, 1.5], [0, 1.68]], 9), "pink")
		1: for q in 7: Kit.add(n, Kit.cyl(.08, .08, .26, 14), "cream" if q % 2 else "tomato", Vector3(0, .13 + q * .26, 0), 1.0, {line = .0014})
		2:
			Kit.stick(n, Vector2(0, 0), Vector2(0, 1.2), .03, .03, "8a3a1a")
			Kit.add(n, Kit.extrude(Kit.star(8, .46, .2), .08), "mustard", Vector3(0, 1.4, 0))
		3:
			Kit.add(n, Kit.extrude(Kit.poly([[-.05, .5], [.05, .5], [.05, 1.6], [0, 1.8], [-.05, 1.6]]), .06), "aqua")
			Kit.add(n, Kit.extrude(Kit.poly([[-.26, .42], [.26, .42], [.26, .54], [-.26, .54]]), .08), "tomato", Vector3(0, 0, .02))
			Kit.stick(n, Vector2(0, .1), Vector2(0, .46), .05, .05, "8f1030")

func _apply(k: String, i: int) -> void:
	if k == "glass": glass = Glass.make(drink, i)
	elif glass: pour_to = maxf(pour_to, _dress(glass, k, i, made))

## Put one part of the order on a glass. Returns how full it should now be.
func _dress(g: Glass, k: String, i: int, m: Dictionary) -> float:
	var y := g.y1()
	var r := g.rad(y)
	match k:
		"ice":
			for q in i:
				var h := g.at_y(.88)
				_cube(g, Vector3([-.25, .25, 0][q] * r * 1.3, h + (.24 if q == 2 else 0.0), -.05), .42 * r / .8)
		"spirit":
			g.set_drink(SPIRIT[i])
			return .45
		"mixer":
			g.set_drink(MIXER[i], SPIRIT[m.spirit] if "spirit" in m else [])
			return .88
		"rim": if i < 3: Kit.add(g, Kit.ring(r, .065), Kit.paint(RIM[i], ["f0c9a0", "8f1030", "d9527f"][i]), Vector3(0, y + .02, 0))
		"garnish": _garnish(g, i, Vector3(-r * .98, y + .1, .16), .85)
		"extra": _extra(g, i, Vector3(r * .35, y - .5, -.1), .85)
	return 0.0

func _unhandled_input(e: InputEvent) -> void:
	if not picking or swept(): return
	if e.is_action_pressed("ui_left"): _move(-1)
	elif e.is_action_pressed("ui_right"): _move(1)
	elif e.is_action_pressed("ui_accept"): picked.emit(cur)
	elif e.is_action_pressed("shove") and not e is InputEventMouse: _again()
	elif e is InputEventMouse:
		if e is InputEventMouseButton and e.pressed and _ask_box().has_point(e.position):
			_again()
			return
		for i in props.size():
			var p := at(props[i].position + Vector3(0, 1.3, 0))
			if absf(e.position.x - p.x) < 90 and absf(e.position.y - p.y) < 190:
				if cur != i:
					cur = i
					G.sfx("blip")
				if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT: picked.emit(i)

## Lose four seconds, but the right answer is under your hand.
func _again() -> void:
	if repeated or limit - clock < 7: return
	repeated = true
	clock += tu("again")
	cur = opts.find(me.want[step])
	me.g.pop(6)
	G.sfx("pick")

func _ask_box() -> Rect2: return Rect2(ui.size.x / 2 - 150, 150, 300, 40)

func _move(d: int) -> void:
	cur = posmod(cur + d, 4)
	G.sfx("blip", 1 + cur * .08)

func _process(dt: float) -> void:
	super(dt)
	if picking and not swept():
		clock += dt
		drain(limit - clock, limit)
		if clock >= limit:
			clock = limit
			picked.emit(-1)
	for i in props.size():
		var on := i == cur and picking
		props[i].scale = props[i].scale.lerp(Vector3.ONE * (1.22 if on else .9), minf(1, dt * 14))
		props[i].position.y = lerpf(props[i].position.y, .35 if on else 0.0, minf(1, dt * 14))
	if glass and glass.level < pour_to: glass.fill(minf(pour_to, glass.level + dt * 1.6))
	for i in 30:
		var lit := i / 30.0 < 1 - clock / limit if bench.visible else true
		top.bulbs[i].material_override = Kit.flat("fff3b0" if lit else "5c1830")

func _paint() -> void:
	if bench.visible and picking:
		if not repeated and limit - clock >= 7:
			UI.cut(ui, _ask_box(), Color("0b4a58"), 1, 3)
			UI.text(ui, "X: ask again, costs %s seconds" % Tune.say([0, 0, 0, 0, 0, 0, ""], tu("again")), _ask_box().get_center(), 18, UI.CREAM, UI.body())
		for i in props.size():
			var p := at(Vector3(props[i].position.x, 4.15 if step in ["glass", "spirit", "mixer"] else 3.75, .6))
			var on := i == cur
			var s := _cap(_name(step, opts[i]))
			var w := UI.body().get_string_size(Words.t(s), HORIZONTAL_ALIGNMENT_LEFT, -1, 21).x + 34
			UI.cut(ui, Rect2(p - Vector2(w / 2, 22), Vector2(w, 44)), Color("ffb81c") if on else UI.CREAM, i, 4)
			UI.text(ui, s, p - Vector2(1, 1), 21, UI.INK, UI.body())
	if lines:
		var h := 40.0 + lines.size() * 42
		var r := Rect2(ui.size.x * .5 - 330, 142, 520, h)
		var c := Vector2(r.end.x - 60, r.end.y - 26)
		ui.draw_colored_polygon(PackedVector2Array([c + Vector2(-8, 0), c + Vector2(64, -22), c + Vector2(116, 46)]), UI.INK)
		UI.cut(ui, r, UI.CREAM, 2, 5)
		var y := r.position.y + 41
		for l in lines:
			var x := r.position.x + 40
			var side: bool = l.get("aside", false)
			var w := UI.text(ui, l.s, Vector2(x, y), UI.fit(l.s, 23 if side else 29, r.end.x - x - 34, UI.body() if side else null), Color("8a5a4a") if side else UI.INK if not l.struck else Color("b98a6a"), UI.body() if side else null, 0)
			if l.struck: ui.draw_line(Vector2(x - 4, y + 2), Vector2(x + w + 4, y - 2), Color("f03a22"), 4, true)
			y += 42
	if shown_.get("none", false):
		var c := at(Vector3(1.5, 2.6, 1.6))
		UI.cut(ui, Rect2(c - Vector2(110, 26), Vector2(220, 52)), UI.CREAM, 1, 4)
		UI.text(ui, "Nothing on it", c, 26, UI.INK)
	if shake >= 0:
		var c := at(Vector3(1.6, 2.4, .9))
		UI.big(ui, "Shake!", c - Vector2(0, 70), int(84 + 8 * sin(wk * 20)), Color("ffc53d"), Color("8f1030"))
		var r := Rect2(c.x - 200, c.y, 400, 38)
		UI.cut(ui, r, UI.CREAM, 1, 5)
		ui.draw_rect(Rect2(r.position + Vector2(8, 8), Vector2((r.size.x - 16) * minf(1, shake), 22)), Color("f03a22"))
		for d in [-1, 1]:
			var lit: bool = d != shake_side
			UI.keycap(ui, G.cap(me.p, [["Left", "Left"], ["Right", "Right"]][maxi(0, d)]), c + Vector2(-86 if d < 0 else 22, 76 + (4 if lit and fmod(wk, .24) < .12 else 0)), 26)
	for i in judged.size():
		# what they were asked for, ticked or crossed
		var s: Dictionary = judged[i]
		var x := at(Vector3((i - (judged.size() - 1) / 2.0) * 4.1, 0, 0)).x
		var ks := STEPS.filter(func(k): return k in s.want)
		var step_ := minf(25, 132.0 / ks.size())
		var r := Rect2(x - 112, 112, 224, 50 + ks.size() * step_)
		UI.cut(ui, r, UI.CREAM, i, 4)
		UI.text(ui, s.p.name, Vector2(x, r.position.y + 23), UI.fit(s.p.name, 23, 180), UI.INK)
		for q in ks.size():
			var k: String = ks[q]
			var y := r.position.y + 51 + q * step_
			UI.text(ui, "Plain rim" if k == "rim" and s.want[k] == 3 else _cap(_name(k, s.want[k])), Vector2(x - 72, y), 17, UI.INK, UI.body(), 0)
			if q >= shown: continue
			var ok: bool = s.sheet.get(night, {}).get(k, -1) == s.want[k]
			var o := Vector2(x - 90, y)
			ui.draw_circle(o, 10, Color("0fa39a") if ok else Color("f03a22"))
			if ok: ui.draw_polyline(PackedVector2Array([o + Vector2(-5, 0), o + Vector2(-1, 4), o + Vector2(5, -4)]), UI.CREAM, 3, true)
			else: for d in [-1, 1]: ui.draw_line(o + Vector2(-4, -4 * d), o + Vector2(4, 4 * d), UI.CREAM, 3, true)
	paint_cards()
	paint_words()

## They go out one at a time, so nobody is level.
func tied(_a: Dictionary, _b: Dictionary) -> bool: return false
