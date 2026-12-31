extends Parlor
## Champagne Tower. Two planks over one tower, with ladders between them. A full glass runs over into the two below it, and
## whoever's drop fills a glass takes the point. Pour on the floor and you lose one. Down low you pour quicker. Up high you
## can pour on somebody's head.
const ROWS := [[4, 5, 6], [6, 7, 8], [5, 6, 7, 8]]    ## how many glasses in each row, top row first. Wide enough for four to work side by side
const WIDE := 1.45        ## from one glass to the next
const HIGH := 1.12        ## from one row to the next
const FOOT := 1.68        ## where the bottom bowls sit
const LV := [6.75, 9.45]   ## the two planks
const LZ := [-.7, -1.95]
const STEPS := [-5.0, 0.0, 5.0]   ## where the ladders are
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
	close_up(20.4, 15.3, Vector3(0, 6.5, .5))
	run = 7.0
	_begin()

func _play() -> void:
	await deal()
	level()
	for s in S: s.merge({score = 0, card = "", gold_ = 0, pour = false, jam = 0.0, tx = 0.0, lvl = 0, climb = 0.0, to_l = 0, wet = -9.0, still = true, big = 1.15, dx = 0.0, dz = .6}, true)
	Rooms.ballroom(W)
	_plank()
	var rounds := 1 if practice else int(tu("rounds"))
	for k in rounds:
		stands(k + 1, rounds, "Tower")
		await _round_of(k)
	live = false
	low = false
	rank()

## One tower, from standing up to the last drop.
func _round_of(k: int) -> void:
	round_ = k
	if k: await sweep()
	await _tower(ROWS[mini(k + (1 if practice else 0), 2)])
	for i in 4:
		# two up and two down, and the other way about next time
		var up_: int = (i + k) % 2
		put(S[i], [-3.6, -1.6, 1.6, 3.6][i], LZ[up_], LV[up_])
		S[i].merge({on = true, pour = false, jam = 0.0, lvl = up_, climb = 0.0, to_l = up_, wet = -9.0}, true)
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

func _plank() -> void:
	var g := Kit.grp(W)
	for k in 2:
		Kit.add(g, Kit.extrude(Kit.rrect(13.2, 1.16, .12), .22), Kit.flat("ffb81c" if k == 0 else "ff6a13"), Vector3(0, LV[k] - .11, LZ[k]), 1.0, {line = .0034, rx = -PI / 2})
		if k == 0: for i in 6: Places.lay(g, Kit.rrect(1.7, .1, .04), "d98a2c", -5.3 + i * 2.1, LV[k] + .008, LZ[k] + (.24 if i % 2 else -.24))
	# a striped post at each end holds them up
	for d in [-1, 1]:
		Kit.add(g, Kit.extrude(Kit.rrect(.42, LV[1] + .5, .08), .3), Kit.flat("f03a22"), Vector3(d * 6.86, (LV[1] + .5) / 2, -1.32), 1.0, {line = .0032})
		for i in range(1, 9): Kit.paper(g, Kit.rrect(.4, .34, .02), "fff0d0", Vector3(d * 6.86, .8 + i * 1.05, -1.165))
		Kit.add(g, Kit.ball(), Kit.flat("ffd84a"), Vector3(d * 6.86, LV[1] + .78, -1.32), .3, {line = .003})
	# the ladders stand on the lower plank and lean on the upper one
	for x in STEPS:
		for q in [-.36, .36]: Kit.add(g, Kit.extrude(Kit.rrect(.13, LV[1] - LV[0] + .55, .05), .1), Kit.flat("0fa39a"), Vector3(x + q, (LV[0] + LV[1] + .55) / 2, -1.31), 1.0, {line = .003})
		for i in 5: Kit.add(g, Kit.extrude(Kit.rrect(.6, .12, .03), .08), Kit.flat("fff0d0"), Vector3(x, LV[0] + .42 + i * .56, -1.31), 1.0, {line = .0026})
	Kit.bake(g)

