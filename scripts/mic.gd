class_name Mic extends Node
## Listens to the microphone for one take. Everything else goes silent meanwhile, so only you are recorded.
const LONGEST := 20.0
static var real := true  ## tests feed in made-up sound and never open the microphone
signal full              ## it has gone on long enough
var on := false
var secs := 0.0
var level := 0.0
var raw := PackedVector2Array()
var mic: AudioStreamPlayer
var cap: AudioEffectCapture

func _init() -> void: process_mode = Node.PROCESS_MODE_ALWAYS
func _exit_tree() -> void: cancel()

func start() -> void:
	raw.clear()
	secs = 0.0
	level = 0.0
	on = true
	AudioServer.set_bus_mute(0, true)
	if not real or mic: return
	if AudioServer.get_bus_index("Mic") < 0:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, "Mic")
		var c := AudioEffectCapture.new()
		c.buffer_length = 1.0
		AudioServer.add_bus_effect(AudioServer.bus_count - 1, c)
	var i := AudioServer.get_bus_index("Mic")
	AudioServer.set_bus_mute(i, true)       # heard by the recorder, not by the room
	cap = AudioServer.get_bus_effect(i, 0)
	cap.clear_buffer()
	mic = AudioStreamPlayer.new()
	mic.stream = AudioStreamMicrophone.new()
	mic.bus = "Mic"
	add_child(mic)
	mic.play()

func _close() -> void:
	if on: AudioServer.set_bus_mute(0, false)
	on = false
	if mic:
		mic.stop()
		mic.queue_free()
		mic = null
	cap = null

## Sound from the microphone, as it comes in.
func hear(f: PackedVector2Array) -> void:
	if not on: return
	raw.append_array(f)
	var m := 0.0
	for i in range(0, f.size(), 4): m = maxf(m, absf(f[i].x + f[i].y) * .5)
	level = maxf(level, m)

## The finished take, cleaned up. Null if nothing came through.
func stop() -> AudioStreamWAV:
	if cap:
		var n := cap.get_frames_available()
		if n: raw.append_array(cap.get_buffer(n))
	_close()
	var w := Voices.tidy(raw, AudioServer.get_mix_rate() if real else 48000.0)
	raw.clear()
	return w

func cancel() -> void:
	_close()
	raw.clear()

func _process(dt: float) -> void:
	level = move_toward(level, 0.0, dt * 1.6)
	if not on: return
	if cap:
		var n := cap.get_frames_available()
		if n: hear(cap.get_buffer(n))
	secs += dt
	if secs > LONGEST: full.emit()

## The meter, for whoever shows it.
func paint(c: CanvasItem, m: Rect2) -> void:
	UI.cut(c, m, Color("0b4a58"), 0, 3)
	var k := clampf(level * 1.5, 0, 1)
	c.draw_rect(Rect2(m.position + Vector2(5, 5), Vector2((m.size.x - 10) * k, m.size.y - 10)), Color("ffc53d") if k < .95 else Color("f03a22"))
	if fmod(secs, 1.0) < .6: c.draw_circle(Vector2(m.position.x + 9, m.position.y - 22), 9, Color("f03a22"), true, -1, true)
	UI.text(c, "Recording  %.1f" % secs, Vector2(m.position.x + 28, m.position.y - 22), 22, UI.INK, UI.body(), 0)
