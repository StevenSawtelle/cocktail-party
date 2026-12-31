extends Plat
## Top Shelf. Three climbs up the back bar with a spill rising underneath.
## Nobody is ever out: the spill floats you back up on a slice of lemon.
var HIGH: float:
	get: return tu("high")
const PLACES := [5, 3, 2, 1]
var PLACE: Array:
	get: return PLACES if S.size() < 5 else [9, 7, 5, 4, 3, 2, 1, 0]
var climb := 0
var flood := -6.0
var flood_to := -6.0
var sea: Node3D
var olives := []
var goal := {}
var home := []
var first := 0.0
var clock := 0.0
var surge := 0.0         ## the spill is about to jump up, then does
var surges := 0

func _ready() -> void:
	scene(25, 14.2)
	for s in S: s.merge({olives = 0, float = 0.0, slice = null}, true)
	_begin()

func _play() -> void:
	for s in S:
		s.merge({score = 0, card = "", olives = 0}, true)
		s.g.mood = "idle"
	for k in int(tu("climbs")):
		climb = k
		stands(k + 1, int(tu("climbs")), "Climb")
		await deal()
		_build()
		if k: unsweep()
		await countdown("Climb!" if k == 0 else "Last climb" if k == int(tu("climbs")) - 1 else "Climb again")
		live = true
		while live: await get_tree().process_frame
		for i in S.size():
			home[i].score += PLACE[i]
			home[i].late_ = 9 - i
			_card(home[i])
			pop("+%d" % PLACE[i], home[i].x, home[i].y, G.loud(home[i].p))
			home[i].g.mood = "happy" if i == 0 else "idle"
		Dress.say(top, "%s was first up" % home[0].p.name)
		G.sfx("ding")
		await wait(1.7)
		if k < int(tu("climbs")) - 1:
			await sweep()
			for s in S: s.g.mood = "idle"
	var o := S.duplicate()
	o.sort_custom(func(a, b): return a.score > b.score if a.score != b.score else home.find(a) < home.find(b))
	finish(o)

func _card(s: Dictionary) -> void: s.card = "%d olive%s" % [s.olives, "" if s.olives == 1 else "s"]

func _build() -> void:
	level()
	olives.clear()
	home.clear()
	first = 0
	clock = 0
	surge = 0
	surges = 0
	flood = -5.0
	now = 0
	# quiet tones, so only things you can touch are bright
	Places.climb(W, climb, HIGH)
	ledge(0, 0, 10.4, "bar", {h = 5.0})
	var prev := [plats[0]]
	var y := 0.0
	var n := 0
	while y < HIGH - 4:
		y += randf_range(1.9, 2.25)
		n += 1
		var made := []
		if n % 7 == 0:
			made.append(ledge(randf_range(-3, 3), y, 4.6, "wood"))
		else:
			var from: Dictionary = prev.pick_random()
			for q in 3 if n % 3 == 0 else 2:
				var kind := _kind(n)
				var w: float = {wood = randf_range(1.3, 2.1), ice = 1.25, stool = .7, coaster = 1.05, tray = 1.2, wine = 1.7}[kind]
				var x := 0.0
				for tries in 12:
					if q == 0:
						kind = "wood" if kind == "stool" else kind
						w = 1.4 if kind == "wood" else w
						x = from.x + [-1, 1].pick_random() * (minf(from.w, 4) + w + randf_range(-1.2, 1.3))
					else: x = randf_range(-9, 9)
					x = clampf(x, -9.6 + w, 9.6 - w)
					if kind == "tray": x = clampf(x, -7.0, 7.0)   # room for its rail
					if made.all(func(m): return absf(m.x - x) > m.w + w + 1.0): break
					if tries == 11: x = 99
				if x > 50: continue
				var o := {}
				if kind == "tray": o = {sway = minf(1.6, 9.4 - w - absf(x)), rate = randf_range(1.0, 1.5), off = randf() * TAU}
				if kind == "ice": o = {falls = true, away = tu("thaw")}
				made.append(ledge(x, y, w, kind, o))
		for m in made:
			if m.kind in ["wood", "ice", "wine"] and randf() < .4: m.ol = _olive(m.x + randf_range(-.6, .6) * m.w, y + .75)
			elif m.kind == "wood" and m.w > 1.6 and randf() < .4: _bottle(m)
		# a golden one now and then, floating off to the side where it costs you time
		if n % 8 == 4:
			# just past the end of a ledge, where one jump always gets it
			var m: Dictionary = made.pick_random()
			var d: float = -signf(m.x + .01) if absf(m.x) + m.w > 7.4 else [-1.0, 1.0].pick_random()
			_olive(m.x + d * (m.w + randf_range(.7, 1.3)), y + randf_range(1.3, 1.7), true)
		prev = made
	y += 2.2
	goal = ledge(0, y, 5.0, "wood")
	Props.shaker(W, Vector3(3.4, y, -.2), .9)
	# lights strung over the finish, so the top is easy to spot from below
	Sets.lanterns(Sets.mover(W), Vector3(-6.4, y + 4.6, -.9), Vector3(6.4, y + 4.6, -.9), 7, 1.1)
	sea = wave(["ff8a1f", "cherry", "zest"][climb])
	var at_ := range(S.size()).map(func(i): return across(i, 3.0, 13.0))
	at_.shuffle()
	for i in S.size():
		S[i].float = 0.0
		if S[i].slice: S[i].slice = null
		put(S[i], at_[i], 0)
	flood_to = flood
	eye = Vector2(0, 3.6)
	zoom = 1.0
	want_zoom = 1.0
	frame()

