extends SceneTree
## REQ-ANIM-005: from one tick to the next the hips move no more than 5 cm further than the body itself does, in both sports, whatever action is cut short by another.
## Everybody is worked out in every picture here: those far from the ball are otherwise done in every second one, and then carried along with the body.
## godot --headless --path game -s ../tests/pelvis.gd -- [seconds=60] [sport=bb|fb] [seed=5]
const LIMIT := 0.05
var a := {"seconds": "60", "sport": "", "seed": "5"}; var bad := 0
func _initialize() -> void: _go.call_deferred()
func _go() -> void:
	for x in OS.get_cmdline_user_args(): a[x.get_slice("=", 0)] = x.get_slice("=", 1)
	for s: String in ["bb", "fb"]: if a.sport in ["", s]: _run(s == "fb")
	print("pelvis: %d failed" % bad); quit(1 if bad else 0)
func _run(foot: bool) -> void:
	var left := int(a.seconds) * 60; var sd := int(a.seed); var all_: Array[float] = []; var top := []; var naan := 0; var over := {}
	while left > 0:
		var ids: Array = Roster.LIST.duplicate(); var h := []; var w := []
		for i in 3: h.append(ids[(sd * 5 + i) % ids.size()]); w.append(ids[(sd * 5 + i + 3) % ids.size()])
		var run: Node = FbRunner.new() if foot else MatchRunner.new(); root.add_child(run); run.set_physics_process(false); run.fixed_alpha = 1.0; run.start(h, w, [3, 3, 3, 3, 3, 3], sd, {"time": 90.0}); sd += 1
		var v: Node = FbView.new() if foot else MatchView.new(); root.add_child(v); v.setup(run); v.set_process(false); v.halves = false; var was := {}; var end := 60 * 100
		while left > 0 and end > 0:
			left -= 1; end -= 1; run.tick(); run.hold = 0
			if foot: v.draw(1.0 / 60.0)
			else: v._process(1.0 / 60.0)
			for p in run.sim.players:
				var y: float = p.y if "y" in p else 0.0; var r := Vector3(p.pos.x, y, p.pos.y); var g: Vector3 = v.anims[p.id].gp[0]; naan += int(not g.is_finite())
				if was.has(p.id) and r.distance_to(was[p.id][0]) < 0.4:          # not when he is put somewhere else for a restart
					var d: float = ((g - was[p.id][1]) - (r - was[p.id][0])).length(); all_.append(d)
					if d > LIMIT: var k := "%s>%s" % [was[p.id][2], p.act]; over[k] = over.get(k, 0) + 1; top.append([d, "%s act %s t %d from %s, tick %d" % [p.data.id, p.act, p.t, was[p.id][2], run.sim.tick]])
				was[p.id] = [r, g, p.act]
		v.free(); run.free()
	all_.sort(); top.sort_custom(func(x: Array, y: Array) -> bool: return x[0] > y[0]); var n := all_.size(); var ok := n > 1000 and all_[n - 1] <= LIMIT and naan == 0; bad += int(not ok)
	print("%s %s: %d steps, p95 %.1f cm, p99.9 %.1f cm, largest %.1f cm, over 5 cm %d, not a number %d" % ["PASS" if ok else "FAIL", "football" if foot else "basketball", n, all_[int(n * 0.95)] * 100.0, all_[int(n * 0.999)] * 100.0, all_[n - 1] * 100.0, top.size(), naan])
	for x: Array in top.slice(0, 10): print("   %.1f cm  %s" % [x[0] * 100.0, x[1]])
	if not over.is_empty(): print("   from>to: ", over)
