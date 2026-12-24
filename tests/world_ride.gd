extends SceneTree
## godot --headless --path game -s ../tests/world_ride.gd   By bus between the grounds, inside the real application (CR-056): Tap Seac -> every open ground and back, and straight from ground to ground, choosing with thumbs, keys and pad, never longer than three seconds, skipped by a touch, back without going, closed stops, the save file, a match at the
## other end and back on the spot.
var main: Main; var good := 0; var bad := 0
func ok(c: bool, what: String) -> void:
	if c: good += 1
	else: bad += 1; print("FAIL ", what)
func _initialize() -> void: SaveGame.path = "user://test_world_ride.json"; _wipe(); _go.call_deferred()
func _wipe() -> void: for x: String in ["", ".bak", ".bak2", ".tmp", ".damaged"]: if FileAccess.file_exists(SaveGame.path + x): DirAccess.remove_absolute(ProjectSettings.globalize_path(SaveGame.path + x))
func frames(n := 3) -> void: for i in n: await process_frame
func street() -> Explore: return main.get("street") as Explore
func find(n: Node, l: String) -> SlantButton:
	if n is SlantButton and n.label.begins_with(l) and not n.is_queued_for_deletion() and n.is_visible_in_tree(): return n
	for c in n.get_children(): var r := find(c, l); if r: return r
	return null
func key(k: Key) -> void: for down: bool in [true, false]: var q := InputEventKey.new(); q.physical_keycode = k; q.keycode = k; q.pressed = down; Input.parse_input_event(q); Input.flush_buffered_events(); await process_frame
func pad(b: JoyButton) -> void: for down: bool in [true, false]: var q := InputEventJoypadButton.new(); q.button_index = b; q.pressed = down; Input.parse_input_event(q); Input.flush_buffered_events(); await process_frame
func tap(p: Vector2) -> void: for down: bool in [true, false]: var q := InputEventScreenTouch.new(); q.index = 3; q.position = root.get_final_transform() * p; q.pressed = down; Input.parse_input_event(q); Input.flush_buffered_events(); await process_frame
## Stands at the stop and presses: the map asks where to.
func stop() -> bool:
	var e := street(); var b: Array = e.street.plan.bus; var from := e.place; e._stand(e.street.push(Vector2(b[0], b[1]), Explore.BODY), 0.0, 0.0); await frames(4); ok(e.near().get("icon") == "bus", "%s: nothing to press at the stop: %s" % [from, e.near()]); e.act(); await frames(4)
	var good_ := main.map != null and street() == null and main.map.stop == from and WorldMap.from == ""; ok(good_, "%s: the stop does not open the choice of a stop" % from); return good_
## Rides on and gives back how many seconds of the game went by until he stood in the street.
func arrive() -> float:
	var t := 0.0; while main.map != null and t < 9.0: main.map._process(1.0 / 60.0); t += 1.0 / 60.0; if main.map == null or main.map.done: break
	await frames(3); return t
## What stands between the camera and him when he gets off, whether it stops the camera or not: a shelter does not, and he would stand hidden behind its board. "" = one sees him.
func hidden(e: Explore) -> String:
	var a := e.view.cam.global_position; var p := e.me().pos
	for h: float in [0.5, 1.1, 1.6]:
		for i in 60:
			var q := a.lerp(Vector3(p.x, h, p.y), i / 60.0)
			for b: Array in e.street.box: if q.x > b[0] and q.x < b[2] and q.z > b[1] and q.z < b[3] and q.y > b[4] and q.y < b[5]: return "box %s" % [b]
			for r: Array in e.street.rnd: if Vector2(q.x - r[0], q.z - r[1]).length() < r[2] and q.y < r[3]: return "round %s" % [r]
	return ""
func at(id: String, how: String) -> void:
	var e := street(); ok(e != null and main.map == null and e.place == id and SaveGame.data.world.by.lok.at == id, "%s: he is not at %s but %s" % [how, id, e.place if e != null else "nowhere"]); if e == null: return
	var a: Array = e.street.plan.spawn.get("bus", e.street.plan.spawn[""]); ok(e.me().pos.distance_to(Vector2(a[0], a[1])) < 0.6 and Explore.came == "", "%s: he does not get off at the stop of %s: %s" % [how, id, e.me().pos]); ok(e.scene is StreetScene and e.gangs.size() == Places.ready(id).size(), "%s: nobody waits at %s" % [how, id])
	ok(JSON.parse_string(FileAccess.get_file_as_string(SaveGame.path)) is Dictionary, "%s: no save file" % how)
	ok(hidden(e) == "", "%s: he gets off at %s behind something: %s" % [how, id, hidden(e)])
