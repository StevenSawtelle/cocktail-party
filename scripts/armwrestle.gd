extends Duel
## Arm Wrestle. Push, hold or fake, both at once. A push beats a fake and moves the arm two notches. A hold beats a push,
## a fake beats a hold, and those move it one. Get it down on the other side of the barrel.
const WORDS := ["Push!", "Hold!", "Fake!"]
const DOWN := 3.0
var lean_ := 0.0          ## where the arms are: 3 is all the way down on the right, so the left one has won
var show_ := 0.0          ## the same, catching up
var strain := 0.0
var got_ := []            ## what they each did, while it is shown
var got_t := -9.0
var arms := []
var choosing := false

func _ready() -> void:
	spots = [Vector2(-3.0, .9), Vector2(3.0, .9), Vector2(-7.2, -2.6), Vector2(7.2, -2.6)]
	opener = "Push, hold or fake?"
	jeer_line = ["Tickle them", "Push the arm against whoever you did not back"]
	big_ = 1.55
	close_up(17.5, 10.6, Vector3(0, 1.7, .4))
	_begin()

func room_() -> void:
	Rooms.ring(W)
	arms = []

func reset_() -> void:
	lean_ = 0.0
	show_ = 0.0
	got_ = []
	for q in arms: if is_instance_valid(q): q.queue_free()
	arms = []
	for i in 2:
		var c: Color = G.colour(two[i].p)
		var n := Kit.grp(W)
		# a sleeve, a forearm and a big white glove. It turns on its elbow
		Kit.add(n, Kit.lathe([[0, 0], [.34, 0], [.4, .25], [.3, .8], [.24, 1.25], [0, 1.25]], 24), Kit.paint(c.to_html(false), c.darkened(.35).to_html(false)), Vector3.ZERO, 1.0, {line = .0034})
		Kit.add(n, Kit.lathe([[.27, 1.2], [.34, 1.24], [.34, 1.42], [.27, 1.46]], 24), Kit.flat("f03a22" if i == 0 else "0fa39a"), Vector3.ZERO, 1.0, {line = .003})
		arms.append(n)
	var f := Kit.grp(W)
	# the two gloves, thumbs over each other
	Kit.add(f, Kit.ball(), Kit.flat("fff0d0"), Vector3(-.14, 0, 0), Vector3(.34, .38, .34), {line = .0034})
	for k in 4: Kit.add(f, Kit.extrude(Kit.rrect(.4, .15, .07), .12), Kit.flat("ffffff"), Vector3(.1, .23 - k * .155, .34), 1.0, {line = .0026})
	arms.append(f)

func bout() -> int:
	var k := 0
	while absf(lean_) < DOWN and (k < int(tu("goes")) or absf(lean_) < .25):
		k += 1
		await _go(k)
	var w := 0 if lean_ > 0 else 1
	lean_ = DOWN * (1 if w == 0 else -1)
	G.sfx("hit", .7)
	kick(.3)
	Fx.burst(W, Vector3(lean_ * .5, 1.7, 1.6), ["fff0d0", "ffb81c", "a84a1c"], 18, 6.0, .14, 1.5)
	await wait(.5)
	return w

func _go(k: int) -> void:
	got_ = []
	Dress.say(top, "Push, hold or fake?" if two.any(func(s): return s in locals()) else _names())
	choosing = true
	var r := await gather(maxf(1.6, tu("think") * (1 - .05 * k)), _bot)
	choosing = false
	most_ = 0.0
	# nobody pressed: you are holding on
	var a := two.map(func(s): return clampi(int(r[s.p.slot][0]) if r[s.p.slot][0] != null else 1, 0, 2))
	got_ = a
	got_t = now
	board = {}
	var w := -1 if a[0] == a[1] else 0 if (a[0] == 0 and a[1] == 2) or (a[0] == 1 and a[1] == 0) or (a[0] == 2 and a[1] == 1) else 1
	G.sfx("hit", 1.2)
	strain = .35
	await wait(.55)
	if w < 0:
		Dress.say(top, "Stuck!")
		G.sfx("creak")
		strain = .6
	else:
		var n := 2.0 if a[w] == 0 else 1.0
		Dress.say(top, "%s beats %s" % [["A push", "A hold", "A fake"][a[w]], ["a push", "a hold", "a fake"][a[1 - w]]])
		lean_ = clampf(lean_ + (n if w == 0 else -n), -DOWN, DOWN)
		pips[w] += 1
		two[w].g.pop(7)
		two[1 - w].g.pop(-7)
		G.sfx("swish")
		kick(.12)
		if n > 1: G.sfx("creak", 1.2)
		for s in locals(): if s == two[1 - w]: G.buzz(s.p)
	await wait(.85)

func _bot(s: Dictionary) -> void:
	if s not in two:
		say(s, -1)
		return
	if betting: return
	var k := ask_
	await wait(randf_range(.45, 1.25))
	if not choosing or k != ask_: return
	# about to lose: hold on. About to win: push. Otherwise anything, rather a push
	var mine_: float = lean_ * (1 if side_in(s) == 0 else -1)
	var l := [0, 0, 1, 2]
	if mine_ <= -1.5: l = [0, 1, 1, 2, 2]
	elif mine_ >= 1.5: l = [0, 0, 1, 2, 2]
	say(s, l.pick_random())

