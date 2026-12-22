extends SceneTree
## godot --path game -s ../tests/shot_ui.gd -- outdir WxH script   Script: comma list of go:<screen> | btn:<label> | wait:<frames> | ticks:<n> | snap:<name> | touch
var main: Main
var q: Array = []
var out := ""
var hold := 0
var until := 0
func _initialize() -> void:
	var a := OS.get_cmdline_user_args(); out = a[0]; var wh := a[1].split("x"); root.size = Vector2i(int(wh[0]), int(wh[1])); q = Array(a[2].split(","))
	SaveGame.path = "user://test_ui.json"
	main = Main.new(); root.add_child.call_deferred(main); hold = 20
func _find(n: Node, l: String) -> SlantButton:
	if n is SlantButton and n.label.begins_with(l) and not n.is_queued_for_deletion(): return n
	for c in n.get_children():
		var r := _find(c, l)
		if r: return r
	return null
func _process(_d: float) -> bool:
	if hold > 0 or Time.get_ticks_msec() < until: hold -= 1; return false
	if q.is_empty(): quit(); return false
	var s: PackedStringArray = q.pop_front().split(":"); hold = 3
	match s[0]:
		"go": main.screens.go(s[1]); hold = 12
		"btn":
			var b := _find(main.screens, s[1])
			if b: b.pressed.emit()
			else: print("NO BUTTON ", s[1])
			hold = 12
		"wait": hold = int(s[1])
		"sec": until = Time.get_ticks_msec() + int(float(s[1]) * 1000.0)
		"touch": main.input.device = "touch"
		"ticks": for i in int(s[1]): main.run.tick(); if i % 2: main.view._process(1.0 / 30.0)
		"over": main.run.sim.score = [11, 8]; main.run.sim.finish("TARGET")
		"snap": root.get_texture().get_image().save_png("%s/%s.png" % [out, s[1]])
	return false
