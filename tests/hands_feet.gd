extends SceneTree
## CR-047: hands stay on the ball, a steal goes for the ball, and no limb moves faster than a limb can. Real AI matches, all six players.
##   H1 share of the frames with the ball held in which no palm is on it (more than 45 mm away), overhead passes on their own
##   H2 how near the reaching hand comes to the ball in a steal, when the ball was within an arm of his shoulder (40 % of his height) while he reached
##   H3 elbows and wrists that jump more than 30 cm in one frame (18 m/s against the hips), for ten minutes of play
##   H4 feet faster than 22 m/s over the floor, for a minute of play (the foot of a sprinter at 10 m/s passes at about 20)
##   H5 feet in the air higher than 34 % of his height while he runs or stands, frames for a minute
## Usage: godot --headless --path game -s ../tests/hands_feet.gd [-- seed seconds]
var bad := 0
func _initialize() -> void: _run.call_deferred()
func ok(c: bool, n: String, s: String) -> void: print("%s %s  %s" % ["PASS" if c else "FAIL", n, s]); bad += int(not c)
func _run() -> void:
	var a := OS.get_cmdline_user_args(); var sd := int(a[0]) if a.size() > 0 else 5; var secs := int(a[1]) if a.size() > 1 else 420; var left := secs * 60; var L := Roster.LIST; var act := PlayerSim.Act
	var held := 0; var loose := 0; var over := 0; var over_off := 0; var near: Array[float] = []; var arms := 0; var fast := 0; var high := 0; var top := 0.0; var where := []
	while left > 0:
		var run := MatchRunner.new(); root.add_child(run); run.set_physics_process(false); run.start([L[0], L[3], L[5]], [L[1], L[2], L[4]], [3, 3, 3, 3, 3, 3], sd); run.fixed_alpha = 1.0
		var view := MatchView.new(); root.add_child(view); view.setup(run); view.set_process(false); var own := {}; var was := {}; var cur := {}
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
	ok(fast / mn <= 22.0, "H4 feet do not flash", "%.1f frames a minute over 22 m/s %s" % [fast / mn, where])
	ok(high / mn <= 8.0, "H5 nor do they kick", "%.1f frames a minute higher than a third of him, %.2f m at most" % [high / mn, top])
	print("hands_feet: %d failed" % bad); quit(1 if bad else 0)
