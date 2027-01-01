class_name Tune
## Every number you can change with F7, game by game. "Normal" here is the game as designed.
## Each row: name in the code, what it is called, normal, lowest, highest, step, unit, and 1 if it only shows after starting over.
## Units: "%" is a share of normal strength (stored as 1.0 for 100%), "s" seconds, "n" a count, "b" on or off.
static var FILE := "user://tuning.json"

const RUN := ["run", "Walking speed", 1.0, .4, 2.0, .05, "%"]
const HOP := ["hop", "Jump height", 1.0, .4, 2.5, .05, "%"]
const PULL := ["pull", "Gravity", 1.0, .4, 1.6, .05, "%"]
const PUSH := ["push", "Shove strength", 1.0, 0.0, 2.5, .05, "%"]
const DAZE := ["daze", "Stunned by a shove", .4, 0.0, 2.0, .05, "s"]
const WAIT := ["wait", "Wait between shoves", .5, .25, 3.0, .05, "s"]

static func _time(v: float) -> Array: return ["time", "Length of the game", v, 15.0, 120.0, 5.0, "s"]
static func _n(k: String, s: String, v: float, lo: float, hi: float) -> Array: return [k, s, v, lo, hi, 1.0, "n"]
static func _p(k: String, s: String, lo := .3, hi := 2.0) -> Array: return [k, s, 1.0, lo, hi, .05, "%"]
static func _s(k: String, s: String, v: float, lo: float, hi: float, step := .1) -> Array: return [k, s, v, lo, hi, step, "s"]
## This one is only read when the game is set up.
static func _r(q: Array) -> Array: return q + [1]

