class_name Props
## Bar objects as thick cut paper, drawn the same way as the cast: a lopsided shape in shadow colour,
## the main colour printed slightly up and to the left, then small flat details on top.

## One cut-out. c is [main, shadow] or a colour name.
static func cut(par: Node, p: PackedVector2Array, c, pos := Vector3.ZERO, d := .4, o := {}) -> Node3D:
	# a foot drawn a little crooked still has to stand flat on the table
	var low := 9.0
	for q in p: low = minf(low, q.y)
	if low > -.06 and low < .015: for i in p.size(): if p[i].y < .04: p[i].y = 0.0
	var pair: Array = (Kit.C[c] if c in Kit.C else [c, Color(c).darkened(.35).to_html(false)]) if c is String else c
	var g := Kit.grp(par, pos.x, pos.y, pos.z)
	g.rotation.z = o.get("rz", 0.0)
	Kit.add(g, Kit.extrude(p, d), Kit.flat(pair[1]), Vector3.ZERO, 1.0, {line = o.get("line", .0032)})
	var k: float = o.get("inset", .07)
	var inner := PackedVector2Array()
	for q in p: inner.append(q + Vector2(-k, k * .8))
	var trim := Geometry2D.offset_polygon(p, -k * .35)
	for q in Geometry2D.intersect_polygons(inner, trim[0] if trim else p):
		if q.size() > 2 and absf(_area(q)) > .002: Kit.paper(g, q, pair[0], Vector3(0, 0, d / 2 + .012))
	return g

static func _area(p: PackedVector2Array) -> float:
	var a := 0.0
	for i in p.size(): a += p[i].cross(p[(i + 1) % p.size()])
	return a / 2

## Every drink on the shelf is its own brand: bottle, colour, label and stopper.
const GIN := 0
const RUM := 1
const BITTERS := 2
const MELON := 3
const WHISKEY := 4
const WINE := 5
const FIZZ := 6
const AGAVE := 7
const BEER := 8
const VIOLET := 9
const BRANDS := [
	{n = "Dry Spell", c = ["a9e8fb", "2b86bd"], high = 3.35, half = .62},
	{n = "Castaway", c = ["c4611f", "64240f"], high = 2.55, half = 1.02},
	{n = "Snake Eyes", c = ["8f1f3a", "3f0a22"], high = 2.75, half = .56},
	{n = "Moon Melon", c = ["9fd13a", "3f7d22"], high = 3.05, half = .68},
	{n = "Tumbleweed", c = ["f0941f", "a3420f"], high = 2.6, half = .86},
	{n = "Notte", c = ["23604a", "0a2b2c"], high = 3.5, half = .55},
	{n = "Big Pop", c = ["2f8f63", "0f4a42"], high = 3.4, half = .74},
	{n = "Blue Agave", c = ["35c3c9", "0d6a86"], high = 2.3, half = .95},
	{n = "Pils", c = ["9a4a1c", "4a1b12"], high = 3.1, half = .5},
	{n = "Night Shift", c = ["8a4cc4", "3d1768"], high = 2.7, half = .95},
]

static func shape(k: int) -> PackedVector2Array:
	match k:
		GIN: return Kit.poly([[-.6, 0], [.62, -.03], [.6, 2.0], [.25, 2.28], [.22, 2.9], [-.22, 2.92], [-.24, 2.3], [-.62, 2.05]])
		RUM: return Kit.bez(-1.0, 0, [[1.02, 0], [1.14, .5, 1.1, 1.3, .3, 1.55], [.22, 1.72], [.2, 2.1], [-.2, 2.12], [-.22, 1.74], [-.32, 1.55], [-1.1, 1.26, -1.13, .5, -1.0, 0]])
		BITTERS: return Kit.bez(-.44, 0, [[.46, -.02], [.47, 1.65], [.46, 1.85, .18, 1.9, .15, 2.1], [.14, 2.4], [-.14, 2.4], [-.16, 2.1], [-.2, 1.9, -.46, 1.85, -.46, 1.65]])
		MELON: return Kit.bez(-.64, 0, [[.66, 0], [.74, .2, .74, .52, .58, .62], [.76, .74, .74, 1.12, .54, 1.24], [.68, 1.36, .62, 1.7, .4, 1.8], [.24, 1.95], [.19, 2.62], [-.19, 2.64], [-.24, 1.97], [-.42, 1.8], [-.64, 1.68, -.68, 1.36, -.56, 1.24], [-.76, 1.1, -.76, .74, -.6, .62], [-.74, .5, -.72, .2, -.64, 0]])
		WHISKEY: return Kit.poly([[-.84, 0], [.86, 0], [.88, .2], [.84, 1.35], [.6, 1.6], [.24, 1.68], [.22, 1.98], [-.22, 2.0], [-.24, 1.7], [-.62, 1.63], [-.86, 1.38], [-.88, .2]])
		WINE: return Kit.bez(-.5, 0, [[.52, -.02], [.54, 1.95], [.54, 2.3, .2, 2.3, .17, 2.65], [.16, 3.45], [-.16, 3.46], [-.18, 2.66], [-.2, 2.32, -.54, 2.32, -.54, 1.98]])
		FIZZ: return Kit.bez(-.68, 0, [[.7, 0], [.8, .5, .78, 1.2, .5, 1.75], [.3, 2.1, .22, 2.4, .2, 2.9], [-.2, 2.92], [-.22, 2.4, -.32, 2.1, -.52, 1.76], [-.8, 1.2, -.8, .5, -.68, 0]])
		AGAVE: return Kit.bez(-.92, 0, [[.95, 0], [1.0, .5, .98, 1.0, .8, 1.3], [.62, 1.5, .3, 1.45, .26, 1.6], [.25, 1.86], [-.25, 1.88], [-.27, 1.62], [-.32, 1.47, -.64, 1.52, -.82, 1.32], [-1.0, 1.0, -.98, .5, -.92, 0]])
		BEER: return Kit.bez(-.44, 0, [[.46, -.02], [.48, 1.35], [.48, 1.8, .22, 1.95, .19, 2.25], [.16, 2.95], [-.16, 2.96], [-.2, 2.26], [-.24, 1.96, -.48, 1.82, -.48, 1.37]])
	return Kit.bez(-.95, 0, [[.98, 0], [1.0, .08, .98, .22, .9, .36], [.25, 1.8], [.19, 2.2], [-.19, 2.22], [-.24, 1.82], [-.88, .38], [-.98, .24, -1.0, .1, -.9, 0]])

