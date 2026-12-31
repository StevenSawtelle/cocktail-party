extends Arena
## Spill It. Everybody runs along the bar with a full beer, slopping it everywhere. Run a ring and the
## whole ring floods with your drink. The bartender's cloth comes round and mops a stripe dry.
var TIME: float:
	get: return tu("time")
const NX := 22
const NZ := 12
const CELL := .94
var WARN: float:
	get: return tu("warn")
var WIPE: float:
	get: return tu("wipe")
var clock := 0.0
var own := PackedInt32Array()
var mesh_: MultiMesh
var fresh := PackedFloat32Array()   ## how new each tile is, for a little bounce
var owe := []                       ## host: tiles to announce
var beat_ := 0.0
var wipe_t := 9.0
var wipe := {}                      ## {row, at}
var cloth: Node3D
var strip: Node3D
var foam: MultiMesh
var drip := 0.0

func _ready() -> void:
	run = 6.6
	shoves = false
	half = Vector2(NX * CELL / 2 - .1, NZ * CELL / 2 - .1)
	scene(25, 15.2, 18, 12.5, Vector3(0, .3, .8))
	_begin()

func _play() -> void:
	await deal()
	level()
	clock = 0
	wipe = {}
	wipe_t = 9
	owe.clear()
	Sets.counter(W, NX * CELL, NZ * CELL)
	own.resize(NX * NZ)
	own.fill(-1)
	fresh.resize(NX * NZ)
	fresh.fill(0)
	mesh_ = MultiMesh.new()
	mesh_.transform_format = MultiMesh.TRANSFORM_3D
	mesh_.use_colors = true
	mesh_.mesh = Kit.extrude(Kit.rrect(CELL - .05, CELL - .05, .2), 0)
	mesh_.instance_count = NX * NZ
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mesh_
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/flat.gdshader")
	mat.set_shader_parameter("tint", true)
	mi.material_override = mat
	W.add_child(mi)
	foam = MultiMesh.new()
	foam.transform_format = MultiMesh.TRANSFORM_3D
	foam.mesh = Kit.extrude(Kit.ell(.5, .5, 16), 0)
	foam.instance_count = NX * NZ
	var fi := MultiMeshInstance3D.new()
	fi.multimesh = foam
	fi.material_override = Kit.flat("fff0d0")
	W.add_child(fi)
	for i in NX * NZ: _lay(i)
	strip = flat(Kit.rrect(NX * CELL, CELL * 3, .3), "fff0d0", Vector3(0, .05, 0), 0.0, 0.0)
	strip.visible = false
	cloth = Kit.grp(W)
	Kit.add(cloth, Kit.extrude(Kit.bez(-1.0, -1.4, [[-.4, -1.55, .4, -1.3, 1.0, -1.42], [1.2, -.5, .9, .5, 1.05, 1.4], [.3, 1.3, -.4, 1.55, -1.0, 1.4], [-1.2, .5, -.85, -.5, -1.0, -1.4]]), .4), "aqua", Vector3(0, .3, 0), 1.0, {line = .003, rx = -PI / 2})
	for x in [-.55, 0, .55]: Kit.add(cloth, Kit.extrude(Kit.rrect(.14, 2.4, .05), 0), Kit.flat("fff0d0"), Vector3(x, .52, 0), 1.0, {line = 0.0, rx = -PI / 2})
	Kit.bake(cloth)
	cloth.visible = false
	for i in S.size():
		S[i].merge({score = 0, card = "", way = [], big_ = 0, boosts = int(tu("boosts")), zoom_ = 0.0, mark = int(tu("boosts"))}, true)
		S[i].g.mood = "idle"
		var h := Vector2([-7, 7, -7, 7][i], [-3.4, -3.4, 3.4, 3.4][i]) if S.size() == 4 else ringed(i, 8.4, 4.4)
		put(S[i], h.x, h.y)
		_mug(S[i])
	await countdown("Run a ring to flood it")
	live = true

## A burst of speed. You only get a few for the whole game.
func act(s: Dictionary) -> void:
	if s.boosts < 1 or s.zoom_ > 0: return
	s.boosts -= 1
	s.mark = s.boosts
	s.zoom_ = tu("dasht")
	s.vx = s.dx * run * tu("dash")
	s.vz = s.dz * run * tu("dash")
	s.g.pop(-7)
	Fx.burst(W, Vector3(s.x, .5, s.z), ["fff6e0", "ffb21c"], 9, 4.0, .13, 0)
	if s.p.human: G.sfx("whoosh", 1.35)

