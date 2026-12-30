class_name Clean
## The mocktail menu: the same party with nothing stronger than soda. Every word on the screen goes through wash(),
## and the host keeps quiet rather than say a line that mentions alcohol.
const SAME := {
	"Bar Fight" = "Food Fight", "Bar Fight 2" = "Food Fight 2", "Bar Crawl" = "Snack Crawl", "Three-Legged Bar Crawl" = "Three-Legged Race",
	"Pub Golf" = "Party Golf", "Bar Slide" = "Soda Slide", "Rage Cage" = "Cup Chase", "Last Call" = "Last Orders", "Last call! {1}" = "Last orders! {1}",
	"Happy hour" = "Snack time", "Happy hour! Tips for you." = "Snack time! Tips for you.", "Double Shot" = "Double Trouble", "Double shot" = "Double dice",
	"Do not drink the spiked shots" = "Do not drink the salty cups", "Everyone spikes a shot. Bluff your friends." = "Everyone salts a cup. Bluff your friends.",
	"Drink a shot, or slide it to someone" = "Drink a cup, or slide it to someone", "Your turn. Pick a shot" = "Your turn. Pick a cup", "Time to spike a shot" = "Time to salt a cup",
	"Stack a shot without toppling the tower" = "Stack a cup without toppling the tower", "Stack a shot. Topple the tower and you are out." = "Stack a cup. Topple the tower and you are out.",
	"Beer pong. Two against two." = "Cup pong. Two against two.", "Drunk" = "Dizzy", "Drunk dry! The dodgers get away" = "All gone! The dodgers get away", "Pils" = "Cola",
	"Water sobers you up" = "Water steadies you", "Sobered up!" = "Steady now!", "Sober" = "Steady",
}
## Whole words, in this order. A capital stays a capital.
const SWAP := [["cocktail", "mocktail"], ["beer", "soda"], ["lager", "soda"], ["keg", "barrel"], ["champagne", "ginger ale"], ["wine", "juice"], ["tipsy", "wobbly"], ["drunker", "dizzier"], ["drunk", "dizzy"],
	["hammered", "dizzy"], ["sober", "steady"], ["gin", "tonic"], ["rum", "cola"], ["vodka", "lemonade"], ["whiskey", "root beer"], ["tequila", "limeade"], ["bartender", "server"], ["pub", "party"], ["spiked", "salty"], ["spikes", "salts"], ["spike", "salt"], ["booze", "soda"], ["shotgun", "gulp"]]
## The host skips a line with any of these in it.
const HUSH := "(?i)\\b(cocktail|beer|keg|champagne|wine|gin|rum|vodka|whiskey|tequila|drunk|tipsy|hammered|sober|pub|bar crawl|bar fight|rage cage|happy hour|bartender|last call|shots?|booze|spirit|on the house)\\b"

static var _by := {}
static var _hush: RegEx
static var _done := {}

static func wash(s: String) -> String:
	if _done.has(s): return _done[s]
	var out: String = SAME.get(s, "")
	if out == "":
		out = s
		for q in SWAP:
			if not q[0] in out.to_lower(): continue
			if not _by.has(q[0]): _by[q[0]] = RegEx.create_from_string("(?i)\\b%s(s?)\\b" % q[0])
			var hits: Array = _by[q[0]].search_all(out)
			hits.reverse()
			for m in hits:
				var was: String = m.get_string()
				var now: String = q[1] + m.get_string(1)
				if was.left(1) == was.left(1).to_upper(): now = now.left(1).to_upper() + now.substr(1)
				out = out.left(m.get_start()) + now + out.substr(m.get_end())
	if _done.size() > 3000: _done.clear()
	_done[s] = out
	return out

static func hushed(s: String) -> bool:
	if not _hush: _hush = RegEx.create_from_string(HUSH)
	return _hush.search(s) != null
