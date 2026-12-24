extends SceneTree
## Football inside the real application: menu, choice, match, pause, end, result, again, and from the map. godot --headless --path game -s ../tests/fb_flow.gd ; exit 1 on failure.
## F1 the way through. F2 basketball afterwards is untouched. F3 the buttons fit the situation and lead to the right wishes. F4 a football match on the map counts for the journey.
var main: Main
var fails := 0
var done := 0
func ok(c: bool, n: String, info := "") -> void:
	done += 1
	if not c: fails += 1; print("FAIL ", n, "  ", info)
func _initialize() -> void: SaveGame.path = "user://test_fb_flow.json"; _wipe(); _go.call_deferred()
func _wipe() -> void: for x: String in ["", ".bak", ".bak2", ".tmp", ".damaged"]: if FileAccess.file_exists(SaveGame.path + x): DirAccess.remove_absolute(ProjectSettings.globalize_path(SaveGame.path + x))
func frames(n := 3) -> void: for i in n: await process_frame
func _find(n: Node, l: String) -> SlantButton:
	if n is SlantButton and n.label.begins_with(l) and not n.is_queued_for_deletion() and n.is_visible_in_tree(): return n
	for c in n.get_children(): var r := _find(c, l); if r: return r
	return null
func press(l: String, from: Node = null) -> void:
	var b := _find(from if from else main.screens, l); ok(b != null and not b.disabled, "button " + l, main.screens.current)
	if b: b.pressed.emit(); await frames()
func play_out() -> void:
	var r := main.fb.run; r.human = -1; r.sim.clock = minf(r.sim.clock, 20.0); var n := 0
	while r.sim.phase != FbSim.Phase.OVER and n < 60 * 60 * 6: r.hold = 0; r.tick(); n += 1
	r.tick(); ok(r.sim.phase == FbSim.Phase.OVER, "F1 the match ends", str(n)); main.fb.over_t = 4.1; await frames(); ok(main.screens.current == "fb_results", "F1 results appear", main.screens.current)
func finger(b: String, down: bool, id := -3) -> void:
	var e := InputEventScreenTouch.new(); e.index = id; e.pressed = down; e.position = main.fb.touch.spots()[b][0]; main.fb.touch._input(e)
func _go() -> void:
	ok(SportFlags.football(), "football is on in a debug run"); main = Main.new(); root.add_child(main); await frames(); SaveGame.data.flags.tutorial = true; main.screens.go("menu"); await frames(); await press(FbText.s("menu")); ok(main.screens.current == "fb_setup", "F1 the choice"); await press(FbText.s("setup.start"))
	ok(main.fb != null and main.run == null and not main.hud.visible and not main.touch.visible, "F1 a football match and nothing of basketball"); var s := main.fb.run.sim; ok(s.players.size() == 6 and s.players[0].data.id == SaveGame.data.last.me, "F1 six players, mine first")
	main.pause(); await frames(1); ok(main.paused and main.screens.current == "pause", "F1 it pauses"); var t := s.tick; await frames(4); ok(s.tick == t, "F1 and stands still"); main.resume(); await frames(); ok(not main.paused and main.screens.current == "none", "F1 it goes on")
	# buttons
	main.fb.run.set_physics_process(false); var T := main.fb.touch; T.visible = true; var it := FbIntent.new(); while s.phase != FbSim.Phase.LIVE: main.fb.run.tick()
	s.owner = 0; finger("shoot", true); main.fb.input.fill(it); ok(T.mode == "ball" and it.shoot and not it.tackle, "F3 SHOOT with the ball"); it.clear(); main.fb.input.fill(it); ok(it.shoot, "F3 it stays held"); finger("shoot", false); it.clear(); main.fb.input.fill(it); ok(not it.shoot, "F3 and lets go")
	var kits := []; for q in 6: kits.append((main.fb.view.chars[q].body_mat.get_shader_parameter("atlas") as Texture2D).resource_path.get_file().contains(["_home", "_away"][s.players[q].team]))
	ok(kits.size() == 6 and not kits.has(false), "F5 both teams wear their kit (CR-052)", str(kits))
	finger("pass", true); finger("pass", false); it.clear(); main.fb.input.fill(it); ok(it.pass_ball, "F3 a tap shorter than a frame still passes"); it.clear(); main.fb.input.fill(it); ok(not it.pass_ball, "F3 once")
	finger("skill", true); finger("skill", false); it.clear(); main.fb.input.fill(it); ok(it.skill == FbIntent.Skill.AUTO, "F3 SKILL")
	s.owner = 4; finger("shoot", true); it.clear(); main.fb.input.fill(it); ok(T.mode == "def" and it.tackle and not it.shoot, "F3 the same button tackles without the ball"); it.clear(); main.fb.input.fill(it); ok(not it.tackle, "F3 one press, one tackle"); finger("shoot", false); finger("pass", true); it.clear(); main.fb.input.fill(it); ok(it.slide and not it.pass_ball, "F3 PASS slides"); finger("pass", false); finger("skill", true); it.clear(); main.fb.input.fill(it); it.clear(); main.fb.input.fill(it); ok(it.shield, "F3 SKILL held is jockeying"); finger("skill", false)
	s.owner = 1; finger("pass", true); it.clear(); main.fb.input.fill(it); ok(T.mode == "mate" and it.pass_ball, "F3 off the ball it calls"); finger("pass", false); T.let_go()
	s.owner = -1; main.fb.run.set_physics_process(true); await play_out(); await press(FbText.s("again")); ok(main.fb != null and main.fb.run.sim.score == [0, 0], "F1 again from the start"); main.pause(); await frames(1); main.leave(); await frames(); ok(main.fb == null and main.demo and main.screens.current == "menu", "F1 out of the pause menu")
	main.screens.quick(); await frames(); ok(main.fb == null and main.run != null and main.hud.visible, "F2 a basketball match afterwards"); ok(Engine.time_scale == 1.0, "F2 at the ordinary speed"); main.to_menu(); await frames()
	var c := Journey.cfg(Journey.of(SaveGame.data.world, "lok"), "areia", "football"); ok(c.pitch == "areia" and Places.built("areia", "football"), "F4 the ground is built"); main.start_match(c); await frames(); ok(main.fb != null, "F4 the map starts a football match"); await play_out(); ok(Journey.rep(SaveGame.data.world.by.lok, "areia") > 0, "F4 it brings reputation", str(SaveGame.data.world)); await press(Tx.s("res.map")); ok(main.map != null and main.map.who == "lok", "F4 back to the map")
	print("fb_flow: %d checks, %d failed" % [done, fails]); _wipe(); quit(int(fails > 0))
