extends SceneTree
## CR-047: hands stay on the ball, a steal goes for the ball, and no limb moves faster than a limb can. Real AI matches, all six players.
##   H1 share of the frames with the ball held in which no palm is on it (more than 45 mm away), overhead passes on their own
##   H2 how near the reaching hand comes to the ball in a steal, when the ball was within an arm of his shoulder (40 % of his height) while he reached
##   H3 elbows and wrists that jump more than 30 cm in one frame (18 m/s against the hips), for ten minutes of play
##   H4 feet faster than 22 m/s over the floor, for a minute of play (the foot of a sprinter at 10 m/s passes at about 20)
##   H5 feet in the air higher than 34 % of his height while he runs or stands, frames for a minute
## CR-048:
##   H6 a runner whose knee is lower than 16 % of his height, as if he slid along on it, and H7 one with both feet far behind his hips (17 %), share of the running frames
##   H8 a pump fake at its top: the ball from the head, and how far the elbow of the shooting arm is open (a straight arm is 180 degrees)
## Usage: godot --headless --path game -s ../tests/hands_feet.gd [-- seed seconds]
var bad := 0
func _initialize() -> void: _run.call_deferred()
func ok(c: bool, n: String, s: String) -> void: print("%s %s  %s" % ["PASS" if c else "FAIL", n, s]); bad += int(not c)
func _run() -> void:
	var a := OS.get_cmdline_user_args(); var sd := int(a[0]) if a.size() > 0 else 5; var secs := int(a[1]) if a.size() > 1 else 420; var left := secs * 60; var L := Roster.LIST; var act := PlayerSim.Act
	var held := 0; var loose := 0; var over := 0; var over_off := 0; var near: Array[float] = []; var arms := 0; var fast := 0; var high := 0; var top := 0.0; var where := []; var runs := 0; var kneel := 0; var trail := 0; var face: Array[float] = []; var bent: Array[float] = []
	while left > 0:
		var run := MatchRunner.new(); root.add_child(run); run.set_physics_process(false); run.start([L[0], L[3], L[5]], [L[1], L[2], L[4]], [3, 3, 3, 3, 3, 3], sd); run.fixed_alpha = 1.0
		var view := MatchView.new(); root.add_child(view); view.setup(run); view.halves = false; view.set_process(false); var own := {}; var was := {}; var cur := {}
		while run.sim.phase != MatchSim.Phase.OVER and left > 0:
			run.tick(); view._process(1.0 / 60.0); left -= 1; var m := run.sim; var bp: Vector3 = view.ball.position
			for p in m.players:
				var an: Animator = view.anims[p.id]; var gp := an.gp; var hs := an.model.height / 1.85; var d := 9.0
				for k in 2: var wr: int = 8 if k == 0 else 12; d = minf(d, maxf((gp[wr] + an.g[wr] * Vector3(-0.085 if k else 0.085, 0, 0) * hs).distance_to(bp) - Court.R, 0.0))
				if m.owner == p.id and m.bstate != MatchSim.B.DRIBBLE:
					own[p.id] = own.get(p.id, 0) + 1
					if own[p.id] > 8:
						held += 1; loose += int(d > 0.045)
						if p.act == act.PASS and p.info.get("st", "") == "over": over += 1; over_off += int(d > 0.045)
				else: own[p.id] = 0
				if p.act == act.STEAL:
					if not cur.has(p.id): cur[p.id] = [9.0, false]
					cur[p.id][0] = minf(cur[p.id][0], d); if p.t >= 3 and p.t <= 14 and minf(gp[6].distance_to(bp), gp[10].distance_to(bp)) - Court.R < 0.40 * p.data.height: cur[p.id][1] = true
				elif cur.has(p.id):
					if cur[p.id][1]: near.append(cur[p.id][0])
					cur.erase(p.id)
				if an.gait.on and not p.air:
					var fw := Vector3(sin(an.face_now), 0, cos(an.face_now)); runs += 1; kneel += int(minf(gp[14].y, gp[17].y) < 0.16 * p.data.height); trail += int(maxf((gp[15] - gp[0]).dot(fw), (gp[18] - gp[0]).dot(fw)) < -0.17 * p.data.height)
				var now := []; for b: int in [7, 8, 11, 12]: now.append(Quaternion(Vector3.UP, -an.model.rotation.y) * (gp[b] - gp[0]))
				now.append(gp[15]); now.append(gp[18])
				if was.has(p.id):
					for i in 4: arms += int((now[i] as Vector3).distance_to(was[p.id][i]) > 0.30)
					for i in [4, 5]:
						var v: float = (now[i] as Vector3).distance_to(was[p.id][i]) * 60.0
						if p.act != act.FALL and p.act != act.STUMBLE and v > 22.0: fast += 1; if where.size() < 5: where.append("%d/%d p%d %.0f m/s" % [sd, m.tick, p.id, v])
						if p.act == act.NONE and not p.air: top = maxf(top, now[i].y); high += int(now[i].y > p.data.height * 0.34)
				was[p.id] = now
		view.free(); run.free(); sd += 1
	near.sort(); var mn := secs / 60.0
	ok(held > 1000 and 100.0 * loose / held <= 3.0, "H1 a palm is on the ball he holds", "off it in %.1f %% of %d frames" % [100.0 * loose / maxi(held, 1), held])
	ok(over >= 60 and 100.0 * over_off / over <= 4.0, "H1 also when he passes over his head", "off it in %.1f %% of %d frames" % [100.0 * over_off / maxi(over, 1), over])
	ok(near.size() >= 12 and near[near.size() / 2] <= 0.10, "H2 a steal reaches for the ball", "nearest palm %.0f cm from it, median of %d; %.0f cm in the worst tenth" % [near[near.size() / 2] * 100 if near.size() else 0.0, near.size(), near[int(near.size() * 0.9)] * 100 if near.size() else 0.0])
	ok(arms * 10.0 / mn <= 100.0, "H3 arms do not flash", "%.0f jumps of an elbow or a wrist in ten minutes" % (arms * 10.0 / mn))
	ok(fast / mn <= 4.0, "H4 feet do not flash", "%.1f frames a minute over 22 m/s %s" % [fast / mn, where])
	ok(high / mn <= 8.0, "H5 nor do they kick", "%.1f frames a minute higher than a third of him, %.2f m at most" % [high / mn, top])
	ok(runs > 9000 and 100.0 * kneel / runs <= 2.0, "H6 a runner is not on his knees", "%.1f %% of %d running frames" % [100.0 * kneel / maxi(runs, 1), runs])
	ok(100.0 * trail / maxi(runs, 1) <= 9.0, "H7 nor does he drag both feet", "%.1f %% of them" % (100.0 * trail / maxi(runs, 1)))
	_fakes(sd, face, bent); face.sort(); bent.sort(); var mid := face.size() / 2
	ok(face.size() >= 15 and face[mid] <= 0.40 and bent[mid] <= 125.0, "H8 a fake looks like a shot", "ball %.2f m from the head, elbow open %.0f degrees, medians of %d" % [face[mid] if face.size() else 0.0, bent[mid] if bent.size() else 0.0, face.size()])
	print("hands_feet: %d failed" % bad); quit(1 if bad else 0)