## The boosts everybody has left, as arrows over their heads.
func extra() -> void:
	if phase not in ["count", "play"]: return
	for s in S:
		if not s.g.visible or not s.has("boosts"): continue
		var n: int = s.boosts if N.drives(s.p) else s.mark
		var k := 1.0 if s.p.human else .7
		var a := at(s.g.position + Vector3(0, 2.2, 0)) - Vector2(0, (62 if G.duo else 30) if s.p.human else 8)
		for i in n:
			var c := a + Vector2((i - (n - 1) / 2.0) * 21 * k, 0)
			for q in [[1.0, UI.INK], [.62, G.loud(s.p)]]:
				var p := PackedVector2Array([Vector2(-8, -10), Vector2(0, -10), Vector2(9, 0), Vector2(0, 10), Vector2(-8, 10), Vector2(0, 0)])
				for j in p.size(): p[j] = (p[j] - Vector2(1, 0)) * k * (1.25 if q[0] > .9 else .8) + c
				ui.draw_colored_polygon(p, q[1])

## The beer you are carrying: a heavy glass mug, golden, with a proper head running down one side.
func _mug(s: Dictionary) -> void:
	if is_instance_valid(s.get("mug")): s.mug.queue_free()
	s.mug = Kit.grp(W)
	var m := Kit.grp(s.mug)
	m.scale = Vector3.ONE * .8
	m.rotation.x = -.62    # leaning back, so from up here you see the beer and not only the foam
	var glass := Kit.flat("d8f0ee")
	Kit.add(m, Kit.lathe([[0, 0], [.47, 0], [.5, .06], [.47, .2], [0, .2]], 28), glass, Vector3.ZERO, 1.0, {line = .0035})
	Kit.add(m, Kit.lathe([[0, .16], [.45, .16], [.48, .98], [0, .98]], 28), Kit.flat("ffb21c"), Vector3.ZERO, 1.0, {line = .0035})
	# the dimples in the glass: light on one side, amber on the other
	for i in 9:
		var a := (i - 4) * .4
		var n := Kit.grp(m, sin(a) * .475, .52, cos(a) * .475)
		n.rotation.y = a
		Kit.paper(n, Kit.rrect(.115, .5, .05), "ffd86a" if i < 4 else "e8890c")
	# the handle
	Kit.add(m, Kit.extrude(Kit.arc(.34, .15, -PI / 2, PI / 2), .17), glass, Vector3(.44, .52, 0), 1.0, {line = .0035})
	# the head: a thick pile of foam, higher than the rim and over the edge
	Kit.add(m, Kit.lathe([[0, .9], [.52, .9], [.6, .98], [.58, 1.12], [.44, 1.24], [0, 1.28]], 28), Kit.flat("fff6e0"), Vector3.ZERO, 1.0, {line = .0035})
	for q in [[.3, 1.2, .22, .2], [-.26, 1.22, .2, .22], [.02, 1.24, -.24, .23], [-.05, 1.26, .06, .2]]: Kit.add(m, Kit.ball(), Kit.flat("fffdf4"), Vector3(q[0], q[1], q[2]), q[3], {line = 0.0})
	for q in [[-.55, .5, .17], [-.1, .34, .13], [.3, .42, .12]]:
		var n := Kit.grp(m, sin(q[0]) * .5, .98, cos(q[0]) * .5)
		n.rotation.y = q[0]
		Kit.paper(n, Kit.rrect(q[2] * 1.25, q[1] * 1.6, q[2] * .6), "fff6e0", Vector3(0, -.06, .03))
	Kit.bake(m)

func _spot_of(i: int) -> Vector3: return Vector3((i % NX - (NX - 1) / 2.0) * CELL, .02, (i / NX - (NZ - 1) / 2.0) * CELL)

