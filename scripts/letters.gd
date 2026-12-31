class_name Letters
## Lettering drawn by hand, for bottles and signs. No font is used: every letter is a few strokes of a pen, and every
## brand has its own pen. So a name looks painted for that label, the way a real sign painter would do it.
## write() is the only thing to call. PENS says what each pen is like:
##   up      how thick a stroke is that goes up and down       flat   how thick one is that goes across
##   feet    how far the feet stick out (0 none)               foot   how thick they are
##   round   soft ends                                          slant  how far it leans
##   gap     space between letters                              low    small letters are allowed, else all capitals
##   wide    how broad the letters are                          join   small letters hold hands
##   spur    a little point halfway up every upright            cut_   a gap right through, like a stencil
##   heavy   which side of a round letter is thick: "left" puts the weight on the first upright only
const PENS := {
	western = {up = .27, flat = .1, feet = .1, foot = .13, gap = .2, wide = 1.0, spur = .055},
	deco = {up = .055, flat = .055, gap = .19, wide = .86, heavy = .26},
	script = {up = .135, flat = .065, round = true, slant = .34, gap = .03, low = true, wide = .95, join = true},
	brush = {up = .2, flat = .13, round = true, slant = .16, gap = .09, low = true, wide = 1.0},
	fat = {up = .33, flat = .25, round = true, gap = .1, wide = 1.12},
	block = {up = .25, flat = .2, gap = .16, wide = .92},
	tall = {up = .17, flat = .1, gap = .19, wide = .62, feet = .06, foot = .08},
	stencil = {up = .24, flat = .19, gap = .17, wide = .95, cut_ = .05},
	tube = {up = .1, flat = .1, round = true, gap = .16, wide = 1.0},
	thorn = {up = .22, flat = .09, gap = .15, wide = .92, taper = true},
}

