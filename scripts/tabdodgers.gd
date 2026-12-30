extends Arena
## Tab Dodgers. One against three. The bartender has a stack of unpaid tabs; three guests are drinking for free.
## The dodgers look exactly like the rest of the crowd. The bartender is big, plain to see, and always shows what they are up to.
## Most of the crowd really do pay, and they drink too. The phone rings, and now and then the lights go.
## The crowd is worked out from one shared shuffle and the shared clock, so it is the same crowd on every screen.
var TIME: float:
	get: return tu("time")
var CROWD: int:
	get: return int(tu("crowd"))
var NEED: int: ## drinks the three want between them
	get: return int(tu("need"))
var TABS: int: ## tabs the bartender wants to hand out
	get: return int(tu("tabs"))
var SIP: float: ## how long you stand there to finish one
	get: return tu("sip")
const SPOTS := [[-6.4, -5.7], [0, -5.7], [6.4, -5.7], [-10.9, 1.2], [10.9, 1.2], [-3.6, 6.0], [3.6, 6.0]]
const PHONES := [[-10.4, -4.3], [10.4, -4.3]]
var RING: float: ## seconds before whoever is calling gives up, and tears up a tab
	get: return tu("ring")
var DARK: float: ## how long a power cut lasts
	get: return tu("dark")
var phones := []
var ring_ := {}          ## {at, till} while a phone is ringing
var dark := -9.0         ## when the lights went out
var dim := 0.0
var fuss := 0            ## how many interruptions so far
var guest_t := 0.0       ## until the next paying guest drinks up
var bell := 0.0
var same := 0            ## what the whole crowd looks like: nobody who is playing
var bar := []            ## drinks: {x, z, n, full, back}
var crowd := []
var clock := 0.0
var clue := {}           ## where a drink just vanished
var tell_ := {}          ## who has been given away, and until when
var keeper_ := {}           ## the bartender
var drunk := 0
var paid := 0
var busy_ := ""          ## what the sign over the bartender says
var busy_t := 0.0
var pad_: Node3D         ## the stack of tabs in the bartender's hand
var spot_: Node3D        ## the ring round whoever the bartender is looking at

func _ready() -> void:
	for i in Garnish.CAST.size():
		if G.players.all(func(p): return p.ch != i):
			same = i
			break
	run = 3.3 * tu("feet")
	grip = 900.0
	rub = 900.0
	jumps = false
	bumps = false
	scene(25, 15.2, 15, 17, Vector3(0, .6, 1.3))
	_begin()

func controls() -> Array:
	if one < 0: return super()
	return [KEY_MOVE, ["X or click", "X", "Hand them the tab"]] if one == me.p.slot else [KEY_MOVE, ["Stand still", "Let go", "Sneak a drink"]]

## Put on a costume: the crowd's, or your own.
func _dress(s: Dictionary, look: int) -> void:
	s.g.queue_free()
	Garnish.shade = false
	s.g = Garnish.make(self, look, spot(s), SIZE)
	Garnish.shade = true

