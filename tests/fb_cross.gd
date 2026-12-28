extends SceneTree
## CR-204: a ball across to a friend in front of the goal comes where he can meet it in the air, and he does. The computer plays both; a man on the wing is told to send it over.
##   godot --headless --path game -s ../tests/fb_cross.gd [-- show]
##   X1 it comes at the forehead of a tall man and at the hip of a small one     X2 he heads or volleys it more often than not     X3 heads and feet both     X4 some go in, by far not all     X5 any other lob still comes down to the chest and lower
##   X8 who scores in the air celebrates as well, and turns to the people, not to the net
##   X6 with a man at his side it still works     X7 the ball is never left lying: play goes on
const DT := 1.0 / 60.0
var bad := 0; var n := 0; var show := false
func ok(c: bool, t: String, s := "") -> void: n += 1; bad += int(not c); print("%s %s  %s" % ["PASS" if c else "FAIL", t, s])
func _initialize() -> void: _go.call_deferred()
func _go() -> void:
	show = "show" in OS.get_cmdline_user_args(); _heights(); _free(); print("fb_cross: %d checks, %d failed" % [n, bad]); quit(int(bad > 0))
func _match(home: Array, away: Array, sd: int) -> FbSim:
	var m := FbSim.new(); m.setup(home.map(FbRoster.by_id), away.map(FbRoster.by_id), sd); var its := []; for p in m.players: its.append(FbIntent.new())
	while not m.live(): m.step(its)
	m.circle = -1; m.direct = -1; m.began = -999; return m
func _heights() -> void:
	var worst := 0.0
	for q: String in ["lok", "imani", "bao"]:
		var m := _match(["mika" if q != "mika" else "rocco", q, "chiu"], ["rocco", "lok" if q != "lok" else "imani", "bao" if q != "bao" else "imani"], 3); var p := m.players[1]
		for from: Vector2 in [Vector2(9, 6), Vector2(7, -6), Vector2(3, 5), Vector2(-2, 6), Vector2(11, -5)]:
			var to := Vector2(9.5, 0.4); m.ball.place(from, 0.11); m.ball.spin = Vector3.ZERO; var d := (to - from).normalized(); m.ball.spin = Vector3(d.y, 0, -d.x) * -14.0; var up_ := FbKick.loft(m.ball, d, (to - from).length(), 0.0, FbKick.likes(p)); m.ball.vel = FbPitch.up(d * up_.x, up_.y)
			var y := 0.0; var was := m.ball.pos
			for k in 200: was = m.ball.pos; m.ball.step(DT); if (m.ball.flat() - from).length() >= (to - from).length(): y = lerpf(was.y, m.ball.pos.y, 0.5); break
			worst = maxf(worst, absf(y - FbKick.likes(p))); if show: print("  %s from %s: %.2f m, he likes it at %.2f" % [q, from, y, FbKick.likes(p)])
	ok(worst < 0.20, "X1 where he likes it", "at most %.2f m off" % worst); ok(FbKick.crossing(0, Vector2(9, 6), Vector2(9.5, 0.4)) and not FbKick.crossing(0, Vector2(-9, 6), Vector2(-3, 0)) and not FbKick.crossing(0, Vector2(2, 0.5), Vector2(9.5, 0.4)), "X5 only across and only in front of the goal")
