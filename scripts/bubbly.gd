extends Mini
## Bubbling Over. A champagne tower each, and a tap over it. Hold to pour: a full glass runs over into the ones below, so
## what you see at the bottom is always a moment behind. Fill every glass and the tower pays. Pour too much and it is lost.
const KID := .82          ## how big a glass is
const WIDE := 1.19        ## from one glass to the next
const HIGH := .92         ## from one row to the next
const STAND := 1.16       ## how tall the table under a tower is
const TAP := 4.75         ## where the drink leaves the tap
const DROP := .24         ## seconds for it to fall a row
const SLACK := .42        ## this much over the top, in glasses, is still only a wobble
const BANDS := 12
var clock := 0.0
var sum_ := 0.0           ## what is left over of the last step
var deck := []            ## the towers, the same ones in the same order for everybody: [rows, gold, already in them]
var pops := []

static func sx(i: int) -> float: return (i - 1.5) * 5.3

func _ready() -> void:
	stage(true, "pool")
	set_meta("pausable", true)
	top = Dress.canopy(self, 8.75)
	for i in 4: S.append(_station(i))
	ui.draw.connect(_paint)
	_begin()

func _station(i: int) -> Dictionary:
	var p: Dictionary = G.players[i]
	var c := G.colour(p).to_html(false)
	var x := sx(i) + .62
	var tap := Kit.grp(self, x, TAP + 1.36, .9)
	Kit.add(tap, Kit.cyl(.1, .1, 3.2, 12), "brass", Vector3(0, 1.7, 0))
	Kit.add(tap, Kit.ball(), c, Vector3(0, .05, 0), Vector3(.72, .6, .72))
	Kit.add(tap, Kit.ring(.74, .1), "cream", Vector3(0, .05, 0))
	Kit.add(tap, Kit.lathe([[0, -1.36], [.2, -1.36], [.16, -1.2], [.2, -.95], [.42, -.45], [.5, -.3], [0, -.3]]), "cream")
	Kit.add(tap, Kit.ring(.4, .07), "orange", Vector3(0, -.62, 0))
	Kit.bake(tap)
	# a little round table in your colour
	var g := Kit.grp(self, x, 0, .9)
	Kit.add(g, Kit.lathe([[1, 0], [0, 0]], 40), Kit.flat(Kit.INK, .3), Vector3(.3, .012, -.1), Vector3(1.7, 1, .62), {line = 0.0})
	Kit.add(g, Kit.lathe([[0, 0], [.95, 0], [.95, .1], [.3, .2], [.2, .4], [.2, STAND - .3], [.5, STAND - .2], [0, STAND - .2]], 40), "cream", Vector3.ZERO, 1.0, {line = .0034})
	Kit.add(g, Kit.lathe([[0, STAND - .2], [1.9, STAND - .2], [1.95, STAND - .1], [1.9, STAND], [0, STAND]], 56), Kit.flat(c), Vector3.ZERO, Vector3(1, 1, .6), {line = .0034})
	Kit.add(g, Kit.lathe([[1.78, STAND + .006], [0, STAND + .006]], 56), Kit.flat("fff0d0"), Vector3.ZERO, Vector3(1, 1, .6), {line = 0.0})
	Kit.bake(g)
	var pud := Kit.add(self, Kit.lathe([[1.7, STAND + .012], [0, STAND + .012]], 48), Kit.flat("ffb52e"), Vector3(x, 0, .9), Vector3(.02, 1, .02), {line = 0.0})
	pud.visible = false
	var flow := Kit.add(self, Kit.cyl(.1, .085, 1, 16), Kit.flat("ffb52e"), Vector3(x, 3, 1.0), 1.0, {line = .0012})
	flow.visible = false
	return {p = p, x = x, g = Garnish.make(self, p.ch, Vector3(sx(i) - 2.0, 0, 1.5), .8), tap = tap, flow = flow, pud = pud, root = null,
		score = 0, card = "", on = false, tower = -1, gl = [], air = [], over = 0.0, held = 0.0, ready_ = 0.0, done = 0, lost = 0, aim_ = 0.0, wait_ = 0.0, fresh = true, wet = 0.0, dead = false}

