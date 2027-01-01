extends Node
## Test driver: presses real keys and saves pictures. Not included in the exported game.
var dir := ""
func S_() -> Array: return N.game.S

func _ready() -> void:
	# a covered window is not drawn by the Mac, and every picture would wait for ever
	if DisplayServer.get_name() != "headless":
		get_tree().process_frame.connect(func(): if not DisplayServer.window_can_draw(): RenderingServer.force_draw(false))
	dir = OS.get_environment("SHOTS")
	Voices.MINE = "user://voices_test"      # never the real recordings
	Tune.FILE = "%s/tuning_%d.json" % [dir, OS.get_process_id()]
	Tune.take(null)
	Notes.DIR = dir + "/notes"
	G.OPTIONS = "%s/options_%d.cfg" % [dir, OS.get_process_id()]
	G.opt.who = G.LOSER
	G.opt.dev = false
	Words.FILE = "%s/words_%d.json" % [dir, OS.get_process_id()]
	run.call_deferred(OS.get_environment("PLAN").split(" ", false))
func w(s: float) -> void: await get_tree().create_timer(s, true, false, true).timeout
func key(n: String, down: bool) -> void:
	var e := InputEventKey.new()
	e.keycode = OS.find_keycode_from_string(n)
	e.physical_keycode = e.keycode
	e.pressed = down
	Input.parse_input_event(e)
var worst := {}
## How deep has anyone got into something solid, and how far has my head left the view?
func audit() -> void:
	var g = G.screen
	if not is_instance_valid(g) or not g.get("me"): return
	if g.get("boxes") != null:
		for s in g.S:
			if s.done: continue
			for b in g.boxes:
				var d: float = minf(minf(s.pos.x + g.R - b.x0, b.x1 - s.pos.x + g.R), minf(minf(s.pos.z + g.R - b.z0, b.z1 - s.pos.z + g.R), b.top - s.pos.y - .16))
				note("wall", d, [s.pos, b.kind])
			note("outside", maxf(absf(s.pos.x) - g.NX * g.C / 2, absf(s.pos.z) - g.NZ * g.C / 2), s.pos)
		return
	if g.get("plats") == null or not g.live: return
	for s in g.S:
		if not s.g.visible or s.out > 0 or s.done: continue
		for p in g.plats:
			if not p.solid or p.gone > 0: continue
			if p.r > 0: note("keg", p.r + .44 - Vector2(s.x - p.x, s.y + .5 - (p.y - p.r)).length(), [s.x, s.y])
			else: note("ledge", minf(p.w + g.SIDE - absf(s.x - p.x), minf(p.y - s.y, s.y + g.TALL - (p.y - p.h))), [s.x, s.y, p.x, p.y, p.kind, p.h, p.t, p.gone, 'vy', s.vy, 'py', s.py, 'stun', s.stun, 'live', g.clock])
	var m: Dictionary = g.me
	if m.g.visible and m.out <= 0 and not m.done: note("head above view", m.y + g.TALL - g.eye.y - g.room_up(), [m.y, g.eye.y])
func note(k: String, d: float, what) -> void:
	if d > worst.get(k, [-99])[0]: worst[k] = [snappedf(d, .01), what]
func padkey(dev: int, b: int, down: bool) -> void:
	var e := InputEventJoypadButton.new()
	e.device = dev
	e.button_index = b
	e.pressed = down
	e.pressure = 1.0 if down else 0.0
	Input.parse_input_event(e)
func shot_(n: String) -> void:
	if DisplayServer.get_name() == "headless": return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(dir + "/" + n + ".png")
