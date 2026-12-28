extends SceneTree
## Football inside the real application: menu, choice, match, pause, end, result, again, and from the map. godot --headless --path game -s ../tests/fb_flow.gd ; exit 1 on failure.
## F7 a fake shot with one thumb. F1 the way through. F2 basketball afterwards is untouched. F3 the buttons fit the situation and lead to the right wishes. F4 a football match on the map counts for the journey.
var main: Main
var fails := 0
var done := 0
func ok(c: bool, n: String, info := "") -> void:
	done += 1
	if not c: fails += 1; print("FAIL ", n, "  ", info)
func _initialize() -> void: Versus.off = true; SaveGame.path = "user://test_fb_flow.json"; _wipe(); _go.call_deferred()
func _wipe() -> void: for x: String in ["", ".bak", ".bak2", ".tmp", ".damaged"]: if FileAccess.file_exists(SaveGame.path + x): DirAccess.remove_absolute(ProjectSettings.globalize_path(SaveGame.path + x))
func frames(n := 3) -> void: for i in n: await process_frame
func _find(n: Node, l: String) -> SlantButton:
	if n is SlantButton and n.label.begins_with(l) and not n.is_queued_for_deletion() and n.is_visible_in_tree(): return n
	for c in n.get_children(): var r := _find(c, l); if r: return r
	return null
func press(l: String, from: Node = null) -> void:
	var b := _find(from if from else main.screens, l); ok(b != null and not b.disabled, "button " + l, main.screens.current)
	if b: b.pressed.emit(); await frames()
func play_out(mine := false) -> void:
	var r := main.fb.run; var who := r.human; r.human = -1; r.sim.clock = minf(r.sim.clock, 20.0); var n := 0
	while r.sim.phase != FbSim.Phase.OVER and n < 60 * 60 * 6: r.hold = 0; r.tick(); n += 1
	if mine: r.human = who
	r.tick(); ok(r.sim.phase == FbSim.Phase.OVER, "F1 the match ends", str(n)); main.fb.over_t = 4.1; await frames(); ok(main.screens.current == "fb_results", "F1 results appear", main.screens.current)
func finger(b: String, down: bool, id := -3) -> void:
	var e := InputEventScreenTouch.new(); e.index = id; e.pressed = down; e.position = main.fb.touch.spots()[b][0]; main.fb.touch._input(e)
## The thumb on that button has moved by d units and is still there, or lets go there.
func slide(b: String, d: Vector2, up := false, id := -3) -> void:
	var at: Vector2 = main.fb.touch.spots()[b][0] + d * main.fb.touch.unit(); var e: InputEvent
	if up: var t := InputEventScreenTouch.new(); t.index = id; t.pressed = false; t.position = at; e = t
	else: var g := InputEventScreenDrag.new(); g.index = id; g.position = at; e = g
	main.fb.touch._input(e)
## F7 a fake shot with one thumb (CR-075): SHOOT held, then down. it: what the game gets for one tick.
func _fake(it: FbIntent) -> void:
	var s := main.fb.run.sim; var p := s.players[0]; var f := main.fb.input; var N := FbIntent.Skill.NONE
	s.owner = 0; p.charge = 0.0; finger("shoot", true); it.clear(); f.fill(it); slide("shoot", Vector2(0, 8)); it.clear(); f.fill(it); ok(it.skill == N, "F7 nothing to fake before the bar fills")
	p.charge = 0.4; slide("shoot", Vector2(0, 5)); it.clear(); f.fill(it); ok(it.skill == N and it.shoot, "F7 a thumb that slips a little still shoots")
	slide("shoot", Vector2(7, 8)); it.clear(); f.fill(it); ok(it.skill == N, "F7 sideways and down is a bent shot, not a fake"); slide("shoot", Vector2(1, 8)); it.clear(); f.fill(it); ok(it.skill == FbIntent.Skill.AUTO, "F7 down is a fake")
	it.clear(); f.fill(it); ok(it.skill == N, "F7 once"); slide("shoot", Vector2(1, 8), true); it.clear(); f.fill(it); ok(it.skill == N and not it.shoot, "F7 letting go adds nothing")
	finger("shoot", true); it.clear(); f.fill(it); slide("shoot", Vector2(0, 9), true); it.clear(); f.fill(it); ok(it.skill == FbIntent.Skill.AUTO and not it.shoot, "F7 down and off the glass within one picture"); it.clear(); f.fill(it); p.charge = 0.0
	# in the rules: the body shows a shot, the ball stays
	var m := FbSim.new(); m.setup([FbRoster.by_id("lok")], [FbRoster.by_id("mika")], 5, {"free": true, "first": 0}); var its: Array[FbIntent] = []; var seen := []
	for q in m.players: its.append(FbIntent.new())
	while not m.live(): m.step(its)
	m.circle = -1; m.direct = -1; var a := m.players[0]; a.pos = Vector2(2, 0); a.vel = Vector2.ZERO; a.face = FbPitch.yaw(Vector2.RIGHT); a.look = a.face; m.players[1].pos = Vector2(9, 5)
	m.ball.place(a.pos + a.fwd() * 0.45 + a.right() * 0.13); m.ball.vel = Vector3.ZERO; m.owner = 0; m.last_touch = 0; a.touched = m.tick - 20; m.fresh()
	for i in 90:
		its[0].clear(); its[0].move = Vector2.RIGHT * 0.6; its[0].shoot = i < 16; its[0].skill = FbIntent.Skill.AUTO if i == 12 else N; m.events.clear(); m.step(its)
		for e: Dictionary in m.events: if e.type in ["SHOT", "SKILL"]: seen.append([e.type, e.get("skill", -1)])
	ok(seen == [["SKILL", FbIntent.Skill.FAKE_SHOT]], "F7 he shows a shot and keeps the ball", str(seen))
