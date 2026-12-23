extends SceneTree
## Credible basketball (CR-026, the Owner's fifth report): what ratings, size and a defender are worth.
##   godot --headless --path game -s ../tests/realism.gd
const Act = PlayerSim.Act
var bad := 0
func _init() -> void: _go.call_deferred()
func ok(c: bool, what: String, d := "") -> void: print("%s %s  %s" % ["PASS" if c else "FAIL", what, d]); bad += int(not c)
func who(id: String, set_ := {}) -> Dictionary: var d := Roster.by_id(id).duplicate(true); d.merge(set_, true); return d
func duel(a: Dictionary, b: Dictionary, at: Vector2, man: Vector2, s := 1) -> MatchSim:
	var m := MatchSim.new(); m.setup([a], [b], s, {"time": 9e9, "target": 0, "shot_clock": false}); m.phase = MatchSim.Phase.LIVE; m.offense = 0; m.cleared = true
	m.players[0].pos = at; m.players[1].pos = man; for p in m.players: p.vel = Vector2.ZERO; p.face = Court.yaw(-p.pos)
	m.ball.pos = Vector3(at.x, 1.2, at.y - 0.3); BallPlay.give(m, m.players[0]); m.hold_blend = 0; return m
## One jumper by a hand that is off by sd milliseconds. True when it goes in. far: distance of the defender with his hands up, 9 = nobody.
func shot(r: float, sd: float, far: float, s: int) -> bool:
	var at := Vector2(0, 6.95); var man := Vector2(0, 6.95 - far) if far < 9.0 else Vector2(-8, 10); var m := duel(who("rocco", {"three": r}), who("rocco"), at, man, s)
	var rng := RandomNumberGenerator.new(); rng.seed = s * 7 + 1; var p := m.players[0]; var its := [Intent.new(), Intent.new()]; var end := Moves.ideal(p) + clampf(rng.randfn(), -2.5, 2.5) * sd * 0.06
	if far < 9.0: m.players[1].face = Court.yaw(p.pos - man)
	for i in 160:
		its[0].shoot = p.act == Act.SHOT and p.t < floori(end) or i < 2; its[0].sub_ms = fmod(end, 1.0) * 1000.0 / 60.0; its[1].guard = true; m.step(its)
		for e: Dictionary in m.events: if e.type == "BASKET": return true
		if m.ball.hit_floor and m.owner < 0: return false
		m.events.clear()
	return false
func rate(r: float, sd: float, far: float, n: int) -> float:
	var k := 0
	for i in n: k += int(shot(r, sd, far, i + 1))
	return 100.0 * k / n
func _shots() -> void:
	var want := {28: [15, 32], 46: [32, 50], 60: [48, 66], 70: [60, 80], 82: [75, 88], 96: [86, 97]}; var last := -1.0; var got := {}; var fine := true; var up := true
	for r: int in want: var x := rate(r, 20.0, 9.0, 500); got[r] = snappedf(x, 0.1); fine = fine and x >= want[r][0] - 2.0 and x <= want[r][1] + 2.0; up = up and x > last; last = x
	ok(fine and up, "R1 open three by rating", str(got) + " wanted " + str(want))
	var g := {}; var less := true
	for r: int in [60, 82, 96]: var x := rate(r, 20.0, 1.0, 400); g[r] = snappedf(x, 0.1); less = less and x <= got[r] * 0.6
	ok(less, "R3 a hand in his face takes at least four tenths of it", str(g))
## A defender who presses BLOCK when the shooter winds up 2.5 m away.
func _lunges() -> void:
	var res := []; var through := false
	for far: float in [1.6, 2.0, 2.5]:
		var m := duel(who("mika"), who("rocco"), Vector2(0, 6.8), Vector2(0, 6.8 - far)); var its := [Intent.new(), Intent.new()]; var o := m.players[1]; var from := o.pos; o.face = 0.0; var near := 9.0
		for i in 80: its[0].shoot = i < 26; its[1].shoot = i in [8, 9]; m.step(its); near = minf(near, m.players[0].pos.distance_to(o.pos)); through = through or o.pos.y > m.players[0].pos.y
		res.append([far, snappedf(o.pos.distance_to(from), 0.01), snappedf(near, 0.01)])
	var still := duel(who("mika"), who("rocco"), Vector2(0, 6.8), Vector2(0, 4.6)); var it2 := [Intent.new(), Intent.new()]; var p0 := still.players[1].pos
	for i in 80: it2[0].shoot = i < 26; it2[1].shoot = i in [8, 9]; it2[1].move = Vector2(0, -1); still.step(it2)
	ok(res[2][1] >= 0.6 and res[1][1] >= 0.6 and not through, "R2 a block goes at the shooter", "[from, went, nearest] " + str(res)); ok(still.players[1].pos.y <= p0.y, "R2 the stick the other way holds him back")
