class_name Voices
## The host's lines, and where each one's sound comes from.
## Your own recordings live in user://voices, so a new version of the game never touches them.
## tools/build.sh copies them into voices/ in the project, which is how they reach every version built after that.
static var MINE := "user://voices"      ## tests point this somewhere else, so they can never touch real recordings
const BUILT := "res://voices"
const RATE := 44100

## What the host says, in groups: key, what it is for, the words. The same key ending in _b or _c is another way to say it:
## the game picks one, never the same twice running.
const LINES := {
	"Welcome": [
		["title", "The game opens", "Cocktail Party!"],
		["title_b", "The game opens, 2", "Welcome back. The usual?"],
		["pick", "Choosing a character", "Pick your garnish."],
		["pick2", "Player 2 chooses", "Player two, pick yours."],
		["bots", "Bots join in", "Bots, take a seat."],
		["boards", "Choosing a board", "Which bar are we hitting tonight?"],
		["choose", "Choosing a mini game", "So many games. So little ice."],
		["online", "Play online", "Invite a friend. Or an enemy."],
		["lobby", "At the airport", "Waiting on your friends. They're always late."],
		["gate1", "Airport: gate 1 is boarding", "Now boarding at gate one. Cocktail Party Island, the scenic route."],
		["gate2", "Airport: gate 2 is boarding", "Now boarding at gate two. Express service to poor decisions."],
		["late", "Airport: the host will not wait", "Final call. If you can hear this, start running."],
		["pause", "The game is paused", "Taking a break? The bar's still open."],
	],
	"Board game": [
		["star", "Starlite Lounge: hello", "Good evening, and welcome to the Starlite Lounge."],
		["shaker", "Every board: the shaker", "Somewhere on this board stands the golden shaker. Twelve tips, and it is yours. Most shakers wins."],
		["star_fork", "Starlite Lounge: short ways", "Short ways are risky. The top shelf pays best."],
		["star_till", "Starlite Lounge: the register", "And mind the register. Three tips to get past. Whoever fills it takes the lot."],
		["pool", "Motel Pool: hello", "Good evening, and welcome to the motel pool. No running. No diving. No refunds."],
		["pool_ways", "Motel Pool: short ways", "Down the ladder is a swim. Down the slide is quicker. And the roof has a diving board."],
		["air", "The airport: hello", "Welcome to Cocktail Party International. Please keep your drink with you at all times."],
		["air_fork", "The airport: short ways", "That plane leaves with or without you. Try to be on it."],
		["wheels", "The airport: the plane leaves", "Wheels up! Hold on to your glass."],
		["train", "Sleeper Train: hello", "All aboard the Sleeper Train. Nobody will be getting any sleep."],
		["train_fork", "Sleeper Train: short ways", "The short ways move around in here. So does the floor."],
		["tunnel", "Sleeper Train: a tunnel", "Tunnel! Anybody on the roof, duck!"],
		["spill", "The spill, or the flood", "Oh no. Here it comes. Everybody off!"],
		["duel", "Lands on a showdown", "A showdown! Pick somebody you can live without."],
		["luck", "Good luck", "Good luck, everyone. You're going to need it."],
		["luck_b", "Good luck, 2", "Good luck! Play nice. Or don't."],
		["round", "A new round", "New round. Same bad decisions."],
		["round_b", "A new round, 2", "Another round, on the house."],
		["round_c", "A new round, 3", "Back around we go."],
		["half", "Halfway", "Halfway there. Pace yourselves."],
		["last", "Last round", "Last round. Everything counts double."],
		["lead", "A new leader", "We have a new leader! Everybody, get 'em."],
		["idle", "Someone is slow", "Take your time. It's not like anybody's thirsty."],
		["idle_b", "Someone is slow, 2", "Any day now."],
		["roll1", "Rolls a 1", "A one. Oh, that's sad."],
		["roll1_b", "Rolls a 1, 2", "One. One tiny little step."],
		["roll6", "Rolls a 6", "A six! Look at you go."],
		["roll6_b", "Rolls a 6, 2", "Six! Somebody's in a hurry."],
		["two", "Double shot", "Two dice? Now we're talking."],
		["near", "Close to the shaker", "So close to that golden shaker."],
		["poor", "Cannot afford the shaker", "Not enough tips. How embarrassing."],
		["bought", "Shaker sold", "The golden shaker is sold!"],
		["fresh", "A new shaker appears", "And a new shaker appears."],
		["closing", "The last round is over", "Closing time! Let's settle up."],
		["winner", "The winner", "Ladies and gentlemen, we have a winner."],
	],
	"Board spaces": [
		["tips", "Lands on tips", "Good service!"],
		["tips_b", "Lands on tips, 2", "Cha-ching."],
		["bill", "Lands on a bill", "The bill arrives. It always does."],
		["bill_b", "Lands on a bill, 2", "Ouch. Check, please."],
		["thirst", "Lands on a drink", "That's a drink for you."],
		["thirst_b", "Lands on a drink, 2", "Down the hatch."],
		["give", "Gives a drink away", "Somebody's getting a drink. Choose wisely."],
		["coaster", "Lucky coaster", "Lucky coaster. Let's flip it."],
		["happy", "Coaster: happy hour", "Happy hour! Tips for you."],
		["toast", "Coaster: a toast", "A toast! Everybody drinks."],
		["split", "Coaster: split the bill", "Split the bill. Thanks, big spender."],
		["stool", "Coaster: wrong stool", "Wrong stool! Swap places."],
		["shop", "The snack stand", "Welcome to the snack stand. Everything's overpriced."],
		["till", "The register pays out", "The register's full! That's a jackpot."],
		["peel", "Banana peel", "A banana peel. An absolute classic."],
		["water", "At the drink limit", "That's the limit. Water from here on."],
	],
	"Mini games": [
		["mini", "Mini game time", "Time for a little game."],
		["mini_b", "Mini game time, 2", "Drinks down. It's game time."],
		["mini_c", "Mini game time, 3", "Let's settle this like adults. With a game."],
		["teach", "Practice", "Practice all you like. Ready up when you're feeling brave."],
		["teach_b", "Practice, 2", "Read the card. Nobody ever reads the card."],
		["go", "Go!", "Go!"],
		["streak", "Two wins in a row", "That's two in a row! Somebody stop them."],
		["tie", "A tie", "It's a tie!"],
		["pairwin", "A pair wins", "What a team!"],
		["pairlost", "A pair loses", "You two, drink up."],
		["onewin", "One beats three", "One against three, and the one takes it!"],
		["crowdwin", "Three beat one", "Three against one. Barely a fair fight."],
		["crowdlost", "Three lose", "You three, drink up."],
		["next", "Next mini game", "On to the next one."],
		["again", "Play again", "Again? I like your style."],
		["skip", "Skipping", "Skipping that one. Fair enough."],
		["cheers", "The end", "Bottoms up."],
		["cheers_b", "The end, 2", "That's a wrap. Somebody call a cab."],
	],
}

