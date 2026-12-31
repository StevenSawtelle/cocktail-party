extends Parlor
## Champagne Tower. Everybody walks along a plank over the same tower and pours. A full glass runs over into the two
## below it. Whoever's drop fills a glass takes the point, and whoever pours on the floor loses one.
const ROWS := [[4, 5, 6], [6, 7, 8], [5, 6, 7, 8]]    ## how many glasses in each row, top row first. Wide enough for four to work side by side
const WIDE := 1.45        ## from one glass to the next
const HIGH := 1.12        ## from one row to the next
const FOOT := 1.68        ## where the bottom bowls sit
const PLANK := 7.5
const END := 4.6
var n_ := 0               ## rows in this tower
var glasses := []         ## {x, y, n, drink, lv, by, gold, kids, over, drops}
var spill := [0.0, 0.0, 0.0, 0.0]
var streams := []
var jug := []
var puddle := []
var clock := 0.0
var going := false
var round_ := 0

func _ready() -> void:
	close_up(18.5, 12.9, Vector3(0, 5.55, .5))
	run = 7.0
	_begin()

func _play() -> void:
	await deal()
	level()
	for s in S: s.merge({score = 0, card = "", gold_ = 0, pour = false, jam = 0.0, tx = 0.0, still = true, big = 1.15, dx = 0.0, dz = .6}, true)
	Rooms.ballroom(W)
	_plank()
	var rounds := 1 if practice else int(tu("rounds"))
	for k in rounds:
		round_ = k
		stands(k + 1, rounds, "Tower")
		if k: await sweep()
		await _tower(ROWS[mini(k + (1 if practice else 0), 2)])
		for i in 4:
			put(S[i], [-4.5, -1.5, 1.5, 4.5][i], -.7 + i * .3 - .45, PLANK)
			S[i].merge({on = true, pour = false, jam = 0.0, leap = {}}, true)
			S[i].g.mood = "idle"
		if k:
			unsweep()
			phase = "play"
		else: await countdown("Fill the glasses. Not the floor")
		await N.meet("pour")
		clock = 0.0
		live = true
		going = true
		Dress.say(top, "Pour!")
		while going: await get_tree().process_frame
		for s in S: s.pour = false
		Dress.say(top, "All full!" if glasses.all(func(g): return g.lv >= 1) else "Last drop!")
		G.sfx("glass")
		G.sfx("cheer")
		if practice:
			for g in glasses: g.lv = 0.0
		await wait(1.6)
	live = false
	low = false
	rank()

func _plank() -> void:
	var g := Kit.grp(W)
	Kit.add(g, Kit.extrude(Kit.rrect(13.2, 1.5, .12), .22), Kit.flat("ffb81c"), Vector3(0, PLANK - .11, -.7), 1.0, {line = .0034, rx = -PI / 2})
	for i in 6: Places.lay(g, Kit.rrect(1.7, .12, .04), "d98a2c", -5.3 + i * 2.1, PLANK + .008, -.7 + (.3 if i % 2 else -.3))
	# a ladder at each end holds it up
	for d in [-1, 1]:
		var x: float = d * 7.15
		for q in [-.38, .38]: Kit.add(g, Kit.extrude(Kit.rrect(.16, PLANK + .5, .05), .16), Kit.flat("f03a22"), Vector3(x + q, (PLANK + .5) / 2, -.7), 1.0, {line = .003})
		for i in 11: Kit.add(g, Kit.extrude(Kit.rrect(.6, .1, .03), .1), Kit.flat("fff0d0"), Vector3(x, .5 + i * .7, -.7), 1.0, {line = .0026})
	Kit.bake(g)

## Three golden ones: the left, the middle and the right, and never two in the same row if it can be helped.
func _golds(l: Array) -> Array:
	var r := []
	for k in 3:
		var row := (k + randi()) % l.size()
		var at_: int = clampi(int((k + randf()) / 3.0 * l[row]), 0, l[row] - 1)
		r.append(l.slice(0, row).reduce(func(a, b): return a + b, 0) + at_)
	return r

