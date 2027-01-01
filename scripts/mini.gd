class_name Mini extends Stage
## Shared by every mini game: countdown, scoring, drinks, and what happens next.
## Each screen belongs to one player. Rivals appear as characters and score cards only,
## so a rival can be a bot today and a friend on another machine later.
signal over(order: Array)

## How each kind of game is won and lost: every one for themselves, pairs, or one against three.
const KINDS := {ffa = "Free for all", duel = "1 v 1", duo = "2 v 2", solo = "1 v 3"}
const TEAMS := [["Team Tomato", "f03a22"], ["Team Teal", "0fa39a"], ["Watching", "8a7a9a"]]

const LIST := [
	{id = "conga", name = "Conga Line", how = "Grow your line. Hit no one, not even yourself.", feel = "Steering", sips = 1},
	{id = "badbatch", name = "Bad Batch", how = "Water, or tequila? Bluff your friends.", feel = "Bluffing", sips = 1},
	{id = "barfight", name = "Bar Fight", how = "Knock everyone off the motel roof.", feel = "Brawl", sips = 1},
	{id = "barfight2", name = "Bar Fight 2", how = "Same roof. Now everybody has a power.", feel = "Brawl", sips = 1},
	{id = "stumble", name = "Stumble Home", how = "Find your room. The floor will not help.", feel = "Maze", sips = 1},
	{id = "bullseye", name = "Bullseye", how = "Stop two lines. Ten darts each.", feel = "Timing", sips = 1},
	{id = "poolsharks", name = "Pool Sharks", how = "You are the cue ball. Sink your friends.", feel = "Aiming", sips = 1},
	{id = "poolsharks2", name = "Pool Sharks 2", how = "Pool Sharks, one shot at a time.", feel = "Aiming", sips = 1},
	{id = "tower", name = "Tipsy Tower", how = "Stack a shot. Topple the tower and you are out.", feel = "Timing", sips = 1},
	{id = "lastcall", name = "Last Call", how = "Pour fast. Some rings disappear.", feel = "Pouring", sips = 1, alone = true},
	{id = "usual", name = "The Usual", how = "Remember your order. Worst drink is out.", feel = "Memory", sips = 1, alone = true},
	{id = "pour", name = "Perfect Pour", how = "Five pours. Stop at the ring.", feel = "Pouring", sips = 1, off = true},
	{id = "topshelf", name = "Top Shelf", how = "Climb the back bar. Stay above the spill.", feel = "Climbing", sips = 1},
	{id = "topshelf2", name = "Top Shelf 2", how = "Top Shelf, but every jump is the same.", feel = "Climbing", sips = 1, trial = true},
	{id = "barcrawl", name = "Bar Crawl", how = "Set a trap. Then race to the door.", feel = "Racing", sips = 1},
	{id = "kegking", name = "Keg King", how = "One holds the top. Three climb up.", feel = "Brawl", sips = 1, side = "solo"},
	{id = "barslide", name = "Bar Slide", how = "Slide your beer to the edge. Not over it.", feel = "Aiming", sips = 1},
	{id = "tabdodgers", name = "Tab Dodgers", how = "One bartender. Three drinking for free.", feel = "Sneaking", sips = 1, side = "solo", hide = true},
	{id = "bouncer", name = "Bouncer", how = "One guards the door. Three sneak in.", feel = "Sneaking", sips = 1, side = "solo", swap = true, hide = true},
	{id = "laststool", name = "Musical Stools", how = "Music stops. Grab a stool.", feel = "Scramble", sips = 1, voice = "musicalstools"},
	{id = "shakeit", name = "Shake It", how = "Hold it to score. Pass it before it blows.", feel = "Hot potato", sips = 1},
	{id = "traychic", name = "Tray Chic", how = "The tray tips. Stay on it.", feel = "Balance", sips = 1},
	{id = "maze", name = "Hedge Bets", how = "Bring the golden shaker home.", feel = "Chase", sips = 1},
	{id = "corkpop", name = "Cork Pop", how = "Shake, aim, pop. The kick sends you flying.", feel = "Shooting", sips = 1},
	{id = "bus", name = "Ride the Bus", how = "Guess the card with your feet.", feel = "Guessing", sips = 1},
	{id = "rocks", name = "On the Rocks", how = "Every cube you touch melts.", feel = "Survival", sips = 1},
	{id = "flipcup", name = "Flip Cup", how = "Flip the shelves under your rivals.", feel = "Climbing", sips = 1},
	{id = "flipcup2", name = "Flip Cup 2", how = "Drink it. Flick it. Land it standing.", feel = "Timing", sips = 1, side = "duo"},
	{id = "kingscup", name = "King's Cup", how = "Do what the card says. Fast.", feel = "Quick reactions", sips = 1},
	{id = "rackem", name = "Rack 'Em", how = "Beer pong. Two against two.", feel = "Aiming", sips = 1, side = "duo", pair = true},
	{id = "ragecage", name = "Rage Cage", how = "Bounce it in before the next ball catches you.", feel = "Timing", sips = 1},
	{id = "pubgolf", name = "Pub Golf", how = "You are the ball. Three holes.", feel = "Aiming", sips = 1},
	{id = "rings", name = "Spill It", how = "Run rings with a full beer. Flood what you circle.", feel = "Painting", sips = 1},
	{id = "walkline", name = "Walk the Line", how = "One beer, one road. Walk it from memory.", feel = "Memory", sips = 1},
	{id = "walkline2", name = "Walk the Line 2", how = "The same walk from memory. No shoving.", feel = "Memory", sips = 1},
	{id = "threeleg", name = "Three-Legged Bar Crawl", how = "Tied at the ankle. Step together.", feel = "Teamwork", sips = 1, side = "duo", pair = true},
	{id = "fakeid", name = "Fake ID", how = "Check the card. In, or out?", feel = "Spot the fake", sips = 1},
	{id = "chandelier", name = "Chandelier", how = "One ball, one throw. Last cup standing.", feel = "Aim", sips = 1},
	{id = "nailedit", name = "Tap the Keg", how = "Swing the mallet, let the beer out.", feel = "Timing", sips = 1},
	{id = "mexico", name = "Mexico", how = "Keep it, or roll again?", feel = "Dice", sips = 1},
	{id = "baseball", name = "Baseball", how = "Four cups, two teams, one bat.", feel = "Timing", sips = 1, side = "duo"},
	{id = "horserace", name = "Horse Race", how = "Back an ace. Nudge it home.", feel = "Betting", sips = 1},
	{id = "medusa", name = "Medusa", how = "Look at somebody. Hope they look away.", feel = "Bluffing", sips = 1},
	{id = "governor", name = "Cheers, Governor", how = "Count to 21. Then change the rules.", feel = "Memory", sips = 1},
	{id = "spoons", name = "Spoons", how = "Four of a kind. Sneak a spoon.", feel = "Quick hands", sips = 1},
	{id = "pyramid", name = "Pyramid", how = "Remember your own three cards.", feel = "Memory", sips = 1},
	{id = "highnoon", name = "High Noon", how = "Face to face. Pop your cork on Draw.", feel = "Quick reactions", sips = 1, side = "duel", trial = true},
	{id = "lastolive", name = "Last Olive", how = "Hook it, then haul it out.", feel = "Fencing", sips = 1, side = "duel", trial = true},
	{id = "pourdecisions", name = "Pour Decisions", how = "One glass. Everybody pours. Who lets go?", feel = "Nerve", sips = 1, trial = true, off = true},
	{id = "blindbar", name = "Blind Bartender", how = "One hides the shot. Everybody else hunts it.", feel = "Sharp eyes", sips = 1, trial = true},
	{id = "champagne", name = "Champagne Tower", how = "Fill the most glasses. Spill none.", feel = "Pouring", sips = 1, trial = true, off = true},
	{id = "bubbly", name = "Bubbling Over", how = "Fill your tower. Not one drop over.", feel = "Pouring", sips = 1, trial = true},
	{id = "bill", name = "Last One Paying", how = "Holding the bill pays. Until it doesn't.", feel = "Hot potato", sips = 1, trial = true},
	{id = "dancefloor", name = "Dance Floor Freeze", how = "Everybody looks the same. Four are real.", feel = "Bluffing", sips = 1, alone = true, trial = true},
	{id = "cartderby", name = "Shopping Cart Derby", how = "One steers, one pushes. Downhill.", feel = "Teamwork", sips = 1, side = "duo", pair = true, trial = true},
	{id = "hangover", name = "Hangover Kitchen", how = "Cook your breakfast. Or steal one.", feel = "Scramble", sips = 1, trial = true},
]


