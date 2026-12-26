extends SceneTree
## CR-070: a shoe never turns right over from one picture to the next. The clips one by one, then half a minute of each sport. SIMULATED.
## godot --headless --path game -s ../tests/feet_turn.gd [-- ticks=1800 seed=3]   exit 1 on failure
var bad := 0; var n := 0
## Pictures in which a foot turned more than 60 degrees, six men, 30 s, seed 3, before CR-070; a tenth of them may be left.
const WAS := {"bb": 469, "fb": 562}
func ok(c: bool, what: String, more: String) -> void: n += 1; bad += int(not c); print("%s %s  %s" % ["PASS" if c else "FAIL", what, more])
static func turn(a: Quaternion, b: Quaternion) -> float: return rad_to_deg(2.0 * acos(clampf(absf(a.normalized().dot(b.normalized())), 0.0, 1.0)))
func _initialize() -> void: _go.call_deferred()
func _go() -> void:
	var o := {"ticks": 1800, "seed": 3}
	for x in OS.get_cmdline_user_args(): var k := x.split("="); if k.size() == 2: o[k[0]] = int(k[1])
	ClipLib.ready(); var worst := [0.0, ""]; var step := [0.0, ""]
	for name_: String in ClipLib.clips:
		var c: ClipLib.Clip = ClipLib.clips[name_]
		for j: int in [15, 18]:
			for i in c.n:
				var q := c.q[i * ClipLib.NB + j]; var a := turn(q, Quaternion.IDENTITY); if a > worst[0]: worst = [a, name_]
				var s := turn(q, c.q[((i + 1) % c.n if c.loop else mini(i + 1, c.n - 1)) * ClipLib.NB + j]); if s > step[0]: step = [s, name_]
	ok(worst[0] <= 75.0, "FLIP-A1 an ankle in a clip", "at most %.0f degrees (%s), limit 75" % worst); ok(step[0] <= 45.0, "FLIP-A1 from one picture of a clip to the next", "at most %.0f degrees (%s), limit 45" % step)
	var L := Roster.LIST
	for sport: String in WAS:
		var run: Node = MatchRunner.new() if sport == "bb" else FbRunner.new(); var w: Node = MatchView.new() if sport == "bb" else FbView.new()
		root.add_child(run); run.set_physics_process(false); run.start([L[0], L[3], L[5]], [L[1], L[2], L[4]], [3, 3, 3, 3, 3, 3], o.seed); run.fixed_alpha = 1.0; root.add_child(w); w.setup(run); w.halves = false; w.set_process(false)
		var was: Array[Quaternion] = []; var over := 0; var ran := 0.0
		for t: int in o.ticks:
			run.tick(); run.hold = 0
			if sport == "bb": w._process(1.0 / 60.0)
			else: w.draw(1.0 / 60.0)
			for i in 6:
				ran += run.sim.players[i].vel.length() / 60.0
				for k in 2:
					var q: Quaternion = w.anims[i].g[15 + 3 * k]
					if was.size() < 12: was.append(q); continue
					over += int(turn(q, was[i * 2 + k]) > 60.0); was[i * 2 + k] = q
		var may: float = WAS[sport] * 0.10 * o.ticks / 1800.0
		ok(ran > 100.0, sport + " was really played", "%.0f m run" % ran); ok(over <= may, "FLIP-A2 %s: pictures in which a foot turns more than 60 degrees" % sport, "%d, before CR-070 %d in 30 s, limit %.0f" % [over, WAS[sport], may]); run.queue_free(); w.queue_free()
	print("feet_turn: %d checks, %d failed" % [n, bad]); quit(1 if bad else 0)