# ---------- the letters: [width, strokes]. A stroke is a list of points; [x, y, rx, ry, from, to] is part of an oval ----------
const G := {
	"A": [.84, [[[0, 0], [.42, 1]], [[.42, 1], [.84, 0]], [[.16, .3], [.68, .3]]]],
	"B": [.68, [[[.0, 0], [0, 1]], [[0, 1], [.34, 1], [.34, .765, .28, .235, 90, -90], [0, .53]], [[0, .53], [.38, .53], [.38, .265, .3, .265, 90, -90], [0, 0]]]],
	"C": [.76, [[[.44, .5, .44, .5, 48, 312]]]],
	"D": [.76, [[[0, 0], [0, 1]], [[0, 1], [.28, 1], [.28, .5, .48, .5, 90, -90], [0, 0]]]],
	"E": [.6, [[[0, 0], [0, 1]], [[0, 1], [.58, 1]], [[0, .52], [.48, .52]], [[0, 0], [.6, 0]]]],
	"F": [.58, [[[0, 0], [0, 1]], [[0, 1], [.58, 1]], [[0, .5], [.46, .5]]]],
	"G": [.82, [[[.44, .5, .44, .5, 48, 350]], [[.5, .42], [.86, .42]]]],
	"H": [.74, [[[0, 0], [0, 1]], [[.74, 0], [.74, 1]], [[0, .52], [.74, .52]]]],
	"I": [.0, [[[0, 0], [0, 1]]]],
	"J": [.5, [[[.5, 1], [.5, .28], [.25, .28, .25, .28, 0, -165]]]],
	"K": [.72, [[[0, 0], [0, 1]], [[.68, 1], [.02, .4]], [[.26, .6], [.72, 0]]]],
	"L": [.58, [[[0, 1], [0, 0]], [[0, 0], [.58, 0]]]],
	"M": [.98, [[[0, 0], [0, 1]], [[0, 1], [.49, .2]], [[.49, .2], [.98, 1]], [[.98, 1], [.98, 0]]]],
	"N": [.76, [[[0, 0], [0, 1]], [[0, 1], [.76, 0]], [[.76, 0], [.76, 1]]]],
	"O": [.88, [[[.44, .5, .44, .5, 0, 360]]]],
	"P": [.64, [[[0, 0], [0, 1]], [[0, 1], [.35, 1], [.35, .73, .3, .27, 90, -90], [0, .46]]]],
	"Q": [.88, [[[.44, .5, .44, .5, 0, 360]], [[.5, .3], [.9, -.1]]]],
	"R": [.7, [[[0, 0], [0, 1]], [[0, 1], [.35, 1], [.35, .74, .3, .26, 90, -90], [0, .48]], [[.3, .48], [.7, 0]]]],
	"S": [.66, [[[.33, .75, .3, .25, 38, 262], [.34, .26, .32, .26, 84, -142]]]],
	"T": [.74, [[[.37, 0], [.37, 1]], [[0, 1], [.74, 1]]]],
	"U": [.74, [[[0, 1], [0, .36], [.37, .36, .37, .36, 180, 360], [.74, 1]]]],
	"V": [.82, [[[0, 1], [.41, 0]], [[.41, 0], [.82, 1]]]],
	"W": [1.16, [[[0, 1], [.29, 0]], [[.29, 0], [.58, .86]], [[.58, .86], [.87, 0]], [[.87, 0], [1.16, 1]]]],
	"X": [.78, [[[0, 1], [.78, 0]], [[.76, 1], [.02, 0]]]],
	"Y": [.8, [[[0, 1], [.4, .46]], [[.8, 1], [.4, .46]], [[.4, .46], [.4, 0]]]],
	"Z": [.7, [[[.02, 1], [.68, 1]], [[.68, 1], [0, 0]], [[0, 0], [.7, 0]]]],
	"0": [.7, [[[.35, .5, .35, .5, 0, 360]]]],
	"1": [.3, [[[.3, 0], [.3, 1]], [[.3, 1], [0, .76]]]],
	"2": [.66, [[[.32, .7, .3, .3, 160, -30], [0, 0]], [[0, 0], [.66, 0]]]],
	"3": [.64, [[[.3, .76, .28, .24, 150, -80]], [[.3, .27, .32, .27, 85, -150]]]],
	"4": [.74, [[[.52, 0], [.52, 1]], [[.52, 1], [0, .3]], [[0, .3], [.74, .3]]]],
	"5": [.64, [[[.58, 1], [.1, 1]], [[.1, 1], [.06, .55]], [[.3, .32, .32, .32, 130, -145]]]],
	"6": [.68, [[[.34, .32, .33, .32, 0, 360]], [[.02, .36], [.12, .74], [.5, 1]]]],
	"7": [.64, [[[0, 1], [.64, 1]], [[.64, 1], [.2, 0]]]],
	"8": [.66, [[[.33, .76, .27, .24, 0, 360]], [[.33, .27, .32, .27, 0, 360]]]],
	"9": [.68, [[[.34, .68, .33, .32, 0, 360]], [[.66, .64], [.56, .26], [.18, 0]]]],
	"&": [.8, [[[.78, .02], [.2, .66], [.36, .8, .19, .2, 200, -40], [.12, .4], [.32, .25, .3, .25, 150, 330], [.74, .46]]]],
	"'": [.0, [[[0, 1], [-.03, .74]]]],
	".": [.0, [[[0, .0], [0, .05]]]],
	",": [.04, [[[.04, .05], [0, -.14]]]],
	"-": [.32, [[[0, .46], [.32, .46]]]],
	"+": [.5, [[[0, .46], [.5, .46]], [[.25, .2], [.25, .72]]]],
	"!": [.0, [[[0, .34], [0, 1]], [[0, .0], [0, .05]]]],
	"?": [.54, [[[.27, .74, .25, .26, 165, -70], [.27, .34]], [[.27, .0], [.27, .05]]]],
	"$": [.66, [[[.33, .73, .3, .22, 38, 262], [.34, .29, .32, .23, 84, -142]], [[.33, -.1], [.33, 1.1]]]],
	"a": [.52, [[[.27, .29, .26, .29, 60, 420]], [[.52, .57], [.52, 0]]]],
	"b": [.52, [[[0, 1.02], [0, 0]], [[.26, .29, .26, .29, 180, -180]]]],
	"c": [.44, [[[.26, .29, .26, .29, 50, 310]]]],
	"d": [.52, [[[.26, .29, .26, .29, 0, 360]], [[.52, 1.02], [.52, 0]]]],
	"e": [.5, [[[.02, .3], [.5, .33], [.26, .29, .25, .29, 10, 315]]]],
	"f": [.36, [[[.34, .8, .17, .2, 40, 180], [.17, 0]], [[0, .56], [.34, .56]]]],
	"g": [.52, [[[.26, .29, .26, .29, 0, 360]], [[.52, .57], [.52, -.18], [.27, -.18, .25, .22, 0, -150]]]],
	"h": [.48, [[[0, 1.02], [0, 0]], [[0, .3], [.24, .32, .24, .25, 170, 0], [.48, 0]]]],
	"i": [.0, [[[0, .56], [0, 0]], [[0, .8], [0, .84]]]],
	"j": [.16, [[[.16, .56], [.16, -.18], [-.04, -.18, .2, .22, 0, -120]], [[.16, .8], [.16, .84]]]],
	"k": [.46, [[[0, 1.02], [0, 0]], [[.42, .56], [.02, .22]], [[.16, .34], [.46, 0]]]],
	"l": [.0, [[[0, 1.02], [0, 0]]]],
	"m": [.8, [[[0, .56], [0, 0]], [[0, .3], [.2, .32, .2, .25, 170, 0], [.4, 0]], [[.4, .3], [.6, .32, .2, .25, 170, 0], [.8, 0]]]],
	"n": [.46, [[[0, .56], [0, 0]], [[0, .3], [.23, .32, .23, .25, 170, 0], [.46, 0]]]],
	"o": [.52, [[[.26, .29, .26, .29, 0, 360]]]],
	"p": [.52, [[[0, .56], [0, -.38]], [[.26, .29, .26, .29, 180, -180]]]],
	"q": [.52, [[[.26, .29, .26, .29, 0, 360]], [[.52, .56], [.52, -.38]]]],
	"r": [.34, [[[0, .56], [0, 0]], [[0, .28], [.2, .3, .2, .26, 170, 45]]]],
	"s": [.42, [[[.21, .43, .18, .145, 40, 262], [.21, .145, .2, .145, 84, -145]]]],
	"t": [.34, [[[.14, .86], [.14, .16], [.3, .16, .16, .16, 180, 290]], [[0, .56], [.34, .56]]]],
	"u": [.48, [[[0, .56], [0, .24], [.24, .24, .24, .24, 180, 360], [.48, .56]], [[.48, .56], [.48, 0]]]],
	"v": [.48, [[[0, .56], [.24, 0]], [[.24, 0], [.48, .56]]]],
	"w": [.74, [[[0, .56], [.18, 0]], [[.18, 0], [.37, .5]], [[.37, .5], [.56, 0]], [[.56, 0], [.74, .56]]]],
	"x": [.46, [[[0, .56], [.46, 0]], [[.45, .56], [.01, 0]]]],
	"y": [.48, [[[0, .56], [.25, .02]], [[.5, .56], [.1, -.38]]]],
	"z": [.44, [[[0, .56], [.43, .56]], [[.43, .56], [0, 0]], [[0, 0], [.44, 0]]]],
}