func _go() -> void:
	root.size = Vector2i(1280, 720); main = Main.new(); root.add_child(main); await frames(); SaveGame.data.flags.tutorial = true; main.open_map("lok"); await frames(); var j: Dictionary = SaveGame.data.world.by.lok; var all: Array = Street.places()
	# somebody new: every other stop is closed, he can look and go back
	main.open_street("tapseac", "lok"); await frames(4); var p0 := Vector2.ZERO
	if await stop():
		var m := main.map; p0 = Vector2(j.street.tapseac.x, j.street.tapseac.z); ok(m.look == "tapseac" and m.nearest() == "tapseac" and find(m, Wx.s("card.ride")) == null, "a stop is offered to somebody who has none"); for id: String in Places.ids(): ok(not m.can_ride(id), "somebody new can ride to " + id); m.ride(id); ok(m.ride_t < 0.0, "the bus leaves for a closed stop: " + id)
		await key(KEY_ESCAPE); await frames(4); ok(street() != null and street().place == "tapseac" and street().me().pos.distance_to(p0) < 0.05 and j.at == "tapseac", "Esc does not bring him back to the stop"); if street() == null: _end(); return
	for id: String in Places.ids(): j.rep[id] = 30
	j.rep.tapseac = 70; j.news = []
	# there and back between Tap Seac and every ground, then from each ground straight to the next one and home; in turn by thumb, key and pad
	var n := 0; var legs := []; var far: Array = ["saivan", "areia"] + all.filter(func(q: String) -> bool: return not q in ["tapseac", "saivan", "areia"])
	for id: String in far: legs.append_array([["tapseac", id], [id, "tapseac"]])
	for i in far.size(): legs.append([far[i - 1] if i > 0 else "tapseac", far[i]])
	legs.append_array([[far.back(), "areia"], ["areia", "saivan"], ["saivan", "tapseac"]])
	for leg: Array in legs:
		if street() == null or street().place != leg[0]: ok(false, "he is not at %s" % leg[0]); _end(); return
		if not await stop(): _end(); return
		var m := main.map; var how := "%s to %s by %s" % [leg[0], leg[1], ["thumb", "key", "pad"][n % 3]]; ok(m.look != leg[0] and m.can_ride(m.look) and not m.can_ride(leg[0]), "%s: opens with %s" % [how, m.look]); ok(find(m, Wx.s("card.walk")) == null and find(m, Wx.s("card.play")) == null, how + ": the card offers more than the ride")
		m.look = leg[1]; m._card(); await frames(2); var b := find(m, Wx.s("card.ride")); ok(b != null and b.sub.contains(Places.title(leg[1])), how + ": no button for the ride"); if b == null: _end(); return
		match n % 3:
			0: await tap(b.get_global_rect().get_center())
			1: await key(KEY_ENTER)
			2: await pad(JOY_BUTTON_A)
		ok(main.map != null and main.map.ride_t >= 0.0 and main.map.bus != null and not main.map.model.visible, how + ": the bus does not leave"); if main.map == null or main.map.ride_t < 0.0: _end(); return
		if n % 2 == 0: var t: float = await arrive(); ok(t > 0.6 and t < 3.0, "%s takes %.1f s" % [how, t])
		else:
			for i in 14: main.map._process(1.0 / 60.0)
			await [tap.bind(Vector2(640, 360)), key.bind(KEY_SPACE), pad.bind(JOY_BUTTON_B)][n % 3].call(); await frames(3); ok(main.map == null, how + ": the ride cannot be skipped")
		at(leg[1], how); n += 1
	# a match at the other end, and back on the spot
	for id: String in ["saivan", "areia"]:
		main.open_street(id, "lok"); await frames(4); var e := street(); var g: Dictionary = e.gangs[0]; e._stand(e.street.push(Explore.middle(g.men) + Vector2(-1.7, 0.6), Explore.BODY), 1.0, 1.0); await frames(4); var p := e.me().pos; e.act(); await frames(4); var b := find(e, Wx.s("street.yes")); ok(b != null, id + ": the three do not ask"); if b == null: continue
		b.pressed.emit(); await frames(4); var fb: bool = g.sport == "football"; ok(street() == null and main.cfg.kind == "world" and main.cfg.place == id and (main.fb != null) == fb, "%s: not its match: %s" % [id, main.cfg]); main.pause(); await frames(2); main.leave(); await frames(5); ok(street() != null and street().place == id and street().me().pos.distance_to(p) < 0.1, "%s: after the match he is not on his spot" % id)
		if street() == null: _end(); return
	# the save file knows where he is, and the map button is the old map
	SaveGame.store(); var kept: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SaveGame.path)); ok(str(kept).contains("areia"), "the place is not in the file"); street().to_map(); await frames(4); ok(main.map != null and main.map.stop == "" and main.map.at == "areia", "the map button does not open the map to walk on: %s" % (main.map.stop if main.map else "")); main.map.closed.emit(); await frames(); ok(main.screens.current == "menu", "not back in the menu"); _end()
func _end() -> void: ok(Wx.missing.is_empty(), "no text for %s" % [Wx.missing.keys()]); print("world_ride: %d checks, %d failed" % [good + bad, bad]); _wipe(); quit(int(bad > 0))