func _play() -> void:
	await deal()
	await draw_sides()
	level()
	Sets.party(W)
	bar.clear()
	crowd.clear()
	tell_.clear()
	clue = {}
	clock = 0
	drunk = 0
	paid = 0
	busy_ = ""
	ring_ = {}
	dark = -9.0
	dim = 0
	fuss = 0
	guest_t = 2.5
	phones.clear()
	for q in PHONES: phones.append(_phone(q[0], q[1]))
	keeper_ = S[one]
	ground = .075   # shadows lie over the coasters, not in them
	for q in SPOTS:
		flat(Kit.ell(.85, .85, 28), "f03a22", Vector3(q[0], .02, q[1]), .003, .04)
		flat(Kit.ell(.62, .62, 28), "fff0d0", Vector3(q[0], .06, q[1]), 0.0, 0.0)
		bar.append({x = q[0], z = q[1], n = Props.martini(W, Vector3(q[0], .09, q[1]), .5), full = true, back = 0.0})
	Garnish.shade = false
	for i in CROWD:
		var c := {p = {human = false}, g = Garnish.make(W, same, Vector3.ZERO, SIZE), x = 0.0, y = 0.0, z = 0.0, vx = 0.0, vz = 0.0, dx = 0.0, dz = 1.0, on = true, stun = 0.0, punch = 0.0, big = 1.0, still = false, legs = [], at = 0, wet = 0.0}
		c.shadow = Kit.add(W, Kit.lathe([[1, 0], [0, 0]], 24), Kit.flat(Kit.INK, .3), Vector3.ZERO, Vector3(.56, 1, .34), {line = 0.0})
		_life(c)
		crowd.append(c)
	Garnish.shade = true
	for s in S:
		s.merge({score = 0, card = "The bartender" if s == keeper_ else "0 drinks", plan = [], wait_ = 0.0, hunt = {}, big = 1.55 if s == keeper_ else 1.0}, true)
		_dress(s, s.p.ch if s == keeper_ else same)
		put(s, randf_range(-9, 9), randf_range(-4.6, 4.8))
		s.g.mood = "idle"
	put(keeper_, 0, .4)
	pad_ = Kit.grp(W)
	Kit.add(pad_, Kit.extrude(Kit.poly([[-.34, -.5], [.34, -.5], [.34, .5], [-.34, .5]]), .1), "cream", Vector3.ZERO, 1.0, {line = .003})
	for i in 3: Kit.paper(pad_, Kit.rrect(.44 - i * .08, .07, .02), "f03a22" if i == 2 else "2a1024", Vector3(-.02, .25 - i * .2, .07))
	spot_ = Kit.grp(W)
	Kit.add(spot_, Kit.lathe([[.86, 0], [1.08, 0]], 40), Kit.flat("2a1024"), Vector3(0, .05, 0), 1.0, {line = 0.0})
	Kit.add(spot_, Kit.lathe([[.9, 0], [1.04, 0]], 40), Kit.flat("ffc53d"), Vector3(0, .06, 0), 1.0, {line = 0.0})
	spot_.visible = false
	_count()
	await versus(["The Bartender", "The Tab Dodgers"], ["Spot them in the crowd. Hand out %d tabs" % TABS, "Blend in. Sneak %d drinks between you" % NEED])
	await countdown("You are the bartender. Find them" if me == keeper_ else "%s is after you. Blend in" % keeper_.p.name)
	live = true

## A big red telephone on a stool.
func _phone(x: float, z: float) -> Node3D:
	var g := Kit.grp(W, x, 0, z)
	Kit.add(g, Kit.lathe([[0, 0], [.62, 0], [.6, .1], [.16, .18], [.16, .8], [.66, .88], [.66, 1.02], [0, 1.02]], 28), Kit.flat("0fa39a"), Vector3.ZERO, 1.0, {line = .003})
	var n := Kit.grp(g, 0, 1.02, 0)
	Kit.add(n, Kit.extrude(Kit.poly([[-.62, 0], [.62, 0], [.42, .62], [-.42, .62]]), .62), "tomato", Vector3.ZERO, 1.0, {line = .003})
	Kit.paper(n, Kit.ell(.23, .23, 24), "fff0d0", Vector3(0, .28, .33))
	Kit.paper(n, Kit.ell(.09, .09, 14), "f03a22", Vector3(0, .28, .35))
	Kit.add(n, Kit.extrude(Kit.bez(-.86, .62, [[-.86, .98, .86, .98, .86, .62], [.8, .5, .56, .5, .5, .66], [.3, .76, -.3, .76, -.5, .66], [-.56, .5, -.8, .5, -.86, .62]]), .3), "tomato", Vector3(0, .02, 0), 1.0, {line = .003})
	return n

func _count() -> void:
	tally[0] = "%d of %d tabs" % [paid, TABS]
	tally[1] = "%d of %d drinks" % [drunk, NEED]

func _spot() -> Vector2: return Vector2(randf_range(-half.x, half.x), randf_range(-half.y, half.y))

func _by(i: int) -> Vector2:
	var q: Array = SPOTS[i]
	return Vector2(clampf(q[0] + randf_range(-.7, .7), -half.x, half.x), clampf(q[1], -half.y, half.y))