static var _made := {}      ## every word is only drawn once

## Every stroke of a word as a line of points, with how wide the pen is at each: [[point, half width], ...]. Then its size.
static func _lines(s: String, pen: Dictionary) -> Array:
	var out := []
	var x := 0.0
	var pinch: float = pen.get("wide", 1.0)
	var join_ := []
	for ch in s:
		if ch == " ":
			x += .34 * pinch + pen.gap
			join_ = []
			continue
		var g: Array = G.get(ch, G.get(ch.to_upper(), G["-"]))
		var heavy_: float = pen.get("heavy", 0.0)
		# room for the ink either side of the outermost strokes
		var side_: float = pen.up * .5
		var strokes := []
		for st in g[1]:
			var l := PackedVector2Array()
			for q in st:
				if q.size() == 2: l.append(Vector2(q[0] * pinch, q[1]))
				else:
					var n := maxi(5, int(absf(q[5] - q[4]) / 14))
					for i in n + 1:
						var a := deg_to_rad(lerpf(q[4], q[5], i / float(n)))
						l.append(Vector2((q[0] + cos(a) * q[2]) * pinch, q[1] + sin(a) * q[3]))
			strokes.append(l)
		x += side_
		var low_: bool = ch != ch.to_upper()
		if pen.get("join", false) and low_ and join_:
			# hold hands with the letter before
			var a: Vector2 = join_[0]
			var b := Vector2(x + (0.0 if ch in "bhikjlmnprtuvwxyz" else .03), .3 if ch in "acdegoqs" else .42)
			var l := []
			for i in 7:
				var u := i / 6.0
				l.append([a.lerp(b, u) + Vector2(0, -.05 * sin(u * PI)), pen.flat * .5, 1.0])
			out.append({l = l, free = [false, false], soft = true})
		var first := true
		for k in strokes.size():
			var p: PackedVector2Array = strokes[k]
			var runs := [PackedVector2Array([p[0]])]
			# a sharp corner starts a new piece, and long straights are cut up so that a word can be bent
			for i in range(1, p.size()):
				if p[i].distance_to(p[i - 1]) < .001: continue
				var run: PackedVector2Array = runs[-1]
				if run.size() > 1 and absf((run[-1] - run[-2]).angle_to(p[i] - run[-1])) > .6:
					run = PackedVector2Array([run[-1]])
					runs.append(run)
				var from := run[-1]
				var n := ceili(from.distance_to(p[i]) / .14)
				for j in n: run.append(from.lerp(p[i], (j + 1.0) / n))
				runs[-1] = run
			for r in runs.size():
				var run: PackedVector2Array = runs[r]
				if run.size() < 2: continue
				# everything keeps inside the line at the top and at the foot, crossbars and curves alike
				for i in run.size(): run[i].y = lerpf(pen.flat * .5, 1 - pen.flat * .5, run[i].y)
				var straight: bool = run.size() < 3 or absf((run[1] - run[0]).angle_to(run[-1] - run[-2])) < .05
				var upright: bool = straight and absf(run[-1].x - run[0].x) < .02
				var l := []
				for i in run.size():
					var d := (run[mini(i + 1, run.size() - 1)] - run[maxi(i - 1, 0)]).normalized()
					var w := lerpf(pen.flat, pen.up, pow(absf(d.y), 1.5))
					if heavy_ > 0:
						# only one side of a letter is heavy: its first upright, or the left of anything round
						w = pen.up
						if straight and absf(d.y) > .6 and first: w = heavy_
						elif not straight: w = lerpf(pen.up, heavy_, smoothstep(.35, .95, absf(d.y)) * (1.0 if run[i].x < g[0] * pinch * .42 else 0.0))
					elif straight and not upright and absf(d.y) > .5: w = pen.up if d.x * d.y < 0 or ch in "ZzXx7/" and d.x * d.y > 0 and ch in "Zz7" else lerpf(pen.flat, pen.up, .45)
					if pen.get("taper", false): w *= lerpf(.35, 1.15, sin(PI * clampf((i + .6) / run.size(), 0, 1)))
					l.append([run[i] + Vector2(x, 0), w * .5, d.y])
				first = false
				var free := [r == 0 and _alone(strokes, k, run[0]), r == runs.size() - 1 and _alone(strokes, k, run[-1])]
				out.append({l = l, free = free, soft = pen.get("round", false), up = upright, line_ = straight, w = pen.up if heavy_ == 0 else l[0][1] * 2, ring = run[0].distance_to(run[-1]) < .01})
		x += g[0] * pinch
		join_ = [Vector2(x - (0.0 if ch in "adhiklmntu" else .06), .03 if ch in "acdeghiklmnqtuxyz" else .3)] if low_ and ch not in "bgjpqy" else []
		x += side_ + pen.gap
	return [out, x - pen.gap]

