class_name Mqtt extends RefCounted
## A tiny message-board client. It is only used for a few seconds while two computers find each other.
signal got(text: String)
var ws := WebSocketPeer.new()
var topic := ""
var key := PackedByteArray()
var up := false
var _sent := false
var _ping := 0.0
var _buf := PackedByteArray()

func _init(url: String, code: String) -> void:
	# the code never leaves the two computers: others see only a scrambled name and scrambled text
	topic = "cocktailparty/" + ("room:" + code).sha256_text().substr(0, 24)
	key = ("key:" + code).sha256_buffer()
	ws.supported_protocols = PackedStringArray(["mqtt"])
	ws.connect_to_url(url)

func poll(dt: float) -> void:
	ws.poll()
	if ws.get_ready_state() != WebSocketPeer.STATE_OPEN:
		up = false
		return
	if not _sent:
		_sent = true
		var b := PackedByteArray([0, 4, 77, 81, 84, 84, 4, 2, 0, 60])
		b.append_array(_str("cp%x" % (randi() ^ Time.get_ticks_usec())))
		_put(0x10, b)
	_ping += dt
	if _ping > 25:
		_ping = 0
		_put(0xC0, PackedByteArray())
	while ws.get_available_packet_count(): _buf.append_array(ws.get_packet())
	while _buf.size() >= 2:
		var n := 0
		var i := 1
		var m := 1
		while true:
			if i >= _buf.size(): return
			n += (_buf[i] & 127) * m
			m *= 128
			i += 1
			if _buf[i - 1] < 128 or i > 4: break
		if _buf.size() < i + n: return
		var kind := _buf[0] >> 4
		var body := _buf.slice(i, i + n)
		_buf = _buf.slice(i + n)
		if kind == 2:
			var b := PackedByteArray([0, 1])
			b.append_array(_str(topic))
			b.append(0)
			_put(0x82, b)
		elif kind == 9: up = true
		elif kind == 3 and body.size() > 2:
			var tl := (body[0] << 8) | body[1]
			var s := _open(body.slice(2 + tl))
			if s != "": got.emit(s)

func say(s: String) -> void:
	if not up: return
	var b := _str(topic)
	b.append_array(_seal(s))
	_put(0x30, b)

func close() -> void: ws.close()

func _str(s: String) -> PackedByteArray:
	var u := s.to_utf8_buffer()
	var b := PackedByteArray([u.size() >> 8, u.size() & 255])
	b.append_array(u)
	return b

func _put(head: int, body: PackedByteArray) -> void:
	var b := PackedByteArray([head])
	var n := body.size()
	while true:
		var d := n % 128
		n /= 128
		b.append(d | (128 if n else 0))
		if n == 0: break
	b.append_array(body)
	ws.send(b)

func _seal(s: String) -> PackedByteArray:
	var u := ("CP1" + s).to_utf8_buffer()
	while u.size() % 16: u.append(0)
	var iv := Crypto.new().generate_random_bytes(16)
	var a := AESContext.new()
	a.start(AESContext.MODE_CBC_ENCRYPT, key, iv)
	iv.append_array(a.update(u))
	a.finish()
	return iv

func _open(b: PackedByteArray) -> String:
	if b.size() < 32 or b.size() % 16 or b.size() > 4096: return ""
	var a := AESContext.new()
	a.start(AESContext.MODE_CBC_DECRYPT, key, b.slice(0, 16))
	var u := a.update(b.slice(16))
	a.finish()
	if u.slice(0, 3) != "CP1".to_utf8_buffer(): return ""
	while u.size() and u[-1] == 0: u.remove_at(u.size() - 1)
	return u.slice(3).get_string_from_utf8()
