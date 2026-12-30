extends Stage
## Main menu.
static var greeted := false
var cast := []
var menu: Array[Btn] = []
var t := 0.0

func _ready() -> void:
	stage()
	for i in 12:
		var back := i % 2
		cast.append(Garnish.make(self, i, Vector3((-2.7 + i * 1.2) * (1.12 if back else 1.0), 0, -1.3 if back else 1.9), .84))
	ui.draw.connect(_paint)
	_menu()
	if not greeted:
		greeted = true
		create_tween().tween_callback(func(): G.say("title")).set_delay(.9)

func _menu() -> void:
	var y := 246.0
	var n := 0
	for r in [["Board game", func(): _start("board")], ["Mini games", func(): _start("mini")], ["Play online", func(): G.go("online")], ["Play with phones", G.phone_card], ["Options", G.options], ["Quit", func(): get_tree().quit()]]:
		var big := n < 3
		var h := 72.0 if big else 50.0
		menu.append(Btn.make(ui, r[0], Vector2(64 + (n % 2) * 14, y), Vector2(360 if big else 300 if n == 3 else 220, h), r[1], n, 44 if big else 32))
		y += h + 10
		n += 1
	for i in menu.size():
		menu[i].focus_neighbor_top = menu[i].get_path_to(menu[i - 1])
		menu[i].focus_neighbor_bottom = menu[i].get_path_to(menu[(i + 1) % menu.size()])
	menu[0].grab_focus()
	G.phones.changed.connect(_phones)
	_phones()

## How many phones are in, on the button itself.
func _phones() -> void:
	var n := G.phones.here().size()
	menu[3].text = "Phones: %d" % n if n else "Play with phones"

func _start(m: String) -> void:
	G.mode = m
	G.go("select")

func _process(dt: float) -> void:
	t += dt
	for i in 12: cast[i].mood = "happy" if fmod(t + i * 1.15, 13.8) < 1.7 else "idle"

func _paint() -> void:
	UI.big(ui, "Cocktail Party", Vector2(ui.size.x / 2, 132), UI.fit("Cocktail Party", 158, ui.size.x - 90))
	UI.hints(ui, [["Up, Down", "Stick", "Choose"], ["Enter", "A", "Select"]])
