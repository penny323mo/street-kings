extends SceneTree
## Starts, plays a little of and leaves many matches in the real app; objects, nodes and memory must not keep growing (a desktop stand-in for a long session, not a phone measurement).
## godot --headless --path game -s ../tests/leak.gd   exit 1 on failure
func _initialize() -> void: _go.call_deferred()
func _go() -> void:
	SaveGame.path = "user://leak.json"; var main := Main.new(); root.add_child(main); await process_frame; var first := []; var rows := []
	for i in 60:
		main.start_match({"kind": "quick", "home": ["lok", "imani", "bao"], "away": ["mika", "rocco", "chiu"], "level": 2, "time": 180, "target": 11, "court": Stage.COURTS.keys()[i % Stage.COURTS.size()], "seed": i}); for k in 240: main.run.tick(); if k % 8 == 0: main.view._process(1.0 / 60.0)
		await process_frame; main.to_menu(); for s: String in ["setup", "settings", "records", "mine", "menu"]: main.screens.go(s); await process_frame
		for _k in 3: await process_frame
		if i % 3 == 2: rows.append([int(Performance.get_monitor(Performance.OBJECT_COUNT)), int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)), int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)), OS.get_static_memory_usage() / 1048576.0])
	var a: Array = rows[4]; var b: Array = rows[-1]; print("after 15 matches %s, after 60 %s  (objects, nodes, orphans, MB)" % [a, b]); var good: bool = b[0] <= a[0] * 1.03 and b[1] <= a[1] * 1.03 and b[2] <= a[2] and b[3] <= a[3] * 1.05
	print("leak: %s" % ["0 failed" if good else "1 failed"]); quit(0 if good else 1)