static var _spec := {}
static func spec() -> Dictionary:
	if _spec: return _spec
	var plat := [RUN, HOP, PULL, PUSH, ["daze", "Stunned by a shove", .38, 0.0, 2.0, .02, "s"], WAIT]
	var walk := [RUN, HOP, PUSH, DAZE, WAIT]
	_spec = {
		conga = [_p("run", "Dancing speed"), _p("ramp", "How much it speeds up", 0, 4), _p("turn", "How sharply you turn"), ["dash", "Dash speed, over dancing", 1.75, 1.0, 3.0, .05, "%"], _s("dasht", "Length of a dash", .55, .1, 1.5, .05), _s("dashw", "Wait between dashes", 1.0, .3, 4), _r(_n("start", "Guests in your line at the start", 2, 1, 8)), _n("most", "Longest line allowed", 30, 4, 40), _n("gold", "Guests a golden one brings", 3, 1, 6), _s("spawn", "A new guest every", .75, .2, 4), _n("guests", "Guests waiting at once", 10, 2, 18), _s("shrink", "Floor starts to shrink after", 7, 0, 30, 1), ["small", "Smallest the floor gets", .34, .2, 1.0, .02, "%"], _s("last", "Longest a round can last", 32, 15, 90, 1), ["self", "Hitting your own line breaks it", 1.0, 0.0, 1.0, 1.0, "b"], _r(_n("rounds", "Rounds", 3, 1, 5))],
		badbatch = [_r(_n("lives", "Lives at the start", 2, 1, 5)), _n("cap", "Most lives you can have", 3, 1, 5), _s("spike", "Time to swap a glass", 7, 3, 20, 1), _s("think", "Time to choose", 9, 3, 30, 1), _n("turns", "Turns before it ends", 12, 4, 40), _s("read", "Pause after each drink", .7, .2, 3), ["call", "How often bots send it back", .42, 0.0, 1.0, .02, "%"]],
		barfight = plat + [_time(50), _r(_n("lives", "Lives", 3, 1, 9)), _p("drunk", "Extra flight for each hit taken", 0, 3), _p("toss", "Speed of thrown bottles"), _s("drops", "A bottle drops about every", 3.4, .6, 10, .2), _s("sign", "The sign swings about every", 9.5, 3, 30, .5), _s("back", "Out of the fight after a fall", 1.1, .2, 5), _s("safe", "Safe after coming back", 1.6, 0, 5), _s("wild", "Wild finish, last", 10, 0, 30, 1)],
		barfight2 = plat + [_time(50), _r(_n("lives", "Lives", 3, 1, 9)), _p("drunk", "Extra flight for each hit taken", 0, 3), _p("toss", "Speed of thrown bottles"), _s("drops", "A bottle drops about every", 3.4, .6, 10, .2), _s("sign", "The sign swings about every", 9.5, 3, 30, .5), _s("back", "Out of the fight after a fall", 1.1, .2, 5), _s("safe", "Safe after coming back", 1.6, 0, 5), _s("wild", "Wild finish, last", 10, 0, 30, 1), _p("rest", "Wait between powers", .2, 3), _p("force", "How hard powers hit", 0, 2.5), _s("tell", "Each power is explained for", 2.2, 0, 6)],
		stumble = [_r(_n("rounds", "Rounds", 3, 1, 6)), _s("time", "Time to get home", 45, 15, 120, 5), _s("peek", "Time to look from above", 3.0, 1, 10, .5), _p("sway", "How far the floor tips", 0, 3), _n("water", "Glasses of water", 4, 0, 8), _n("wet", "Points for a glass of water", 1, 0, 5), _n("gaps", "Extra ways through", 8, 0, 30), _p("run", "Walking speed", .4, 2), PUSH, DAZE, WAIT, _p("turn", "Turning speed with keys or a stick", .3, 2.5), _p("look", "Turning speed with the mouse", .2, 3)],
		bullseye = [_r(_n("darts", "Darts each", 10, 1, 20)), _s("time", "Most time to throw them", 60, 10, 120, 5), _p("fast", "Speed of the lines", .3, 3), _p("ramp", "How much it speeds up", 0, 4), _s("gap", "Wait between darts", .45, .1, 2, .05)],
		poolsharks = [_r(_n("shots", "Shots", 6, 1, 15)), _s("think", "Time to line up", 9, 3, 20, 1), _p("power", "How hard you go", .4, 2), _p("pockets", "Size of the pockets", .8, 1.3), _n("balls", "New balls when fewer than", 5, 0, 7), _p("turn", "How fast your aim turns", .3, 2.5), _p("draw", "How fast the power builds", .3, 2.5)],
		poolsharks2 = [_r(_n("shots", "Shots each", 3, 1, 10)), _s("think", "Time to line up", 9, 3, 20, 1), _p("power", "How hard you go", .4, 2), _p("pockets", "Size of the pockets", .8, 1.3), _n("balls", "New balls when fewer than", 5, 0, 7), _p("turn", "How fast your aim turns", .3, 2.5), _p("draw", "How fast the power builds", .3, 2.5)],
		tower = [["speed", "Swing speed at the start", 1.8, .6, 4.0, .1, "x"], ["ramp", "Faster with each glass", .26, 0.0, .5, .01, "x"], ["quick", "Faster with each perfect drop", .3, 0.0, .8, .02, "x"], ["top", "Fastest swing", 6.4, 2.0, 10.0, .2, "x"], _p("wide", "How far it swings", .4, 1.6), _p("window", "How forgiving a perfect is", .3, 4), _p("grip", "How well glasses grip", .2, 1.15), _s("limit", "Time to drop it", 9, 3, 30, 1)],
		lastcall = [_time(55), _p("flow", "Pouring speed"), _p("ramp", "How much it speeds up", 0, 4), _p("near", "Room for a perfect pour", .3, 3), _p("ok", "Room for a clean pour", .5, 2.5), _n("gold", "A golden glass every", 6, 2, 15), _n("goldx", "Bonus for a golden glass", 2, 0, 6), _n("warm", "Easy glasses before the tricks", 3, 0, 15), _s("slide", "Time for the next glass to arrive", .34, .1, 1.5, .02)],
		usual = [_n("parts", "Things to remember, first order", 4, 3, 5), _p("talk", "How long each part is shown", .4, 2.5), _s("each", "Time to make it, for each part", 3.4, 1.5, 10), _s("again", "Cost of asking again", 4, 0, 15, .5), _p("shake", "How far each shake goes", .4, 3)],
		pour = [_p("flow", "Pouring speed"), _p("rush", "Faster the longer you hold", 0, 3), _s("limit", "Time for each glass", 8, 3, 20, .5), _r(_n("glasses", "Glasses", 5, 1, 7)), _s("hide", "Last glass: the ring hides after", .9, .2, 5), ["spill", "Cost of a spill", .5, .1, 1.0, .05, "%"]],
		topshelf = plat + [_p("flood", "Speed of the spill", 0, 3), _p("ramp", "How much the spill speeds up", 0, 4), _s("surge", "A surge every", 12, 4, 40, 1), _p("surgev", "Height of a surge", 0, 3), _s("float", "Stuck in the spill for", 1.5, .2, 5), _s("melt", "Ice falls after", .9, .2, 5, .1), _r(_s("thaw", "Ice comes back after", 3, .5, 15, .5)), _n("lose", "Olives lost in the spill", 1, 0, 5), _r(_n("gold", "Worth of a golden olive", 3, 1, 10)), _s("wait_", "Time to finish after the first", 6, 1, 30, 1), _r(["high", "Height of the climb", 40.0, 25.0, 110.0, 1.0, "m"]), _r(_n("climbs", "Climbs", 2, 1, 3))],
		topshelf2 = plat + [_p("flood", "Speed of the spill", 0, 3), _p("ramp", "How much the spill speeds up", 0, 4), _s("surge", "A surge every", 12, 4, 40, 1), _p("surgev", "Height of a surge", 0, 3), _s("float", "Stuck in the spill for", 1.5, .2, 5), _s("melt", "Ice falls after", .9, .2, 5, .1), _r(_s("thaw", "Ice comes back after", 3, .5, 15, .5)), _n("lose", "Olives lost in the spill", 1, 0, 5), _r(_n("gold", "Worth of a golden olive", 3, 1, 10)), _s("wait_", "Time to finish after the first", 6, 1, 30, 1), _r(["high", "Height of the climb", 40.0, 25.0, 110.0, 1.0, "m"]), _r(_n("climbs", "Climbs", 2, 1, 3))],
		barcrawl = plat + [_time(45), _p("hit", "How hard traps hit", 0, 2.5), _s("trapt", "Stunned by a trap", .32, 0, 2, .02), _p("traps", "Speed of the traps", .3, 2), _s("back", "Wait after falling in", .6, .1, 4), _s("safe", "Safe after coming back", 1.6, 0, 5), _s("wait_", "Time to finish after the first", 9, 1, 30, 1), _s("place", "Time to place a trap", 15, 5, 40, 1), _r(_n("rounds", "Races", 2, 1, 4))],
		kegking = walk + [_time(55), _r(_n("lives", "Crowns the king has", 4, 1, 9)), ["king", "King's speed, next to a rebel", .72, .3, 1.5, .02, "%"], _p("shake", "King flies further each shove", 0, 4), _p("roll", "Speed of a keg", .4, 2.2), _s("kegw", "Wait between kegs", .72, .3, 4, .04), _p("keg", "How hard a keg hits", 0, 2.5), _s("kegt", "Stunned by a keg", .6, 0, 2), ["slam", "Reach of the king's slam", 2.6, 0.0, 6.0, .1, "m"], _s("slamw", "Wait between slams", 1.6, .4, 6), _s("back", "King's climb back takes", 1.2, .3, 5), _s("safe", "King safe after climbing back", 2, 0, 6)],
		barslide = [_p("power", "Strength of a full slide", .6, 1.6), _p("drag", "How sticky the bar is", .4, 2), _p("meter", "Speed of the power meter"), _p("aim", "How fast you aim"), ["heavy", "Weight of the last big glass", 2.6, 1.0, 8.0, .2, "x"], _n("gold", "Worth of the golden coaster", 3, 0, 10), _p("near", "Size of the golden coaster", .4, 2.5), _r(_n("slides", "Glasses each", 3, 1, 5))],
		tabdodgers = [_time(50), _r(_p("feet", "Everyone's walking speed", .5, 2)), ["keep", "Bartender's speed, next to a guest", 1.38, .7, 2.5, .02, "%"], _r(_n("need", "Drinks the dodgers need", 12, 3, 30)), _r(_n("tabs", "Tabs the bartender needs", 5, 1, 12)), _s("sip", "Time to finish a drink", .9, .2, 4), _s("refill", "A drink comes back after", 4, .5, 15, .5), _r(_n("crowd", "Guests in the crowd", 19, 4, 32)), _s("wrong", "Bartender stuck after a wrong guess", 1.8, 0, 6), _s("caught", "Dodger stuck when caught", 1.6, 0, 6), _s("safe", "Dodger safe after being caught", 3.2, 0, 10), _s("fuss", "Phone or power cut every", 8.5, 3, 30, .5), _s("ring", "The phone rings for", 6, 2, 20, .5), _s("dark", "A power cut lasts", 3.4, 0, 12)],
		bouncer = [_s("time", "Time on the door each", 10, 6, 45, 1), _p("run", "Everyone's walking speed", .4, 2), ["sneak", "Sneaking speed", .82, .3, 1.6, .02, "%"], ["boxed", "Speed under a box", .36, .1, 1.2, .02, "%"], ["guard", "Bouncer's speed", 1.04, .4, 2.0, .02, "%"], _r(["long", "Length of the torch beam", 7.6, 3.0, 14.0, .2, "m"]), _r(_p("beam", "Width of the torch beam", .4, 2.5)), _p("touch", "How close counts as caught", .5, 2), _r(_n("boxes", "Boxes in the room", 9, 0, 16)), _n("in_", "Points for sneaking in", 2, 1, 6), _n("late", "Points in the last 6 seconds", 3, 1, 10), _s("back", "Out after being caught", 1.2, .5, 6)],
		laststool = walk + [_s("least", "Music plays at least", 8, 3, 20, .5), _s("longest", "Music plays at most", 14, 4, 40, .5), _p("spin", "Speed of the record", 0, 2.5), ["trick", "Chance of a false alarm", .7, 0.0, 1.0, .05, "%"], _s("wind", "Record takes to wind down", 2.4, .5, 6), _s("warn", "Stools come up after", .55, .2, 3, .05), _s("camp", "Thrown off for camping after", 1.1, .3, 10)],
		shakeit = walk + [_time(45), _s("fuse0", "Shortest fuse", 6.5, 2, 30, .5), _s("fuse1", "Longest fuse", 12.5, 3, 45, .5), _p("earn", "Points for holding it", .3, 4), ["hold", "Speed while holding it", .84, .4, 1.8, .02, "%"], _s("grace", "Safe after you get it", 1, 0, 5), _p("toss", "Throwing speed", .4, 2), _n("cost", "Points lost if it bursts on you", 5, 0, 20), _n("splash", "Points lost if you get splashed", 2, 0, 20), ["blast", "Reach of the burst", 2.6, 0.0, 7.0, .2, "m"], _s("soak", "Stunned when soaked", 1.1, 0, 4), _s("double", "Double points for the last", 10, 0, 30, 1)],
		traychic = walk + [_p("grip", "Grip on the tray", .2, 5), _p("tilt", "How much your weight tips it", 0, 3), _p("slide", "How much a tilt slides you", 0, 2.5), _p("gust", "Strength of the lurches", 0, 3), _s("gusts", "A lurch about every", 2.7, .8, 10), _p("ramp", "How much it gets worse", 0, 4), _s("last", "Longest a tray can last", 40, 15, 180, 5), _r(_n("stuff", "Bottles on the tray", 3, 0, 8)), _r(_n("rounds", "Trays", 3, 1, 5))],
		maze = [_r(_s("time", "Length of the game", 60, 20, 180, 5)), _p("run", "Walking speed", .4, 2), _n("goal", "Trips home to win", 4, 1, 9), ["carry", "Speed carrying the shaker", .95, .4, 1.6, .02, "%"], _r(_s("shift", "Hedges move every", 8, 3, 30, 1)), _s("warn", "Warning before they move", 1.4, .2, 3), _r(_n("walls", "Hedges in the maze", 52, 15, 60)), _r(_n("moves", "Hedges that move each time", 11, 0, 25)), PUSH, DAZE, _s("rest", "Wait between shoves", 1.9, .3, 6), _s("keep", "Safe after picking it up", 1.8, 0, 6)],
		corkpop = [_time(45), _p("run", "Walking speed", .4, 2), HOP, ["aimrun", "Speed while shaking", .42, 0.0, 1.0, .02, "%"], _p("shot", "Speed of a shot", .4, 2), _n("shots", "Corks in each shot", 1, 1, 7), ["spread", "Spread between corks", .2, .04, .6, .02, "x"], _s("full", "Time to a full shake", .8, .1, 3, .05), _p("kick", "Kickback", 0, 3), _s("cool", "Wait between shots", .28, .1, 3, .02), _r(_n("ammo", "Corks at the start", 2, 0, 8)), _n("most", "Corks you can carry", 3, 1, 8), _s("down", "Time knocked down", .75, 0, 4, .05), _s("safe", "Safe after a knockdown", 1.9, 0, 6), _p("fly", "How far a hit throws you", 0, 3), ["bounce", "Speed kept off a wall", .82, .3, 1.0, .02, "%"], _s("drops", "A new cork every", 2.2, .3, 10), _n("floor", "Corks lying about at once", 9, 2, 25), _s("magnum", "A Big Bubbly every", 12, 3, 45, 1), _n("fan", "Corks in a Big Bubbly shot", 5, 2, 12)],
		bus = [_p("time", "Time to choose", .4, 3), RUN, HOP, PUSH, DAZE, WAIT, _s("fall", "Knocked down when wrong", .7, 0, 3), _n("prize", "Points for getting off", 4, 1, 12), _r(_n("rounds", "Most rides", 3, 1, 9))],
		rocks = plat + [_s("melt", "A cube melts after", .5, .1, 3, .05), _s("calm", "Cubes start to drop by themselves", 9, 0, 45, 1), _p("rate", "How fast they drop", .2, 4), _r(["holes", "Missing cubes, second round on", .14, 0.0, .5, .02, "%"]), _r(_n("rows", "Floors", 4, 2, 4)), _r(_n("rounds", "Rounds", 4, 1, 5))],
		flipcup = plat + [_time(50), _s("rest", "Wait between flips", 2.2, .3, 8), _n("every", "A golden cup every", 5, 2, 12), _n("gold", "Worth of a golden cup", 3, 1, 10), _s("back", "Out after falling in", 1.1, .2, 5), _s("safe", "Safe after coming back", 1, 0, 5)],
		flipcup2 = [_r(_n("goal", "Cups to win", 15, 2, 25)), _s("time", "Longest it can last", 70, 20, 180, 5), _s("sip", "Time to drink one", .85, .1, 4, .05), _p("meter", "Speed of the power meter", .3, 2.5), _p("grav", "Gravity on the cup", .5, 1.6), _p("spin", "Spin on the cup", .5, 1.8), _p("stand", "How easily it counts as standing", .3, 4), ["kinds", "Heavy and light cups", 1.0, 0.0, 1.0, 1.0, "b"]],
		kingscup = [_r(_n("lives", "Drinks before you are out", 4, 1, 12)), _s("race", "Time to do it", 3.4, .8, 8), _s("freeze", "Freeze lasts", 2.6, .5, 8), _s("grace", "Freeze forgives the first", .4, 0, 2, .05), _p("fall", "Length of the waterfall", .4, 4), _s("think", "Time to pick", 6, 2, 30, .5), _n("king", "Drinks in the King's Cup", 3, 1, 8), _r(_n("kings", "Kings in the deck", 3, 1, 4))],
		rackem = [_s("shot", "Time to throw", 7, 3, 30, 1), _n("most", "Turns before the bar closes", 18, 4, 60), _p("meter", "Speed of the power meter", .3, 2.5), _p("aim", "How fast you aim"), _p("reach", "Strength of a full throw", .7, 1.5), _p("arc", "Height of a throw", .7, 1.4), _p("grav", "Gravity on the ball", .6, 1.5), _p("rim", "Bounce off the rim", 0, 1.8), _p("bounce", "Bounce off the table", 0, 1.25), _n("dots", "Dots in the aiming guide", 13, 0, 13), ["again", "Both sink it, go again", 1.0, 0.0, 1.0, 1.0, "b"]],
		ragecage = [_p("speed", "Bouncing speed", .4, 2), _p("ramp", "Harder with a taller stack", 0, 3), _p("window", "How forgiving the timing is", .4, 2), _r(_n("cups", "Cups in the middle", 2, 1, 9)), _s("choose", "Time to choose who gets it", 2.2, 1, 10), _s("pass", "Time for a pass", .45, .15, 2, .05), _s("drink", "Time to drink one from the middle", 2, 1.6, 6), _s("miss", "Wait after a miss", .5, .1, 2, .02), _p("wobble", "How uneven the bounces are", 0, 2)],
		pubgolf = [_p("power", "Strength of a full shot", .5, 1.8), _p("drag", "How slow the grass is", .4, 2.5), _p("meter", "Speed of the power meter", .3, 2.5), _p("aim", "How fast you aim"), _p("wall", "Bounce off walls", .1, 1.2), _p("bump", "How hard you knock rivals", 0, 2.5), _p("cup", "How easily the hole takes you", .6, 2), _p("spin", "Speed of the spinners", 0, 3), _s("wet", "Time lost in the water", .9, .2, 5), _s("par", "Time for each hole", 20, 10, 90, 1), _n("out", "Added if you never get in", 3, 0, 10), _p("sand", "How much sand slows you", 0, 3), _r(_n("holes", "Holes", 3, 1, 3))],
		rings = [RUN, HOP, _time(45), _r(_n("boosts", "Boosts for the whole game", 3, 0, 12)), ["dash", "Speed of a boost", 2.1, 1.2, 4.0, .1, "%"], _s("dasht", "Length of a boost", .55, .1, 2, .05), ["own", "Speed on your own spill", 1.14, .6, 2.0, .02, "%"], _s("wipes", "The cloth comes about every", 8, 2, 30, .5), _s("warn", "Warning before the cloth", 1.3, .3, 4), _s("wipe", "Time for the cloth to cross", .9, .4, 4), _p("cloth", "How hard the cloth hits", 0, 2.5)],
		walkline = [RUN, PUSH, DAZE, _s("wait", "Wait between shoves", 4, .5, 15, .5), _p("show", "Time for the light to run", .3, 3), _s("whole", "Whole way stays lit for", 2.2, 0, 8), _s("limit", "Time to cross", 24, 10, 90, 1), _p("sway", "How much the room sways", 0, 3), ["peek", "One more look halfway", 1.0, 0.0, 1.0, 1.0, "b"], _s("back", "Stunned after a fall", .25, 0, 3, .05), _r(_n("rounds", "Beers", 3, 1, 3))],
		walkline2 = [RUN, _p("show", "Time for the light to run", .3, 3), _s("whole", "Whole way stays lit for", 2.2, 0, 8), _s("limit", "Time to cross", 24, 10, 90, 1), _p("sway", "How much the room sways", 0, 3), ["peek", "One more look halfway", 1.0, 0.0, 1.0, 1.0, "b"], _s("back", "Stunned after a fall", .25, 0, 3, .05), _r(_n("rounds", "Beers", 3, 1, 3))],
		fakeid = [_r(_n("guests", "Guests", 6, 3, 20)), _s("first", "Time for the first guest", 11, 4, 30, .5), _s("last", "Time for the last guest", 8, 2, 30, .5), _n("wrong", "Cost of a wrong call", 2, 0, 6)],
		chandelier = [_r(_n("lives", "Lives", 3, 1, 6)), _s("think", "Time to throw", 7, 3, 20, .5), _p("dodge", "How fast cups slide", 0, 3), _p("charge", "How fast the power builds", .4, 2.5), _p("spin", "How fast the cups turn", .3, 2.5), _p("ramp", "How much it speeds up", 0, 3), _p("window", "How forgiving a cup is", .4, 1.8)],
		baseball = [_r(_n("innings", "Innings", 2, 1, 5)), _n("outs", "Outs before you swap", 2, 1, 5), _p("speed", "Speed of the ball", .4, 2), _p("window", "How forgiving the swing is", .4, 1.8), _s("think", "Time to pick a pitch", 2.5, 1, 10, .5)],
		horserace = [_r(_n("races", "Races", 2, 1, 5)), _r(_n("long", "Length of the track", 8, 5, 12)), _s("pace", "Time between cards", 1.0, .4, 3), _n("push", "Pushes each", 2, 0, 5), _n("pull", "Pulls each", 1, 0, 5), _s("think", "Time to choose", 8, 3, 20, 1)],
		nailedit = [_r(_n("nails", "Kegs each", 6, 1, 8)), _time(80), _p("lift", "How fast the mallet lifts", .4, 2), _p("shake", "How much it shakes", 0, 2.5), _p("deep", "How deep a hit goes", .4, 2), _s("rest", "Time to recover after a miss", .7, 0, 3)],
		medusa = [_r(_n("rounds", "Rounds", 7, 3, 20)), _s("look", "Time to pick somebody", 5.0, 2, 15, .5)],
		governor = [_r(_n("most", "Counts", 4, 1, 10)), _s("beat", "Time to answer", 2.2, .8, 6), _p("ramp", "How much it speeds up", 0, 3), _s("read", "Time to learn a rule", 2.4, 1, 6), _s("think", "Time to make a rule", 8, 3, 20, 1)],
		spoons = [_r(_n("rounds", "Rounds", 3, 1, 12)), _s("wake", "Time to notice a spoon is gone", 12, 3, 40, 1), _s("beat", "Time between cards", 1.1, .5, 4, .05), _p("ramp", "How much it speeds up", 0, 3)],
		pyramid = [_r(_s("learn", "Time to learn the cards", 4, 2, 20, .5)), _s("think", "Time to choose", 6, 2, 20, .5), _s("fast", "How quick gives 1 more", 2.0, .3, 6, .1), _s("peek", "Time to see a new card", 1.8, .5, 6, .1)],
		mexico = [_r(_n("rounds", "Rounds", 2, 1, 6)), _r(_n("rolls", "Most rolls each turn", 3, 1, 5)), _s("think", "Time to choose", 6, 2, 20, .5)],
		highnoon = [_s("least", "Shortest wait for Draw", 1.4, .5, 10), _s("most", "Longest wait for Draw", 6.0, 2, 20), _p("tricks", "How often it tricks you", 0, 1.6), _r(_n("wins", "Rounds to win", 5, 1, 9))],
		lastolive = [_n("soft", "Size of the soft end", 50, 15, 180), ["roll", "How fast it rolls over", .5, 0.0, 5.0, .1, "x"], ["shy", "How much the olive drifts away", 3.0, 0.0, 25.0, .5, "x"], _p("heavy", "How heavy it is to lift", .4, 2.5), _r(_n("wins", "Olives to win", 4, 1, 9))],
		pourdecisions = [["flow", "How fast it pours", .042, .01, .15, .002, "x"], _r(_n("glasses", "Glasses", 7, 1, 12))],
		blindbar = [_s("shuffle", "Time to shuffle", 7.0, 2, 20, .5), _s("slow", "First swap takes", .46, .2, 1, .02), _s("fast", "Fastest swap takes", .23, .1, .8, .01), _s("pick", "Time to pick a cup", 3.5, 1, 10, .5), _s("dark", "Lights stay out for", .8, .2, 3)],
		bubbly = [_time(55), _p("flow", "Pouring speed"), _p("rush", "Faster the longer you hold", 0, 3), _p("slack", "How much can go over", 0, 3), _s("mop", "Time to mop up a spill", 1.3, 0, 5)],
		champagne = [_s("time", "Time for each tower", 18, 8, 60, 1), _p("flow", "Pouring speed", .3, 3), _p("run", "Sliding speed", .4, 2), _p("knock", "How hard bottles knock", 0, 3), _s("jam", "Bottle jams after a spill", 1.1, 0, 5), _r(_n("rounds", "Towers", 3, 1, 5))],
		bill = [_r(_n("rounds", "Bills", 5, 1, 12)), _s("least", "Waiter comes after at least", 6, 2, 20, .5), _s("longest", "Waiter comes by", 13, 4, 30, .5), _s("each", "Pays $1 every", .5, .2, 3, .05), _s("fly", "Time across the table", .5, .25, 2, .02), _s("numb", "Butterfingers last", 1.1, 0, 4), ["fakes", "Chance of a false alarm", .6, 0.0, 1.0, .05, "%"]],
		dancefloor = [_s("dance", "Time to dance", 11, 4, 40, .5), _s("vote", "Time to throw", 5, 2, 15, .5), _s("beat", "Time between the lights changing", .56, .25, 1.5, .02), _r(_n("drinks", "Drinks on the floor", 4, 1, 8)), ["keen", "How much strangers like drinks", .32, 0.0, 1.0, .02, "x"], _r(_n("songs", "Songs", 3, 1, 6))],
		cartderby = [_r(_n("long", "Length of the hill", 500, 200, 1200)), _p("speed", "Speed downhill", .4, 2), _p("push", "Speed from pushing", 0, 3), _p("steer", "How sharply it steers", .4, 2), _s("crash", "Time lost in a crash", .9, .2, 4), _n("drop", "Shopping lost in a crash", 2, 0, 8)],
		hangover = walk + [_time(60), _s("cook", "Time to cook", 2.4, .5, 10), _s("spawn", "A new ingredient every", .7, .2, 4), _n("most", "Ingredients out at once", 9, 3, 16)],
		threeleg = [_s("slow", "Time between steps at the start", .82, .4, 2, .02), _s("fast", "Time between steps at a full run", .5, .3, 1.5, .02), _p("ramp", "How quickly you speed up", 0, 5), _p("window", "How forgiving the timing is", .5, 1.6), _s("fine", "Room for a perfect step", .07, .02, .15, .01), _s("trip", "Time lost pulling two ways", .4, 0, 3), _s("crash", "Time lost walking into things", 1.35, .3, 5, .05), _s("stop", "Rest at each bar", 2.1, 1.5, 6), _p("sway", "How much the drinks sway you", 0, 3)],
	}
	return _spec