## A coupe. Its foot stands on the rims of the two below.
func _tower(wide_: Array) -> void:
	var rows := wide_.size()
	n_ = rows
	for g in glasses: g.n.queue_free()
	for q in streams + jug: if is_instance_valid(q): q.queue_free()
	glasses = []
	streams = []
	jug = []
	spill = [0.0, 0.0, 0.0, 0.0]
	var gold: Array = await N.agree("gold", _golds(wide_))
	for r in rows: for i in wide_[r]:
		var x: float = (i - (wide_[r] - 1) / 2.0) * WIDE
		var y := FOOT + (rows - 1 - r) * HIGH
		var n := Kit.grp(W, x, y, 1.0)
		var b := Kit.grp(n)
		var gd: bool = glasses.size() in gold
		var c := "ffd84a" if gd else "e4f6f2"
		Kit.add(b, Kit.lathe([[0, -.47], [.42, -.47], [.4, -.41], [.07, -.36], [.06, .04], [.3, .08], [.56, .26], [.65, .6], [.58, .6], [.5, .32], [0, .2]], 32), Kit.flat(c), Vector3.ZERO, 1.0, {line = .0028})
		Kit.paper(b, Kit.poly([[-.24, .12], [.24, .12], [.49, .27], [.57, .52], [-.57, .52], [-.49, .27]]), "ee9a1c" if gd else "a9dcd8", Vector3(0, 0, .67))
		Kit.bake(b)
		var d := Kit.grp(n, 0, .12, .69)
		Kit.paper(d, Kit.poly([[-.24, 0], [.24, 0], [.49, .15], [.57, .4], [-.57, .4], [-.49, .15]]), "ffb347")
		Kit.paper(d, Kit.poly([[-.545, .32], [.545, .32], [.57, .4], [-.57, .4]]), "fff0b8", Vector3(0, 0, .01))
		d.visible = false
		var over := Kit.grp(n)
		for k in [-1, 1]: Kit.paper(over, Kit.rrect(.1, HIGH - .06, .05), "ffc46a", Vector3(k * .69, .1, .4))
		over.visible = false
		var kids := [] if r == rows - 1 else [glasses.size() + wide_[r], glasses.size() + wide_[r] + 1]
		glasses.append({x = x, y = y, n = n, drink = d, lv = 0.0, show = 0.0, by = -1, gold = gd, kids = kids, t = -9.0, over = over})
	for i in 4:
		var st := Kit.grp(W)
		Kit.paper(st, Sets.slab(-.085, -1, .085, 0), "ffc46a")
		st.visible = false
		streams.append(st)
		var q := Kit.grp(W)
		Props.bottle(q, Vector3(0, -1.0, 0), 6, .5)
		Kit.paper(q, Kit.rrect(.62, .16, .05), G.colour(S[i].p).to_html(false), Vector3(0, -.86, .32))
		Kit.bake(q)
		jug.append(q)

func pointed(s: Dictionary) -> Vector2: return Vector2(clampf((mouse_().x - at(spot(s)).x) / 45, -1, 1), 0)

## The first glass under this spot. -1 is the floor.
func under(x: float) -> int:
	for i in glasses.size(): if absf(x - glasses[i].x) < .7: return i
	return -1

## Where a drop that lands in this glass ends up. -1 is the floor.
func ends(i: int) -> int:
	if i < 0 or glasses[i].lv < 1: return i
	for k in glasses[i].kids:
		var e := ends(k)
		if e >= 0: return e
	return -1

func _add(i: int, much: float, who: int) -> void:
	if i < 0:
		spill[who] += much
		return
	var g: Dictionary = glasses[i]
	if g.lv < 1:
		g.lv += much
		if g.lv >= 1:
			g.lv = 1.0
			N.tell("full", [round_, i, who])
		return
	g.t = now
	if g.kids.is_empty(): spill[who] += much
	else: for k in g.kids: _add(k, much / 2, who)