## Does this end of a stroke touch nothing else?
static func _alone(strokes: Array, k: int, p: Vector2) -> bool:
	for i in strokes.size():
		if i == k: continue
		var l: PackedVector2Array = strokes[i]
		for j in l.size() - 1: if Geometry2D.get_closest_point_to_segment(p, l[j], l[j + 1]).distance_to(p) < .05: return false
	return true

## One word as flat shapes, one unit tall. fat: how much thicker than the pen, for the outline behind it.
static func shape(s: String, pen_: String, bend := {}, fat := 0.0) -> ArrayMesh:
	var key := "%s|%s|%s|%.3f" % [s, pen_, bend, fat]
	if _made.has(key): return _made[key]
	var pen: Dictionary = PENS[pen_]
	var a := _lines(s if pen.get("low", false) else s.to_upper(), pen)
	var wide: float = maxf(.01, a[1])
	var v := PackedVector3Array()
	var idx := PackedInt32Array()
	var lean_: float = pen.get("slant", 0.0)
	var bent := func(p: Vector2) -> Vector3:
		var u := clampf(p.x / wide, -.1, 1.1) * 2 - 1        # -1 to 1 along the word
		var q := p
		q.y = (q.y - .5) * (1 + bend.get("swell", 0.0) * (1 - u * u) + bend.get("flare", 0.0) * u * u) + .5
		q.x += q.y * lean_
		q.y += bend.get("arch", 0.0) * wide * (1 - u * u) + bend.get("wave", 0.0) * sin(u * PI) + bend.get("rise", 0.0) * u * wide * .5
		return Vector3(q.x - wide / 2 - lean_ * .5, q.y - .5, 0)
	var quad := func(q: Array) -> void:
		var o := v.size()
		for c in q: v.append(bent.call(c))
		idx.append_array([o, o + 1, o + 2, o, o + 2, o + 3])
	var dot := func(c: Vector2, r: float) -> void:
		var o := v.size()
		v.append(bent.call(c))
		for i in 12: v.append(bent.call(c + Vector2.from_angle(i * TAU / 12) * r))
		for i in 12: idx.append_array([o, o + 1 + i, o + 1 + (i + 1) % 12])
	for st in a[0]:
		var l: Array = st.l
		var n := l.size()
		var L := []
		var R := []
		var ends_ := [l[0][0], l[-1][0]]
		for i in n:
			var before: Vector2 = l[posmod(i - 1, n - 1)][0] if st.get("ring", false) else l[maxi(i - 1, 0)][0]
			var after_: Vector2 = l[(i + 1) % (n - 1) if st.get("ring", false) and i == n - 1 else mini(i + 1, n - 1)][0]
			var d: Vector2 = (after_ - before).normalized()
			var p: Vector2 = l[i][0]
			var w: float = l[i][1] + fat
			# square ends reach far enough to close the corner they meet at
			if not st.soft and not st.get("ring", false):
				var over_: float = fat + (pen.flat * .5 if absf(d.y) > .5 else 0.0)
				if i == 0: p -= d * (over_ if st.free[0] or absf(d.y) > .2 else w * .8)
				elif i == n - 1: p += d * (over_ if st.free[1] or absf(d.y) > .2 else w * .8)
			elif st.soft and absf(d.y) > .7 and st.has("line_"):
				# a round end is wider than a crossbar is thick, so it stops a little sooner
				if i == 0: p += d * maxf(0, l[i][1] - pen.flat * .5)
				elif i == n - 1: p -= d * maxf(0, l[i][1] - pen.flat * .5)
				if i == 0 or i == n - 1: ends_[int(i > 0)] = p
			L.append(p + d.orthogonal() * w)
			R.append(p - d.orthogonal() * w)
		# a slanting stroke is cut off level, the way a sign painter would
		if not st.soft and l.all(func(q): return q[0].y > 0 and q[0].y < 1):
			for i in n:
				L[i].y = clampf(L[i].y, -fat, 1 + fat)
				R[i].y = clampf(R[i].y, -fat, 1 + fat)
		for i in n - 1:
			# a stencil leaves a gap through the middle of every upright and every bowl
			var mid: float = (l[i][0].y + l[i + 1][0].y) / 2
			if pen.has("cut_") and absf(mid - .5) < pen.cut_ and absf(l[i][2]) > .8: continue
			quad.call([L[i], L[i + 1], R[i + 1], R[i]])
		if st.soft:
			for i in [0, n - 1]: dot.call(ends_[int(i > 0)], l[i][1] + fat)
		elif pen.has("feet") or pen.has("spur"):
			for e in 2:
				if not st.free[e]: continue
				var p: Vector2 = l[0 if e == 0 else n - 1][0]
				var dy: float = l[0 if e == 0 else n - 1][2]
				var f: float = pen.get("foot", .1) / 2 + fat
				if absf(dy) > .75 and (p.y < .1 or p.y > .9):
					var h: float = st.w / 2 + pen.get("feet", 0.0) + fat
					var y := clampf(p.y, pen.get("foot", .1) / 2, 1 - pen.get("foot", .1) / 2)
					quad.call([Vector2(p.x - h, y - f), Vector2(p.x + h, y - f), Vector2(p.x + h, y + f), Vector2(p.x - h, y + f)])
				elif absf(dy) < .3 and st.get("line_", false):
					# an arm ends in a small upright beak, pointing into the letter
					var h: float = pen.get("feet", 0.0) + pen.flat / 2 + fat
					var y := clampf(p.y, h - fat - .02, 1.02 - h + fat)
					quad.call([Vector2(p.x - f, y - h), Vector2(p.x + f, y - h), Vector2(p.x + f, y + h), Vector2(p.x - f, y + h)])
			if pen.has("spur") and st.get("up", false):
				var c: Vector2 = l[n / 2][0]
				var h: float = st.w / 2 + pen.spur + fat
				quad.call([Vector2(c.x - h, .5), Vector2(c.x, .5 - .1 - fat), Vector2(c.x + h, .5), Vector2(c.x, .5 + .1 + fat)])
	var nn := PackedVector3Array()
	nn.resize(v.size())
	nn.fill(Vector3(0, 0, 1))
	var m := Kit._mesh(v, nn, idx)
	_made[key] = m
	return m

