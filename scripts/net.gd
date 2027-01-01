extends Node
## Playing together. One computer hosts; the others talk straight to it.
## Each player moves their own character at once. The host is the referee for everything shared.
##
## Finding each other: the host makes a code. Both computers ask a public address service what they look
## like from outside, swap that through a scrambled message board named after the code, then connect directly.
signal changed            ## who is here has changed
signal lost(why: String)  ## we are no longer together

const VERSION := "39"
const MOST := 8           ## how many people can play together
const LETTERS := "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"
const BOARDS := ["wss://broker.emqx.io:8084/mqtt", "wss://broker.hivemq.com:8884/mqtt", "wss://test.mosquitto.org:8081/mqtt"]
const STUN := [["stun.l.google.com", 19302], ["stun.cloudflare.com", 3478]]
const PORT := 27415

var on := false           ## playing with others
var host := true          ## this computer is the referee
## A practice game on this screen only. While it runs, the calls games make stay on this computer.
var solo = null
var wired: bool:
	get: return on and not is_instance_valid(solo)
var boss: bool:
	get: return host or is_instance_valid(solo)
var id := 1
var code := ""
var status := ""
var roster := []          ## {id, ch, tag}
var open := false         ## the host lets people in only from the lobby
var epoch := 0            ## goes up with each new screen, so late messages are never misread
var game: Node            ## the mini game or board that is running
var rtt := 0.0
var peer: ENetMultiplayerPeer
var _tick := 0
var links := {}
var ping := {}            ## host: how far away each player is

var _t := 0.0             ## local time
var _off := 0.0           ## how far the host's clock is ahead of ours
var _goal := 0.0
var _best := []
var _beat := 0.0
var _last := 0.0
var _box := {}            ## answers waiting to be read
var _early := []          ## messages for a screen we have not reached yet
var _meets := {}
var _boards: Array[Mqtt] = []
var _udp: PacketPeerUDP
var _me_out := []         ## our address as seen from outside
var _punch := []          ## {ip, port, n}
var _try := {}
var _upnp: Thread
var _mapped := 0
var _run := 0
# coming back after a dropped connection
var last := ""            ## the code or address we last joined with
var sitting := false      ## we are back in, waiting for the next game to start
var toks := {}            ## host: which computer each player is, so it knows an old friend
var away := {}            ## host: seat: the computer that sat there. A bot is playing on for them
var back := {}            ## host: seat: the player waiting to take it again
var _past := {}           ## host: what each computer was called and who they played
var _seen := {}           ## host: when we last heard from each player
var _tok := ""

## The last code we joined with is kept for the evening, so somebody whose game closed can walk straight back in.
func _jot() -> void:
	if OS.has_environment("SHOTS") or last.replace(" ", "").length() != 6: return
	var f := FileAccess.open("user://last_code.txt", FileAccess.WRITE)
	if f: f.store_line("%s %d" % [last.replace(" ", "").to_upper(), int(Time.get_unix_time_from_system())])
func kept() -> String:
	var b := FileAccess.get_file_as_string("user://last_code.txt").strip_edges().split(" ") if FileAccess.file_exists("user://last_code.txt") else PackedStringArray()
	return b[0] if b.size() == 2 and Time.get_unix_time_from_system() - int(b[1]) < 14400 else ""

## A number this computer keeps, so a host can tell that it is the same one coming back.
func tok() -> String:
	if _tok: return _tok
	var f := FileAccess.open("user://seat.txt", FileAccess.READ) if not OS.has_environment("SHOTS") else null
	if f: _tok = f.get_line().left(24)
	if _tok.length() < 8:
		_tok = Crypto.new().generate_random_bytes(8).hex_encode()
		if not OS.has_environment("SHOTS"):
			var w := FileAccess.open("user://seat.txt", FileAccess.WRITE)
			if w: w.store_line(_tok)
	return _tok
# tests only: pretend the connection is worse than it is
var lag := 0.0
var jit := 0.0
var drop := 0.0
var _late := []
var _late_at := 0.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = -100

func _exit_tree() -> void: leave()

# ---------- time ----------
## Seconds on a clock that every computer in the game agrees on.
func clock() -> float: return _t + _off

func ms() -> int: return int(rtt * 1000)