func _play() -> void:
	await deal()
	clock = 0.0
	sum_ = 0.0
	deck = await N.agree("deck", _deck())
	for s in S:
		s.merge({score = 0, card = "", on = false, done = 0, lost = 0, over = 0.0, air = [], wet = 0.0, dead = false, fresh = true}, true)
		s.g.mood = "idle"
		s.pud.visible = false
		_tower(s, 0)
	await countdown("Fill every glass. Not one drop over")

func _deck() -> Array:
	var l := []
	for i in 40:
		# a small one and a big one to learn on, then any, and every fourth one is gold
		var rows: Array = [1, 2] if i == 0 else [1, 2, 3] if i == 1 else [[1, 2], [1, 2, 3], [1, 2, 3], [1, 1], [1, 1, 2]].pick_random()
		var n: int = rows.reduce(func(a, b): return a + b, 0)
		var in_ := []
		for k in n: in_.append(snappedf(randf_range(.3, .85), .01) if i > 2 and randf() < .3 else 0.0)
		l.append([rows, i % 4 == 3, in_])
	return l

## Put up this player's next tower.
func _tower(s: Dictionary, k: int) -> void:
	if is_instance_valid(s.root):
		var old: Node3D = s.root
		var tw_ := old.create_tween()
		tw_.tween_property(old, "scale", Vector3(1, .02, 1), .14).set_ease(Tween.EASE_IN)
		tw_.tween_callback(old.queue_free)
	var d: Array = deck[k % deck.size()]
	var rows: Array = d[0]
	var root := Kit.grp(self, s.x, STAND, .9)
	s.merge({root = root, tower = k, gl = [], air = [], over = 0.0, held = 0.0, on = false, dead = false, ready_ = clock + .34, aim_ = randfn(0, [.42, .26, .14][G.opt.bots]), wait_ = clock + .34 + randf_range(.05, [.5, .3, .15][G.opt.bots])}, true)
	var n := rows.size()
	for r in n: for i in rows[r]:
		var x: float = (i - (rows[r] - 1) / 2.0) * WIDE
		var up := n - 1 - r
		# every row a little nearer than the one it stands on, so its feet are clearly in front
		var g := Kit.grp(root, x, .4 + up * HIGH, up * .3)
		g.scale = Vector3.ONE * KID
		var c := "ffd84a" if d[1] else "e4f6f2"
		var cup := Kit.add(g, Kit.lathe([[0, -.47], [.4, -.47], [.415, -.445], [.39, -.415], [.16, -.38], [.075, -.32], [.05, -.2], [.05, -.02]] + Coupe.bowl() + [[.605, .605], [.59, .56], [.5, .3], [0, .2]], 48), Kit.flat(c), Vector3.ZERO, 1.0, {line = .0034})
		# touching glasses must never share a number, or no line is drawn between them
		var want := int((r + (i % 2) * .5) * 20.0 / n) + 1
		var num := 0
		while int(fposmod(num * .618034, 1.0) * 20) != want: num += 1
		Kit.one(cup, num, cup.get_meta("tag").y)
		Kit.add(g, Kit.lathe([[.597, .54], [0, .54]], 48), Kit.flat("d98f12" if d[1] else "8fcfcf"), Vector3.ZERO, 1.0, {line = 0.0})
		var sh := []
		for j in 9: sh.append([-.555 * sin(.98 + j * .056), .6 - .565 * cos(.98 + j * .056)])
		for j in range(8, -1, -1): sh.append([-.555 * sin(.98 + j * .056) + .1 * sin(j / 8.0 * PI) + .012, .6 - .565 * cos(.98 + j * .056)])
		Kit.paper(g, Kit.poly(sh), "ffffff", Vector3(.12, .02, .5))
		var drink := Kit.add(g, Coupe.shell(1), Kit.flat("ffa02a"), Vector3.ZERO, 1.0, {line = 0.0})
		drink.visible = false
		# the top of the drink, seen when it is right up to the brim
		var brim := Kit.add(g, Kit.lathe([[.6, .556], [0, .556]], 48), Kit.flat("ffd27a"), Vector3.ZERO, 1.0, {line = 0.0})
		brim.visible = false
		var kids := []
		if r < n - 1:
			var at_: int = s.gl.size() - i + rows[r]
			kids = [at_ + i, at_ + i + 1] if rows[r + 1] > rows[r] else [at_ + i]
		var runs := Kit.grp(root, 0, 0, 0)
		for q in kids if kids else [-1]:
			# down the outside, from this rim into the next glass, or onto the table
			var kx: float = x
			if kids: kx = (kids.find(q) + i - (rows[r + 1] - 1) / 2.0) * WIDE if kids.size() > 1 else x
			var dx := kx - x
			for e in [-1, 1]:
				if kids.size() > 1 and signf(dx) != e: continue
				Kit.paper(runs, Kit.rrect(.1, HIGH * .8, .05), "ffc46a", Vector3(x + e * .56, .4 + up * HIGH + .12, up * .3 + .42))
		runs.visible = false
		s.gl.append({n = g, lv = float(d[2][s.gl.size()]), show = 0.0, lvl_ = 1, drink = drink, brim = brim, kids = kids, runs = runs, t = -9.0, row = r})
	root.scale = Vector3(1, .05, 1)
	var tw := root.create_tween()
	tw.tween_property(root, "scale", Vector3.ONE, .26).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _gold(s: Dictionary) -> bool: return deck[s.tower % deck.size()][1]