## Walk there the way a player on arrow keys would: diagonal first, then straight.
func _legs(a: Vector2, b: Vector2) -> Array:
	var d := b - a
	var m := minf(absf(d.x), absf(d.y))
	var out := []
	var diag := Vector2(signf(d.x), signf(d.y)) * m
	if m > .1: out.append(diag)
	var rest := d - (diag if m > .1 else Vector2.ZERO)
	if absf(rest.x) > absf(rest.y): rest.y = 0
	else: rest.x = 0
	if rest.length() > .1: out.append(rest)
	if randf() < .4: out.reverse()
	return out

## A whole evening for one of the crowd: stroll, stand about, hover by a drink.
func _life(c: Dictionary) -> void:
	var p := _spot()
	var t := -4.0
	while t < TIME + 30:
		if randf() < .75:
			var u := randf_range(.3, 2.2)
			c.legs.append([t, p, Vector2.ZERO, u])
			t += u
		for l in _legs(p, _by(randi() % SPOTS.size()) if randf() < .45 else Vector2(clampf(p.x + randf_range(-6, 6), -half.x, half.x), clampf(p.y + randf_range(-4, 4), -half.y, half.y))):
			c.legs.append([t, p, l.normalized(), l.length() / run])
			p += l
			t += l.length() / run

func _stroll(c: Dictionary) -> void:
	var t := now - 4 if phase != "teach" else -4.0
	while c.at > 0 and c.legs[c.at][0] > t: c.at -= 1
	while c.at < c.legs.size() - 1 and c.legs[c.at + 1][0] <= t: c.at += 1
	var l: Array = c.legs[c.at]
	var u := clampf(t - l[0], 0, l[3])
	c.x = l[1].x + l[2].x * u * run
	c.z = l[1].y + l[2].y * u * run
	c.vx = l[2].x * run
	c.vz = l[2].y * run
	if l[2] != Vector2.ZERO:
		c.dx = l[2].x
		c.dz = l[2].y

func _move(s: Dictionary, i: Dictionary) -> void:
	if s == keeper_:
		s.fast = tu("keep")
		super(s, i)
		return
	# the crowd and the dodgers walk the same way: eight directions, one speed
	var v := Vector2(i.get("x", 0.0), i.get("z", 0.0))
	if v.length() > .35:
		v = Vector2.from_angle(snappedf(v.angle(), PI / 4))
		i.x = v.x
		i.z = v.y
	else:
		i.x = 0.0
		i.z = 0.0
	i.act = false
	super(s, i)
	if not live or s.stun > 0: return
	var by := _near(s)
	if by >= 0 and bar[by].full and v.length() < .35:
		s.wait_ += STEP
		if s.wait_ > SIP:
			s.wait_ = 0.0
			ask("sip%d" % s.p.slot, "sip", [s.p.slot, by])
	else: s.wait_ = 0.0

func _near(s: Dictionary) -> int:
	for i in bar.size(): if Vector2(s.x - bar[i].x, s.z - bar[i].z).length() < 1.35: return i
	return -1

func tick() -> void:
	busy_t = maxf(0, busy_t - STEP)
	if not live: return
	clock += STEP
	for q in bar:
		if not q.full and N.clock() > q.back:
			q.full = true
			q.n.visible = true
	Dress.say(top, "Last orders!" if TIME - clock < 10 else "")
	drain(TIME - clock, TIME)
	if ring_:
		bell -= STEP
		if bell <= 0:
			bell = .62
			G.sfx("ding", 1.7)
		if N.drives(keeper_.p) and keeper_.stun <= 0:
			var q: Array = PHONES[ring_.at]
			if Vector2(keeper_.x - q[0], keeper_.z - q[1]).length() < 1.7: ask("phone", "phone", [true])
	if not N.boss: return
	if clock >= TIME:
		N.tell("end")
		return
	# the lights and the phone take turns
	if clock > tu("fuss") * .82 + fuss * tu("fuss") and clock < TIME - 6: N.tell("fuss", [fuss % 2, randi() % 2])
	if ring_ and N.clock() > ring_.till: N.tell("phone", [false])
	# an honest guest who has been standing by a drink picks it up
	guest_t -= STEP
	if guest_t <= 0:
		for k in crowd.size():
			var c: Dictionary = crowd[k]
			var by := _near(c)
			if by < 0 or not bar[by].full or Vector2(c.vx, c.vz).length() > .1 or now - 4 - c.legs[c.at][0] < .7: continue
			if S.any(func(s): return s != keeper_ and _near(s) == by): continue
			guest_t = randf_range(1.6, 3.4)
			N.tell("guest", [by, k])
			break

