extends SceneTree
## CR-187: on the first page of football he puts a foot on the ball while he waits: the sole lies on it, neither in it nor over it; the other foot stands; a tap gets its trick at once.
var fails := 0; var done := 0
func ok(c: bool, m: String, d := "") -> void:
	done += 1
	if not c: fails += 1; print("FAIL %s  %s" % [m, d])
func _initialize() -> void: _go.call_deferred()
func _go() -> void:
	SaveGame.path = "user://fb_rest.json"; SaveGame.data = SaveGame.DEFAULTS.duplicate(true)
	for q: Dictionary in Roster.LIST:
		var h := FbHero.new(Vector2(300, 500)); root.add_child(h); h.show_char(q.id); h.set_process(false); var rested := 0; var gap := []; var sole: Array[Vector3] = []; var other: Array[Vector3] = []; var knee: Array[Vector3] = []; var A := h.foot
		for i in 128:
			h._process(1.0 / 60.0)
			if not (A.plan.on and A.spec.has("rests") and A.now > A.plan.T + 0.02 and A.now < A.plan.end - 0.30): continue
			rested += 1; var k: int = A.plan.kick; var f := 15 if k == 0 else 18; var o := 18 if k == 0 else 15; var low := 9.0; for v: Vector3 in FbFoot.shape(h.model)[k]: low = minf(low, (A.gp[f] + A.g[f] * v - A.ball).length())
			gap.append(low - FbPitch.R); sole.append(A.gp[f]); other.append(A.gp[o]); knee.append(A.gp[f - 1] - A.gp[f - 2])          # from the hip: he may sway
		ok(rested > 50, "%s rests" % q.id, str(rested))
		if rested > 0:
			ok(gap.min() > -0.012 and gap.max() < 0.02, "%s: the sole lies on the ball" % q.id, "%.3f to %.3f m" % [gap.min(), gap.max()]); ok(sole.all(func(v: Vector3) -> bool: return v.y > A.ball.y and v.distance_to(sole[0]) < 0.01), "%s: and stays there" % q.id); ok(other.all(func(v: Vector3) -> bool: return v.distance_to(other[0]) < 0.01 and v.y < h.model.ankle + 0.03), "%s: the other foot stands" % q.id, str(other[0]))
			ok(knee.all(func(v: Vector3) -> bool: return v.distance_to(knee[0]) < 0.05) and range(1, knee.size()).all(func(i: int) -> bool: return knee[i].distance_to(knee[i - 1]) < 0.01), "%s: the knee does not swing about" % q.id, str(knee.map(func(v: Vector3) -> float: return snappedf(v.distance_to(knee[0]), 0.001)).max()))
		h.queue_free(); await process_frame
		var g := FbHero.new(Vector2(300, 500)); root.add_child(g); g.show_char(q.id); g.set_process(false); for i in 60: g._process(1.0 / 60.0)
		ok(g.foot.spec.has("rests") and g.foot.plan.on, "%s rests before the tap" % q.id); g.show_off(); var n := 0
		while n < 30 and g.game.sim.players[0].act != FbPlayer.Act.SKILL: g._process(1.0 / 60.0); n += 1
		ok(n <= 6, "%s: a tap gets a trick at once" % q.id, "%d ticks" % n); g._process(1.0 / 60.0); ok(not (g.foot.plan.on and g.foot.spec.has("rests")), "%s: and the foot leaves the ball" % q.id); g.queue_free(); await process_frame
	print("fb_rest: %d checks, %d failed" % [done, fails]); quit(1 if fails else 0)