func _dance(id: String, on: String, n: int) -> Array:
	var falls := 0; var trips := 0; var tries := 0
	for s in n:
		var m := duel(who(id), who(on), Vector2(0, 7.0), Vector2(0, 5.9), 50 + s); var its := [Intent.new(), Intent.new()]; var p := m.players[0]; var o := m.players[1]; BallPlay.start_dribble(m, p)
		for i in 150:
			its[0].clear(); its[1].clear(); its[1].guard = true; its[1].move = ((p.pos * (1.0 - 1.1 / p.pos.length())) - o.pos).limit_length(1.0)
			if i % 3 == 0 and p.act == 0 or Moves.move_done(p, 1.0): its[0].skill = Intent.Skill.COMBO
			p.stamina = 100.0; m.step(its)
			var hit := false
			for e: Dictionary in m.events: if e.type == "ANKLES": hit = true; if e.get("down", false): falls += 1
			m.events.clear(); if hit: trips += 1; break
		tries += 1
	return [100.0 * falls / tries, 100.0 * trips / tries]
func _bodies() -> void:
	var big := _dance("lok", "bao", 500); var even := _dance("lok", "mika", 500)
	ok(big[0] >= 3.5 and big[0] <= 11.5 and even[0] <= 2.5 and big[1] > even[1], "R4 a chain of moves against a centre puts him on the floor now and then, a guard hardly ever", "falls %.1f %% / %.1f %%, shaken %.0f %% / %.0f %%" % [big[0], even[0], big[1], even[1]])
	var gone := {}
	for x: Array in [["bao", "lok"], ["lok", "bao"]]:
		var m := duel(who(x[0]), who(x[1]), Vector2(0, 5.5), Vector2(0, 4.6)); var its := [Intent.new(), Intent.new()]; var o := m.players[1]; var from := o.pos
		for i in 60: its[0].move = Vector2(0, -1); its[1].guard = true; m.step(its); m.events.clear()
		gone[x[0] + " into " + x[1]] = snappedf((from - o.pos).y, 0.01)
	ok(gone["bao into lok"] >= 3.0 * maxf(gone["lok into bao"], 0.1), "R5 a centre walks a guard back, not the other way round", "m in a second " + str(gone))
func _picks() -> void:
	var res := {}
	for go in [1, 2]:
		var good := 0; var n := 12
		for s in n:
			var run := MatchRunner.new(); root.add_child(run); run.set_physics_process(false); var o := RuleSet.opts(RuleSet.make("street")); o["human"] = 0
			var big: String = ["chiu", "bao", "imani"][s % 3]; run.start(["lok", "mika", big].map(Roster.by_id), ["rocco", "imani" if big != "imani" else "bao", "chiu" if big != "chiu" else "bao"].map(Roster.by_id), [2, 2, 2, 2, 2, 2], 300 + s, o); var m := run.sim; var st := {"it": Intent.new()}; run.human_input = func(it: Intent) -> void: it.copy_from(st.it)
			var t := 0
			while t < 3600 and not (m.owner == 0 and m.cleared and m.phase == MatchSim.Phase.LIVE and m.shot_clock > 9.0): t += 1; st.it.clear(); st.it.move = (Vector2(0, 7.6) - m.players[0].pos).limit_length(1.0) if m.owner == 0 else Vector2.ZERO; run.tick()
			st.it.clear(); st.it.call_screen = true; run.tick(); st.it.clear(); if not run.picking(): n -= 1; run.free(); continue
			var by: int = run.ai.play[0].by; var told := -1; var hit := false
			for i in 420:
				st.it.clear(); if run.picking() and run.ai.play[0].stage == 1 and told < 0: st.it.screen_go = go; told = i
				run.tick(); if m.owner != 0: break
				var d := m.players[by].pos.length()
				if told >= 0 and i - told < 150 and (d < 2.0 if go == 1 else Court.is_three(m.players[by].pos)): hit = true; break
			if told < 0 or not hit and m.owner != 0: n -= 1
			good += int(hit); run.free()
		res[["", "roll", "pop"][go]] = [good, n]
	ok(res.roll[1] >= 5 and res.roll[0] >= res.roll[1] * 0.8 and res.pop[1] >= 5 and res.pop[0] >= res.pop[1] * 0.8, "R6 the screener rolls or pops as told", str(res))
