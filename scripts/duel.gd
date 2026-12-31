class_name Duel extends Parlor
## Shared by the one against one games. Two people play and the other two watch, from closer than is good for them.
## A game says what a match is in bout(), what the room looks like in room_(), and what a heckle does in heckle().
var spots := [Vector2(-3.6, .8), Vector2(3.6, .8), Vector2(-8.2, -3.0), Vector2(8.2, -3.0)]
var two := []             ## who is playing: left, then right
var jeered := {}          ## seats that have used their heckle
var fight := false        ## the match is on
var pips := [0, 0]        ## rounds won
var need := 3             ## and how many win it
var opener := "Get ready"
var job := "First to %d"
var jeer_line := "Heckle" ## what a watcher's one heckle is called
var big_ := 1.4

func room_() -> void: pass
## Everything ready for the two of them.
func reset_() -> void: pass
func bout() -> int: return 0
func heckle(_by: Dictionary, _side: int) -> void: pass
func may_jeer() -> bool: return true

func watchers() -> Array: return S.filter(func(s): return s not in two)
func side_in(s: Dictionary) -> int: return two.find(s)

func _play() -> void:
	await deal()
	level()
	for s in S: s.merge({score = 0, card = "", sip_ = 0.0, hot = false, quick_ = 0.0}, true)
	fight = false
	jeered = {}
	pips = [0, 0]
	await draw_sides()
	two = [on_side(0)[0], on_side(1)[0]]
	need = int(tv("wins", need))
	room_()
	_places()
	reset_()
	_count_up()
	await versus(two.map(func(s): return s.p.name), [job % need, job % need])
	await countdown(opener)
	live = true
	await N.meet("fight")
	fight = true
	var w: int = await bout()
	fight = false
	live = false
	board = {}
	finish_sides(w)

## A round to this side.
func point(i: int) -> void:
	pips[i] += 1
	two[i].score = pips[i]
	_count_up()
func _count_up() -> void: tally = [str(pips[0]), str(pips[1])]

func _places() -> void:
	var l := two + watchers()
	for i in l.size():
		var s: Dictionary = l[i]
		put(s, spots[i].x, spots[i].y)
		s.merge({still = true, big = big_ if i < 2 else 1.1, dx = -signf(spots[i].x) * .8, dz = .5, stun = 0.0, done = false, out = 0.0}, true)
		s.g.mood = "idle"
		s.g.rotation = Vector3.ZERO

# ---------- heckling: for people only, once each ----------
func allow(n: String, a: Array) -> bool:
	if n == "jeer": return fight and not jeered.has(int(a[0])) and side_of(S[a[0]]) == 2 and may_jeer()
	return super(n, a)

func on_ev(n: String, a: Array) -> void:
	super(n, a)
	if n != "jeer": return
	var s: Dictionary = S[a[0]]
	jeered[int(a[0])] = true
	s.g.pop(10)
	s.punch = .3
	heckle(s, int(a[1]))

func _jeering() -> Array: return locals().filter(func(s): return s not in two and not jeered.has(s.p.slot)) if fight and not practice else []

func _process(dt: float) -> void:
	super(dt)
	board = {}
	if not live or swept() or G.auto: return
	for s in _jeering():
		notice(jeer_line, "Once a match", ["Left, Right", "Stick", ""])
		var k := 0 if pressed(s, "left") else 1 if pressed(s, "right") else -1
		if k >= 0 and may_jeer(): ask("jeer%d" % s.p.slot, "jeer", [s.p.slot, k])

# ---------- picture ----------
func extra() -> void:
	if phase != "play": return
	clock_bar()
	draw_on()
	if board: _notice()
	for s in locals(): if s in two: arrow(s, G.colour(s.p))
	if two: for i in 2: _pips(i)

## A shot for every round won, over the head of whoever won it.
func _pips(i: int) -> void:
	var c := at(spot(two[i]) + Vector3(0, 1.75 * two[i].big, 0)) + Vector2(0, -34)
	if two[i] in locals(): c.y -= 24
	for k in need:
		var q := c + Vector2((k - (need - 1) / 2.0) * 30, 0)
		ui.draw_circle(q, 12, UI.INK, true, -1, true)
		ui.draw_circle(q, 8.5, Color("ffd84a") if k < pips[i] else Color("5a4a6a"), true, -1, true)
