class_name Cards
## Playing cards for Ride the Bus and King's Cup. A card is a number: 0 to 51, rank 0 is a two and 12 is an ace.
const RANKS := ["2", "3", "4", "5", "6", "7", "8", "9", "10", "J", "Q", "K", "A"]
const SUITS := ["hearts", "diamonds", "clubs", "spades"]

static func rank(c: int) -> int: return c % 13
static func suit(c: int) -> int: return c / 13
static func red(c: int) -> bool: return suit(c) < 2

static func pip(par: Node, k: int, pos: Vector3, s: float) -> void:
	var g := Kit.grp(par, pos.x, pos.y, pos.z)
	g.scale = Vector3.ONE * s
	var heart := Kit.bez(0, -.55, [[-.85, .05, -.6, .6, -.27, .52], [-.1, .48, 0, .36, 0, .22], [0, .36, .1, .48, .27, .52], [.6, .6, .85, .05, 0, -.55]])
	var stem := Kit.poly([[-.05, .1], [.05, .1], [.2, -.55], [-.2, -.55]])
	match k:
		0: Kit.paper(g, heart, "f03a22")
		1: Kit.paper(g, Kit.poly([[0, -.6], [.42, 0], [0, .6], [-.42, 0]]), "f03a22")
		2:
			for q in [[0, .27], [-.27, -.1], [.27, -.1]]: Kit.paper(g, Kit.ell(.26, .26, 20), Kit.INK, Vector3(q[0], q[1], 0))
			Kit.paper(g, stem, Kit.INK, Vector3(0, 0, .002))
		3:
			Kit.paper(g, heart, Kit.INK, Vector3(0, .05, 0), {rz = PI})
			Kit.paper(g, stem, Kit.INK, Vector3(0, 0, .002))

## A card about 1.5 wide and 2.1 high, facing you. Turn it round by its y axis to hide it.
static func make(par: Node, c: int, pos := Vector3.ZERO, s := 1.0) -> Node3D:
	var n := Kit.grp(par, pos.x, pos.y, pos.z)
	n.scale = Vector3.ONE * s
	Kit.paper(n, Kit.rrect(1.62, 2.22, .2), Kit.INK, Vector3(0, 0, .0))
	Kit.paper(n, Kit.rrect(1.5, 2.1, .16), "fff0d0", Vector3(0, 0, .01))
	var l := Kit.text3(n, RANKS[rank(c)], .95, "f03a22" if red(c) else Kit.INK, Vector3(-.02, .42, .03))
	l.double_sided = false
	pip(n, suit(c), Vector3(0, -.48, .02), .8)
	var b := Kit.grp(n, 0, 0, -.01)
	b.rotation.y = PI
	Kit.paper(b, Kit.rrect(1.62, 2.22, .2), Kit.INK)
	Kit.paper(b, Kit.rrect(1.5, 2.1, .16), "fff0d0", Vector3(0, 0, .01))
	Kit.paper(b, Kit.rrect(1.28, 1.88, .12), "f03a22", Vector3(0, 0, .02))
	Kit.paper(b, Sets.spark(.72, .2, 8), "ffb81c", Vector3(0, 0, .03))
	Kit.paper(b, Kit.ell(.16, .16, 18), "fff0d0", Vector3(0, 0, .04))
	return n