func _steps() -> void:
	var back := []; var three := 0
	for s in 8:
		var m := duel(who("mika"), who("rocco"), Vector2(0, 6.15), Vector2(0, 5.2), s + 1); var its := [Intent.new(), Intent.new()]; var p := m.players[0]; BallPlay.start_dribble(m, p); its[0].move = Vector2(0, 1)
		for i in 8: its[0].move = Vector2(0, 0.1); m.step(its)
		var from := p.pos
		for i in 140:
			its[0].move = Vector2(0, 1); its[0].shoot = not (p.act == Act.SHOT and not p.info.get("wait", false) and p.t >= Moves.ideal(p)); its[1].guard = true; m.step(its)
			var done := false
			for e: Dictionary in m.events: if e.type == "SHOT": back.append(snappedf(p.info.feet.y - from.y, 0.01)); three += int(e.pts == 3); done = true
			m.events.clear(); if done: break
	ok(back.size() == 8 and back.min() >= 1.2 and three == 8, "R8 stick back and SHOOT: a step back, then the jumper", "%s m, %d threes" % [str(back), three])
## R7: every finish differs in the path of the ball, nobody does the same twice running, and each can score.
func _finishes() -> void:
	for kind: String in ["layup", "dunk"]:
		var all: Array = Finish.LAYUPS if kind == "layup" else Finish.DUNKS; var way := {}; var far := []; var id := "lok" if kind == "layup" else "imani"
		for st: String in all:
			Finish.force = st; var m := duel(who(id), who("mika"), Vector2(1.6, 4.6), Vector2(-7, 9), 3); var p := m.players[0]; var its := [Intent.new(), Intent.new()]; its[0].sprint = kind == "dunk"; BallPlay.start_dribble(m, p); var path := []
			for i in 130:
				its[0].move = -p.pos.normalized(); its[0].shoot = p.pos.length() < 3.0 and i % 2 == 0 and not p.act in [Act.LAYUP, Act.DUNK]; m.step(its)
				if p.act in [Act.LAYUP, Act.DUNK] and p.t >= p.info.takeoff and m.owner == 0: var o := Court.flat(m.ball.pos) - p.pos; path.append(Vector3(o.dot(p.right()), m.ball.pos.y - p.y, o.dot(p.fwd())))
			if path.size() > 6: way[st] = path
		Finish.force = ""
		for a: String in way: for b: String in way: if a < b:
			var top := 0.0
			for i in mini(way[a].size(), way[b].size()): top = maxf(top, (way[a][i] as Vector3).distance_to(way[b][i]))
			far.append(snappedf(top, 0.01))
		ok(way.size() == all.size() and way.size() >= 5 and far.min() > 0.08, "R7 %d kinds of %s, each with its own ball path" % [way.size(), kind], "closest pair %.2f m apart" % far.min())
	var twice := 0; var n := 0; var seen := {}
	for id2: String in ["lok", "imani", "bao", "mika"]:
		var m := duel(who(id2), who("mika"), Vector2(1.2, 2.4), Vector2(-7, 9), 9); var p := m.players[0]; var last := ""
		for i in 120:
			p.vel = Vector2(-1, -4); var st := Finish.layup(m, p) if i % 40 < 20 else Finish.dunk(m, p); twice += int(st == last); last = st; n += 1; seen["%s %s" % [id2, st]] = true
	ok(twice == 0 and seen.size() >= 24, "R7 never the same finish twice running", "%d repeats in %d, %d pairs of man and finish" % [twice, n, seen.size()])