func firm(p: Dictionary) -> float: return tu("melt") if p.kind == "ice" else super(p)

func _kind(n: int) -> String:
	var bag: Array = [
		["wood", "wood", "wood", "ice", "ice", "tray", "stool"],
		["wine", "wine", "wine", "wood", "tray", "stool", "coaster"],
		["wood", "coaster", "coaster", "tray", "tray", "ice", "stool"]][climb]
	return "wood" if n < 3 and climb != 1 else bag.pick_random()

func _olive(x: float, y: float, gold := false) -> Node3D:
	var n := Kit.grp(W, x, y, .3)
	if gold: Kit.paper(n, Kit.star(10, .78, .52), "fff0d0", Vector3(0, 0, -.2))
	Props.cut(n, Kit.ell(.32, .36) if not gold else Kit.ell(.42, .46), "mustard" if gold else "olive", Vector3.ZERO, .3, {inset = .04, rz = .3})
	Kit.paper(n, Kit.ell(.1, .09, 14), "tomato", Vector3(.06, .16, .18))
	Kit.bake(n)
	olives.append({x = x, y = y, n = n, worth = int(tu("gold")) if gold else 1})
	return n

## Stands on a ledge until someone knocks it off onto whoever is below.
func _bottle(m: Dictionary) -> void:
	var d: float = [-1, 1].pick_random()
	var n := Kit.grp(m.node, d * (m.w - .45), 0, .2)
	m.jk = randi() % 10
	Props.bottle(n, Vector3.ZERO, m.jk, BOTTLE)
	Kit.bake(n)
	m.jug = n
	m.jd = d

func tick() -> void:
	if not live:
		_float()
		return
	clock += STEP
	# ice shrinks a little before it lets go, the same as in On the Rocks
	for p in plats: if p.kind == "ice" and p.t > 0: p.node.scale = Vector3.ONE * lerpf(.8, 1.0, minf(1, p.t / tu("melt")))
	var up := -99.0
	var lo := 999.0
	for s in S:
		if s.done: continue
		up = maxf(up, s.y)
		lo = minf(lo, s.y)
	var us := locals().filter(func(s): return not s.done)
	if up > -90 and us:
		var hi: float = us.map(func(s): return s.y).max()
		var low: float = us.map(func(s): return s.y).min()
		want_zoom = clampf((up - lo + 5.0) / 9.0, 1.0, 1.4)
		var y := clampf((up + lo) / 2 + .8, maxf(3.6, hi - 1.2), maxf(3.6, low + room_down() - 2.0))
		follow(maxf(y, flood + room_down() - .9))
	elif up > -90:
		want_zoom = clampf((goal.y - lo + 5.0) / 9.0, 1.0, 1.4)
		follow(goal.y - 1.0)
	surge = maxf(0, surge - STEP)
	if N.boss:
		if clock > tu("surge") * .92 + surges * tu("surge") and clock < 40 and home.is_empty(): N.tell("surge")
		flood = maxf(flood + STEP * ((.55 + clock * .018 * tu("ramp")) * tu("flood") if surge <= 0 or surge > 1.0 else 3.2 * tu("surgev")), up - 8.4 if up > -90 else flood)
		flood = minf(flood, goal.y - 2.6)
	else: flood += (flood_to - flood) * minf(1, STEP * 6)
	_float()
	for s in S:
		if s.done or not N.drives(s.p): continue
		if s.float <= 0 and s.y < flood - .5:
			s.float = tu("float")
			s.vy = 0.0
			s.on = {}
			N.req("dunk", [s.p.slot])
		for k in olives.size():
			var o: Dictionary = olives[k]
			if o.n.visible and absf(o.x - s.x) < .7 and absf(o.y - s.y - .6) < .95:
				o.n.visible = false
				N.req("olive", [k, s.p.slot])
		for p in plats:
			if p.has("jug") and absf(p.x + p.jd * (p.w - .45) - s.x) < .65 and absf(p.y - s.y) < .6 and (absf(s.vx) > 6.2 or s.punch > 0):
				ask("jug%d" % p.i, "jug", [p.i, s.p.slot])
		if s.on == goal:
			ask("home%d" % s.p.slot, "home", [s.p.slot])
	if home: first += STEP
	if surge > 0: Dress.say(top, "Big wave coming!" if surge > 1.0 else "Climb!")
	else: Dress.say(top, ("First to the top wins" if home.is_empty() else "%s is up there!" % home[0].p.name) if us else "Up top!")
	if N.boss and (home.size() >= S.size() or first > tu("wait_") or clock > 45):
		var rest := S.filter(func(s): return s not in home)
		rest.sort_custom(func(a, b): return a.y > b.y)
		N.tell("end", [(home + rest).map(func(s): return s.p.slot)])

