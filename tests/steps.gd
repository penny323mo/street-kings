extends SceneTree
## Steps (CR-037): who stands or walks slowly has his feet under him, who runs takes the steps of a runner.
##   godot --headless --path game -s ../tests/steps.gd [-- seed]
## B4 (CR-040) sideways, slanting and backwards: the number of steps, the time off the floor, the slip of a foot that stands, and the feet neither come together nor cross.
## B5, B6 (CR-042) nobody carries his trunk level, and nobody leans over with both feet together: he puts one of them out.
## B1 balance: the mass, or the point its speed carries it to (v / sqrt(g / h)), is over the feet. B2 the number of steps, the time off the floor and the slip of a foot that stands, at steady speeds.
const RUNS := 4
const TICKS := 5400
const FREE := [PlayerSim.Act.NONE, PlayerSim.Act.PASS, PlayerSim.Act.PUMP, PlayerSim.Act.CATCH, PlayerSim.Act.LAND]          # the other actions have footwork of their own
var bad := 0
func ok(c: bool, what: String, d := "") -> void: print("%s %s  %s" % ["PASS" if c else "FAIL", what, d]); bad += int(not c)
func _init() -> void: _go.call_deferred()
func _go() -> void:
	seed(37); var a := OS.get_cmdline_user_args(); var from := int(a[0]) if a.size() else 1
	_stand(from); _run(); _side(); print("steps: %d failed" % bad); quit(int(bad > 0))

func _stand(from: int) -> void:
	var L := Roster.LIST; var spells := []; var hangs := 0; var slow := 0; var off := 0; var both := 0; var all := 0; var level := 0; var fell := 0; var close := {}
	for s in RUNS:
		var run := MatchRunner.new(); root.add_child(run); run.set_physics_process(false); run.fixed_alpha = 1.0; run.start([L[0], L[3], L[5]], [L[1], L[2], L[4]], [3, 3, 3, 3, 3, 3], from + s)
		var view := MatchView.new(); root.add_child(view); view.setup(run); view.halves = false; view.set_process(false); var streak := [0, 0, 0, 0, 0, 0]; var hang := []; hang.resize(12); hang.fill(0)
		for i in TICKS:
			if run.sim.phase == MatchSim.Phase.OVER: break
			run.hold = 0; run.tick(); view._process(1.0 / 60.0)
			for p in run.sim.players:
				var an: Animator = view.anims[p.id]; var gp := an.gp
				if not gp.is_empty() and not p.air and p.act != PlayerSim.Act.FALL:
					all += 1; level += int(((gp[5] + gp[9]) * 0.5 - gp[0]).angle_to(Vector3.UP) > deg_to_rad(60.0)); var gap := Vector2(gp[15].x - gp[18].x, gp[15].z - gp[18].z).length() / an.model.height
					close[p.id] = close.get(p.id, 0) + 1 if an.tip.length() > 0.28 and maxf(gp[15].y, gp[18].y) - p.y - an.model.ankle < 0.05 and gap < 0.13 else 0; fell += int(close[p.id] == 5)
				if gp.is_empty() or p.air or not p.act in FREE or p.vel.length() >= 1.0 or run.sim.phase != MatchSim.Phase.LIVE: streak[p.id] = 0; hang[p.id * 2] = 0; hang[p.id * 2 + 1] = 0; continue
				var com := (gp[0] * 0.18 + gp[1] * 0.14 + gp[2] * 0.20 + gp[3] * 0.03 + gp[4] * 0.08 + (gp[6] + gp[10]) * 0.03 + (gp[8] + gp[12]) * 0.02 + (gp[13] + gp[16]) * 0.06 + (gp[14] + gp[17]) * 0.055 + (gp[15] + gp[18]) * 0.02)
				var pts: Array[Vector2] = []; var down := 0
				for k in 2:
					# what touches the floor is the sole: in a low guard the heel is up and he stands on the ball of the foot, then only that carries him
					var f: int = 15 if k == 0 else 18; var heel: Vector3 = gp[f] + an.g[f] * Vector3(0, -an.model.ankle, -0.06); var ball: Vector3 = gp[f] + an.g[f] * Vector3(0, -an.model.ankle, 0.13); var tip: Vector3 = ball + Vector3(an.g[f] * Vector3.BACK * Vector3(1, 0, 1)).normalized() * 0.04
					if heel.y - p.y < 0.03: pts.append(Vector2(heel.x, heel.z))
					if ball.y - p.y < 0.03: pts.append(Vector2(ball.x, ball.z)); pts.append(Vector2(tip.x, tip.z))
					var y := minf(heel.y, ball.y) - p.y; down += int(y < 0.02); var id: int = p.id * 2 + k; hang[id] = hang[id] + 1 if y > 0.025 else 0; hangs += int(hang[id] == 20)
				slow += 1; both += int(down == 2); var h := com.y - p.y; var z := Vector2(com.x, com.z) - an.acc.limit_length(6.0) * h / Court.G * 0.31; var miss := minf(_miss(z, pts), _miss(z + p.vel * sqrt(h / Court.G), pts))
				if miss > 0.15: off += 1; streak[p.id] += 1
				else: streak[p.id] = 0
				if streak[p.id] == 15: spells.append("seed %d tick %d p%d" % [from + s, run.sim.tick, p.id])
		view.free(); run.free()
	ok(slow > 3000 and spells.size() <= 2, "B1 his mass is over his feet", "%d times off balance for a quarter of a second %s, %.1f %% of %d ticks" % [spells.size(), spells.slice(0, 4), 100.0 * off / slow, slow])
	ok(100.0 * level / all <= 0.2, "B5 nobody carries his trunk level", "%.2f %% of %d ticks further than 60 degrees from upright" % [100.0 * level / all, all])
	ok(fell * 3600.0 / all <= 1.7, "B6 he does not lean over with both feet together", "%.2f times a minute and man, for longer than 0.08 s" % (fell * 3600.0 / all))
	ok(hangs <= 10, "B1 no foot hangs in the air", "%d times longer than a third of a second; both feet down %.0f %%" % [hangs, 100.0 * both / slow])