## R9: the after-image move is really faster, harder to contest, and leaves whole figures behind on the run, on a dribble move and on the shot.
func _phantom() -> void:
	var v := []
	for on in [false, true]:
		var m := duel(who("lok"), who("rocco"), Vector2(-6, 9), Vector2(7, 0)); var p := m.players[0]; p.ult = 400 if on else 0; BallPlay.start_dribble(m, p); var its := [Intent.new(), Intent.new()]; its[0].move = Vector2(1, 0); its[0].sprint = true; var half := -1
		for i in 70: m.step(its); if half < 0 and p.vel.length() > 5.0: half = i
		v.append([p.vel.length(), half])
	ok(v[1][0] > v[0][0] * 1.14 and v[1][1] < v[0][1], "R9 the after-image runs faster and gets there sooner", "%.2f -> %.2f m/s, 5 m/s after %d -> %d ticks" % [v[0][0], v[1][0], v[0][1], v[1][1]])
	var run := MatchRunner.new(); root.add_child(run); run.set_physics_process(false); run.start([Roster.by_id("lok")], [Roster.by_id("rocco")], [3, 3], 5, {"time": 9e9, "target": 0}); run.fixed_alpha = 1.0
	var view := MatchView.new(); root.add_child(view); view.setup(run); view.set_process(false); await process_frame; view.fx.on = true; var p0 := run.sim.players[0]; var g := view.ghosts; var left := {}
	for how: String in ["run", "dribble", "shot", "off"]:
		var n0 := g.n; var most := 0; p0.ult = 400 if how != "off" else 0
		for i in 40:
			p0.info = {"wait": false}; p0.act = {"run": Act.NONE, "dribble": Act.CROSS, "shot": Act.SHOT, "off": Act.NONE}[how]
			if how in ["run", "off"]: view.chars[0].position.x += 0.11
			g.follow(run.sim, view.chars, 1.0 / 60.0); g.step(1.0 / 60.0); most = maxi(most, g.pool.filter(func(q: Dictionary) -> bool: return q.n.visible).size())
		left[how] = [g.n - n0, most]
	var whole: bool = (g.pool[0].mi as MeshInstance3D).mesh == view.chars[0].mesh.mesh and (g.pool[0].sk as Skeleton3D).get_bone_count() == view.chars[0].skel.get_bone_count()
	ok(left.run[0] >= 4 and left.dribble[0] >= 2 and left.shot[0] >= 2 and left.off[0] == 0 and left.run[1] >= 3 and whole, "R9 whole figures stay behind on the run, on a move and on the shot", str(left)); view.free(); run.free()
## R10: the trunk and the feet of the moves reach at least a quarter further than in rc.11 (turn, lean, swing of the hips).
func _style() -> void:
	var sum := 0.0; for j in [0, 2, 4]: sum += Footwork.BIG[j]
	ok(sum / 3.0 >= 1.25 and Footwork.WIDE >= 1.2, "R10 moves are played a quarter bigger", "trunk x%.2f, steps to the side x%.2f" % [sum / 3.0, Footwork.WIDE])
## R11: nobody gives the ball away by walking, dancing or stepping back over a line; a sprint still can.
func _lines() -> void:
	var out := []; var fast := 0
	for way: Vector2 in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
		for how: String in ["walk", "move", "back", "sprint"]:
			var at := Vector2(4.6 * way.x, (Court.Z_TOP - 2.6 if way.y > 0.0 else Court.Z_BASE + 2.6) if way.y != 0.0 else 5.0); if way.y < 0.0: at.x = 5.0
			var m := duel(who("lok"), who("rocco"), at, Vector2(-at.x, 3.0), 4); var p := m.players[0]; BallPlay.start_dribble(m, p); var its := [Intent.new(), Intent.new()]; var lost := false
			for i in 150:
				its[0].move = way; its[0].sprint = how == "sprint"; its[0].skill = Intent.Skill.HOP if how == "move" and i % 24 == 5 else (Intent.Skill.STEPBACK if how == "back" and i % 40 == 5 else Intent.Skill.NONE); m.step(its)
				for e: Dictionary in m.events: lost = lost or e.type == "OUT"
				m.events.clear(); if lost: break
			if how == "sprint": fast += int(lost)
			elif lost: out.append([how, way])
	ok(out.is_empty() and fast == 4, "R11 only a sprint carries the ball over a line", "out %s, sprints out %d of 4" % [out, fast])
func _go() -> void:
	var only := OS.get_cmdline_user_args()          # two halves for all.sh: "body" and "shots"
	if only.has("shots"): _shots(); print("realism: %d failed" % bad); quit(1 if bad else 0); return
	_finishes(); await _phantom(); _style(); _lines()
	_lunges(); _bodies(); _picks(); _steps()
	if not only.has("body"): _shots()
	print("realism: %d failed" % bad); quit(1 if bad else 0)