static func _clip(par: Node, p: PackedVector2Array, mask: PackedVector2Array, c, z: float) -> void:
	for q in Geometry2D.intersect_polygons(p, mask): if q.size() > 2 and absf(_area(q)) > .002: Kit.paper(par, q, c, Vector3(0, 0, z))

static func bottle(par: Node, pos: Vector3, k: int, s := 1.0) -> Node3D:
	k = posmod(k, 10)
	var pair: Array = BRANDS[k].c
	var g := Kit.grp(par, pos.x, pos.y, pos.z)
	g.scale = Vector3.ONE * s
	var body := shape(k)
	var b := cut(g, body, pair, Vector3.ZERO, .42, {inset = .09})
	var z := .235
	var skin: PackedVector2Array = Geometry2D.offset_polygon(body, -.05)[0]
	var light := Color(pair[0]).lerp(Color.WHITE, .55)
	# clear glass shows how much is left
	var full: float = {GIN: 1.75, RUM: 1.2, MELON: 1.5, WHISKEY: 1.28, AGAVE: 1.05}.get(k, 0.0)
	if full > 0: _clip(b, skin, Kit.poly([[-2, full], [2, full - .05], [2, 5], [-2, 5]]), light, z)
	if k != BITTERS: _clip(b, skin, Kit.poly([[-BRANDS[k].half * .86, .25], [-BRANDS[k].half * .72, .25], [-BRANDS[k].half * .72, 1.5], [-BRANDS[k].half * .86, 1.4]]), light, z + .005)
	z += .012
	match k:
		GIN: # tall desert postcard with a cactus
			Kit.paper(b, Kit.poly([[-.44, .22], [.5, .2], [.49, 1.62], [-.43, 1.6]]), "cream", Vector3(0, 0, z))
			Kit.paper(b, Kit.poly([[-.37, .62], [.43, .6], [.42, 1.55], [-.36, 1.53]]), "orange", Vector3(0, 0, z + .008))
			Kit.paper(b, Kit.ell(.2, .2, 20), "mustard", Vector3(.2, 1.27, z + .016))
			Kit.paper(b, Kit.poly([[-.37, .62], [.43, .6], [.43, .74], [.1, .8], [-.37, .72]]), "a3261f", Vector3(0, 0, z + .022))
			Kit.paper(b, Kit.bez(-.12, .7, [[.0, .7], [0, 1.3], [0, 1.42, -.12, 1.42, -.12, 1.3]]), "deep", Vector3(0, 0, z + .03))
			for d in [-1, 1]: Kit.paper(b, Kit.poly([[0, 0], [d * .17, 0], [d * .17, .24], [d * .1, .24], [d * .1, .09], [0, .09]]), "deep", Vector3(-.06, .95 + d * .06, z + .031))
			Kit.paper(b, Kit.poly([[-.5, .2], [.56, .17], [.5, .4], [.56, .66], [-.5, .68], [-.44, .43]]), "a3261f", Vector3(0, 0, z + .034))
			Letters.write(b, "Dry Spell", "western", .84, .3, "ffe9a8", Vector3(.02, .425, z + .042), {bend = {flare = .35}, rz = -.025})
			cut(g, Kit.poly([[-.27, 0], [.28, -.01], [.26, .44], [-.26, .46]]), "orange", Vector3(0, 2.88, .02), .46, {inset = .04})
		RUM: # round island label, cork
			Kit.paper(b, Kit.ell(.64, .55), "cream", Vector3(.05, .74, z), {rz = -.05})
			Kit.paper(b, Kit.ell(.56, .47), "aqua", Vector3(.05, .74, z + .008), {rz = -.05})
			Kit.paper(b, Kit.bez(-.36, 0, [[-.2, .2, .2, .2, .38, -.02]]), "mustard", Vector3(.05, .62, z + .016))
			Kit.paper(b, Kit.poly([[-.03, 0], [.04, 0], [.1, .34], [.05, .35]]), "wood", Vector3(.02, .72, z + .02))
			for q in [-.2, .7, 1.7, 2.7, 3.5]: Kit.paper(b, Kit.bez(0, 0, [[.08, .1, .2, .08, .27, -.03], [.16, .02, .08, 0, 0, -.03]]), "leaf", Vector3(.1, 1.06, z + .025), {rz = q})
			var r := cut(b, Kit.poly([[-.9, -.2], [.9, -.23], [.8, 0], [.92, .2], [-.9, .23], [-.8, 0]]), ["f03a22", "8f1b14"], Vector3(.03, .46, .26), .1, {inset = .03})
			Letters.write(r, "Castaway", "brush", 1.3, .34, "cream", Vector3(0, .0, .066), {bend = {wave = .08}, drop = "8f1b14", by = .02, rz = -.01})
			cut(g, Kit.poly([[-.17, -.1], [.17, -.1], [.24, .42], [-.23, .44]]), "cork", Vector3(0, 2.1, 0), .34, {inset = .04})
			cut(g, Kit.poly([[-.26, 0], [.27, -.02], [.25, .13], [-.25, .14]]), "mustard", Vector3(0, 1.72, .02), .46, {inset = .02})
		BITTERS: # paper wrap far too big for the bottle, dice, yellow cap
			var w := cut(b, Kit.poly([[-.55, 0], [.58, 0], [.55, 1.98], [.2, 1.86], [0, 2.02], [-.22, 1.88], [-.57, 2.0]]), ["fff0d0", "d99a5e"], Vector3(0, 0, .2), .1, {inset = .04})
			for d in [-1, 1]:
				Kit.paper(w, Kit.rrect(.38, .38, .06), Kit.INK, Vector3(d * .22, 1.38 + d * .05, .07 + d * .005), {rz = d * .2})
				Kit.paper(w, Kit.ell(.075, .075, 14), "cream", Vector3(d * .22, 1.38 + d * .05, .085))
			Letters.write(w, "Snake", "thorn", .96, .4, "tomato", Vector3(0, .94, .08), {bend = {wave = .16, flare = .2}})
			Letters.write(w, "Eyes", "thorn", .86, .36, "tomato", Vector3(0, .57, .08), {bend = {wave = -.12, flare = .2}})
			Kit.paper(w, Kit.poly([[-.42, .24], [.42, .22], [.42, .34], [-.42, .36]]), "tomato", Vector3(0, 0, .075))
			cut(g, Kit.poly([[-.22, 0], [.23, -.01], [.25, .4], [-.24, .42]]), "zest", Vector3(0, 2.34, 0), .4, {inset = .04})
		MELON: # a wedge of melon hung round the neck, name across the middle bulge
			Kit.paper(b, Kit.poly([[-.6, .7], [.6, .67], [.59, 1.16], [-.59, 1.18]]), "pink", Vector3(0, 0, z))
			Letters.write(b, "Moon", "fat", .92, .27, "cream", Vector3(-.02, 1.05, z + .01), {edge = "b81f55", by = .05, bend = {arch = .03, swell = .2}})
			Letters.write(b, "Melon", "fat", 1.04, .25, "cream", Vector3(0, .8, z + .01), {edge = "b81f55", by = .05, bend = {arch = -.03, swell = .2}})
			var m := cut(g, Kit.bez(-.55, .2, [[-.5, -.5, .5, -.5, .56, .18]]), "leaf", Vector3(.12, 2.0, .3), .1, {rz = -.18, inset = .02})
			Kit.paper(m, Kit.bez(-.44, .16, [[-.4, -.36, .4, -.36, .46, .14]]), "ff5d6c", Vector3(0, 0, .07))
			for x in [-.2, .02, .24]: Kit.paper(m, Kit.ell(.03, .055, 10), Kit.INK, Vector3(x, .02, .08))
			cut(g, Kit.ell(.3, .28), "pink", Vector3(0, 2.8, 0), .36, {inset = .04})
		WHISKEY: # square decanter, diamond label, glass ball
			for d in [-1, 1]: for y in 3: Kit.paper(b, Kit.poly([[0, -.13], [.09, 0], [0, .13], [-.09, 0]]), pair[1], Vector3(d * .69, .4 + y * .32, z))
			# a round badge with the weed rolling through the middle and the name bent round it, top and bottom
			Kit.paper(b, Kit.ell(.66, .64, 40), "7d2410", Vector3(0, .74, z))
			Kit.paper(b, Kit.ell(.6, .58, 40), "cream", Vector3(0, .74, z + .008))
			Kit.paper(b, Kit.ell(.23, .21, 26), "f0941f", Vector3(0, .74, z + .014))
			for i in 3: Kit.paper(b, Kit.arc(.19 - i * .05, .04, i * 1.2, i * 1.2 + 5.2), "7d2410", Vector3(0, .74, z + .02 + i * .003))
			Letters.write(b, "Tumble", "western", 1.0, .32, "a3261f", Vector3(0, 1.07, z + .016), {bend = {arch = .13}})
			Letters.write(b, "Weed", "western", .72, .3, "a3261f", Vector3(0, .41, z + .016), {bend = {arch = -.14}})
			for d in [-1, 1]: Kit.paper(b, Kit.star(5, .07, .03), "a3261f", Vector3(d * .43, .74, z + .016), {rz = PI / 2})
			cut(g, Kit.poly([[-.3, 0], [.31, -.01], [.28, .16], [-.28, .17]]), "deep", Vector3(0, 1.96, .01), .44, {inset = .03})
			cut(g, Kit.ell(.33, .3), ["ffd98a", "d9781c"], Vector3(0, 2.38, 0), .36, {inset = .06})
		WINE: # quiet night label, long red foil
			Kit.paper(b, Kit.poly([[-.44, .35], [.47, .33], [.46, 1.7], [-.43, 1.68]]), "cream", Vector3(0, 0, z))
			Kit.paper(b, Kit.bez(-.32, .82, [[.36, .8], [.35, 1.3], [.34, 1.7, -.3, 1.7, -.31, 1.3]]), "deep", Vector3(0, 0, z + .008))
			Kit.paper(b, Kit.arc(.2, .15, PI * .55, PI * 1.95), "mustard", Vector3(.02, 1.26, z + .016))
			Letters.write(b, "Notte", "deco", .74, .3, "cherry", Vector3(.02, .6, z + .012))
			Kit.paper(b, Kit.rrect(.5, .03, .01), "cherry", Vector3(.02, .41, z + .012))
			cut(g, Kit.poly([[-.2, -1.0], [.21, -1.02], [.2, .1], [-.2, .12]]), "cherry", Vector3(0, 3.42, .02), .46, {inset = .04})
		FIZZ: # wide gold foil, burst label
			var st := PackedVector2Array()
			for i in 24: st.append(Vector2.from_angle(i * TAU / 24) * (.6 if i % 2 else .44))
			Kit.paper(b, st, "mustard", Vector3(.02, .85, z))
			Kit.paper(b, Kit.ell(.42, .42), "tomato", Vector3(.02, .85, z + .008))
			Letters.write(b, "Big", "fat", .56, .3, "cream", Vector3(-.03, 1.02, z + .016), {edge = "7d1420", by = .07, rz = .12})
			Letters.write(b, "Pop", "fat", .78, .36, "ffd84a", Vector3(.05, .72, z + .024), {edge = "7d1420", by = .07, rz = .12, bend = {swell = .35}})
			for q in [[-.3, 1.65, .07], [.18, 1.75, .05], [.05, 1.52, .04]]: Kit.paper(b, Kit.ell(q[2], q[2], 14), light, Vector3(q[0], q[1], z))
			cut(g, Kit.bez(-.42, -1.02, [[-.2, -.9, 0, -1.12, .42, -1.0], [.26, -.6, .24, -.3, .24, 0], [.36, .1], [.36, .5, -.34, .52, -.36, .12], [-.24, 0], [-.24, -.3, -.28, -.6, -.42, -1.02]]), "mustard", Vector3(0, 2.92, .03), .48, {inset = .06})
		AGAVE: # wide flask, agave leaves straight on the glass
			for i in 7:
				var a := (i - 3) * .42
				Kit.paper(b, Kit.bez(-.09, 0, [[-.13, .3, -.03, .5, 0, .66], [.03, .5, .13, .3, .09, 0]]), ["leaf", "olive"][i % 2], Vector3(0, .5, z + .003 * (3 - absi(i - 3))), {rz = -a})
			Kit.paper(b, Kit.poly([[-.8, -.17], [.82, -.2], [.82, .16], [-.8, .19]]), "zest", Vector3(0, .43, z + .02))
			Letters.write(b, "Blue Agave", "script", 1.5, .34, "deep", Vector3(-.01, .43, z + .028))
			cut(g, Kit.poly([[-.22, -.08], [.22, -.08], [.36, .42], [-.34, .45]]), "wood", Vector3(0, 1.86, .01), .42, {inset = .05})
		BEER: # stripes, sun label, crown cap
			Kit.paper(b, Kit.poly([[-.47, .25], [.48, .23], [.48, 1.28], [-.47, 1.3]]), "tomato", Vector3(0, 0, z))
			for i in 9: Kit.paper(b, Kit.poly([[-.03, .2], [.03, .2], [.07, .44], [-.07, .44]]), "mustard", Vector3(0, .86, z + .008), {rz = i * TAU / 9})
			Kit.paper(b, Kit.ell(.2, .2, 20), "mustard", Vector3(0, .86, z + .01))
			Kit.paper(b, Kit.poly([[-.47, .3], [.48, .28], [.48, .72], [-.47, .75]]), "cream", Vector3(0, 0, z + .018))
			Letters.write(b, "Pils", "brush", .74, .36, "tomato", Vector3(0, .55, z + .026), {rz = .12, drop = "ffb81c", by = .02})
			Kit.paper(b, Kit.bez(-.3, .34, [[-.1, .36, .1, .4, .34, .47], [.1, .36, -.1, .31, -.3, .34]]), "tomato", Vector3(0, 0, z + .026))
			Kit.paper(b, Kit.poly([[-.2, 2.1], [.2, 2.08], [.18, 2.4], [-.18, 2.42]]), "cream", Vector3(0, 0, z))
			cut(g, Kit.poly([[-.25, -.02], [-.17, .02], [-.09, -.03], [0, .02], [.09, -.03], [.17, .02], [.26, -.03], [.2, .2], [-.19, .22]]), "mustard", Vector3(0, 2.92, .01), .44, {inset = .03})
	if k == VIOLET: # a flask with a night sky in it
		_clip(b, skin, Kit.poly([[-2, .62], [2, .56], [2, 5], [-2, 5]]), "2a1152", z)
		Kit.paper(b, Kit.arc(.24, .17, PI * .6, PI * 2.0), "zest", Vector3(-.02, 1.02, z + .01))
		for q in [[.24, 1.2, .08], [-.2, 1.36, .06], [.08, 1.56, .07], [.34, .82, .06], [-.42, .8, .07]]: Kit.paper(b, Kit.star(4, q[2] * 1.3, q[2] * .45), "cream", Vector3(q[0], q[1], z + .01))
		Kit.paper(b, Kit.poly([[-.82, .16], [.86, .13], [.76, .52], [-.72, .55]]), "aqua", Vector3(0, 0, z + .012))
		Letters.write(b, "Night Shift", "tall", 1.3, .27, "3d1768", Vector3(.01, .345, z + .02), {bend = {swell = .25}})
		cut(g, Kit.star(5, .38, .19), "zest", Vector3(0, 2.52, 0), .3, {rz = PI / 2, inset = .03})
	Kit.trim(g)
	return g

