extends Arena
## Last Stool. Dance on the spinning record. When the jukebox cuts out, there is one stool too few.
var spin := 0.0
var disc_: Node3D
var stools := []         ## {x, z, n, by, up}
var playing := false
var cut_at := 0.0
var wob_at := 0.0
var WARN: float: ## from the last note to the stools coming up
	get: return tu("warn")
var WIND: float: ## how long the record takes to wind down
	get: return tu("wind")
var CAMP: float: ## stand on a ring this long while the music plays and it throws you off
	get: return tu("camp")
var wind_at := 1e12      ## when the record starts to slow
var trick := 0.0         ## the end of a false alarm
var turn_ := 0.0         ## how fast it is really turning just now
var pops_at := 0.0       ## when the stools come up
var rate := .55         ## how fast the record turns, and which way
var going := []          ## still in
var gone := []           ## out, first out first
var waiting := 0.0

func _ready() -> void:
	scene(23.6, 14.2, 15, 17, Vector3(0, .6, 1.1))
	disc = 7.0
	half = Vector2(7, 7)
	_begin()

func _play() -> void:
	await deal()
	level()
	Sets.hifi(W, cam)
	flat(Kit.ell(7.5, 7.5, 64), "ffb81c", Vector3(0, .02, 0))
	disc_ = Kit.grp(W, 0, .1, 0)
	var add := func(r: float, c, y: float): Kit.add(disc_, Kit.extrude(Kit.ell(r, r, 64), 0), Kit.flat(c), Vector3(0, y, 0), 1.0, {line = 0.0, rx = -PI / 2})
	add.call(7.2, "2a1024", 0)
	for i in 5: add.call(6.7 - i * .85, "38162f" if i % 2 == 0 else "2a1024", .005 * (i + 1))
	add.call(2.3, "f03a22", .04)
	add.call(1.9, "ff8a1f", .045)
	add.call(.22, "fff0d0", .05)
	stools.clear()
	going = S.duplicate()
	gone.clear()
	for i in S.size():
		S[i].merge({score = 0, card = "Still in"}, true)
		S[i].g.mood = "idle"
		var a := i * TAU / S.size() + .7
		put(S[i], cos(a) * 4.6, sin(a) * 4.6)
	await countdown("Keep moving")
	for k in 3:
		stands(k + 1, 3, "Song")
		_clear()
		rate = [.55, -.75, .95][k]
		turn_ = rate
		wind_at = 1e12
		trick = 0
		pops_at = 1e12
		_rings(await N.agree("spots", _spots(_seats(k))))
		playing = true
		live = true
		G.music(true)
		Dress.say(top, "Keep moving")
		if N.boss:
			cut_at = N.clock() + randf_range(minf(tu("least"), tu("longest")), tu("longest"))
			wob_at = N.clock() + randf_range(1.6, 3.4) if randf() < tu("trick") else 1e12
		waiting = 0
		while live: await get_tree().process_frame
		await wait(1.5)
		await N.meet("again")
	var left: Array = going + []
	var out_ := gone.duplicate()
	out_.reverse()
	left.append_array(out_)
	finish(left)

## Three songs whoever is here: with a crowd, a few go out each time.
func _seats(k: int) -> int: return [[3, 2, 1], [3, 2, 1], [4, 2, 1], [5, 3, 1], [5, 3, 1]][clampi(S.size() - 4, 0, 4)][k]

func _clear() -> void:
	for q in stools:
		if q.n: q.n.queue_free()
		q.m.queue_free()
	stools.clear()
	for s in going:
		s.still = false
		s.done = false

## Where the seats will be, picked before the music starts.
func _spots(n: int) -> Array:
	var l := []
	for i in n:
		for t in 60:
			var p := Vector2.from_angle(randf() * TAU) * randf_range(2.6, 5.7)
			if l.all(func(q): return Vector2(q[0], q[1]).distance_to(p) > 3.4) or t == 59:
				l.append([snappedf(p.x, .01), snappedf(p.y, .01)])
				break
	return l