# ---------- pouring ----------
## So much lands in this glass now. Full? Then it goes on down, and gets there a moment later.
func _into(s: Dictionary, i: int, much: float) -> void:
	if i < 0:
		s.over += much
		return
	var g: Dictionary = s.gl[i]
	var room := maxf(0, 1 - g.lv)
	g.lv = minf(1, g.lv + much)
	var rest := much - room
	if rest <= 0: return
	g.t = clock
	var to: Array = g.kids.filter(func(k): return _room(s, k))
	if to.is_empty(): to = g.kids if g.kids else [-1]
	for k in to: s.air.append([clock + DROP, k, rest / to.size()])

## Is there room in this glass, or anywhere under it?
func _room(s: Dictionary, i: int) -> bool: return s.gl[i].lv < 1 or s.gl[i].kids.any(func(k): return _room(s, k))

func _left(s: Dictionary) -> float: return s.gl.reduce(func(a, g): return a + 1 - g.lv, 0.0)
func _falling(s: Dictionary) -> float: return s.air.reduce(func(a, q): return a + q[2], 0.0)
func _rate(s: Dictionary) -> float: return tu("flow") * (1.15 + 1.5 * tu("rush") * minf(1.1, s.held))

func _step(dt: float) -> void:
	clock += dt
	for s in S:
		if s.gl.is_empty(): continue
		if not N.drives(s.p): continue
		if s.dead:
			if clock > s.ready_: N.req("next", [s.p.slot, s.tower + 1])
			if clock > s.ready_: s.ready_ = clock + 1
			continue
		var want := false
		if s.p.human and not G.auto:
			want = G.held(s.p)
			if not want: s.fresh = true
			want = want and s.fresh
		else: want = _bot(s)
		want = want and clock > s.ready_ and phase == "play"
		if want and not s.on: s.g.pop(-3)
		s.on = want
		s.held = s.held + dt if want else 0.0
		if want: s.air.append([clock + .12, 0, _rate(s) * dt])
		var due: Array = s.air.filter(func(q): return q[0] <= clock)
		s.air = s.air.filter(func(q): return q[0] > clock)
		for q in due: _into(s, q[1], q[2])
		if s.over > SLACK * tu("slack"):
			s.dead = true
			s.on = false
			s.fresh = false
			s.ready_ = clock + tu("mop")
			N.req("lost", [s.p.slot, s.tower])
		elif not s.on and s.air.is_empty() and _left(s) < .02:
			s.dead = true
			s.fresh = false
			s.ready_ = clock + .42
			N.req("full", [s.p.slot, s.tower])