func _look() -> void:
	main.screens.go("fb_chars"); await frames(); await press(Tx.s("wear.title")); var there: String = main.screens.current; main.screens.back(); await frames(); ok(there == "wear" and main.screens.current == "fb_chars", "F5 the accessories open from football and lead back there (CR-059)", "%s, %s" % [there, main.screens.current])
	main.screens.go("chars"); await frames(); await press(Tx.s("wear.title")); main.screens.back(); await frames(); ok(main.screens.current == "chars", "F5 and from basketball back to basketball", main.screens.current)
func _go() -> void:
	ok(SportFlags.football(), "football is on in a debug run"); main = Main.new(); root.add_child(main); await frames(); SaveGame.data.flags.tutorial = true; await _look(); main.screens.go("menu"); await frames(); await press(FbText.s("menu")); ok(main.screens.current == "fb_hub", "F1 the football page"); await press(FbText.s("hub.quick")); ok(main.screens.current == "fb_setup", "F1 the choice"); await press(FbText.s("setup.start"))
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
	_fake(it); T.let_go(); s.owner = -1; main.fb.run.set_physics_process(true); await play_out(); await press(FbText.s("again")); ok(main.fb != null and main.fb.run.sim.score == [0, 0], "F1 again from the start"); main.pause(); await frames(1); var left: int = main.fb.get_instance_id(); main.leave(); await frames(); ok(not is_instance_id_valid(left) and (main.fb == null or main.fb.demo) and main.demo and main.screens.current == "menu", "F1 out of the pause menu: the match is gone, behind the page there is at most the one that plays itself (CR-091)")
	main.screens.quick(); await frames(); ok(main.fb == null and main.run != null and main.hud.visible, "F2 a basketball match afterwards"); ok(Engine.time_scale == 1.0, "F2 at the ordinary speed"); main.to_menu(); await frames()
	var c := Journey.cfg(Journey.of(SaveGame.data.world, "lok"), "areia", "football"); ok(c.pitch == "areia" and Places.built("areia", "football"), "F4 the ground is built"); main.start_match(c); await frames(); ok(main.fb != null, "F4 the map starts a football match"); await play_out(); ok(Journey.rep(SaveGame.data.world.by.lok, "areia") > 0, "F4 it brings reputation", str(SaveGame.data.world)); await press(Tx.s("res.map")); ok(main.map != null and main.map.who == "lok", "F4 back to the map")
	await _league(); print("fb_flow: %d checks, %d failed" % [done, fails]); _wipe(); quit(int(fails > 0))