## Who gets the tab if you hand it over now: the closest one in front of you.
func _target(s: Dictionary) -> Array:
	var best := []
	var far := 2.5
	for k in 2:
		var l: Array = S if k == 0 else crowd
		for i in l.size():
			var o: Dictionary = l[i]
			if o == s or not o.g.visible or (k == 0 and o.ref > N.clock()): continue
			var d := Vector2(o.x - s.x, o.z - s.z)
			if d.length() < far and (d.length() < .7 or d.normalized().dot(Vector2(s.dx, s.dz).normalized()) > .25):
				far = d.length()
				best = [k, i]
	return best

func act(s: Dictionary) -> void:
	if s.cd > 0 or not live or s != keeper_: return
	var t := _target(s)
	if t.is_empty(): return
	s.cd = .7
	N.req("tab", [s.p.slot, t[0], t[1]])

func allow(n: String, a: Array) -> bool:
	match n:
		"sip": return live and bar[a[1]].full and N.clock() > S[a[0]].ref
		"phone": return live and not ring_.is_empty()
		"tab": return live and (a[1] == 1 or N.clock() > S[a[2]].ref)
	return super(n, a)

func _sign(s: String, secs: float) -> void:
	busy_ = s
	busy_t = secs

func on_ev(n: String, a: Array) -> void:
	super(n, a)
	match n:
		"sip":
			var s: Dictionary = S[a[0]]
			var q: Dictionary = bar[a[1]]
			q.full = false
			q.back = N.clock() + tu("refill")
			q.n.visible = false
			s.score += 1
			drunk += 1
			s.card = "%d drink%s" % [s.score, "" if s.score == 1 else "s"]
			_count()
			clue = {who = s, t = N.clock(), at = a[1]}
			G.sfx("gulp")
			# the bartender hears the glass go, but not whose hand it was
			pop("Gulp!" if me == keeper_ else "+1", q.x, q.z, UI.CREAM if me == keeper_ else G.loud(s.p))
			if drunk >= NEED and N.boss: N.tell("end")
		"guest":
			var q: Dictionary = bar[a[0]]
			q.full = false
			q.back = N.clock() + tu("refill")
			q.n.visible = false
			crowd[a[1]].g.pop(5)
			clue = {who = crowd[a[1]], t = N.clock(), at = a[0]}
			G.sfx("gulp")
			# the bartender hears just the same thing. Everyone else can see who pays
			pop("Gulp!" if me == keeper_ else "Paid", q.x, q.z, UI.CREAM)
		"fuss":
			fuss += 1
			if a[0] == 0:
				dark = N.clock()
				G.sfx("crack")
				_sign("Who turned off the lights?", DARK - .4)
			else:
				ring_ = {at = a[1], till = N.clock() + RING}
				bell = 0
				_sign("The phone!", 2.0)
		"phone":
			var q: Array = PHONES[ring_.at] if ring_ else PHONES[0]
			ring_ = {}
			if a[0]:
				_sign("Wrong number", 1.4)
				G.sfx("pick")
				keeper_.g.pop(6)
				if N.drives(keeper_.p): keeper_.stun = .5
			else:
				if paid > 0: paid -= 1
				keeper_.score = paid
				_count()
				_sign("The boss tore up a tab" if paid else "The boss is furious", 1.8)
				G.sfx("lose", .8)
				pop("Missed call", q[0], q[1], Color("ff8d74"))
		"tab":
			keeper_.punch = .25
			keeper_.g.pop(6)
			if a[1] == 0:
				var o: Dictionary = S[a[2]]
				o.ref = N.clock() + tu("safe")
				paid += 1
				keeper_.score = paid
				_count()
				_sign("Got %s!" % o.p.name, 1.6)
				tell_[a[2]] = N.clock() + 1.6
				G.sfx("register")
				kick(.18)
				pop("Pay up, %s!" % o.p.name, o.x, o.z, Color("ffc53d"))
				Fx.burst(W, Vector3(o.x, 1.4, o.z), ["fff0d0", "ffc53d", "f03a22"], 16, 5.0, .13, 0)
				# caught: off comes the costume, then back into the crowd somewhere else
				_dress(o, o.p.ch)
				o.g.mood = "sad"
				if N.drives(o.p):
					o.stun = tu("caught")
					o.wait_ = 0.0
				if paid >= TABS and N.boss: N.tell("end")
				await wait(1.5)
				if live:
					_dress(o, same)
					o.g.mood = "idle"
					if N.drives(o.p):
						var p := _spot()
						put(o, p.x, p.y)
						o.plan = []
			else:
				var c: Dictionary = crowd[a[2]]
				c.wet = 1.4
				_sign("Oops. Just a guest", 1.8)
				if N.drives(keeper_.p): keeper_.merge({stun = tu("wrong"), cd = tu("wrong") + .2}, true)
				G.sfx("lose", 1.1)
				pop("I paid!", c.x, c.z, Color("ff8d74"))
		"end":
			if not live: return
			live = false
			phase = "wait"
			G.sfx("go", .7)
			spot_.visible = false
			var win := 1 if drunk >= NEED else 0
			Dress.say(top, "Drunk dry! The dodgers get away" if win else "All paid up!" if paid >= TABS else "Time! The bartender wins")
			for s in S:
				if s == keeper_: continue
				tell_[s.p.slot] = N.clock() + 60
				_dress(s, s.p.ch)
				s.g.pop(9)
			await wait(2.2)
			finish_sides(win)