func _free() -> void:
	for tight: bool in [false, true]:
		var tries := 0; var acts := {}; var goals := 0; var on := 0; var stuck := 0; var way := {}; var heroes := 0; var glad := 0; var away_ := 0
		for i in 60:
			var side := 1.0 if i % 2 else -1.0; var st: String = ["lok", "imani", "bao", "chiu"][i % 4]; var rest := ["lok", "mika", "rocco", "imani", "chiu", "bao"].filter(func(x: String) -> bool: return x != st)
			var m := _match([rest[0], st, rest[1]], [rest[2], rest[3], rest[4]], 40 + i); var ai := FbAI.new(); ai.setup(m, [3, 3, 3, 3, 3, 3], 70 + i); var its := []; for p in m.players: its.append(FbIntent.new())
			var r := RandomNumberGenerator.new(); r.seed = i; var w := m.players[0]; var q := m.players[1]
			w.pos = Vector2(r.randf_range(5.0, 10.0), side * r.randf_range(4.8, 6.2)); w.face = FbPitch.yaw(Vector2(0.4, -side)); w.look = w.face; w.vel = Vector2.ZERO
			q.pos = Vector2(r.randf_range(7.0, 9.5), -side * r.randf_range(0.0, 2.5)); q.face = FbPitch.yaw(w.pos - q.pos); q.look = q.face; q.vel = Vector2.ZERO; m.players[2].pos = Vector2(-4, 0)
			m.players[3].pos = q.pos + (Vector2(1.1, 0.3 * side) if tight else Vector2(-6, 3)); m.players[4].pos = Vector2(12.0, 0.6 * side) if tight else Vector2(1.0, 0.0); m.players[5].pos = Vector2(0, -side * 4.0)
			m.ball.place(w.pos + w.fwd() * 0.4, 0.11); m.owner = 0; m.last_touch = 0; m.fresh(); m.passing = {}; var sent := false; var s0: int = m.score[0]; var done := ""; var seen := -1
			for t in 260:
				ai.think(m, its)
				if not sent: its[0].clear(); its[0].pass_ball = t > 2 and t < 5; its[0].pass_kind = FbIntent.PassKind.LOFTED; its[0].pass_to = 1; its[0].move = (q.pos - w.pos).normalized() * 0.3
				m.step(its)
				if not sent and not m.passing.is_empty(): sent = true; tries += 1
				if sent and seen < 0 and q.info.has("hit") and q.t == q.info.hit and not q.info.get("miss", false) and q.act in [FbPlayer.Act.HEADER, FbPlayer.Act.VOLLEY, FbPlayer.Act.BICYCLE, FbPlayer.Act.TRAP, FbPlayer.Act.SHOT, FbPlayer.Act.PASS, FbPlayer.Act.BACKHEEL]: done = FbPlayer.Act.keys()[q.act]; seen = t; acts[done] = acts.get(done, 0) + 1
				if m.score[0] > s0: if seen >= 0 and t - seen < 70 and done in ["HEADER", "VOLLEY", "BICYCLE"]: goals += 1
				if m.score[0] > s0 or not m.live(): break
			if m.score[0] > s0 and m.hero == 1 and done in ["HEADER", "VOLLEY", "BICYCLE"]:
				for t in 75: ai.think(m, its); m.step(its)
				heroes += 1; glad += int(q.act == FbPlayer.Act.CELEBRATE); away_ += int(q.fwd().x < 0.35)
			if show: print("  %s %s: %s %s" % ["tight" if tight else "free", st, done, "goal" if m.score[0] > s0 else ""])
		var air: int = acts.get("HEADER", 0) + acts.get("VOLLEY", 0) + acts.get("BICYCLE", 0); var name_ := "with a man at his side" if tight else "free"
		print("  %s: %d sent over, first at it: %s, %d straight in" % [name_, tries, acts, goals])
		ok(tries >= 50, "X7 they are sent over, " + name_, str(tries)); ok(air >= tries * (0.35 if tight else 0.5), "X2 he meets it in the air, " + name_, "%d of %d" % [air, tries])
		if not tight: ok(heroes >= 5 and glad == heroes and away_ == heroes, "X8 he celebrates and turns to the people", "%d goals, %d celebrate, %d turned" % [heroes, glad, away_])
		if not tight: ok(acts.get("HEADER", 0) >= tries * 0.15 and acts.get("VOLLEY", 0) >= tries * 0.10, "X3 heads and feet", str(acts)); ok(goals >= air * 0.10 and goals <= air * 0.70, "X4 some go in, not all", "%d of %d" % [goals, air])
