extends Parlor
## Medusa. Everybody picks somebody to look at, in secret. When the glass runs out they all look up. If two pairs of eyes meet, both turn to stone and count one.
## If two or more stare at the same person, that person does.
const SEAT := [Vector2(-5.2, .7), Vector2(0, -2.9), Vector2(5.2, .7), Vector2(0, 4.0)]
var beams := false
var looks := []
var fear := 0.0

func _ready() -> void:
	close_up(21.0, 12.4, Vector3(0, 1.35, .6))
	_begin()

func _play() -> void:
	await deal()
	level()
	_room()
	stock()
	beams = false
	var many := S.size() > 4
	for i in S.size():
		var h: Vector2 = SEAT[i] if not many else ringed(i, 7.4, 4.0) + Vector2(0, .5)
		put(S[i], h.x, h.y)
		S[i].merge({still = true, big = 1.35 if not many else 1.05, sip_ = 0.0, hot = false, sel = (i + 1 + randi() % (S.size() - 1)) % S.size(), next = 0.0, caught_ = 0}, true)
		S[i].g.mood = "idle"
	await countdown("Pick in secret")
	live = true
	var n := int(tu("rounds"))
	for k in n:
		stands(k + 1, n)
		await _look(k, n)
	await wrap_up("That's the last look!")

func _look(k: int, n: int) -> void:
	beams = false
	board = {}
	Dress.say(top, "Last look" if k == n - 1 else "Pick someone to look at")
	for s in S:
		s.g.mood = "idle"
		s.next = 0.0
	# a little less time every round
	var secs: float = tu("look") * lerpf(1.0, .7, float(k) / maxi(1, n - 1))
	var r := await gather(secs, func(_s): pass, null, true)
	most_ = 0.0
	looks = range(S.size()).map(func(i): return int(r[i][0]) if r[i][0] != null else S[i].sel)
	beams = true
	fear = now
	for s in S: s.sel = looks[s.p.slot]
	Dress.say(top, "Medusa!")
	G.sfx("hit", .8)
	kick(.18)
	await wait(1.1)
	var met := S.filter(func(s): return looks[looks[s.p.slot]] == s.p.slot)
	var stared := S.filter(func(s): return looks.count(s.p.slot) >= 2 and s not in met)
	for s in met:
		s.g.mood = "sad"
		stone(s.g, true)
		Fx.burst(W, Vector3(s.x, 1.6, s.z), ["b9c4c9", "8fa0a8", "e4ecee"], 14, 4.6, .16, 0)
	if met or stared:
		var l := met + stared
		# a stare that caught somebody settles a tie later
		for s in S: if S[looks[s.p.slot]] in stared: s.caught_ = s.get("caught_", 0) + 1
		await lose(l, "Eyes met" if stared.is_empty() else "Eyes met, or stared at" if met else "Stared at")
		for s in met:
			stone(s.g, false)
			s.g.pop(6)
	else:
		for s in S: s.g.pop(6)
		pop("Phew!", 0, .4, Color("9ff0c8"), .6)
		Dress.say(top, "Nobody met")
		G.sfx("ding")
		await wait(1.1)

## With a crowd the keys go round the ring, one person at a time.
func _step(s: Dictionary, d: int) -> int:
	var to := posmod(s.sel + d, S.size())
	return to if to != s.p.slot else posmod(to + d, S.size())

func _others(s: Dictionary) -> Array:
	return range(S.size()).filter(func(i): return i != s.p.slot)

func heard(s: Dictionary) -> Variant:
	var to := poked(s)
	var w := way(s)
	if to < 0 and w < 0: return null
	if to < 0: to = toward_(s, w) if S.size() < 5 else _step(s, 1 if w in [1, 3] else -1)
	if to < 0: return null
	if to != s.sel:
		s.sel = to
		s.g.pop(4)
		G.sfx("blip", 1 + to * .1)
	return null
func unsaid(s: Dictionary, _m) -> Variant: return s.sel

