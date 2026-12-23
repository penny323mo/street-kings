extends SceneTree
## CR-028: what the big upgrade promises about hoop, floor, effects and surroundings.
var n_ok := 0; var n_bad := 0
func ok(c: bool, what: String) -> void:
	if c: n_ok += 1
	else: n_bad += 1; print("FAIL ", what)
func _init() -> void: _go.call_deferred()
func _go() -> void:
	var only := OS.get_cmdline_user_args(); await process_frame
	if only.is_empty() or "hoop" in only: await _hoop()
	print("spectacle: %d checks, %d failed" % [n_ok + n_bad, n_bad]); quit(1 if n_bad else 0)

func _hoop() -> void:
	var seen := {}
	for id: String in Stage.COURTS:
		Stage.now = id; var h := Hoop.new(); root.add_child(h); await process_frame; seen[Hoop.LOOK[id].frame] = true
		h.pull(1.0); var top := 0.0; var late := 0.0; var up := 0.0; var board := 0.0
		for i in 150:
			h.step(Vector3(5, 1, 5), Vector3.ZERO, 1.0 / 60.0); var a := rad_to_deg(h.rim_node.rotation.x); top = maxf(top, a); up = minf(up, a); board = maxf(board, absf(rad_to_deg(h.head.rotation.x)))
			if i > 60: late = maxf(late, absf(a))
		ok(top >= 6.0 and top <= 14.0, "%s: a dunk bends the ring %.1f degrees" % [id, top]); ok(late < 0.6, "%s: one second later it still moves %.2f degrees" % [id, late]); ok(up > -7.0, "%s: it springs up %.1f degrees" % [id, up]); ok(board > 0.3 and board < 2.5, "%s: the board shivers %.2f degrees" % [id, board])
		# the ropes stay on their hooks while the ring is down
		h.pull(1.0); for i in 6: h.step(Vector3(5, 1, 5), Vector3.ZERO, 1.0 / 60.0)
		var t := h.head.transform * h.rim_node.transform; var gap := 0.0; for k in Hoop.COLS: gap = maxf(gap, h.D[k].distance_to(t * (h.rest[k] - Hoop.MOUNT)))
		ok(gap < 0.004, "%s: a rope is %.1f mm off its hook" % [id, gap * 1000.0])
		# the clock says what the simulation says, red light only when it is out
		h.show_time(7.2, true, 95.4, 0.016); ok(h.clock.get_shader_parameter("shot") == 8 and h.clock.get_shader_parameter("secs") == 96, "%s: clock shows %s and %s" % [id, h.clock.get_shader_parameter("shot"), h.clock.get_shader_parameter("secs")])
		h.show_time(0.0, true, 95.0, 0.016); ok(h.edge.get_shader_parameter("power") > 1.0 and (h.edge.get_shader_parameter("col") as Color).r > 0.9, "%s: no red light at zero" % id)
		h.show_time(5.0, false, 95.0, 0.016); ok(h.clock.get_shader_parameter("shot") == -1, "%s: a game without a shot clock shows one" % id); h.free()
	Stage.now = "macau"; ok(seen.size() == 3, "two courts have the same hoop")