## Mixers: cream in a dairy bottle, orange in a carton, cola in a ribbed bottle, lime in a squeezy lime
static func mixer(par: Node, pos: Vector3, k: String, s := 1.0) -> Node3D:
	var g := Kit.grp(par, pos.x, pos.y, pos.z)
	g.scale = Vector3.ONE * s
	var z := .25
	match k:
		"cream":
			var b := cut(g, Kit.bez(-.56, 0, [[.58, -.03], [.6, 1.2], [.58, 1.6, .3, 1.7, .28, 2.1], [.34, 2.36], [-.34, 2.38], [-.28, 2.12], [-.3, 1.7, -.58, 1.62, -.6, 1.22]]), ["fffaf0", "e3b78c"], Vector3.ZERO, .42)
			for q in [[-.3, 1.3, .16, .12], [.34, 1.12, .13, .17], [-.34, .2, .14, .1], [.3, .16, .17, .1]]: Kit.paper(b, Kit.ell(q[2], q[3], 14), Kit.INK, Vector3(q[0], q[1], z))
			Kit.paper(b, Kit.poly([[-.52, .4], [.53, .36], [.52, .92], [-.5, .95]]), "2f9bd0", Vector3(0, 0, z + .01))
			Letters.write(b, "Moo", "fat", .92, .42, "fff0d0", Vector3(0, .66, z + .02), {bend = {wave = .1, swell = .3}, drop = "14507a", by = .02})
			cut(g, Kit.poly([[-.4, 0], [.4, -.02], [.36, .24], [-.36, .26]]), "tomato", Vector3(0, 2.34, .01), .44, {inset = .03})
		"orange":
			var b := cut(g, Kit.poly([[-.62, 0], [.64, -.03], [.64, 1.6], [.36, 2.2], [.36, 2.5], [-.38, 2.52], [-.38, 2.22], [-.64, 1.64]]), ["ff8a1f", "b8380c"], Vector3.ZERO, .5)
			z = .29
			Kit.paper(b, Kit.poly([[-.6, 1.58], [.6, 1.54], [.6, 1.64], [-.6, 1.68]]), "fff0d0", Vector3(0, 0, z))
			Kit.paper(b, Kit.ell(.46, .46, 30), "fff0d0", Vector3(0, 1.0, z))
			Kit.paper(b, Kit.ell(.38, .38, 30), "ffb24d", Vector3(0, 1.0, z + .01))
			for i in 8: Kit.paper(b, Kit.poly([[.06, -.02], [.36, -.022], [.36, .022], [.06, .02]]), "fff0d0", Vector3(0, 1.0, z + .02), {rz = i * TAU / 8})
			Letters.write(b, "Sunny", "brush", 1.0, .42, "fff0d0", Vector3(0, .31, z + .02), {bend = {arch = -.05}, drop = "a3300a", by = .03})
		"cola":
			var b := cut(g, Kit.bez(-.46, 0, [[.48, -.02], [.6, .4, .3, .7, .46, 1.1], [.56, 1.5, .24, 1.7, .2, 2.2], [.2, 2.5], [-.2, 2.52], [-.2, 2.22], [-.26, 1.7, -.56, 1.5, -.46, 1.1], [-.3, .7, -.6, .4, -.46, 0]]), ["6e2f17", "33100f"], Vector3.ZERO, .42)
			for x in [-.22, 0, .22]: Kit.paper(b, Kit.poly([[x - .03, .1], [x + .03, .1], [x + .03, .44], [x - .03, .44]]), "9a4a26", Vector3(0, 0, z))
			Kit.paper(b, Kit.poly([[-.5, .6], [.52, .55], [.54, 1.16], [-.5, 1.2]]), "tomato", Vector3(0, 0, z + .01))
			Letters.write(b, "Kick", "block", .8, .42, "fff0d0", Vector3(.01, .88, z + .02), {bend = {rise = .16, flare = .3}, drop = "5c0f0a", by = .03})
			cut(g, Kit.poly([[-.26, -.02], [-.13, .03], [0, -.02], [.13, .03], [.27, -.03], [.21, .2], [-.2, .22]]), "cream", Vector3(0, 2.46, .01), .44, {inset = .03})
		_:
			var b := cut(g, Kit.bez(0, -.02, [[.8, -.02, 1.0, 1.3, .3, 1.66], [.18, 1.9], [-.18, 1.92], [-.3, 1.68], [-1.0, 1.3, -.8, 0, 0, -.02]]), "leaf", Vector3.ZERO, .5)
			z = .29
			for q in [[-.4, 1.2], [.42, 1.24], [-.5, .5], [.48, .42], [.05, 1.42], [-.1, .2]]: Kit.paper(b, Kit.ell(.05, .04, 10), "2b7d3a", Vector3(q[0], q[1], z))
			Kit.paper(b, Kit.poly([[-.66, .56], [.68, .52], [.66, 1.04], [-.64, 1.07]]), "zest", Vector3(0, 0, z + .01))
			Letters.write(b, "Limey", "thorn", 1.12, .36, "1d5a2a", Vector3(0, .8, z + .02), {bend = {swell = .35}})
			cut(g, Kit.poly([[-.2, 0], [.2, -.01], [.12, .42], [-.12, .43]]), "zest", Vector3(0, 1.88, .01), .4, {inset = .03})
	Kit.trim(g)
	return g