## Four lines for each character: walking in, taking a turn, winning, and having to drink. Same order as Garnish.CAST.
const CREW := [
	["Make way for Olive. Brings a toothpick to a cocktail fight.", "Olive, you're up.", "Olive wins! Stick a toothpick in it.", "Olive drinks. That's the pits."],
	["It's Cherry! The one on top, and never quiet about it.", "Cherry, your turn. Make it sweet.", "Cherry wins! Well, that's the cherry on top.", "Cherry drinks. Life is not so sweet."],
	["Zest is in the house. Things may get bitter.", "Zest, give it a squeeze.", "Zest wins! Everybody else got squeezed.", "Zest drinks. Sour luck."],
	["Cubes is here. Everybody, chill.", "Cubes, break the ice.", "Cubes wins! Ice cold.", "Cubes drinks. Total meltdown."],
	["Brolly has arrived. Sadly, indoors.", "Brolly, open up. It's your turn.", "Brolly wins! It is raining glory.", "Brolly drinks. Rained out."],
	["Slice! Always living on the edge. Of the glass.", "Slice, you're up. Look sharp.", "Slice wins! Oh, that's juicy.", "Slice drinks. Pulped."],
	["Bramble. Bring a napkin, that stuff stains.", "Bramble, your move. Mind the thorns.", "Bramble wins! By a thorn.", "Bramble drinks. What a jam."],
	["Corky, ready to pop off.", "Corky, pop to it.", "Corky wins! Pop the champagne.", "Corky drinks. Put a cork in it."],
	["Juniper. Small berry, strong opinions.", "Juniper, show some spirit.", "Juniper wins! Now that's the spirit.", "Juniper drinks. And not the good gin, either."],
	["Here comes Bean. Three coffees deep already.", "Bean, you're up. You're always up.", "Bean wins! Wide awake and unstoppable.", "Bean drinks. Decaf, probably."],
	["Eggsy! Please, nobody drop this one.", "Eggsy, roll carefully.", "Eggsy wins! Cracked it.", "Eggsy drinks. Absolutely scrambled."],
	["Pepper. Somebody find the milk.", "Pepper, turn up the heat.", "Pepper wins! Too hot to handle.", "Pepper drinks. That'll cool you off."],
]
const PART := [["in", "walks in"], ["up", "your turn"], ["won", "wins"], ["lost", "drinks"]]

