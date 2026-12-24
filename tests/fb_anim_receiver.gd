extends SceneTree
## The man who is marked is the one who gets the pass (FB-CAM-01). A scripted player runs about with man 0, holds the stick somewhere and passes; the picture just before the button must have shown the man the simulation then plays to.
## godot --headless --path game -s ../tests/fb_anim_receiver.gd [-- matches=3 seed=21]
var bad := 0; var rng := RandomNumberGenerator.new(); var run: Node; var view: FbView; var stick := Vector2.ZERO; var wait := 0; var press := 0; var push := 0; var shown := -1; var asked := -1; var asked_at := -1
var n := 0; var same := 0; var other: Array[String] = []; var foe := 0; var idle := 0; var most := 0; var out_ := 0; var seen := 0; var flips := 0; var had := 0; var last := -1; var last2 := -1; var gone2 := false; var lone := 0
func ok(c: bool, name_: String, what: String) -> void:
	print("%s %s  %s" % ["PASS" if c else "FAIL", name_, what]); if not c: bad += 1
func _points(k: FbMarks) -> bool: return (k.kinds >> FbMarks.K.POINT) & 1 == 1
func _initialize() -> void: _go.call_deferred()
func _fill(it: FbIntent) -> void:
	var sim: FbSim = run.sim; var mine: bool = sim.owner == 0; wait -= 1
	if wait <= 0: wait = rng.randi_range(25, 70); stick = Vector2.RIGHT.rotated(rng.randf() * TAU) if rng.randf() < 0.8 else Vector2.ZERO; push = 8 if mine else 0          # the stick first, the button an eighth of a second later: no picture can show a direction nobody has pointed in yet
	if push > 0: push -= 1; if push == 0 and mine: press = 6
	it.move = stick if mine else (sim.ball.flat() - sim.players[0].pos).limit_length(1.0)
	if press > 0:
		it.pass_ball = true; press -= 1; if press == 5 and mine and sim.players[0].kick.is_empty() and sim.players[0].act == FbPlayer.Act.NONE: asked = shown; asked_at = sim.tick
func _on(e: Dictionary) -> void:
	if e.type == "PASS" and e.id == 0 and asked_at >= 0 and run.sim.tick - asked_at < 75:
		n += 1; if int(e.to) == asked: same += 1
		else: other.append("tick %d shown %d played %d" % [asked_at, asked, int(e.to)])
		asked_at = -1
func _go() -> void:
	var matches := 3; var sd := 21; var L := Roster.LIST
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=")
		match kv[0]:
			"matches": matches = int(kv[1])
			"seed": sd = int(kv[1])
	for m in matches:
		rng.seed = sd + m; run = load("res://fb/app/fb_runner.gd").new(); root.add_child(run); run.set_physics_process(false); run.fixed_alpha = 1.0; run.human_input = _fill; run.start([L[0], L[3], L[5]], [L[1], L[2], L[4]], [3, 3, 3, 3, 3, 3], sd + m, {"human": 0, "time": 60.0})
		view = FbView.new(); root.add_child(view); view.set_process(false); view.size_ = Vector2(844, 390); view.thumb = 1.0; view.setup(run); run.happened.connect(_on); asked_at = -1; press = 0; push = 0
		while run.sim.phase != FbSim.Phase.OVER and run.sim.tick < 60 * 90:
			run.tick(); view.draw(1.0 / 60.0); run.hold = 0; shown = view.receiver(); most = maxi(most, view.marks.n)
			if shown < 0: last = -1; continue
			seen += 1; if run.sim.players[shown].team != 0 or shown == 0: foe += 1
			if run.sim.phase != FbSim.Phase.LIVE: idle += 1
			if last >= 0 and last != shown: flips += 1
			last = shown; var l := view.cam.global_transform.affine_inverse() * (view.chars[shown].position + Vector3.UP); var th := tan(deg_to_rad(FbCamera.FOV * 0.5)); var gone: bool = l.z > -0.1 or absf(l.x) > -l.z * th * 844.0 / 390.0 or absf(l.y) > -l.z * th
			if gone: out_ += 1; if last2 == shown and gone2: lone += int(not _points(view.marks))          # one picture later at the most
			last2 = shown; gone2 = gone
		view.free(); run.free()
	ok(n >= 10 and same >= n * 0.95, "R1 who is marked gets it", "%d of %d passes %s" % [same, n, str(other.slice(0, 6))])
	ok(foe == 0 and idle == 0 and seen > 0, "R2 only a team-mate, only in play", "%d ticks marked, %d wrong, %d out of play" % [seen, foe, idle])
	ok(most < FbMarks.N, "R3 room for all marks", "%d of %d" % [most, FbMarks.N])
	ok(lone == 0 and out_ > 0, "R4 out of the picture: an arrow points to him", "%d of %d ticks without" % [lone, out_])
	print("     he was outside the picture in %.1f %% of these ticks; the mark went over to the other one %.1f times in 10 s" % [100.0 * out_ / maxi(seen, 1), flips * 600.0 / maxi(seen, 1)]); print("fb_anim_receiver: %d failed" % bad); quit(1 if bad else 0)
