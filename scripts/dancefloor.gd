extends Parlor
## Dance Floor Freeze. Everybody on the floor is dressed the same, and four of them are you. Dance about with the crowd and
## step on drinks to pocket them without looking as if you are after them. When the music stops, throw one at whoever you
## think is really playing. Hit somebody and they lose what they pocketed. Hit a stranger and you pay for it.
const COLS := 9
const ROWS := 5
const CROWD := 10
const GX := 1.72
const GZ := 1.42
const Z0 := -2.35
const STEP_ := .27         ## a step takes this long, and the next can follow straight on
const FLOOR := .16
const DIRS := {left = Vector2i(-1, 0), right = Vector2i(1, 0), fwd = Vector2i(0, -1), back = Vector2i(0, 1)}
const HIT := 3
var D := []               ## the dancers: {g, c: square, from, u, seat, dir, left}
var who := []             ## seat to dancer
var drinks := []          ## [square, golden]
var glass := []           ## the drinks you can see
var tap := {}             ## host: quick taps, still to be stepped, two at most
var t_song := 0.0
var dancing := false
var aiming := false
var mark := {}            ## seat to the dancer they are pointing at
var want := {}            ## host: seat to the way they are going
var sent := {}
var sus := []             ## how often each dancer has stepped on a drink. Bots keep count, and so can you
var lights := []
var ring := []            ## where each of us is aiming
var out_ := false         ## the disguises are off
var host_ := 0            ## which character everybody has come as

func _ready() -> void:
	close_up(18.0, 10.8, Vector3(0, .95, .15))
	_begin()

func _at(c: Vector2i, y := FLOOR) -> Vector3: return Vector3((c.x - (COLS - 1) / 2.0) * GX, y, Z0 + c.y * GZ)

func _play() -> void:
	await deal()
	level()
	low = false
	dancing = false
	aiming = false
	out_ = false
	Rooms.disco(W)
	_floor()
	for s in S:
		s.merge({score = 0, card = "", hits_ = 0, bank = 0, still = true, big = .95, sip_ = 0.0, hot = false, quick_ = 0.0, dx = 0.0, dz = .6}, true)
		s.g.visible = false
		s.shadow.visible = false
	# somebody none of you came as
	var free_: Array = range(Garnish.CAST.size()).filter(func(i): return S.all(func(s): return s.p.ch != i))
	host_ = await N.agree("as", free_.pick_random())
	D = []
	for i in CROWD:
		var g := Garnish.make(W, host_, Vector3.ZERO, .74)
		D.append({g = g, c = Vector2i.ZERO, from = Vector2i.ZERO, u = 1.0, seat = -1, dir = "", left = 0, a = Vector3.ZERO, next = 0.0, pace = .34})
	ring.clear()
	for i in 4:
		# one inside the other, so two people can aim at the same dancer
		ring.append(Kit.grp(W))
		Kit.add(ring[i], Kit.extrude(Kit.arc(.74 - i * .11, .09 if locals().size() > 1 else .14, 0, TAU * .999), 0), Kit.flat(G.colour(S[i].p).to_html(false) if locals().size() > 1 else "ffd84a"), Vector3.ZERO, 1.0, {line = 0.0, rx = -PI / 2})
		ring[i].visible = false
	await _seat_()
	await countdown("Blend in")
	live = true
	var rounds := 1 if practice else int(tu("songs"))
	for k in rounds:
		stands(k + 1, rounds, "Song")
		if k: await _again_()
		await _song()
	live = false
	rank()

func _floor() -> void:
	var g := Kit.grp(W)
	Kit.add(g, Kit.extrude(Kit.rrect(COLS * GX + .5, ROWS * GZ + .5, .3), .13), Kit.flat("fff0d0"), Vector3(0, .065, Z0 + (ROWS - 1) * GZ / 2), 1.0, {line = .0036, rx = -PI / 2})
	Kit.bake(g)
	lights = []
	for k in 2:
		var n := Kit.grp(W)
		for x in COLS: for z in ROWS:
			var on_ := (x + z) % 2 == k
			Kit.add(n, Kit.extrude(Kit.rrect(GX - .16, GZ - .16, .16), 0), Kit.flat(["ff4f9a", "ffb81c", "20c0b4"][(x + z * 2) % 3] if on_ else "4a2f9a"), Vector3((x - (COLS - 1) / 2.0) * GX, .14, Z0 + z * GZ), 1.0, {line = 0.0, rx = -PI / 2})
		Kit.bake(n)
		n.visible = k == 0
		lights.append(n)