const KEY_MOVE := ["Arrows", "Stick", "Move"]
const KEY_HOP := ["Space", "A", "Jump"]
const KEY_SHOVE := ["X or click", "X", "Shove"]
## The how to play page: the goal, two or three short tips of one thing each, and what to press on keys or a pad.
## Keep it short. Anything you find out by playing for ten seconds does not belong here.
const HELP := {
	highnoon = {goal = "Pop your cork the moment it says Draw", tips = ["Wait for the word Draw. Other words are a trick", "Too soon and you lose the round", "First to five"], keys = [["Space or click", "A", "Pop"]]},
	lastolive = {goal = "Get four olives out of the glass", tips = ["Jab the red end to hook it, then lift it out", "Hit the skin and the red end swings round to you", "They have got it? Two jabs and it drops"], keys = [["Arrows", "Stick", "Move"], ["Space or click", "A", "Jab"]]},
	pourdecisions = {goal = "Pour the most without a spill", tips = ["You all pour into the same glass", "Let go to keep what you poured", "Still pouring when it spills? Nothing. Last to let go gets 3 more"], keys = [["Space or click", "A", "Hold to pour"]]},
	blindbar = {goal = "Follow the shot. Then hide it yourself", tips = ["Everybody picks at once. Find it for a point", "In the middle, score for each one you fool", "Fake a swap, or cut the lights once"], keys = [["Arrows", "Stick", "Swap, or pick"], ["Space", "A", "Fake a swap"], ["X", "X", "Lights out"]]},
	champagne = {goal = "Fill the most glasses", tips = ["The last drop in a glass takes the point. Gold scores 3", "Pour on the floor and you lose 1", "Climb up and you can pour on their heads"], keys = [["Arrows", "Stick", "Walk, climb"], ["Space or click", "A", "Hold to pour"]]},
	bubbly = {goal = "Fill every glass in your tower", tips = ["Full glasses run over into the ones below", "Let go early. More is still on its way down", "Spill and that tower is lost. Gold scores double"], keys = [["Space or click", "A", "Hold to pour"]]},
	bill = {goal = "Hold the bill, but not for too long", tips = ["Holding it pays you $1 at a time", "The waiter comes? Whoever has it pays the lot", "Grab before it lands and you fumble"], keys = [["Arrows", "Stick", "Send it that way"]]},
	dancefloor = {goal = "Steal drinks. Don't get noticed", tips = ["Step on a drink to pocket it. Move like the crowd", "When the music stops, splash somebody real for 3", "Get splashed and your pocket is empty"], keys = [["Arrows", "Stick", "Dance, or aim"], ["Space or click", "A", "Splash"]]},
	cartderby = {goal = "Most shopping wins", tips = ["One steers, one pushes. You swap halfway", "Ice 1, limes 2, golden bottles 3", "Crash and you drop some"], keys = [["Left, Right", "Stick", "Steer"], ["Space", "A", "Hold to push"], ["X or click", "X", "Hop"]]},
	hangover = {goal = "Serve the most breakfasts", tips = ["Bring what your order shows to your own pan", "Steal from any pan that isn't yours", "All three in? Guard it until it's done"], keys = [KEY_MOVE, KEY_HOP, ["X or click", "X", "Shove or steal"]]},
	conga = {goal = "Be the last line dancing", tips = ["Hit no line, even your own", "Stay off the edge. It closes in"], keys = [["Arrows", "Stick", "Steer"], ["X or click", "X", "Dash. Costs a guest"]]},
	badbatch = {goal = "Don't drink the tequila", tips = ["Everyone secretly swaps one water for tequila", "Drink a glass, or pass it on", "They can send it back. Whoever is wrong loses a life"], keys = [["Arrows", "Stick", "Pick a glass"], ["Space or click", "A", "Choose"]]},
	barfight = {goal = "Knock everyone off the roof", tips = ["The more you get hit, the further you fly", "Throw bottles and stools"], keys = [KEY_MOVE, ["Space", "A", "Jump, twice"], ["X or click", "X", "Shove or throw"]]},
	barfight2 = {goal = "Knock everyone off the roof", tips = ["Everyone has a power of their own", "The more you get hit, the further you fly"], keys = [KEY_MOVE, ["Space", "A", "Jump, twice"], ["X or click", "X", "Shove or throw"], ["C or right click", "B", "Your power"]]},
	stumble = {goal = "Find your own room", tips = ["Remember the way from above", "Everyone has a different room", "Water: 1 point, and steadier feet"], keys = [["Arrows", "Stick", "Walk and turn"], KEY_SHOVE, ["Mouse or Q, E", "Stick", "Look"]], duo = {keys = [["Arrows", "Stick", "Walk and turn"], KEY_SHOVE]}},
	bullseye = {goal = "Score the most with ten darts", tips = ["Press to stop the first line", "Press again to stop the second", "No hurry. Bullseye scores 5"], keys = [["Space or click", "A", "Stop the line"]]},
	poolsharks = {goal = "Knock things into the pockets", tips = ["Ball: 1 point. Player: 2 points", "Fall in by yourself: lose 1", "Everyone shoots at once"], keys = [["Left, Right", "Stick", "Aim"], ["Space or click", "A", "Hold for power, let go"]]},
	poolsharks2 = {goal = "Knock things into the pockets", tips = ["Ball: 1 point. Player: 2 points", "Fall in by yourself: lose 1", "Take turns to shoot"], keys = [["Left, Right", "Stick", "Aim"], ["Space or click", "A", "Hold for power, let go"]]},
	tower = {goal = "Don't topple the tower", tips = ["Topple it and you are out", "Every drop swings faster"], keys = [["Space or click", "A", "Drop"]]},
	lastcall = {goal = "Pour as many as you can", tips = ["Miss the ring and lose 1", "Fading, moving rings score 2", "Golden glasses score 3"], keys = [["Space or click", "A", "Hold to pour"]]},
	usual = {goal = "Remember your order", tips = ["To shake: Left, Right, fast", "Worst drink is out"], keys = [["Arrows", "Stick", "Choose, shake"], ["Space", "A", "Pick"], ["X", "X", "Ask again"]]},
	pour = {goal = "Fill it right to the ring", tips = ["Five glasses. Closest wins", "The last ring disappears"], keys = [["Space or click", "A", "Hold to pour"]]},
	topshelf = {goal = "Climb! Stay above the spill", tips = ["First to the top scores most", "Olives score 1. A dunk costs 1"], keys = [KEY_MOVE, KEY_HOP, ["Down", "Down", "Drop"], KEY_SHOVE]},
	topshelf2 = {goal = "Climb! Stay above the spill", tips = ["Every jump goes the same height", "First to the top scores most", "Olives score 1. A dunk costs 1"], keys = [KEY_MOVE, KEY_HOP, ["Down", "Down", "Drop"], KEY_SHOVE]},
	barcrawl = {goal = "Set a trap, then race to the door", tips = ["Finish early to score more", "Score again when your trap gets someone"], keys = [KEY_MOVE, KEY_HOP]},
	kegking = {goal = "One king. Three rebels", tips = ["King: stay up there until time runs out", "Rebels: knock the king down four times"], keys = [KEY_MOVE, KEY_HOP, ["X or click", "X", "Shove or hurl"]]},
	barslide = {goal = "Slide your beer far, not off", tips = ["Further is better. Off scores 0", "Golden coaster: 3 extra, yours to keep", "Knock your rivals off"], keys = [["Up, Down", "Stick", "Move"], ["Left, Right", "Stick", "Aim"], ["Space or click", "A", "Hold for power"]]},
	tabdodgers = {goal = "Three steal drinks. One catches them", tips = ["Thieves: blend in. Stand by a drink to steal it", "Bartender: tab the thieves, answer the phone", "12 drinks or 5 tabs wins"], keys = [KEY_MOVE, ["X or click", "X", "Hand over a tab"]]},
	bouncer = {goal = "Sneak past the bouncer", duo = {tips = ["Dodge the light. Boxes hide you", "One touch and you are out", "The bots take turns on the door"]}, tips = ["Dodge the light. Boxes hide you", "One touch and you are out", "Everyone guards once"], keys = [KEY_MOVE, ["X or click", "X", "Hide in a box"]]},
	laststool = {goal = "Grab a stool when the music stops", tips = ["Stools land where it flashes", "Don't wait there. You get thrown"], keys = [KEY_MOVE, KEY_HOP, KEY_SHOVE]},
	shakeit = {goal = "Hold the shaker to score", tips = ["Throw it before it bursts", "A burst costs up to 5"], keys = [KEY_MOVE, KEY_HOP, KEY_SHOVE, ["C or right click", "B", "Throw it"]]},
	traychic = {goal = "Be the last one on the tray", tips = ["It tips toward the crowd", "The arrow shows where next"], keys = [KEY_MOVE, KEY_HOP, KEY_SHOVE]},
	corkpop = {goal = "Pop corks at your rivals", tips = ["Longer shake, bigger pop", "Pick up corks to reload"], keys = [["Arrows", "Stick", "Move and aim"], KEY_HOP, ["X or click", "X", "Hold, then let go"]]},
	bus = {goal = "Stand on the right answer", tips = ["Get four in a row to get off", "One wrong and you start again", "Aces are high"], keys = [KEY_MOVE, KEY_HOP, KEY_SHOVE]},
	rocks = {goal = "Be the last one out of the drink", tips = ["Every cube you touch melts", "Four floors. Fall slowly"], keys = [KEY_MOVE, KEY_HOP, KEY_SHOVE]},
	flipcup = {goal = "Reach the glass first", tips = ["Only one colour of shelf is solid", "A flip swaps them for everyone", "Golden glasses score 3"], keys = [KEY_MOVE, KEY_HOP, ["X or click", "X", "Flip"]]},
	flipcup2 = {goal = "Land fifteen cups before they do", tips = ["Hold to drink it. Hold again, let go to flick", "The mark is your last flick"], keys = [["Space or click", "A", "Drink, then flick"]]},
	kingscup = {goal = "Do what the card says", tips = ["Slow or wrong? You drink", "First full mug ends it"], keys = [["Arrows", "Stick", "Pick, or point"], ["Space or click", "A", "Take, or cheers"]]},
	rackem = {goal = "Clear their six cups first", tips = ["The mark shows your last throw", "Both of you score? Throw again", "Both in one cup? Three cups go"], keys = [["Left, Right", "Stick", "Aim"], ["Space or click", "A", "Hold for power"]]},
	ragecage = {goal = "Be the last one in", tips = ["Sink it and your cup moves on", "Get caught and you drink one from the middle", "Drink the death cup and you're out"], keys = [["Space or click", "A", "Bounce, choose"], ["Arrows", "Stick", "Point at a rival"]]},
	pubgolf = {goal = "Get yourself in the hole", tips = ["Everyone plays at once", "Be quick. Use few strokes", "Knock rivals in the water"], keys = [["Left, Right or mouse", "Stick", "Aim"], ["Space or click", "A", "Hold for power"]]},
	rings = {goal = "Soak the most bar", tips = ["You spill wherever you run", "Run a ring to flood it", "Three boosts. That's all"], keys = [KEY_MOVE, KEY_HOP, ["X or click", "X", "Boost"]]},
	walkline2 = {goal = "Walk the road from memory", tips = ["A light shows the safe path once", "First across scores most"], keys = [KEY_MOVE]},
	walkline = {goal = "Walk the road from memory", tips = ["A light shows the safe path once", "First across scores most"], keys = [KEY_MOVE, KEY_SHOVE]},
	threeleg = {goal = "Reach the last bar first", tips = ["Step when the ring closes", "Lean the same way as them", "Golden trays carry you"], keys = [["Left, Right", "Stick", "Lean"], ["Space or click", "A", "Step"]]},
	fakeid = {goal = "Turn away the fakes", tips = ["Check the card against the face and the board", "Be quick. Wrong costs 2", "Old rules still count"], keys = [["Up", "Up", "Let in"], ["Down", "Down", "Turn away"]]},
	chandelier = {goal = "Bounce the ball into their cups", tips = ["Take turns to throw. Three hits and you are out", "Gold hits everyone else", "Not your throw? Slide your cup away"], keys = [["Arrows", "Stick", "Aim, or slide"], ["Space or click", "A", "Hold to charge"]]},
	baseball = {goal = "Score more runs than them", tips = ["Swing as the ball passes a cup", "Far cups score more", "Three misses and you swap"], keys = [["Space or click", "A", "Swing"], ["Arrows", "Stick", "Pick a pitch"]]},
	horserace = {goal = "Bet on the winning ace", tips = ["Each card moves its own suit", "Push yours. Pull the leader back", "The second race counts double"], keys = [["Left, Right", "Stick", "Choose"], ["Space or click", "A", "Push"], ["Down", "Down", "Pull"]]},
	nailedit = {goal = "Tap all your kegs first", tips = ["Lift higher to hit harder", "Let go over the tap"], keys = [["Space or click", "A", "Hold, then let go"]]},
	medusa = {goal = "Don't meet anyone's eyes", tips = ["Pick in secret. Then everyone looks at once", "Eyes meet? Both take one", "Two stare at you? Take one"], keys = [["Arrows", "Stick", "Look"]]},
	governor = {goal = "Count to 21 together", tips = ["Say the next number in turn", "Some numbers get an arrow instead. Remember them", "Fewest mistakes wins"], keys = [["Space or click", "A", "Say the number"], ["Arrows", "Stick", "Do the rule"]]},
	spoons = {goal = "Get four of one number, then sneak a spoon", tips = ["Suits don't matter", "Watch the spoons! Nothing warns you when one goes", "Spoon: 1 point. The four: 1 more"], keys = [["Left, Right", "Stick", "Pick a card"], ["Space or click", "A", "Swap"], ["C or right click", "B", "Take a spoon"]]},
	pyramid = {goal = "Remember your own cards", tips = ["Got the card that turns over? Pick it, and give points away", "Pick fast to give 1 more", "Pick wrong and you take them"], keys = [["Arrows", "Stick", "Pick"], ["Down", "Down", "Don't have it"]]},
	mexico = {goal = "Roll high. Better rolls score more", tips = ["High die first: 6 and 4 is 64", "Doubles beat that. 2 and 1 beats everything", "Up to three rolls. The last one counts"], keys = [["Left, Right", "Stick", "Choose"], ["Space or click", "A", "Roll, or keep"]]},
	maze = {goal = "Bring the shaker to your corner", tips = ["Shove whoever has it", "Flashing hedges move", "First to 3 wins"], keys = [KEY_MOVE, KEY_SHOVE]},
}