static var _all := []
## Every line: key, what it is for, the words, the group.
static func all() -> Array:
	if _all: return _all
	var out := []
	for g in LINES: for l in LINES[g]: out.append(l + [g])
	for i in CREW.size():
		var c: Dictionary = Garnish.CAST[i]
		var n: String = c.n
		out.append(["hi_%d" % i, n + ": picked", "%s. %s" % [n, c.line], "Characters"])
		for k in 4: out.append(["%s_%d" % [PART[k][0], i], "%s: %s" % [n, PART[k][1]], CREW[i][k], "Characters"])
	for q in Mini.LIST: if not q.has("off"): out.append(["g_" + q.get("voice", q.id), q.name, q.name + "!", "Game names"])
	_all = out
	return out

## A line's script, in your words if you changed them.
static func script_of(l: Array) -> String: return Words.script_of(l)

## Every way to say something.
static func ways(k: String) -> Array:
	var l := [k]
	for e in ["_b", "_c"]: if all().any(func(q): return q[0] == k + e): l.append(k + e)
	l = l.filter(func(q): return not is_off(q))
	if Words.clean: l = l.filter(func(q): return not all().any(func(r): return r[0] == q and Clean.hushed(r[2])))
	# once you have recorded one of them, the original voice does not turn up for the others
	var yours := l.filter(using)
	return yours if yours else l

## Lines you never want to hear, one key to a row in quiet.txt. Yours wins; otherwise the list this version was built with.
static var _off := {}
static var _off_from := ""
static func _load_off() -> void:
	if _off_from == MINE: return
	_off_from = MINE
	_off = {}
	for d in [MINE, BUILT]:
		if not FileAccess.file_exists(d + "/quiet.txt"): continue
		for q in FileAccess.get_file_as_string(d + "/quiet.txt").split("\n", false): _off[q.strip_edges()] = true
		return

static func is_off(k: String) -> bool:
	_load_off()
	return _off.has(k)

## Switch lines on or off for good. False if it could not be saved.
static func set_off(keys: Array, off_: bool) -> bool:
	_load_off()
	for k in keys:
		if off_: _off[k] = true
		else: _off.erase(k)
	DirAccess.make_dir_recursive_absolute(MINE)
	var f := FileAccess.open(MINE + "/quiet.txt", FileAccess.WRITE)
	if f == null: return false
	f.store_string("\n".join(_off.keys()) + "\n")
	return true

## The recorder is for whoever makes the game: only in the Mac build and the editor.
static func studio() -> bool: return OS.has_feature("studio") or OS.has_feature("editor")

static func mine(k: String) -> String: return "%s/say_%s.wav" % [MINE, k]
static func off(k: String) -> String: return "%s/say_%s.off" % [MINE, k]
static func have(k: String) -> bool: return FileAccess.file_exists(mine(k)) or ResourceLoader.exists("%s/say_%s.wav" % [BUILT, k])
static func using(k: String) -> bool: return have(k) and not FileAccess.file_exists(off(k))