## Standing martini glass, cut from paper
static func martini(par: Node, pos: Vector3, s := 1.0, c := "ff9a3a") -> Node3D:
	var g := Kit.grp(par, pos.x, pos.y, pos.z)
	g.scale = Vector3.ONE * s
	Kit.add(g, Kit.lathe([[0, 0], [.95, 0], [.93, .1], [.4, .26], [.12, .4], [0, .4]], 32), "cream")
	cut(g, Kit.poly([[-.09, .3], [.09, .3], [.07, 1.7], [-.07, 1.7]]), "cream", Vector3.ZERO, .16, {inset = .02})
	cut(g, Kit.poly([[-.08, 1.62], [.1, 1.62], [1.52, 3.3], [-1.5, 3.36]]), ["ffe6c2", "c98a5e"], Vector3.ZERO, .3, {inset = .05})
	Kit.paper(g, Kit.poly([[-.04, 1.76], [.06, 1.76], [1.12, 3.02], [-1.12, 3.06]]), c, Vector3(0, 0, .18))
	Kit.paper(g, Kit.poly([[-1.12, 3.06], [1.12, 3.02], [1.03, 2.9], [-1.0, 2.94]]), Color(c).lerp(Color.WHITE, .5), Vector3(0, 0, .19))
	Kit.stick(g, Vector2(-1.3, 3.9), Vector2(.5, 2.4), .035, .035, "ffb81c", .26)
	Kit.paper(g, Kit.ell(.3, .36), "olive", Vector3(.16, 2.66, .31), {rz = .5})
	Kit.paper(g, Kit.ell(.1, .08), "tomato", Vector3(-.02, 2.86, .32), {rz = .5})
	return g

