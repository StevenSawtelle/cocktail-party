class_name Words
## Every word the game shows can be changed. Text goes through t() just before it is drawn, so the rest of the game
## never knows: it still deals in the original words. Changes live in user://words.json, which a new version never touches.
## tools/build.sh copies them into words.json in the project, which is how they reach every version built after that.
static var FILE := "user://words.json"     ## tests point this somewhere else
const BUILT := "res://words.json"

static var mine := {}          ## the original words: yours. {1} stands for something the game fills in
static var watching := false   ## collecting what is on the screen
static var seen := {}          ## the words as drawn: where on the screen (0 to 1), or an empty Rect2
static var raw := 0            ## above 0, words are drawn exactly as given: the pages for changing them
static var _from := ""
static var _known := {}        ## words: answer, so each is only worked out once
static var _rows := {}         ## original words: row
static var _forms := []        ## the ones with gaps: [row, matcher, longest plain part, how much is plain]

## A row is [the original words, [where it appears], [host lines said with it]].
static func rows() -> Dictionary:
	if _rows: return _rows
	for q in CopyList.ALL: _rows[q[1]] = [q[1], q[0], q[2]]
	var gap := RegEx.create_from_string("\\{\\d\\}")
	for k in _rows:
		if not "{1}" in k: continue
		var re := "^"
		var plain := 0
		var part := ""
		var at := 0
		for m in gap.search_all(k) + [null]:
			var p: String = k.substr(at, (m.get_start() if m else k.length()) - at)
			plain += p.length()
			if p.length() > part.length(): part = p
			re += _safe(p) + ("([\\s\\S]*?)" if m else "$")
			if m: at = m.get_end()
		_forms.append([_rows[k], RegEx.create_from_string(re), part, plain])
	_forms.sort_custom(func(a, b): return a[3] > b[3])
	return _rows

static func _safe(s: String) -> String:
	for c in "\\.+*?()[]{}|^$": s = s.replace(c, "\\" + c)
	return s

static func _load() -> void:
	if _from == FILE: return
	_from = FILE
	mine = {}
	_known.clear()
	for f in [FILE, BUILT]:
		if not FileAccess.file_exists(f): continue
		var d = JSON.parse_string(FileAccess.get_file_as_string(f))
		if d is Dictionary:
			for k in d: if d[k] is String: mine[k] = d[k]
			return

static func _letters(s: String) -> bool: return s.to_upper() != s.to_lower()

## Which row some words on the screen came from, and what the game had filled in. [] if it is not a listed one.
static func find(s: String) -> Array:
	var all := rows()
	if all.has(s): return [all[s], []]
	# the same words with a capital put on the front
	var lo := s.left(1).to_lower() + s.substr(1)
	if all.has(lo): return [all[lo], []]
	if s.ends_with("!") and all.has(s.left(-1)): return [all[s.left(-1)], []]
	for q in _forms:
		if not q[2] in s: continue
		var m: RegExMatch = q[1].search(s)
		if m: return [q[0], Array(m.strings).slice(1)]
	return []

## The words to show for some original words.
static func t(s: String) -> String: return s if raw else yours(s)

## The same, even on the pages that show words as they are.
static func yours(s: String) -> String: return Clean.wash(_yours(s)) if clean and _letters(s) and not s.begins_with("pad.") else _yours(s)
static var clean := false      ## mocktails: nothing alcoholic, whoever wrote it

static func _yours(s: String) -> String:
	_load()
	if mine.is_empty() or s == "" or s.begins_with("pad."): return s
	if _known.has(s): return _known[s]
	if not _letters(s): return s
	var out := s
	if mine.has(s): out = mine[s]
	elif s.ends_with("!") and not rows().has(s) and rows().has(s.left(-1)): out = _yours(s.left(-1)) + "!"
	else:
		var f := find(s)
		if f and f[1]:
			out = mine.get(f[0][0], f[0][0])
			for i in f[1].size(): out = out.replace("{%d}" % (i + 1), char(0xE000 + i))
			for i in f[1].size(): out = out.replace(char(0xE000 + i), mine.get(f[1][i], f[1][i]))
		elif f and mine.has(f[0][0]) and f[0][0] != s: out = mine[f[0][0]].left(1).to_upper() + mine[f[0][0]].substr(1)
	if _known.size() > 3000: _known.clear()
	_known[s] = out
	return out

## Remember that these words are being shown, and where.
static func mark(ci: CanvasItem, s: String, r: Rect2) -> void:
	if raw or not _letters(s) or s.begins_with("pad."): return
	if ci.get_viewport() != ci.get_tree().root:
		if not seen.has(s): seen[s] = Rect2()
		return
	var full := ci.get_viewport_rect().size
	var q := ci.get_global_transform_with_canvas() * r
	if not Rect2(Vector2.ZERO, full).intersects(q) or ci.get_canvas_layer_node() and ci.get_canvas_layer_node().layer >= 120: return
	seen[s] = Rect2(q.position / full, q.size / full)