## The rings ride round on the record, flashing, for the whole song.
func _rings(l: Array) -> void:
	for p in l:
		var m := Kit.grp(disc_, p[0], .08, p[1])
		for e in [[1.2, Kit.INK, 0.0], [1.1, "ffd21f", .01], [.84, "7a1240", .02]]: Kit.add(m, Kit.extrude(Kit.ell(e[0], e[0], 36), 0), Kit.flat(e[1]), Vector3(0, e[2], 0), 1.0, {line = 0.0, rx = -PI / 2})
		var f := Kit.add(m, Kit.extrude(Kit.ell(.84, .84, 36), 0), Kit.flat("ff8a1f"), Vector3(0, .03, 0), 1.0, {line = 0.0, rx = -PI / 2})
		# a little stool, so nobody wonders what the ring is for
		var c := Kit.grp(m, 0, .045, 0)
		for e in [[Kit.poly([[-.5, .1], [.5, .1], [.44, .4], [-.44, .4]]), "fff0d0"], [Kit.poly([[-.3, .1], [-.16, .1], [-.26, -.46], [-.42, -.46]]), "fff0d0"], [Kit.poly([[.3, .1], [.16, .1], [.26, -.46], [.42, -.46]]), "fff0d0"]]: Kit.add(c, Kit.extrude(e[0], 0), Kit.flat(e[1]), Vector3.ZERO, 1.0, {line = 0.0, rx = -PI / 2})
		stools.append({lx = p[0], lz = p[1], x = p[0], z = p[1], n = null, m = m, fill = f, icon = c, by = -1})
	_carry()

func _carry() -> void:
	disc_.rotation.y = -spin
	for q in stools:
		var v := Vector2(q.lx, q.lz).rotated(spin)
		q.x = v.x
		q.z = v.y

func tick() -> void:
	if playing:
		var t := N.clock()
		var slow := 1.0
		if t > wind_at: slow = clampf(1 - (t - wind_at) / WIND, 0, 1)
		elif t < trick: slow = clampf((trick - t) / 1.0, .45, 1)
		turn_ = move_toward(turn_, rate * slow * tu("spin"), STEP * 2.4)
		spin += STEP * turn_
		# the song droops as the record slows, so you can hear the end coming
		G.music(true, lerpf(.5, 1.0, slow) if slow < 1 else 1.0)
		_carry()
		for s in S:
			if N.drives(s.p) and s.on and not s.still and s.g.visible and phase == "play" and s in going:
				var v := Vector2(s.x, s.z).rotated(STEP * turn_)
				s.x = v.x
				s.z = v.y
				if live and t < wind_at: _no_camping(s)
		if live: Dress.say(top, "Here it comes..." if t > wind_at else "Keep moving")
	for s in S:
		if N.drives(s.p) and s in going and not s.still:
			var v := Vector2(s.x, s.z)
			if v.length() > 6.8:
				v = v.normalized() * 6.8
				s.x = v.x
				s.z = v.y
	if not live: return
	if N.boss and playing:
		if N.clock() > wob_at and N.clock() < cut_at - WIND - 1.4:
			wob_at = 1e12
			N.tell("wobble")
		if N.clock() > cut_at - WIND and wind_at > 1e11 and cut_at < 1e11: N.tell("wind", [N.clock()])
		if N.clock() > cut_at:
			cut_at = 1e12
			N.tell("cut", [snappedf(spin, .001), N.clock() + WARN])
	if stools.is_empty(): return
	var u := clampf((N.clock() - pops_at) * 6, 0, 1)
	# the rings flash all song long, and fill up while the record winds down
	var near_ := clampf((N.clock() - wind_at) / (WIND + WARN), 0, 1)
	for q in stools:
		if q.n: q.n.position.y = lerpf(-1.4, 0, u)
		q.m.scale = Vector3.ONE * (1 + (.1 * sin(now * (7 + 9 * near_)) if u < 1 else 0.0))
		q.fill.scale = Vector3(maxf(.02, near_), maxf(.02, near_), 1)
		q.fill.visible = near_ > 0 and u < 1
		q.icon.visible = u < 1 and (near_ > 0 or fmod(now, .5) < .34)
	if u < 1: return
	if waiting == 0: Dress.say(top, "Grab a stool!")
	for i in stools.size():
		var q: Dictionary = stools[i]
		if q.by >= 0: continue
		for s in going:
			if N.drives(s.p) and not s.still and s.stun <= 0 and Vector2(s.x - q.x, s.z - q.z).length() < .95: ask("sit%d" % s.p.slot, "sit", [s.p.slot, i])
	waiting += STEP
	if N.boss and (stools.all(func(q): return q.by >= 0) or waiting > 12):
		var out: Array = going.filter(func(s): return not s.still)
		# with several standing, the slowest to the last stool is out
		if out: N.tell("out", [out.map(func(s): return s.p.slot)])

## Waiting on a ring while the band plays is against the rules.
func _no_camping(s: Dictionary) -> void:
	var near := false
	for q in stools:
		var d := Vector2(s.x - q.x, s.z - q.z)
		if d.length() > 1.15: continue
		near = true
		s.camp = s.get("camp", 0.0) + STEP
		if s.camp > CAMP:
			s.camp = 0.0
			d = d.normalized() if d.length() > .05 else Vector2.from_angle(randf() * TAU)
			s.merge({vx = d.x * 8, vz = d.y * 8, vy = 7.0, on = false, stun = .3}, true)
			s.g.pop(9)
			G.sfx("pick", .7)
			pop("No waiting!", s.x, s.z, Color("ff8d74"))
	if not near: s.camp = 0.0

