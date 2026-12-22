extends SceneTree
## Automatic quality (REQ-PERF-004): steps down when frames stay late, in order, does not flutter, can be switched off, never touches the simulation.
## godot --headless --path game -s ../tests/quality.gd ; exit 1 on failure. Frame times here are made up (SIMULATED); no real device is measured.
var fails := 0
var done := 0
func ok(c: bool, n: String, info := "") -> void:
	done += 1
	if not c: fails += 1; print("FAIL ", n, " ", info)
func _initialize() -> void:
	SaveGame.path = "user://test_quality.json"
	for x: String in ["", ".bak", ".tmp", ".damaged"]: if FileAccess.file_exists(SaveGame.path + x): DirAccess.remove_absolute(ProjectSettings.globalize_path(SaveGame.path + x))
	_go.call_deferred()
## Feeds secs seconds of frames; cost.call(rung) gives the frame time. Returns the rungs passed through, with the time of each change.
func feed(q: AutoQuality, secs: float, cost: Callable) -> Array:
	var t := 0.0; var log := []; var r := AutoQuality.rung; var i := 0
	while t < secs:
		var d: float = cost.call(AutoQuality.rung, i); q.tick(d); t += d; i += 1
		if AutoQuality.rung != r: r = AutoQuality.rung; log.append([t, r])
	return log
func fresh(q: AutoQuality, quality: int) -> void:
	SaveGame.data.settings.quality = quality; AutoQuality.reset(quality + 2); q.settle = AutoQuality.SETTLE; q.frames.clear(); q.span = 0.0; q.held = false; q.show_rung()
func rungs(log: Array) -> Array: return log.map(func(e: Array) -> int: return e[1])