func _process(dt: float) -> void:
	# online, count real time: a computer that freezes for a moment must not fall behind the others
	var tick := Time.get_ticks_usec()
	if on: _t += (tick - _tick) / 1e6 * Engine.time_scale
	elif not get_tree().paused: _t += dt
	_tick = tick
	if on and not host:
		# ease toward the host's clock, never jumping
		var d := _goal - _off
		_off = _goal if absf(d) > .5 else _off + clampf(d, -dt * .06, dt * .06)
	for b in _boards: b.poll(dt)
	_poll()
	for q in _punch:
		q.n -= dt
		q.wait -= dt
		if q.wait <= 0 and peer and peer.host:
			q.wait = .15
			peer.host.socket_send(q.ip, q.port, PackedByteArray([0]))
	_punch = _punch.filter(func(q): return q.n > 0)
	if not on: return
	_beat -= dt
	if _beat <= 0:
		_beat = .4
		if not host: _put(["ping", _t], 1, false)
		elif _me_out and peer and peer.host:
			# keep our door in the router open, for people joining and for anybody who has to come back
			var ip := _me_stun
			if ip: peer.host.socket_send(ip[0], ip[1], _ask_stun())

var _me_stun := []

# ---------- hosting and joining ----------
func make_code() -> String:
	var s := ""
	for i in 6: s += LETTERS[randi() % LETTERS.length()]
	return s

func start_host(quiet := false) -> bool:
	leave()
	_run += 1
	var run := _run
	code = make_code()
	status = "Getting a code"
	var port := PORT
	if not quiet:
		for k in 8:
			_udp = PacketPeerUDP.new()
			if _udp.bind(PORT + k) == OK:
				port = PORT + k
				break
		await _find_me()
		if run != _run: return false
		_udp.close()
		_udp = null
	peer = ENetMultiplayerPeer.new()
	var ok := peer.create_server(port, MOST - 1, 3)
	for k in 6:
		if ok == OK: break
		port += 1
		peer = ENetMultiplayerPeer.new()
		ok = peer.create_server(port, MOST - 1, 3)
	if ok != OK:
		leave()
		status = "This computer would not let the game host"
		return false
	_wire()
	on = true
	host = true
	id = 1
	open = true
	_off = 0
	roster = [{id = 1, ch = 0, seat = 0, name = tidy(G.opt.name)}]
	set_meta("port", port)
	if not quiet:
		_talk(code)
		status = "" if _me_out else "No internet, so only this Wi-Fi can join"
	changed.emit()
	return true

func start_join(c: String) -> bool:
	leave()
	_run += 1
	var run := _run
	c = c.strip_edges()
	last = c
	_jot()
	host = false
	if ":" in c or c.count(".") == 3:
		# a plain address, for a home network or a private network app
		var a := c.split(":")
		status = "Connecting"
		return await _dial([[a[0], int(a[1]) if a.size() > 1 else PORT]], 0, run)
	code = ""
	for l in c.to_upper(): if l in LETTERS: code += l
	if code.length() != 6: return _fail("A code has 6 letters and numbers")
	status = "Looking for the game"
	_udp = PacketPeerUDP.new()
	_udp.bind(0)
	var mine := _udp.get_local_port()
	await _find_me()
	if run != _run: return false
	_udp.close()
	_udp = null
	_talk(code)
	var tag := "%x" % randi()
	_try = {tag = tag, to = []}
	var t := 0.0
	var next := 0.0
	while t < 14 and _try.to.is_empty():
		if t >= next:
			next = t + .8
			_shout({k = "join", tag = tag, at = _places(mine), v = VERSION})
		await get_tree().process_frame
		if run != _run: return false
		t += get_process_delta_time()
	if _try.get("old", false): return _fail("One of you has an older version of the game")
	if _try.to.is_empty(): return _fail("No game found with that code")
	status = "Found it. Connecting"
	for round_ in 3:
		if await _dial(_try.to, mine, run, false): return true
		if run != _run: return false
		status = "Still trying"
		_shout({k = "stuck", tag = tag, at = _places(mine), v = VERSION})
		await get_tree().create_timer(2.5).timeout
		if run != _run: return false
	return _fail("Found the game, but a router is blocking the way")

func _fail(s: String) -> bool:
	leave()
	status = s
	return false

