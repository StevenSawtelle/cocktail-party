extends Parlor
## Last One Paying. The bill goes round the table, and every pass adds to it. Send it on, or slap it straight back as it
## lands. When the waiter walks out, whoever has it pays. Most money left wins.
const PURSE := 30
const EARLY := .28        ## a press this long before it lands still counts, as a slap
var bills := []           ## {n, seq, at, from, t0, t1, sum, tab}
var rnd := 0
var going := false
var end_t := INF          ## host: when the waiter comes
var warned := false
var passes := 0
var room_d := {}
var waiter: Garnish
var tray_: Node3D
var swing := 0.0
var steps_ := 0.0
var bot_t := {}

func _ready() -> void:
	close_up(18, 10.8, Vector3(0, 1.15, .9))
	_begin()

func _play() -> void:
	await deal()
	level()
	room_d = Rooms.supper(W)
	table("fff0d0", "8a2a1a", 4.5, .64, .7)
	# plates and forks, all painted flat so the bill can slide over them
	var g := Kit.grp(W, 0, .418, .7)
	Places.lay(g, Kit.ell(1.75, 1.1, 48), "ffb81c", 0, 0, 0)
	Places.lay(g, Lounge._burst(16, 1.0, .78), "f03a22", 0, .006, 0, {scale = Vector3(1.55, .95, 1)})
	for q in [[-2.95, .85], [2.95, .85], [-1.9, -1.55], [1.9, 1.65]]:
		Places.lay(g, Kit.ell(.62, .42, 32), "0fa39a", q[0], .004, q[1])
		Places.lay(g, Kit.ell(.45, .3, 32), "e6d5b4", q[0], .008, q[1])
	Kit.bake(g)
	var at_ := [Vector2(-6.2, .7), Vector2(0, -3.3), Vector2(6.2, .7), Vector2(0, 4.75)]
	for i in 4:
		var s: Dictionary = S[i]
		s.merge({score = PURSE, card = "", paid_ = 0, still = true, big = 1.4 if i != 3 else 1.25, dx = -signf(at_[i].x) * .6, dz = .5, sip_ = 0.0, quick = 0.0, hot = false}, true)
		put(s, at_[i].x, at_[i].y)
		s.g.mood = "idle"
	_waiter()
	await countdown("Pass the bill")
	var rounds := 1 if practice else int(tu("rounds"))
	for k in rounds:
		rnd = k
		stands(k + 1, rounds, "Bill")
		await _bill_(k)
	live = false
	low = false
	rank()

## Somebody who is not playing tonight.
func _waiter() -> void:
	var used := S.map(func(s): return s.p.ch)
	var c: int = [9, 7, 3, 5, 0, 1].filter(func(i): return i not in used)[0]
	waiter = Garnish.make(W, c, Vector3(0, 0, -8.2), 1.05)
	waiter.visible = false
	tray_ = Kit.grp(W)
	Kit.add(tray_, Kit.lathe([[0, 0], [.75, 0], [.85, .1], [.78, .1], [.7, .05], [0, .05]], 36), Kit.flat("ffd84a"), Vector3.ZERO, 1.0, {line = .003})
	Kit.add(tray_, Kit.lathe([[0, .06], [.55, .06], [.5, .36], [.2, .56], [0, .6]], 32), Kit.flat("dfe8ee"), Vector3.ZERO, 1.0, {line = .003})
	Kit.add(tray_, Kit.ball(), Kit.flat("ffb81c"), Vector3(0, .66, 0), .09, {line = .0024})
	tray_.visible = false

func _spot(slot: int) -> Vector3:
	var s: Dictionary = S[slot]
	return Vector3(s.x * .57, 0, .7 + (s.z - .7) * .48)

func _new(i: int, at_: int) -> Dictionary:
	var n := Kit.grp(W)
	Kit.add(n, Kit.extrude(Kit.rrect(1.5, 1.0, .1), .12), Kit.flat(["7a1240", "0b4a58"][i]), Vector3(0, .07, 0), 1.0, {line = .0032, rx = -PI / 2})
	Kit.add(n, Kit.extrude(Kit.poly([[-.42, -.36], [.42, -.36], [.42, .32], [.28, .4], [.14, .32], [0, .4], [-.14, .32], [-.28, .4], [-.42, .32]]), .02), Kit.flat("fff8e4"), Vector3(0, .15, 0), 1.0, {line = .0022, rx = -PI / 2})
	for k in 3: Places.lay(n, Kit.rrect(.5 - k * .1, .06, .02), "b8a088", -.06, .166, -.14 + k * .16)
	Kit.bake(n)
	return {n = n, seq = 0, at = at_, from = -1, t0 = 0.0, t1 = 0.0, sum = 2, quick = false}