func _go() -> void:
	var main := Main.new(); root.add_child(main); await process_frame
	var vp := root.get_viewport(); var q: AutoQuality = main.view.auto; q.budget = 1.0 / 60.0; q.set_process(false)
	for i in 3:                                            # the three named levels are the same here and in the settings
		SaveGame.data.settings.quality = i; main.apply_settings(); var a := vp.scaling_3d_scale; var b := vp.msaa_3d; vp.scaling_3d_scale = 0.77; AutoQuality.reset(i + 2); q.show_rung()
		ok(is_equal_approx(a, vp.scaling_3d_scale) and b == vp.msaa_3d, "level %d equals the settings screen" % i, "%f %f" % [a, vp.scaling_3d_scale])
	for i in 4: ok(AutoQuality.lines(i) < AutoQuality.lines(i + 1) and AutoQuality.MSAA[i] <= AutoQuality.MSAA[i + 1] and AutoQuality.ATLAS[i] <= AutoQuality.ATLAS[i + 1], "rung %d is never dearer than the next" % i)
	# steady, and uneven in ways that are not "too slow"
	fresh(q, 2); ok(feed(q, 600, func(_r: int, _i: int) -> float: return 1.0 / 60.0).is_empty(), "a steady 60 is left alone")
	fresh(q, 2); ok(feed(q, 600, func(_r: int, i: int) -> float: return 0.05 if i % 40 == 0 else 1.0 / 60.0).is_empty(), "one late frame in forty is left alone")
	fresh(q, 2); ok(feed(q, 9000, func(_r: int, i: int) -> float: return 30.0 if i % 331 == 0 else 1.0 / 60.0).is_empty(), "pauses and hidden tabs are not slow frames")
	fresh(q, 2); q.settle = 0.0; for i in 19: q.tick(1.0 / 60.0)
	q.tick(30.0); ok(AutoQuality.rung == 4 and q.frames.size() == 19, "a pause just after a decision does not count either", str(AutoQuality.rung))
	# too slow everywhere, though each step helps: down in order, one at a time, to the bottom and no further
	fresh(q, 2); var log := feed(q, 120, func(r: int, _i: int) -> float: return 0.030 + 0.004 * r); ok(rungs(log) == [3, 2, 1, 0], "steps down one at a time in order", str(log)); ok(log[0][0] > 5.0 and log[0][0] < 8.0, "first step after about five seconds", str(log))
	ok(main.view.chars[0].body_mat.next_pass == null, "bottom: no outlines"); var sun: DirectionalLight3D = get_first_node_in_group("sun"); ok(not sun.shadow_enabled, "bottom: no sun shadow")
	fresh(q, 2); ok(main.view.chars[0].body_mat.next_pass != null and sun.shadow_enabled, "both come back")
	fresh(q, 0); log = feed(q, 60, func(r: int, _i: int) -> float: return 0.030 + 0.004 * r); ok(rungs(log) == [1, 0], "the lowest player level still has two steps", str(log))
	# very slow frames (4 a second) are seen too
	fresh(q, 1); ok(feed(q, 60, func(r: int, _i: int) -> float: return 0.30 + 0.05 * r).size() > 0, "a slide show is not mistaken for pauses")
	# a device that holds 60 up to rung 2: settle there, try again ever more rarely
	fresh(q, 2); var dev := func(r: int, _i: int) -> float: return 1.0 / 60.0 if r <= 2 else 0.028
	log = feed(q, 3600, dev); var ups := log.filter(func(e: Array) -> bool: return e[1] == 3 and e[0] > 12.0); ok(ups.size() >= 1 and ups.size() <= 6, "few attempts to go back up in an hour", str(log)); ok(ups.size() > 0 and ups[0][0] > 60.0, "at least a minute before the first attempt", str(log))
	var gaps := []; for i in range(1, ups.size()): gaps.append(ups[i][0] - ups[i - 1][0])
	for i in range(1, gaps.size()): ok(gaps[i] > gaps[i - 1] * 1.3 or gaps[i] > 900.0, "each wait is longer", str(gaps))
	var bad := 0.0; for i in log.size() - 1: if log[i][1] > 2: bad += log[i + 1][0] - log[i][0]
	ok(bad < 60.0, "less than a minute of an hour above what the device can do", str(bad))
	# trouble that passes: all the way back, not above the player's choice
	fresh(q, 1); feed(q, 12, func(r: int, _i: int) -> float: return 0.030 + 0.004 * r); ok(AutoQuality.rung < 3, "lowered"); log = feed(q, 400, func(_r: int, _i: int) -> float: return 1.0 / 60.0); ok(AutoQuality.rung == 3 and rungs(log).max() == 3, "returns to the player's level and stops there", str(log))
	# lowering the picture does not help: put it back and stop trying
	fresh(q, 2); log = feed(q, 600, func(_r: int, _i: int) -> float: return 1.0 / 30.0); ok(AutoQuality.rung == 4 and AutoQuality.state().given_up and log.size() <= 5, "a capped or processor-bound device keeps its picture", str(log))
	# the page says the browser itself allows only 30 (Low Power Mode): 30 is then on time, 20 is not
	AutoQuality.page_hz = 30.0; var cq := AutoQuality.new(); cq.set_process(false); root.add_child(cq); ok(AutoQuality.capped() and is_equal_approx(cq.budget, 1.0 / 30.0), "the device's limit is the budget", str(cq.budget))
	fresh(cq, 2); ok(feed(cq, 600, func(_r: int, _i: int) -> float: return 1.0 / 30.0).is_empty(), "a page held at 30 is not a slow picture")
	fresh(cq, 2); ok(rungs(feed(cq, 60, func(r: int, _i: int) -> float: return 0.045 + 0.006 * r)).slice(0, 2) == [3, 2], "too slow for 30 still steps down"); cq.queue_free()
	for hz: float in [0.0, 60.0, 120.0]: AutoQuality.page_hz = hz; ok(not AutoQuality.capped(), "%d is no low limit" % hz)
	AutoQuality.page_hz = 0.0
	# a resized window or another setting must not undo the step; a new choice starts over
	fresh(q, 2); feed(q, 20, func(r: int, _i: int) -> float: return 0.030 + 0.004 * r); var low := AutoQuality.rung; main.apply_settings(); q.tick(1.0 / 60.0); ok(low < 4 and vp.msaa_3d == AutoQuality.MSAA[low] and is_equal_approx(vp.scaling_3d_scale, AutoQuality.scale_for(low, DisplayServer.window_get_size().y)), "the lowered picture survives apply_settings")
	SaveGame.data.settings.quality = 1; q.tick(1.0 / 60.0); ok(AutoQuality.rung == 3, "a new choice by the player starts there")
	# switched off
	fresh(q, 2); AutoQuality.enable(false); ok(feed(q, 300, func(_r: int, _i: int) -> float: return 0.060).is_empty() and AutoQuality.rung == 4, "off means off")
	AutoQuality.enable(true); feed(q, 20, func(r: int, _i: int) -> float: return 0.030 + 0.004 * r); ok(AutoQuality.rung < 4, "on again"); AutoQuality.enable(false); q.tick(0.030); ok(AutoQuality.rung == 4 and vp.msaa_3d == Viewport.MSAA_4X, "switching off gives the chosen picture back at once"); AutoQuality.enable(true)
	SaveGame.data.settings.erase("auto_quality"); ok(AutoQuality.enabled(), "on when the save has no such setting")
	# the simulation is the same at every rung and while the rungs change
	var want := _match(null, -1); for r in 5: ok(_match(q, r) == want, "same match at rung %d" % r)
	ok(_match(q, -1) == want, "same match while the picture keeps changing")
	print("quality: %d checks, %d failed" % [done, fails]); main.queue_free(); await process_frame; quit(1 if fails else 0)

## State hash after 90 seconds of an AI match, with a picture held at rung r, changing all the time (-1), or none (q null).
func _match(q: AutoQuality, r: int) -> int:
	var run := MatchRunner.new(); root.add_child(run); run.set_physics_process(false); run.start(Roster.LIST.slice(0, 3), Roster.LIST.slice(3, 6), [3, 3, 3, 3, 3, 3], 77); run.fixed_alpha = 1.0
	var view: MatchView = null
	if q: view = MatchView.new(); root.add_child(view); view.setup(run); view.set_process(false); view.auto.set_process(false)
	for i in 5400:
		if view:
			if r >= 0 and i == 0 or r < 0 and i % 200 == 0: AutoQuality.rung = r if r >= 0 else (i / 200) % 5; view.auto.show_rung()
		run.tick()
		if view: view._process(1.0 / 60.0)
	var h := run.sim.state_hash(); if view: view.queue_free()
	run.queue_free(); return h
