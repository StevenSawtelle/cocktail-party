class_name Garnish extends Node3D
## The cast: thick paper cut-outs in the manner of 1962 cartoons. Lopsided shapes, small
## close-set eyes, needle limbs, and a printed colour that never quite meets its outline.

## n name, c colour, drink [light, dark, surface], eyes [x,y,size, x,y,size], mouth, hip, leg, sho [left x, right x, y]
const CAST := [
	{n = "Olive", c = "olive", drink = ["d3ec4f", "9dbb3a", "eef7ad"], eyes = [-.02, .3, .17, .27, .36, .13], mouth = [.2, -.18], hip = -.98, leg = .95, sho = [-.6, .6, -.1], line = "Dry. Very dry."},
	{n = "Cherry", c = "cherry", drink = ["f0506e", "bd2f52", "f9a9b4"], eyes = [-.2, .06, .15, .24, .1, .18], mouth = [.12, -.36], hip = -.66, leg = 1.15, sho = [-.84, .88, -.05], line = "Sweet, until the bill comes."},
	{n = "Zest", c = "zest", drink = ["ffdd45", "e6ab2b", "fff0a6"], eyes = [.02, .12, .19, .36, .17, .14], mouth = [.26, -.3], hip = -.6, leg = 1.05, sho = [-.8, .72, -.15], line = "Has a twist for every story."},
	{n = "Cubes", c = "ice", drink = ["6fe6dc", "3db4b8", "c4f7f0"], eyes = [-.1, .2, .15, .32, .2, .15], mouth = [.24, -.28], hip = -.72, leg = .9, sho = [-.7, .66, -.05], line = "Cool under pressure. Melts at ten."},
	{n = "Brolly", c = "pink", drink = ["ff8fb4", "d9527f", "ffd0de"], eyes = [-.14, .38, .16, .22, .42, .13], mouth = [.08, .08], hip = -1.0, leg = .8, sho = [-.0, .04, -.55], line = "Dresses for weather it never gets."},
	{n = "Slice", c = "peel", drink = ["ff9a3a", "d9641c", "ffce8d"], eyes = [-.16, .16, .18, .26, .2, .14], mouth = [.1, -.22], hip = -.42, leg = 1.2, sho = [-.94, .96, -.1], line = "Half the fruit, twice the talk."},
	{n = "Bramble", c = "berry", drink = ["a56be0", "6f3cab", "d9bcf5"], eyes = [-.16, .1, .14, .2, .12, .2], mouth = [.06, -.3], hip = -.78, leg = 1.0, sho = [-.8, .8, -.1], line = "Read one poem. Mentions it."},
	{n = "Corky", c = "cork", drink = ["f6d9a0", "cf9f57", "fff1cf"], eyes = [-.2, .46, .13, .18, .48, .17], mouth = [.06, .0], hip = -.94, leg = .75, sho = [-.44, .44, -.4], line = "Always the first to leave the bottle."},
	{n = "Juniper", c = "juniper", drink = ["86aef8", "4a6fd6", "c8dafd"], eyes = [-.14, .1, .17, .25, .14, .15], mouth = [.1, -.3], hip = -.72, leg = 1.0, sho = [-.86, .86, -.1], line = "Gin's best friend. Will tell you so."},
	{n = "Bean", c = "bean", drink = ["a06a48", "5a2f20", "ecd2b0"], eyes = [-.3, .22, .15, .08, .3, .19], mouth = [-.08, -.2], hip = -.86, leg = .95, sho = [-.72, .7, -.1], line = "Has not slept since Tuesday."},
	{n = "Eggsy", c = "egg", drink = ["ffe08a", "f0b13c", "fff6da"], eyes = [-.16, .22, .15, .2, .25, .17], mouth = [.06, -.1], hip = -.92, leg = .85, sho = [-.72, .74, -.25], line = "Lives in a jar. Loves the view."},
	{n = "Pepper", c = "jade", drink = ["6fe0a8", "1fa56f", "c6f7de"], eyes = [-.2, .4, .16, .12, .44, .13], mouth = [0.0, .02], hip = -1.0, leg = .85, sho = [-.6, .5, -.05], line = "Mild, they said. They were wrong."},
]