static func rows(id: String) -> Array: return spec().get(id, [])

# ---------- what they are set to ----------
static var vals := {}      ## game: {name: number}, only what has been changed
static var _now := {}      ## the same with everything filled in; games hold on to theirs

static func of(id: String) -> Dictionary:
	if not _now.has(id): _now[id] = {}
	if _now[id].is_empty(): _fill(id)
	return _now[id]

static func _fill(id: String) -> void:
	for q in rows(id): _now[id][q[0]] = float(vals.get(id, {}).get(q[0], q[2]))

static func at(id: String, k: String) -> float: return of(id)[k]

static func _fits(q: Array, v: float) -> float:
	# steps are counted from normal, so normal is always one of them
	v = q[2] + roundf((v - q[2]) / q[5]) * q[5]
	return snappedf(clampf(v, q[3], q[4]), .001)

static func _keep(id: String, k: String, v: float) -> void:
	for q in rows(id):
		if q[0] != k: continue
		v = _fits(q, v)
		if not vals.has(id): vals[id] = {}
		if is_equal_approx(v, q[2]): vals[id].erase(k)
		else: vals[id][k] = v
		if vals[id].is_empty(): vals.erase(id)

static func put(id: String, k: String, v: float) -> void:
	of(id)
	_keep(id, k, v)
	_fill(id)
	save()