const BANDS := 12
## The outside of a bowl, from the stem up to the rim: a true curve, so no corners show on it.
static func bowl() -> Array: return range(13).map(func(i): return [.05 + .6 * sin(i / 12.0 * PI / 2), .6 - .565 * cos(i / 12.0 * PI / 2)])
static var _shells := []
## The drink in a bowl, filled to so many twelfths: the shape of the bowl itself, a hair bigger, so it always fits it.
static func shell(k: int) -> Mesh:
	if _shells.is_empty():
		var side := bowl()
		for b in BANDS + 1:
			var top_: float = lerpf(.07, .54, b / float(BANDS))
			var l := []
			for i in side.size():
				if side[i][1] < top_ - .001: l.append([side[i][0] + .014, side[i][1]])
				else:
					var u: float = inverse_lerp(side[i - 1][1], side[i][1], top_)
					l.append([lerpf(side[i - 1][0], side[i][0], u) + .014, top_])
					break
			_shells.append(Kit.lathe(l, 48))
	return _shells[k]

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
		# every row a little nearer than the one it stands on, so its feet are clearly in front
		var z := 1.0 + (rows - 1 - r) * .4
		var n := Kit.grp(W, x, y, z)
		# glass, shine and drink side by side in one group, so the line goes round them all as one thing
		var gd: bool = glasses.size() in gold
		var c := "ffd84a" if gd else "e4f6f2"
		var cup := Kit.add(n, Kit.lathe([[0, -.47], [.4, -.47], [.415, -.445], [.39, -.415], [.16, -.38], [.075, -.32], [.05, -.2], [.05, -.02]] + bowl() + [[.605, .605], [.59, .56], [.5, .3], [0, .2]], 48), Kit.flat(c), Vector3.ZERO, 1.0, {line = .0028})
		# touching glasses must never share a number, or no line is drawn between them. And where two are equally far away
		# the lower number has the line: the row above, whose feet lie over the bowls below
		var want := int((r + (i % 2) * .5) * 20.0 / rows) + 1
		var num := 0
		while int(fposmod(num * .618034, 1.0) * 20) != want: num += 1
		Kit.one(cup, num, cup.get_meta("tag").y)
		# looking down into it, and a shine down one side
		var in_ := Kit.add(n, Kit.lathe([[.597, .54], [0, .54]], 48), Kit.flat("d98f12" if gd else "8fcfcf"), Vector3.ZERO, 1.0, {line = 0.0})
		var sh := []
		for j in 9: sh.append([-.555 * sin(.98 + j * .056), .6 - .565 * cos(.98 + j * .056)])
		for j in range(8, -1, -1): sh.append([-.555 * sin(.98 + j * .056) + .1 * sin(j / 8.0 * PI) + .012, .6 - .565 * cos(.98 + j * .056)])
		Kit.paper(n, Kit.poly(sh), "ffffff", Vector3(.12, .02, .5))
		var d := Kit.add(n, shell(1), Kit.flat("ff9a1f"), Vector3.ZERO, 1.0, {line = 0.0})
		d.visible = false
		var over := Kit.grp(n)
		for k in [-1, 1]: Kit.paper(over, Kit.rrect(.1, HIGH - .06, .05), "ffc46a", Vector3(k * .69, .1, .4))
		over.visible = false
		var kids := [] if r == rows - 1 else [glasses.size() + wide_[r], glasses.size() + wide_[r] + 1]
		glasses.append({x = x, y = y, z = z, n = n, drink = d, lv = 0.0, show = 0.0, lvl_ = 1, by = -1, gold = gd, kids = kids, inside = in_, done = false, t = -9.0, over = over})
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

func pointed(s: Dictionary) -> Vector2:
	var v := mouse_() - at(spot(s) + Vector3(0, .9, 0))
	# well above or below you is the other plank
	return Vector2(clampf(v.x / 45, -1, 1), 0 if absf(v.y) < 85 or absf(v.x) > 70 else signf(v.y))