## Write a word in the middle of a box this wide and this high. o: bend {arch, wave, rise, swell, flare}, edge (a colour round
## it), drop (a colour behind it, lower right), rz (turned), by (how thick the edge is). It lies on z, and takes up a hair above it.
## The letters go straight into par, so the ink knows what they are painted on. own: in a group that can be turned instead.
static func write(par: Node, s: String, pen: String, wide: float, high: float, c, pos := Vector3.ZERO, o := {}) -> Node3D:
	var g := Kit.grp(par, pos.x, pos.y, pos.z)
	g.set_meta("lettering", s)
	var into: Node = g if o.get("own", false) else par
	var turn: float = o.get("rz", 0.0)
	var at := Vector3.ZERO if into == g else pos
	s = Words.t(s)
	var by: float = o.get("by", .07) if o.has("edge") else 0.0
	var m := shape(s, pen, o.get("bend", {}))
	var b := m.get_aabb()
	var k := minf(wide / maxf(.01, b.size.x + by * 2), high / maxf(.01, b.size.y + by * 2))
	var mid := (b.position + b.size / 2) * k
	var step_: float = o.get("step", .004)
	var l := []
	if o.has("drop"): l.append([shape(s, pen, o.get("bend", {}), o.get("by", .0)), o.drop, Vector3(.06 * k, -.07 * k, 0)])
	if o.has("edge"): l.append([shape(s, pen, o.get("bend", {}), by), o.edge, Vector3(0, 0, step_)])
	l.append([m, c, Vector3(0, 0, step_ * 2)])
	for q in l: Kit.add(into, q[0], Kit.flat(q[1]), at + (q[2] - mid).rotated(Vector3.BACK, turn), Vector3(k, k, 1), {line = 0.0, rz = turn})
	return g