const READY := ["R", "Y", "Ready"]
const WATCH := ["V", "RB", "Watch"]
const WHO := ["T", "LB", "Players"]
const TRY := ["Space", "A", "Try it yourself"]
const PATIENCE := 60.0   ## how long everyone waits once somebody is ready
var practice := false    ## this is the try-out copy: nothing in it counts
var tryout: Mini         ## the try-out copy running in front of the real game
var shut := 0.0          ## the try-out's own sweep, 0 to 2
var covered := false     ## the wipe is closed until the room is built
var card_: Postcard
var sides_: Sides        ## who plays whom, when that can be chosen. It shows on the postcard
var late := 0.0
var up := {}             ## who is ready, by seat
var closed := false      ## skipped, so nothing more may happen
var embedded := false
var round_no := 1
var top: Dictionary
var S := []             ## one entry per player: p, g, score, bad, and a score card line
var me: Dictionary      ## the player who owns this screen
var words := ""
var wk := 0.0
var phase := "intro"
var zero := 0.0         ## the shared moment this level began
var beat := 0.0
var knock_ := 0.0       ## camera knock, fading
var team := [0, 0, 0, 0, 0, 0, 0, 0]  ## which side each seat is on, in a team game
var one := -1            ## the seat that plays alone, in a one against three
var won := -1            ## which side won, set by a team game before it finishes
var tabs := ["", ""]     ## what each side is called
var tally := ["", ""]    ## each side's score, shown on its tab
var tips := [10, 6, 3, 1]  ## what the board pays, best first
var asked := {}         ## things we are waiting for the referee to confirm

## A number from this game's F7 page. `tv` is for ones only some games have.
var _t := {}
func tu(k_: String) -> float:
	if _t.is_empty(): _t = Tune.of(_id())
	return _t[k_]
func tv(k_: String, d := 1.0) -> float:
	if _t.is_empty(): _t = Tune.of(_id())
	return _t.get(k_, d)

func _enter_tree() -> void:
	if practice: return
	N.game = self
	if embedded: N.turn_page()

## The referee says whether something may happen. Only the host runs this.
func allow(_n: String, _a: Array) -> bool: return true
## Something has happened. Runs on every screen.
func on_ev(_n: String, _a: Array) -> void: pass
## What rivals need to know about a character, and what the host shares about the level.
func pack(_s: Dictionary) -> Array: return []
func world() -> Array: return []
func on_world(_t: float, _a: Array) -> void: pass

## Ask once, not every frame while the answer is on its way.
func ask(key: String, n: String, a := []) -> void:
	if asked.get(key, -9.0) > N.clock(): return
	asked[key] = N.clock() + .5
	N.req(n, a)

## Send where our characters are, many times a second.
func share(dt: float, rate := 30.0) -> void:
	if not N.wired: return
	if S.size() > 4: rate = minf(rate, 20.0)     # with a full house the host passes on a lot of these
	beat -= dt
	if beat > 0: return
	beat = maxf(beat + 1 / rate, 0)
	var l := []
	for s in S: if N.drives(s.p): l.append([s.p.slot, pack(s)])
	if l: N.state(l)
	if N.boss: N.world(world())