## Stop when what is on its way will do it, more or less. Short? A little more.
func _bot(s: Dictionary) -> bool:
	if clock < s.wait_: return false
	var need := _left(s) - _falling(s)
	if s.on:
		if need > s.aim_: return true
		s.wait_ = clock + DROP * 2.6 + randf_range(.1, .35)
		s.aim_ = absf(randfn(0, .07))
		return false
	return need > .02

func allow(n: String, a: Array) -> bool:
	if n in ["full", "lost"]: return phase == "play" and a[1] == S[a[0]].tower
	if n == "next": return a[1] == S[a[0]].tower + 1
	return true

func on_ev(n: String, a: Array) -> void:
	var s: Dictionary = S[a[0]]
	match n:
		"full":
			var pts: int = s.gl.size() * (2 if _gold(s) else 1)
			s.score += pts
			s.done += 1
			for g in s.gl: g.lv = 1.0
			s.g.pop(8)
			s.g.mood = "happy"
			pops.append({s = "+%d" % pts, x = s.x, t = 0.0, c = Color("ffd84a") if _gold(s) else G.loud(s.p)})
			if s.p.human:
				G.sfx("coin" if _gold(s) else "ding", 1.0 + minf(s.done, 8) * .04)
				G.sfx("glass")
			Fx.burst(self, Vector3(s.x, STAND + 2.0, 2.0), ["ffd84a", "fff0d0", "ffb52e"], 16, 5, .12, STAND)
			var tw: Tween = s.root.create_tween()
			tw.tween_property(s.root, "scale", Vector3(1.05, 1.1, 1.05), .1)
			tw.tween_property(s.root, "scale", Vector3.ONE, .16)
		"lost":
			s.lost += 1
			s.wet = 1.0
			s.dead = true
			s.on = false
			s.g.pop(-9)
			s.g.mood = "sad"
			pops.append({s = "Spilled!", x = s.x, t = 0.0, c = Color("ff8d74")})
			if s.p.human:
				G.sfx("splash")
				G.sfx("lose")
				G.buzz(s.p)
				kick(.1)
			Fx.burst(self, Vector3(s.x, STAND + .6, 2.1), ["ffb52e", "ffe2a0"], 18, 5, .14, 0)
		"next":
			s.g.mood = "idle"
			_tower(s, a[1])
			if s.p.human: G.sfx("rim", 1.1)

# ---------- online: everybody else's tower, as they see it ----------
func pack(s: Dictionary) -> Array: return [s.tower, int(s.on), snappedf(s.over, .01), s.gl.map(func(g): return int(g.lv * 100)), s.gl.map(func(g): return int(clock - g.t < .15))]
func _ghost(s: Dictionary, dt: float) -> void:
	var r := N.read(s.p.slot, dt)
	if r.is_empty() or r[1].size() < 5: return
	var a: Array = r[1]
	if a[0] != s.tower or a[3].size() != s.gl.size() or s.dead: return
	s.on = bool(a[1])
	s.over = a[2]
	for i in s.gl.size():
		s.gl[i].lv = a[3][i] / 100.0
		if a[4][i]: s.gl[i].t = clock