static func _miss(z: Vector2, pts: Array[Vector2]) -> float:
	if pts.is_empty(): return 0.0
	if pts.size() >= 3 and Geometry2D.is_point_in_polygon(z, Geometry2D.convex_hull(PackedVector2Array(pts))): return 0.0
	var best := 9.0; for m in pts.size(): for n in range(m, pts.size()): best = minf(best, z.distance_to(Geometry2D.get_closest_point_to_segment(z, pts[m], pts[n])))
	return best

func _run() -> void:
	var few := 9.0; var many := 0.0; var fly := 0.0; var fly3 := 0.0; var slip := 0.0; var sunk := 0.0; var where := ""
	var slid := 0.0
	for who: String in ["mika", "lok", "bao", "mika guard", "lok guard", "bao guard"]:
		var low: bool = who.ends_with(" guard"); var id := who.get_slice(" ", 0)
		for sp: float in [1.9, 3.0, 4.5, 6.0]:
			var run := MatchRunner.new(); root.add_child(run); run.set_physics_process(false); run.fixed_alpha = 1.0; run.start([Roster.by_id(id)], [Roster.by_id("imani")], [3, 3], 5); var view := MatchView.new(); root.add_child(view); view.setup(run); view.halves = false; view.set_process(false)
			var p: PlayerSim = run.sim.players[0]; var an: Animator = view.anims[0]
			for i in 30: run.tick(); view._process(1.0 / 60.0)
			p.act = 0; p.face = 0.0; p.stance = low; var was := [Vector3.ZERO, Vector3.ZERO]; var up := [true, true]; var high := [true, true]; var steps := 0; var none := 0; var sl := []
			for i in 1260:
				run.sim.tick += 1; p.vel = p.fwd() * sp; p.pos += p.vel / 60.0; an.update(run.sim, p, Vector3(p.pos.x, 0, p.pos.y), p.face, Vector3(0, 3, 20), 0.0, 1.0 / 60.0); var n := 0
				for k in 2:
					var f: int = 15 if k == 0 else 18; var heel: Vector3 = an.gp[f] + an.g[f] * Vector3(0, -an.model.ankle, -0.05); var ball: Vector3 = an.gp[f] + an.g[f] * Vector3(0, -an.model.ankle, 0.13); var q := ball if ball.y < heel.y else heel
					if i >= 60:
						sunk = maxf(sunk, -q.y)
						if q.y < 0.015:
							n += 1; steps += int(high[k]); high[k] = false
							if not up[k]: sl.append(Vector2(q.x - was[k].x, q.z - was[k].z).length() * 60.0)
					up[k] = q.y >= 0.015; was[k] = q; high[k] = high[k] or q.y > 0.03
				none += int(i >= 60 and n == 0)
			sl.sort(); var rate := steps / 20.0; var s: float = sl[sl.size() / 2] if sl.size() else 9.0; var air := none / 1200.0
			if low: slid = maxf(slid, s); view.free(); run.free(); continue          # a defender who runs after his man (CR-046)
			few = minf(few, rate); many = maxf(many, rate); slip = maxf(slip, s); fly = maxf(fly, air); if sp == 3.0: fly3 = maxf(fly3, air)
			where += " %s %.1f:%.1f/s %d%%" % [id, sp, rate, roundi(air * 100)]; view.free(); run.free()
	ok(few >= 2.1 and many <= 3.6, "B2 as many steps as a runner takes", "%.2f to %.2f a second;%s" % [few, many, where])
	ok(fly3 <= 0.15 and fly <= 0.45, "B2 he runs, he does not float", "both feet off the floor %.0f %% of the time at 3 m/s, %.0f %% at most" % [fly3 * 100, fly * 100])
	ok(slip <= 0.05 and sunk <= 0.02, "B2 the foot that stands stays where it is", "%.2f m/s, %.1f cm into the floor at most" % [slip, sunk * 100])
	ok(slid <= 0.05, "B2 nor does the foot of a defender who runs after his man", "%.2f m/s" % slid)

