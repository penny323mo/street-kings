extends SceneTree
## godot --headless --path game -s ../tests/world_text.gd   The words of the map and of the street: complete in every language, the same {0} places, letters the fonts really have, and room for them on a phone of 844x390.
var good := 0; var bad := 0; var map: WorldMap; var spy: Array = []; var seen := 0
func ok(c: bool, what: String) -> void:
	if c: good += 1
	else: bad += 1; print("FAIL ", what)
func _initialize() -> void: _all.call_deferred()
func frames(n: int) -> void: for i in n: await process_frame
static func holes(t: String) -> Array:
	var o := {}
	for m in RegEx.create_from_string("\\{\\d+\\}").search_all(t): o[m.get_string()] = 1
	var k := o.keys(); k.sort(); return k
static func cjk(t: String) -> bool:
	for i in t.length(): if t.unicode_at(i) >= 0x2E80: return true
	return false
func pair(id: String, row: Array) -> void:
	ok(row.size() == Tx.LANGS.size() and row.all(func(t: Variant) -> bool: return t is String and (t as String).strip_edges() != ""), id + " is not there in every language: %s" % [row])
	for t: String in row:
		for v in t.split("|"): ok(holes(v) == holes(row[0]), "%s: other places in \"%s\" than in \"%s\"" % [id, v, row[0]])
		for f: FontFile in [Kit.bold, Kit.body]: for i in t.length(): if t.unicode_at(i) > 32 and not f.has_char(t.unicode_at(i)): ok(false, "%s: no letter %s in the font; run tools/pipeline/fonts.py" % [id, t[i]])
	if row.size() > 1: ok(not cjk(row[1]), id + ": Chinese in the English column")
	ok(not "|" in row[0], id + ": a plural in Chinese")
## Every key the code asks for by its full name is in the table.
func asked() -> void:
	var r := RegEx.create_from_string("Wx\\.s\\(\"([\\w.]+)\"[,)]")
	for f in DirAccess.get_files_at("res://world"):
		if not f.ends_with(".gd"): continue
		for m in r.search_all(FileAccess.get_file_as_string("res://world/" + f)): var k := m.get_string(1); ok(Wx.TABLE.has(k), "%s asks for %s" % [f, k])
func state(n: String, who: String) -> Dictionary:
	var d := Journey.fresh(who)
	for i: String in Places.ids(): if n != "new": d.rep[i] = {"mid": 39, "ready": 60, "king": 96, "full": 100}[n]
	if n in ["king", "full"]: for p in Places.LIST: for s: String in p.sports: d.kings.append(Journey.key(p.id, s))
	return d
func look_at_it(what: String) -> void:
	spy = []; Kit.spy = spy; map.over.queue_redraw(); map.card.queue_redraw(); for c in map.card.get_children() + map.tools_.get_children(): c.queue_redraw()
	await frames(2); Kit.spy = null; var v := map.over.size; var box := map._box(); var top := box.end.y; var low := 0.0; var lowest := ""
	ok(not spy.is_empty(), what + ": nothing was written")
	for c in map.card.get_children(): if c is SlantButton: top = minf(top, c.position.y)
	for t: Dictionary in spy:
		seen += 1; var it: CanvasItem = t.c; var r: Rect2 = it.get_global_transform() * (t.r as Rect2); var at := "%s: \"%s\"" % [what, t.s]
		ok(t.size >= Kit.SMALL, at + " is %d points small" % t.size); ok(t.max <= 0.0 or r.size.x <= t.max + 1.0, at + " needs %d, has room for %d" % [r.size.x, t.max])
		if it is SlantButton: ok(r.size.x <= it.room() + 1.0 and it.get_global_rect().grow(1).encloses(r), at + " sticks out of its button")
		elif it == map.card: ok(box.grow_side(SIDE_LEFT, -20).grow_side(SIDE_RIGHT, -12).encloses(r), at + " sticks out of the card by %s" % [r])
		elif it == map.over and t.s in Places.LIST.map(func(p: Dictionary) -> String: return Places.title(p.id)): ok(r.size.x < 300.0, at + " is a plate %d wide" % r.size.x)
		elif it == map.over: ok(Rect2(Vector2.ZERO, v).encloses(r), at + " leaves the screen")
	for t: Dictionary in spy: if t.c == map.card and (t.r as Rect2).end.y > low: low = (t.r as Rect2).end.y; lowest = t.s
	ok(low < top + 1.0, "%s: \"%s\" ends at %d, the buttons begin at %d" % [what, lowest, low, top])
	if map.about != null and is_instance_valid(map.about) and map.about.is_inside_tree(): ok(map.about.get_combined_minimum_size().x <= box.size.x - 60.0, what + ": the text about the place is too wide")
	for a in spy: for b in spy: if a.c == map.card and b.c == map.card and a.s < b.s: ok(not (a.r as Rect2).grow(-1.5).intersects((b.r as Rect2).grow(-1.5)), "%s: \"%s\" lies on \"%s\"" % [what, a.s, b.s])
func _all() -> void:
	SaveGame.path = "user://test_world_text.json"; SaveGame.load_all(); root.size = Vector2i(844, 390); Kit.side = 47.0
	for k: String in Wx.TABLE: pair(k, Wx.TABLE[k])
	for p in Places.LIST: for k: String in ["name", "area", "about"]: pair("%s.%s" % [p.id, k], p[k])
	asked()
	for l: String in Tx.LANGS:
		Tx.set_lang(l)
		for n: String in ["new", "mid", "ready", "king", "full"]:
			if map: map.queue_free(); await frames(2)
			WorldMap.walk = true; map = WorldMap.new(); root.add_child(map); map.setup("imani" if n != "new" else "lok", state(n, "imani" if n != "new" else "lok")); map.intro = 1.0; map.set_process(false); await frames(1)
			for id: String in Places.ids(): map.at = id; map.pos = map._node_at(id); map.focus = map.pos; map.look = id; map._aim(1.0); map._card(); await look_at_it("%s %s %s" % [l, n, id])
			for h: String in ["keys", "pad", "touch"]: map.device = h; map.hint_t = 0.0; map.walked = false; await look_at_it("%s hint %s" % [l, h])
			map.device = ""; map.said = {"s": Wx.s("map.new", [Places.title("kuniam")]), "t": 0.0}; await look_at_it(l + " news")
	# what somebody says in the street has two lines on its card, over the button, and no line begins with a full stop or a comma
	for l: String in Tx.LANGS:
		Tx.set_lang(l)
		for k: String in Wx.TABLE:
			if not k.begins_with("story.") and not k.begins_with("say."): continue
			var s := Explore.lines(Wx.s(k), 768, 23); var n := s.count("\n") + 1 if not Tx.en() else roundi(Kit.body.get_multiline_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, 772, 23).y / Kit.body.get_height(23)); ok(n <= 2, "%s, %s: %d lines" % [l, k, n])
			if not Tx.en(): ok(s.replace("\n", "") == Wx.s(k) and Array(s.split("\n")).all(func(q: String) -> bool: return q != "" and not q[0] in Explore.MARKS), "%s is broken badly: %s" % [k, s])
	Tx.set_lang("zh")
	ok(Wx.missing.is_empty(), "unknown keys: %s" % [Wx.missing.keys()]); print("world_text: %d words, %d texts measured, %d checks, %d failed" % [Wx.TABLE.size() + Places.LIST.size() * 3, seen, good + bad, bad]); quit(1 if bad else 0)