func _bot_bet(s: Dictionary) -> void:
	await super(s)

func heard(s: Dictionary) -> Variant:
	if betting: return super(s)
	if s not in two: return -1
	if pressed(s, "fwd"): return 0
	if pressed(s, "back"): return 1
	if pressed(s, "left") or pressed(s, "right"): return 2
	return null

func may_jeer() -> bool: return choosing and absf(lean_) < DOWN - .5
func heckle(by: Dictionary, side: int) -> void:
	var s: Dictionary = two[side]
	lob(by, spot(s) + Vector3(0, 1.6, .5), func(n): Kit.add(n, Kit.extrude(Kit.bez(-.1, -.7, [[.5, -.2, .4, .5, 0, .9], [-.4, .5, -.4, -.2, -.1, -.7]]), .06), Kit.flat("ff6f9c"), Vector3.ZERO, 1.0, {line = .003}), func():
		if two.size() < 2 or two[side] != s: return
		lean_ = clampf(lean_ + (.5 if side == 1 else -.5), -DOWN + .5, DOWN - .5)
		s.g.pop(-8)
		pop("Tickled!", s.x, s.z, Color("ff9ac4"), .7)
		G.sfx("blip", 1.5)
		strain = .4)

func _process(dt: float) -> void:
	super(dt)
	strain = maxf(0, strain - dt)
	show_ = lerpf(show_, lean_, 1 - exp(-dt * 9))
	if arms.size() < 3 or not is_instance_valid(arms[2]): return
	var a := show_ / DOWN * 1.12 + sin(now * 31) * .035 * (strain * 2.5 + (.35 if live and fight else 0.0))
	# the elbows stay put on the barrel and the hands go over in an arc between them
	var c := Vector3(sin(a) * 1.35, 1.52 + maxf(.36, cos(a) * 1.7), 1.25)
	for i in 2:
		var e := Vector3(-1.18 if i == 0 else 1.18, 1.52, 1.25)
		var d := c - e
		arms[i].position = e
		arms[i].rotation = Vector3(0, 0, atan2(-d.x, d.y))
		arms[i].scale = Vector3(1, maxf(.2, (d.length() - .12) / 1.46), 1)
	arms[2].position = c
	arms[2].rotation.z = -a

func draw_on() -> void:
	# how far it has to go, as a row of notches over the barrel
	var y := ui.size.y * .705
	for i in 7:
		var v := i - 3
		var on_ := absf(v - lean_) < .3
		var c := Vector2(ui.size.x / 2 + v * 46, y)
		ui.draw_circle(c, 17 if absi(v) == 3 else 13, UI.INK, true, -1, true)
		ui.draw_circle(c, 12 if absi(v) == 3 else 8.5, G.colour(two[0 if v > 0 else 1].p) if absi(v) == 3 else Color("fff0d0"), true, -1, true)
		if on_ or absf(v - lean_) == .5: pass
	var m := Vector2(ui.size.x / 2 + show_ * 46, y)
	ui.draw_circle(m, 15, UI.INK, true, -1, true)
	ui.draw_circle(m, 10.5, Color("ffb81c"), true, -1, true)
	if choosing:
		for s in two: if said.has(s.p.slot) or mine.has(s.p.slot): tag(s, "Ready", Color("ffd84a"), 2.05)
		if not G.auto: for s in locals(): if s in two and not mine.has(s.p.slot): _choices(s)
	elif got_ and now >= got_t and now - got_t < 1.35:
		for i in 2:
			var c := at(spot(two[i]) + Vector3(0, 2.0 * two[i].big, 0))
			var k := 1 + .6 * exp(-(now - got_t) * 14)
			UI.big(ui, WORDS[got_[i]], c + Vector2(0, -8), int(50 * k), Color("ffd84a"), Color("8f1030"))

## The three things you can do, each with its key and what it beats.
func _choices(s: Dictionary) -> void:
	var l := [[["Up", "Up", ""], "Push", "beats a fake, moves 2"], [["Down", "Down", ""], "Hold", "beats a push"], [["Left", "Left", ""], "Fake", "beats a hold"]]
	var w := 252.0
	var two_ := locals().filter(func(q): return q in two).size() == 2
	var x0 := ui.size.x / 2 - (w * 3 + 24) / 2
	var y := ui.size.y - 214
	if two_ and s != me: return
	for i in 3:
		var r := Rect2(x0 + i * (w + 12), y, w, 76)
		UI.cut(ui, r, UI.CREAM, i, 5)
		var kw := UI.keycap(ui, G.cap(s.p, l[i][0]) if not two_ else ["Up", "Down", "Left"][i], r.position + Vector2(16, 38), 30)
		UI.text(ui, l[i][1], r.position + Vector2(30 + kw, 27), 31, UI.INK, null, 0)
		UI.text(ui, l[i][2], r.position + Vector2(30 + kw, 55), UI.fit(l[i][2], 17, w - 44 - kw, UI.body()), UI.INK, UI.body(), 0)