func _lay(i: int) -> void:
	var o := own[i]
	var k := 1.0 + .35 * fresh[i]
	if o < 0: k *= .9
	var b := Basis(Vector3.RIGHT, -PI / 2).scaled(Vector3(k, 1, k))
	mesh_.set_instance_transform(i, Transform3D(b, _spot_of(i) + Vector3(0, .12 * fresh[i], 0)))
	mesh_.set_instance_color(i, G.colour(S[o].p) if o >= 0 else Color("43295a"))
	# a few bubbles of foam, always in the same places
	var h := fposmod(sin(i * 12.9898) * 43758.5, 1.0)
	var f := (.12 + .3 * fposmod(h * 7, 1.0)) if o >= 0 and h < .34 else .001
	foam.set_instance_transform(i, Transform3D(Basis(Vector3.RIGHT, -PI / 2).scaled(Vector3(f, 1, f)), _spot_of(i) + Vector3((h - .17) * 1.4, .03, (fposmod(h * 13, 1.0) - .5) * .5)))

func cell(s: Dictionary) -> int: return clampi(int((s.x + NX * CELL / 2) / CELL), 0, NX - 1) + NX * clampi(int((s.z + NZ * CELL / 2) / CELL), 0, NZ - 1)

## Everything that cannot reach the edge without crossing your tiles is inside your loop.
func _inside(slot: int) -> Array:
	var seen := PackedByteArray()
	seen.resize(NX * NZ)
	var todo := []
	for i in NX * NZ:
		var x := i % NX
		var z := i / NX
		if (x == 0 or z == 0 or x == NX - 1 or z == NZ - 1) and own[i] != slot:
			seen[i] = 1
			todo.append(i)
	while todo:
		var i: int = todo.pop_back()
		var x := i % NX
		for q in [i - 1 if x > 0 else -1, i + 1 if x < NX - 1 else -1, i - NX, i + NX]:
			if q >= 0 and q < NX * NZ and not seen[q] and own[q] != slot:
				seen[q] = 1
				todo.append(q)
	return range(NX * NZ).filter(func(i): return own[i] != slot and not seen[i])

func _take_tiles(slot: int, l: Array) -> void:
	for i in l:
		if own[i] == slot: continue
		own[i] = slot
		fresh[i] = 1.0
		_lay(i)

func tick() -> void:
	if wipe:
		var u: float = N.clock() - wipe.at
		var z: float = (wipe.row - (NZ - 1) / 2.0) * CELL
		strip.visible = u < 0 and fmod(-u, .3) < .18
		strip.position.z = z
		cloth.visible = u >= 0
		if u >= 0:
			var x: float = lerpf(-NX * CELL / 2 - 2, NX * CELL / 2 + 2, u / WIPE) * wipe.dir
			cloth.position = Vector3(x, .05, z)
			for i in NX * NZ:
				var p := _spot_of(i)
				if own[i] >= 0 and absf(p.z - z) < CELL * 1.4 and absf(p.x - x) < 1.1:
					own[i] = -1
					fresh[i] = .6
					_lay(i)
			if live: for s in S:
				if N.drives(s.p) and s.safe <= 0 and s.y < .9 and absf(s.x - x) < 1.3 and absf(s.z - z) < CELL * 1.5 + .2: hurt({}, s, wipe.dir * 10 * tu("cloth"), (1 if s.z > z else -1) * 5, 6, .5, "wipe")
			if u > WIPE:
				wipe = {}
				cloth.visible = false
	for s in S:
		s.zoom_ = maxf(0, s.get("zoom_", 0.0) - STEP)
		s.fast = (tu("own") if own.size() and own[cell(s)] == s.p.slot else 1.0) * (tu("dash") if s.zoom_ > 0 else 1.0)
	if not live: return
	clock += STEP
	var left := maxf(0, TIME - clock)
	Dress.say(top, "Mind the mop!" if wipe and N.clock() < wipe.at else "Last orders!" if left < 10 else "")
	drain(left, TIME)
	if not N.boss: return
	for s in S:
		if s.y > .25 or not s.g.visible: continue
		var c := cell(s)
		if own[c] != s.p.slot:
			own[c] = s.p.slot
			fresh[c] = 1.0
			_lay(c)
			owe.append([s.p.slot, [c]])
			var l := _inside(s.p.slot)
			if l:
				_take_tiles(s.p.slot, l)
				owe.append([s.p.slot, l])
				if l.size() > 3: N.tell("loop", [s.p.slot, l.size()])
	beat_ -= STEP
	if beat_ <= 0:
		beat_ = .1
		if owe:
			N.tell("own", [owe.duplicate()])
			owe.clear()
	wipe_t -= STEP
	if wipe_t < 0:
		wipe_t = randf_range(.875, 1.125) * tu("wipes")
		N.tell("wipe", [randi_range(2, NZ - 3), [-1, 1].pick_random(), N.clock() + WARN])
	if clock >= TIME: N.tell("end", [Array(own)])

