class_name Qr
## A square code a phone's camera can read. Just enough of the standard for one short web address:
## version 3, 29 by 29 squares, up to 53 letters, and the lightest error correction.
const N := 29
const DATA := 55
const FIX := 15

static func make(s: String) -> Array:
	var bits := ""
	var b := s.to_utf8_buffer()
	bits += "0100" + _bin(b.size(), 8)
	for c in b: bits += _bin(c, 8)
	bits += "0000"
	while bits.length() % 8: bits += "0"
	var words := []
	for i in bits.length() / 8: words.append(bits.substr(i * 8, 8).bin_to_int())
	var fill := [236, 17]
	var k := 0
	while words.size() < DATA:
		words.append(fill[k % 2])
		k += 1
	words += _mend(words)
	bits = ""
	for w in words: bits += _bin(w, 8)
	# -1 is a square nothing has claimed yet
	var g := []
	for y in N:
		var row := []
		row.resize(N)
		row.fill(-1)
		g.append(row)
	for p in [[0, 0], [N - 7, 0], [0, N - 7]]:
		for y in range(-1, 8): for x in range(-1, 8):
			var X: int = p[0] + x
			var Y: int = p[1] + y
			if X < 0 or Y < 0 or X >= N or Y >= N: continue
			var edge := maxi(absi(x - 3), absi(y - 3))
			g[Y][X] = 1 if edge in [0, 1, 3] else 0
	for y in range(-2, 3): for x in range(-2, 3): g[22 + y][22 + x] = 0 if maxi(absi(x), absi(y)) == 1 else 1
	for i in range(8, N - 8):
		g[6][i] = 1 - i % 2
		g[i][6] = 1 - i % 2
	g[N - 8][8] = 1
	# which correction and which mask, written twice round the corners
	var f := "111011111000100"
	for i in 15:
		var v := int(f[i])
		var a := [i if i < 6 else i + 1 if i < 8 else 8, 8] if i < 8 else [8, 7 if i == 8 else 14 - i]
		g[a[1]][a[0]] = v
		if i < 7: g[N - 1 - i][8] = v
		else: g[8][N - 15 + i] = v
	# the message snakes up and down in pairs of columns
	var at := 0
	var x := N - 1
	var up := true
	while x > 0:
		if x == 6: x -= 1
		for j in N:
			var y := N - 1 - j if up else j
			for c in [x, x - 1]:
				if g[y][c] != -1: continue
				var v := int(bits[at]) if at < bits.length() else 0
				at += 1
				g[y][c] = v ^ int((c + y) % 2 == 0)
		up = not up
		x -= 2
	return g

static func _bin(v: int, n: int) -> String:
	var s := ""
	for i in range(n - 1, -1, -1): s += str((v >> i) & 1)
	return s

static func _mul(a: int, b: int) -> int:
	var r := 0
	while b:
		if b & 1: r ^= a
		a <<= 1
		if a & 256: a ^= 285
		b >>= 1
	return r

## The extra words that let a scratched code still be read.
static func _mend(d: Array) -> Array:
	var gen := [1]
	var root := 1
	for i in FIX:
		var next := []
		next.resize(gen.size() + 1)
		next.fill(0)
		for k in gen.size():
			next[k] ^= gen[k]
			next[k + 1] ^= _mul(gen[k], root)
		gen = next
		root = _mul(root, 2)
	var r: Array = d.duplicate()
	for i in FIX: r.append(0)
	for i in d.size():
		var c: int = r[i]
		if c: for k in gen.size(): r[i + k] ^= _mul(gen[k], c)
	return r.slice(d.size())