## Same shuffles and layouts on every screen. Build straight after this.
func deal() -> void:
	asked.clear()
	seed(await N.agree("seed", randi()))

# ---------- who is at the controls ----------
## Two people can share this computer, each with their own hand. `me` is the first of them.
func locals() -> Array: return S.filter(func(s): return s.p.human)
## Speak to them as "you"? Not when there are two of you.
func you(s: Dictionary) -> bool: return s == me and not G.duo
func pressed(s: Dictionary, a: String) -> bool: return not G._pause and (Input.is_action_just_pressed(G.k(s.p, a)) or a == "hop" and _hops(s) and Input.is_action_just_pressed(G.k(s.p, "power")))
func holds(s: Dictionary, a: String) -> bool: return not G._pause and (Input.is_action_pressed(G.k(s.p, a)) or a == "hop" and _hops(s) and Input.is_action_pressed(G.k(s.p, "power")))

## The games the mouse can steer: walk toward the pointer, or aim at it. Climbing and fighting on ledges stay on keys.
const MICE := ["conga", "laststool", "shakeit", "traychic", "corkpop", "bus", "rings", "walkline", "walkline2", "hangover", "maze", "tabdodgers", "bouncer",
	"poolsharks", "poolsharks2", "pubgolf", "barslide", "rackem", "chandelier", "lastolive", "champagne", "cartderby"]
func steers(s: Dictionary) -> bool: return G.steers(s.p) and _id() in MICE
## The right button jumps, unless the game has something else for it.
func _hops(s: Dictionary) -> bool: return steers(s) and get("jumps") != false and not help().get("keys", []).any(func(q): return q[1] == "B")
func mouse_() -> Vector2: return get_viewport().get_mouse_position()

## Which way the pointer is from this character along the floor, up to 1 long. Nothing once they are there.
func pointed(s: Dictionary) -> Vector2:
	var m := mouse_()
	var a := cam.project_ray_origin(m)
	var d := cam.project_ray_normal(m)
	if d.y > -.01: return Vector2.ZERO
	var p: Vector3 = a + d * ((s.get("y", 0.0) - a.y) / d.y)
	var v := Vector2(p.x - s.x, p.z - s.z)
	return Vector2.ZERO if v.length() < .4 else (v / .8).limit_length(1)

## Has this player just clicked on somebody? Their seat, or -1.
func poked(s: Dictionary) -> int:
	if G._pause or not G.mouse(s.p) or not Input.is_action_just_pressed(G.k(s.p, "shove")) or not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT): return -1
	var m := mouse_()
	var best := -1
	var far := 78.0
	for o in S:
		if o == s or not o.g.visible: continue
		var d := m.distance_to(at(o.g.position + Vector3(0, .95 * o.get("big", 1.0), 0)))
		if d < far:
			far = d
			best = o.p.slot
	return best
## The small arrow over your own character, with your number in it when there are two of you.
func pointer(a: Vector2, s: Dictionary, c: Color) -> void:
	if G.duo and s.p.human:
		UI.cut(ui, Rect2(a.x - 24, a.y - 38, 48, 30), c, s.p.slot, 3)
		UI.text(ui, "P%d" % (s.p.hand + 1), a - Vector2(0, 23), 20, UI.INK)
		a.y += 6
	ui.draw_colored_polygon(PackedVector2Array([a + Vector2(-17, -17), a + Vector2(17, -17), a + Vector2(0, 7)]), UI.INK)
	ui.draw_colored_polygon(PackedVector2Array([a + Vector2(-10, -13), a + Vector2(10, -13), a + Vector2(0, 1)]), c)
## Either button, for games with only one thing to press.
func tapped(s: Dictionary) -> bool: return pressed(s, "hop") or pressed(s, "shove")
func holding_(s: Dictionary) -> bool: return holds(s, "hop") or holds(s, "shove")
func lean(s: Dictionary, a: String, b: String) -> float:
	if G._pause: return 0.0
	# the keys win for as long as any of them is down
	if steers(s) and not _keyed(s): return pointed(s).x if a == "left" else pointed(s).y
	return Input.get_axis(G.k(s.p, a), G.k(s.p, b))
func _keyed(s: Dictionary) -> bool: return ["left", "right", "fwd", "back"].any(func(q): return Input.is_action_pressed(G.k(s.p, q)))

## Turn an aim. Right always turns it clockwise and left the other way, wherever it points, for as long as you hold:
## slowly at first, for small corrections. A real stick points straight at what you want instead.
func turn_aim(s: Dictionary, a: float, rate: float, dt: float) -> float:
	var v := Vector2(lean(s, "left", "right"), lean(s, "fwd", "back"))
	var by_mouse := steers(s) and not _keyed(s)
	if v.length() > .3 and (by_mouse or _sticky(s)):
		var to := angle_difference(a, v.angle())
		s.spin_ = 0
		return a + clampf(to, -1, 1) * minf(absf(to), rate * (6.0 if by_mouse else 1.5) * dt)
	if by_mouse: return a
	var way := signi(roundi(v.x))
	if way != s.get("spin_", 0): s.spint_ = 0.0
	s.spin_ = way
	if way == 0: return a
	s.spint_ += dt
	return a + s.spin_ * rate * minf(1, .3 + s.spint_ * 1.3) * dt

## Is a stick being pushed, and not a key or a D-pad?
func _sticky(s: Dictionary) -> bool:
	var by: String = G.hands[s.p.hand] if G.duo else "pad" if G.pad() else ""
	if not by.begins_with("pad"): return false
	for d in ([int(by.trim_prefix("pad"))] if G.duo else Input.get_connected_joypads()):
		var r := Vector2(Input.get_joy_axis(d, JOY_AXIS_LEFT_X), Input.get_joy_axis(d, JOY_AXIS_LEFT_Y)).abs()
		if r.length() > .3: return not ((r.x == 0 or r.x == 1) and (r.y == 0 or r.y == 1) or is_equal_approx(r.x, r.y))
	return false

# ---------- sides ----------
func kind() -> String: return info().get("side", "ffa")
func side_of(s: Dictionary) -> int: return team[s.p.slot]
func on_side(k: int) -> Array: return S.filter(func(s): return team[s.p.slot] == k)
func mates(s: Dictionary) -> Array: return S.filter(func(o): return o != s and team[o.p.slot] == team[s.p.slot])
func foes(s: Dictionary) -> Array: return S.filter(func(o): return team[o.p.slot] != team[s.p.slot])
func tint(k: int) -> Color:
	if one >= 0 and k == 0: return G.colour(S[one].p)
	return Color(TEAMS[k][1])

## Settle who is with whom. Call straight after deal(), so every screen agrees.
func draw_sides() -> void:
	won = -1
	one = -1
	tally = ["", ""]
	# what the host picked, if this is not the board. It lasts for every round, except that being on your own goes round
	var pick_: Array = [] if embedded or G.mode == "board" else G.picked(kind())
	if kind() == "duel":
		var l := pick_
		if l.is_empty():
			l = range(S.size())
			l.shuffle()
			l.sort_custom(func(a, b): return int(S[a].p.owner != 0) > int(S[b].p.owner != 0))
		if practice and me.p.slot not in l.slice(0, 2): l = [me.p.slot, l[0]]
		for i in S.size(): team[i] = 2
		for k in 2: team[l[k]] = k
		tabs = [S[l[0]].p.name, S[l[1]].p.name]
	elif kind() == "duo":
		var l := pick_ if pick_ else [0, 2, 1, 3]
		if pick_: l = [l[0], l[2], l[1], l[3]]
		else: l.shuffle()
		for i in 4: team[l[i]] = i % 2
		var two := locals()
		if two.size() == 2 and info().has("pair") and team[two[0].p.slot] != team[two[1].p.slot]:
			# the two of you are partners: swap with whoever has the other place
			var out: Dictionary = S.filter(func(s): return not s.p.human and team[s.p.slot] == team[two[0].p.slot])[0]
			team[out.p.slot] = team[two[1].p.slot]
			team[two[1].p.slot] = team[two[0].p.slot]
		tabs = [TEAMS[0][0], TEAMS[1][0]]
	else:
		# whoever has been the one least often goes next, so it comes round to everybody
		var may := S.filter(func(s): return not (G.duo and s.p.human and info().has("hide")))
		if may.is_empty(): may = S
		var least: int = may.map(func(s): return s.p.get("ones", 0)).min()
		one = may.filter(func(s): return s.p.get("ones", 0) == least).pick_random().p.slot
		if pick_ and round_no == 1 and S[pick_[0]] in may: one = pick_[0]
		elif practice and may.size() < 4: pass
		elif practice: one = me.p.slot if turns_ % 2 == 0 else (me.p.slot + 1 + turns_ / 2 % 3) % 4
		if not practice: S[one].p.ones = S[one].p.get("ones", 0) + 1
		turns_ += 1
		stand_alone(one)
	var d: Array = await N.agree("sides", [one, team])
	one = d[0]
	team = d[1].duplicate()