func tick() -> void:
	if not open_: return
	for s in bots():
		if s.next > now: continue
		s.next = now + randf_range(.35, skill01(1.8, 1.0))
		var l := _others(s)
		# rather somebody who is looking the other way
		var safe := l.filter(func(i): return S[i].sel != s.p.slot)
		var to: int = safe.pick_random() if safe and randf() < skill01(.6, .92) else l.pick_random()
		if to != s.sel: s.g.pop(4)
		s.sel = to

func _process(dt: float) -> void:
	super(dt)
	for s in S: if s.has("sel"):
		# eyes front until they all look up, or everybody could tell
		var v := Vector2(S[s.sel].x - s.x, S[s.sel].z - s.z).normalized() if beams or not live else Vector2(-signf(s.x) * .2, .8)
		s.dx = lerpf(s.dx, v.x, minf(1, dt * 14))
		s.dz = lerpf(s.dz, v.y, minf(1, dt * 14))

func pack(s: Dictionary) -> Array: return [s.get("sel", 0)]
func _ghost(s: Dictionary, dt: float) -> void:
	var r := N.read(s.p.slot, dt)
	if r and open_: s.sel = int(r[1][0])

func draw_on() -> void:
	if not live or wet_: return
	for s in S:
		if not s.has("sel"): continue
		# only your own, and only when nobody else is looking at this screen
		if not beams and (s not in locals() or locals().size() > 1): continue
		var o: Dictionary = S[s.sel]
		var a := Vector2(s.x, s.z)
		var b := Vector2(o.x, o.z)
		var side := (b - a).normalized().orthogonal() * .28
		var k := .42
		if beams: k = minf(1, (now - fear) * 6) * .86
		var p := at(Vector3(a.x, 1.5, a.y).lerp(Vector3(b.x, 1.5, b.y), .13) + Vector3(side.x, 0, side.y))
		var q := at(Vector3(a.x, 1.5, a.y).lerp(Vector3(b.x, 1.5, b.y), k) + Vector3(side.x, 0, side.y))
		var met: bool = beams and o.sel == s.p.slot
		var c := Color("ff5a4a") if met and fmod(now, .24) < .12 else G.colour(s.p)
		var d := (q - p).normalized()
		var w := 9.0 if beams else 7.0
		ui.draw_line(p, q, UI.INK, w + 8, true)
		ui.draw_colored_polygon(PackedVector2Array([q + d * 30, q + d.orthogonal() * 21, q - d.orthogonal() * 21]), UI.INK)
		ui.draw_line(p + d * 3, q, c, w, true)
		ui.draw_colored_polygon(PackedVector2Array([q + d * 21, q + d.orthogonal() * 13 + d * 3, q - d.orthogonal() * 13 + d * 3]), c)

## Everything about them turns grey, light stays light and dark stays dark. And back again.
static func stone(n: Node, on_: bool) -> void:
	for c in n.get_children(): stone(c, on_)
	if not n is MeshInstance3D: return
	if not on_:
		if n.has_meta("skin"):
			n.material_override = n.get_meta("skin")
			n.remove_meta("skin")
		return
	var m: Material = n.material_override
	if n.has_meta("skin") or m == null: return
	var grey := func(c: Color) -> String: return Color("56636d").lerp(Color("e6ecef"), clampf(c.get_luminance() * 1.25, 0, 1)).to_html(false)
	if m is ShaderMaterial and m.shader.resource_path.ends_with("flat.gdshader"):
		var was: Color = m.get_shader_parameter("c")
		n.set_meta("skin", m)
		n.material_override = Kit.flat(grey.call(was)) if was.get_luminance() > .03 else m
	elif m is ShaderMaterial and m.get_shader_parameter("base") != null:
		n.set_meta("skin", m)
		n.material_override = Kit.paint(grey.call(m.get_shader_parameter("base")), grey.call(m.get_shader_parameter("shade")))