## Change some words, or put them back with "". False if it could not be saved.
static func put(k: String, s: String) -> bool:
	_load()
	s = s.strip_edges()
	if s == "" or s == k: mine.erase(k)
	else: mine[k] = s
	_known.clear()
	_signs(Engine.get_main_loop().root)
	var f := FileAccess.open(FILE, FileAccess.WRITE)
	if f == null: return false
	f.store_string(JSON.stringify(mine, "\t", true))
	return true

## Words standing in the 3D world keep their originals, so they can be changed too.
static func _signs(n: Node) -> void:
	if n is Label3D and n.has_meta("words"): n.text = t(n.get_meta("words"))
	for c in n.get_children(): _signs(c)

static func signs(n: Node) -> void:
	if n.has_meta("lettering") and n.is_visible_in_tree() and _letters(n.get_meta("lettering")) and not seen.has(n.get_meta("lettering")):
		var c_ := n.get_viewport().get_camera_3d()
		if c_ and c_.is_position_in_frustum(n.global_position): seen[n.get_meta("lettering")] = Rect2()
	if n is Label3D and n.has_meta("words") and n.is_visible_in_tree() and _letters(n.text):
		var cam := n.get_viewport().get_camera_3d()
		var s: String = n.get_meta("words")
		if cam and not seen.has(s) and cam.is_position_in_frustum(n.global_position):
			var r := Rect2()
			if n.get_viewport() == n.get_tree().root:
				var full: Vector2 = n.get_viewport().get_visible_rect().size
				var a: AABB = n.get_aabb()
				r = Rect2(cam.unproject_position(n.to_global(a.position)), Vector2.ZERO).expand(cam.unproject_position(n.to_global(a.end)))
				r = Rect2(r.position / full, r.size / full)
			seen[s] = r
	for c in n.get_children(): signs(c)

## What is on the screen right now, from the top down: [row, where, exactly what the game asked for].
static func here() -> Array:
	var out := []
	var had := {}
	var names := {}
	for p in G.players: if not Garnish.CAST.any(func(c): return c.n == p.name): names[p.name] = true
	for s in seen:
		if names.has(s): continue
		var f := find(s)
		if not f:
			# words with a number in them change all the time, so there is nothing to hold on to
			if RegEx.create_from_string("\\d").search(s): continue
			f = [[s, [], []], []]
		for r in [f[0]] + f[1].map(func(q): return rows().get(q)):
			if r == null or had.has(r[0]): continue
			had[r[0]] = true
			out.append([r, seen[s], s])
	out.sort_custom(func(a, b): return a[1].position.y + a[1].position.x * .01 < b[1].position.y + b[1].position.x * .01)
	return out

static func plain(s: String) -> String:
	var o := ""
	for c in s.to_lower(): if _letters(c) or c.is_valid_int(): o += c
	return o

## Change what the host says for a line, and the same words wherever else they are shown. "" puts the originals back.
static func rescript(l: Array, s: String) -> bool:
	s = s.replace("\n", " ").strip_edges()
	var k: String = l[0]
	if k.begins_with("g_"): return put(l[1], s.trim_suffix("!"))
	if k.begins_with("hi_"):
		var c: Dictionary = Garnish.CAST[int(k)]
		if s == "": return put(c.n, "") and put(c.line, "")
		# "Name. What they say"
		var who := yours(c.n)
		if not s.begins_with(who + ". "):
			var i := s.find(". ")
			if i < 1: return put(c.line, s)
			who = s.left(i)
		return put(c.n, who) and put(c.line, s.substr(who.length() + 2))
	var ok := put(l[2], s)
	for r in rows().values():
		if k not in r[2] or r[0] == l[2] or plain(r[0]) != plain(l[2]): continue
		# signs often leave off the full stop
		var bare: bool = r[0][-1] not in ".!?" and s != "" and s[-1] in ".!?"
		ok = put(r[0], s.left(-1) if bare else s) and ok
	return ok

## Is the host saying something other than the original words?
static func rescripted(l: Array) -> bool:
	_load()
	if l[0].begins_with("g_"): return mine.has(l[1])
	if l[0].begins_with("hi_"): return mine.has(Garnish.CAST[int(l[0])].n) or mine.has(Garnish.CAST[int(l[0])].line)
	return mine.has(l[2])

## The host's script for a line, in your words.
static func script_of(l: Array) -> String:
	var k: String = l[0]
	if k.begins_with("hi_"):
		var c: Dictionary = Garnish.CAST[int(k)]
		return "%s. %s" % [yours(c.n), yours(c.line)]
	if k.begins_with("g_"): return yours(l[1]) + "!"
	return yours(l[2])