func tick() -> void:
	super()
	if going: clock += STEP
	for s in S:
		if not N.drives(s.p) or s.is_empty() or not s.has("pour"): continue
		s.jam = maxf(0, s.jam - STEP)
		var want := 0.0
		var go_ := false
		if going and live:
			if s.p.human and not G.auto:
				want = lean(s, "left", "right")
				go_ = holding_(s) and not G._pause
			else:
				var b := _bot(s)
				want = b[0]
				go_ = b[1]
		s.pour = go_ and s.jam <= 0
		s.vx += (want * run * tu("run") * (.55 if s.pour else 1.0) - s.vx) * minf(1, STEP * 9)
		s.x += s.vx * STEP
		if absf(s.x) > END + 1:
			s.x = signf(s.x) * (END + 1)
			s.vx = 0.0
		# lean on somebody for a moment and you leapfrog over them, so nobody is ever stuck on the outside
		if s.get("leap", {}):
			var j: Dictionary = s.leap
			j.t += STEP / .42
			s.x = lerpf(j.a, j.b, smoothstep(0, 1, minf(1, j.t)))
			s.y = PLANK + sin(minf(1, j.t) * PI) * 1.9
			s.vx = 0.0
			s.pour = false
			if j.t >= 1:
				s.y = PLANK
				s.leap = {}
				G.sfx("land", 1.3)
			continue
		var by_ := {}
		for o in S: if o != s and absf(want) > .4 and signf(o.x - s.x) == signf(want) and absf(o.x - s.x) < 1.3: by_ = o
		s.shove_ = s.get("shove_", 0.0) + STEP if by_ else 0.0
		if by_ and s.shove_ > .16:
			var to_: float = by_.x + signf(want) * 1.2
			# over as many as are standing shoulder to shoulder
			for k in 3: for o in S: if o != s and absf(o.x - to_) < 1.0: to_ = o.x + signf(want) * 1.2
			s.shove_ = 0.0
			if absf(to_) <= END + 1:
				s.leap = {a = s.x, b = to_, t = 0.0}
				s.g.pop(9)
				G.sfx("whoosh", 1.4)
				continue
		for o in S:
			if o == s: continue
			var d: float = s.x - o.x
			if absf(d) < 1.15 and s.get("leap", {}).is_empty() and o.y < PLANK + .5:
				# they knock each other along the plank, harder the faster they came
				var hit: float = absf(s.vx - o.vx)
				var side := signf(d) if d else (1.0 if s.p.slot > o.p.slot else -1.0)
				s.x += side * (1.15 - absf(d)) * .5
				if hit > 2.5 and s.get("bump", 0.0) < now:
					s.bump = now + .3
					s.vx = side * (3.0 + hit * .45) * tu("knock")
					G.sfx("hit", 1.5)
					s.g.pop(-5)
				elif s.vx * side < 0: s.vx = 0.0
	if going and N.boss:
		for i in 4: if S[i].pour: _add(under(S[i].x), tu("flow") * .74 * STEP, i)
		for i in 4: if spill[i] > .16:
			spill[i] = 0.0
			N.tell("spilt", [round_, i])
		if glasses.all(func(g): return g.lv >= 1) or clock > tu("time") and not practice: ask("end%d" % round_, "end", [round_])
	if going: drain(tu("time") - clock, tu("time"))

func _bot(s: Dictionary) -> Array:
	s.lag -= STEP
	if s.lag <= 0:
		s.lag = randf_range(.22, .5) * skill01(1.5, .75)
		var best := -99.0
		s.tx = 9.0
		for i in glasses.size():
			var g: Dictionary = glasses[i]
			for off in [-.45, 0.0, .45]:
				var x: float = g.x + off
				if under(x) != i: continue
				var e := ends(i)
				if e < 0: continue
				var v: float = glasses[e].lv * 1.6 + (1.2 if glasses[e].gold else 0.0) - absf(x - s.x) * .16 + randf() * skill01(1.0, .4) - (.4 if e != i else 0.0)
				for o in S: if o != s and absf(o.x - x) < 1.1: v -= .7
				if v > best:
					best = v
					s.tx = x
	if s.tx > 8: return [0.0, false]
	var d: float = s.tx - s.x
	return [clampf(d * 3, -1, 1), absf(d) < .3]

## They only ever walk along the plank, and tick() does that.
func _move(s: Dictionary, _i: Dictionary) -> void: s.punch = maxf(0, s.punch - STEP)

func pack(s: Dictionary) -> Array: return [snappedf(s.x, .001), snappedf(s.vx, .01), int(s.pour), snappedf(s.y, .01)] if s.has("pour") else []
func _ghost(s: Dictionary, dt: float) -> void:
	var r := N.read(s.p.slot, dt)
	if r.is_empty() or r[0].size() < 3 or r[1].size() < 3: return
	s.x = lerpf(r[0][0], r[1][0], r[2]) + r[1][1] * r[3]
	s.qx = s.x
	s.vx = r[1][1]
	s.pour = bool(r[1][2])
	if r[0].size() > 3 and r[1].size() > 3: s.y = lerpf(r[0][3], r[1][3], r[2])