var ch := 0
var mood := "idle"   ## idle, happy, sad
var pouring := false
var alert := 0.0     ## 1 looks up and to the right, at the glass
var fill := 0.0
var hop := 0.0
var walk := false
var air := false     ## arms up, mid jump
var punch := false   ## both arms out, pushing
var aim := Vector2.ZERO   ## which way they push: x to the right, y towards you. Nowhere in particular is both ways
var sho := []        ## where the arms hang from
var dizzy := false
var pose := 0        ## a dance move to hold: 1 left, 2 right, 3 up, 4 down
var face := .1       ## which way it turns, for games you can walk round in
static var shade := true
static var backs := false     ## print hats on the back too, for games that see you from behind
var sq := 0.0
var sqv := 0.0
var t := 0.0
var joy := 0.0        ## how far into a dance, 0 to 1, so it swells and settles
var stride := 0.0     ## the same for walking
var blue := 0.0       ## and for sadness
var beat := 0.0
var B: Node3D
var L: Node3D
var legs := []
var by := 0.0
var eyes := []
var arms := []
var smile: Node3D
var frown: Node3D
var oh: Node3D
var grin: Node3D
var lk := 0.0
var skin: PackedVector2Array   ## the body just inside its outline

static func make(par: Node, i: int, pos := Vector3.ZERO, s := .92) -> Garnish:
	var g := Garnish.new()
	g.ch = i
	par.add_child(g)
	g.position = pos
	g.scale = Vector3.ONE * s
	g.build()
	g.t = i * 1.7
	g.beat = i * 1.7
	return g

static func body_of(i: int) -> PackedVector2Array:
	match i:
		0: return Kit.bez(.04, -1.05, [[.62, -1.05, .76, -.25, .56, .35], [.4, .85, -.02, 1.12, -.36, .88], [-.84, .5, -.66, -1.05, .04, -1.05]])
		1: return Kit.bez(.05, -.74, [[.72, -.76, 1.02, -.1, .82, .34], [.62, .76, .2, .66, .08, .42], [-.12, .8, -.68, .74, -.82, .24], [-.96, -.28, -.58, -.72, .05, -.74]])
		2: return Kit.bez(-1.2, -.14, [[-.82, -.1, -.66, .62, .04, .66], [.6, .68, .72, .3, 1.22, .3], [.84, .02, .66, -.68, -.02, -.68], [-.6, -.68, -.8, -.22, -1.2, -.14]])
		3: return Kit.bez(-.78, -.72, [[.56, -.84], [.74, .62], [-.6, .84]])
		4: return Kit.bez(-1.2, -.34, [[-1.0, .5, -.5, .84, .1, .94], [.7, .76, 1.14, .4, 1.22, -.24], [1.04, -.02, .64, -.04, .46, -.36], [.24, -.12, -.16, -.12, -.36, -.42], [-.62, -.16, -1.0, -.12, -1.2, -.34]])
		5: return Kit.bez(-1.1, -.5, [[-1.12, .34, -.62, .86, .06, .84], [.74, .8, 1.14, .3, 1.08, -.4]])
		6:
			var p := PackedVector2Array()
			for k in 72:
				var a := k * TAU / 72
				p.append(Vector2(cos(a) * .88, sin(a) * .84) * (.88 + .13 * absf(sin(a * 4.5 + .4))))
			return p
		8: return Kit.bez(0, -.84, [[.6, -.86, .98, -.42, .92, .06], [.86, .6, .5, .8, .02, .8], [-.52, .82, -.9, .52, -.93, .0], [-.94, -.5, -.6, -.82, 0, -.84]])
		9: return Kit.bez(.18, -.98, [[.78, -.9, .92, -.2, .74, .34], [.58, .86, .12, 1.08, -.26, .98], [-.82, .84, -.94, .2, -.78, -.32], [-.62, -.8, -.24, -1.04, .18, -.98]])
		10: return Kit.bez(.02, -1.0, [[.66, -1.0, .92, -.5, .82, -.02], [.7, .62, .38, 1.02, .02, 1.02], [-.36, 1.02, -.72, .58, -.8, -.06], [-.88, -.56, -.62, -1.0, .02, -1.0]])
		11: return Kit.bez(-.5, .92, [[-.9, .5, -.74, -.1, -.5, -.5], [-.3, -.86, .1, -1.12, .66, -1.2], [.4, -.86, .44, -.6, .5, -.1], [.56, .36, .5, .84, .22, .98], [0, 1.08, -.3, 1.08, -.5, .92]])
	return Kit.bez(-.66, -.98, [[-.3, -1.08, .34, -1.06, .7, -.9], [.6, -.6, .4, -.42, .42, -.16], [.74, -.12, 1.02, .12, .96, .5], [.88, .98, .4, 1.14, .02, 1.12], [-.5, 1.1, -.94, .84, -.94, .4], [-.92, .08, -.7, -.14, -.42, -.18], [-.38, -.46, -.58, -.7, -.66, -.98]])