func _side() -> void:
	var few := 9.0; var many := 0.0; var fly := 0.0; var fly3 := 0.0; var slip := 0.0; var most := 0.0; var near := 9.0; var far := 0.0; var worst := ["", "", ""]
	for id: String in ["mika", "lok", "bao"]:
		for low: bool in [true, false]:
			for ang: float in [90.0, -90.0, 60.0, 135.0, 180.0]:
				for sp: float in [1.2, 2.0, 3.0, 4.0]:
					var run := MatchRunner.new(); root.add_child(run); run.set_physics_process(false); run.fixed_alpha = 1.0; run.start([Roster.by_id(id)], [Roster.by_id("imani")], [3, 3], 5); var view := MatchView.new(); root.add_child(view); view.setup(run); view.halves = false; view.set_process(false)
					var p: PlayerSim = run.sim.players[0]; var an: Animator = view.anims[0]
					for i in 30: run.tick(); view._process(1.0 / 60.0)
					p.act = 0; p.face = 0.0; var was := [Vector3.ZERO, Vector3.ZERO]; var up := [true, true]; var high := [true, true]; var steps := 0; var none := 0; var sl := []
					for i in 420:
						run.sim.tick += 1; p.stance = low; p.vel = p.fwd().rotated(deg_to_rad(ang)) * sp; p.pos += p.vel / 60.0; an.update(run.sim, p, Vector3(p.pos.x, 0, p.pos.y), p.face, Vector3(0, 3, 20), 0.0, 1.0 / 60.0); var n := 0
						for k in 2:
							var f: int = 15 if k == 0 else 18; var heel: Vector3 = an.gp[f] + an.g[f] * Vector3(0, -an.model.ankle, -0.05); var ball: Vector3 = an.gp[f] + an.g[f] * Vector3(0, -an.model.ankle, 0.13); var q := ball if ball.y < heel.y else heel
							if i >= 60 and q.y < 0.015:
								n += 1; steps += int(high[k]); high[k] = false
								if not up[k]: sl.append(Vector2(ball.x - was[k].x, ball.z - was[k].z).length() * 60.0)
							up[k] = q.y >= 0.015; was[k] = ball; high[k] = high[k] or q.y > 0.03
						if i < 60: continue
						none += int(n == 0); var gap := (an.gp[18] - an.gp[15]).dot(Vector3(p.right().x, 0, p.right().y)) / an.model.height
						if gap < near: near = gap; worst[0] = "%s %.0f %.1f" % [id, ang, sp]
						if sp <= 3.0 and gap > far: far = gap; worst[1] = "%s %.0f %.1f" % [id, ang, sp]
					sl.sort(); var rate := steps / 6.0; var air := none / 360.0; few = minf(few, rate); many = maxf(many, rate); fly = maxf(fly, air); if sp <= 3.0: fly3 = maxf(fly3, air)
					slip = maxf(slip, sl[sl.size() / 2] if sl.size() else 9.0); var s8: float = sl[int(sl.size() * 0.8)] if sl.size() else 9.0
					if s8 > most: most = s8; worst[2] = "%s %.0f %.1f" % [id, ang, sp]
					view.free(); run.free()
	ok(few >= 2.2 and many <= 7.0, "B4 as many steps as a man takes sideways and backwards", "%.2f to %.2f a second" % [few, many])
	ok(fly3 <= 0.20 and fly <= 0.30, "B4 he does not float", "both feet off the floor %.0f %% of the time up to 3 m/s, %.0f %% at most" % [fly3 * 100, fly * 100])
	ok(slip <= 0.10 and most <= 0.50, "B4 the foot that stands stays where it is", "%.2f m/s in the middle, %.2f in the worst fifth (%s)" % [slip, most, worst[2]])
	ok(near >= 0.06 and far <= 0.75, "B4 his feet do not cross and he does not do the splits", "%.2f (%s) to %.2f (%s) of his height apart, across him" % [near, worst[0], far, worst[1]])