var turns_ := 0

func stand_alone(i: int) -> void:
	one = i
	for k in 4: team[k] = 0 if k == i else 1

## Show the two sides face to face. In practice the sign says it instead.
func versus(names: Array, jobs: Array, secs := 2.7) -> void:
	tabs = names
	if practice and kind() == "duel":
		Dress.say(top, "%s v %s" % names)
		return
	if practice:
		var l := locals()
		Dress.say(top, "You: " + names[side_of(me)] if not G.duo else ("Both of you: " if l.size() == 2 else "All of you: ") + names[side_of(me)] if l.all(func(s): return side_of(s) == side_of(me)) else "%s v %s" % ([l[0].p.name, l[1].p.name] if l.size() == 2 else names))
		return
	built()
	phase = "versus"
	await N.meet("versus")
	var v := Versus.make(self, [on_side(0), on_side(1)], names, jobs, [tint(0), tint(1)], side_of(me))
	G.sfx("whoosh")
	await wait(.34)
	G.sfx("hit", .8)
	kick(.2)
	var u := 0.0
	while u < secs:
		await get_tree().process_frame
		u += get_process_delta_time()
		if not N.on and u > .5 and G.any_hit(): break
	G.sfx("whoosh", 1.2)
	v.leave()
	await wait(.28)
	v.get_parent().queue_free()

## A team game ends here. The winning side comes first, best player first.
func finish_sides(win: int) -> void:
	won = win
	var o := S.duplicate()
	o.sort_custom(func(a, b): return (team[a.p.slot] == win) if team[a.p.slot] != team[b.p.slot] else a.score > b.score if a.score != b.score else a.p.slot < b.p.slot)
	finish(o)

func crew(l: Array) -> String:
	if l.size() == 1: return l[0].p.name
	if l.size() == 2: return "%s and %s" % [l[0].p.name, l[1].p.name]
	if won < 0: return ", ".join(l.slice(0, -1).map(func(s): return Words.t(s.p.name))) + " and " + Words.t(l[-1].p.name)
	return tabs[team[l[0].p.slot]]

## Things every mini game understands, whatever its own rules.
func sys(n: String, a: Array) -> void:
	match n:
		"_ready":
			if not up.has(a[0]): G.sfx("pick", 1 + a[0] * .08)
			up[a[0]] = true
		"_pick":
			G.keep_pick(kind(), a[0])
			if not sides_: return
			sides_.seats = a[0].duplicate()
			G.sfx("card")
			if a[1] and card_ and phase == "teach": _picture(demo_)
		"_want": G.note("%s wants to skip this game" % G.players[a[0]].name)
		"_skip":
			G.say("skip")
			if closed: return
			closed = true
			G.note("Game skipped")
			if embedded: over.emit([])
			elif N.host:
				# it may have been in the middle of a sweep that nobody is going to finish now
				await G.settle(1.0)
				Mini.next_up()

## Games with room for more than four.
const MANY := ["laststool", "traychic", "rocks", "bus", "shakeit", "corkpop", "barfight", "barfight2", "rings", "walkline", "walkline2", "conga", "medusa", "topshelf", "topshelf2", "barcrawl", "flipcup", "fakeid"]
## Where the i-th of everybody stands when they start in a ring.
func ringed(i: int, rx: float, rz: float) -> Vector2:
	var a := (i + .5) * TAU / S.size() + PI / 2
	return Vector2(cos(a) * rx, sin(a) * rz)

## A row across, no wider than this.
func across(i: int, gap: float, wide: float) -> float: return (i - (S.size() - 1) / 2.0) * minf(gap, wide / maxi(1, S.size() - 1))

static func roomy(id: String) -> bool: return G.players.size() < 5 or id in MANY

## Games that work with whoever is playing. Two people on one screen cannot keep a secret from each other.
## With four people there is no bot left to play the one who must not see the screen.
static func fits() -> Array:
	var here_ := G.players.filter(func(p): return p.human).size()
	return LIST.filter(func(q): return not q.has("trial") and not q.has("off") and roomy(q.id) and not (here_ > 1 and q.has("alone")) and not (here_ > 3 and q.has("hide")))

## Games still being tried out. They have a tab of their own, and never turn up on the board.
static func trials() -> Array:
	var here_ := G.players.filter(func(p): return p.human).size()
	return LIST.filter(func(q): return q.has("trial") and not q.has("off") and roomy(q.id) and not (here_ > 1 and q.has("alone")))

## The game after this one in the list, and round again to the first.
static func after(id: String) -> Dictionary:
	var l := trials() if trials().any(func(q): return q.id == id) else fits()
	for i in l.size(): if l[i].id == id: return l[(i + 1) % l.size()]
	return l[0]

static func next_up() -> void:
	G.say("next")
	open_up(after(G.mini).id)

## On to a game from the list.
static func open_up(id: String) -> void:
	G.mini = id
	G.fresh()
	G.go(id)

## On the board every mini game counts, so only dev mode can drop one there.
func can_skip() -> bool: return not closed and (not embedded or G.dev()) and phase not in ["done", "press"]

func help() -> Dictionary:
	for k in HELP: if get_script().resource_path.ends_with("/%s.gd" % k): return HELP[k].merged(HELP[k].duo, true) if G.duo and HELP[k].has("duo") else HELP[k]
	return {}

func controls() -> Array: return help().get("keys", [])

## Every game starts here: a postcard of the game you can practise in, then the real thing.
func _begin() -> void:
	if me.is_empty(): me = S.filter(func(s): return s.p.human)[0]
	var again := G.again
	if not practice: G.again = false
	if not practice and not again and help() and (G.opt.learn or N.on or Sides.asks(_id())): await teach()
	if not closed: _play()

## The practice round is this same game, run privately in the postcard's picture with bots. Nothing in it counts.
func teach() -> void:
	phase = "teach"
	if me.is_empty(): me = S.filter(func(s): return s.p.human)[0]
	var auto_: bool = G.auto
	auto_was = auto_
	if not auto_ or G.drill > 0:
		set_process(false)
		set_process_unhandled_input(false)
		visible = false
		ui.get_parent().visible = false
		if not embedded and Sides.asks(_id()): sides_ = Sides.of(_id())
		card_ = Postcard.make(self)
		G.then("g_" + info().get("voice", _id()))
		if G._dice.randf() < .3: G.then("teach")
		_picture(not auto_)
	var u := 0.0
	var still_ := 0.0       # how long nobody here has touched anything
	var out_ := 0.0         # how long everybody here has been out
	var asked_ := {}
	if N.host and N.on:
		for i in G.still_up: N.tell("_ready", [i])
		G.still_up = []
	while true:
		await get_tree().process_frame
		if closed: return
		var d := get_process_delta_time()
		u += d
		for s in locals():
			var now_: bool = u > G.drill if auto_ else pressed(s, "ready")
			if up.has(s.p.slot) or u < .4 or u < asked_.get(s.p.slot, 0.0) or not now_: continue
			choose_(false)
			asked_[s.p.slot] = u + .5
			N.req("_ready", [s.p.slot])
		var left := G.players.filter(func(p): return p.owner and not up.has(p.slot))
		if left.is_empty(): break
		if not auto_ and u > .4 and Input.is_action_just_pressed("skip") and not G._pause: G._skip()
		if closed: return
		if card_ and not auto_ and not G._pause and u > .4 and not (sides_ and sides_.open):
			var mine_ := locals().filter(func(s): return not up.has(s.p.slot))
			still_ += d
			for s in mine_: for k in ["hop", "shove", "left", "right", "fwd", "back"]: if holds(s, k): still_ = 0.0
			if demo_:
				if mine_.any(func(s): return tapped(s)):
					still_ = 0.0
					out_ = 0.0
					_picture(false)
			elif Input.is_action_just_pressed("watch") or still_ > IDLE or mine_.is_empty(): _picture(true)
			else:
				# nobody here can play any more: start the practice over
				out_ = out_ + d if tryout.phase == "play" and tryout.locals().all(func(s): return tryout.sat_out(s)) else 0.0
				# out for good: soon. Only finished early, or away for a moment: give the round a chance to come back to them
				if out_ > (2.4 if tryout.locals().all(func(s): return tryout.beaten(s)) else 9.0):
					out_ = 0.0
					_picture(false)
		if card_ and not auto_ and not G._pause and u > .4: _choosing()
		# nobody can hold up the party for ever
		if up: late += d
		if N.host and late > PATIENCE: for p in left: N.tell("_ready", [p.slot])
	if card_:
		# long enough to see the last stamp land, then straight in
		await wait(.3)
		while G.busy: await get_tree().process_frame
		if closed: return
		await G.cover()
		if closed: return
		_stop_practice()
		visible = true
		ui.get_parent().visible = true
		cam.make_current()
		set_process(true)
		set_process_unhandled_input(true)
		covered = true
	phase = "intro"
	await N.meet("set")