func _process(dt: float) -> void:
	super(dt)
	if deck.is_empty(): return
	var most := tu("time")
	if phase == "play":
		sum_ += minf(dt, .1)
		while sum_ >= 1 / 120.0:
			sum_ -= 1 / 120.0
			_step(1 / 120.0)
		for s in S: if not N.drives(s.p): _ghost(s, dt)
		share(dt)
		drain(maxf(0, most - clock), most)
		Dress.say(top, "Last orders!" if most - clock < 8 else "Fill it up")
		if clock >= most:
			phase = "wait"
			for s in S: s.on = false
			_end()
	for i in 30:
		var lit := clock < most * (1 - i / 30.0) if phase in ["play", "done"] else true
		top.bulbs[i].material_override = Kit.flat("fff3b0" if lit else "5c1830")
	var any := false
	for s in S:
		if s.on and s.p.human: any = true
		_show(s, dt)
	G.pour_sound(any, 1.1)
	for p in pops: p.t += dt
	pops = pops.filter(func(p): return p.t < 1.0)

func _show(s: Dictionary, dt: float) -> void:
	s.flow.visible = s.on
	if s.gl and is_instance_valid(s.root):
		var y: float = STAND + s.gl[0].n.position.y + .3
		s.flow.position = Vector3(s.x, (TAP + y) / 2, .95 + s.gl[0].n.position.z)
		s.flow.scale = Vector3(1 + sin(clock * 40) * .08, TAP - y, 1)
		# one drop too many on the way, and the whole thing trembles
		s.root.rotation.z = sin(Time.get_ticks_msec() * .05) * .022 * smoothstep(0, SLACK, s.over) if not s.dead else 0.0
		for g in s.gl:
			g.show = lerpf(g.show, g.lv, 1 - exp(-dt * 22))
			if g.lv >= 1 and g.show > .97: g.show = 1.0
			g.drink.visible = g.show > .03
			g.brim.visible = g.show >= 1
			g.runs.visible = clock - g.t < .1 and phase == "play"
			var k := clampi(ceili(g.show * BANDS), 1, BANDS)
			if k != g.lvl_:
				g.lvl_ = k
				g.drink.mesh = Coupe.shell(k)
				Kit.tag(g.drink)
	s.tap.scale = Vector3(1.05, .95, 1.05) if s.on else s.tap.scale.lerp(Vector3.ONE, minf(1, dt * 10))
	s.wet = maxf(0, s.wet - dt * .8)
	s.pud.visible = s.wet > 0
	var w := smoothstep(0, .5, s.wet) * (1 - smoothstep(.8, 1.0, s.wet)) + .001
	s.pud.scale = Vector3(w, 1, w * .6)
	s.g.pouring = s.on
	s.g.alert = 1.0 if phase in ["count", "play"] else 0.0

func _end() -> void:
	Dress.say(top, "Bar is closed!")
	G.sfx("go", .7)
	await wait(1.1)
	await N.meet("closed")
	var o := S.duplicate()
	o.sort_custom(func(a, b): return a.score > b.score if a.score != b.score else a.lost < b.lost if a.lost != b.lost else a.p.slot < b.p.slot)
	var best: int = o[0].score
	for s in S: s.g.mood = "happy" if s.score == best and best > 0 else "idle"
	finish(o)

func _paint() -> void:
	if phase in ["count", "play"]: for s in S:
		if s.tower < 0 or not _gold(s) or s.dead: continue
		var c := at(Vector3(s.x + 1.55, STAND + 2.5, .9))
		var star := PackedVector2Array()
		for i in 20: star.append(c + Vector2.from_angle(i * TAU / 20 + clock * .6) * (34 if i % 2 else 26))
		ui.draw_colored_polygon(star, UI.INK)
		ui.draw_circle(c, 23, Color("ffc53d"))
		UI.text(ui, "x2", c, 25, UI.INK)
	for p in pops: UI.big(ui, p.s, at(Vector3(p.x, 4.5 + minf(p.t * 3, 1) * .6, .9)), int(54 * minf(1, .5 + p.t * 5)), p.c, Color("8f1030"))
	paint_cards()
	paint_words()

## A champagne glass: a bowl with a true curve, and the drink in it, in twelve steps.
class Coupe:
	static func bowl() -> Array: return range(13).map(func(i): return [.05 + .6 * sin(i / 12.0 * PI / 2), .6 - .565 * cos(i / 12.0 * PI / 2)])
	static var _shells := []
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