func _room() -> void:
	Sets.hall(W, 23, 12.6, {floor = "3a7f86", alt = "35767d", style = "boom", wall = "241a52", glow = "4a2f7a", wall2 = "2c2160", paper = "none", trim = "e8dcc0", rim = "8a9aa0", skirt = "e8dcc0", carpet = "1c1440", carpet2 = "231a4c"})
	var g := Kit.grp(W)
	var m := Sets.mover(W)
	# a temple by moonlight
	Sets.moon(g, Vector3(-7.6, 4.6, -7.13), .9)
	Sets.stars(m, Rect2(-11, 2.6, 22, 3.6), -7.11, 26)
	for x in [-9.7, -5.5, 5.5, 9.7]:
		Kit.add(g, Kit.extrude(Kit.rrect(1.6, .5, .08), .9), Kit.flat("e8dcc0"), Vector3(x, .25, -6.1), 1.0, {line = .003})
		Kit.add(g, Kit.extrude(Kit.poly([[-.55, 0], [.55, 0], [.46, 5.6], [-.46, 5.6]]), .7), Kit.flat("f4ead2"), Vector3(x, .5, -6.1), 1.0, {line = .003})
		for k in 3: Kit.paper(g, Kit.rrect(.1, 5.2, .04), "cdbf9f", Vector3(x - .28 + k * .28, 3.1, -5.72))
		Kit.add(g, Kit.extrude(Kit.rrect(1.7, .45, .1), .9), Kit.flat("e8dcc0"), Vector3(x, 6.2, -6.1), 1.0, {line = .003})
	Kit.add(g, Kit.extrude(Kit.poly([[-13, 0], [13, 0], [13, .8], [-13, .8]]), .9), Kit.flat("e8dcc0"), Vector3(0, 6.45, -6.1), 1.0, {line = .003})
	# the last people who looked: two garnishes who are statues now
	for q in [[-7.6, 9, "sad"], [7.6, 6, "sad"]]:
		Kit.add(g, Kit.extrude(Kit.rrect(1.9, .9, .08), 1.0), Kit.flat("cdbf9f"), Vector3(q[0], .45, -5.4), 1.0, {line = .003})
		Kit.paper(g, Kit.rrect(1.5, .5, .05), "a99b7c", Vector3(q[0], .45, -4.88))
		var o := Garnish.make(W, q[1], Vector3(q[0], .92, -5.3), .86)
		o.mood = q[2]
		o.process_mode = Node.PROCESS_MODE_DISABLED
		stone(o, true)
	_her(g, m)
	for d in [-1, 1]: Sets.torch(m, W, Vector3(d * 3.95, 0, -5.4), .95)
	# wine jars in the corners, with vines round them
	for d in [-1, 1]:
		for q in [[8.9, 1.9, .86, "c0522a"], [9.5, 3.5, .62, "8f3a5a"]]:
			var a := Kit.grp(g, d * q[0], 0, q[1])
			a.scale = Vector3.ONE * q[2]
			Kit.add(a, Kit.lathe([[0, 0], [.34, 0], [.3, .16], [.86, 1.1], [.8, 1.7], [.34, 2.1], [.3, 2.5], [.46, 2.62], [.46, 2.76], [0, 2.76]], 34), Kit.paint(q[3], Kit.col(q[3]).darkened(.4).to_html(false)), Vector3.ZERO, 1.0, {line = .003})
			Kit.add(a, Kit.lathe([[.875, 1.06], [.89, 1.2], [.87, 1.34]], 34), Kit.flat("e8dcc0"), Vector3.ZERO, 1.0, {line = 0.0})
			for e in [-1, 1]: Kit.add(a, Kit.extrude(Kit.arc(.42, .13, -PI / 2, PI / 2), .14), Kit.flat("e8dcc0"), Vector3(e * .42, 2.05, 0), Vector3(e, 1, 1), {line = .003})
	table("e8dcc0", "8a9aa0", 3.6, .62, .5)
	Kit.add(g, Kit.extrude(Kit.ell(2.5, 1.5, 44), 0), Kit.flat("cdbf9f"), Vector3(0, .43, .5), 1.0, {line = 0.0, rx = -PI / 2})
	# a bowl of wine to share, and the cups for it
	Kit.add(g, Kit.lathe([[0, 0], [.5, 0], [.34, .18], [.3, .34], [1.0, .74], [1.12, 1.05], [1.0, 1.05], [.9, .82], [0, .8]], 40), Kit.flat("ffc53d"), Vector3(0, .43, .45), 1.0, {line = .0034})
	Kit.add(g, Kit.lathe([[0, .96], [.98, .96]], 40), Kit.flat("a8143a"), Vector3(0, .43, .45), 1.0, {line = 0.0})
	for q in [[-1.65, .75], [1.6, .9], [-1.2, -.3], [1.3, -.25]]:
		Kit.add(g, Kit.lathe([[0, 0], [.24, 0], [.07, .1], [.07, .3], [.28, .46], [.3, .72], [.24, .72], [.2, .52], [0, .5]], 24), Kit.flat("ffc53d"), Vector3(q[0], .43, .5 + q[1]), 1.0, {line = .003})
		Kit.add(g, Kit.lathe([[0, .64], [.24, .64]], 20), Kit.flat("a8143a"), Vector3(q[0], .43, .5 + q[1]), 1.0, {line = 0.0})
	Kit.bake(g)