static func ice_bucket(par: Node, pos: Vector3, s := 1.0) -> Node3D:
	var g := Kit.grp(par, pos.x, pos.y, pos.z)
	g.scale = Vector3.ONE * s
	for q in [[-.6, 1.85, -.1, .25], [.55, 1.95, -.12, -.2], [-.05, 2.25, -.2, .6]]:
		var i := cut(g, Kit.poly([[-.5, -.5], [.48, -.54], [.54, .46], [-.46, .52]]), "ice", Vector3(q[0], q[1], q[2]), .5, {rz = q[3]})
		Kit.paper(i, Kit.poly([[-.36, .36], [0, .34], [-.32, -.02]]), "ffffff", Vector3(0, 0, .28))
	cut(g, Kit.bez(-.95, 0, [[.98, -.04], [1.32, 1.8], [-1.28, 1.86]]), ["7fe3d4", "158a9a"], Vector3(0, 0, .15), .9, {inset = .1})
	cut(g, Kit.poly([[-1.42, 1.72], [1.46, 1.66], [1.48, 1.92], [-1.42, 2.0]]), "cream", Vector3(0, 0, .2), 1.0, {inset = .04})
	Kit.paper(g, Kit.star(6, .46, .2), "cream", Vector3(.02, .9, .63))
	for d in [-1, 1]: cut(g, Kit.arc(.42, .16, -PI / 2, PI / 2) if d > 0 else Kit.arc(.42, .16, PI / 2, PI * 1.5), "mustard", Vector3(d * 1.2, 1.3, .1), .2, {inset = .02})
	return g