func _process(dt: float) -> void:
	super(dt)
	if not W: return
	for c in crowd:
		_stroll(c)
		c.wet = maxf(0, c.wet - dt)
		c.stun = c.wet
		c.merge({qx = c.x, qy = c.y, qz = c.z}, true)
		_pose(c, dt)
	dim = move_toward(dim, 1.0 if live and N.clock() - dark < DARK else 0.0, dt * 5)
	for i in phones.size():
		if not is_instance_valid(phones[i]): continue
		var on_: bool = live and ring_ and ring_.at == i
		phones[i].rotation.z = sin(now * 46) * .1 * float(fmod(now, .62) < .4) if on_ else 0.0
		phones[i].scale = Vector3.ONE * lerpf(phones[i].scale.x, 1.25 if on_ else .95, minf(1, dt * 10))
	if keeper_.is_empty() or not is_instance_valid(pad_): return
	pad_.position = keeper_.g.position + Vector3(.95 * (1 if keeper_.dx >= -.1 else -1), 1.0 + (.5 if keeper_.punch > 0 else 0.0), .75)
	pad_.rotation.z = sin(now * 5) * .08 - .15
	# a ring on the floor round whoever the bartender is eyeing up, on everyone's screen
	var t := _target(keeper_) if live and keeper_.stun <= 0 else []
	spot_.visible = not t.is_empty()
	if t:
		var o: Dictionary = (S if t[0] == 0 else crowd)[t[1]]
		spot_.position = Vector3(o.x, 0, o.z)
		spot_.scale = Vector3.ONE * (1 + .06 * sin(now * 12))
		if busy_t <= 0: busy_ = "Is it this one?" if Vector2(keeper_.vx, keeper_.vz).length() < 1 else "Looking"
	elif busy_t <= 0: busy_ = "Looking"

func arrow(s: Dictionary, c: Color) -> void: if s != keeper_: super(s, c)