## The sound for a line: your recording, then one that came with the game, then the original voice.
static func find(k: String) -> AudioStreamWAV:
	if using(k):
		if FileAccess.file_exists(mine(k)):
			var w := AudioStreamWAV.load_from_file(mine(k))
			if w and w.get_length() > .05: return w
		var b := "%s/say_%s.wav" % [BUILT, k]
		if ResourceLoader.exists(b): return load(b)
	var o := "res://sounds/say_%s.wav" % k
	return load(o) if ResourceLoader.exists(o) else null

## Save a take for good. The one it replaces is put aside in voices/old, not deleted.
static func keep(k: String, w: AudioStreamWAV) -> bool:
	DirAccess.make_dir_recursive_absolute(MINE + "/old")
	var next := "%s/next.wav" % MINE
	if w.save_to_wav(next) != OK: return false
	if FileAccess.file_exists(mine(k)): DirAccess.rename_absolute(mine(k), "%s/old/say_%s_%d.wav" % [MINE, k, int(Time.get_unix_time_from_system() * 1000)])
	if DirAccess.rename_absolute(next, mine(k)) != OK: return false
	if FileAccess.file_exists(off(k)): DirAccess.remove_absolute(off(k))
	return true

## Go between your recording and the original voice. Your recording stays where it is.
static func swap(k: String) -> void:
	if not have(k): return
	if FileAccess.file_exists(off(k)): DirAccess.remove_absolute(off(k))
	else:
		DirAccess.make_dir_recursive_absolute(MINE)
		var f := FileAccess.open(off(k), FileAccess.WRITE)
		if f: f.store_string("original")

## Clean up a raw take: no rumble, no silence or key clicks at the ends, as loud as the other lines. Null if there is nothing in it.
static func tidy(raw: PackedVector2Array, rate: float) -> AudioStreamWAV:
	var edge := int(rate * .09)          # the key that started it and the key that stopped it
	var n := raw.size() - edge * 2
	if n < rate * .15: return null
	var x := PackedFloat32Array()
	x.resize(n)
	var low := 0.0
	var a := 1 - exp(-TAU * 70 / rate)
	for i in n:
		var v := (raw[i + edge].x + raw[i + edge].y) * .5
		low += (v - low) * a
		x[i] = v - low
	# how loud each hundredth of a second is
	var step := int(rate * .01)
	var e := PackedFloat32Array()
	for i in range(0, n - step, step):
		var q := 0.0
		for j in step: q += x[i + j] * x[i + j]
		e.append(sqrt(q / step))
	var top := 0.0
	for v in e: top = maxf(top, v)
	if top < .004: return null
	var gate := maxf(.002, top * .07)
	var first := -1
	var last := 0
	var sum := 0.0
	var loud := 0
	for i in e.size():
		if e[i] < gate: continue
		# a voice lasts longer than a click
		if i + 3 < e.size() and i > 2 and e[i + 1] < gate and e[i - 1] < gate: continue
		if first < 0: first = i
		last = i
		sum += e[i] * e[i]
		loud += 1
	if loud < 8: return null
	var from := maxi(0, first * step - int(rate * .05))
	var to := mini(n, (last + 1) * step + int(rate * .22))
	var gain := minf(.17 / sqrt(sum / loud), 40.0)
	var fade := rate * .012
	var out := PackedByteArray()
	var ratio := rate / RATE
	var m := int((to - from) / ratio)
	out.resize(m * 2)
	for i in m:
		var p := from + i * ratio
		var k := int(p)
		var v := lerpf(x[mini(k, n - 1)], x[mini(k + 1, n - 1)], p - k) * gain
		v *= minf(1, minf(i, m - i) / fade)
		# the loudest peaks are rounded off, never cut
		if absf(v) > .6: v = signf(v) * (.6 + .3 * tanh((absf(v) - .6) / .3))
		out.encode_s16(i * 2, int(v * 32767))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.data = out
	return w