func run(plan: PackedStringArray) -> void:
	for s in plan:
		var a := s.split(":")
		match a[0]:
			"wait": await w(float(a[1]))
			"corktest":
				var g = N.game
				while not g.live: await get_tree().process_frame
				g.set_process(false)
				g.drop_t = 999.0; g.gold_t = 999.0
				for f_ in [[0.0, 0.0], [1.4, 0.0], [1.4, 1.4], [0.0, 1.6], [.95, 0.0]]:
					# shooter height, target height, four steps apart along a clear lane
					for id in g.corks.keys(): g.corks[id].n.queue_free(); g.corks.erase(id)
					var a_: Dictionary = g.S[0]; var b_: Dictionary = g.S[1]
					for i in 4: g.put(g.S[i], -9.0 + i * 5, 5.0)
					g.put(a_, -3, 4.4, f_[0]); g.put(b_, 1.0, 4.4, f_[1])
					a_.on = false
					a_.merge({dx = 1.0, dz = 0.0, charge = 1.0, ammo = 2}, true)
					g._fire(a_)
					var hit_ := false
					for i in 60:
						g.live = false
						g.tick()
						for id in g.corks:
							var q: Dictionary = g.corks[id]
							if q.y > b_.y - .05 and q.y < b_.y + g.TALL and Vector2(q.x - b_.x, q.z - b_.z).length() < .72: hit_ = true
						g.live = true
					print("CORK from height ", f_[0], " at somebody at height ", f_[1], ": ", "hit" if hit_ else "goes past")
				# landing on a barrel
				var c_: Dictionary = g.S[0]
				g.put(c_, -4.6, .5)
				for i in 200: g._move(c_, {x = 1.0 if c_.x < -2.75 else 0.0, z = 0.0, jump = i == 5, held = true})
				print("CORK stands on the barrel at height ", c_.y, " x ", snappedf(c_.x, .1), " on=", c_.on)
				for i in 200: g._move(c_, {x = 1.0 if c_.x < 0 else 0.0, z = -.4 if c_.z > -.3 else 0.0, jump = i == 5, held = true})
				print("CORK then the tall one at height ", c_.y)
			"mates": N.game.mate = {0: 1, 2: 1, 3: 0}
			"routes":
				var w_ = load("res://scripts/walkline.gd").new()
				var worst_ := 0; var short_ := 99; var long_ := 0; var narrow := 99; var bad := 0
				for r_ in 3: for i in 300:
					w_.round_ = r_
					for k in 400:
						w_._wind()
						if w_._winding(): break
					if not w_._winding(): bad += 1
					var run_ := 0; var most_ := 0
					for k in range(1, w_.route.size()):
						run_ = run_ + 1 if absi(w_.route[k] - w_.route[k - 1]) == w_.NX else 0
						most_ = maxi(most_, run_)
					worst_ = maxi(worst_, most_)
					var xs_: Array = w_.route.map(func(q): return q % w_.NX)
					narrow = mini(narrow, xs_.max() - xs_.min() + 1); short_ = mini(short_, w_.route.size()); long_ = maxi(long_, w_.route.size())
				print("ROUTES 900 made, not good enough ", bad, ", longest straight ", worst_, ", narrowest ", narrow, " of ", w_.NX, " wide, ", short_, " to ", long_, " stones")
				w_.free()
			"stuck":
				# is anyone ever out of the picture for long?
				var g = N.game
				while not g.live: await get_tree().process_frame
				var gone_ := [0.0, 0.0, 0.0, 0.0]; var most_ := 0.0; var falls_ := 0
				while is_instance_valid(g) and g.phase != "done" and not "results" in G.screen.get_script().resource_path:
					for i in 4:
						var s_: Dictionary = g.S[i]
						if g.live and not s_.done and s_.y < -.5:
							if gone_[i] == 0: falls_ += 1
							gone_[i] += get_process_delta_time()
						else: gone_[i] = 0.0
						most_ = maxf(most_, gone_[i])
					await get_tree().process_frame
				print("STUCK falls ", falls_, " longest time below the road ", snappedf(most_, .1), " seconds")
			"darttest":
				# by hand: do keys and mouse turn you the right way, and do darts go where the cross is?
				var g = N.game
				while not g.live: await get_tree().process_frame
				var me_: Dictionary = g.me
				for q in g.S: if q != me_: q.still = true
				g.coin_t = 999.0
				var y0: float = me_.yaw
				key("Right", true); await w(.4); key("Right", false); await w(.2)
				print("DART right key turns right ", me_.yaw < y0 - .2)
				var x0 := Vector2(me_.x, me_.z)
				var f0 := Vector2(me_.dx, me_.dz)
				g.put(me_, 0, 8); me_.yaw = 0.0; await w(.1)
				key("W", true); await w(.5); key("W", false); await w(.3)
				print("DART forward walks away from the camera ", me_.z < 7, " ", snappedf(me_.x, .1), ",", snappedf(me_.z, .1))
				g.put(me_, 0, 8); await w(.1)
				key("D", true); await w(.4); key("D", false); await w(.3)
				print("DART D steps right ", me_.x > 1)
				var mm := InputEventMouseMotion.new()
				mm.relative = Vector2(60, -20)
				var y1: float = me_.yaw
				Input.parse_input_event(mm); await w(.1)
				print("DART mouse right turns right ", me_.yaw < y1, " and up looks up ", me_.pitch > 0)
				for mode_ in ["mouse", "keys"]:
					for far_ in [4.0, 7.0, 10.0, 14.0]:
						for i in 4: if g.S[i] != me_: g.put(g.S[i], 11.5, -8.5 + i)
						g.put(me_, -11.0 if far_ > 12 else -8.0, 7.6); me_.yaw = -PI / 2; me_.pitch = 0.0
						var foe: Dictionary = g.S[1]
						g.put(foe, me_.x + far_, 7.6)
						foe.safe = 0.0; foe.stun = 0.0
						me_.by_mouse = mode_ == "mouse"
						await w(.25)
						if mode_ == "mouse":
							# look straight at their middle, as a careful person would
							for i in 12:
								var d: Vector3 = Vector3(foe.x, g.heart(foe), foe.z) - g.eye(me_)
								me_.yaw = atan2(-d.x, -d.z)
								me_.pitch = atan2(d.y, Vector2(d.x, d.z).length())
								await w(.02)
						var was: int = me_.score
						key("X", true); await w(.85)
						if far_ == 7.0: await shot_("aim_" + mode_)
						key("X", false); await w(1.0)
						print("DART ", mode_, " at ", far_, " scored ", me_.score - was)
						await w(.6)
			"hotshot":
				# a picture of the first two times somebody drinks in King's Cup
				for q in 2:
					while N.game.wet_.is_empty(): await get_tree().process_frame
					await w(.7)
					await shot_("wet%d" % q)
					while not N.game.wet_.is_empty(): await get_tree().process_frame
			"playing":
				# until the game is really being played
				var pt_ := 0.0
				var in_ := 0.0
				while pt_ < 300 and in_ < 4.0 and not (N.game and N.game.get("live")):
					await get_tree().process_frame
					pt_ += get_process_delta_time()
					# games that take turns never say they are live
					if N.game and N.game.phase == "play": in_ += get_process_delta_time()
				Engine.time_scale = 1.0
				await w(1.2)
			"boardgame": N.game.embedded = true   # as if the board had started it
			"tie":
				# end the game with these scores and see who wins, who loses and who drinks. tie:4,4,4,0
				var g = N.game
				while not g.live: await get_tree().process_frame
				g.live = false
				var pts_: Array = a[1].split(",")
				for i in 4: g.S[i].score = int(pts_[i])
				var ord: Array = g.S.duplicate()
				ord.sort_custom(func(x, y): return x.score > y.score if x.score != y.score else x.p.slot < y.p.slot)
				g.finish(ord)
				await w(.2)
				for v in g.find_children("*", "", true, false): if v is Verdict: print("TIE %s -> %s places %s pts %s" % [a[1], v.lines, g.place, G.players.map(func(p): return p.pts)])
			"replay":
				# play again from the results: straight in, or the postcard first?
				G.screen._again()
				await w(1.6)
				print("REPLAY phase %s" % N.game.phase)
			"sink":
				# push the stick down on a shelf, on everybody's pad and on player one's own
				var g = N.game
				while not g.live: await get_tree().process_frame
				for nm in ["down", G.k(g.me.p, "down")]:
					for far_ in [.4, .9]:
						var e := InputEventJoypadMotion.new()
						e.axis = JOY_AXIS_LEFT_Y
						e.axis_value = far_
						Input.parse_input_event(e)
						await w(.1)
						print("SINK %s at %.1f held %s" % [nm, far_, Input.is_action_pressed(nm)])
				var z := InputEventJoypadMotion.new()
				z.axis = JOY_AXIS_LEFT_Y
				z.axis_value = 0
				Input.parse_input_event(z)
			"shaker":
				# is whoever holds it safe at first, slower, able to shove, and able to throw?
				var g = N.game
				while not g.live: await get_tree().process_frame
				var me_ = g.S[0]
				var foe = g.S[1]
				for i in [2, 3]: g.put(g.S[i], 8, 4)
				g.put(me_, 0, -3)
				g.put(foe, 1.0, -3)
				g.on_ev("take", [0])
				await w(.05)
				print("SHAKER safe %.2f speed %.2f" % [me_.safe, me_.fast])
				me_.merge({dx = 1.0, dz = 0.0, cd = 0.0, stun = 0.0}, true)
				foe.merge({safe = 0.0, stun = 0.0, x = me_.x + 1.0, z = me_.z}, true)
				g.shove(me_) if g.has_method("shove") else g.act(me_)
				await w(.12)
				print("SHAKER holder shoves: other stunned %s, still holds it %s" % [foe.stun > 0, g.mode == "held" and g.who == 0])
				me_.stun = 0.0
				g._throw(me_)
				await w(.05)
				print("SHAKER thrown %s" % (g.mode == "fly"))
			"powers":
				# every power once, photographed while it is going on
				var g = N.game
				while not g.live: await get_tree().process_frame
				for k in 12:
					g.on_.clear()
					for q in g.W.get_children(): pass
					for i in 4:
						g.put(g.S[i], [-2.0, .4, 2.2, -4.2][i], 0)
						g.S[i].merge({stun = 0.0, safe = 0.0, face = 1.0 if i in [0, 3] else -1.0, ice = 0.0, lives = 5, out = 0.0, done = false, rest_ = 9.0}, true)
					g.S[0].p.ch = k
					g._use(g.S[0])
					await w([.12, .9, .16, .3, .3, .3, .5, .12, .2, .6, .4, .16][k])
					await shot_("pw%d" % k)
					await w(.7)
			"dice":
				# stop the die on every number, and see which side really faces the camera
				var g = G.screen
				g.active = 0
				g.die.visible = true
				for n in range(1, 7):
					g.rolling = 0
					g.landed = -1
					await w(.35)
					g.rolled = n
					g.landed = 0
					await w(.5)
					var best := 0
					var top_ := -9.0
					for k in 6:
						var d: float = (g.die.global_basis.orthonormalized() * Basis.from_euler(g.SIDES[k]) * Vector3.BACK).dot(g.cam.global_basis.z)
						if d > top_:
							top_ = d
							best = k + 1
					print("die: rolled ", n, " shows ", best, " straightness ", snappedf(top_, .01))
					await RenderingServer.frame_post_draw
					var p: Vector2 = g.cam.unproject_position(g.die.global_position)
					var im := get_viewport().get_texture().get_image()
					var r := im.get_width() / get_viewport().get_visible_rect().size.x
					im.get_region(Rect2i(Vector2i(p * r) - Vector2i(110, 110), Vector2i(220, 220))).save_png(dir + "/die%d.png" % n)
				g.rolling = -1
			"tap": key(a[1], true); await w(.08); key(a[1], false); await w(.12)
			"mash":
				var end := Time.get_ticks_msec() + int(float(a[2]) * 1000)
				while Time.get_ticks_msec() < end and not (a.size() > 3 and a[3] in G.screen.get_script().resource_path):
					key(a[1], true); await w(.05); key(a[1], false); await w(.15)
				print("mash ended on ", G.screen.get_script().resource_path, " ", G.players.map(func(p): return [p.name, p.tips, p.shakers, p.sips, p.pts]))
			"icon":
				var v := SubViewport.new()
				v.size = Vector2i(1024, 1024)
				v.own_world_3d = true
				v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
				v.transparent_bg = true
				v.msaa_3d = Viewport.MSAA_8X
				add_child(v)
				var c := Camera3D.new()
				v.add_child(c)
				c.position = Vector3(0, 0, 20)
				c.fov = 12
				c.make_current()
				var r := Kit.grp(v)
				Kit.paper(r, Kit.rrect(3.4, 3.4, .76), "ff6a13", Vector3(0, 0, -2))
				Kit.paper(r, Kit.ell(1.25, 1.25, 60), "ffb81c", Vector3(0, 0, -1.8))
				var o := Garnish.make(v, 0, Vector3(.02, -1.62, 0), .98)
				o.mood = "happy"
				o.t = .1
				await w(.2)
				await RenderingServer.frame_post_draw
				v.get_texture().get_image().save_png("res://icon.png")
				v.queue_free()
			"props":
				var v := Kit.grp(self)
				G.screen.ui.visible = false
				v.position = Vector3(0, 0, 40)
				Kit.paper(v, Kit.rrect(60, 30, 1), "0b7f7d", Vector3(0, 0, -4))
				var cc := Camera3D.new(); v.add_child(cc); cc.fov = 30; cc.near = 1; cc.far = 200
				cc.position = Vector3(0, 4.4, 21); cc.current = true
				if a.size() > 2:
					for k in 4: Props.mixer(v, Vector3((k - 1.5) * 3.4, 2, 0), ["cream", "orange", "cola", "lime"][k], 1.8)
				elif a.size() > 1:
					for k in 10: Props.bottle(v, Vector3((k % 5 - 2) * 3.4, 4.9 - (k / 5) * 4.7, 0), k, 1.15)
				else:
					Props.martini(v, Vector3(-7, 0, 0)); Props.ice_bucket(v, Vector3(-3, 0, 0)); Props.till(v, Vector3(1, 0, 0)); Props.nuts(v, Vector3(4.6, 0, 0)); Props.shaker(v, Vector3(7.6, 0, 0))
					Props.jukebox(v, Vector3(-6, 4.4, -1), .8); Props.beer_tap(v, Vector3(-1, 4.4, -1), 2.6, .9)
			"monkey":
				# a person who mashes everything, with real keys
				var t := 0.0
				var held := ""
				var n := 0.0
				if G.screen.get("traps") != null:
					# let the machine set the traps, then take over
					G.auto = true
					while not G.screen.live: await get_tree().process_frame
					G.auto = false
				while t < float(a[1]) and G.screen.phase != "press":
					await get_tree().process_frame
					t += get_process_delta_time()
					n -= get_process_delta_time()
					if G.screen.get("traps") != null: G.auto = not G.screen.live
					audit()
					if n <= 0:
						n = randf_range(.1, .7)
						if held: key(held, false)
						held = ["Left", "Right", "Left", "Right", "Up", "Down"].pick_random() if G.screen.get("boxes") != null else ["Left", "Right"].pick_random()
						key(held, true)
						key("Space", false)
						if randf() < .75: key.call_deferred("Space", true)
						if randf() < .2: key("X", true); key.call_deferred("X", false)
				if held: key(held, false)
				key("Space", false)
				print(G.screen.title(), " monkey ", int(t), "s ", worst)
			"host":
				# host:PORT:players - quiet hosting for tests, everyone picks a different seat
				N.lag = float(OS.get_environment("LAG")); N.jit = float(OS.get_environment("JIT")); N.drop = float(OS.get_environment("LOSS"))
				await N.start_host(true)
				var o := FileAccess.open(OS.get_environment("PORTFILE"), FileAccess.WRITE); o.store_string(str(N.get_meta("port"))); o.close()
				while N.roster.size() < int(a[1]): await get_tree().process_frame
				print("host has ", N.roster.size())
				await w(.5)
			"join":
				N.lag = float(OS.get_environment("LAG")); N.jit = float(OS.get_environment("JIT")); N.drop = float(OS.get_environment("LOSS"))
				while not FileAccess.file_exists(OS.get_environment("PORTFILE")): await w(.1)
				await w(.3)
				print("joined ", await N.start_join("127.0.0.1:" + FileAccess.get_file_as_string(OS.get_environment("PORTFILE"))))
			"code":
				# host for real, or type the real code, through the lobby buttons
				if a[1] == "host":
					G.screen._host()
					while not N.on: await get_tree().process_frame
					var o := FileAccess.open(OS.get_environment("PORTFILE"), FileAccess.WRITE); o.store_string(N.code); o.close()
					while N.roster.size() < 2: await get_tree().process_frame
				else:
					while not FileAccess.file_exists(OS.get_environment("PORTFILE")): await w(.1)
					await w(.3)
					G.screen._show("join"); await w(.2)
					G.screen.box.text = FileAccess.get_file_as_string(OS.get_environment("PORTFILE"))
					G.screen._join()
					while G.screen.view_ == "wait": await get_tree().process_frame
				await w(1.5)
				print("CODE ", a[1], " ", G.screen.view_, " status '", N.status, "' players ", N.roster.size())
			"watch":
				# say where we are every few seconds
				var n4 := int(a[1])
				for q in n4:
					await get_tree().create_timer(4.0, true, false, true).timeout
					var g2 = N.game
					print("t%02d" % (q * 4), " ", G.screen.get_script().resource_path.get_file(), " ", g2.phase if g2 and "phase" in g2 else "", " now ", snappedf(g2.now, .1) if g2 and "now" in g2 else "", " live ", g2.live if g2 and "live" in g2 else "", " ep ", N.epoch, " n ", N.roster.size(), " clock ", snappedf(N.clock(), .1), " boxes ", N._box.keys(), " fps ", Engine.get_frames_per_second(), " BASE ", snappedf(fmod(Time.get_unix_time_from_system(), 10000.0) - N.clock(), .001))
			"name": G.opt.name = a[1]
			"type":
				for l in a[1]:
					var ke := InputEventKey.new()
					ke.keycode = OS.find_keycode_from_string(l.to_upper()); ke.physical_keycode = ke.keycode; ke.unicode = l.unicode_at(0); ke.pressed = true
					Input.parse_input_event(ke); await w(.05)
					ke = ke.duplicate(); ke.pressed = false; Input.parse_input_event(ke); await w(.05)
				print("TYPED ", G.opt.name, " / ", G.screen.box.text if G.screen.get("box") else "")
			"cards":
				while N.game.phase != "done": await get_tree().process_frame
				print("CARDS ", N.game.title(), " ", N.game.S.map(func(s): return [s.score, s.card]))
			"rings":
				while not (N.game and N.game.get("stools")): await get_tree().process_frame
			"dance":
				# the biggest change in arm angle and height from one 60th to the next
				var gd: Garnish = G.screen.cast[0]
				var m1 := 0.0; var m2 := 0.0; var a0: float = gd.arms[0].rotation.z; var h0: float = gd.hop
				for q in int(float(a[1]) * 60):
					await get_tree().process_frame
					m1 = maxf(m1, absf(gd.arms[0].rotation.z - a0)); m2 = maxf(m2, absf(gd.hop - h0)); a0 = gd.arms[0].rotation.z; h0 = gd.hop
				print("DANCE arm step ", snappedf(m1, .001), " height step ", snappedf(m2, .001))
			"stack":
				# drop by hand, near dead centre, for so many turns. everybody plays well
				var gm = N.game
				while not (gm is Mini and gm.phase == "play"): await get_tree().process_frame
				gm.set("perfect", true)
				var best := 0
				var was_ := 0.0
				var slower := 0
				while is_instance_valid(gm) and gm.phase == "play":
					await get_tree().process_frame
					var sp: float = gm._speed()
					if sp < was_ - .0001: slower += 1
					was_ = sp
					if gm.tower.size() > best:
						best = gm.tower.size()
						if a.size() > 1 and best == int(a[1]):
							await w(1.0)
							break
				print("STACK best ", best, " speed ", snappedf(was_, .01), " got slower ", slower, " fps ", Engine.get_frames_per_second())
			"rage":
				# count who gets stacked by whom, and how often a pick is offered
				var gm = N.game
				while not (gm is Mini and gm.phase == "play" and gm.live): await get_tree().process_frame
				var firsts := 0; var late_ := 0; var jumpy := 0; var stacks := 0; var passes := 0; var far_ := 0
				var old: Array = [gm.S.map(func(q): return q.stack), gm.turnn.duplicate(), [false, false]]
				while is_instance_valid(gm) and gm.live:
					for b in 2:
						if gm.pickn[b] and not old[2][b]:
							firsts += 1
							if gm.pickn[b].from - .12 - gm.since[b] > 1.02: late_ += 1
						if gm.turnn[b] != old[1][b]:
							passes += 1
							if posmod(gm.turnn[b] - old[1][b], 4) != 1: far_ += 1
					for i in 4:
						if gm.S[i].stack > old[0][i]:
							stacks += 1
							if old[1].find(posmod(i - 1, 4)) < 0: jumpy += 1
					old = [gm.S.map(func(q): return q.stack), gm.turnn.duplicate(), [not gm.pickn[0].is_empty(), not gm.pickn[1].is_empty()]]
					await get_tree().process_frame
				print("RAGE picks ", firsts, " offered late ", late_, " moves ", passes, " over one seat ", far_, " stacked ", stacks, " not by the player before ", jumpy, " clock ", int(gm.clock))
			"lines": print("LINES ", JSON.stringify(Voices.all()))
			"gallery":
				var c_ := Control.new()
				var l_ := CanvasLayer.new()
				l_.layer = 99
				add_child(l_)
				l_.add_child(c_)
				c_.draw.connect(func():
					c_.draw_rect(Rect2(0, 0, 1280, 330), UI.CREAM)
					for r_ in 3:
						var x_ := 30.0
						for q in ["A", "B", "X", "Y", "Stick", "Down", "Left", "Start", "Back", "LB, RB", "Hold A", "Press A"]: x_ += UI.keycap(c_, "pad.%s.%s" % [["xb", "ps", "nin"][r_], q], Vector2(x_, 60 + r_ * 100), 34) + 24)
			"saytest":
				# every way of asking for a line, many times: what actually gets played?
				var got_ := {}
				for i in 40:
					G.say(a[1])
					if G._vox.playing: got_[G.heard[-1]] = true
					G.hush()
				print("SAYTEST ", a[1], " ", got_.keys())
			"shiftm":
				var e_ := InputEventKey.new()
				e_.physical_keycode = KEY_M
				e_.shift_pressed = true
				e_.pressed = true
				Input.parse_input_event(e_)
			"tune": Tune.put(a[1], a[2], float(a[3]))
			"tuneall":
				for id_ in Tune.spec(): for q_ in Tune.rows(id_): Tune.put(id_, q_[0], q_[3] if a[1] == "lo" else q_[4] if a[1] == "hi" else lerpf(q_[3], q_[4], randf()))
			"over": G.start_over()
			"quitnet": G.go("title")
			"where_": print("WHERE ", G.screen.get_script().resource_path.get_file(), " ", G.screen.get("phase"), " clock ", G.screen.get("clock"), " on ", N.on)
			"tuned": print("TUNED ", N.host, " ", JSON.stringify(Tune.vals), " run=", Tune.at("corkpop", "run"))
			"stroke": for d_ in [true, false]:
				var e2 := InputEventKey.new()
				e2.physical_keycode = OS.find_keycode_from_string(a[1])
				e2.keycode = e2.physical_keycode
				e2.pressed = d_
				Input.parse_input_event(e2)
				await w(.1)
			"write": for ch_ in a[1].replace("_", " "): for d_ in [true, false]:
				var e3 := InputEventKey.new()
				e3.keycode = KEY_SPACE if ch_ == " " else OS.find_keycode_from_string(ch_.to_upper())
				e3.physical_keycode = e3.keycode
				e3.unicode = ch_.unicode_at(0)
				e3.pressed = d_
				Input.parse_input_event(e3)
				await w(.02)
			"poke": for d_ in [true, false]:
				var e4 := InputEventMouseButton.new()
				e4.button_index = MOUSE_BUTTON_LEFT
				e4.position = Vector2(float(a[1]), float(a[2])) * get_viewport().get_screen_transform().get_scale() * get_viewport().get_visible_rect().size
				e4.global_position = e4.position
				e4.pressed = d_
				Input.parse_input_event(e4)
				await w(.1)
			"heard": print("HEARD ", G.heard.size(), " ", G.heard)
			"feed":
				# made-up sound for the recorder, never the microphone: feed:SECONDS:LOUDNESS, with silence and a click at each end
				var f := PackedVector2Array()
				var n := int(48000 * (float(a[1]) + 1.2))
				for i in n:
					var s_ := i / 48000.0
					var v := 0.0
					if s_ > .6 and s_ < .6 + float(a[1]): v = sin(s_ * TAU * 180) * float(a[2]) * (.55 + .45 * sin(s_ * 19))
					elif s_ < .03 or s_ > float(a[1]) + 1.17: v = .5 if i % 2 else -.5
					f.append(Vector2(v, v))
				(G.notes.pad.ear if G.notes and G.notes.pad.ear.on else G.notes.ear if G.notes else G.screen.ear).hear(f)
			"fake": Mic.real = false
			"reword": Words.put(a[1].replace("_", " ").replace("~", ":"), a[2].replace("_", " "))
			"spot": Words.watching = true
			"missing":
				print("MISSING ", a[1], " looked at ", Words.seen.size())
				for q_ in Words.seen: if Words.find(q_).is_empty() and not RegEx.create_from_string("\\d").search(q_): print("MISSING ", a[1], " | ", q_)
			"wordtest":
				var ok := func(n_: String, got, want): print("WORDS ", "ok   " if got == want else "WRONG ", n_, "" if got == want else ": %s, not %s" % [got, want])
				ok.call("nothing changed", Words.t("Olive drops 3 tips and stops here"), "Olive drops 3 tips and stops here")
				Words.put("{1} drops {2} tips and {3}", "{3}! {1} loses {2}")
				Words.put("stops here", "halt")
				Words.put("Olive", "Ollie")
				ok.call("gaps and pieces", Words.t("Olive drops 3 tips and stops here"), "halt! Ollie loses 3")
				ok.call("names", Words.t("Olive"), "Ollie")
				Words.put("{1} left", "{1} to go")
				ok.call("a listed phrase beats a gap", Words.t("Turn left"), "Turn left" if Words.rows().has("Turn left") else Words.t("Turn left"))
				ok.call("number", Words.t("4 left"), "4 to go")
				Words.put("an olive", "a green thing")
				ok.call("capital", Words.t("An olive"), "A green thing")
				ok.call("shouted", Words.t("Olive!"), "Ollie!")
				Words.put("Cocktail Party", "Cock{1}")
				ok.call("odd gap", Words.t("Cocktail Party"), "Cock{1}")
				ok.call("pad", Words.t("pad.xb.A"), "pad.xb.A")
				var keep_ := Words.mine.duplicate()
				Words._from = ""
				Words._load()
				ok.call("kept on disk", Words.mine, keep_)
				for k_ in keep_: Words.put(k_, "")
				ok.call("all put back", Words.mine, {})
				var worst_ := 0
				Words.put("{1} left", "{1} to go")
				var t0_ := Time.get_ticks_usec()
				for i_ in 200: Words.t("Something %d that is not listed" % i_)
				print("WORDS microseconds for each new phrase ", (Time.get_ticks_usec() - t0_) / 200)
				Words.put("{1} left", "")
			"voice":
				# where a line comes from, how long and how loud it is
				var v_ := G._file("say_" + a[1])
				var d_ := v_.data
				var q_ := 0.0
				var pk := 0.0
				var c_ := 0
				if v_.format == AudioStreamWAV.FORMAT_16_BITS: for i in range(0, d_.size() - 1, 2):
					var u_ := d_.decode_s16(i) / 32768.0
					pk = maxf(pk, absf(u_))
					if absf(u_) > .02: q_ += u_ * u_; c_ += 1
				print("VOICE ", a[1], " mine=", Voices.using(a[1]), " secs=", snappedf(v_.get_length(), .01), " rate=", v_.mix_rate, " peak=", snappedf(pk, .01), " rms=", snappedf(sqrt(q_ / maxi(1, c_)), .001), " path=", v_.resource_path)
			"duo":
				# two people at this computer: duo:wasd:arrows
				G.wire([a[1], a[2]])
				G.seat([0, 4])
			"who": G.opt.who = int(a[1])
			"phase_": while not (N.game is Mini and N.game.phase == a[1]): await w(.03)
			"bills":
				# every mix of who drinks, for every way a game can end
				var g4: Mini = N.game
				var o4: Array = g4.S.duplicate()
				var lim4: int = G.opt.limit
				for wonk in ["ffa", "2v2", "1v3"]:
					g4.won = -1 if wonk == "ffa" else 0
					var up4: Array = o4.slice(0, {"ffa": 1, "2v2": 2, "1v3": 1}[wonk])
					var dn4: Array = o4.slice(3) if wonk == "ffa" else o4.slice(up4.size())
					for who4 in 8:
						G.opt.who = who4
						var owe4: Dictionary = g4.owed(up4, dn4, 2 if dn4.size() == 1 else 1, o4)
						print("BILL ", wonk, " who=", who4, " order ", o4.map(func(s): return s.p.name + ("" if s.p.owner else "(bot)")), " owe ", owe4, " | ", g4._bill(owe4, dn4))
				g4.won = -1
			"cardclick":
				var c8: Postcard = N.game.card_
				var e8 := InputEventMouseButton.new()
				e8.button_index = MOUSE_BUTTON_LEFT
				e8.position = c8.corner() + Vector2(float(a[1]), float(a[2]))
				e8.global_position = e8.position
				for d8 in [true, false]:
					e8 = e8.duplicate()
					e8.pressed = d8
					get_viewport().push_input(e8, true)
					await w(.08)
			"pad_":
				# one press on one controller: pad_:DEVICE:A
				var b5: int = {"Y": JOY_BUTTON_Y, "LB": JOY_BUTTON_LEFT_SHOULDER, "X": JOY_BUTTON_X, "A": JOY_BUTTON_A, "B": JOY_BUTTON_B, "R": JOY_BUTTON_DPAD_RIGHT, "L": JOY_BUTTON_DPAD_LEFT, "D": JOY_BUTTON_DPAD_DOWN, "U": JOY_BUTTON_DPAD_UP}[a[2]]
				padkey(int(a[1]), b5, true)
				await w(.06)
				padkey(int(a[1]), b5, false)
				await w(.12)
			"who_": print("SEATS ", G.hands, " ", G.players.map(func(p): return [p.name, p.human, p.hand]), " screen ", G.screen.get_script().resource_path.get_file(), " picks ", G.screen.get("claimed"))
			"mode": G.mode = a[1]
			"sides":
				# the postcard of a game with sides
				if G.players.is_empty(): G.seat([0])
				Mini.open_up(a[1]); await w(1.2)
			"masher":
				# Last Olive by somebody who just points at it and mashes. Every so often says how it is going
				var g7 = N.game
				while not g7.fight: await get_tree().process_frame
				var d7 := {}
				var seen7 := []
				var t7 := N.clock(); var n7 := N.clock(); var far7 := 0.0; var was7 := [0, 0]; var log7 := []
				var me7: int = g7.side_in(g7.me)
				while is_instance_valid(g7) and g7.fight:
					var p7: Dictionary = g7.pick[me7]
					# a person sees things a fifth of a second late
					seen7.append(g7.o)
					if seen7.size() > 5: seen7.pop_front()
					var v7: Vector2 = seen7[0] - Vector2(p7.x, p7.y)
					if g7.held == me7: v7 = Vector2(0, 1)
					for q7 in [["Right", v7.x > .2], ["Left", v7.x < -.2], ["Up", v7.y > .2], ["Down", v7.y < -.2]]:
						if d7.get(q7[0], false) != q7[1]:
							d7[q7[0]] = q7[1]
							key(q7[0], q7[1])
					if N.clock() > n7 and g7.held != me7 and v7.length() < 1.6:
						n7 = N.clock() + randf_range(.55, 1.2)
						key("Space", true); await w(.05); key("Space", false)
					if g7.olive.visible and g7.loose: for s7 in [-1, 1]:
						var nn: Vector2 = Vector2(s7, -g7.WIDE).normalized()
						if g7.o.y < g7.RIM: far7 = maxf(far7, (g7.o - Vector2(0, g7.TIP)).dot(nn) + .42)
					if g7.pips != was7:
						log7.append("%s at %d" % [g7.pips, N.clock() - t7])
						was7 = g7.pips.duplicate()
						print("WHO masher side ", me7, " ", log7[-1], " past ", snappedf(far7, .01), " toks ", g7.toks)
					await w(.05)
				for q7 in d7: key(q7, false)
				print("WHO masher is side ", me7, " ", log7, " olive past the glass by ", snappedf(far7, .01), " bots ", G.opt.bots)
			"whos": print("WHO %s open %s seats %s places %s practice %s team %s | %s" % [N.game._id(), N.game.sides_.open if N.game.sides_ else "-", N.game.sides_.seats if N.game.sides_ else "-", N.game.sides_.seats.map(func(i): return G.players[i].name) if N.game.sides_ else "-", N.game.tryout.team.slice(0, 4) if N.game.tryout else "-", N.game.team.slice(0, 4), N.game.phase])
			"crew":
				# this many people at this computer: two on the keyboard, the rest on pads
				var all_ := ["wasd", "arrows", "pad0", "pad1"].slice(0, int(a[1]))
				if a.size() > 2: all_ = range(int(a[1])).map(func(i): return "pad%d" % i)
				if all_.size() > 1: G.wire(all_)
				G.seat([0, 4, 7, 10].slice(0, all_.size()))
			"party":
				# everybody mashes their own controls until the game is over
				var t_ := Time.get_ticks_msec()
				var kb := [["W", "A", "S", "D", "Space", "F"], ["Up", "Left", "Down", "Right", "Enter", "Slash"]]
				var held_ := {}
				var moved := {}
				while not "results" in G.screen.get_script().resource_path and Time.get_ticks_msec() - t_ < 45000:
					var gm_ = N.game
					if gm_ is Mini and gm_.phase == "teach":
						for d_ in [true, false]:
							for k_ in ["R", "P"]: key(k_, d_)
							for i_ in 4: padkey(i_, JOY_BUTTON_Y, d_)
							await w(.06)
					var acts := []
					for i_ in G.hands.size():
						if G.hands[i_].begins_with("pad"): for b_ in [JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_A, JOY_BUTTON_X]: acts.append([int(G.hands[i_].trim_prefix("pad")), b_])
						else: for k_ in kb[1 if G.hands[i_] == "arrows" else 0]: acts.append(k_)
					for c_ in acts:
						if held_.get(c_, 0) > Time.get_ticks_msec(): continue
						var dn := not held_.has(c_)
						if dn and randf() > .09: continue
						if c_ is String: key(c_, dn)
						else: padkey(c_[0], c_[1], dn)
						if dn: held_[c_] = Time.get_ticks_msec() + randi_range(40, 260)
						else: held_.erase(c_)
					await w(.03)
				print("PARTY ", a[1], " ended on ", G.screen.get_script().resource_path.get_file(), " after ", (Time.get_ticks_msec() - t_) / 1000, "s ", G.players.map(func(p): return [p.human, p.pts, p.sips]), "" if not N.game is Mini else " phase %s" % N.game.phase)
			"hold":
				# hold keys for a while: hold:A,Right:1.5
				for q in a[1].split(","): key(q, true)
				await w(float(a[2]))
				for q in a[1].split(","): key(q, false)
				await w(.05)
			"press": key(a[1], true)      # and stay down
			"let": key(a[1], false)
			"pair":
				# two people mashing their own keys until the game is over
				var t := Time.get_ticks_msec()
				var both := [["W", "A", "S", "D", "Space", "F"], ["Up", "Left", "Down", "Right", "Enter", "Slash"]]
				var down := {}
				while not "results" in G.screen.get_script().resource_path and Time.get_ticks_msec() - t < 52000:
					if N.game is Mini and N.game.phase == "teach":
						for k in ["R", "P"]: key(k, true)
						await w(.06)
						for k in ["R", "P"]: key(k, false)
					for l in both: for k in l:
						if down.get(k, 0) > Time.get_ticks_msec(): continue
						if down.has(k):
							key(k, false)
							down.erase(k)
						elif randf() < .09:
							key(k, true)
							down[k] = Time.get_ticks_msec() + randi_range(40, 260)
					await w(.03)
				var gm = N.game
				print("MONKEY ", a[1], " ended on ", G.screen.get_script().resource_path.get_file(), " after ", (Time.get_ticks_msec() - t) / 1000, "s  ", G.players.map(func(p): return [p.name, p.pts]), "" if not gm is Mini else " phase %s" % gm.phase)
			"stick":
				# a made-up controller 0: stick:X:SECONDS
				for v in [float(a[1]), 0.0]:
					var e := InputEventJoypadMotion.new()
					e.device = 0
					e.axis = JOY_AXIS_LEFT_X
					e.axis_value = v
					Input.parse_input_event(e)
					await w(float(a[2]) if v else .1)
			"button":
				for v in [true, false]:
					var e := InputEventJoypadButton.new()
					e.device = 0
					e.button_index = int(a[1])
					e.pressed = v
					Input.parse_input_event(e)
					await w(.08)
			"hands": print("HANDS ", G.duo, " ", G.hands, " ", G.players.map(func(p): return [p.name, p.human]))
			"left": print("READY ", N.game.phase, " ", N.game.up)
			"twokeys":
				# in the practice game: each player's own keys must move that player and not the other
				while not N.solo or not N.solo.get("live"): await get_tree().process_frame
				await w(.35)
				var gm = N.solo
				var snap := func(s): return [s.get("x", 0.0), s.get("z", 0.0), s.get("aim", 0.0), s.get("dx", 0.0) if gm is Arena else 0.0, s.get("mark", 0) if a[1] == "threeleg" else 0]
				var line := "KEYS %s " % a[1]
				for turn in 2:
					var l: Array = gm.locals()
					var best := [0.0, 0.0]
					for k in [["D", "A"], ["Right", "Left"]][turn]:
						var was: Array = l.map(snap)
						key(k, true)
						var t := 0.0
						while t < .45:
							await get_tree().process_frame
							if not is_instance_valid(gm) or gm.S.is_empty(): break
							t += get_process_delta_time()
							if a[1] == "threeleg" or t > .4: for q in 2: for j in 5: best[q] = maxf(best[q], absf(snap.call(l[q])[j] - was[q][j]))
						key(k, false)
						await w(.12)
					line += " P%d keys: P1 %.1f P2 %.1f |" % [turn + 1, best[0], best[1]]
				print(line)
			"where":
				# where both of you are, to see whose keys moved whom
				var gm = N.solo if N.solo else N.game
				print("WHERE ", a[1] if a.size() > 1 else "", " ", gm.locals().map(func(s): return [s.p.name, snappedf(s.get("x", 0.0), .1), snappedf(s.get("z", s.get("y", 0.0)), .1), snappedf(s.get("y", 0.0), .1), s.score]))
			"one":
				# make this seat the one in a one against three game
				for p in G.players: p.ones = 0 if p.slot == int(a[1]) else 9
			"wins":
				# who wins a team game, over several rounds
				var got := [0, 0]
				var secs := []
				for k in int(a[1]):
					while not (N.game is Mini and N.game.phase == "play" and N.game.live): await get_tree().process_frame
					while N.game.phase != "done": await get_tree().process_frame
					got[N.game.won] += 1
					secs.append(int(N.game.clock))
				print("WINS one/A ", got[0], " three/B ", got[1], " lengths ", secs)
			"ragepix":
				# one whole stacking, frame by frame. a[1] = how many cups the stack should reach first
				var gm = N.game
				while not (gm is Mini and gm.phase == "play" and gm.live): await get_tree().process_frame
				var n_ := 0
				while n_ < int(a[1]):
					var was: Array = gm.S.map(func(q): return q.stack)
					while gm.S.map(func(q): return q.stack) == was: await get_tree().process_frame
					n_ += 1
				var t0: float = N.clock()
				print("STACK seen at ", int(gm.clock))
				for k in 8:
					while N.clock() < t0 + [.1, .38, .75, 1.22, 1.42, 1.62, 1.95, 2.3][k]: await get_tree().process_frame
					RenderingServer.force_draw()
					get_viewport().get_texture().get_image().save_png("%s/rage%d.png" % [dir, k])
			"rounds": print("ROUNDS ", a[1], " ", G.rounds, " '", G.screen.bR.text, "'")
			"menu": print("SCREEN ", a[1], " ", G.screen.get_script().resource_path.get_file(), " phase ", G.screen.get("phase"), " mini ", G.mini, " pts ", G.players.map(func(p): return [p.pts, p.sips]))
			"focus": G.screen.get(a[1]).grab_focus()
			"verdict":
				while not (N.game is Mini and N.game.phase == "press"): await get_tree().process_frame
			"press": Input.action_press(a[1]); await w(.1); Input.action_release(a[1])
			"steady":
				# press Space when the hanging glass is over the stack, by hand
				var gm = N.game
				while not (gm.swinging and gm.turn_ == gm.me.p.slot): await get_tree().process_frame
				await w(.5)
				while absf(gm.hx - (gm.tower[-1].n.position.x if gm.tower else 0.0)) > .12: await get_tree().process_frame
				key("Space", true); await w(.1); key("Space", false)
				await w(1.5)
				print("STEADY ", gm.me.score, " ", gm.me.card, " outs ", gm.outs.size())
			"opts":
				while N.game.opts.is_empty(): await get_tree().process_frame
				await w(.4)
				print("OPTS ", N.game.opts.map(func(o): return o.get("text", "shot")), " know ", N.game.me.get("know"))
			"pick":
				# make a practice drink in the postcard: keys first, then a real click on the second prop
				var tr = N.solo
				while not tr.picking or tr.swept(): await get_tree().process_frame
				await w(.4); key("Right", true); await w(.1); key("Right", false); await w(.2)
				print("PICK after Right cur ", tr.cur)
				key("Space", true); await w(.1); key("Space", false)
				while not tr.picking or tr.swept(): await get_tree().process_frame
				await w(.5)
				var pr: Rect2 = N.game.card_.photo()
				var mp: Vector2 = pr.position + tr.at(tr.props[2].position + Vector3(0, 1.3, 0)) * pr.size.x / 1280
				mp = get_viewport().get_screen_transform() * mp
				var had: int = tr.made.size()
				for dn in [true, false]:
					var me_ := InputEventMouseButton.new()
					me_.button_index = MOUSE_BUTTON_LEFT; me_.position = mp; me_.global_position = mp; me_.pressed = dn
					Input.parse_input_event(me_); await w(.1)
				print("PICK by click made ", tr.made.size() - had, " more: ", tr.made)
			"drill": G.drill = float(a[1])
			"lit":
				var fo := get_viewport().gui_get_focus_owner()
				print("LIT ", a[1] if a.size() > 1 else "", " ", G.screen.get_script().resource_path.get_file(), " > ", fo.text if fo else "nothing")
			"real":
				# wait for the real game to begin after practice
				while not (N.game is Mini and N.game.phase == "play" and not is_instance_valid(N.solo)): await get_tree().process_frame
				print("REAL ", N.game.title(), " scores ", N.game.S.map(func(s): return s.score), " pts ", G.players.map(func(p): return [p.pts, p.sips]))
			"phase": print("PHASE ", G.screen.get_script().resource_path.get_file(), " ", G.screen.get("phase"), " ready ", G.screen.get("up"), " ", G.players.map(func(p): return p.name))
			"skipmini":
				while not (N.game is Mini and N.game.phase == "play"):
					key("Space", true); await w(.05); key("Space", false); await w(.05)
				print("PHASE skipping ", N.game.title())
				G.toggle_pause(); await w(.2); G._skip()
			"skipit":
				G.toggle_pause(); await w(.3); G._skip()
			"judge":
				# picture the moment the drinks are compared
				while not "judged" in G.screen or G.screen.judged.size() != int(a[1]) or G.screen.shown < G.screen.judged[0].want.size():
					if "picking" in G.screen and G.screen.picking: key("Space", true)
					await w(.05); key("Space", false); await w(.03)
				await w(.35)
			"start": G.mode = a[2]; G.mini = a[1]; G.seat_online(); G.go(a[1])
			"tally":
				# at the end every copy must agree
				print("TALLY ", G.players.map(func(p): return [p.name, p.owner > 0, p.tips, p.shakers, p.sips, p.pts, p.pos]), " ", G.screen.get_script().resource_path.get_file())
			"smooth":
				# how evenly do rivals move on this screen? biggest jump beyond normal speed
				var g = N.game
				var t2 := 0.0
				var last := {}
				var jumps := 0
				var n2 := 0
				var went := 0.0
				N.got.clear()
				var big := 0.0
				while t2 < float(a[1]) and is_instance_valid(g) and g == N.game:
					await get_tree().process_frame
					var d2 := get_process_delta_time()
					t2 += d2
					for q in g.S:
						if N.drives(q.p) or not q.g.visible: last.erase(q.p.slot); continue
						var at_: Vector3 = q.g.position
						if last.has(q.p.slot):
							var mv: float = at_.distance_to(last[q.p.slot])
							n2 += 1
							went += mv
							if mv > 22 * d2 + .12 and mv < 3: jumps += 1; big = maxf(big, mv)
						last[q.p.slot] = at_
				print("SMOOTH ", n2, " frames, moved ", int(went), ", ", jumps, " jumps, biggest ", snappedf(big, .01), ", ping ", N.ms(), " ms, got ", N.got, " pings ", N.ping)
			"trial":
				# one race with the same trap on three ledges
				var g = G.screen
				for n in 3:
					while not g.live: await get_tree().process_frame
					for t in g.traps:
						t.node.queue_free()
						if t.kind == "coaster": g.plats[t.at].merge({kind = "wood", h = 8.0 if t.at <= g.TURN else .45}, true)
					g.traps.clear()
					if a[1] != "none": for i in [2, 5, 9]: g._set_trap(a[1], i, g.S[0])
					var falls := {}
					var was := {}
					var ins := 0
					while g.live:
						await get_tree().process_frame
						for q in g.S:
							var o = was.get(q.p.name, [false, false, -1])
							if q.out > 0 and not o[0]: falls[o[2]] = falls.get(o[2], 0) + 1
							if q.done and not o[1]: ins += 1
							was[q.p.name] = [q.out > 0, q.done, q.on.i if q.on else o[2]]
					print(a[1], " race ", n, " home ", ins, " in ", int(g.clock), "s falls ", falls)
			"done":
				# play a platform game out and report how it went
				var t0: float = 0
				var falls := {}
				var prev := {}
				var ins := 0
				var seen := {}
				var g = G.screen
				while is_instance_valid(g) and g == G.screen and g.phase != "press":
					await get_tree().process_frame
					t0 += get_process_delta_time()
					audit()
					if is_instance_valid(g) and g.get("traps") != null:
						for q in g.S:
							var was = prev.get(q.p.name, [false, false, -1])
							if q.out > 0 and not was[0]: falls[was[2]] = falls.get(was[2], 0) + 1
							if q.done and not was[1]: ins += 1
							prev[q.p.name] = [q.out > 0, q.done, q.on.i if q.on else was[2]]
					if a.size() > 1 and is_instance_valid(g): for q in g.S: if q.on is Dictionary and q.on: seen[q.on.i] = seen.get(q.on.i, 0) + 1
				if a.size() > 1 and is_instance_valid(g): print("where people were: ", seen)
				if is_instance_valid(g): print("audit ", worst)
				if prev and is_instance_valid(g): print("got home ", ins, " of 12, fell after ledge ", falls, " traps at ", g.traps.map(func(t): return [t.at, t.kind]))
				if is_instance_valid(g) and g == G.screen: print(g.title(), " bots ", G.opt.bots, " took ", int(t0), "s ", g.S.map(func(s): return [s.p.name, s.score, s.card, snappedf(s.get("held", 0.0), .1)]))
			"where": print("me at ", snappedf(G.screen.me.x, .1), ", ", snappedf(G.screen.me.y, .1), " ", snappedf(G.screen.me.get("z", 0.0), .1), " mark ", G.screen.me.get("mark"), " score ", G.screen.me.score)
			"skip": G.screen.clock = 999.0
			"bots": G.opt.bots = int(a[1])
			"at":
				G.players[int(a[1])].pos = int(a[2])
				G.players[int(a[1])].tips = 40
			"safe":
				# wait for a gap in a hazard, then press
				pass
				key("A", true); await w(.06); key("A", false)
			"objs": print("objects ", Performance.get_monitor(Performance.OBJECT_COUNT), " nodes ", Performance.get_monitor(Performance.OBJECT_NODE_COUNT), " orphans ", Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
			"flicker":
				# Freeze each character, nudge the camera by a hair and count pixels that flip colour.
				var v := SubViewport.new()
				v.size = Vector2i(500, 600)
				v.own_world_3d = true
				v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
				add_child(v)
				var c := Camera3D.new()
				v.add_child(c)
				c.fov = 9
				if a.size() > 1: c.near = 1.0; c.far = 200.0
				for i in 8:
					var o := Garnish.make(v, i, Vector3(0, -1.6, 0), .92)
					o.set_process(false)
					var prev: Image
					var flips := 0
					for k in 7:
						c.position = Vector3(.0008 * k, 0, 25 + .013 * k)
						await RenderingServer.frame_post_draw
						await RenderingServer.frame_post_draw
						var im := v.get_texture().get_image()
						if k == 0: im.save_png("%s/z%d.png" % [dir, i])
						if prev:
							for y in range(1, 599, 2): for x in range(1, 499, 2):
								var q := im.get_pixel(x, y)
								var r := prev.get_pixel(x, y)
								if absf(q.r - r.r) + absf(q.g - r.g) + absf(q.b - r.b) > .35:
									# ignore edges: a real flicker is a colour that was nowhere near here a moment ago
									var near := false
									for dy in range(-2, 3):
										for dx in range(-2, 3):
											var u := prev.get_pixel(clampi(x + dx, 0, 499), clampi(y + dy, 0, 599))
											if absf(q.r - u.r) + absf(q.g - u.g) + absf(q.b - u.b) < .2: near = true
									if not near: flips += 1
						prev = im
					print(o.CAST[i].n, " flips ", flips)
					o.free()
				v.queue_free()
			"preview":
				# a picture of the whole board for the chooser
				var b = G.screen
				b.ui.visible = false
				b._wide()
				b.set_meta("still", true)
				for z in 90:
					b.want = Vector3(0, 0, -.5); b.want_d = 3.9
					await get_tree().process_frame
				await RenderingServer.frame_post_draw
				var im := get_viewport().get_texture().get_image()
				var h := int(im.get_width() / 1.81)
				im = im.get_region(Rect2i(0, (im.get_height() - h) / 2, im.get_width(), h))
				im.resize(832, 460, Image.INTERPOLATE_LANCZOS)
				DirAccess.make_dir_recursive_absolute("res://art")
				im.save_jpg("res://art/board_%s.jpg" % a[1], .9)
			"legs":
				# a person's hands: real key presses on the beat, leading a bot. off: how late; mode: lead, quiet or wild
				var g = N.game
				var till := Time.get_ticks_msec() + int(float(a[1]) * 1000)
				var off_ := float(a[2])
				var seen_ := {}
				var did := -1
				while Time.get_ticks_msec() < till and is_instance_valid(g) and g.live:
					var q = g.pair_of(g.me)
					var x_ := 0
					if a[3] == "lead": x_ = g._plan(g.side_of(g.me))
					elif a[3] == "wild": x_ = [-1, 1][q.n % 2]
					if N.clock() < q.T - .5: x_ = 0
					for k in [["left", x_ < 0], ["right", x_ > 0]]:
						if k[1]: Input.action_press(k[0])
						else: Input.action_release(k[0])
					if did != q.n and N.clock() >= q.T + off_:
						did = q.n
						Input.action_press("hop")
						await get_tree().process_frame
						await get_tree().process_frame
						Input.action_release("hop")
					if not seen_.has(q.n): seen_[q.n] = q.how
					await get_tree().process_frame
				for k in ["left", "right", "hop"]: Input.action_release(k)
				var c_ := [0, 0, 0, 0, 0, 0]
				for v in seen_.values(): c_[v] += 1
				print("LEGS ", a[3], " off ", off_, " row ", g.pair_of(g.me).row, " rest/step/clean/tangle/crash/slide ", c_, " foes ", g.P[1 - g.side_of(g.me)].row, " clock %.1f" % g.clock)
			"rack":
				var g = N.game
				var me_ = g.me
				var f = func(aa, kk):
					var b := {s = me_, p = g._from(me_), v = g._toss(me_, aa, kk), hop = 0, t = 0.0, still = 0.0, rims = 0, touch = []}
					var worst := 0.0
					while b.t < 5 and b.p.y > -1 and b.still < .3:
						var e0: float = b.v.length_squared() / 2 + g.PULL * b.p.y
						var o = g._fly(b, g.STEP)
						worst = maxf(worst, b.v.length_squared() / 2 + g.PULL * b.p.y - e0)
						b.touch.clear()
						if o: return [o, b.rims, b.hop, b.t, worst]
					return [[], b.rims, b.hop, b.t, worst]
				var foe: int = 1 - g.side_of(me_)
				for i in 6:
					var c = g.cups[foe][i]
					var p0 = g._from(me_)
					var tt: float = (g.RISE + sqrt(g.RISE * g.RISE + 2 * g.PULL * (p0.y - g.LIP))) / g.PULL
					var ka: float = (c.x - p0.x) / tt / g.SWING * g.dirn(g.side_of(me_))
					var kk: float = inverse_lerp(g.SOFT, g.HARD, absf(c.z - p0.z) / tt)
					var row := ""
					var inn := 0
					for q in range(-12, 13):
						var o2 = f.call(ka, kk + q * .01)
						row += "." if o2[0].is_empty() else str(o2[0][1])
						if o2[0] == [foe, i]: inn += 1
					var bots := []
					for sd in [.056, .041, .03]:
						var y := 0
						for q in 200:
							var o3 = f.call(ka + randfn(0, sd * 1.4), kk + randfn(0, sd))
							if o3[0] and o3[0][0] == foe: y += 1
						bots.append(y / 2)
					print("RACK cup ", i, " k %.2f " % kk, row, " own ", inn, " bots% ", bots)
				var n_ := [0, 0, 0, 0, 0.0, 0.0]
				for q in 1500:
					var o4 = f.call(randf_range(-1, 1), randf())
					if o4[0]: n_[0] += 1
					if o4[0] and o4[1]: n_[1] += 1
					if o4[0] and o4[2]: n_[2] += 1
					if o4[3] >= 5: n_[3] += 1
					n_[4] = maxf(n_[4], o4[4])
				print("RACK random 1500: in ", n_[0], " off the rim ", n_[1], " off a bounce ", n_[2], " never settled ", n_[3], " energy gained ", n_[4])
			"shim":
				# On the board: stop everything, slide the view by a fraction of a pixel, and compare each frame
				# with the same view drawn four times sharper. "bad" pixels differ clearly from the truth;
				# "blink" pixels are bad in one frame and fine in the next, which is what the eye sees as flicker.
				var b = G.screen
				b.set_process(false)
				b.world.process_mode = Node.PROCESS_MODE_DISABLED
				var v := SubViewport.new()
				v.size = Vector2i(1280, 720)
				v.msaa_3d = get_viewport().msaa_3d
				v.screen_space_aa = get_viewport().screen_space_aa
				v.world_3d = get_viewport().find_world_3d()
				v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
				add_child(v)
				var c := Camera3D.new()
				v.add_child(c)
				c.fov = b.cam.fov; c.near = b.cam.near; c.far = b.cam.far
				for spot in [Vector3(-20, 0, 0), Vector3(0, 0, 0), Vector3(18, 0, 0)]:
					var was: PackedByteArray
					var bad := 0
					var blink := 0
					var heat := Image.create(1280, 720, false, Image.FORMAT_RGB8)
					for k in 4:
						b.focus = spot + Vector3(.009 * k, 0, .005 * k); b.want = b.focus; b.want_d = 1.35
						b._cam(1.0)
						c.global_transform = b.cam.global_transform
						var im: Array = []
						for big in [1, 3]:
							v.size = Vector2i(1280, 720) * big
							for z in 2:
								await get_tree().process_frame
								RenderingServer.force_draw()
							var g := v.get_texture().get_image()
							g.convert(Image.FORMAT_RGB8)
							if k == 0 and big == 1: g.save_png("%s/%s_%d.png" % [dir, a[1], int(spot.x) + 50])
							if big > 1: g.resize(1280, 720, Image.INTERPOLATE_TRILINEAR if false else Image.INTERPOLATE_LANCZOS)
							im.append(g.get_data())
						var now := PackedByteArray()
						now.resize(1280 * 720)
						for i in 1280 * 720:
							var j := i * 3
							if absi(im[0][j] - im[1][j]) + absi(im[0][j + 1] - im[1][j + 1]) + absi(im[0][j + 2] - im[1][j + 2]) > 150:
								now[i] = 1
								bad += 1
							if was and was[i] != now[i]:
								blink += 1
								heat.set_pixel(i % 1280, i / 1280, Color.RED)
						was = now
					heat.save_png("%s/%s_%d_heat.png" % [dir, a[1], int(spot.x) + 50])
					print("shim ", a[1], " x", spot.x, " bad ", bad / 4, " blink ", blink / 3)
				v.queue_free()
			"load":
				var ms := Time.get_ticks_msec()
				var n = load("res://scripts/%s.gd" % a[1]).new()
				add_child(n)
				print(a[1], " builds in ", Time.get_ticks_msec() - ms, " ms")
				n.free()
			"up_": print("NET UP ", G.screen._id() if G.screen is Mini else G.at_, " phase ", G.screen.get("phase"), " ready ", G.screen.get("up"), " ep ", N.epoch, " live ", N.game.get("live") if is_instance_valid(N.game) else "-")
			"clickon":
				# click on whoever sits in this seat, and say who my character picked
				var c_: Mini = N.game
				for d_ in [true, false]:
					var e := InputEventMouseButton.new()
					e.button_index = MOUSE_BUTTON_LEFT
					e.position = c_.at(c_.S[int(a[1])].g.position + Vector3(0, .95, 0)) * Vector2(get_window().size) / get_viewport().get_visible_rect().size
					e.global_position = e.position
					e.pressed = d_
					var mm := InputEventMouseMotion.new()
					mm.position = e.position
					mm.global_position = e.position
					Input.parse_input_event(mm)
					Input.parse_input_event(e)
					await w(.1)
				print("CLICKED ", a[1], " picked ", c_.me.get("sel"), " open ", c_.get("open_"), " at ", snappedf(N.clock(), .1))
			"aimat":
				# the pointer rests at a place on the screen (0 to 1 each way). Does the aim come to it?
				var g_: Mini = N.game
				var seen_ := []
				var go_t := Time.get_ticks_msec() + int(float(a[3]) * 1000)
				var next_t := 0
				while is_instance_valid(g_) and Time.get_ticks_msec() < go_t:
					var e := InputEventMouseMotion.new()
					e.position = Vector2(float(a[1]), float(a[2])) * Vector2(get_window().size)
					e.global_position = e.position
					e.relative = Vector2(3, 3)
					Input.parse_input_event(e)
					await get_tree().process_frame
					if is_instance_valid(g_) and Time.get_ticks_msec() > next_t:
						next_t = Time.get_ticks_msec() + 700
						var h_: Dictionary = g_.locals()[0]
						seen_.append([g_.pointed(h_).snapped(Vector2(.01, .01)), snappedf(float(h_.get("ang", h_.get("aim", h_.get("x", 0.0)))), .01), snappedf(Vector2(h_.get("dx", 0.0), h_.get("dz", 0.0)).angle(), .01), g_.get("turnn"), g_.pick.map(func(q_): return Vector2(q_.x, q_.y).snapped(Vector2(.1, .1))) if g_.get("pick") is Array and g_._id() == "lastolive" else ""])
				if is_instance_valid(g_): print("STEER ", g_._id(), " ", seen_, " ", Mini.caps(["Left, Right", "Stick"]))
			"steer":
				# hold the pointer over a place on the floor (X:Z:SECONDS) and see whether my character goes there
				var g_: Mini = N.game
				var go_t := Time.get_ticks_msec() + int(float(a[3]) * 1000)
				var from_ := Vector2(g_.me.get("x", 0), g_.me.get("z", 0))
				var near_ := 99.0
				while is_instance_valid(g_) and Time.get_ticks_msec() < go_t:
					var e := InputEventMouseMotion.new()
					e.position = g_.at(Vector3(float(a[1]), g_.me.get("y", 0.0), float(a[2]))) * Vector2(get_window().size) / get_viewport().get_visible_rect().size
					e.global_position = e.position
					e.relative = Vector2(3, 3)
					Input.parse_input_event(e)
					near_ = minf(near_, Vector2(g_.me.x, g_.me.z).distance_to(Vector2(float(a[1]), float(a[2]))))
					await get_tree().process_frame
				if is_instance_valid(g_): print("STEER ", g_._id(), " from ", from_.snapped(Vector2(.1, .1)), " to ", [a[1], a[2]], " nearest ", snappedf(near_, .01), " says ", Mini.caps(["Arrows", "Stick"]), " ", g_.live if g_.get("live") != null else "-", " still ", g_.me.get("still"), " stun ", g_.me.get("stun"), " out ", g_.me.get("out"), " lean ", g_.pointed(g_.me), " done ", g_.me.get("done"), " fast ", g_.me.get("fast"))
			"click":
				for d in [true, false]:
					var e := InputEventMouseButton.new()
					e.button_index = MOUSE_BUTTON_LEFT
					e.position = Vector2(float(a[1]), float(a[2])) * Vector2(get_window().size) / get_viewport().get_visible_rect().size
					e.global_position = e.position
					e.pressed = d
					Input.parse_input_event(e)
					await w(.1)
			"focus": print("focus ", get_viewport().gui_get_focus_owner().text if get_viewport().gui_get_focus_owner() else "none", " screen ", G.screen.get_script().resource_path)
			"down": key(a[1], true)
			"up": key(a[1], false)
			"speed": G.pace = float(a[1]); Engine.time_scale = G.pace; Engine.physics_ticks_per_second = int(120 * G.pace); Engine.max_physics_steps_per_frame = 64
			"go":
				G.mode = a[2] if a.size() > 2 else "mini"
				if G.players.is_empty(): G.seat([int(a[3]) if a.size() > 3 else 0])
				G.go(a[1]); await w(1.2)
			"size": get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED; get_window().size = Vector2i(int(a[1]), int(a[2])); print("size ", get_viewport().get_visible_rect().size)
			"pan", "wheel":
				# two fingers on a trackpad, or a mouse wheel: x, y (0 to 1), steps down
				var at_ := Vector2(float(a[1]), float(a[2])) * Vector2(get_window().size)
				var mv := InputEventMouseMotion.new()
				mv.position = at_
				mv.global_position = at_
				Input.parse_input_event(mv)
				await w(.1)
				if a[0] == "pan": for i_ in absi(int(a[3])) * 4:
					var p_ := InputEventPanGesture.new()
					p_.position = at_
					p_.delta = Vector2(0, .25 * signf(float(a[3])))
					Input.parse_input_event(p_)
				else: for i_ in absi(int(a[3])): for d_ in [true, false]:
					var b_ := InputEventMouseButton.new()
					b_.button_index = MOUSE_BUTTON_WHEEL_DOWN if float(a[3]) > 0 else MOUSE_BUTTON_WHEEL_UP
					b_.pressed = d_
					b_.position = at_
					b_.global_position = at_
					Input.parse_input_event(b_)
				await w(.45)
				var p2 = G.screen
				print("ROLL ", Time.get_ticks_msec(), " ", ":".join(a), " -> ", "words %d groups %d" % [G.notes.pad.from, G.notes.pad.gfrom] if G.notes else "knobs %d" % G._pause.get_child(0).from if G._pause and G._pause.has_meta("knobs") else "page %d" % p2.page if "page" in p2 else "line %d" % p2.from)
			"scripts":
				# say new words for every line, see that they come back the same, then put them all back
				var bad_ := 0
				for l_ in Voices.all():
					var was_ := Voices.script_of(l_)
					var new_ := "Zed. Brand new words." if l_[0].begins_with("hi_") else "Brand new words!"
					Words.rescript(l_, new_)
					if Voices.script_of(l_) != new_ or not Words.rescripted(l_): bad_ += 1; print("SCRIPT WRONG ", l_, Voices.script_of(l_))
					Words.rescript(l_, "")
					if Voices.script_of(l_) != was_ or Words.mine: bad_ += 1; print("SCRIPT NOT BACK ", l_, Words.mine); Words.mine.clear()
				print("SCRIPTS ", Voices.all().size(), " wrong ", bad_)
			"allwords": G.take_notes(true); await w(1)
			"knobs": G.knobs(); await w(.5)
			"settle":
				# throw the cup every way there is; whatever it is called when it settles must still be so 6 seconds later
				var g2 = G.screen
				g2.set_process(false)
				var tally_ := [0, 0, 0, 0.0, 0]
				for i_ in 400:
					var s_: Dictionary = g2.S[0]
					g2._hang(s_)
					g2._start(s_, i_ / 399.0)
					var q_: Dictionary = s_.body
					while q_.calm < .12 and q_.t <= 8.0: g2._tumble(q_)
					var first_: float = q_.th
					tally_[3] = maxf(tally_[3], q_.t)
					if q_.t > 8.0: tally_[4] += 1
					var up_: bool = absf(wrapf(first_, -PI, PI)) < .3
					for j_ in 720: g2._tumble(q_)
					var up2_: bool = absf(wrapf(q_.th, -PI, PI)) < .3
					tally_[0] += 1
					if up_: tally_[1] += 1
					if up_ != up2_: tally_[2] += 1; print("SETTLE CHANGED power ", i_ / 399.0, " ", first_, " to ", q_.th)
				print("SETTLE throws %d stood %d changed after %d longest %.1fs ran out %d" % tally_)
			"samecup":
				# both partners in cup a[1], or in two different ones
				var g3 = G.screen
				var lim_ := 0
				while not is_instance_valid(g3) or not g3.get("live") or g3.get("moving"):
					await w(.02)
					g3 = G.screen
					lim_ += 1
					if lim_ % 400 == 0: printerr("WAITING ", g3, " ", g3.get("live"), " ", g3.get("moving"), " ", g3.get("phase"))
				g3.set_process(false)
				g3.balls.clear()
				g3.res.clear()
				var two: Array = g3.S.filter(func(q): return g3.side_of(q) == g3.turnn)
				var other: int = 1 - g3.turnn
				var had_: int = g3._left(other)
				var turn_: int = g3.turnn
				for i_ in 2: N.tell("landed", [two[i_].p.slot, int(a[1 + i_]), 0, false])
				await w(.1)
				var mid_: int = g3._left(other)
				g3._next()
				await w(.7)
				await shot_("cups_" + a[1] + a[2])
				await w(1.6)
				print("SAMECUP ", a[1], " ", a[2], " had ", had_, " before pull ", mid_, " after ", g3._left(other), " same side again ", g3.turnn == turn_)
				g3.set_process(true)
			"bounds":
				# the highest anyone's head gets on screen, and how high it could get
				var g = G.screen
				var best := 9999.0
				var side_ := 9999.0
				var where := []
				var end := Time.get_ticks_msec() + int(float(a[1]) * 1000)
				while Time.get_ticks_msec() < end and is_instance_valid(g) and g == G.screen:
					await get_tree().process_frame
					if not is_instance_valid(g) or not g.get("live") or not g.get("S"): continue
					for who_ in g.S:
						if not who_.g.visible or who_.get("out", 0.0) > 0 or who_.get("done", false): continue
						if g.get("scrolls") and who_ != g.me: continue
						var vv: Vector2 = g.at(who_.g.global_position + Vector3(0, 2.6 * who_.g.scale.y, 0))
						best = minf(best, vv.y)
						if minf(vv.x, g.ui.size.x - vv.x) < side_: where = [who_.x, who_.z if who_.has("z") else who_.y, who_.g.global_position, g.phase, g.cam.fov, g.cam.h_offset]
						side_ = minf(side_, minf(vv.x, g.ui.size.x - vv.x))
						worst["side"] = where
				var far := 9999.0
				if is_instance_valid(g) and g.get("half") != null:
					for xx in [-1, 0, 1]: far = minf(far, g.at(Vector3(g.half.x * xx, (1.55 if g.jumps else 0.0) + 2.6 * g.SIZE, -g.half.y)).y)
				print("WHERE ", worst.get("side"))
				print("BOUNDS fov %.1f %s head %d side %d could %d of %d" % [g.cam.fov / rad_to_deg(2 * atan(g.view.y / 2 / g.reach)) if is_instance_valid(g) and g.get("reach") else 0.0, g.get_script().resource_path.get_file() if is_instance_valid(g) else "?", best, side_, far, g.ui.size.y if is_instance_valid(g) else 0])
			"set": G.set(a[1], int(a[2]))
			"opt":
				G.opt[a[1]] = a[2] == "1" if G.opt[a[1]] is bool else int(a[2])
				G.applied(a[1])
			"phones":
				G.phones.start()
				var f_ := FileAccess.open(a[1], FileAccess.WRITE)
				f_.store_string("%d %s" % [G.phones.port, G.phones.key])
				f_.close()
			"phonecard": G.phone_card()
			"seats": print("SEATS ", G.players.map(func(p_): return [p_.name, p_.human, G.hands[p_.hand] if p_.human and G.duo else ""]), " ", G.screen.get_script().resource_path)
			"bare": G.screen.ui.hide()
			"where4": print("AT ", G.screen.S.map(func(s_): return snappedf(s_.x, .01)))
			"people":
				G.screen.humans = int(a[1])
				G.screen._show()
			"walk":
				# send my own character somewhere in the airport
				var tm: Terminal = N.game
				var to_ := Vector2(float(a[1]), float(a[2]))
				var end_ := Time.get_ticks_msec() + 6000
				while is_instance_valid(tm) and Vector2(tm.me.x, tm.me.z).distance_to(to_) > .6 and Time.get_ticks_msec() < end_:
					var go_ := (to_ - Vector2(tm.me.x, tm.me.z)).normalized()
					tm.me.vx = go_.x * 7; tm.me.vz = go_.y * 7
					await get_tree().process_frame
			"rules_":
				N.game.banned = "Oregon"; N.game.barred = int(a[1])
				for q_ in N.game.lines.values(): q_.queue_free()
				N.game.rules.clear()
				for q_ in ["age", "face", "name", "state", "barred"]: N.game._rule_up(q_)
			"aim_": N.game.aims = [N.game.S[0], N.game.S[1]]; N.game.open_ = true; N.game.said.clear(); N.game.mine.clear()
			"ringbell": N.game.on_ev("ring", [int(a[1]), 7, 0])
			"cut":        # the line goes dead without a goodbye
				if N.peer: N.peer.host.destroy()
				N._cut(N._run)
			"back_": G.come_back()        # what the game does by itself after a lost connection
			"net_": print("NET ep ", N.epoch, " ", N.host, " on=", N.on, " sit=", N.sitting, " ", G.screen.get_script().resource_path.get_file(), " ", G.players.map(func(p_): return [p_.name, p_.owner]), " round ", G.screen.get("round_no"))
			"lounge": G.screen._show("desk"); await w(.3); await shot_("desk" + str(N.id == 1)); G.screen._lounge()
			"port":
				if N.game is Terminal: print("PORT ", N.game.S.map(func(s_): return [s_.p.name, s_.g.visible, roundi(s_.x), roundi(s_.z)]), " gate ", N.game.gate_, " ball ", N.game.b.map(func(v_): return roundi(v_)))
				else: print("PORT gone, on ", G.screen.get_script().resource_path)
			"push":
				# look this way and push, and hold it for the picture
				N.game.me.dx = float(a[1]); N.game.me.dz = float(a[2]); N.game.me.vx = 0.0; N.game.me.vz = 0.0
				N.game.me.g.face = float(a[1]) * .55
				N.game.me.punch = .2
				await w(.06)
			"bags": print("BAGS ", N.game.cases.map(func(q_): return [snappedf(q_.x, .1), snappedf(q_.z, .1), snappedf(q_.y, .1), "off" if q_.off > 0 else "on"]), " me ", [snappedf(N.game.me.x, .1), snappedf(N.game.me.y, .1), snappedf(N.game.me.z, .1)])
			"put": N.game.me.x = float(a[1]); N.game.me.z = float(a[2]); N.game.me.y = float(a[3])
			"peak":
				# how high do I get in this long
				var top_ := 0.0
				var till_ := Time.get_ticks_msec() + int(float(a[1]) * 1000)
				while Time.get_ticks_msec() < till_:
					top_ = maxf(top_, N.game.me.y)
					await get_tree().process_frame
				print("PEAK ", snappedf(top_, .01))
			"washed":
				G.opt.clean = 1
				G.applied("clean")
				var left := RegEx.create_from_string("(?i)beer|wine|\\bgin\\b|\\brum\\b|vodka|whisk|tequila|booze|drunk|tipsy|cocktail|\\bpub\\b|keg|champagne|hammered|sober|spike|shot|bartend")
				var n_ := 0
				for q in CopyList.ALL:
					if q[0].any(func(r_): return "settings" in r_) or q[0] == ["What the host says"]: continue
					var o_ := Words.t(q[1])
					if o_ != q[1]: n_ += 1
					if left.search(o_): print("LEFT ", o_)
				print("WASHED ", n_, "  ", Words.t("Beer pong. Two against two."), " | ", Words.t("Keg King"), " | ", Words.t("Cocktail Party"))
				var quiet_ := 0
				for q in Voices.all(): if Voices.ways(q[0]).is_empty(): quiet_ += 1
				print("HOST SKIPS ", quiet_, " of ", Voices.all().size())
			"trace":
				var last := ""
				var end := Time.get_ticks_msec() + int(float(a[1]) * 1000)
				while Time.get_ticks_msec() < end and not "results" in G.screen.get_script().resource_path:
					var now_ := ""
					if "title" in G.screen: now_ = str(G.screen.title) + " / " + str(G.screen.hint) if G.screen.title is String else ""
					if now_ != last: print("TRACE ", snappedf(Time.get_ticks_msec() / 1000.0, .1), " ", now_)
					last = now_
					await w(.02)
			"sound":
				print("SOUND ", G.screen.get_script().resource_path.get_file(), " on=", G._on, " ", G._tunes.keys().map(func(k): return [k, G._tunes[k].playing, snappedf(G._tunes[k].volume_db, 1), snappedf(G._tunes[k].get_playback_position(), .1)]), " vox=", G._vox.playing, " duck=", snappedf(G._duck, .1))
			"allbots": G.seat([0]); G.players[0].human = false
			"on": G.board = a[1]
			"end":
				# finish now with these scores, best first: end:5,5,2,0
				var l := Array(a[1].split(","))
				for i in 4: N.game.S[i].score = int(l[i])
				for s_ in N.game.S: for k_ in ["since_", "quick_"]: s_.erase(k_)
				N.game.finish(N.game.S.duplicate())
			"ranks": print("RANKS ", N.game._id(), " ", N.game.place, " ", N.game.because, " ", N.game.S.map(func(s_): return s_.score), " won ", N.game.won)
			"shopping":
				# open the snack stand for the first player: shopping:TIPS
				G.players[0].tips = int(a[1])
				G.screen._shop(0)
			"ahead":
				# stand somewhere with so many steps to go: ahead:SPACE:STEPS
				var b_ = G.screen
				b_.active = 0
				G.players[0].pos = int(a[1])
				b_.g[0].position = b_._stand(0)
				b_.guide = {from = int(a[1]), n = int(a[2])}
				b_.num = a[2]
				b_._see(b_.B.pos(int(a[1])), 40.0)
			"skipopen":
				while G.screen.intro or G.screen.active != 0:
					await w(.1)
			"myturn":
				# wait until it is somebody's turn to press Roll here
				var u_ := 0.0
				while u_ < 60 and (G.busy or not N.game.get("btns") or N.game.btns[0].text != "Roll"): await w(.05); u_ += .05
				print("DEV my turn after ", snappedf(u_, .1), " tools ", N.game.tools.map(func(b_): return [b_.visible, b_.text]))
			"rolls":
				# the next few rolls of the game, whoever makes them
				var got_ := []
				var u_ := 0.0
				while not is_instance_valid(N.game) or N.game.get("title") == null: await get_tree().process_frame
				var old_ = N.game.get("title")
				while got_.size() < int(a[1]) and u_ < 60:
					await get_tree().process_frame
					u_ += get_process_delta_time()
					if N.game.get("title") and " rolls " in N.game.title and N.game.title != old_ and (got_.is_empty() or got_[-1] != N.game.title): got_.append(N.game.title)
				print("DEV ", got_, " next ", N.game.pick_n)
			"choose": N.game._choose(int(a[1]))
			"inmini":
				var u_ := 0.0
				while u_ < 100 and not (N.game is Mini and N.game.phase == a[1] and not G.busy): await w(.05); u_ += .05
				print("DEV in ", N.game._id() if N.game is Mini else "nothing", " ", a[1], " can skip ", N.game.can_skip() if N.game is Mini else null)
			"backon":
				var u_ := 0.0
				while u_ < 30 and (N.game is Mini or G.busy): await w(.05); u_ += .05
				print("DEV back on the board after ", snappedf(u_, .1), " round ", N.game.round_no, " '", N.game.title, "' seen ", N.game.world.visible)
			"nominis":
				var from_: int = N.game.round_no
				var u_ := 0.0
				var bad_ := false
				while u_ < 100 and N.game.get("round_no") == from_ or N.game is Mini:
					await w(.05); u_ += .05
					if N.game is Mini: bad_ = true
					if u_ > 100: break
				print("DEV round ", from_, " to ", N.game.get("round_no"), " mini game seen ", bad_)
			"extras": print("DEV extras ", Options.pages()[-1][1].map(func(q_): return q_[1]))
			"tried": print("DEV notes open ", G.notes != null, " menu open ", G._pause != null)
			"tells": print("DEV tools ", N.game.tools.map(func(b_): return b_.visible))
			"couch":
				# couch:X:Z:KEY:SECONDS: start there, hold a key, and say how it went
				var m_ = N.game.me
				N.game.put(m_, float(a[1]), float(a[2]))
				await w(.3)
				if a[3] != "none": for k_ in a[3].split("+"): key(k_, true)
				var way_ := []
				var u_ := 0.0
				while u_ < float(a[4]):
					await get_tree().process_frame
					u_ += get_process_delta_time()
					if way_.is_empty() or u_ - way_[-1][0] > .1: way_.append([snappedf(u_, .01), snappedf(m_.x, .01), snappedf(m_.z, .01), snappedf(m_.y, .01)])
				if a[3] != "none": for k_ in a[3].split("+"): key(k_, false)
				print("DEV couch ", a[3], " ", way_)
			"aims":
				# which way does each arrow turn the aim, from every direction?
				for k_ in ["Right", "Left", "Up", "Down"]:
					key(k_, true); await w(.1)
					var o_ := []
					for d_ in 8:
						N.game.me.spin_ = 0
						o_.append(signi(roundi(1000 * (N.game.turn_aim(N.game.me, d_ * PI / 4 - PI, 2.0, .1) - (d_ * PI / 4 - PI)))))
					key(k_, false); await w(.1)
					print("DEV aim ", k_, " ", o_)
			"till": while not is_instance_valid(N.game) or str(N.game.get(a[1])) != a[2] or G.busy: await get_tree().process_frame
			"boxed":
				# how much of the time do two boxes share space?
				var n_ := 0; var bad_ := 0; var u_ := 0.0
				while u_ < float(a[1]) and N.game.phase == "play":
					await get_tree().process_frame
					u_ += get_process_delta_time()
					var l_: Array = N.game.S.filter(func(s_): return s_ != N.game.guard and s_.mark == 1)
					for i_ in l_.size(): for o_ in N.game.boxes + l_.slice(i_ + 1):
						n_ += 1
						if absf(l_[i_].x - o_.x) < 1.25 and absf(l_[i_].z - o_.z) < 1.15: bad_ += 1
				print("DEV boxes looked at ", n_, " inside each other ", bad_)
			"extras_": G.options(); await w(.2); G.sheet.get_child(0)._tab(4) if G.sheet.get_child(0).has_method("_tab") else print("DEV sheet ", G.sheet.get_children())
			"farewell": G.screen._favours()
			"buyit":
				G.players[0].tips = int(a[1])
				G.screen._offer(0)
			"tallies":
				for i_ in 4: G.players[i_].wins = [2, 1, 2, 0][i_]; G.players[i_].sips = [3, 5, 2, 1][i_]
			"prize": G.screen._place(int(a[2]) if a.size() > 2 else 0, int(a[1]))
			"inkids":
				# what the ink is told along a column of the picture: ids:X:FROM:TO
				RenderingServer.force_draw()
				for c_ in get_viewport().get_camera_3d().get_children():
					if c_ is Ink:
						var im_: Image = c_.sub.get_texture().get_image()
						for y_ in range(int(a[2]), int(a[3])):
							var q_ := im_.get_pixel(int(a[1]), y_)
							print("IDS %d number %.5f line %.5f z %.5f far %.3f" % [y_, q_.r, q_.g, q_.b, 1.0 / maxf(q_.b * q_.b, .00001)])
			"glide":
				# a frozen scene, the camera sliding by a third of a dot at a time, with the lines and without. glide:NAME:FRAMES
				while G.busy: await get_tree().process_frame
				get_tree().paused = true
				for z_ in 20: await get_tree().process_frame
				var gc_ := get_viewport().get_camera_3d()
				var from_ := gc_.global_position
				var dist_ := clampf(from_.y / maxf(.02, gc_.global_basis.z.y), 4.0, 150.0) if gc_.global_basis.z.y > .05 else 12.0
				var dot_ := (dist_ * 2 * tan(deg_to_rad(gc_.fov) / 2) if gc_.projection == Camera3D.PROJECTION_PERSPECTIVE else gc_.size) / get_viewport().get_visible_rect().size.y
				for k_ in 2:
					Ink.on = k_ == 0
					for f_ in int(a[2]):
						gc_.global_position = from_ + gc_.global_basis * Vector3(.33, .21, 0) * dot_ * f_
						await get_tree().process_frame
						RenderingServer.force_draw(false)
						var gi_ := get_viewport().get_texture().get_image()
						gi_.convert(Image.FORMAT_L8)
						var gf_ := FileAccess.open("%s/glide_%s_%d_%d.raw" % [dir, a[1], k_, f_], FileAccess.WRITE)
						gf_.store_32(gi_.get_width()); gf_.store_32(gi_.get_height()); gf_.store_buffer(gi_.get_data())
						if f_ == 0: get_viewport().get_texture().get_image().save_png("%s/glide_%s_%d.png" % [dir, a[1], k_])
				Ink.on = true
				gc_.global_position = from_
				get_tree().paused = false
			"moving":
				# the game as it really runs: every frame is kept as drawn, and then the same instant is drawn again. If the
				# lines are up to date the two are the same picture. moving:NAME:FRAMES
				for f_ in int(a[2]):
					for z_ in 9: await get_tree().process_frame
					await RenderingServer.frame_post_draw
					var one_ := get_viewport().get_texture().get_image()
					RenderingServer.force_draw(false)
					var two_ := get_viewport().get_texture().get_image()
					print("MOVE ", a[1], f_, " drawn by itself ", DisplayServer.window_can_draw(), " fps ", Engine.get_frames_per_second())
					one_.save_png("%s/mov_%s_%d_a.png" % [dir, a[1], f_])
					two_.save_png("%s/mov_%s_%d_b.png" % [dir, a[1], f_])
			"jitter":
				# stand still, then nudge the camera by a hair: anything that changes colour is two surfaces fighting
				var c_ := get_viewport().get_camera_3d()
				if c_:
					while G.busy: await get_tree().process_frame
					get_tree().paused = true
					for z_ in 20: await get_tree().process_frame   # until nothing moves any more
					var home_ := c_.global_position
					# a hundredth of a pixel at the distance it is looking from
					var look_ := -c_.global_basis.z
					var far_ := clampf(home_.y / maxf(.02, -look_.y), 4.0, 150.0) if look_.y < -.05 else 12.0
					if home_.y < 2: far_ = minf(far_, 1.0)   # right beside the walls
					var hair: float = far_ * 2 * tan(deg_to_rad(c_.fov) / 2) / get_viewport().get_visible_rect().size.y * .012 if c_.projection == Camera3D.PROJECTION_PERSPECTIVE else .0003
					var k_ := 0
					for o_ in [Vector3.ZERO, Vector3(1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, 4), Vector3(-1, -1, -4), Vector3(.5, -1, 8)]:
						c_.global_position = home_ + c_.global_basis * (o_ * hair)
						await get_tree().process_frame
						await RenderingServer.frame_post_draw
						get_viewport().get_texture().get_image().save_png("%s/jit_%s_%d.png" % [dir, a[1], k_])
						k_ += 1
					c_.global_position = home_
					get_tree().paused = false
			"spill":
				# paint that runs over the border of the face it lies on: spill:NAME
				var seen_ := {}
				for s_ in Kit.spills(G.screen):
					if s_.over < maxf(.01, s_.a * .02): continue
					var up_: Node = s_.n
					while up_ and not up_ is Garnish: up_ = up_.get_parent()
					if up_ or s_.n.has_meta("loose"): continue   # a tie or a moustache may stick out
					var mt_ = s_.n.material_override
					var k_ := "%s on %s" % [mt_.get_shader_parameter("c").to_html(false) if mt_ is ShaderMaterial and mt_.get_shader_parameter("c") != null else "toned", s_.of.get_meta("thing", "")]
					if a.size() > 2: s_.n.material_override = Kit.flat("ff00ff")
					if not seen_.has(k_): seen_[k_] = []
					seen_[k_].append("%.2f of %.2f at %v" % [s_.over, s_.a, s_.at.snapped(Vector3.ONE * .01)])
				for k_ in seen_: print("SPILL %s: %s x%d %s" % [a[1], k_, seen_[k_].size(), seen_[k_].slice(0, 2)])
				if a.size() > 2:
					get_tree().paused = true
					await get_tree().process_frame
					await RenderingServer.frame_post_draw
					get_viewport().get_texture().get_image().save_png("%s/spill_%s.png" % [dir, a[1]])
					get_tree().paused = false
				print("SPILLED %s: %d" % [a[1], seen_.size()])
			"leak":
				# the same picture with the ink lines and without them, once the wipe between scenes has gone
				var calm_ := 0
				while calm_ < 60:
					await get_tree().process_frame
					calm_ = 0 if G.busy else calm_ + 1
				get_tree().paused = true
				for k_ in 2:
					Ink.on = k_ == 0
					await get_tree().process_frame
					RenderingServer.force_draw()   # a covered window is never drawn, so draw it ourselves
					get_viewport().get_texture().get_image().save_png("%s/leak_%s_%d.png" % [dir, a[1], k_])
				Ink.on = true
				get_tree().paused = false
			"ids":
				# what the ink knows along a line down the screen: ids:X:Y0:Y1, in parts of the screen
				for n_ in get_tree().root.find_children("*", "Camera3D", true, false):
					if not n_.current or n_.has_meta("asks") or n_.get_viewport() != get_viewport(): continue
					for k_ in n_.get_children(): if k_ is Ink:
						var im_: Image = k_.sub.get_texture().get_image()
						var was_c := Color()
						for y_ in range(int(im_.get_height() * float(a[2])), int(im_.get_height() * float(a[3]))):
							var c_ := im_.get_pixel(int(im_.get_width() * float(a[1])), y_)
							if absf(c_.r - was_c.r) > .0003: print("IDS y ", y_, " size ", snappedf((c_.r - .1) / .9 * 24, .01), " line ", snappedf(c_.g / 100, .0001), " z ", snappedf(1 / maxf(.0001, c_.b * c_.b), .01), " before ", snappedf(1 / maxf(.0001, was_c.b * was_c.b), .01))
							was_c = c_
			"tags":
				# everything that is drawn must have its number, or the ink takes it for the floor
				var bad_ := {}
				for n_ in G.screen.find_children("*", "MeshInstance3D", true, false):
					if n_.mesh == null or not n_.has_meta("tag") and not n_.mesh.has_meta("tagged") or n_.get_parent() is Camera3D: continue
					var arr_ = n_.mesh.surface_get_arrays(0)
					var u_ = arr_[Mesh.ARRAY_TEX_UV2]
					var none_ := 0
					if u_ == null: none_ = 1
					else: for v_ in u_: if v_.x <= 0: none_ += 1
					if none_: 
						var k_ := "%s %s tagged %s own %s of %d corners %s" % [n_.get_path(), [n_.get_meta("thing", ""), n_.get_meta("num", 0), n_.is_visible_in_tree()], n_.mesh.has_meta("tagged"), n_.has_meta("tag"), arr_[0].size(), none_]
						bad_[k_] = 1
				print("TAGS ", a[1], " ", bad_.size(), " without a number")
				if a.size() > 2: for k_ in bad_.keys().slice(0, 6): print("TAGS   ", k_)
			"raw": Kit.raw = true
			"solids":
				# every shape on the board, named, at a few moments: solids:NAME[:MOMENTS[:SECONDS APART]]
				var f_ := FileAccess.open("%s/solid_%s.bin" % [dir, a[1]], FileAccess.WRITE)
				var list_ := []
				for n_ in (int(a[2]) if a.size() > 2 else 1):
					if n_: await w(float(a[3]))
					var parts_ := []
					Way._parts(G.screen.world, Transform3D.IDENTITY, parts_)
					for e in parts_:
						var v_: PackedVector3Array = e.t * e.v
						var i_: PackedInt32Array = e.m.surface_get_arrays(0)[Mesh.ARRAY_INDEX]
						list_.append([n_, e.n, e.id, f_.get_position(), v_.size(), i_.size()])
						f_.store_buffer(v_.to_byte_array())
						f_.store_buffer(i_.to_byte_array())
				var B_ = G.screen.B
				var walk_ := {}
				var at_ := {}
				for k_ in B_.MAP:
					at_[str(k_)] = [B_.pos(k_).x, B_.pos(k_).y, B_.pos(k_).z]
					for q_ in B_.next(k_): walk_["%d-%d" % [k_, q_]] = Way.even(B_.ride(k_, q_), .4).map(func(p): return [p.x, p.y, p.z])
				var fl_ := Way._floors.map(func(q): return {n = q.n, y = q.y, p = Array(q.p).map(func(k): return [k.x, -k.y]), hole = Array(q.hole).map(func(k): return [k.x, -k.y])})
				FileAccess.open("%s/solid_%s.json" % [dir, a[1]], FileAccess.WRITE).store_string(JSON.stringify({parts = list_, things = Way.things, floors = fl_, at = at_, walk = walk_, wet = B_.MAP.keys().filter(func(k): return B_.wet(k)), rides = B_.RIDES}))
				print("SOLIDS ", list_.size())
			"footing":
				# does everything that stands on a floor of this board really stand on it?
				var parts_ := []
				Way._parts(G.screen.world, Transform3D.IDENTITY, parts_)
				var bad_ := {}
				for e in parts_:
					var b_: AABB = e.box
					var m_ := b_.get_center()
					if b_.size.y < .12 or b_.size.x < .12 or b_.size.y > 40: continue
					var fl := -99.0
					for f_ in Way._floors: if f_.y > fl and b_.position.y > f_.y - .3 and Geometry2D.is_point_in_polygon(Vector2(m_.x, -m_.z), f_.p) and (f_.hole.is_empty() or not Geometry2D.is_point_in_polygon(Vector2(m_.x, -m_.z), f_.hole)): fl = f_.y
					if fl < -90: continue
					var gap_ := b_.position.y - fl
					if gap_ > .34: continue
					var held: bool = parts_.any(func(q): return q != e and q.box.size.y >= .1 and q.box.grow(.3).intersects(b_) and q.box.position.y < b_.position.y - .02)
					if gap_ > .12 and not held: bad_["floats %.2f above the floor" % gap_ + " at %.1f, %.1f, %.1f size %.1f x %.1f" % [m_.x, b_.position.y, m_.z, b_.size.x, b_.size.y]] = 1
					if gap_ > .12: continue
					# a round bottom corner makes a box look as if it hovers
					var lo := [99.0, -99.0]
					var hi := [99.0, -99.0]
					for v_ in e.v:
						var u_: Vector3 = e.t * v_
						if u_.y < b_.position.y + .02: lo = [minf(lo[0], u_.x), maxf(lo[1], u_.x)]
						if u_.y < b_.position.y + .6: hi = [minf(hi[0], u_.x), maxf(hi[1], u_.x)]
					if hi[1] - hi[0] > .8 and b_.size.y > .3 and lo[1] - lo[0] > (hi[1] - hi[0]) * .5 and hi[1] - hi[0] - (lo[1] - lo[0]) > .16 and hi[1] - hi[0] < 12: bad_["round foot (%.2f of %.2f)" % [lo[1] - lo[0], hi[1] - hi[0]] + " at %.1f, %.1f, %.1f" % [m_.x, b_.position.y, m_.z]] = 1
				for q_ in Way.report: if q_[5] == 0: bad_["shade lost" + " at %.1f, %.1f, %.1f (%d points)" % [q_[1], q_[2], q_[3], q_[4]]] = 1
				for q_ in bad_: print("FOOT ", q_)
				print("FOOT checked ", parts_.size(), " parts, ", bad_.size(), " to look at")
			"sofa":
				# walk into a sofa from three sides, then jump on it: where do you end up?
				if not G.screen.port:
					G.screen._show("desk")
					await w(.4)
				G.screen._lounge()
				await w(2.0)
				var h_: Terminal = G.screen.port
				var y_: Dictionary = h_.me
				for go_ in [["front", -3.3, 4.2, "up"], ["left end", -6.7, 2.0, "right"], ["right end", .9, 2.1, "left"], ["behind", -3.3, -.9, "down"]]:
					y_.x = go_[1]; y_.z = go_[2]; y_.y = 0.0; y_.vx = 0.0; y_.vz = 0.0
					await w(.2)
					var l_ := []
					var k_: String = {up = "Up", down = "Down", left = "Left", right = "Right"}[go_[3]]
					key(k_, true)
					for n_ in 6:
						await w(.2)
						l_.append([snappedf(y_.x, .1), snappedf(y_.y, .1), snappedf(y_.z, .1)])
						if n_ == 3: await shot_("sofa_" + go_[0].replace(" ", ""))
					key(k_, false)
					print("SOFA ", go_[0], " ", l_)
				y_.x = -3.3; y_.z = 2.0; y_.y = 1.06
				await w(.5)
				var top_ := 0.0
				key("Space", true)
				for n_ in 30:
					await get_tree().process_frame
					top_ = maxf(top_, y_.y)
				key("Space", false)
				await w(.6)
				print("SOFA rest ", snappedf(y_.y, .01), " jump top ", snappedf(top_, .1))
				await shot_("sofa_on")
			"still": G.set_meta("still", true)
			"fork":
				G.screen.active = int(a[1])
				G.players[int(a[1])].tips = 9
				G.screen.guide = {from = G.players[0].pos, n = 4, via = -1}
				G.screen._fork(int(a[1]), G.screen.B.next(G.players[int(a[1])].pos))
			"duel":
				G.screen.active = int(a[1])
				G.screen._follow(int(a[1]))
				G.screen._showdown(int(a[1]))
			"spots":
				# everybody somewhere: spots:A:B:C:D
				for i_ in 4: G.players[i_].pos = int(a[1 + i_])
				for i_ in 4: G.screen.g[i_].position = G.screen._stand(i_)
			"takeoff":
				# the plane goes and the next one comes in, with pictures: takeoff:NAME:SECONDS
				var p_ = G.screen
				p_.active = -1
				var off_ := [false]
				(func(): await p_.B._leave(p_, p_.st); off_[0] = true).call()
				for q in int(float(a[2]) / .5):
					await w(.5)
					await shot_("%s%02d" % [a[1], q])
				print("LEFT done ", off_[0], " ", p_.st)
			"evgo":
				# the same, but carry on at once, so the shapes can be measured while it runs: evgo:SPACE
				G.screen.active = -1
				G.screen.B.event(G.screen, 0, int(a[1]), G.screen.st)
			"event":
				# set off what happens on one space, and take pictures of it: event:SPACE:NAME:SECONDS
				var b_ = G.screen
				var ev_ := [false]
				b_.active = -1
				(func(): await b_.B.event(b_, 0, int(a[1]), b_.st); ev_[0] = true).call()
				var n_ := 0
				var t0_ := 0.0
				while not ev_[0] and t0_ < 14:
					await w(float(a[3]))
					t0_ += float(a[3])
					if not ev_[0]: await shot_("%s%d" % [a[2], n_])
					n_ += 1
				print("EVENT ", a[1], " took ", snappedf(t0_, .1), " at ", G.players.map(func(p_): return p_.pos), " tips ", G.players.map(func(p_): return p_.tips))
			"rideon":
				# one ride, photographed on the way: rideon:FROM:TO:NAME
				var b_ = G.screen
				b_.active = 0
				G.players[0].pos = int(a[1])
				b_.g[0].position = b_._stand(0)
				G.players[0].pos = int(a[2])
				b_._see((b_.B.pos(int(a[1])) + b_.B.pos(int(a[2]))) / 2, 44.0)
				b_.see = b_.want
				var ev_ := [false]
				(func(): await b_._ride(0, b_.B.ride(int(a[1]), int(a[2])), b_.B.RIDES["%s-%s" % [a[1], a[2]]], b_._stand(0)); ev_[0] = true).call()
				var n_ := 0
				while not ev_[0] and n_ < 5:
					await w(.22)
					await shot_("%s%d" % [a[3], n_])
					n_ += 1
			"card":
				# King's Cup: make every card left this rank
				for i_ in N.game.pile.size(): if N.game.pile[i_] >= 0: N.game.pile[i_] = int(a[1]) + 13 * (i_ % 4)
			"level":
				# finish now, everybody on the same score
				for s_ in S_(): s_.score = 4
				N.game.finish(S_().duplicate())
			"see":
				G.screen.set_process(false)
				G.screen.world.visible = true
				G.screen._see(Vector3(float(a[1]), float(a[4]) if a.size() > 4 else 0.0, float(a[2])), float(a[3])); G.screen.see = G.screen.want; G.screen._cam(0); G.screen.title = ""
			"deal":
				# the big card in the middle of the board, both kinds, and the last shakers
				var g_ = G.screen
				while not g_.active >= 0: await get_tree().process_frame
				g_.deal_ = {kind = "coaster", t = 0.0, flip = .3, face = g_.LUCK[int(a[1])]}
				await w(.2); await shot_("deal1"); await w(1.0); await shot_("deal2")
				g_.deal_ = {kind = "game", t = 0.0, id = "pour", on = true, face = ["Perfect Pour", "Three pours. Stop at the ring."]}
				await w(.8); await shot_("deal3")
				g_.deal_ = {}
				var c_ = g_._taxi(); c_.position = g_.g[0].position + Vector3(-4, 0, .2)
				g_._trap(1, 0)
				await w(.6); await shot_("deal4")
			"stamp": print("STAMP ", a[1], " ", snappedf(N.clock(), .1))   # what time it is in the game
			"until":
				var t := 0.0
				while t < 400 and not (G.screen and a[1] in G.screen.get_script().resource_path): await w(.1); t += .1
				print("reached ", a[1], " after ", snappedf(t, .1))
			"fps": print("fps ", Performance.get_monitor(Performance.TIME_FPS), " draws ", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
			"shot":
				# a covered window is never drawn, so draw it ourselves
				RenderingServer.force_draw()
				get_viewport().get_texture().get_image().save_png("%s/%s.png" % [dir, a[1]])
	get_tree().quit()