func world() -> Array: return [round_, glasses.map(func(g): return int(g.lv * 100)), glasses.map(func(g): return int(now - g.t < .2))]
func on_world(_t: float, a: Array) -> void:
	if a[0] != round_ or a[1].size() != glasses.size(): return
	for i in glasses.size():
		if glasses[i].lv < 1: glasses[i].lv = minf(.99, a[1][i] / 100.0)
		if a[2][i]: glasses[i].t = now

func allow(n: String, a: Array) -> bool:
	if n == "end": return going and a[0] == round_
	return super(n, a)

func on_ev(n: String, a: Array) -> void:
	super(n, a)
	if n in ["full", "spilt", "end"] and a[0] != round_: return
	match n:
		"end": going = false
		"full":
			var g: Dictionary = glasses[a[1]]
			var s: Dictionary = S[a[2]]
			g.lv = 1.0
			g.by = a[2]
			s.score += 3 if g.gold else 1
			if g.gold: s.gold_ += 1
			G.sfx("ding" if g.gold else "pong", 1 + a[1] * .03)
			# a coaster of their colour on the glass, so everybody can see whose it is
			Kit.paper(g.n, Kit.ell(.25, .25, 24), Kit.INK, Vector3(0, .31, .72))
			Kit.paper(g.n, Kit.ell(.19, .19, 24), G.colour(s.p).to_html(false), Vector3(0, .31, .73))
			if g.gold: Kit.paper(g.n, Kit.star(5, .15, .07), "fff0d0", Vector3(0, .31, .74), {rz = PI / 2})
			pop("+3" if g.gold else "+1", g.x, 1.6, G.loud(s.p), g.y - 1.2)
			s.g.pop(6)
			var tw := create_tween()
			g.n.scale = Vector3.ONE * 1.12
			tw.tween_property(g.n, "scale", Vector3.ONE, .2)
		"spilt":
			var s: Dictionary = S[a[1]]
			s.score = maxi(0, s.score - 1)
			s.jam = tu("jam")
			s.g.pop(-10)
			pop("-1", s.x, -.7, Color("ff8d74"), PLANK - .4)
			G.sfx("splash", 1.2)
			G.buzz(s.p)
			Fx.burst(W, Vector3(clampf(s.x, -7, 7), 1.4, 1.8), ["ffc46a", "fff0b8"], 12, 4.5, .13, .1)

func _process(dt: float) -> void:
	super(dt)
	if streams.size() < 4 or glasses.is_empty(): return
	for i in 4:
		var s: Dictionary = S[i]
		if not s.has("pour"): continue
		s.shadow.position.y = PLANK + .02
		s.g.pouring = s.pour
		var tilt: float = lerpf(s.get("tilt", 0.0), 1.0 if s.pour else 0.0, 1 - exp(-dt * 16))
		s.tilt = tilt
		# held out in front, neck down when it pours
		jug[i].position = Vector3(s.x + .55 - tilt * .55, s.y + .75 - tilt * .5 + s.g.hop, .72)
		jug[i].rotation.z = -tilt * PI + (sin(now * 40) * .12 if s.jam > 0 else 0.0)
		streams[i].visible = s.pour and tilt > .7
		var u := under(s.x)
		var to: float = glasses[u].y + (.5 if glasses[u].lv >= 1 else .15) if u >= 0 else 1.2
		var y: float = PLANK + .75 - tilt * .5 - .72
		streams[i].position = Vector3(s.x, y, 1.72 if u >= 0 else 1.9)
		streams[i].scale = Vector3(1 + sin(now * 30 + i) * .12, y - to, 1)
	for g in glasses:
		g.show = lerpf(g.show, g.lv, 1 - exp(-dt * 14))
		g.drink.visible = g.show > .02
		g.drink.scale = Vector3(lerpf(.5, 1.0, sqrt(g.show)), maxf(.03, g.show), 1)
		g.over.visible = now - g.t < .12 and going

func extra() -> void:
	super()
	if phase != "play" or not going: return
	for s in S: if s.get("jam", 0.0) > 0 and s in locals(): tag(s, "Jammed", Color("ff8d74"), 2.2)