func _dial(to: Array, mine: int, run: int, last := true) -> bool:
	for a in to:
		peer = ENetMultiplayerPeer.new()
		if peer.create_client(a[0], int(a[1]), 3, 0, 0, mine) != OK: continue
		_wire()
		var t := 0.0
		while t < 3.6:
			await get_tree().process_frame
			if run != _run: return false
			t += get_process_delta_time()
			if peer.get_connection_status() == MultiplayerPeer.CONNECTION_DISCONNECTED: break
			if peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED:
				on = true
				id = peer.get_unique_id()
				host = false
				_put(["hello", VERSION, tidy(G.opt.name), tok()], 1)
				var u := 0.0
				while u < 4 and roster.is_empty() and on:
					await get_tree().process_frame
					if run != _run: return false
					u += get_process_delta_time()
				if not on: return false
				if roster.is_empty(): return _fail("The host did not answer")
				for b in _boards: b.close()
				_boards.clear()
				status = ""
				return true
		peer.close()
		peer = null
	if last: return _fail("Nobody answered at that address")
	return false

func leave() -> void:
	_run += 1
	if not host: Tune.load_()      # our own numbers again, not the last host's
	if peer:
		if on and host:
			_put(["bye", "The host closed the game"])
			if peer.host: peer.host.flush()
		elif on:
			# say so, rather than leave the host to work it out from the silence
			_put(["quit"], 1)
			if peer.host: peer.host.flush()
		peer.close()
	peer = null
	for b in _boards: b.close()
	_boards.clear()
	if _udp: _udp.close()
	_udp = null
	if _upnp and _upnp.is_started():
		_upnp.wait_to_finish()
	_upnp = null
	if _mapped:
		var u := UPNP.new()
		var port := _mapped
		_mapped = 0
		var th := Thread.new()
		th.start(func():
			if u.discover(1200, 2) == UPNP.UPNP_RESULT_SUCCESS: u.delete_port_mapping(port, "UDP"))
		th.wait_to_finish()
	on = false
	host = true
	id = 1
	open = false
	_off = 0
	_goal = 0
	rtt = 0
	_best.clear()
	roster.clear()
	sitting = false
	for d in [toks, away, back, _past, _seen]: d.clear()
	ping.clear()
	_box.clear()
	_early.clear()
	_meets.clear()
	_late.clear()
	_punch.clear()
	_play.clear()
	epoch = 0
	status = ""

func _wire() -> void:
	links.clear()
	peer.peer_connected.connect(func(i):
		links[i] = true
		var e := peer.get_peer(i)
		if not e: return
		# left alone, the network layer starts throwing away position updates whenever timing wobbles
		e.throttle_configure(5000, ENetPacketPeer.PACKET_THROTTLE_SCALE, 0)
		# a slow computer can stop answering for a good few seconds while it loads a game. That is not leaving
		e.set_timeout(0, 15000, 30000))
	peer.peer_disconnected.connect(_gone)

func _gone(i: int) -> void:
	links.erase(i)
	if not on: return
	if not host:
		# not while the connection is still being read
		if i == 1: _cut.call_deferred(_run)
		return
	var was := roster.size()
	# keep their seat warm: the same computer can have it back
	for p in G.players: if p.get("owner", 0) == i and toks.has(i): away[p.slot] = toks[i]
	for k in back.keys(): if back[k] == i: back.erase(k)
	for r in roster: if r.id == i and toks.has(i): _past[toks[i]] = r.ch
	toks.erase(i)
	_seen.erase(i)
	roster = roster.filter(func(r): return r.id != i)
	ping.erase(i)
	if roster.size() < was: _drop(i)

## Host: a line that has gone quiet, from a computer that has since come back on another.
func _ghosts(who: String, but: int) -> void:
	for i in toks.keys(): if who and toks[i] == who and i != but and _t - _seen.get(i, 0.0) > 2.5:
		peer.disconnect_peer(i, true)
		_gone(i)

func _cut(run: int) -> void:
	if not on or run != _run: return
	if last == "" or OS.has_environment("CP_NOBACK"):
		_end("Lost the connection to the host")
		return
	# nobody said goodbye, so try to get back in
	leave()
	G.come_back()

func side(i: int) -> bool: return roster.any(func(r): return r.id == i and r.get("side", false))

## Host: whoever is waiting takes their old seat again. Called as everybody moves to a new screen.
func let_in() -> void:
	if back.is_empty(): return
	for k in back:
		if k < G.players.size(): G.players[k].owner = back[k]
		away.erase(k)
	back.clear()
	for r in roster: r.erase("side")
	_share()

func _end(why: String) -> void:
	leave()
	status = why
	lost.emit(why)

