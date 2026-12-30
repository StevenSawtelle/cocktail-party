extends Node
## Tries the real code route: one copy hosts, the other joins with the code from a file.
func _ready() -> void:
	var f := OS.get_environment("CODEFILE")
	if OS.get_environment("ROLE") == "host":
		var ok: bool = await N.start_host()
		print("HOST ok ", ok, " outside address found ", not N._me_out.is_empty(), " ", N.status)
		var o := FileAccess.open(f, FileAccess.WRITE)
		o.store_string(N.code)
		o.close()
		var t := 0.0
		while t < 30 and N.roster.size() < 2:
			await get_tree().process_frame
			t += get_process_delta_time()
		print("HOST players ", N.roster.size(), " after ", snappedf(t, .1), " boards up ", N._boards.map(func(b): return b.up))
		await get_tree().create_timer(4).timeout
		print("HOST ping ", N.ping)
	else:
		while not FileAccess.file_exists(f): await get_tree().create_timer(.2).timeout
		await get_tree().create_timer(.3).timeout
		var t := Time.get_ticks_msec()
		var ok: bool = await N.start_join(FileAccess.get_file_as_string(f))
		print("JOIN ok ", ok, " in ", Time.get_ticks_msec() - t, " ms ", N.status)
		await get_tree().create_timer(3).timeout
		print("JOIN ping ms ", N.ms(), " roster ", N.roster.size())
	N.leave()
	get_tree().quit()