## Whoever is hosting can move people about, right on the card.
func can_choose() -> bool: return sides_ != null and N.host and not sides_.seats.is_empty()

func _choosing() -> void:
	if not can_choose(): return
	var hit_ := func(a: String) -> bool: return Input.is_action_just_pressed(a)
	if not sides_.open:
		if hit_.call("who"): choose_(true)
		return
	var n := sides_.many()
	if n > 1: for q in [["left", -1], ["right", 1]]: if hit_.call(q[0]):
		sides_.at = posmod(sides_.at + q[1], n)
		G.sfx("blip")
	for q in [["fwd", -1], ["back", 1]] + ([["left", -1], ["right", 1]] if n == 1 else []): if hit_.call(q[0]):
		sides_.next(q[1])
		_picked()
	if hit_.call("swap"):
		sides_.shuffle()
		_picked()
	elif hit_.call("who") or hit_.call("ui_accept") or hit_.call("hop"): choose_(false)

## Start or stop moving people about. The practice waits, then starts again with whoever is in it now.
func choose_(on_: bool) -> void:
	if not can_choose() or sides_.open == on_: return
	sides_.open = on_
	G.sfx("pick")
	if on_:
		sides_.was = sides_.seats.duplicate()
		G.pour_sound(false)
		if is_instance_valid(tryout): tryout.process_mode = Node.PROCESS_MODE_DISABLED
	elif sides_.seats != sides_.was: N.tell("_pick", [sides_.seats, true])
	# at the end of the frame, so the press that closed this is not a move in the game as well
	elif is_instance_valid(tryout): tryout.set_deferred("process_mode", Node.PROCESS_MODE_INHERIT)

func _picked() -> void: N.tell("_pick", [sides_.seats, false])

const IDLE := 45.0       ## leave the practice alone this long and it goes back to showing you
var demo_ := false       ## the picture is playing itself, as an example
var auto_was := false

## Put a fresh game in the picture: an example that plays itself, or one for you to practise in.
func _picture(show_: bool) -> void:
	if is_instance_valid(tryout):
		if N.solo == tryout: N.solo = null
		G.pour_sound(false)
		# gone at the end of this frame, whole, so nothing it was waiting for wakes up without it
		tryout.call_deferred("free")
	demo_ = show_
	G.auto = show_ or auto_was
	tryout = get_script().new()
	tryout.practice = true
	N.solo = tryout
	card_.sub.add_child(tryout)

## Is there nothing left for this player to do? Out of lives, knocked out, or already finished.
func sat_out(s: Dictionary) -> bool:
	if beaten(s) or s.get("done", false): return true
	return self is Arena and is_instance_valid(s.g) and not s.g.visible

func beaten(s: Dictionary) -> bool: return s.get("gone_", false) or s.get("lives", 1) <= 0 or get("gone") is Array and s in get("gone")

func _stop_practice() -> void:
	if demo_: G.auto = auto_was
	demo_ = false
	if is_instance_valid(tryout) and N.solo == tryout: N.solo = null
	if is_instance_valid(card_):
		# the game inside may be part way through something, so it goes at the end of the frame and not under its own feet
		var l: Node = card_.get_parent()
		l.process_mode = Node.PROCESS_MODE_DISABLED
		l.visible = false
		l.queue_free()
	card_ = null
	tryout = null

func _exit_tree() -> void:
	if demo_: G.auto = auto_was
	demo_ = false
	if tryout and N.solo == tryout: N.solo = null

## The room is ready to be seen.
func built() -> void:
	if not covered: return
	covered = false
	G.uncover()

## The paper sweep between scenes. A practice game only sweeps its own picture.
func sweep() -> void:
	if not practice:
		await G.cover()
		return
	G.pour_sound(false)
	G.music(false)
	shut = .001
	var tw := create_tween()
	tw.tween_property(self, "shut", 1.0, .3)
	await tw.finished

func unsweep() -> void:
	if not practice: G.uncover()
	else: create_tween().tween_property(self, "shut", 2.0, .3).from(1.001)

func swept() -> bool: return shut > 0 and shut <= 1 if practice else G.busy

## What a row of the controls is called for whoever is at this computer.
## The game's picture, for the game list and the postcard's stamp. tests/icons.gd makes them.
static var _icons := {}
static func icon(id: String) -> Texture2D:
	if not _icons.has(id): _icons[id] = load("res://art/icons/%s.png" % id)
	return _icons[id]

static func caps(k: Array) -> Array:
	var l := []
	for p in G.players:
		if not p.human: continue
		var c := G.cap(p, k)
		if c not in l: l.append(c)
	return l if l else [k[0]]

## Where the game stands, top right: which round it is and how many there are, so nobody wonders when it ends.
## what: "Round", or what a round is called in this game.
var stand_ := [0, 0, ""]
func stands(k: int, n: int, what := "Round") -> void: stand_ = [k, n, what] if not practice else [0, 0, ""]
func paint_stands() -> void:
	if stand_[1] < 2 or practice: return
	var last: bool = stand_[0] >= stand_[1]
	UI.corner(ui, Words.t("Last %s" % stand_[2].to_lower() if last else "%s %d of %d" % [stand_[2], stand_[0], stand_[1]]), last)

## The controls, small, in the corner for the whole game.
func paint_keys() -> void: UI.legend(ui, controls(), 138.0 if top.has("node") and top.node.visible else 30.0)

static func make(id: String) -> Mini: return load("res://scripts/%s.gd" % id).new()

func info() -> Dictionary:
	for m in LIST: if get_script().resource_path.ends_with("/%s.gd" % m.id): return m
	return {name = "", sips = 1}

## Anything a game adds to its page on the postcard. Gives back how tall it is.
func page(_ci: CanvasItem, _p: Vector2, _k: float) -> float: return 0.0

func title() -> String: return info().name

## Seconds left, shown as a drink in the sign. The last five of a long clock tick.
func drain(left: float, most: float) -> void:
	if practice: return
	var was: float = top.get("left", 99.0)
	if most > 15 and left < 5 and left > 0 and ceili(left) < ceili(was) and was < 6: G.sfx("tick", 1.2)
	Dress.time(top, left, most)

func countdown(how: String) -> void:
	var fresh_ := covered    # straight from practice: no need to explain it again
	built()
	if practice:
		zero = N.clock()
		phase = "play"
		return
	phase = "intro"
	zero = await N.meet("count")
	if round_no == 1 and not fresh_: _announce()
	Dress.say(top, title() if embedded or G.rounds == 1 else "Round %d of %d" % [round_no, G.rounds])
	if not fresh_: await wait(.7)
	Dress.say(top, how)
	phase = "count"
	# three shots, knocked back one by one
	three = 0.0
	for i in 3:
		G.sfx("tick")
		await wait(.6)
	words = "Go!"
	wk = 0
	G.sfx("go")
	G.remark("go")
	phase = "play"
	_clear_words()

func _id() -> String: return get_script().resource_path.get_file().get_basename()
func _announce() -> void: G.say("g_" + info().get("voice", _id()))

func _clear_words() -> void:
	await wait(.6)
	if words == "Go!": words = ""

## order is best first. Hands out points, the drink, and moves on.
## Did these two really do equally well? The score on the card decides, so nobody loses on something they cannot see.
## Games where people go out one at a time say otherwise.
func tied(a: Dictionary, b: Dictionary) -> bool: return a.score == b.score

## What decides it between two on the same score, in order: what is compared, which way, and how to say it.
const TIES := {
	conga = [["total", 1, "most guests"]], barcrawl = [["caught", 1, "most trapped"], ["late_", 1, "last race"]],
	barfight = [["kos", 1, "most knockouts"], ["drunk", -1, "least hit"]], barfight2 = [["kos", 1, "most knockouts"], ["drunk", -1, "least hit"]],
	badbatch = [["nerve", 1, "best bluffs"]], barslide = [["late_", 1, "longest slide"]], bouncer = [["grabs", 1, "most caught"]],
	bus = [["best", 1, "longest run"]], corkpop = [["downs", -1, "fewest times hit"]], stumble = [["secs", -1, "quickest home"]], bullseye = [["near_", -1, "closest darts"]], poolsharks = [["sunk_", 1, "most sunk"]], poolsharks2 = [["sunk_", 1, "most sunk"]],
	spoons = [["fours", 1, "most fours"]], flipcup = [["falls", -1, "fewest falls"]], kingscup = [["quick", -1, "quickest"]], lastcall = [["bad", -1, "fewest missed"]],
	pubgolf = [["shots", -1, "fewest strokes"]], rings = [["big_", 1, "biggest flood"]],
	rocks = [["total", 1, "longest dry"]], shakeit = [["burst", -1, "fewest bursts"]], topshelf = [["late_", 1, "last climb"]], topshelf2 = [["late_", 1, "last climb"]], bubbly = [["lost", -1, "fewest spilled"]], traychic = [["late_", 1, "last tray"]],
	chandelier = [["hits_", 1, "most cups hit"]], medusa = [["caught_", 1, "most caught"]], walkline = [["falls", -1, "fewest falls"]], walkline2 = [["falls", -1, "fewest falls"]], fakeid = [["right", 1, "most right"]], maze = [["late_", 1, "nearest the shaker"]],
	pourdecisions = [["last_", 1, "last to let go most"]], blindbar = [["eye_", 1, "most found"]],
	champagne = [["gold_", 1, "most golden glasses"]], bill = [["paid_", -1, "fewest bills paid"]], dancefloor = [["hits_", 1, "best aim"]], hangover = [["stole_", 1, "most stolen"]]}
