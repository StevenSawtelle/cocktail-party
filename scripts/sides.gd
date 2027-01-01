class_name Sides extends RefCounted
## Who faces whom, who is with whom, or who is on their own, in any game that is not a free for all.
## It lives in the row of names on the postcard. The host can change it, and everybody sees it change.
var id := ""
var kind := "duel"
var seats := []           ## everybody's seat number, in the order of the places
var open := false         ## the host is moving people about, and the practice waits
var at := 0               ## which place is being changed
var was := []

## Does this game need asking? Not when everybody gets a go at every job, and not when teams would not fit.
static func asks(id_: String) -> bool:
	if G.mode == "board" or G.players.size() != 4: return false
	return Mini.LIST.any(func(q): return q.id == id_ and q.get("side", "ffa") != "ffa" and not q.has("swap"))

static func of(id_: String) -> Sides:
	var s := Sides.new()
	s.id = id_
	s.kind = s._info().get("side", "duel")
	s.seats = G.picked(s.kind)
	return s

## Host: have somebody in every place before a game starts, so every screen begins with the same people in it.
static func ready_for(id_: String) -> void:
	if not asks(id_): return
	var s := of(id_)
	if s.seats.is_empty() or not s.may(s.seats[0]): s.shuffle()
	s._pair_up(0)
	G.keep_pick(s.kind, s.seats)

func _info() -> Dictionary: return Mini.LIST.filter(func(q): return q.id == id)[0]
## How many of the places can be changed. The rest go to whoever is left.
func many() -> int: return {duel = 2, duo = 4, solo = 1}[kind]

## Whoever is allowed on their own. With two people at one screen, some jobs have to go to a bot or a friend elsewhere.
func may(i: int) -> bool: return kind != "solo" or not (G.duo and G.players[i].human and _info().has("hide"))

## People get to play before bots do.
func shuffle() -> void:
	var old := seats.duplicate()
	for k in 12:
		seats = range(G.players.size())
		seats.shuffle()
		if kind == "duel": seats.sort_custom(func(a, b): return int(G.players[a].owner != 0) > int(G.players[b].owner != 0))
		if kind == "solo":
			var q := seats.filter(may)
			if q:
				seats.erase(q[0])
				seats.push_front(q[0])
		_pair_up(0)
		if seats != old: return

## The next one along who could stand here. Whoever they are takes the place, and whoever was in it goes where they were.
func next(d: int) -> void:
	var mine: int = seats[at]
	var pals: Array = {duel = [0, 1], duo = [at / 2 * 2, at / 2 * 2 + 1], solo = [0]}[kind]
	for k in range(1, seats.size()):
		var n := posmod(mine + d * k, seats.size())
		var j := seats.find(n)
		if j in pals or not may(n): continue
		seats[at] = n
		seats[j] = mine
		break
	_pair_up(at)

## Whoever is at place j comes in, and whoever was being changed goes where they were.
func swap(j: int) -> bool:
	if not may(seats[j]): return false
	var mine: int = seats[at]
	seats[at] = seats[j]
	seats[j] = mine
	_pair_up(at)
	return true

## In some games two people at one computer have to be partners. The one place that was just changed stays as it is.
func _pair_up(keep: int) -> void:
	if kind != "duo" or not _info().has("pair"): return
	var l := range(4).filter(func(i): return G.players[seats[i]].human)
	if l.size() != 2 or l[0] / 2 == l[1] / 2: return
	# one of the two moves in beside the other
	var stay: int = l[0] if l[0] == keep or l[1] / 2 == keep / 2 and l[1] != keep else l[1]
	var go: int = l[1] if stay == l[0] else l[0]
	var by := stay / 2 * 2 + 1 - stay % 2
	var other: int = seats[by]
	seats[by] = seats[go]
	seats[go] = other