func _bill_(k: int) -> void:
	for b in bills: b.n.queue_free()
	bills = []
	bot_t = {}
	passes = 0
	warned = false
	waiter.visible = false
	tray_.visible = false
	var two_ := k >= 3
	var a: Array = await N.agree("bill", [randi() % 4, randf_range(tu("least"), tu("longest"))])
	for i in 2 if two_ else 1: bills.append(_new(i, (a[0] + i * 2) % 4))
	Dress.say(top, "Two bills now!" if k == 3 else "Pass the bill")
	for s in S:
		s.g.mood = "idle"
		s.quick = 0.0
	G.sfx("register")
	var t: float = await N.meet("bill")
	for b in bills:
		b.t0 = t
		b.t1 = t + .7
	end_t = t + a[1] + .7
	going = true
	live = true
	while going: await get_tree().process_frame
	await _pay()

func _pay() -> void:
	Dress.say(top, "Who's paying?")
	G.sfx("ding")
	board = {}
	waiter.visible = true
	tray_.visible = true
	swing = 1.2
	# the ones left holding it. In the air counts as already there
	var l := bills.map(func(b): return b.at)
	for b in bills: b.t1 = minf(b.t1, N.clock() + .1)
	var to := Vector3.ZERO
	for i in l: to += Vector3(S[i].x, 0, S[i].z) / l.size()
	var goal := Vector3(clampf(to.x * .5, -3.4, 3.4) if absf(to.x) > 1 else 3.0, 0, -3.9)
	var tw := create_tween()
	waiter.position = Vector3(0, 0, -6.4)
	waiter.walk = true
	tw.tween_property(waiter, "position", goal, .75)
	await wait(.8)
	waiter.walk = false
	for b in bills:
		var s: Dictionary = S[b.at]
		s.score = maxi(0, s.score - b.sum)
		s.paid_ += 1
		s.g.mood = "sad"
		s.g.pop(-10)
		pop("-$%d" % b.sum, s.x, s.z, Color("ff8d74"), .8)
		if s in locals(): G.buzz(s.p)
	for s in S: if s.p.slot not in l: s.g.mood = "happy"
	var who_ := []
	for i in l: if S[i] not in who_: who_.append(S[i])
	Dress.say(top, "%s pay%s $%d" % [name_(who_[0]), "" if you(who_[0]) else "s", bills.reduce(func(v, b): return v + b.sum, 0)] if who_.size() == 1 else "%s and %s pay" % [name_(who_[0]), who_[1].p.name if not you(who_[1]) else "you"])
	G.sfx("register")
	kick(.15)
	await wait(1.6)

