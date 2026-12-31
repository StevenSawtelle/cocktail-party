class_name Duel extends Parlor
## Shared by the one against one games. Three short matches: two semi-finals and a final. Whoever is not playing backs
## one of the two, and may spoil things for the other once. A game says what a match is in bout(), what the room looks
## like in room_(), and what a heckle does in heckle().
const WIN := [3, 3, 4]    ## points for each match
const BET := 2            ## and for backing the right one
var spots := [Vector2(-3.6, .8), Vector2(3.6, .8), Vector2(-8.2, -3.0), Vector2(8.2, -3.0)]
var two := []             ## who is playing: left, then right
var bet := {}             ## seat of a watcher: which side they back
var jeered := {}          ## seats that have used their heckle
var fight := false        ## a match is on
var pips := [0, 0]        ## rounds won in this match
var need := 0             ## and how many win it, when a match has rounds
var match_ := 0
var won_ := 0
var opener := "Get ready"
var jeer_line := ["Heckle", ""]     ## what a watcher's one heckle is called, and what it does
var big_ := 1.4

func room_() -> void: pass
## Everything ready for two new players.
func reset_() -> void: pass
func bout() -> int: return 0
func heckle(_by: Dictionary, _side: int) -> void: pass
var jeers := true         ## watchers get one heckle a match
func may_jeer() -> bool: return true

func watchers() -> Array: return S.filter(func(s): return s not in two)
func side_in(s: Dictionary) -> int: return two.find(s)
func in_two(slot: int) -> int:
	for i in two.size(): if two[i].p.slot == slot: return i
	return -1

func _play() -> void:
	await deal()
	level()
	for s in S: s.merge({score = 0, card = "", sip_ = 0.0, hot = false, quick_ = 0.0, rounds_ = 0, jeer_at = 99.0}, true)
	two = []
	bet = {}
	need = 0
	room_()
	var l := [0, 1, 2, 3]
	l.shuffle()
	if practice:
		# you, against somebody. A second person here is the one you play
		var here_ := locals()
		var o: Dictionary = here_[1] if here_.size() > 1 else S.filter(func(s): return s != me)[randi() % 3]
		l = [me.p.slot, o.p.slot] + S.filter(func(s): return s != me and s != o).map(func(s): return s.p.slot)
	elif not range(2).any(func(i): return S[l[i]].p.owner): l = [l[2], l[3], l[0], l[1]]    # people before bots
	var through := []
	match_ = 0
	for pair in ([[0, 1]] if practice else [[0, 1], [2, 3], []]):
		await _match(S[l[pair[0]]] if pair else through[0], S[l[pair[1]]] if pair else through[1])
		through.append(two[won_])
		match_ += 1
	live = false
	low = false
	rank()

## One match, from walking on to being paid. On its own because the engine mixes up its scratch space in a long loop of waits.
func _match(a: Dictionary, b: Dictionary) -> void:
	var first := match_ == 0
	stands(match_ + 1, 3, "Match")
	if not first: await sweep()
	two = [a, b]
	bet = {}
	jeered = {}
	pips = [0, 0]
	_places()
	reset_()
	if first: await countdown(opener)
	else:
		unsweep()
		phase = "play"
	live = true
	Dress.say(top, _names())
	if not practice: await _bets()
	await N.meet("fight")
	fight = true
	for s in watchers(): s.jeer_at = now + randf_range(2.5, 11.0)
	won_ = await bout()
	fight = false
	board = {}
	await _pay(won_)

func _names() -> String: return ("Final: " if match_ == 2 else "") + "%s v %s" % [two[0].p.name, two[1].p.name]

func _places() -> void:
	var l := two + watchers()
	for i in 4:
		var s: Dictionary = l[i]
		put(s, spots[i].x, spots[i].y)
		s.merge({still = true, big = big_ if i < 2 else 1.1, dx = -signf(spots[i].x) * .8, dz = .5, sip_ = 0.0, stun = 0.0, done = false, out = 0.0}, true)
		s.g.mood = "idle"
		s.g.rotation = Vector3.ZERO
		s.g.pop(6)

# ---------- backing somebody ----------
var betting := false
func _bets() -> void:
	betting = true
	var r := await gather(4.5, _bot_bet)
	betting = false
	most_ = 0.0
	board = {}
	for s in watchers():
		var v = r[s.p.slot][0]
		if v != null and int(v) >= 0: bet[s.p.slot] = int(v)
	await wait(.5)

func _bot_bet(s: Dictionary) -> void:
	if s in two:
		say(s, -1)
		return
	await wait(randf_range(.5, 1.6))
	if betting: say(s, randi() % 2)

func heard(s: Dictionary) -> Variant:
	if not betting: return null
	if s in two: return -1
	if pressed(s, "left"): return 0
	if pressed(s, "right"): return 1
	return null