## Someone left: a bot takes their place on every screen.
func _drop(i: int) -> void:
	_put(["left", i])
	_left(i)
	_put(["roster", roster, epoch])

func _left(i: int) -> void:
	for p in G.players:
		if p.get("owner", 0) == i:
			p.owner = 0
			G.note(("%s left" if open else "%s dropped out. A bot plays on for them") % p.name)
	changed.emit()

# ---------- meeting through the code ----------
func _talk(c: String) -> void:
	for u in BOARDS:
		var b := Mqtt.new(u, c)
		b.got.connect(_heard)
		_boards.append(b)

func _shout(d: Dictionary) -> void:
	var s := JSON.stringify(d)
	for b in _boards: b.say(s)

func _heard(s: String) -> void:
	var d = JSON.parse_string(s)
	if not d is Dictionary: return
	if host and on and d.get("k") in ["join", "stuck"]:
		if d.v != VERSION:
			_shout({k = "host", tag = d.tag, v = VERSION, at = []})
			return
		for a in d.at:
			if not _punch.any(func(q): return q.ip == a[0] and q.port == int(a[1])): _punch.append({ip = a[0], port = int(a[1]), n = 14.0, wait = 0.0})
			else: for q in _punch: if q.ip == a[0]: q.n = 14.0
		if d.k == "stuck" and not _upnp and not _mapped: _ask_router()
		_shout({k = "host", tag = d.tag, v = VERSION, at = _places(get_meta("port"))})
	elif not host and _try and d.get("k") == "host" and d.tag == _try.tag:
		if d.v != VERSION: _try.old = true
		else:
			var to: Array = d.at
			# on the same home network the inside address is the one that works
			var same: bool = _me_out and to.any(func(a): return a[0] == _me_out[0])
			var inside := to.filter(func(a): return _private(a[0]))
			var outside := to.filter(func(a): return not _private(a[0]))
			_try.to = inside + outside if same or outside.is_empty() else outside

func _private(ip: String) -> bool:
	return ip.begins_with("192.168.") or ip.begins_with("10.") or (ip.begins_with("172.") and int(ip.split(".")[1]) in range(16, 32))

## Every address someone might reach us at.
func _places(port: int) -> Array:
	var a := []
	if _me_out: a.append(_me_out)
	if _mapped and _me_out and _mapped != _me_out[1]: a.append([_me_out[0], _mapped])
	var n := 0
	for ip in IP.get_local_addresses():
		if _private(ip) and n < 3:
			a.append([ip, port])
			n += 1
	return a

func _ask_stun() -> PackedByteArray:
	var b := PackedByteArray([0, 1, 0, 0, 0x21, 0x12, 0xA4, 0x42])
	b.append_array(Crypto.new().generate_random_bytes(12))
	return b

## Ask what address and door number the outside world sees.
func _find_me() -> void:
	_me_out = []
	_me_stun = []
	var ask := []
	for s in STUN: ask.append([IP.resolve_hostname_queue_item(s[0], IP.TYPE_IPV4), s[1]])
	var t := 0.0
	var next := 0.0
	while t < 3.0 and _udp:
		if t >= next:
			next = t + .3
			for a in ask:
				if IP.get_resolve_item_status(a[0]) == IP.RESOLVER_STATUS_DONE:
					var ip := IP.get_resolve_item_address(a[0])
					if ip == "": continue
					_udp.set_dest_address(ip, a[1])
					_udp.put_packet(_ask_stun())
		while _udp and _udp.get_available_packet_count():
			var b := _udp.get_packet()
			var i := 20
			while i + 12 <= b.size():
				var k := (b[i] << 8) | b[i + 1]
				var n := (b[i + 2] << 8) | b[i + 3]
				if k == 0x20 and b[i + 5] == 1:
					var port := ((b[i + 6] << 8) | b[i + 7]) ^ 0x2112
					_me_out = ["%d.%d.%d.%d" % [b[i + 8] ^ 0x21, b[i + 9] ^ 0x12, b[i + 10] ^ 0xA4, b[i + 11] ^ 0x42], port]
					_me_stun = [_udp.get_packet_ip(), _udp.get_packet_port()]
					for a in ask: IP.erase_resolve_item(a[0])
					return
				i += 4 + n + (4 - n % 4) % 4
		await get_tree().process_frame
		t += get_process_delta_time()
	for a in ask: IP.erase_resolve_item(a[0])