func _process(dt: float) -> void:
	super(dt)
	swing = maxf(0, swing - dt)
	if room_d.has("doors") and is_instance_valid(room_d.doors[0]):
		var a: float = (.95 * minf(1, swing * 2) if waiter and waiter.visible else absf(sin(now * 9)) * .28) if swing > 0 else 0.0
		for i in 2: room_d.doors[i].rotation.y = lerp_angle(room_d.doors[i].rotation.y, a * (1 if i == 0 else -1), minf(1, dt * 14))
	if waiter and waiter.visible: tray_.position = waiter.position + Vector3(.95, 1.55 + waiter.hop, .5)
	var c := N.clock()
	for b in bills:
		var u := clampf((c - b.t0) / maxf(.01, b.t1 - b.t0), 0, 1)
		var p := _spot(b.at)
		var q := _spot(b.from) if b.from >= 0 else Vector3(0, 3.0, .7)
		if b.from < 0: u = u * u
		var other: float = .55 if bills.size() == 2 and bills[0].at == bills[1].at and b == bills[1] and u >= 1 else 0.0
		b.n.position = q.lerp(p, u) + Vector3(other, .43 + other * .3 + sin(u * PI) * (.5 if b.from >= 0 else 0.0), 0)
		b.n.rotation.y = (1 - u) * (TAU if b.quick else PI) * (1 if b.seq % 2 else -1) + (sin(c * 38) * .07 if u >= 1 and going and c > b.t1 + tu("hold") * .55 else 0.0)
	if not going: return
	if not G.auto and not swept():
		for s in locals():
			var w := way(s)
			var back_ := tapped(s)
			if w < 0 and not back_: continue
			var b := _mine(s.p.slot)
			if b.is_empty(): continue
			_send(s, b, b.from if back_ and w < 0 else toward_(s, w))
	for s in bots():
		var b := _mine(s.p.slot)
		if b.is_empty(): continue
		var key := "%d_%d" % [bills.find(b), b.seq]
		if not bot_t.has(key): bot_t[key] = b.t1 + (randf_range(-.05, .15) if randf() < skill01(.12, .4) else randf_range(.2, skill01(1.0, .55)))
		if c > bot_t[key]:
			bot_t[key] = c + .4
			var l := range(4).filter(func(i): return i != s.p.slot)
			_send(s, b, b.from if b.from >= 0 and randf() < .35 else l.pick_random())
	if N.boss:
		for i in bills.size(): if c > bills[i].t1 + tu("hold"): ask("stall%d_%d" % [i, bills[i].seq], "stall", [rnd, i, bills[i].seq])
		if c > end_t - 1.3 and not warned and not practice:
			warned = true
			N.tell("doors", [rnd])
		if c > end_t and not practice: ask("waiter%d" % rnd, "waiter", [rnd])
	board = {}
	for s in locals():
		var b := _mine(s.p.slot)
		if b.is_empty() or passes > 3 or G.duo: continue
		notice("Pass it on!", "Point at somebody, or slap it straight back" if b.from >= 0 else "Point at somebody", ["Arrows", "Stick", ""], true)

## The bill in front of this seat, if it is down or just about to be.
func _mine(slot: int) -> Dictionary:
	for b in bills: if b.at == slot and N.clock() > b.t1 - EARLY: return b
	return {}

func _send(s: Dictionary, b: Dictionary, to: int) -> void:
	if to < 0 or to == s.p.slot: return
	ask("send%d_%d" % [bills.find(b), b.seq], "send", [rnd, bills.find(b), b.seq, to, N.clock() < b.t1 + .16 and b.from >= 0])

func allow(n: String, a: Array) -> bool:
	match n:
		"send", "stall": return going and a[0] == rnd and a[1] < bills.size() and bills[a[1]].seq == a[2]
		"waiter": return going and a[0] == rnd
	return super(n, a)

func on_ev(n: String, a: Array) -> void:
	super(n, a)
	if n in ["send", "stall", "waiter", "doors"] and a[0] != rnd: return
	match n:
		"send":
			var b: Dictionary = bills[a[1]]
			var s: Dictionary = S[b.at]
			b.seq += 1
			b.sum += 1
			passes += 1
			b.from = b.at
			b.at = a[3]
			b.quick = a[4]
			b.t0 = maxf(N.clock(), b.t1) if a[4] else N.clock()
			b.t1 = b.t0 + tu("fly") * maxf(.5, 1 - passes * .022 * tu("ramp")) * (.78 if a[4] else 1.0)
			s.g.pop(8)
			s.punch = .18
			var d := Vector2(S[b.at].x - s.x, S[b.at].z - s.z).normalized()
			s.dx = d.x
			s.dz = d.y
			G.sfx("hit" if a[4] else "swish", 1 + minf(.6, passes * .03))
			if a[4]:
				kick(.07)
				pop("Slap!", s.x, s.z, G.loud(s.p), .3)
		"stall":
			var b: Dictionary = bills[a[1]]
			b.seq += 1
			b.sum += 2
			b.t1 = N.clock()
			G.sfx("coin", .7)
			pop("Too slow +$2", S[b.at].x, S[b.at].z, Color("ff8d74"), .5)
		"doors":
			swing = 1.3
			G.sfx("creak", 1.2)
			Dress.say(top, "Here comes the waiter")
		"waiter": going = false

func draw_on() -> void:
	for b in bills:
		var c := at(b.n.position + Vector3(0, .3, 0)) + Vector2(0, -42)
		var t := "$%d" % b.sum
		var w: float = UI.display().get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 34).x + 30
		UI.cut(ui, Rect2(c.x - w / 2, c.y - 23, w, 46), Color("ffd84a") if b.sum < 8 else Color("ff8d74"), 1, 4)
		UI.text(ui, t, c, 34, UI.INK)
