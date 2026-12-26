extends SceneTree
## CR-078: the short way of looking ahead at a rolling ball gives the same numbers as the ball itself, to the last bit: 4,000 balls of every speed and spin from everywhere in the cage, 100 ticks each.
##   godot --headless --path game -s ../tests/fb_ahead.gd
func _initialize() -> void:
	var r := RandomNumberGenerator.new(); r.seed = 7; var other := 0; var short := 0; var n := 0
	for i in 4000:
		var a := FbBall.new(); a.place(Vector2(r.randf_range(-FbPitch.HALF_L + 0.2, FbPitch.HALF_L - 0.2), r.randf_range(-FbPitch.HALF_W + 0.2, FbPitch.HALF_W - 0.2)), FbPitch.R if i % 3 else r.randf_range(FbPitch.R, 2.5))
		var v := Vector2.from_angle(r.randf() * TAU) * r.randf_range(0.0, 28.0) * r.randf(); a.vel = Vector3(v.x, 0.0 if i % 3 else r.randf_range(-3.0, 6.0), v.y); a.spin = FbBall.rolling(v) if i % 2 else Vector3(r.randfn(), r.randfn(), r.randfn()) * 25.0
		var b := FbBall.new(); a.step(); b.copy_from(a)
		for t in 100:
			n += 1; short += int(b.area == 0 and b.grounded()); a.step(); b.ahead()
			if a.pos != b.pos or a.vel != b.vel or a.spin != b.spin or a.area != b.area or a.scored != b.scored: other += 1
	print("%s looking ahead is the same as going there  %d of %d ticks differ, %.0f %% of them the short way" % ["PASS" if other == 0 else "FAIL", other, n, 100.0 * short / n])
	var enough := short > n / 3; print("%s the short way is used" % ("PASS" if enough else "FAIL")); var bad := int(other > 0) + int(not enough); print("fb_ahead: %d failed" % bad); quit(1 if bad else 0)