## Only when a friend is stuck: ask the host's router to open the door for this game, until the game closes.
func _ask_router() -> void:
	if OS.get_environment("CP_NOROUTER"): return
	var port: int = get_meta("port")
	_upnp = Thread.new()
	_upnp.start(func():
		var u := UPNP.new()
		if u.discover(1500, 2) == UPNP.UPNP_RESULT_SUCCESS and u.get_gateway() and u.get_gateway().is_valid_gateway():
			if u.add_port_mapping(port, port, "Cocktail Party", "UDP", 14400) == UPNP.UPNP_RESULT_SUCCESS: _set_mapped.call_deferred(port))

func _set_mapped(port: int) -> void: _mapped = port

# ---------- messages ----------
## Players write to the host; the host passes things on.
func _put(m: Array, to := 0, sure := true) -> void:
	if not peer or peer.get_connection_status() != MultiplayerPeer.CONNECTION_CONNECTED: return
	if to > 1 and not links.has(to): return
	if to == 0 and host and roster.size() < 2 and m[0] != "bye": return
	peer.set_target_peer(to if host else 1)
	peer.transfer_mode = MultiplayerPeer.TRANSFER_MODE_RELIABLE if sure else MultiplayerPeer.TRANSFER_MODE_UNRELIABLE
	peer.transfer_channel = 1 if sure else 2
	peer.put_packet(var_to_bytes(m))

func _poll() -> void:
	if not peer: return
	peer.poll()
	while peer and peer.get_available_packet_count():
		var from := peer.get_packet_peer()
		var sure := peer.get_packet_mode() == MultiplayerPeer.TRANSFER_MODE_RELIABLE
		var m = bytes_to_var(peer.get_packet())
		if not m is Array or m.is_empty(): continue
		if lag > 0 or drop > 0:
			var at := Time.get_ticks_msec() / 1000.0 + lag + randf() * jit
			if sure:
				# a lost sure message arrives late instead
				if randf() < drop: at += lag * 2 + .03
				_late_at = maxf(_late_at, at)
				at = _late_at
			elif randf() < drop: continue
			_late.append([at, from, m])
		else: _read(from, m)
	if _late:
		var n := Time.get_ticks_msec() / 1000.0
		var due := _late.filter(func(q): return q[0] <= n)
		_late = _late.filter(func(q): return q[0] > n)
		due.sort_custom(func(a, b): return a[0] < b[0])
		for q in due: if peer: _read(q[1], q[2])

var got := {}
func _read(from: int, m: Array) -> void:
	if host: _seen[from] = _t
	got[m[0]] = got.get(m[0], 0) + 1
	match m[0]:
		"ping": _put(["pong", m[1], _t, rtt], from, false)
		"pong":
			var r: float = _t - m[1]
			_best.append([r, m[2] + r / 2 - _t])
			if _best.size() > 12: _best.pop_front()
			var b: Array = _best.reduce(func(a, c): return c if c[0] < a[0] else a)
			rtt = lerpf(rtt, r, .2) if rtt else r
			if _goal == 0: _off = b[1]
			_goal = b[1]
			_put(["ms", rtt], 1, false)
		"ms": if host: ping[from] = m[1]
		"hello":
			if not host: return
			var who: String = str(m[3]).left(24) if m.size() > 3 else ""
			# somebody we have not yet noticed was gone
			_ghosts(who, from)
			var seat_ := -1
			for k in away: if who and away[k] == who and not back.has(k): seat_ = k
			var why := ""
			if m[1] != VERSION: why = "One of you has an older version of the game"
			elif not open and seat_ < 0: why = "That game has already started"
			elif roster.size() >= MOST: why = "That game is full"
			if why:
				_put(["bye", why], from)
				return
			toks[from] = who
			var c: int = _past.get(who, 0)
			if roster.any(func(r): return r.ch == c): c = 0
			while roster.any(func(r): return r.ch == c): c += 1
			var seat := 0
			while roster.any(func(r): return r.seat == seat): seat += 1
			var in_ := {id = from, ch = c, seat = seat, name = tidy(m[2] if m.size() > 2 else "")}
			if not open:
				in_.merge({ch = G.players[seat_].ch, side = true}, true)
				back[seat_] = from
			roster.append(in_)
			_share()
			share_tune()
			G.sfx("join")
			if not open: G.returned(from)
			# they may be back so quickly that their old line still looks alive. Look again in a moment
			var run := _run
			get_tree().create_timer(3.2).timeout.connect(func(): if on and host and run == _run and toks.has(from): _ghosts(who, from))
		"roster":
			var new_ := roster.is_empty()
			roster = m[1]
			sitting = mine().get("side", false)
			if sitting:
				changed.emit()
				return
			# someone who has just walked in starts on the same page as the host. Only then: everybody else
			# turns their own pages, and jumping ahead would leave them one page out for good
			if new_ and m.size() > 2: turn_page(m[2])
			changed.emit()
		"want":
			if host: want(m[1], from)
		"quit":
			if host:
				if peer: peer.disconnect_peer(from)
				_gone(from)
		"tune": if not host: Tune.take(m[1])
		"left": _left(m[1])
		"bye":
			# turned away while knocking is not the same as being thrown out
			if on and not roster.is_empty() or not G.screen or G.at_ != "comeback": _end(m[1])
			else:
				leave()
				status = m[1]
		"go":
			sitting = false
			G.told(m[1])
		"at", "ans", "tell", "st", "wo", "req", "meet", "met": _sort(from, m)