## Everybody takes a square, and nobody but you knows which one is you.
func _seat_() -> void:
	var cells := []
	for x in COLS: for z in ROWS: cells.append(Vector2i(x, z))
	cells.shuffle()
	var l := range(CROWD)
	l.shuffle()
	var a: Array = await N.agree("floor", [cells.slice(0, CROWD), l.slice(0, S.size()), range(int(tu("drinks"))).map(func(k): return [cells[CROWD + k], k == 0])])
	who = a[1]
	drinks = a[2]
	sus = []
	sus.resize(CROWD)
	sus.fill(0.0)
	for i in CROWD: D[i].merge({c = a[0][i], from = a[0][i], u = 1.0, seat = who.find(i), dir = "", left = 0, a = _at(a[0][i]), next = 0.0, pace = .34}, true)
	for d in D:
		d.g.visible = true
		d.g.mood = "idle"
	for s in S: s.bank = 0
	want = {}
	sent = {}
	mark = {}
	tap = {}
	_pour_()

func _again_() -> void:
	await sweep()
	out_ = false
	for s in S:
		s.g.visible = false
		s.g.mood = "idle"
	await _seat_()
	unsweep()

## Put out the glasses that are on the floor now.
func _pour_() -> void:
	for n in glass: if is_instance_valid(n): n.queue_free()
	glass = []
	for q in drinks:
		var n := Kit.grp(W)
		n.position = _at(q[0], .145)
		Kit.add(n, Kit.extrude(Kit.ell(.54, .42, 30), 0), Kit.flat("fff0d0" if not q[1] else "ffd84a"), Vector3(0, .004, 0), 1.0, {line = 0.0, rx = -PI / 2})
		Props.shot(n, "ffd84a" if q[1] else "ff6a13", .18, .24, .46)
		Kit.bake(n)
		glass.append(n)

func _song() -> void:
	Dress.say(top, "Dance!")
	var t: float = await N.meet("dance")
	t_song = t
	for d in D: d.next = t + randf_range(.1, .9)
	for s in S: D[who[s.p.slot]].next = t
	dancing = true
	G.sfx("go")
	var secs: float = tu("dance")
	while N.clock() < t + secs:
		await get_tree().process_frame
		var c := N.clock()
		drain(t + secs - c, secs)
		_steer()
		if (N.boss or practice) and t + secs - c > .2: _dance(c)
	dancing = false
	board = {}
	Dress.say(top, "Freeze!")
	G.sfx("lose", 1.4)
	kick(.15)
	await wait(.9)
	Dress.say(top, "Who is real?")
	mark = {}
	for s in S: mark[s.p.slot] = -1
	for s in locals(): mark[s.p.slot] = _near(who[s.p.slot])
	aiming = true
	var r := await gather(tu("vote"), _bot_aim)
	aiming = false
	most_ = 0.0
	board = {}
	for q in ring: q.visible = false
	await _splash(r)

# ---------- dancing ----------
## Which way the people here want to go. It counts at once: nobody has to wait for a beat.
func _steer() -> void:
	if G.auto: return
	for s in locals():
		var i: int = s.p.slot
		var w := ""
		# of two keys held down, the one pressed last
		for k in DIRS: if pressed(s, k): s.last_ = k
		if holds(s, s.get("last_", "left")): w = s.get("last_", "left")
		else: for k in DIRS: if holds(s, k): w = k
		if w == "" and G.mouse(s.p) and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
			var v := mouse_() - at(D[who[i]].g.position + Vector3(0, .6, 0))
			if v.length() > 34: w = ("left" if v.x < 0 else "right") if absf(v.x) > absf(v.y) else "fwd" if v.y < 0 else "back"
		if sent.get(i, "") != w:
			sent[i] = w
			N.req("want", [i, w])