var because := ["", ""]   ## what settled first place and last place, when the scores were level
## After its own reasons a game asks who got to their score first, and after that who was quicker with their answers.
func _split(a: Dictionary, b: Dictionary) -> Array:
	var held: bool = a.has("lives") or _id() == "kingscup"
	for q in TIES.get(_id(), []) + [["since_", -1, "longest clean run" if a.get("few", false) else "held out longest" if held else "got there first"], ["quick_", -1, "quickest"]]:
		var d: float = (a.get(q[0], 0) - b.get(q[0], 0)) * q[1]
		if absf(d) > .0001: return [d > 0, q[2]]
	return []

## Sort out everybody who is level, as far as it can be done.
func _untie(order: Array) -> Array:
	because = ["", ""]
	if won >= 0: return order
	var o := order.duplicate()
	var z := o.size() - 1
	for k in z: for i in z:
		if not tied(o[i], o[i + 1]): continue
		var w := _split(o[i], o[i + 1])
		if w and not w[0]:
			var x: Dictionary = o[i]
			o[i] = o[i + 1]
			o[i + 1] = x
	for e in [[0, 0, 1], [1, z - 1, z]]: if tied(o[e[1]], o[e[2]]):
		var w := _split(o[e[1]], o[e[2]])
		if w: because[e[0]] = w[1]
	return o

## Everyone's place, best first: 0, 0, 2, 3 when two of them share first.
func places(order: Array) -> Array:
	var l := [0]
	for i in range(1, order.size()): l.append(l[i - 1] if won < 0 and tied(order[i], order[l[i - 1]]) and _split(order[i], order[l[i - 1]]).is_empty() else i)
	return l
var place := [0, 1, 2, 3, 4, 5, 6, 7]

func finish(order: Array) -> void:
	order = _untie(order)
	place = places(order)
	for s in S: s.erase("since_")
	if practice:
		phase = "wait"
		G.sfx("ding")
		if kind() == "duel": Dress.say(top, "%s wins. Again!" % tabs[won])
		else: Dress.say(top, ("A tie. Again!" if place[1] == 0 else "%s wins. Again!" % order[0].p.name) if won < 0 else "%s: %s!" % [tabs[won], "they win" if G.duo or side_of(me) != won else "you win"])
		await wait(1.6)
		_play()
		return
	if closed: return
	if N.on:
		var d: Array = await N.agree("order", [order.map(func(s): return s.p.slot), S.map(func(s): return s.score), S.map(func(s): return s.card), won, place, because])
		order = d[0].map(func(i): return S[i])
		for i in S.size(): S[i].merge({score = d[1][i], card = d[2][i]}, true)
		won = d[3]
		place = d[4]
		because = d[5]
	if closed: return
	phase = "done"
	var v: Verdict
	if won >= 0: v = _toast_sides(order)
	else:
		# a tie is a tie: everyone level at the top wins, and everyone level at the bottom loses
		var n := order.size()
		var last_: int = place[n - 1]
		var up_ := range(n).filter(func(i): return place[i] == 0).map(func(i): return order[i])
		var down := range(n).filter(func(i): return place[i] == last_ and last_ > 0).map(func(i): return order[i])
		var pay := tips.duplicate()
		tips.resize(n)
		for i in n:
			# a point for everybody you finished ahead of
			order[i].p.pts += n - 1 - place[i]
			tips[i] = pay[mini(place[i], 3)]
		for s in up_:
			s.g.mood = "happy"
			s.p.wins += 1
		for s in down: s.g.mood = "sad"
		if up_.size() > 1: G.say("tie")
		else: G.say("won_%d" % order[0].p.ch)
		if up_.size() == 1 and G.last_win == order[0].p.slot and Voices.ways("streak"): G.then("streak")
		elif G.opt.who & G.LOSER and down.size() == 1: G.then("lost_%d" % order[-1].p.ch)
		G.last_win = order[0].p.slot if up_.size() == 1 else -1
		v = _verdict(up_, down, info().sips, order)
	Dress.say(top, v.lines[0])
	G.sfx("win")
	kick(.2)
	await wait(3.0)
	if closed: return
	phase = "press"
	v.hint = G.icon("Press A") if G.pad() else G.press()
	var t := 0.0
	while t < 5.0:
		await get_tree().process_frame
		t += get_process_delta_time()
		if G.any_hit(): break
	if N.on:
		words = ""
		v.hint = "Waiting for the rest"
		await N.meet("next", .02)
	if closed: return
	if not embedded and round_no < G.rounds: v.get_parent().queue_free()
	closed = true
	if embedded: over.emit(order.map(func(s): return s.p))
	elif round_no < G.rounds:
		closed = false
		round_no += 1
		_play()
	else: G.go("results")

## The losing side drinks together. Losing alone costs more than losing in company.
func _toast_sides(order: Array) -> Verdict:
	var up_ := order.filter(func(s): return side_of(s) == won)
	var down := order.filter(func(s): return side_of(s) != won)
	if kind() == "duel": down = down.filter(func(s): return side_of(s) == 1 - won)    # nobody drinks for watching
	tips = [8, 8, 2, 2] if up_.size() == 2 else [12, 2, 2, 2] if up_.size() == 1 else [7, 7, 7, 2]
	for s in up_:
		s.g.mood = "happy"
		s.p.wins += 1
		s.p.pts += [0, 4, 3, 2][up_.size()]
	for s in down: s.g.mood = "sad"
	G.last_win = -1
	G.say(["", "onewin", "pairwin", "crowdwin"][up_.size()])
	if not G.opt.who & G.LOSER: pass
	elif up_.size() == 3: G.then("lost_%d" % down[0].p.ch)
	else: G.then("pairlost" if down.size() == 2 else "crowdlost")
	return _verdict(up_, down, info().sips if down.size() == 1 else 1, order)

## What the number on a card counts, where it is not points, and whether you want more of it.
const COUNTS := {ragecage = "Last one in wins", pubgolf = "Fewest strokes wins", kingscup = "Fewest drinks wins", badbatch = "Most lives left wins", barfight = "Most lives left wins", barfight2 = "Most lives left wins"}

## Everybody's score for the end card, best first. In a team game that is each team's.
func _score_rows(v: Verdict, order: Array) -> void:
	if won >= 0 and tally[0] != "":
		for k in [won, 1 - won]: v.rows.append({name = tabs[k], score = tally[k], c = tint(k), place = 0 if k == won else 1, who = order.filter(func(s): return side_of(s) == k).map(func(s): return s.p)})
		_tip_rows(v, order)
		return
	for i in order.size():
		var s: Dictionary = order[i]
		v.rows.append({name = s.p.name, score = str(int(tv("lives", 5)) - s.score if s.has("mug_") and not s.has("lives") else s.score), c = G.colour(s.p), place = place[i] if won < 0 else -1, who = [s.p]})
	if won < 0: v.rule = COUNTS.get(_id(), "Fewest drinks wins" if order[0].get("few", false) else "Most points wins")
	_tip_rows(v, order)

## On the board a game also pays, so the card says what is on its way.
func _tip_rows(v: Verdict, order: Array) -> void:
	if embedded: for r in v.rows: r.tips = tips[order.find_custom(func(s): return s.p == r.who[0])]

## The big popup. Hands out the drinks too, so it always says what really happened.
func _verdict(up_: Array, down: Array, n: int, order: Array) -> Verdict:
	var owe := owed(up_, down, n, order)
	var l := ["%s win%s!" % [crew(up_), "s" if up_.size() == 1 else ""], "%s lose%s" % [crew(down), "s" if down.size() == 1 else ""] if down else "Nobody loses", ""]
	if won < 0 and up_.size() > 1: l[0] = "%s tie!" % crew(up_) if up_.size() == 2 else "Everybody ties!" if up_.size() == S.size() else "Three-way tie!" if up_.size() == 3 else "A %d-way tie!" % up_.size()
	var took := {}
	for s in order:
		if not owe.has(s.p.slot): continue
		var had: int = s.p.sips
		G.drink(s.p, owe[s.p.slot])
		took[s.p.slot] = s.p.sips - had
	l[2] = _bill(took, down)
	var v := Verdict.make(self, up_.map(func(s): return s.p), down.map(func(s): return s.p), l, UI.CREAM, took.keys())
	_score_rows(v, order)
	if won < 0: v.why = because.map(func(q): return "Tie-break: " + q if q != "" else "")
	return v