func allow(n: String, a: Array) -> bool:
	if n == "sit": return live and stools.size() > a[1] and stools[a[1]].by < 0 and not S[a[0]].still
	return super(n, a)

func on_ev(n: String, a: Array) -> void:
	super(n, a)
	match n:
		"wobble":
			# a false alarm: it droops, then picks up again the other way
			trick = N.clock() + 1.0
			await wait(1.0)
			if playing and wind_at > 1e11: rate = -rate
		"wind":
			wind_at = a[0]
			G.sfx("tick", .8)
		"cut":
			playing = false
			G.music(false)
			G.sfx("go", .6)
			Dress.say(top, "Now!")
			spin = a[0]
			_carry()
			pops_at = a[1]
			for q in stools:
				var g := Kit.grp(W, q.x, -1.4, q.z)
				Kit.add(g, Kit.lathe([[0, 0], [.6, 0], [.5, .1], [.12, .16], [.12, .62], [0, .62]], 22), "cream", Vector3.ZERO, 1.0, {line = .0026})
				Kit.add(g, Kit.lathe([[0, .6], [.68, .6], [.74, .74], [.68, .94], [.3, 1.0], [0, 1.0]], 26), "cherry", Vector3.ZERO, 1.0, {line = .003})
				Kit.bake(g)
				q.n = g
		"sit":
			var s: Dictionary = S[a[0]]
			var q: Dictionary = stools[a[1]]
			q.by = a[0]
			s.still = true
			s.score += 1
			put(s, q.x, q.z + .02, .98)
			s.on = true
			s.dx = 0.0
			s.g.pop(7)
			G.sfx("join", 1 + .1 * a[1])
			pop("Seated!", q.x, q.z, Color("ffc53d"), 1)
		"out":
			if not live: return
			live = false
			var song: int = 1 + (gone[-1].out_ if gone else 0)
			for i in a[0]:
				var s: Dictionary = S[i]
				going.erase(s)
				gone.append(s)
				s.out_ = song
				s.card = "Out in round %d" % song
				s.g.mood = "sad"
				s.still = true
				var row := (gone.size() - 1) / 2
				put(s, -9.6 if gone.size() % 2 else 9.6, 2.0 + gone.size() if S.size() < 5 else 5.2 - row * 1.9)
			G.sfx("sad")
			Dress.say(top, "%s is left standing" % S[a[0][0]].p.name if a[0].size() == 1 else "%d left standing" % a[0].size())

func _move(s: Dictionary, i: Dictionary) -> void:
	if s.still: return
	super(s, i)

func think(s: Dictionary) -> Dictionary:
	if playing or stools.is_empty():
		if N.clock() > wind_at + s.get("dozy", .5):
			# hear it slowing and make for a ring
			var q: Dictionary = stools[s.p.slot % stools.size()] if s.get("dozy", .5) > .8 else _handy(s)
			var r := toward(s, q.x, q.z, .3)
			r.act = shove_near(s, .02 + .03 * skill())
			return r
		if wind_at > 1e11: s.dozy = randf_range(.2, 1.8) * (1.5 - skill() * .8)
		var a := atan2(s.z, s.x) + .5
		var o := toward(s, cos(a) * 4.8, sin(a) * 4.8)
		o.jump = randf() < .004
		o.act = shove_near(s, .01)
		s.lag = randf_range(.3, .75) * (1.3 - skill() * .8)
		return o
	if s.lag > 0: return {}
	var best := {}
	var far := 99.0
	for q in stools:
		var d := Vector2(q.x - s.x, q.z - s.z).length()
		# leave a stool alone when somebody else is nearly on it
		if going.any(func(o): return o != s and not o.still and Vector2(q.x - o.x, q.z - o.z).length() < d - 1): d += 3
		if q.by < 0 and d < far:
			far = d
			best = q
	if best.is_empty(): return {}
	var o := toward(s, best.x, best.z, .1)
	o.act = shove_near(s, .03)
	return o

func _handy(s: Dictionary) -> Dictionary:
	var l := stools.duplicate()
	l.sort_custom(func(a, b): return Vector2(a.x - s.x, a.z - s.z).length() < Vector2(b.x - s.x, b.z - s.z).length())
	return l[0]

## Out in the same song is level.
func tied(a: Dictionary, b: Dictionary) -> bool: return a in gone and b in gone and a.out_ == b.out_
