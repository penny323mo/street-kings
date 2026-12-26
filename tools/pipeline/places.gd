extends SceneTree
## Pictures of the nine places for the choosers (CR-096): the courts of the game themselves, seen from a little further off than in a match.
## godot --path game --resolution 1280x720 -s ../tools/pipeline/places.gd -- <folder> ; then places.py <folder>
func _initialize() -> void: _go.call_deferred()
func _go() -> void:
	SaveGame.path = "user://places.json"; SaveGame.data = SaveGame.DEFAULTS.duplicate(true); SaveGame.data.flags.tutorial = true; Versus.off = true; var m := Main.new(); root.add_child(m); for i in 6: await process_frame
	var eye := Camera3D.new(); eye.near = 0.1; eye.far = 220.0; root.add_child(eye); var t0 := Time.get_ticks_msec()
	var all := []; for c: String in Stage.COURTS: all.append([c, false])
	for c: String in FbStage.PITCHES: all.append([c, true])
	var only := OS.get_cmdline_user_args().slice(1); if not only.is_empty(): all = all.filter(func(q: Array) -> bool: return q[0] in only)          # names after the folder: these alone
	for q: Array in all:
		if q[1]: m.start_match({"sport": "football", "kind": "football", "home": ["lok", "rocco", "chiu"], "away": ["mika", "imani", "bao"], "level": 2, "mate_level": 2, "pitch": q[0], "seed": 5})
		else: m.start_match({"kind": "quick", "home": ["lok", "rocco", "chiu"], "away": ["mika", "imani", "bao"], "level": 2, "mate_level": 2, "court": q[0], "seed": 5})
		if m.fb: m.fb.run.human = -1
		else: m.run.human = -1
		for i in 110: await process_frame
		for l: Node in root.find_children("*", "CanvasLayer", true, false): (l as CanvasLayer).visible = false
		var v := [[Vector3(-8.5, 4.4, 17.5), Vector3(0.6, 1.9, 0.0), 40.0], [Vector3(5.5, 3.0, 15.5), Vector3(-0.8, 2.3, -2.0), 46.0]] if not q[1] else [[Vector3(-9.5, 5.6, 14.5), Vector3(1.0, 0.8, 0.0), 44.0], [Vector3(6.0, 3.4, 12.5), Vector3(-1.0, 1.4, -3.0), 50.0]]
		if q[0] == "kuniam": v = [[Vector3(-3.5, 4.0, 17.0), Vector3(-4.2, 2.5, 0.0), 46.0], [Vector3(0.0, 4.0, 17.0), Vector3(-3.6, 2.7, 0.0), 44.0]]          # the statue has to be in it
		for k in v.size():
			eye.look_at_from_position(v[k][0], v[k][1]); eye.fov = v[k][2]; eye.make_current(); await process_frame; eye.make_current(); await process_frame
			root.get_texture().get_image().save_png("%s/%s_%s_%d.png" % [OS.get_cmdline_user_args()[0], "f" if q[1] else "b", q[0], k])
		m.leave(); for i in 3: await process_frame
	print("done %d s" % ((Time.get_ticks_msec() - t0) / 1000)); quit()