static func till(par: Node, pos: Vector3, s := 1.0, say := "Tips") -> Node3D:
	var g := Kit.grp(par, pos.x, pos.y, pos.z)
	g.scale = Vector3.ONE * s
	cut(g, Kit.poly([[-1.1, 2.1], [1.0, 2.16], [.96, 3.0], [-1.04, 2.94]]), "cream", Vector3(0, 0, -.1), .4, {rz = .03})
	g.set_meta("sign", Kit.text3(g, say, .62, Kit.INK, Vector3(-.06, 2.58, .16)))
	cut(g, Kit.bez(-1.5, 0, [[1.55, -.03], [1.6, .75], [1.3, 1.2, 1.2, 1.7, 1.0, 2.3], [-.95, 2.3], [-1.1, 1.7, -1.3, 1.1, -1.58, .8]]), "tomato", Vector3.ZERO, .9, {inset = .1})
	Kit.paper(g, Kit.poly([[-1.36, .16], [1.38, .13], [1.4, .62], [-1.38, .64]]), Kit.C.tomato[1], Vector3(0, 0, .49))
	Kit.paper(g, Kit.poly([[-.3, .34], [.3, .33], [.3, .43], [-.3, .44]]), "mustard", Vector3(0, 0, .5))
	for y in 3: for x in 5 - y % 2: Kit.paper(g, Kit.ell(.13, .12, 16), ["cream", "mustard", "aqua"][y], Vector3((x - (4 - y % 2) / 2.0) * .38, .95 + y * .4, .5))
	cut(g, Kit.bez(-.07, 0, [[.07, 0], [.12, .8], [.34, .9, .3, 1.3, 0, 1.3], [-.26, 1.28, -.24, .9, -.04, .8]]), "mustard", Vector3(1.5, .9, 0), .2, {rz = -.35, inset = .03})
	return g

static func beer_tap(par: Node, pos: Vector3, reach: float, s := 1.0) -> Node3D:
	var g := Kit.grp(par, pos.x, pos.y, pos.z)
	g.scale = Vector3.ONE * s
	Kit.add(g, Kit.lathe([[0, 0], [1.5, 0], [1.5, .1], [1.36, .26], [0, .26]], 44), "orange")
	Kit.add(g, Kit.lathe([[1.12, .275], [0, .275]], 40), Kit.flat("7a2412"), Vector3.ZERO, 1.0, {line = 0.0})
	for i in 6: Kit.add(g, Kit.lathe([[0, 0], [.1, 0], [.08, .07], [0, .07]], 10), Kit.flat("fff0d0"), Vector3(cos(i * TAU / 6 + .3) * 1.24, .26, sin(i * TAU / 6 + .3) * 1.24), 1.0, {line = .0016})
	# the collar the neck drops into, with a dark mouth round it
	Kit.add(g, Kit.lathe([[0, .26], [.98, .26], [.98, .42], [.8, .56], [.74, .86], [.86, .96], [.86, 1.16], [0, 1.16]], 40), "mustard")
	Kit.add(g, Kit.lathe([[.73, 1.175], [0, 1.175]], 36), Kit.flat("4a1226"), Vector3.ZERO, 1.0, {line = 0.0})
	# a tall lazy S of a neck
	cut(g, Kit.bez(-.5, .1, [[.5, .1], [.42, 1.6, .34, 2.4, .5, 2.9], [.7, 3.3, 1.2, 3.35, reach - .4, 3.3], [reach + .28, 3.3], [reach + .24, 3.95], [1.6, 4.0], [.6, 4.3, -.1, 4.0, -.3, 3.1], [-.45, 2.2, -.4, 1.2, -.5, .1]]), "mustard", Vector3.ZERO, .6, {inset = .1})
	cut(g, Kit.poly([[-.26, -.75], [.24, -.77], [.32, .1], [-.32, .12]]), "cream", Vector3(reach, 3.3, .03), .5, {inset = .04})
	cut(g, Kit.bez(-.12, 0, [[.13, 0], [.42, 1.5], [.5, 1.9, -.34, 1.95, -.34, 1.55]]), "tomato", Vector3(reach - .75, 3.85, .02), .36, {rz = .14, inset = .05})
	return g