## Messages that belong to one screen: too late is dropped, too early is kept.
func _sort(from: int, m: Array) -> void:
	if sitting: return
	if m[1] < epoch: return
	if m[1] > epoch:
		if _early.size() < 3000: _early.append([from, m])
		return
	match m[0]:
		"ans":
			if host: _pass(from, m)
			_file(m[2], m[3])
		"tell": if game: _tell(m[2], m[3])
		"req": if host: ask_ref(m[2], m[3])
		"st":
			if host: _pass(from, m, false)
			for q in m[3]: _keep(q[0], m[2], q[1])
		"wo": if is_instance_valid(game) and game.has_method("on_world"): game.on_world(m[2], m[3])
		"meet":
			if not _meets.has(m[2]): _meets[m[2]] = {}
			_meets[m[2]][from] = true
		"met": _file(m[2], m[3])

func _pass(from: int, m: Array, sure := true) -> void:
	for r in roster: if r.id != 1 and r.id != from: _put(m, r.id, sure)

func _file(k: String, v) -> void:
	if not _box.has(k): _box[k] = []
	_box[k].append(v)

## A new screen begins everywhere.
func turn_page(n := -1) -> void:
	epoch = n if n >= 0 else epoch + 1
	_box.clear()
	_meets.clear()
	_play.clear()
	var q := _early
	_early = []
	for e in q: _sort(e[0], e[1])

# ---------- the lobby ----------
## A name short enough for a score card. Blank means the character's own name.
static func tidy(s) -> String:
	var out := ""
	for l in str(s).strip_edges(): if l.unicode_at(0) >= 32: out += l
	return out.substr(0, 12).strip_edges()

## The host's numbers for every mini game, sent when someone joins and whenever one is changed.
func share_tune() -> void: if on and host: _put(["tune", Tune.vals])

func _share() -> void:
	_put(["roster", roster, epoch])
	changed.emit()

## Choose a character. First come, first served.
func want(ch: int, who := 0) -> void:
	if who == 0: who = id
	if not host:
		_put(["want", ch], 1)
		return
	if roster.any(func(r): return r.ch == ch and r.id != who): return
	for r in roster: if r.id == who:
		r.ch = ch
	_share()

func mine() -> Dictionary:
	for r in roster: if r.id == id: return r
	return {}

# ---------- tools for the games ----------
## Does this computer move that player? The host moves the bots.
func drives(p: Dictionary) -> bool: return not wired or p.human or (host and p.get("owner", 0) == 0)

func _here() -> int: return epoch

## Everyone gets the host's value. Use it for dice, shuffles and results.
func agree(tag: String, v = null) -> Variant:
	if not wired: return v
	if host:
		_put(["ans", epoch, tag, v])
		return v
	return await _hear(tag)

func _hear(tag: String) -> Variant:
	var e := epoch
	while on and epoch == e:
		if _box.has(tag) and _box[tag]: return _box[tag].pop_front()
		await get_tree().process_frame
	return await _stop()

## A screen that has been left behind simply never carries on.
func _stop() -> Variant:
	await Signal(self, "_never")
	return null
signal _never

func waiting(tag: String) -> bool: return _box.has(tag) and not _box[tag].is_empty()
func take(tag: String) -> Variant: return _box[tag].pop_front()