## F6 a whole season through the screens: start, play, table, next, given up; a match one leaves does not count; the pages of growth, feats and records.
func _league() -> void:
	SaveGame.store(); SaveGame.load_all(); main.to_menu(); await frames(); await press(FbText.s("menu")); var before: Dictionary = SaveGame.data.duplicate(true); var g0: int = FbCareer.d().totals.games; await press(FbText.s("hub.league")); ok(main.screens.current == "fb_league" and FbCareer.d().season.is_empty(), "F6 the league")
	var shut := _find(main.screens, FbCareer.district(1)); ok(shut != null and shut.disabled, "F6 the second district is closed"); await press(FbText.s("lg.start")); ok(not FbCareer.d().season.is_empty() and FbCareer.d().season.me == SaveGame.data.last.me, "F6 a season begins"); await press(FbText.s("setup.start")); ok(main.fb != null and main.cfg.kind == "league", "F6 the first match"); var c: Dictionary = main.cfg
	main.leave(); await frames(); ok(int(FbCareer.d().season.round) == 0 and FbCareer.d().totals.games == g0, "F6 a match one leaves counts for nothing"); main.screens.go("fb_league"); await frames(); await press(FbText.s("setup.start")); ok(main.cfg.away == c.away and main.cfg.home == c.home, "F6 and is there again, the same")
	var n := 0
	while not FbCareer.d().season.is_empty() and n < 4:
		await play_out(true); n += 1; ok(FbCareer.d().totals.games == g0 + n, "F6 it counts once", str(FbCareer.d().totals.games)); var kept: Dictionary = SaveGame.data.fb.duplicate(true); SaveGame.load_all(); ok(JSON.stringify(kept, "", true) == JSON.stringify(SaveGame.data.fb, "", true), "F6 and is in the file"); await press(FbText.s("lg.back")); ok(main.screens.current == "fb_league", "F6 back to the table")
		if not FbCareer.d().season.is_empty(): await press(FbText.s("setup.start"))
	ok(n >= 3 and FbCareer.d().past.size() == 1, "F6 a season comes to its end", str(n)); await press(FbText.s("lg.start")); await press(FbText.s("lg.quit")); ok(not FbCareer.d().season.is_empty(), "F6 one press does not give up"); await press(FbText.s("lg.sure")); ok(FbCareer.d().season.is_empty() and FbCareer.d().past.size() == 1, "F6 two do")
	main.screens.back(); await frames(); ok(main.screens.current == "fb_hub", "F6 back to the football page"); await press(FbText.s("hub.s_chars")); var id: String = main.screens.who; var pts: int = FbCareer.sheet(id).points; var pace: int = FbCareer.rated(id).fb.pace; await press(FbText.s("grow.pace")); ok(FbCareer.sheet(id).points == pts - 1 and FbCareer.rated(id).fb.pace == pace + 1, "F6 one point, one better", "%s %d" % [id, pts])
	for k: String in ["hub.feats", "hub.records"]: main.screens.go("fb_hub"); await frames(); await press(FbText.s(k.replace("hub.", "hub.s_"))); ok(main.screens.current == {"hub.feats": "fb_feats", "hub.records": "fb_records"}[k], "F6 " + k)
	var ch: Dictionary = SaveGame.data.cheers; ok(through(ch.use) == through(before.cheers.use) and ch.got.keys().all(func(c: String) -> bool: return c in FbCheer.ALL) and before.cheers.got.keys().all(func(c: String) -> bool: return ch.got.has(c)), "F6 of what both sports share it only adds cheers one has learnt (CR-131)", through(ch))
	# what people remember of him belongs to both sports, because they are the same people (CR-198, CR-200): each finished match once for each of the three others, the one he left not at all, and nobody else's news
	var me_: String = FbCareer.d().past[-1].get("me", before.last.me); var sum := func(b: Dictionary) -> int: return b.keys().reduce(func(a: int, w: String) -> int: return a + Met.count(b, w), 0)
	ok(sum.call(SaveGame.data.met) == sum.call(before.met) + 3 * n, "F6 they remember every match of the season once (CR-198)", "%d, %d, %d matches" % [sum.call(before.met), sum.call(SaveGame.data.met), n])
	ok(SaveGame.data.gossip.keys().all(func(w: String) -> bool: return w == me_ or before.gossip.has(w) and through(before.gossip[w]) == through(SaveGame.data.gossip[w])) and SaveGame.data.gossip.has(me_), "F6 the neighbours speak of him only (CR-200)", through(SaveGame.data.gossip))
	for k: String in before: if not k in ["fb", "last", "settings", "cheers", "met", "gossip"]: ok(through(before[k]) == through(SaveGame.data[k]), "F6 a football season leaves basketball alone", k + through(before[k]).left(700) + "  NOW  " + through(SaveGame.data[k]).left(700))
func through(v: Variant) -> String: return JSON.stringify(JSON.parse_string(JSON.stringify(v)), "", true)          # as a file would hold it: every number a float