## Whoever is standing under this one's bottle, on the plank below. Nobody, if they are down there themselves.
func beneath(s: Dictionary) -> int:
	if s.lvl == 0: return -1
	for o in S: if o != s and o.lvl == 0 and o.climb <= 0 and absf(o.x - s.x) < .66: return o.p.slot
	return -1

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
		var up_ := 0.0
		var go_ := false
		if going and live:
			if s.p.human and not G.auto:
				want = lean(s, "left", "right")
				up_ = -lean(s, "fwd", "back")
				go_ = holding_(s) and not G._pause
			else:
				var b := _bot(s)
				want = b[0]
				go_ = b[1]
				up_ = b[2]
		s.pour = go_ and s.jam <= 0
		s.vx += (want * run * tu("run") * (.55 if s.pour else 1.0) - s.vx) * minf(1, STEP * 9)
		s.x += s.vx * STEP
		if absf(s.x) > END + 1:
			s.x = signf(s.x) * (END + 1)
			s.vx = 0.0
		# up or down the nearest ladder
		if s.climb > 0:
			s.climb = maxf(0, s.climb - STEP / .3)
			var u := 1.0 - s.climb as float
			var a: int = 1 - s.lvl
			s.y = lerpf(LV[a], LV[s.lvl], smoothstep(0, 1, u))
			s.z = lerpf(LZ[a], LZ[s.lvl], smoothstep(0, 1, u))
			s.vx = 0.0
			s.pour = false
			continue
		s.y = LV[s.lvl]
		s.z = LZ[s.lvl]
		if absf(up_) > .5 and int(up_ > 0) != s.lvl:
			var l := STEPS.filter(func(x): return absf(x - s.x) < .75)
			if l:
				s.x = l[0]
				s.lvl = int(up_ > 0)
				s.climb = 1.0
				s.g.pop(7)
				G.sfx("jump", 1.2)
				continue
		for o in S:
			if o == s: continue
			var d: float = s.x - o.x
			if absf(d) < 1.15 and s.lvl == o.lvl and o.climb <= 0:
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
		for i in 4: if S[i].pour:
			var o := beneath(S[i])
			if o < 0: _add(under(S[i].x), tu("flow") * (.88 if S[i].lvl == 0 else .7) * STEP, i)
			elif now > S[o].wet + 1.6: ask("soak%d" % o, "soak", [round_, o, i])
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
		# somebody in the way? The other plank, if it is clearer
		var busy := func(k: int) -> int: return S.filter(func(o): return o != s and o.lvl == k and (absf(o.x - s.tx) < 1.1 or k == s.lvl and (o.x - s.x) * (o.x - s.tx) < 0)).size()
		s.to_l = s.lvl
		if s.tx < 8 and busy.call(s.lvl) > busy.call(1 - s.lvl) or randf() < .05: s.to_l = 1 - s.lvl
	if s.tx > 8: return [0.0, false, 0.0]
	if s.to_l != s.lvl:
		var l := STEPS.duplicate()
		l.sort_custom(func(a, b): return absf(a - s.x) + absf(a - s.tx) * .5 < absf(b - s.x) + absf(b - s.tx) * .5)
		var e: float = l[0] - s.x
		return [clampf(e * 3, -1, 1), false, (1.0 if s.to_l else -1.0) if absf(e) < .5 else 0.0]
	var d: float = s.tx - s.x
	return [clampf(d * 3, -1, 1), absf(d) < .3, 0.0]

## They only ever walk along the plank, and tick() does that.
func _move(s: Dictionary, _i: Dictionary) -> void: s.punch = maxf(0, s.punch - STEP)

func pack(s: Dictionary) -> Array: return [snappedf(s.x, .001), snappedf(s.vx, .01), int(s.pour), snappedf(s.y, .01), s.lvl, snappedf(s.z, .01), snappedf(s.climb, .1)] if s.has("pour") else []
func _ghost(s: Dictionary, dt: float) -> void:
	var r := N.read(s.p.slot, dt)
	if r.is_empty() or r[0].size() < 3 or r[1].size() < 3: return
	s.x = lerpf(r[0][0], r[1][0], r[2]) + r[1][1] * r[3]
	s.qx = s.x
	s.vx = r[1][1]
	s.pour = bool(r[1][2])
	if r[0].size() > 6 and r[1].size() > 6:
		s.y = lerpf(r[0][3], r[1][3], r[2])
		s.z = lerpf(r[0][5], r[1][5], r[2])
		s.qy = s.y
		s.qz = s.z
		s.lvl = int(r[1][4])
		s.climb = r[1][6]

func world() -> Array: return [round_, glasses.map(func(g): return int(g.lv * 100)), glasses.map(func(g): return int(now - g.t < .2))]
func on_world(_t: float, a: Array) -> void:
	if a[0] != round_ or a[1].size() != glasses.size(): return
	for i in glasses.size():
		if glasses[i].lv < 1: glasses[i].lv = minf(.99, a[1][i] / 100.0)
		if a[2][i]: glasses[i].t = now

func allow(n: String, a: Array) -> bool:
	if n == "end" or n == "soak": return going and a[0] == round_
	return super(n, a)