func _taken(c: Vector2i) -> bool: return D.any(func(d): return d.c == c)
func _in(c: Vector2i) -> bool: return c.x >= 0 and c.y >= 0 and c.x < COLS and c.y < ROWS

## A dancer nobody is playing, or a bot: a few steps, sometimes round a corner or toward a drink, then a rest. Like anybody.
func _wander(d: Dictionary, keen: float) -> String:
	if d.left <= 0:
		d.left = randi_range(1, 4)
		d.pace = randf_range(STEP_, STEP_ * 1.5)
		d.dir = DIRS.keys().pick_random()
		if randf() < keen:
			var best := 99
			for q in drinks:
				var v: Vector2i = q[0] - d.c
				var far := absi(v.x) + absi(v.y)
				if far == 0 or far >= best or far > 6: continue
				best = far
				d.dir = ("left" if v.x < 0 else "right") if absi(v.x) > absi(v.y) else "fwd" if v.y < 0 else "back"
				d.left = maxi(1, maxi(absi(v.x), absi(v.y)))
	d.left -= 1
	if not _in(d.c + DIRS[d.dir]): d.left = 0
	return d.dir

func _person(d: Dictionary) -> bool: return d.seat >= 0 and not G.auto and bool(S[d.seat].p.owner)

## Host: everybody steps when they like. You go first, and if a stranger is in your way the two of you change places.
func _dance(c: float) -> void:
	var l := range(CROWD)
	l.shuffle()
	l.sort_custom(func(a, b): return int(_person(D[a])) > int(_person(D[b])))
	var moves := {}
	var took := []
	var left_ := drinks.duplicate(true)
	for i in l:
		var d: Dictionary = D[i]
		if c < d.next: continue
		var w := ""
		var man := _person(d)
		if man:
			var l_: Array = tap.get(d.seat, [])
			w = l_.pop_front() if l_ else want.get(d.seat, "")
			if w == "": continue
			d.next = c + STEP_
		else:
			w = _wander(d, tu("keen") if d.seat < 0 else skill01(.5, .7))
			d.next = c + d.pace + (randf_range(.15, 1.2) if d.left <= 0 else 0.0)
		var to: Vector2i = d.c + DIRS[w]
		if not _in(to): continue
		var in_way := -1
		for j in CROWD: if D[j].c == to: in_way = j
		if in_way >= 0:
			# never with somebody who is playing, and strangers do it too, so it gives nobody away
			if _person(D[in_way]) or not man and randf() > .4: continue
			D[in_way].c = d.c
			D[in_way].next = maxf(D[in_way].next, c + STEP_)
			moves[in_way] = d.c
		d.c = to
		moves[i] = to
		for q in left_: if q[0] == to:
			took.append([i, q[1]])
			left_.erase(q)
			break
	while left_.size() < int(tu("drinks")):
		var at_ := Vector2i(randi() % COLS, randi() % ROWS)
		if _taken(at_) or left_.any(func(q): return q[0] == at_): continue
		left_.append([at_, randf() < .2])
	if moves: N.tell("go", [moves.keys().map(func(i): return [i, moves[i]]), left_, took])

func allow(n: String, a: Array) -> bool:
	if n == "want": return dancing
	return super(n, a)