## One player decides something: they use `mine`, a bot uses `bot`, and everyone gets the answer.
func decide(p: Dictionary, tag: String, mine_: Callable, bot: Callable) -> Variant:
	var e := epoch
	if drives(p):
		var v = await (mine_ if p.human and not G.auto else bot).call()
		if wired and epoch == e: _put(["ans", epoch, tag, v])
		return v
	while on and epoch == e:
		if waiting(tag): return take(tag)
		if drives(p):
			var v = await bot.call()
			_put(["ans", epoch, tag, v])
			return v
		await get_tree().process_frame
	return await _stop()

func answer(tag: String, v) -> void: if wired: _put(["ans", epoch, tag, v])

## Wait until everyone has got here, then carry on at the same moment. Returns that moment.
func meet(tag: String, lead := .12, most := 25.0) -> float:
	if not wired: return clock()
	var e := epoch
	var at: float
	if host:
		if not _meets.has(tag): _meets[tag] = {}
		var t := 0.0
		while t < most and on and epoch == e and not roster.all(func(r): return r.id == 1 or r.get("side", false) or _meets[tag].has(r.id)):
			await get_tree().process_frame
			t += get_process_delta_time()
		if not on or epoch != e: return await _stop()
		_meets.erase(tag)
		var far := 0.0
		for k in ping: far = maxf(far, ping[k])
		at = clock() + lead + minf(far * .75, .4)
		_put(["met", epoch, tag, at])
	else:
		_put(["meet", epoch, tag], 1)
		at = await _hear(tag)
	while on and epoch == e and clock() < at: await get_tree().process_frame
	return at

## Ask the referee to make something happen. It then happens on every screen.
func req(name_: String, a := []) -> void:
	if name_[0] != "_" and is_instance_valid(solo):
		if solo.allow(name_, a): solo.on_ev(name_, a)
		return
	if on and not host: _put(["req", epoch, name_, a], 1)
	else: ask_ref(name_, a)

func ask_ref(name_: String, a: Array) -> void:
	if not is_instance_valid(game) or (name_[0] != "_" and not game.allow(name_, a)): return
	tell(name_, a)

func tell(name_: String, a := []) -> void:
	if name_[0] != "_" and is_instance_valid(solo):
		solo.on_ev(name_, a)
		return
	if on: _put(["tell", epoch, name_, a])
	_tell(name_, a)

## Names that start with _ are about the game itself: ready, skip.
func _tell(name_: String, a: Array) -> void:
	if not is_instance_valid(game): return
	if name_[0] != "_": game.on_ev(name_, a)
	elif game is Mini: game.sys(name_, a)

func world(a: Array) -> void: if wired and host: _put(["wo", epoch, clock(), a], 0, false)

# ---------- smooth rivals ----------
var _play := {}           ## slot: {q = [[time, values]...], late, wait}

func state(list: Array) -> void:
	if wired: _put(["st", epoch, clock(), list], 0, false)

func _keep(slot: int, t: float, v: Array) -> void:
	if not _play.has(slot): _play[slot] = {q = [], late = .05, wait = .09}
	var p: Dictionary = _play[slot]
	if p.q and t <= p.q[-1][0]: return
	p.q.append([t, v])
	if p.q.size() > 40: p.q.pop_front()
	# how late do these tend to arrive? wait just long enough to never run dry
	var l := clock() - t
	p.late = maxf(l, lerpf(p.late, l, .02))

## Where a rival is right now, as [before, after, how far between]. Empty when nothing is known yet.
func read(slot: int, dt: float) -> Array:
	if not _play.has(slot): return []
	var p: Dictionary = _play[slot]
	if p.q.is_empty(): return []
	var goal := clampf(p.late + .036, .05, .4)
	p.wait += clampf(goal - p.wait, -dt * .08, dt * .25)
	var at: float = clock() - p.wait
	while p.q.size() > 2 and p.q[1][0] <= at: p.q.pop_front()
	if p.q.size() == 1: return [p.q[0][1], p.q[0][1], 0.0, minf(.12, maxf(0, at - p.q[0][0]))]
	var a: Array = p.q[0]
	var b: Array = p.q[1]
	if at > b[0]: return [b[1], b[1], 0.0, minf(.12, at - b[0])]
	return [a[1], b[1], clampf((at - a[0]) / maxf(.001, b[0] - a[0]), 0, 1), 0.0]