func extra() -> void:
	if phase not in ["play", "wait", "count"] or keeper_.is_empty(): return
	if dim > .01:
		# a power cut. The bartender has a torch; the dodgers know the room by heart
		if me == keeper_: ui.draw_arc(at(spot(keeper_) + Vector3(0, .9, 0)), 135 + 1000, 0, TAU, 72, Color("1c0a22", .95 * dim), 2000)
		else: ui.draw_rect(Rect2(Vector2.ZERO, ui.size), Color("1c0a22", .5 * dim))
	if ring_ and live:
		var q: Array = PHONES[ring_.at]
		var p := at(Vector3(q[0], 2.9, q[1]))
		p.x = clampf(p.x, 110, ui.size.x - 110)
		UI.clock(ui, p + Vector2(0, 52), maxf(0, ring_.till - N.clock()), RING, .8)
		UI.big(ui, "Ring!", p, 40 if fmod(now, .62) < .4 else 34, Color("ffd84a"), Color("8f1030"))
	# the dodgers know each other. The bartender does not
	for i in 4:
		var s: Dictionary = S[i]
		if s == keeper_ or s.p.human or not s.g.visible: continue
		if me != keeper_ or tell_.get(i, 0.0) > N.clock(): arrow(s, G.colour(s.p))
	if phase == "count": return
	# the sign over the bartender
	var a := at(keeper_.g.position + Vector3(0, 2.35 * keeper_.big, 0))
	var w := UI.display().get_string_size(Words.t(busy_), HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x + 40
	var y := maxf(a.y - 20, 128)
	ui.draw_colored_polygon(PackedVector2Array([Vector2(a.x - 12, y + 16), Vector2(a.x + 12, y + 16), Vector2(a.x, y + 36)]), UI.INK)
	UI.cut(ui, Rect2(a.x - w / 2, y - 22, w, 42), Color("ff8d74") if busy_.begins_with("Oops") else Color("ffc53d"), 1, 4)
	UI.text(ui, busy_, Vector2(a.x, y - 1), 24, UI.INK)
	for s in locals():
		if phase != "play" or s.wait_ < .05: continue
		var b := at(spot(s) + Vector3(0, 2.9, 0)) + Vector2(44 if G.duo else 0, 0)
		ui.draw_arc(b, 15, 0, TAU, 28, UI.INK, 11, true)
		ui.draw_arc(b, 15, -PI / 2, -PI / 2 + TAU * minf(1, s.wait_ / SIP), 28, Color("ffd84a"), 6, true)

func think(s: Dictionary) -> Dictionary:
	var p := Vector2(s.x, s.z)
	if s == keeper_:
		if ring_: return toward(s, PHONES[ring_.at][0], PHONES[ring_.at][1], 1.2)
		if N.clock() - dark < DARK: return toward(s, s.T.x, s.T.y, .4)
		# somebody near that empty glass did it. But who?
		if clue and N.clock() - clue.t < .1 and s.hunt.is_empty() and randf() < .05 + .05 * skill():
			var near := []
			var q: Dictionary = bar[clue.at]
			for k in 2: for o in (S if k == 0 else crowd): if o != keeper_ and o.g.visible and Vector2(o.x - q.x, o.z - q.z).length() < 2.6: near.append(o)
			var who: Dictionary = clue.who if randf() < .22 + .26 * skill() or near.is_empty() else near.pick_random()
			s.hunt = {who = who, till = N.clock() + 4.5}
		if s.hunt:
			var o: Dictionary = s.hunt.who
			if N.clock() > s.hunt.till or not o.g.visible: s.hunt = {}
			else:
				var d := Vector2(o.x, o.z) - p
				var t := _target(s)
				if d.length() < 2.0 and t and (S if t[0] == 0 else crowd)[t[1]] == o:
					s.hunt = {}
					return {x = d.x * .1, z = d.y * .1, act = true}
				return toward(s, o.x, o.z, .8)
		if s.lag <= 0:
			s.lag = randf_range(1.0, 2.2)
			var q: Dictionary = bar.pick_random()
			s.T = Vector2(q.x, q.z) * .72
		return toward(s, s.T.x, s.T.y, .4)
	if s.plan.is_empty():
		if randf() < .5: s.plan.append([Vector2.ZERO, randf_range(.2, 1.4)])
		var k := randi() % SPOTS.size()
		var near := Vector2(keeper_.x - bar[k].x, keeper_.z - bar[k].z).length() < 3.6
		var stop: bool = bar[k].full and not near and randf() < .5 + .25 * skill()
		for l in _legs(p, _by(k) if stop else _spot()): s.plan.append([l.normalized(), l.length() / run])
		if stop: s.plan.append([Vector2.ZERO, 1.1])
	s.plan[0][1] -= STEP
	var v: Vector2 = s.plan[0][0]
	if s.plan[0][1] <= 0: s.plan.pop_front()
	return {x = v.x, z = v.y}