static func jukebox(par: Node, pos: Vector3, s := 1.0) -> Node3D:
	var g := Kit.grp(par, pos.x, pos.y, pos.z)
	g.scale = Vector3.ONE * s
	# an arch of a given half width, foot and crown
	var arch := func(w: float, y: float, h: float) -> PackedVector2Array: return Kit.bez(-w, y, [[w, y], [w, h - w * 1.05], [w, h, -w, h, -w, h - w * 1.05]])
	# a plinth on two stub feet
	for d in [-1, 1]: cut(g, Kit.poly([[-.3, 0], [.3, 0], [.38, .3], [-.38, .3]]), "wood", Vector3(d * 1.25, 0, 0), 1.0, {inset = .04})
	cut(g, Kit.rrect(3.9, .42, .12), "mustard", Vector3(0, .42, .06), 1.1, {inset = .05})
	cut(g, arch.call(1.82, .55, 5.35), "tomato", Vector3.ZERO, 1.0, {inset = .1})
	# the glowing tubes: three bands bent over the top, with bubbles going up them
	for q in [[1.6, 5.12, "12102a"], [1.55, 5.07, "ffb81c"], [1.36, 4.84, "ff6a13"], [1.17, 4.62, "12102a"], [1.12, 4.57, "0b4a58"]]: Kit.paper(g, arch.call(q[0], .85, q[1]), q[2], Vector3(0, 0, .52 + (1.6 - q[0]) * .05))
	for d in [-1, 1]:
		for y in 5: Kit.paper(g, Kit.ell(.055 + .02 * (y % 2), .055 + .02 * (y % 2), 12), "fff3c0", Vector3(d * (1.46 + .03 * (y % 2)), 1.15 + y * .52, .56))
		# ribs across the tubes, like a car's grille
		for y in [.98, 2.55]: Kit.paper(g, Kit.rrect(.46, .1, .04), "fff0d0", Vector3(d * 1.36, y, .565))
	# the crown: a starburst where the badge goes
	Kit.paper(g, Lounge._burst(8, .52, .15), Kit.INK, Vector3(0, 4.86, .57))
	Kit.paper(g, Lounge._burst(8, .43, .12), "fff0d0", Vector3(0, 4.86, .58))
	Kit.paper(g, Kit.ell(.12, .12, 16), "f03a22", Vector3(0, 4.86, .59))
	# the window: a record on its deck, and the arm
	Kit.paper(g, Kit.ell(.78, .78, 40), Kit.INK, Vector3(0, 3.38, .57))
	for r in [.66, .54, .43]: Kit.paper(g, Kit.arc(r, .025, .2, 1.4), "6a5a7a", Vector3(0, 3.38, .575))
	for r in [.66, .54, .43]: Kit.paper(g, Kit.arc(r, .025, 3.4, 4.5), "6a5a7a", Vector3(0, 3.38, .575))
	Kit.paper(g, Kit.ell(.29, .29, 28), "ff6a13", Vector3(0, 3.38, .58))
	Kit.paper(g, Kit.ell(.05, .05, 12), "fff0d0", Vector3(0, 3.38, .59))
	Kit.stick(g, Vector2(.86, 3.9), Vector2(.5, 3.05), .045, .035, "fff0d0", .6)
	Kit.paper(g, Kit.ell(.1, .1, 14), "ffb81c", Vector3(.86, 3.9, .64))
	# song titles in two columns over a row of buttons
	Kit.paper(g, Kit.rrect(1.96, .66, .08), "fff0d0", Vector3(0, 2.2, .57))
	for x in [-1, 1]: for y in 3:
		Kit.paper(g, Kit.rrect(.66, .07, .03), "8f1030", Vector3(x * .5 + .06, 2.4 - y * .19, .58))
		Kit.paper(g, Kit.ell(.045, .045, 10), "0fa39a", Vector3(x * .5 - .38, 2.4 - y * .19, .58))
	for i in 7: Kit.paper(g, Kit.rrect(.18, .15, .04), ["f03a22", "fff0d0"][i % 2], Vector3(-.84 + i * .28, 1.7, .575))
	# the speaker cloth, with rays fanning up from the foot
	Kit.paper(g, Kit.rrect(1.96, .62, .08), "8f1030", Vector3(0, 1.2, .575))
	for i in 7:
		var a := PI * (.14 + i * .12)
		var v := Vector2.from_angle(a)
		var l := minf(.92 / maxf(.01, absf(v.x)), .56 / maxf(.01, v.y))
		Kit.stick(g, Vector2(0, .92) + v * .16, Vector2(0, .92) + v * l, .03, .055, "ffb81c", .58)
	Kit.paper(g, Kit.bez(-.18, .9, [[.18, .9], [.18, 1.12, -.18, 1.12, -.18, .9]]), "fff0d0", Vector3(0, 0, .64))
	return g

