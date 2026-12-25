extends SceneTree
## Measures the shown animation in real AI matches: foot sliding, ball in hand, dribble contact, soles under the ground, joint jumps, the body bobbing, NaN.
## hip = how far the pelvis rises or falls in one tick on the floor; bob = share of the guard in which it goes down and up again by more than 6 cm within 0.2 s.
## grab = the first 8 frames after winning the ball, when the hands are still closing on it.
## godot --headless --path game -s ../tests/anim_contact.gd -- [seconds=400] ; exit 1 when a limit is broken. Limits: docs/06.
var NAMES := PlayerSim.Act.keys()
var S := {}
func put(k: String, v: float) -> void:
	if not S.has(k): S[k] = PackedFloat32Array()
	S[k].append(v)
func _initialize() -> void:
	var a := OS.get_cmdline_user_args(); var secs := int(a[0].get_slice("=", 1)) if a.size() else 1500
	_run.call_deferred(secs)
func _run(secs: int) -> void:
	var left := secs * 60; var sd := 5; var nan := 0; var guard := 0; var bobs := 0
	while left > 0:
		var run := MatchRunner.new(); root.add_child(run); run.set_physics_process(false)
		var o := [0, 3, 5, 1, 2, 4]; var h := []; var w := []
		for i in 3: h.append(Roster.LIST[o[i]]); w.append(Roster.LIST[o[i + 3]])
		run.start(h, w, [3, 3, 3, 3, 3, 3], sd); run.fixed_alpha = 1.0; sd += 1
		var view := MatchView.new(); root.add_child(view); view.setup(run); view.halves = false; view.set_process(false); await process_frame
		var pf := {}; var pj := {}; var own := {}; var ph := {}
		var after := 120                                   # two seconds of celebration count too
		while after > 0 and left > 0:
			after -= int(run.sim.phase == MatchSim.Phase.OVER)
			run.tick(); view._process(1.0 / 60.0); left -= 1
			var m := run.sim
			for p in m.players:
				var an: Animator = view.anims[p.id]; var act: String = NAMES[p.act]; var key := Vector2i(p.id, 0)
				for k in 2:
					var f: int = 15 if k == 0 else 18; var q: Vector3 = an.gp[f]; key.y = k
					if not q.is_finite(): nan += 1
					var y := q.y - an.model.global_position.y - an.model.ankle
					if not p.air: put("sink_mm", maxf(-y, 0.0) * 1000.0)
					if pf.has(key) and not p.air and y < 0.012 and pf[key][1] < 0.012: put("slide_mm " + act, Vector2(q.x - pf[key][0].x, q.z - pf[key][0].z).length() * 1000.0)
					pf[key] = [q, y]
				var hs_: Array = ph.get_or_add(p.id, []); var hy: float = an.gp[0].y - an.model.global_position.y
				if hs_.size() and not p.air: put("hip_mm " + ("JUMPS" if act in ["SHOT", "LAYUP", "DUNK", "BLOCK", "REBOUND", "LAND", "PASS"] else "FLOOR"), absf(hy - hs_[-1]) * 1000.0)
				hs_.append(hy); if hs_.size() > 13: hs_.pop_front()
				if p.stance and act == "NONE" and hs_.size() == 13: guard += 1; bobs += int(minf(hs_[0], hs_[12]) - hs_.min() > 0.06)
				var rel: Array[Vector3] = []
				for b: int in [7, 8, 11, 12, 14, 17]: rel.append(Quaternion(Vector3.UP, -an.model.rotation.y) * (an.gp[b] - an.gp[0]))      # the turn of the body is not a joint jump
				if pj.has(p.id):
					var top := 0.0
					for b in rel.size(): top = maxf(top, rel[b].distance_to(pj[p.id][b]))
					put("jump_mm " + act, top * 1000.0)
					if act == "CELEBRATE" and p.t < 20: put("jump_mm CELE_IN", top * 1000.0)          # its first third of a second alone, so that the calm rest cannot hide it
				pj[p.id] = rel
				if m.owner == p.id and m.bstate != MatchSim.B.DRIBBLE:
					var bp: Vector3 = view.ball.position; var hs := an.model.height / 1.85; var near := 9.0
					for k in 2: var wr: int = 8 if k == 0 else 12; near = minf(near, (an.gp[wr] + an.g[wr] * Vector3(-0.085 if k else 0.085, 0, 0) * hs).distance_to(bp) - Court.R)
					own[p.id] = own.get(p.id, 0) + 1; put(("hold_mm " + act) if own[p.id] > 8 else "grab_mm", absf(near) * 1000.0)
				elif m.owner != p.id: own[p.id] = 0
		view.queue_free(); run.queue_free(); await process_frame
	var bad := nan
	var lim := {"slide_mm": 14.0, "sink_mm": 12.0, "hold_mm": 45.0, "grab_mm": 300.0, "jump_mm": 170.0, "hip_mm": 25.0}
	var fast := ["PASS", "CATCH", "BLOCK", "LAND"]          # throwing and jumping arms: 14 m/s at the wrist is the most a player can do
	var ks := S.keys(); ks.sort()
	for k: String in ks:
		var v: PackedFloat32Array = S[k]; v.sort(); var n := v.size(); var p95: float = v[int(n * 0.95)]; var kind := k.get_slice(" ", 0); var top: float = 233.0 if kind == "jump_mm" and k.get_slice(" ", 1) in fast else 60.0 if k == "hip_mm JUMPS" else lim[kind]; var ok: bool = p95 <= top or n < 20; bad += int(not ok)
		print("%-16s n=%-7d p50 %6.1f  p95 %6.1f  p99 %6.1f  max %6.1f  limit(p95) %.0f %s" % [k, n, v[n / 2], p95, v[int(n * 0.99)], v[n - 1], top, ("PASS" if n >= 20 else "few") if ok else "FAIL"])
	var share := 100.0 * bobs / maxi(guard, 1); var calm := share <= 1.0; bad += int(not calm)
	print("bob in guard     n=%-7d %.2f %% of ticks  limit 1 %% %s" % [guard, share, "PASS" if calm else "FAIL"])
	print("anim: nan %d, %d failed" % [nan, bad]); quit(1 if bad else 0)