func on_ev(n: String, a: Array) -> void:
	super(n, a)
	match n:
		"want":
			want[int(a[0])] = a[1]
			if a[1] != "":
				if not tap.has(int(a[0])): tap[int(a[0])] = []
				if tap[int(a[0])].size() < 2: tap[int(a[0])].append(a[1])
		"go":
			if D.size() < CROWD: return
			for q in a[0]:
				var d: Dictionary = D[q[0]]
				d.a = d.g.position * Vector3(1, 0, 1) + Vector3(0, FLOOR, 0)
				d.from = d.c if d.c != q[1] else d.get("was", d.c)
				d.c = q[1]
				d.was = d.c
				d.u = 0.0
				d.g.pop(4)
			var fresh_: bool = a[1] != drinks
			drinks = a[1]
			if fresh_: _pour_()
			for q in a[2]:
				sus[q[0]] += 1.0
				G.sfx("pluck", .8)
				Fx.burst(W, _at(D[q[0]].c, .6), ["ffd84a", "ff6a13"], 6, 3.0, .08, .15)
				var k := who.find(q[0])
				if k < 0: continue
				S[k].bank += 3 if q[1] else 1

# ---------- throwing ----------
## The dancer nearest to this one, to start from.
func _near(i: int) -> int:
	var l := range(CROWD).filter(func(k): return k != i)
	l.sort_custom(func(a, b): return (D[a].c - D[i].c).length_squared() < (D[b].c - D[i].c).length_squared())
	return l[0]

func heard(s: Dictionary) -> Variant:
	if not aiming: return null
	var i: int = s.p.slot
	if G.mouse(s.p):
		var best := 70.0
		var m := mouse_()
		var on_ := -1
		for k in CROWD:
			var far := m.distance_to(at(D[k].g.position + Vector3(0, .9, 0)))
			if k != who[i] and far < best:
				best = far
				on_ = k
		if on_ >= 0 and Input.get_last_mouse_velocity().length() > 4: mark[i] = on_
		if on_ >= 0 and pressed(s, "shove") and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT): return on_
	for k in DIRS:
		if not pressed(s, k): continue
		var v := Vector2(DIRS[k])
		var best := 99.0
		var to: int = mark[i]
		for j in CROWD:
			if j == who[i] or j == mark[i]: continue
			var d := Vector2(D[j].c - D[mark[i]].c)
			if d.dot(v) <= .01: continue
			var far := d.dot(v) + absf(d.dot(v.orthogonal())) * 1.9
			if far < best:
				best = far
				to = j
		mark[i] = to
		G.sfx("blip")
	if pressed(s, "hop"): return mark[i]
	return null

func _bot_aim(s: Dictionary) -> void:
	await wait(randf_range(1.0, 3.0))
	if not aiming: return
	var l := range(CROWD).filter(func(k): return k != who[s.p.slot])
	var see := {}
	for k in l: see[k] = sus[k] * skill01(.5, 1.0) + randf() * skill01(3.2, 1.6)
	l.sort_custom(func(a, b): return see[a] > see[b])
	say(s, l[0])

func _splash(r: Array) -> void:
	G.sfx("whoosh")
	var hit := {}
	for s in S:
		var v = r[s.p.slot][0]
		if v == null or int(v) < 0: continue
		var k := int(v)
		var a: Vector3 = D[who[s.p.slot]].g.position + Vector3(0, 1.2, .3)
		var b: Vector3 = D[k].g.position + Vector3(0, .9, .3)
		for j in 10:
			var n := Kit.add(W, Kit.ball(), Kit.flat(G.colour(s.p)), a, randf_range(.12, .2), {line = .002})
			var e := b + Vector3(randf_range(-.25, .25), randf_range(-.3, .3), 0)
			var tw := n.create_tween()
			tw.tween_interval(j * .012)
			tw.tween_method(func(u: float): n.position = a.lerp(e, u) + Vector3(0, sin(u * PI) * 1.6, 0), 0.0, 1.0, .45)
			tw.tween_callback(n.queue_free)
		if not hit.has(k): hit[k] = []
		hit[k].append(s)
	await wait(.5)
	G.sfx("splash")
	kick(.2)
	for k in hit:
		D[k].g.pop(-9)
		Fx.burst(W, D[k].g.position + Vector3(0, .9, .4), ["ffd27a", "ff8a1f", "ffffff"], 12, 5.0, .13, .15)
	await wait(.55)
	# off with the disguises
	out_ = true
	Dress.say(top, "There you are!")
	G.sfx("cheer")
	for s in S:
		var d: Dictionary = D[who[s.p.slot]]
		put(s, d.g.position.x, d.g.position.z, FLOOR)
		s.on = true
		s.big = .92
		d.g.visible = false
		s.g.visible = true
		s.g.pop(10)
	await wait(.7)
	for s in S:
		var i: int = s.p.slot
		var by: Array = hit.get(who[i], [])
		var v = r[i][0]
		var got_ := 0
		if v != null and int(v) >= 0: got_ = HIT if who.has(int(v)) else -1
		s.hits_ += int(got_ > 0)
		var kept: int = 0 if by else s.bank
		s.score = maxi(0, s.score + kept + got_)
		s.g.mood = "sad" if by else "happy"
		var y := 1.1
		if by: pop("Lost %d" % s.bank if s.bank else "Splashed!", s.x, s.z, Color("ff8d74"), y)
		else: pop("Kept %d" % kept, s.x, s.z, Color("ffd84a"), y)
		if got_: pop("Hit +%d" % got_ if got_ > 0 else "Stranger -1", s.x, s.z, G.loud(s.p) if got_ > 0 else Color("ff8d74"), y + .75)
		if by and s in locals(): G.buzz(s.p)
	G.sfx("coin")
	await wait(2.3)
	if N.wired: await N.meet("next")