func _pay(w: int) -> void:
	var up_: Dictionary = two[w]
	up_.score += WIN[match_]
	up_.rounds_ += pips[w] + 1
	two[1 - w].rounds_ += pips[1 - w]
	up_.g.mood = "happy"
	two[1 - w].g.mood = "sad"
	Dress.say(top, "%s win%s!" % [name_(up_), "" if you(up_) else "s"])
	pop("+%d" % WIN[match_], up_.x, up_.z, G.loud(up_.p), .6)
	G.sfx("ding")
	kick(.1)
	for s in watchers():
		if bet.get(s.p.slot, -1) != w: continue
		s.score += BET
		s.g.mood = "happy"
		pop("+%d" % BET, s.x, s.z, G.loud(s.p), .2)
	G.sfx("coin", 1.1)
	await wait(1.9)

# ---------- heckling ----------
func tick() -> void:
	if not fight or not jeers: return
	for s in watchers():
		if jeered.has(s.p.slot) or not N.drives(s.p) or not may_jeer(): continue
		var go_: bool = now > s.jeer_at if not s.p.human or G.auto else false
		if go_: ask("jeer%d" % s.p.slot, "jeer", [s.p.slot, randi() % 1000])

func allow(n: String, a: Array) -> bool:
	if n == "jeer": return jeers and fight and not jeered.has(int(a[0])) and in_two(a[0]) < 0 and may_jeer()
	return super(n, a)

func on_ev(n: String, a: Array) -> void:
	super(n, a)
	if n != "jeer": return
	var s: Dictionary = S[a[0]]
	jeered[int(a[0])] = true
	s.g.pop(10)
	s.punch = .3
	G.sfx("cheer", 1.3)
	heckle(s, 1 - int(bet[s.p.slot]) if bet.has(s.p.slot) else int(a[1]) % 2)

func _process(dt: float) -> void:
	super(dt)
	if not live or swept(): return
	if fight and jeers and not G.auto: for s in locals():
		if s not in two and not jeered.has(s.p.slot) and pressed(s, "shove") and may_jeer(): ask("jeer%d" % s.p.slot, "jeer", [s.p.slot, randi() % 1000])
	_prompt()

## What it says at the foot of the screen, for whoever is at this computer.
func _prompt() -> void:
	board = {}
	if betting:
		for s in locals():
			if s in two or mine.has(s.p.slot): continue
			notice("%s or %s?" % [two[0].p.name, two[1].p.name], "Back the winner for %d points" % BET, ["Left, Right", "Stick", ""])
			return
	elif fight and jeers and not practice:
		for s in locals():
			if s in two or jeered.has(s.p.slot): continue
			notice(jeer_line[0], jeer_line[1], ["X or click", "X", ""])
			return
		for s in locals(): if s in two: return

# ---------- picture ----------
func extra() -> void:
	if phase != "play": return
	clock_bar()
	draw_on()
	if board and not wet_: _notice()
	for s in locals(): if s in two or not fight: arrow(s, G.colour(s.p))
	for s in watchers():
		if two.is_empty() or not bet.has(s.p.slot): continue
		var o: Dictionary = two[bet[s.p.slot]]
		tag(s, "Backs %s" % o.p.name, G.colour(o.p), -.25)
	if need: for i in 2: _pips(i)

## A shot for every round won, over the head of whoever won it.
func _pips(i: int) -> void:
	var c := at(spot(two[i]) + Vector3(0, 1.75 * two[i].big, 0)) + Vector2(0, -34)
	if two[i] in locals(): c.y -= 24
	for k in need:
		var q := c + Vector2((k - (need - 1) / 2.0) * 30, 0)
		ui.draw_circle(q, 12, UI.INK, true, -1, true)
		ui.draw_circle(q, 8.5, Color("ffd84a") if k < pips[i] else Color("5a4a6a"), true, -1, true)

# ---------- things the duels share ----------
## A jet of drink from one place to another.
func spray(from: Vector3, to: Vector3, cols: Array, n := 16, secs := .32) -> void:
	for i in n:
		var b := Kit.add(W, Kit.ball(), Kit.flat(cols[i % cols.size()]), from, randf_range(.12, .24), {line = .002})
		b.visible = false
		var e := to + Vector3(randf_range(-.3, .3), randf_range(-.4, .4), randf_range(-.2, .2))
		var tw := b.create_tween()
		tw.tween_interval(i * .016)
		tw.tween_callback(func(): b.visible = true)
		tw.tween_method(func(u: float): b.position = from.lerp(e, u) + Vector3(0, sin(u * PI) * .5, 0), 0.0, 1.0, secs)
		tw.tween_callback(b.queue_free)

## Something small thrown in from the side, by whoever heckles.
func lob(by: Dictionary, to: Vector3, make: Callable, land: Callable, secs := .45) -> void:
	var n := Kit.grp(W)
	make.call(n)
	var from := spot(by) + Vector3(0, 1.4, .3)
	var tw := n.create_tween()
	tw.tween_method(func(u: float):
		n.position = from.lerp(to, u) + Vector3(0, sin(u * PI) * 2.2, 0)
		n.rotation.z = u * 9, 0.0, 1.0, secs)
	tw.tween_callback(func():
		n.queue_free()
		land.call())