func build() -> void:
	var d: Dictionary = CAST[ch]
	var c: String = d.c
	var z := .22
	by = d.leg - d.hip
	B = Kit.grp(self, 0, by, 0)
	if shade: Kit.add(self, Kit.lathe([[1, 0], [0, 0]], 32), Kit.flat(Kit.INK, .3), Vector3(.35, .015, -.1), Vector3(.85, 1, .32), {line = 0.0})
	# behind the body
	match ch:
		0:
			# a cocktail stick, stuck in the pimento and stopping there
			Kit.stick(B, Vector2(-.98, 1.4), Vector2(-.2, .8), .062, .062, Kit.INK, .24)
			Kit.stick(B, Vector2(-.98, 1.4), Vector2(-.2, .8), .036, .036, "ffb81c", .3)
			Kit.add(B, Kit.ball(), "orange", Vector3(-.98, 1.4, .27), .15)
		1:
			Kit.add(B, Kit.extrude(Kit.bez(0, .3, [[.02, 1.1, .3, 1.55, .78, 1.78], [.86, 1.66], [.42, 1.42, .16, 1, .14, .3]]), .1), "wood", Vector3(0, 0, -.1))
			Kit.add(B, Kit.extrude(Kit.bez(.74, 1.7, [[.98, 2.12, 1.5, 2.02, 1.82, 1.62], [1.42, 1.44, 1, 1.4, .74, 1.7]]), .1), "leaf", Vector3(0, 0, .06))
		4:
			Kit.add(B, Kit.extrude(Kit.poly([[-.1, -1.14], [.13, -1.12], [.12, .5], [-.08, .5]]), .12), "wood", Vector3(0, 0, .1))
			Kit.add(B, Kit.ball(), "mustard", Vector3(.1, 1.02, 0), .13)
		6:
			Kit.add(B, Kit.extrude(Kit.bez(-.06, .7, [[-.08, 1.0, -.02, 1.18, .1, 1.32], [.24, 1.26], [.12, 1.1, .08, .95, .1, .7]]), .12), "wood", Vector3(0, 0, -.02))
		8:
			Kit.stick(B, Vector2(-.95, 1.2), Vector2(-.3, .5), .035, .035, "wood", -.02)
			for q in [[-.72, .98, .5], [-.95, 1.22, 1.1], [-.6, .86, -.5]]: Kit.add(B, Kit.extrude(Kit.bez(0, 0, [[.1, .2, .1, .44, 0, .6], [-.1, .44, -.1, .2, 0, 0]]), .08), "leaf", Vector3(q[0], q[1], -.06), 1.0, {rz = q[2]})
		11: Kit.add(B, Kit.extrude(Kit.bez(-.2, .9, [[-.2, 1.2, -.34, 1.34, -.52, 1.42], [-.4, 1.56], [-.1, 1.46, .06, 1.24, .06, .9]]), .14), "leaf", Vector3(0, 0, -.07))
	# body: shadow colour in full, main colour printed slightly up and to the left
	var body := body_of(ch)
	Kit.add(B, Kit.extrude(body, .42), Kit.flat(Kit.C[c][1]), Vector3.ZERO, 1.0, {line = .0027})
	# the printed colour is trimmed so it never spills over the outline
	var inner := PackedVector2Array()
	for q in body: inner.append(q * .9 + Vector2(-.075, .055))
	var trim := Geometry2D.offset_polygon(body, -.035)
	skin = trim[0] if trim else body
	for q in Geometry2D.intersect_polygons(inner, skin):
		Kit.paper(B, q, c, Vector3(0, 0, z))
		Kit.paper(B, q, c, Vector3(0, 0, -z))
	match ch:
		0:
			_on(Kit.ell(.17, .12), "8f1030", .008, Vector2(-.19, .77), .5)
			_on(Kit.ell(.14, .09), "tomato", .012, Vector2(-.2, .78), .5)
			_on(Kit.poly([[-.1, -.4], [.12, -.38], [.07, -.5], [-.05, -.51]]), Kit.INK, .03)
			_on(Kit.poly([[-.04, -.5], [.06, -.49], [.14, -.78], [.03, -.88], [-.09, -.79]]), Kit.INK, .03)
		2:
			var h := Kit.grp(B, 0, .6, .05)
			h.rotation.z = .16
			_hat(h, Kit.poly([[-.62, -.03], [.7, -.03], [.62, .09], [-.56, .09]]), "teal", .2)
			_hat(h, Kit.poly([[-.36, .08], [.4, .08], [.3, .52], [.06, .44], [-.24, .56]]), "teal", .19)
			Kit.paper(h, Kit.poly([[-.35, .12], [.39, .12], [.37, .22], [-.33, .22]]), "orange", Vector3(0, 0, .27))
		3:
			Kit.paper(B, Kit.poly([[-.68, .7], [-.1, .66], [-.62, .04]]), "ffffff", Vector3(0, 0, z + .01))
			for s in [-1, 1]: Kit.paper(B, Kit.poly([[0, 0], [s * .26, .14], [s * .26, -.14]]), "orange", Vector3(.12, -.6, z + .04))
		4:
			Kit.paper(B, Kit.bez(-.02, .84, [[-.5, .62, -.72, .3, -.78, -.12], [-.62, -.16], [-.5, -.24], [-.46, .2, -.3, .55, -.02, .84]]), "cream", Vector3(0, 0, z + .01))
			Kit.paper(B, Kit.bez(.08, .84, [[.46, .55, .66, .2, .66, -.08], [.8, -.05], [.94, -.05], [.86, .3, .6, .65, .08, .84]]), "cream", Vector3(0, 0, z + .01))
			for s in [-1, 1]: Kit.paper(B, Kit.poly([[0, 0], [s * .24, .13], [s * .24, -.13]]), "mustard", Vector3(.02, -.5, .19))
		5:
			Kit.paper(B, body, "cream", Vector3(-.03, .03, z + .01), {s = .8})
			Kit.paper(B, body, "ffb24d", Vector3(-.02, .02, z + .02), {s = .72})
			# segments, soft enough to stay behind the face
			for a in [2.62, 2.09, 1.57, 1.05, .52]:
				var v := Vector2.from_angle(a)
				var w := v.orthogonal() * .02
				_on(PackedVector2Array([v * .1 - w * .5, v * .1 + w * .5, v * .82 + w, v * .82 - w]), "ffc87a", .025, Vector2(-.02, -.36))
			# a paper party hat
			var h := Kit.grp(B, -.34, .72, .05)
			h.rotation.z = .3
			_hat(h, Kit.poly([[-.36, -.06], [.36, -.06], [.03, .78], [-.03, .78]]), "teal", .2)
			Kit.paper(h, Kit.poly([[-.3, .1], [.3, .1], [.235, .27], [-.235, .27]]), "ffb81c", Vector3(0, 0, .21))
			Kit.paper(h, Kit.poly([[-.17, .43], [.17, .43], [.115, .57], [-.115, .57]]), "fff0d0", Vector3(0, 0, .21))
			Kit.add(h, Kit.ball(), "tomato", Vector3(0, .82, .05), .14)
		6:
			for q in [[-.52, .34], [.5, .42], [-.58, -.16], [.56, -.2], [-.24, -.56], [.34, -.56]]:
				_on(Kit.arc(.17, .07, 1.7, 3.6), "b98ae6", .01, Vector2(q[0], q[1]))
			# leaves worn like a bad haircut, all of them on show
			var top_ := Kit.bez(-.78, .52, [[-.6, .76], [-.72, 1.06], [-.42, .92], [-.22, 1.2], [.0, .94], [.3, 1.14], [.36, .88], [.74, .92], [.56, .7], [.72, .46], [.36, .58], [.12, .42], [-.1, .6], [-.42, .44], [-.5, .6]])
			Kit.add(B, Kit.extrude(top_, .5), Kit.flat("2b7d3a"), Vector3(0, .06, 0), 1.0, {line = .0024})
			for q in Geometry2D.offset_polygon(top_, -.045): Kit.paper(B, q, "4fae3d", Vector3(-.015, .075, z + .045))
		7:
			for q in [[-.2, -.5, .045], [.16, -.4, .035], [-.3, -.82, .05], [.3, -.8, .04], [.04, -.68, .03]]:
				_on(Kit.ell(q[2], q[2] * .8, 12), "9c5628", .01, Vector2(q[0], q[1]))
			# a collar, where the wire used to hold on
			_on(Kit.poly([[-1, -.1], [1, -.08], [1, -.24], [-1, -.26]]), "8f1030", .02)
			_on(Kit.poly([[-1, -.1], [1, -.08], [1, -.13], [-1, -.15]]), "c9234a", .024)
			var cap := Kit.grp(B, 0, .95, .0)
			cap.rotation.z = -.07
			_hat(cap, Kit.bez(-.62, -.06, [[.62, -.06], [.56, .14], [.3, .34, -.3, .34, -.56, .14]]), "tomato", .26)
			Kit.paper(cap, Kit.star(5, .13, .055), "cream", Vector3(0, .09, .27), {rz = PI / 2})
			for s in [-1, 1]: Kit.paper(B, Kit.bez(0, 0, [[s * .12, .1, s * .26, .06, s * .4, .1], [s * .3, -.12, s * .1, -.14, 0, -.03]]), Kit.INK, Vector3(.06, .2, z + .1))
		8:
			# a bow at the foot of the sprig
			var h := Kit.grp(B, -.3, .74, .1)
			h.rotation.z = .3
			_hat(h, Kit.bez(0, .06, [[.14, .2, .3, .27, .4, .22], [.44, .1, .44, -.1, .4, -.2], [.3, -.25, .14, -.18, 0, -.06], [-.14, -.18, -.3, -.25, -.4, -.2], [-.44, -.1, -.44, .1, -.4, .22], [-.3, .27, -.14, .2, 0, .06]]), "mustard", .2)
			Kit.paper(h, Kit.ell(.15, .16, 20), Kit.INK, Vector3(0, 0, .21))
			Kit.paper(h, Kit.ell(.105, .115, 20), "fff0d0", Vector3(0, 0, .22))
			_on(Kit.arc(.62, .1, 2.0, 2.9), "a8c4ff", .01, Vector2(-.08, .06))
		9:
			# one clean crease, thick in the middle
			var mid := Kit.bez(.02, 1.1, [[.5, .8, .74, .45, .52, .02], [.36, -.3, .34, -.62, .5, -1.1]])
			var l_ := PackedVector2Array()
			var r_ := PackedVector2Array()
			for i in mid.size():
				var w := .03 + .055 * sin(PI * i / (mid.size() - 1.0))
				l_.append(mid[i] - Vector2(w, 0))
				r_.append(mid[i] + Vector2(w, 0))
			r_.reverse()
			_on(l_ + r_, "3a1a14", .01)
			var h := Kit.grp(B, -.24, .92, .05)
			h.rotation.z = .22
			_hat(h, Kit.bez(-.72, -.02, [[-.66, .34, -.1, .44, .34, .3], [.62, .2, .6, .0, .44, -.06], [.1, -.12, -.4, -.12, -.72, -.02]]), "tomato", .24)
			Kit.stick(h, Vector2(-.02, .32), Vector2(.02, .5), .035, .03)
		10:
			Kit.paper(B, Kit.ell(.42, .34), "ffb81c", Vector3(.02, -.56, z + .01))
			Kit.paper(B, Kit.ell(.12, .08), "fff0a6", Vector3(-.12, -.46, z + .02))
			var h := Kit.grp(B, .02, .78, .05)
			h.rotation.z = -.08
			# a brim curling up at both ends, and one smooth crown sitting on it
			_hat(h, Kit.bez(-.44, .02, [[-.42, .42, -.34, .6, -.16, .6], [-.06, .6, -.04, .53, .04, .53], [.12, .53, .14, .6, .22, .58], [.36, .56, .42, .38, .44, .02]]), "orange", .24)
			Kit.paper(h, Kit.poly([[-.44, .02], [.44, .02], [.435, .19], [-.435, .19]]), "8f1030", Vector3(0, 0, .25))
			_hat(h, Kit.bez(-.96, .17, [[-.7, .1, -.4, .06, 0, .06], [.4, .06, .7, .1, .96, .17], [.7, -.12, .4, -.16, 0, -.16], [-.4, -.16, -.7, -.12, -.96, .17]]), "orange", .28)
		11:
			Kit.paper(B, Kit.bez(-.6, .5, [[-.64, .1, -.5, -.3, -.3, -.6], [-.24, -.56], [-.4, -.26, -.52, .1, -.5, .5]]), "8ff0c4", Vector3(.08, 0, z + .01))
			_on(Kit.poly([[-1, -.16], [1, -.22], [1, -.42], [-1, -.38]]), "tomato", .03)
			_on(Kit.poly([[.12, -.3], [.3, -.32], [.42, -.62], [.27, -.6], [.2, -.72], [.08, -.4]]), "8f1030", .032)
			_on(Kit.poly([[.1, -.2], [.32, -.21], [.3, -.42], [.08, -.4]]), "ff6a4a", .034)
	# eyes, with any spectacles as a coloured shape behind them
	for k in 2:
		var x: float = d.eyes[k * 3]
		var y: float = d.eyes[k * 3 + 1]
		var q: float = d.eyes[k * 3 + 2]
		if ch == 1:
			Kit.paper(B, Kit.poly([[-q * 1.25, -q * 1.35], [q * 1.25, -q * 1.35], [q * (1.75 if k else 1.25), q * (2.0 if k else 1.45)], [-q * (1.25 if k else 1.75), q * (1.45 if k else 2.0)]]), "teal", Vector3(x, y, z + .02))
		if ch == 11: Kit.paper(B, Kit.poly([[-q * 1.5, -q * .9], [-q * .9, -q * 1.5], [q * 1.0, -q * 1.5], [q * 1.5, -q * .8], [q * 1.45, q * 1.4], [-q * 1.45, q * 1.4]]), "ff8a1f", Vector3(x, y, z + .02))
		if ch == 3:
			var g := q * 1.36
			Kit.paper(B, Kit.poly([[-g, -g * .98], [g, -g * 1.08], [g * 1.08, g * 1.16], [-g * 1.08, g * 1.1]]), Kit.INK, Vector3(x, y, z + .02))
		if ch == 6: Kit.paper(B, Kit.ell(q * 1.36, q * 1.62), "ffb81c", Vector3(x, y, z + .02))
		if ch == 10: Kit.paper(B, Kit.ell(q * 1.16, q * 1.43), "e0a66a", Vector3(x, y, z + .02))
		var e := Kit.grp(B, x, y, z + .04 + k * .01)
		Kit.paper(e, Kit.ell(q, q * 1.3 if ch != 3 else q), "cream")
		var pu := Kit.paper(e, Kit.ell(q * .42, q * .42, 18), Kit.INK, Vector3(0, 0, .015))
		var br := Kit.grp(B, x, y + q * 1.3 + .12, z + .08)
		Kit.paper(br, Kit.poly([[-q * 1.1, -.02], [q * 1.2, -.045], [q * 1.2, .045], [-q * 1.1, .015]]), Kit.INK)
		eyes.append({e = e, pu = pu, br = br, q = q, y = y, d = 1 if k else -1})
	# a sharp little nose, off to one side
	if ch not in [3, 7]:
		var nx: float = (d.eyes[0] + d.eyes[3]) / 2 + .1
		var ny: float = minf(minf(d.eyes[1], d.eyes[4]) - .16, d.eyes[4] - d.eyes[5] * 1.3 - .07)
		Kit.paper(B, Kit.poly([[nx - .05, ny + .1], [nx + .2, ny - .04], [nx - .05, ny - .06]]), Kit.C[c][1], Vector3(0, 0, z + .06))
	var m := Vector3(d.mouth[0], d.mouth[1], z + .07)
	smile = Kit.paper(B, Kit.arc(.2, .045, PI * 1.08, PI * 1.86), Kit.INK, m + Vector3(0, .12, 0))
	frown = Kit.paper(B, Kit.arc(.18, .045, PI * .1, PI * .9), Kit.INK, m - Vector3(0, .16, 0))
	oh = Kit.paper(B, Kit.ell(.065, .1, 18), Kit.INK, m - Vector3(0, .02, 0))
	grin = Kit.grp(B, m.x, m.y + .08, m.z)
	Kit.paper(grin, Kit.bez(-.27, .05, [[.3, .12], [.26, -.2, .02, -.36, -.12, -.24], [-.22, -.16, -.27, -.04, -.27, .05]]), Kit.INK)
	Kit.paper(grin, Kit.poly([[-.21, .02], [.24, .075], [.2, -.03], [-.19, -.06]]), "cream", Vector3(0, 0, .01))
	for k in 2:
		var s := 1.0 if k else -1.0
		var a := Kit.grp(B, d.sho[k], d.sho[2], -.27)
		Kit.stick(a, Vector2.ZERO, Vector2(s * .72, 0), .05, .03)
		Kit.add(a, Kit.extrude(Kit.poly([[s * .66, -.07], [s * .95, -.11], [s * 1.02, 0], [s * .9, .03], [s * .93, .15], [s * .66, .06]]), .1), c, Vector3.ZERO, 1.0, {line = .0016})
		Kit.bake(a)
		arms.append(a)
		sho.append(a.position)
	L = Kit.grp(self)
	legs.clear()
	for q in [[-.2, -.32], [.2, .3]]:
		if ch == 4: q = [q[0] * .3, q[1] * .8]
		# each leg swings from the hip
		var h := Kit.grp(L, q[0], d.leg + .12, -.13)
		legs.append(h)
		Kit.stick(h, Vector2.ZERO, Vector2(q[1] - q[0], .08 - d.leg - .12), .045, .028)
		Kit.add(h, Kit.extrude(Kit.poly([[q[1] - .1, 0], [q[1] + .36, 0], [q[1] + .12, .13], [q[1] - .08, .15]]), .16), Kit.flat(Kit.INK), Vector3(-q[0], .02 - d.leg - .12, 0), 1.0, {line = 0.0})
		Kit.bake(h)
	var keep := [smile, frown, oh, grin] + arms
	for e in eyes: keep.append_array([e.e, e.br])
	Kit.bake(B, keep)
	Kit.bake(self, [B, L])
	_process(0.0)