## Medusa herself: a head full of restless snakes, looking straight at you.
func _her(g: Node3D, m: Sets.Mover) -> void:
	var o := Vector3(0, 2.85, -6.5)
	var k := 1.3
	# shoulders in a white dress, pinned with gold
	var h := Kit.grp(g, o.x, o.y, o.z)
	h.scale = Vector3.ONE * k
	Props.cut(h, Kit.bez(-.34, -.9, [[-.34, -1.35, -1.3, -1.3, -1.6, -2.1], [1.6, -2.1], [1.3, -1.3, .34, -1.35, .34, -.9]]), ["7fc49a", "4f9478"], Vector3(0, 0, -.1), .2, {inset = .06})
	Kit.paper(h, Kit.bez(-1.62, -2.1, [[-1.45, -1.62, -1.15, -1.5, -.95, -1.42], [-.6, -1.85, .6, -1.85, .95, -1.42], [1.15, -1.5, 1.45, -1.62, 1.62, -2.1]]), "fff0d0", Vector3(0, 0, .04))
	for d in [-1, 1]: Kit.paper(h, Kit.ell(.17, .17, 20), "ffc53d", Vector3(d * .98, -1.5, .06))
	# snakes, the ones at the back first, each swaying in its own time
	for i in 13:
		var a := lerpf(-.42, PI + .42, i / 12.0)
		var back := i % 2 == 0
		var root := Kit.grp(m, o.x + cos(a) * .8 * k, o.y + (.38 + sin(a) * .66) * k, o.z + (-.2 if back else -.06) + i * .008)
		root.scale = Vector3.ONE * k * (1.12 if back else .95)
		root.rotation.z = a - PI / 2 + sin(i * 2.4) * .16
		var n := Kit.grp(root)
		var f := 1.0 if i % 4 < 2 else -1.0
		var c := ["2f9a4a", "0f8f7a", "7ab52a"][i % 3] as String
		var body := Kit.bez(-.17, -.1, [[-.5, .4, .32, .5, .02, .98], [-.06, 1.12, .0, 1.24, .12, 1.3], [.34, 1.42, .52, 1.26, .5, 1.1], [.48, .98, .36, .94, .26, .98], [.62, .5, -.08, .4, .17, -.1]])
		if f < 0: for q in body.size(): body[q].x *= -1
		Props.cut(n, body, c, Vector3.ZERO, .1, {inset = .045})
		for q in [.24, .46, .68]: Kit.paper(n, Kit.ell(.05, .035, 10), "ffe07a", Vector3(f * (.0 + .1 * sin(q * 7)), q, .08))
		Kit.paper(n, Kit.ell(.055, .055, 12), "fff0d0", Vector3(f * .3, 1.22, .08))
		Kit.paper(n, Kit.ell(.026, .04, 10), Kit.INK, Vector3(f * .32, 1.22, .09))
		Kit.paper(n, Kit.poly([[.5 * f, 1.1], [.72 * f, 1.12], [.8 * f, 1.18], [.74 * f, 1.09], [.8 * f, 1.02], [.71 * f, 1.07], [.5 * f, 1.06]]), "f03a22", Vector3(0, 0, .05))
		m.add(n, "swing", .13, 1.1 + (i % 5) * .17, i * 1.7)
	# the face
	var q := Kit.grp(g, o.x, o.y, o.z + .12)
	q.scale = Vector3.ONE * k
	Props.cut(q, Kit.bez(-.98, .42, [[-1.0, 1.16, 1.0, 1.16, .98, .42], [1.0, .0, .84, -.34, .56, -.7], [.36, -.98, .16, -1.1, 0, -1.1], [-.16, -1.1, -.36, -.98, -.56, -.7], [-.84, -.34, -1.0, .0, -.98, .42]]), ["9fdcb0", "5fa888"], Vector3.ZERO, .2, {inset = .07})
	# a gold band across the forehead
	Kit.paper(q, Kit.bez(-.97, .56, [[-.6, .82, .6, .82, .97, .56], [.94, .74], [.6, 1.0, -.6, 1.0, -.94, .74]]), "ffc53d", Vector3(0, 0, .14))
	Kit.paper(q, Kit.poly([[0, 1.04], [.15, .85], [0, .66], [-.15, .85]]), "f03a22", Vector3(0, 0, .15))
	for d in [-1, 1]:
		var e := Kit.bez(.1, .1, [[.24, .4, .62, .42, .84, .26], [.7, -.02, .3, -.08, .1, .1]])
		var ln := Kit.bez(.04, .1, [[.2, .5, .66, .52, .96, .32], [.74, -.12, .28, -.16, .04, .1]])
		if d < 0:
			for i in e.size(): e[i].x *= -1
			for i in ln.size(): ln[i].x *= -1
		Kit.paper(q, ln, Kit.INK, Vector3(0, 0, .13))
		Kit.paper(q, e, "ffe45c", Vector3(0, 0, .14))
		Kit.paper(q, Kit.ell(.15, .17, 20), "ff6a13", Vector3(d * .46, .17, .15))
		Kit.paper(q, Kit.ell(.045, .17, 16), Kit.INK, Vector3(d * .46, .17, .16))
		var br := PackedVector2Array([Vector2(d * .02, .3), Vector2(d * .5, .56), Vector2(d * .98, .48), Vector2(d * .5, .46), Vector2(d * .04, .16)])
		Kit.paper(q, br, Kit.INK, Vector3(0, 0, .17))
		Kit.paper(q, Kit.ell(.17, .1, 18), "7fc49a", Vector3(d * .62, -.22, .13))
		# earrings
		Kit.paper(q, Kit.ell(.12, .12, 16), "ffc53d", Vector3(d * .98, -.18, .05))
		Kit.paper(q, Kit.poly([[-.1, 0], [.1, 0], [0, -.36]]), "ffc53d", Vector3(d * .98, -.28, .05))
	Kit.paper(q, Kit.poly([[-.03, .06], [.05, .06], [.13, -.36], [-.08, -.36]]), "5fa888", Vector3(0, 0, .13))
	Kit.paper(q, Kit.bez(-.36, -.6, [[-.2, -.46, -.08, -.46, 0, -.52], [.08, -.46, .2, -.46, .36, -.6], [.2, -.84, -.2, -.84, -.36, -.6]]), "a8143a", Vector3(0, 0, .13))
	Kit.paper(q, Kit.bez(-.34, -.6, [[-.1, -.56, .1, -.56, .34, -.6], [.1, -.65, -.1, -.65, -.34, -.6]]), Kit.INK, Vector3(0, 0, .14))
	for d in [-1, 1]: Kit.paper(q, Kit.poly([[-.045, 0], [.045, 0], [0, -.15]]), "fff0d0", Vector3(d * .17, -.6, .15))