func world() -> Array: return [snappedf(flood, .001)]
func on_world(_t: float, a: Array) -> void: flood_to = a[0]

func allow(n: String, a: Array) -> bool:
	match n:
		"olive": return not olives[a[0]].has("got")
		"jug": return plats[a[0]].has("jug")
		"home": return live and S[a[0]] not in home
	return super(n, a)

func on_ev(n: String, a: Array) -> void:
	super(n, a)
	match n:
		"surge":
			surges += 1
			surge = 2.4
			G.sfx("sad", .7)
			kick(.12)
		"dunk":
			var s: Dictionary = S[a[0]]
			G.sfx("splash")
			var gone_ := mini(s.olives, int(tu("lose")))
			if gone_ > 0:
				s.olives -= gone_
				s.score -= gone_
				_card(s)
				pop("-1", s.x, s.y + 1, Color("ff8d74"))
		"olive":
			var o: Dictionary = olives[a[0]]
			var s: Dictionary = S[a[1]]
			o.got = true
			o.n.visible = false
			s.olives += o.worth
			s.score += o.worth
			_card(s)
			if s.p.human: G.sfx("coin")
			pop("+%d" % o.worth, s.x, s.y, G.loud(s.p))
		"jug":
			# the very same bottle tips off the end
			var p: Dictionary = plats[a[0]]
			if not p.has("jug"): return
			throw("bottle", p.x + p.jd * (p.w - .45), p.y + .6, p.jd * 3.4, 3.0, S[a[1]], p.jk).skip = a[1]
			G.sfx("tick", 1.5)
			p.jug.queue_free()
			p.erase("jug")
		"home":
			var s: Dictionary = S[a[0]]
			s.done = true
			home.append(s)
			s.g.mood = "happy"
			s.vx = 0.0
			G.sfx("win" if home.size() == 1 else "join")
			if home.size() == 1: kick(.14)
			pop(Verdict.NTH[home.size() - 1], s.x, s.y, Color("ffc53d"))
		"end":
			home = a[0].map(func(i): return S[i])
			live = false

func _float() -> void:
	sea.position = Vector3(sin(now * 1.3) * 1.2, flood + (sin(now * 24) * .12 if surge > 1.0 else 0.0), 1.6)
	for s in S:
		var rival: bool = not N.drives(s.p)
		if rival: s.float = 1.0 if s.gx else 0.0
		if s.float > 0 and not rival:
			s.float -= STEP
			s.y = flood - .15 + sin(now * 5) * .08
			s.py = s.y
			s.vy = 0.0
			s.safe = .3
		if s.float > 0:
			if not s.slice:
				s.slice = Kit.grp(W)
				Props.cut(s.slice, Kit.bez(-.95, .1, [[-.8, -.75, .8, -.75, .95, .08]]), "zest", Vector3.ZERO, .5, {inset = .04})
				Kit.paper(s.slice, Kit.bez(-.74, .02, [[-.6, -.52, .6, -.52, .74, 0]]), "fff2a8", Vector3(0, 0, .28))
			s.slice.position = Vector3(s.x, s.y + .02, 1.9)
		elif s.slice:
			if not rival:
				s.vy = 18.5
				s.jmp = false
				s.T = {}
			G.sfx("whoosh", 1.3)
			s.slice.queue_free()
			s.slice = null

func think(s: Dictionary) -> Dictionary:
	var o := {x = 0.0, jump = false, held = true}
	s.stuck += STEP
	s.lag = maxf(0, s.lag - STEP)
	if s.T and (s.on == s.T or s.stuck > 2.4 or s.T.gone > 0 or s.T.y < s.y - 1):
		if s.on == s.T: s.lag = randf_range(.12, .5) * (1.5 - skill() * .9)
		s.T = {}
	if s.T.is_empty():
		if s.on.is_empty() and s.vy > 6: return o
		var best := 1e9
		for p in plats:
			var dy: float = p.y - s.y
			if p == s.on or p.gone > 0 or (p.falls and p.t > 0) or dy < .6 or dy > (2.7 if s.on else 1.5): continue
			var gap: float = maxf(0, absf(p.x - s.x) - p.w)
			if s.on: gap = maxf(0, absf(p.x - s.on.x) - p.w - s.on.w) * 1.6 + absf(p.x - s.x) * .35
			var c: float = gap + randf() * 2.5 - (1.5 if p.kind == "stool" else 0.0) + (2.0 if p.kind == "coaster" else .8 if p.falls else 0.0) - (1.5 if p.has("ol") and p.ol.visible else 0.0)
			if gap < 7 and c < best:
				best = c
				s.T = p
		s.stuck = 0.0
	if s.lag > 0 and s.on: return o
	o = seek(s, s.T)
	o.shove = shove_near(s, .012 + .03 * skill())
	return o