## Something printed on the body. It is cut to the body's own shape, so nothing ever crosses the outline.
func _on(p: PackedVector2Array, c, up := .01, at_ := Vector2.ZERO, rz := 0.0) -> void:
	for q in Geometry2D.intersect_polygons(Transform2D(rz, at_) * p, skin):
		if q.size() > 2 and absf(Props._area(q)) > .001: Kit.paper(B, q, c, Vector3(0, 0, .22 + up))

## Hats are flat paper laid over the brow, so no edge can shimmer.
func _hat(par: Node3D, p: PackedVector2Array, c: String, front: float) -> void:
	# the outline is a slightly bigger piece of ink paper, so it is whole all the way round
	for q in Geometry2D.offset_polygon(p, .055, Geometry2D.JOIN_ROUND):
		Kit.paper(par, q, Kit.INK, Vector3(0, 0, front - .012))
	Kit.paper(par, p, c, Vector3(0, 0, front))
	if not backs: return
	for q in Geometry2D.offset_polygon(p, .055, Geometry2D.JOIN_ROUND): Kit.paper(par, q, Kit.INK, Vector3(0, 0, -front - .1))
	Kit.paper(par, p, c, Vector3(0, 0, -front - .112))

func pop(v := 5.5) -> void: sqv = v

func _process(dt: float) -> void:
	t += dt
	dt = minf(dt, .04)
	sqv += (-sq * 190 - sqv * 11) * dt
	sq += sqv * dt
	var hap := mood == "happy"
	var sad := mood == "sad"
	joy = move_toward(joy, 1.0 if hap else 0.0, dt * 2.2)
	stride = move_toward(stride, 1.0 if walk else 0.0, dt * 9)
	blue = move_toward(blue, 1.0 if sad else 0.0, dt * 4)
	var e_ := smoothstep(0, 1, joy)
	var go_ := maxf(e_, stride)
	beat += dt * lerpf(2.4, 11, go_)
	var bob := sin(beat)
	hop = absf(bob) * maxf(.42 * e_, .16 * stride)
	for k in 2: legs[k].rotation.z = (1 if k else -1) * (.38 if air else sin(t * 15) * .6 * stride * (1 - e_))
	rotation.y = face
	B.scale = Vector3(1 - sq * .7, 1 + sq * 1.1, 1)
	B.position.y = by + sq * .8 + hop - .08 * blue
	L.position.y = hop
	B.rotation.z = bob * lerpf(.03, .13, go_) + (-.07 if pouring else .1 * blue)
	arms[0].rotation.z = lerpf(lerpf(.75 + bob * .06, 1.15, blue), -1.2 + bob * .35, e_)
	arms[1].rotation.z = lerpf(1.05 if pouring else lerpf(-.75 - bob * .06, -1.2, blue), 1.2 - bob * .35, e_)
	if air:
		arms[0].rotation.z = -.9
		arms[1].rotation.z = .9
	if punch:
		if aim.length() < .1:
			arms[0].rotation.z = PI
			arms[1].rotation.z = .05
		else:
			# both hands go the way they are facing, and the body leans in behind them
			var v := aim.normalized()
			var a := atan2(-v.y * .75, v.x)
			arms[0].rotation.z = a + PI
			arms[1].rotation.z = a
			B.rotation.z -= v.x * .2
	if pose:
		arms[0].rotation.z = [0, -.75, .85, -1.25, .05][pose]
		arms[1].rotation.z = [0, -.85, .75, 1.25, -.05][pose]
		B.rotation.z = [0, .3, -.3, 0, 0][pose] + bob * .03
		if pose == 3: B.position.y += .22
		if pose == 4:
			B.position.y -= .2
			B.scale.y *= .84
			for k in 2: legs[k].rotation.z = (1 if k else -1) * .7
	for k in 2:
		var to: Vector3 = sho[k]
		if punch and aim.length() > .1:
			var v := aim.normalized()
			# the arm at the back reaches across, so there are always two hands out in front
			if (k == 1) != (v.x > 0): to = to.lerp(Vector3(sho[1 - k].x, sho[1 - k].y - .3, to.z), absf(v.x) * .85)
			to += Vector3(v.x * .16, -v.y * .1, .56 if v.y > .5 else 0.0)
		arms[k].position = to
	if dizzy: B.rotation.z += .28
	lk = lerpf(lk, alert, minf(1, dt * 6))
	var blink := fmod(t + ch * 1.3, 3.7) < .12
	for e in eyes:
		e.e.scale.y = .1 if blink else .62 if sad else .86 if pouring else 1.0
		e.pu.position = Vector3(e.q * (.5 * lk + (1 - alert) * .35 * sin(t * .6 + ch)), -e.q * .55 if sad else e.q * lk * (.2 + fill * .5), .015)
		e.br.rotation.z = -e.d * .45 if sad else e.d * .34 if pouring else e.d * .06
		e.br.position.y = e.y + e.q * 1.3 + lerpf(.05 if pouring else .03 if sad else .11, .2, e_)
	hap = e_ > .3
	grin.visible = hap and not sad
	frown.visible = sad
	oh.visible = pouring and not hap and not sad
	smile.visible = not (hap or sad or pouring)