## Fakes are rare in a match: here whoever has dribbled for a quarter of a second makes one, standing or running.
func _fakes(sd: int, face: Array[float], bent: Array[float]) -> void:
	var L := Roster.LIST; var act := PlayerSim.Act; var run := MatchRunner.new(); root.add_child(run); run.set_physics_process(false); run.start([L[0], L[3], L[5]], [L[1], L[2], L[4]], [3, 3, 3, 3, 3, 3], sd); run.fixed_alpha = 1.0
	var view := MatchView.new(); root.add_child(view); view.setup(run); view.halves = false; view.set_process(false); var had := 0; var top := -1.0; var got := []
	for i in 7200:
		run.tick(); view._process(1.0 / 60.0); var m := run.sim
		if m.phase == MatchSim.Phase.OVER: break
		if m.owner < 0: had = 0; continue
		var p := m.players[m.owner]; had = had + 1 if m.bstate == MatchSim.B.DRIBBLE and p.act == act.NONE else 0
		if had > 16 and not p.air: had = 0; p.start(act.SHOT, {"rel": 99, "ms": 0.0}); m.bstate = MatchSim.B.HELD; m.dribble_used = true; m.hold_blend = 8
		if p.act == act.SHOT and p.info.get("rel", 0) == 99 and p.t >= 5: p.start(act.PUMP); top = -1.0          # a tap of a twelfth of a second
		if p.act == act.PUMP and p.t > 3 and view.ball.position.y > top:
			top = view.ball.position.y
			var gp: Array = view.anims[p.id].gp; got = [gp[4].distance_to(view.ball.position), rad_to_deg((gp[10] - gp[11]).angle_to(gp[12] - gp[11]))]
		if p.act == act.PUMP and p.t == p.act_len - 3 and got.size(): face.append(got[0]); bent.append(got[1]); got = []
	view.free(); run.free()