## Who drinks and how much, by seat. Nobody pays twice for one game: the biggest one counts.
func owed(up_: Array, down: Array, n: int, order: Array) -> Dictionary:
	var owe := {}
	if G.opt.who & G.LOSER: for s in down: owe[s.p.slot] = n
	if G.opt.who & G.WINNER: for s in up_: owe[s.p.slot] = maxi(1, owe.get(s.p.slot, 0))
	if G.opt.who & G.BOTTED:
		for i in order.size():
			var s: Dictionary = order[i]
			if not s.p.owner: continue
			var beaten: bool = s in down and up_.any(func(o): return not o.p.owner) if won >= 0 else order.slice(0, place[i]).any(func(o): return not o.p.owner)
			if beaten: owe[s.p.slot] = maxi(1, owe.get(s.p.slot, 0))
	return owe

## The same, in words. took is what each of them really has to drink, after the limit.
func _bill(took: Dictionary, down: Array) -> String:
	if took.is_empty(): return "Nobody drinks"
	var wet := took.keys().filter(func(k): return took[k] > 0)
	var losers := down.map(func(s): return s.p.slot)
	var just: bool = took.size() == losers.size() and took.keys().all(func(k): return k in losers)
	if wet.is_empty(): return "and have water" if just and down.size() > 1 else "and has water" if just else "Water all round"
	var n: int = took[wet[0]]
	var same: bool = wet.all(func(k): return took[k] == n)
	if just and same: return "and takes %s" % G.drinks(n) if down.size() == 1 else "and take %s each" % G.drinks(n)
	var names := wet.map(func(k): return Words.t(S[k].p.name))
	if not same: return "Drinks: " + ", ".join(wet.map(func(k): return "%s %d" % [Words.t(S[k].p.name), took[k]]))
	if wet.size() == S.size(): return "Everyone takes %s" % G.drinks(n)
	if wet.size() == 1: return "%s takes %s" % [names[0], G.drinks(n)]
	return "%s take %s each" % [", ".join(names.slice(0, -1)) + " and " + names[-1], G.drinks(n)]

func _play() -> void: pass

## A short knock of the camera when something lands.
func kick(a: float) -> void: if G.opt.shake: knock_ = maxf(knock_, a)

func _process(dt: float) -> void:
	wk += dt
	# when each score last moved, for settling ties
	var ms := Time.get_ticks_msec()
	for s in S: if s.has("score") and s.get("was_") != s.score:
		s.was_ = s.score
		s.since_ = ms
	if three >= 0: three = three + dt if three < 3 else -1.0
	if knock_ > 0 and cam:
		knock_ = move_toward(knock_, 0, dt * .9)
		cam.h_offset = sin(wk * 71) * knock_
		cam.v_offset = cos(wk * 59) * knock_ * .8
	ui.queue_redraw()

var three := -1.0        ## time since the three starting shots arrived, or less than 0
func paint_words() -> void:
	if phase == "teach": return
	if three >= 0:
		var k := minf(1.35, ui.size.x / 950) * 3.0
		var u := three / .6
		var gone_ := maxf(0, u - 3.3) * 4
		if gone_ < 1: UI.shots(ui, Vector2(ui.size.x / 2, ui.size.y * (.35 - gone_ * .5)), 3 - u, 3, k * minf(1, .4 + three * 6))
	if not practice and phase in ["intro", "count", "play"]:
		paint_keys()
		paint_stands()
	if words != "":
		UI.big(ui, words, Vector2(ui.size.x / 2, ui.size.y * .46), int(190 * (1 + .5 * exp(-wk * 12))))

## Four score cards along the bottom. Yours is larger. In a team game each side stands together under its own tab.
const NOTED := ["bus"]     ## the few games where a line under the name tells you something you cannot see
func paint_cards() -> void:
	# in practice the postcard already lists everyone underneath, and at the end the big card does
	if practice or phase in ["done", "press"]: return
	var duel_ := kind() == "duel"     # two cards: whoever is watching has nothing to count
	var sided: bool = tabs[0] != "" and not duel_
	var gap := 46.0 if sided else 0.0
	var n := 2 if duel_ else S.size()
	# more than four: narrower cards, with the name along the top and the score under it
	var slim := n > 4
	var space := 8.0 if slim else 14.0
	var more := 10.0 if slim else 20.0
	var w := minf(270, (ui.size.x - (40 + space * (n - 1) if slim else 70.0) - more * locals().size() - gap) / n)
	var x := ui.size.x / 2 - (w * n + space * (n - 1) + more * locals().size() + gap) / 2
	var l := on_side(0) + on_side(1) if sided or duel_ else S
	var from := x
	for i in l.size():
		var s: Dictionary = l[i]
		if sided and i and side_of(s) != side_of(l[i - 1]):
			_tab(0, from, x - space)
			x += gap
			from = x
		var mine: bool = s.p.human
		var r := Rect2(x, ui.size.y - (92 if mine else 78), w + (more if mine else 0.0), 80 if mine else 66)
		x += r.size.x + space
		if s.get("hot", false): UI.cut(ui, r.grow(12 if not slim else 7), Color("ffd84a"), s.p.slot, 6)
		UI.cut(ui, r, G.colour(s.p), s.p.slot, 6 if mine else 4)
		var mid := r.size.y * .5 - 1
		if slim:
			var base := r.position.y + r.size.y * .68
			UI.text(ui, s.p.name, Vector2(r.position.x + 13, r.position.y + r.size.y * .29), UI.fit(s.p.name, 22, r.size.x - 26), UI.INK, null, 0)
			if s.has("mug_"): UI.mug(ui, Vector2(r.end.x - 34, base), s.mug_, int(tv("lives", 5)), .72)
			else: UI.text(ui, str(s.score), Vector2(r.end.x - 14, base), 34 if mine else 30, UI.INK, null, 2)
			if s.get("few", false): _few(Vector2(r.position.x + 24, base), .9)
			continue
		var note_: String = s.card if _id() in NOTED else ""
		# in games where the fewest wins, a glass beside the number says what is being counted
		if s.get("few", false): _few(r.position + Vector2(r.size.x - 34 - UI.display().get_string_size(str(s.score), HORIZONTAL_ALIGNMENT_LEFT, -1, 46 if mine else 38).x, r.size.y * .45), 1.15 if mine else 1.0)
		UI.text(ui, s.p.name, r.position + Vector2(18, mid - (12 if note_ != "" else 0)), UI.fit(s.p.name, 28 if mine else 25, r.size.x - 96), UI.INK, null, 0)
		if s.has("mug_"): UI.mug(ui, r.position + Vector2(r.size.x - 46, r.size.y * .47), s.mug_, int(tv("lives", 5)), 1.1 if mine else .95)
		else: UI.text(ui, str(s.score), r.position + Vector2(r.size.x - 20, r.size.y * .45), 46 if mine else 38, UI.INK, null, 2)
		UI.text(ui, note_, r.position + Vector2(18, mid + 14), 17, UI.INK, UI.body(), 0)
	if sided: _tab(1, from, x - space)

func _few(c: Vector2, k: float) -> void:
	var g := PackedVector2Array([c + Vector2(-9, -12) * k, c + Vector2(9, -12) * k, c + Vector2(6.5, 12) * k, c + Vector2(-6.5, 12) * k])
	ui.draw_colored_polygon(g, UI.CREAM)
	ui.draw_colored_polygon(PackedVector2Array([c + Vector2(-8, -6) * k, c + Vector2(8, -6) * k, c + Vector2(6, 11) * k, c + Vector2(-6, 11) * k]), Color("f03a22"))
	g.append(g[0])
	ui.draw_polyline(g, UI.INK, 2.5, true)

func _tab(k: int, a: float, b: float) -> void:
	if Words.watching: Words.seen[tabs[k]] = Rect2()
	var s: String = Words.t(tabs[k]) + ("  " + tally[k] if tally[k] != "" else "")
	var w := UI.display().get_string_size(Words.t(s), HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x + 40
	var r := Rect2((a + b) / 2 - w / 2, ui.size.y - 124, w, 34)
	UI.cut(ui, r, tint(k), k, 4)
	UI.text(ui, s, r.get_center(), 22, UI.CREAM if tint(k).get_luminance() < .4 else UI.INK)