func on_ev(n: String, a: Array) -> void:
	super(n, a)
	match n:
		"own": if not N.boss: for q in a[0]: _take_tiles(q[0], q[1])
		"loop":
			var s: Dictionary = S[a[0]]
			s.big_ = maxi(s.big_, a[1])
			pop("Flooded! +%d" % a[1], s.x, s.z, G.loud(s.p))
			Fx.burst(W, Vector3(s.x, .8, s.z), ["ffb21c", "fff6e0", "ffd86a"], 22, 6.0, .16, 0)
			s.g.pop(6)
			G.sfx("splash", 1.4)
			G.sfx("coin", 1.15 if s.p.human else .8)
		"wipe":
			wipe = {row = a[0], dir = a[1], at = a[2]}
			G.sfx("tick", .7)
		"end":
			if not live: return
			live = false
			for i in own.size():
				own[i] = a[0][i]
				_lay(i)
			_count()
			phase = "wait"
			G.sfx("go", .7)
			Dress.say(top, "Glasses down!")
			await wait(1.5)
			var o := S.duplicate()
			o.sort_custom(func(x, y): return x.score > y.score if x.score != y.score else x.big_ > y.big_ if x.big_ != y.big_ else x.p.slot < y.p.slot)
			finish(o)

func _count() -> void:
	var n := S.map(func(_s): return 0)
	for o in own: if o >= 0: n[o] += 1
	for s in S:
		s.score = n[s.p.slot]
		s.card = "%d%% of the bar soaked" % roundi(100.0 * s.score / own.size())

func _process(dt: float) -> void:
	super(dt)
	if not W or own.is_empty(): return
	for i in fresh.size():
		if fresh[i] > 0:
			fresh[i] = maxf(0, fresh[i] - dt * 4)
			_lay(i)
	if live: _count()
	drip -= dt
	for s in S:
		if not is_instance_valid(s.get("mug")): continue
		var v := Vector2(s.vx, s.vz).length()
		s.mug.position = s.g.position + Vector3(.62 * (1 if s.g.face >= 0 else -1), .55 + absf(sin(wk * 11)) * .12 * minf(1, v / 5), .3)
		s.mug.rotation.z = sin(wk * 11 + s.p.slot) * .28 * minf(1, v / 5)
		s.mug.visible = s.g.visible
		if drip < 0 and v > 3 and s.on and live: Fx.burst(W, s.mug.position + Vector3(0, .7, 0), ["ffb21c", "fff6e0"], 4, 2.8, .09, 0)
	if drip < 0: drip = .16

func think(s: Dictionary) -> Dictionary:
	if wipe:
		# get off the stripe
		var z: float = (wipe.row - (NZ - 1) / 2.0) * CELL
		if absf(s.z - z) < 2.1 and N.clock() < wipe.at + .6 and skill() > .2: return toward(s, s.x, z + (3.2 if s.z > z else -3.2))
	if s.way.is_empty():
		# walk a box, bigger for bolder bots, and end where you began
		var w: float = randf_range(2.4, 4.0 + 2.6 * skill()) * [-1, 1].pick_random()
		var d: float = randf_range(2.0, 3.0 + 1.6 * skill()) * [-1, 1].pick_random()
		if absf(s.x + w) > half.x: w = -w
		if absf(s.z + d) > half.y: d = -d
		var a := Vector2(s.x, s.z)
		s.way = [a + Vector2(w, 0), a + Vector2(w, d), a + Vector2(0, d), a + Vector2(0, -.3 * signf(d))]
	var g: Vector2 = s.way[0]
	g = Vector2(clampf(g.x, -half.x, half.x), clampf(g.y, -half.y, half.y))
	if Vector2(s.x, s.z).distance_to(g) < .35: s.way.pop_front()
	var r := toward(s, g.x, g.y, .1)
	# spend one closing a big ring, or getting out of the way of the mop
	r.act = live and s.boosts > 0 and s.way.size() < 3 and Vector2(s.x, s.z).distance_to(g) > 2.2 and randf() < .004 + .006 * skill()
	return r
