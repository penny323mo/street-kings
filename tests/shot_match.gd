extends SceneTree
## godot --path game -s ../tests/shot_match.gd -- outdir seed ticks,ticks,... [closeup player id|-1] [n] [court] [celebrate]
var run: MatchRunner
var view: MatchView
var want: Array = []
var stage: Stage
var out := ""
var close := -1
var wait := 0
func _initialize() -> void:
	var a := OS.get_cmdline_user_args(); out = a[0]; for t in a[2].split(","): want.append(int(t))
	if a.size() > 3: close = int(a[3])
	var n := int(a[4]) if a.size() > 4 else 3
	run = MatchRunner.new(); root.add_child(run); run.set_physics_process(false)
	run.start(Roster.LIST.slice(0, n), Roster.LIST.slice(3, 3 + n), [2, 2, 2, 2, 2, 2], int(a[1]))
	stage = Stage.new().build(a[5] if a.size() > 5 else "macau"); root.add_child(stage); view = MatchView.new(); root.add_child(view); view.setup(run); view.set_process(false)
func _process(_d: float) -> bool:
	view.set_process(false)
	if wait > 0:
		wait -= 1
		if wait == 0:
			root.get_texture().get_image().save_png("%s/m%05d.png" % [out, run.sim.tick]); want.pop_front()
			if want.is_empty(): quit()
		return false
	while run.sim.tick < want[0]:
		run.tick(); view._process(1.0 / 60.0)
	if close >= 0:
		var c := view.chars[close].position + Vector3(0, 1.15, 0); var f := run.sim.players[close].face + 0.9
		view.cam.fov = 30; view.cam.look_at_from_position(c + Vector3(sin(f) * 5.0, 0.6, cos(f) * 5.0), c)
	if OS.get_cmdline_user_args().size() > 6: stage.show = 99.0; stage.event({"type": "GAME_OVER"}); stage._process(1.05)          # a second after a great moment
	wait = 3
	return false