func on_ev(n: String, a: Array) -> void:
	super(n, a)
	if n in ["full", "spilt", "end", "soak"] and a[0] != round_: return
	match n:
		"end": going = false
		"soak":
			var s: Dictionary = S[a[1]]
			s.wet = now
			s.jam = .9
			s.g.pop(-11)
			pop("Soaked!", s.x, LZ[0], Color("ffd84a"), LV[0] + .3)
			G.sfx("splash", 1.3)
			G.buzz(s.p)
			S[a[2]].g.pop(6)
			Fx.burst(W, Vector3(s.x, LV[0] + 2.2, LZ[0] + .5), ["ffc46a", "fff0b8"], 14, 4.5, .13, LV[0])
		"full":
			var g: Dictionary = glasses[a[1]]
			var s: Dictionary = S[a[2]]
			g.lv = 1.0
			g.by = a[2]
			s.score += 3 if g.gold else 1
			if g.gold: s.gold_ += 1
			G.sfx("ding" if g.gold else "pong", 1 + a[1] * .03)
			# the drink turns their colour, all the way round, with a pale top. A golden glass keeps its gold rim and stem
			g.drink.visible = false
			g.inside.visible = false
			g.done = true
			Kit.add(g.n, shell(BANDS), Kit.flat(G.colour(s.p).to_html(false)), Vector3.ZERO, 1.0, {line = 0.0})
			Kit.add(g.n, Kit.lathe([[.597, .55], [0, .55]], 48), Kit.flat(G.colour(s.p).lightened(.45).to_html(false)), Vector3.ZERO, 1.0, {line = 0.0})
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
			pop("-1", s.x, LZ[s.lvl], Color("ff8d74"), LV[s.lvl] - .4)
			G.sfx("splash", 1.2)
			G.buzz(s.p)
			Fx.burst(W, Vector3(clampf(s.x, -7, 7), 1.4, 1.8), ["ffc46a", "fff0b8"], 12, 4.5, .13, .1)

func _process(dt: float) -> void:
	super(dt)
	if streams.size() < 4 or glasses.is_empty(): return
	for i in 4:
		var s: Dictionary = S[i]
		if not s.has("pour"): continue
		s.shadow.position.y = LV[s.lvl] + .02
		s.shadow.visible = s.climb <= 0
		s.g.pouring = s.pour
		var tilt: float = lerpf(s.get("tilt", 0.0), 1.0 if s.pour else 0.0, 1 - exp(-dt * 16))
		s.tilt = tilt
		# held out in front, neck down when it pours
		var jz: float = s.z + 1.42
		jug[i].position = Vector3(s.x + .55 - tilt * .55, s.y + .75 - tilt * .5 + s.g.hop, jz)
		jug[i].rotation.z = -tilt * PI + (sin(now * 40) * .12 if s.jam > 0 else 0.0)
		streams[i].visible = s.pour and tilt > .7
		if not streams[i].visible: continue
		var o := beneath(s)
		var u := under(s.x)
		var z_: float = glasses[u].z + .72 if u >= 0 else 1.9
		var to := 1.2
		if o >= 0:
			z_ = LZ[0] + .6
			to = LV[0] + 2.0
		elif u >= 0:
			# into the open top, as it looks on your screen
			var in_ := cam.global_position
			to = in_.y + (glasses[u].y + .53 - in_.y) * (in_.z - z_) / (in_.z - glasses[u].z)
		# it is drawn in front of the glasses, and starts where the neck is on your screen
		var from := Vector3(s.x, s.y + .75 - tilt * .5 - .72, jz)
		var c := cam.global_position
		from = c + (from - c) * (c.z - z_) / (c.z - from.z)
		streams[i].position = from
		streams[i].scale = Vector3(1 + sin(now * 30 + i) * .12, maxf(.05, from.y - to), 1)
	for g in glasses:
		g.show = lerpf(g.show, g.lv, 1 - exp(-dt * 14))
		if not g.done:
			g.drink.visible = g.show > .03
			var k := clampi(ceili(g.show * BANDS), 1, BANDS)
			if k != g.lvl_:
				g.lvl_ = k
				g.drink.mesh = shell(k)
				Kit.tag(g.drink)   # a new shape needs its number again, or the lines round it go wrong
		g.over.visible = now - g.t < .12 and going

func extra() -> void:
	super()
	if phase != "play" or not going: return
	for s in S: if s.get("jam", 0.0) > 0 and s in locals(): tag(s, "Jammed", Color("ff8d74"), 2.2)