static func nuts(par: Node, pos: Vector3, s := 1.0) -> Node3D:
	var g := Kit.grp(par, pos.x, pos.y, pos.z)
	g.scale = Vector3.ONE * s
	for i in 7: cut(g, Kit.bez(-.3, 0, [[-.3, .26, -.06, .2, 0, .12], [.08, .24, .34, .22, .32, -.02], [.3, -.26, .06, -.18, 0, -.1], [-.08, -.22, -.3, -.2, -.3, 0]]), "cork", Vector3(-.75 + (i % 4) * .5, .95 + (i / 4) * .26, -.06 * (i / 4)), .24, {rz = i * 1.3, inset = .03})
	cut(g, Kit.bez(-1.25, .92, [[-1.1, .2, -.7, .02, -.5, 0], [.52, -.02], [.76, .06, 1.12, .3, 1.28, .88]]), "pink", Vector3(0, 0, .15), .8, {inset = .08})
	for x in 4: Kit.paper(g, Kit.poly([[-.12, 0], [0, .17], [.12, 0], [0, -.17]]), "cream", Vector3(-.66 + x * .44, .52, .57))
	return g

static func shaker(par: Node, pos: Vector3, s := 1.0) -> Node3D:
	var g := Kit.grp(par, pos.x, pos.y, pos.z)
	g.scale = Vector3.ONE * s
	cut(g, Kit.poly([[-.24, 1.84], [.25, 1.82], [.2, 2.26], [-.2, 2.28]]), "mustard", Vector3.ZERO, .3, {inset = .04})
	cut(g, Kit.bez(-.64, 1.22, [[.64, 1.2], [.6, 1.62, .34, 1.66, .28, 1.9], [-.28, 1.92], [-.36, 1.66, -.62, 1.62, -.64, 1.22]]), "cream", Vector3.ZERO, .5, {inset = .06})
	cut(g, Kit.poly([[-.46, 0], [.48, -.02], [.7, 1.26], [-.68, 1.3]]), "mustard", Vector3(0, 0, .03), .56, {inset = .08})
	Kit.paper(g, Kit.star(5, .34, .15), "cream", Vector3(0, .66, .33), {rz = PI / 2})
	Kit.bake(g)
	return g


## A streak of light on something round. It lies on the curve, so it stays on the glass whichever way the glass turns.
## prof: [radius, height] from the bottom up. at: which way it faces, a quarter turn is the front.
static func gleam(par: Node, prof: Array, c, at: float, wide: float) -> void:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var idx := PackedInt32Array()
	for q in prof: for i in 5:
		var a := at + wide * (i / 4.0 - .5)
		v.append(Vector3(cos(a) * q[0], q[1], sin(a) * q[0]))
		n.append(Vector3(cos(a), 0, sin(a)))
	for k in prof.size() - 1: for i in 4:
		var o := k * 5 + i
		idx.append_array([o, o + 1, o + 5, o + 1, o + 6, o + 5])
	Kit.add(par, Kit._mesh(v, n, idx), Kit.flat(c), Vector3.ZERO, 1.0, {line = 0.0})

## A shot glass: a thick clear foot, the drink, and a clear rim. Half as wide at the foot as you would expect to trust.
static func shot(par: Node, c, base := .44, top := .6, h := 1.1) -> Node3D:
	var n := Kit.grp(par)
	var w := func(k: float) -> float: return lerpf(base, top, k)
	Kit.add(n, Kit.lathe([[0, 0], [base, 0], [top, h], [top - .07, h], [w.call(.8) - .07, h * .8], [0, h * .8]], 32), Kit.flat("dff4f2"), Vector3.ZERO, 1.0, {line = .003})
	Kit.add(n, Kit.lathe([[0, h * .03], [w.call(.03) + .006, h * .03], [w.call(.17) + .006, h * .17], [0, h * .17]], 32), Kit.flat("9fd6da"), Vector3.ZERO, 1.0, {line = 0.0})
	Kit.add(n, Kit.lathe([[0, h * .24], [w.call(.24) + .008, h * .24], [w.call(.8) + .008, h * .8], [0, h * .8]], 32), Kit.flat(c), Vector3.ZERO, 1.0, {line = 0.0})
	Kit.add(n, Kit.lathe([[0, h * .815], [w.call(.8) - .08, h * .815]], 32), Kit.flat(Kit.col(c).lightened(.25)), Vector3.ZERO, 1.0, {line = 0.0})
	gleam(n, [[w.call(.3) + .012, h * .3], [w.call(.74) + .012, h * .74]], Kit.col(c).lightened(.45), 1.98, .3)
	Kit.bake(n)
	return n

## A red party cup. Stands on its foot at the origin; about one unit tall. The drink sits at `full`, from 0 to 1.
static func party_cup(par: Node, pos: Vector3, s := 1.0, c := "tomato", full := .6, drink := "ffb81c") -> Node3D:
	var n := Kit.grp(par, pos.x, pos.y, pos.z)
	n.scale = Vector3.ONE * s
	var b := Kit.grp(n)
	Kit.add(b, Kit.lathe([[0, 0], [.33, 0], [.355, .3], [.385, .31], [.42, .62], [.45, .63], [.5, 1.0], [.44, 1.0], [.36, .4], [0, .4]], 28, false,
		[[0, 0], [.33, 0], [.355, .3], [.385, .31], [.42, .62], [.45, .63], [.5, .95], [.535, .965], [.535, 1.015], [.5, 1.03], [0, 1.03]]), c, Vector3.ZERO, 1.0, {line = .003})
	Kit.add(b, Kit.lathe([[.5, .95], [.535, .965], [.535, 1.015], [.5, 1.03], [.45, 1.01]], 28), "cream", Vector3.ZERO, 1.0, {line = 0.0})
	if full > 0: Kit.add(b, Kit.lathe([[lerpf(.34, .46, full), lerpf(.4, .95, full)], [0, lerpf(.4, .95, full)]], 28), Kit.flat(drink), Vector3.ZERO, 1.0, {line = 0.0})
	Kit.bake(b)
	return n