static func reset(id: String) -> void:
	vals.erase(id)
	of(id)
	_fill(id)
	save()

## Someone else's whole set, or the saved one. Anything odd is left out.
static func take(d) -> void:
	vals = {}
	if d is Dictionary:
		for id in d: if id is String and d[id] is Dictionary:
			for k in d[id]: if k is String and (d[id][k] is float or d[id][k] is int) and is_finite(d[id][k]): _keep(id, k, d[id][k])
	for id in _now: _fill(id)

static func save() -> void:
	var f := FileAccess.open(FILE, FileAccess.WRITE)
	if f: f.store_string(JSON.stringify(vals, "\t"))

static func load_() -> void: take(JSON.parse_string(FileAccess.get_file_as_string(FILE)) if FileAccess.file_exists(FILE) else null)

# ---------- in words ----------
static func say(q: Array, v: float) -> String:
	match q[6]:
		"%": return "%d%%" % roundi(v * 100)
		"b": return "On" if v > .5 else "Off"
		"n": return str(roundi(v))
	var s := ("%.2f" % v).rstrip("0").trim_suffix(".")
	return s + {s = " s", m = " m"}.get(q[6], "")

static func changed(id: String) -> Array: return rows(id).filter(func(q): return vals.get(id, {}).has(q[0])).map(func(q): return "%s %s (normally %s)" % [q[1], say(q, at(id, q[0])), say(q, q[2])])