# ---------- picture ----------
func _process(dt: float) -> void:
	super(dt)
	if D.size() < CROWD or not is_instance_valid(D[0].g): return
	if dancing: for k in 2: lights[k].visible = k == int((N.clock() - t_song) / tu("beat")) % 2
	for d in D:
		if d.u < 1: d.u = minf(1, d.u + dt / (STEP_ - .03))
		var u := smoothstep(0, 1, d.u)
		d.g.position = (d.a as Vector3).lerp(_at(d.c), u) + Vector3(0, sin(u * PI) * .36, 0)
		d.g.face = lerpf(d.g.face, clampf((d.c.x - d.from.x) * .8, -.8, .8) if d.u < 1 else .1, minf(1, dt * 12))
	for i in glass.size(): if is_instance_valid(glass[i]): glass[i].position.y = .145 + absf(sin(now * 3 + i)) * .05
	for s in S: if s.has("shadow"): s.shadow.visible = out_
	if aiming and not G.auto:
		for s in locals():
			var q: Node3D = ring[s.p.slot]
			q.visible = not mine.has(s.p.slot) and mark.get(s.p.slot, -1) >= 0
			if q.visible: q.position = _at(D[mark[s.p.slot]].c, .15 + s.p.slot * .004)
			q.scale = Vector3.ONE * (1 + .06 * sin(now * 9))

func draw_on() -> void:
	if D.size() < CROWD or G.auto and not practice: return
	if out_ or phase != "play": return
	var us := locals()
	if aiming and us.any(func(s): return not mine.has(s.p.slot)): notice("Splash somebody real", "Get it right for %d. A stranger costs you 1" % HIT, ["Space or click", "A", ""])
	# whoever you are aiming at, over their head where the crowd cannot hide it
	if aiming: for s in us:
		var m: int = mark.get(s.p.slot, -1)
		if m >= 0 and not mine.has(s.p.slot): pointer(at(D[m].g.position + Vector3(0, 2.0, 0)) + Vector2((us.find(s) - (us.size() - 1) / 2.0) * 26, sin(now * 9) * 4), s, G.colour(s.p) if us.size() > 1 else Color("ffd84a"))
	# sharing a screen? Then nobody is pointed out, or everybody would know. You find yourself by how you move
	if us.size() != 1: return
	var s: Dictionary = us[0]
	pointer(at(D[who[s.p.slot]].g.position + Vector3(0, 1.85, 0)) + Vector2(0, sin(now * 6) * 3), s, G.colour(s.p))
	if dancing or aiming: UI.small(ui, "Pocketed: %d" % s.bank, Vector2(26, ui.size.y - 122), 24)

## The arrow over your seat would give you away, so there is none.
func arrow(_s: Dictionary, _c: Color) -> void: pass
