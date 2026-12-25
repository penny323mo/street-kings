extends SceneTree
## Ball physics and the goal decision of the football match (FB-PHYS-01, FB-PHYS-02).
##   godot --headless --path game -s ../tests/fb_physics.gd [-- shots seed]
## The reference at the end is a second, independent calculation: 2,400 tiny steps a second, contacts found by distance alone. It shares the constants of the ball and nothing else.
const DT := 1.0 / 60.0
const R := FbPitch.R
var bad := 0
var rng := RandomNumberGenerator.new()
func _init() -> void: _go.call_deferred()
func ok(c: bool, what: String, d := "") -> void: print("%s %s  %s" % ["PASS" if c else "FAIL", what, d]); bad += int(not c)
func ball(p: Vector3, v: Vector3, w := Vector3.ZERO) -> FbBall: var b := FbBall.new(); b.pos = p; b.vel = v; b.spin = w; return b
func energy(b: FbBall) -> float: return 0.5 * b.vel.length_squared() + 9.81 * b.pos.y + 0.5 * (2.0 / 3.0) * R * R * b.spin.length_squared()
## Lets it run; returns every team that scored.
func run(b: FbBall, s: float, bodies := []) -> Array:
	var g := []
	for i in int(s * 60): b.step(DT, bodies); if b.scored >= 0: g.append(b.scored)
	return g

func _go() -> void:
	var args := OS.get_cmdline_user_args(); var shots := int(args[0]) if args.size() else 10000; rng.seed = int(args[1]) if args.size() > 1 else 7
	_ground(); _air(); _walls(); _bodies(); _goals(); _through(); _reference(shots)
	print("fb_physics: %d failed" % bad); quit(1 if bad else 0)

func _ground() -> void:
	var b := ball(Vector3(0, 2.0 + R, 0), Vector3.ZERO); var t := 0
	while not b.hits.any(func(h: Array) -> bool: return h[0] == "FLOOR"): b.step(); t += 1
	ok(absf(t / 60.0 - sqrt(2.0 * 2.0 / 9.81)) < 0.03, "a ball dropped from 2 m lands after 0.64 s", "%.3f s" % (t / 60.0))
	var top := 0.0
	for i in 60: b.step(); top = maxf(top, b.pos.y - R)
	ok(top > 0.70 and top < 0.98, "and comes up to 0.70-0.98 m again: a street ball, bounce 0.6 to 0.7", "%.2f m, bounce %.2f" % [top, sqrt(top / 2.0)])
	var hard := ball(Vector3(0, 0.5, 0), Vector3(0, -20, 0)); while hard.vel.y < 0.0: hard.step()
	ok(hard.vel.y / 20.0 < sqrt(top / 2.0) - 0.04, "it gives back less when it lands harder", "%.2f at 20 m/s" % (hard.vel.y / 20.0))
	b = ball(Vector3(-12, R, 0), Vector3(3, 0, 0)); var roll := -1.0
	for i in 120:
		b.step()
		if roll < 0.0 and absf(b.vel.x + R * b.spin.z) < 0.001: roll = b.vel.x; t = i + 1
	ok(absf(roll - 1.8) < 0.06 and absf(t / 60.0 - 0.4 * 3.0 / (0.55 * 9.81)) < 0.03, "kicked without spin at 3 m/s it slides for 0.22 s, then rolls at 3/5 of that (thin shell)", "%.2f m/s after %.2f s" % [roll, t / 60.0])
	b = ball(Vector3(-12, R, 0), Vector3(4, 0, 0), FbBall.rolling(Vector2(4, 0))); var d := 0.0; t = 0
	while b.vel.length() > 0.001 and t < 1200: b.step(); t += 1
	d = b.pos.x + 12.0
	ok(d > 9.0 and d < 12.4, "rolled at 4 m/s it stops after 9 to 12.4 m", "%.1f m, %.1f s" % [d, t / 60.0])
	b.step(); ok(absf(b.pos.y - R) < 1e-6 and b.vel == Vector3.ZERO, "and then lies still")
	b = ball(Vector3(0, 1, 0), Vector3(6, -4, 0), Vector3(0, 0, 60)); while b.vel.y < 0.0: b.step()
	var back := b.vel.x; b = ball(Vector3(0, 1, 0), Vector3(6, -4, 0), Vector3(0, 0, -90)); while b.vel.y < 0.0: b.step()
	ok(back < 4.5 and b.vel.x > 6.2, "back spin checks a bounce, top spin drives it on", "%.1f and %.1f m/s out of 6.0" % [back, b.vel.x])
	b = ball(Vector3(0, 3, 0), Vector3(2, 0, 1)); var n := 0; var low := 9.0
	for i in 1200: b.step(); n += b.hits.size(); low = minf(low, b.pos.y)
	ok(b.vel.length() < 0.01 and low >= R - 0.0001 and n < 25, "a bouncing ball comes to rest on the floor, not in it", "%d bounces" % n)

func _air() -> void:
	var b := ball(Vector3(0, 3, 0), Vector3.ZERO); b.step()
	ok(absf(b.vel.y * -60.0 - 9.81) < 0.01, "free fall 9.81 m/s2", "%.3f" % (b.vel.y * -60.0))
	b = ball(Vector3(-6, 2, 0), Vector3(25, 0, 0)); b.step(); var a := (25.0 - b.vel.x) * 60.0; var book := 0.5 * 1.19 * PI * R * R * 0.22 * 625.0 / 0.43
	ok(absf(a - book) < 0.1, "air takes %.1f m/s2 off a shot of 25 m/s (Cd 0.22)" % book, "%.2f" % a)
	var ends := []
	for w: float in [0.0, 50.0, -50.0]:
		b = ball(Vector3(-9, 1, 0), Vector3(22, 6, 0), Vector3(0, w, 0))
		while b.pos.x < 9.0: b.step()
		ends.append(b.pos.z)
	ok(absf(ends[0]) < 0.001 and absf(ends[1] + ends[2]) < 0.001 and absf(ends[1]) > 0.8 and absf(ends[1]) < 2.2, "8 turns a second bend a free kick of 18 m by 0.8 to 2.2 m, either way", "%.2f m" % absf(ends[1]))
	ok(ends[1] < 0.0, "turning left seen from above (+y) it bends to the left of its way")
	b = ball(Vector3(-9, 1, 0), Vector3(20, 4, 0), Vector3(0, 0, -50)); var c := ball(Vector3(-9, 1, 0), Vector3(20, 4, 0), Vector3(0, 0, 50))
	for i in 30: b.step(); c.step()
	ok(c.pos.y - b.pos.y > 0.4, "back spin holds it up, top spin brings it down", "%.2f m apart after 0.5 s" % (c.pos.y - b.pos.y))

func _walls() -> void:
	var out := {}
	for y: float in [0.5, 2.5]:
		var b := ball(Vector3(0, y, 6.5), Vector3(0, 0, 10)); while b.vel.z > 0.0: b.step()
		out[y] = -b.vel.z / 10.0
	ok(out[0.5] > 0.50 and out[0.5] < 0.70 and out[2.5] < out[0.5] - 0.15, "boards give back 0.5 to 0.7, wire clearly less", "%.2f and %.2f" % [out[0.5], out[2.5]])
	var b := ball(Vector3(10, 0.5, 7.2), Vector3(12, 0, 0.0)); b.pos.x = 11; while b.vel.x > 0.0: b.step()
	ok(b.scored < 0 and b.vel.x < -5.0, "the end boards beside the goal are boards too", "%.1f m/s" % b.vel.x)
	b = ball(Vector3(10, 0.6, FbPitch.POST_Z), Vector3(20, 0, 0)); var seen := false
	for i in 20: b.step(); seen = seen or b.hits.any(func(h: Array) -> bool: return h[0] == "POST")
	ok(seen and b.vel.x < -10.0 and absf(b.vel.z) < 0.5, "full on the post it comes straight back", "%.1f m/s" % b.vel.x)
	b = ball(Vector3(10, 0.6, FbPitch.POST_Z - 0.13), Vector3(20, 0, 0)); seen = false; var g := []
	for i in 30: b.step(); seen = seen or b.hits.any(func(h: Array) -> bool: return h[0] == "POST"); if b.scored >= 0: g.append(b.scored)
	ok(seen and g == [0], "off the inside of the post it goes in", str(g))
	b = ball(Vector3(10, FbPitch.BAR_Y - 0.02, 0), Vector3(30, 0.4, 0)); seen = false
	for i in 30: b.step(); seen = seen or b.hits.any(func(h: Array) -> bool: return h[0] == "BAR")
	ok(seen, "the bar is hit")
	var more := 0
	for i in 3000:
		b = ball(Vector3(rng.randf_range(-12.5, 12.5), rng.randf_range(0.2, 4.0), rng.randf_range(-7, 7)), Vector3(rng.randfn(), rng.randfn(), rng.randfn()).normalized() * rng.randf_range(2, 35), Vector3(rng.randfn(), rng.randfn(), rng.randfn()) * 25.0)
		var e := energy(b)
		for k in 40:
			b.step(); var e2 := energy(b)
			if e2 > e + (0.13 if b.in_goal() else 0.02) + e * 0.002:          # a stretched net gives back what it has stored: 0.5 m/s at most, that is 0.125 J/kg
				more += 1; print("    more energy ", e, " -> ", e2, " at ", b.pos, b.hits)
			e = e2
	ok(more == 0, "no contact ever adds energy (3,000 balls, 40 steps each)", "%d times" % more)

func _bodies() -> void:
	var man := FbBall.Body.new(3, Vector2.ZERO, Vector2.ZERO, 0.2, 0.0, 1.8)
	var b := ball(Vector3(-2, 0.8, 0), Vector3(25, 0, 0)); b.step(DT, [man]); for i in 8: b.step(DT, [man])
	ok(b.vel.x < 0.0 and b.vel.x > -12.0, "a shot into the body comes off it, slowed", "%.1f m/s" % b.vel.x)
	b = ball(Vector3(-2, 0.8, 0.22), Vector3(25, 0, 0)); for i in 10: b.step(DT, [man])
	ok(b.vel.x > 3.0 and b.vel.z > 5.0, "off the side of it a shot is deflected", "%.1f, %.1f m/s" % [b.vel.x, b.vel.z])
	b = ball(Vector3(-2, 1.95, 0), Vector3(25, 0, 0)); for i in 4: b.step(DT, [man])
	ok(absf(b.vel.x - 24.0) < 1.5, "over his head it goes on", "%.1f m/s" % b.vel.x)
	man.v = Vector2(6, 0); b = ball(Vector3(0.6, R, 0), Vector3.ZERO); for i in 10: man.c.x += 0.1; b.step(DT, [man])
	ok(b.vel.x > 3.5, "a man who runs into a dead ball pushes it", "%.1f m/s" % b.vel.x)
	var legs := [FbBall.Body.new(3, Vector2(0, -0.23), Vector2.ZERO, 0.085, 0.0, 0.85), FbBall.Body.new(3, Vector2(0, 0.23), Vector2.ZERO, 0.085, 0.0, 0.85), FbBall.Body.new(3, Vector2.ZERO, Vector2.ZERO, 0.2, 0.85, 1.8)]
	b = ball(Vector3(-1, R, 0), Vector3(9, 0, 0)); for i in 20: b.step(DT, legs)
	ok(b.pos.x > 1.0 and absf(b.pos.z) < 0.01, "between two open legs there is a way through")
	legs[0].c.y = -0.12; legs[1].c.y = 0.12; b = ball(Vector3(-1, R, 0), Vector3(9, 0, 0)); for i in 20: b.step(DT, legs)
	ok(b.pos.x < 0.2, "between closed legs there is none")

func _goals() -> void:
	ok(run(ball(Vector3(8, R, 0), Vector3(18, 0, 0)), 1.5) == [0], "a ground shot into the middle: team 0 scores, once")
	ok(run(ball(Vector3(-8, 0.8, 0.5), Vector3(-22, 2, 0)), 1.5) == [1], "at the other end it is team 1")
	ok(run(ball(Vector3(8, R, 1.0), Vector3(35, 4, 0)), 3.0) == [0], "35 m/s, and what happens in the net does not count again")
	ok(run(ball(Vector3(8, R, 3.0), Vector3(25, 0, 0)), 1.5) == [], "beside the post: none")
	ok(run(ball(Vector3(6, 2.3, 0), Vector3(30, 1.5, 0)), 0.6) == [], "over the bar: none")
	var line := FbPitch.LINE + R
	var b := ball(Vector3(line - 0.004, R, 0), Vector3.ZERO); ok(run(b, 1.0) == [], "4 mm short of all the way over, lying still: none")
	b = ball(Vector3(FbPitch.HALF_L, R, 0), Vector3.ZERO); ok(run(b, 1.0) == [], "on the line: none")
	b = ball(Vector3(line - 0.10, R, 0), Vector3(0.3, 0, 0), FbBall.rolling(Vector2(0.3, 0))); ok(run(b, 2.0) == [], "rolls onto the line and dies there, 3 cm short: none", "x %.3f" % b.pos.x)
	b = ball(Vector3(line - 0.10, R, 0), Vector3(0.5, 0, 0), FbBall.rolling(Vector2(0.5, 0))); ok(run(b, 2.0) == [0], "rolls a few centimetres over: goal", "x %.3f" % b.pos.x)
	b = ball(Vector3(12, 1.2, 0), Vector3(3.2, 2.2, 0), Vector3(0, 0, 90)); var first := run(b, 3.0); ok(first.size() <= 1, "bounces about in the goal: at most once", str(first))
	b = ball(Vector3(14.6, 0.5, 0), Vector3(-25, 0, 0)); ok(run(b, 1.0) == [] and b.pos.x > FbPitch.HALF_L + FbPitch.GOAL_D, "from behind against the net: stays outside, no goal", "x %.2f" % b.pos.x)
	b = ball(Vector3(13.45, 0.5, 2.6), Vector3(0, 0, -25)); ok(run(b, 1.0) == [] and absf(b.pos.z) > FbPitch.POST_Z, "from the side against the net: stays outside, no goal", "z %.2f" % b.pos.z)
	b = ball(Vector3(13.45, 3.2, 0), Vector3(0, -15, 0)); ok(run(b, 1.0) == [] and b.pos.y > FbPitch.BAR_Y, "from above onto the net: no goal", "y %.2f" % b.pos.y)
	b = ball(Vector3(10, 0.4, 0), Vector3(28, 2, 0.8)); run(b, 4.0)
	ok(b.in_goal() and b.vel.length() < 0.6 and b.grounded(), "the net keeps it: it drops and lies in the goal", "at x %.2f" % b.pos.x)
	var worst := 0.0; b = ball(Vector3(10, 0.4, 0), Vector3(35, 2, 0)); for i in 60: b.step(); worst = maxf(worst, b.pos.x)
	ok(worst < FbPitch.HALF_L + FbPitch.GOAL_D - R + FbBall.NET_GIVE + 0.01 and worst > FbPitch.HALF_L + FbPitch.GOAL_D - R + 0.1, "the net gives way and holds at 35 m/s", "%.2f m past where it hangs" % (worst - FbPitch.HALF_L - FbPitch.GOAL_D + R))
	b.place(Vector2.ZERO); b.vel = Vector3(-30, 1, 0); ok(run(b, 1.5) == [1], "put back into play the next goal counts again")

## Nothing gets through anything, at any angle and speed.
func _through() -> void:
	var lost := 0; var post := 0; var leg := 0; var m := Vector3.ZERO
	for i in 4000:
		var near := i % 2 == 0          # half of them at the goal
		var b := ball(Vector3(rng.randf_range(4, 12.6) if near else rng.randf_range(-12.6, 12.6), rng.randf_range(R, 3.5), rng.randf_range(-6.5, 6.5)), Vector3.ZERO, Vector3(rng.randfn(), rng.randfn(), rng.randfn()) * 30.0)
		var to := Vector3(13, rng.randf_range(0, 2.2), rng.randf_range(-2, 2)) if near else Vector3(rng.randf_range(-16, 16), rng.randf_range(0, 5), rng.randf_range(-9, 9)); b.vel = (to - b.pos).normalized() * 35.0
		var man := FbBall.Body.new(0, Vector2(rng.randf_range(-12, 12), rng.randf_range(-7, 7)), Vector2.ZERO, 0.2, 0.0, 1.8); if Vector2(b.pos.x, b.pos.z).distance_to(man.c) < 0.5: man.c.x -= 1.0
		for k in 90:
			b.step(DT, [man])
			var ax := absf(b.pos.x); var az := absf(b.pos.z)
			var inside := ax <= 13.0 - R + 0.002 and az <= 7.5 - R + 0.002 and b.pos.y >= R - 0.001 and b.pos.y <= 4.5 - R + 0.002
			var mouth := ax > 13.0 - R - 0.002 and ax < 13.9 - R + FbBall.NET_GIVE + 0.01 and az < 1.35 + 0.41 and b.pos.y < 1.75 + 0.41
			if not inside and not mouth: lost += 1; m = b.pos; break
			if Vector2(ax - 13.0, az - 1.35).length() < FbPitch.POST + R - 0.003 and b.pos.y < 1.7: post += 1; print('    post ', k, b.pos, b.vel, b.hits)
			if Vector2(ax - 13.0, b.pos.y - 1.75).length() < FbPitch.POST + R - 0.003 and az < 1.35: post += 1; print('    bar ', k, b.pos, b.vel, b.hits)
			if Vector2(b.pos.x, b.pos.z).distance_to(man.c) < man.r + R - 0.003 and b.pos.y < 1.7: leg += 1; print('    man ', k, b.pos, b.vel, b.hits, man.c)
	ok(lost == 0, "4,000 balls at 35 m/s stay in the cage or in the net", "%d out %s" % [lost, m if lost else ""])
	ok(post == 0 and leg == 0, "none is ever inside a post, the bar or a man", "%d, %d" % [post, leg])

# ---- the second opinion ----
func fine(p: Vector3, v: Vector3, w: Vector3, rate := 2400.0) -> int:          # 1 goal, 0 none
	var h := 1.0 / rate; var x := p; var u := v; var s := w; var t := 0.0; var m := 0.43; var area := PI * R * R; var inertia := 2.0 / 3.0 * m * R * R
	while t < 4.0:
		var sp := u.length(); var f := Vector3(0, -9.81 * m, 0)
		if sp > 0.05:
			var q := 0.5 * 1.19 * area * sp * sp; f -= u / sp * q * lerpf(0.45, 0.22, smoothstep(10.0, 16.0, sp))
			if s.length() > 0.5: var ratio := s.length() * R / sp; f += FbBall.BEND * s.normalized().cross(u / sp) * q / (2.0 + 1.0 / ratio)
		u += f / m * h; s *= 1.0 - 0.22 * h; x += u * h; t += h
		if x.y <= R + 0.0001 and absf(u.y) < 0.02:          # on the ground: the turn about the upright dies, and a ball that rolls loses 0.45 m/s2 to it
			s.y = move_toward(s.y, 0.0, 14.0 * h)
			if absf(u.x + R * s.z) + absf(u.z - R * s.x) < 0.02: u = u.move_toward(Vector3(0, u.y, 0), 0.45 * h)
		if x.x > 13.05:                                        # the side net pushes back, 900 / s2 and 60 / s, never more than it is pushed
			var deep := absf(x.z) - 1.24; var way := u.z * signf(x.z)
			if deep > 0.0 and way > -0.5: u.z = signf(x.z) * maxf(way - (900.0 * deep + 60.0 * way) * h, -0.5)
		var c := []          # contacts: normal, bounce, grip
		if x.y < R: c.append([Vector3.UP, 0.0 if -u.y < 0.45 else 0.68 * maxf(1.0 - 0.012 * maxf(-u.y - 3.0, 0.0), 0.6), 0.55]); x.y = R
		if x.y > 4.5 - R: c.append([Vector3.DOWN, 0.12, 0.3])
		for side: float in [-1.0, 1.0]:
			if side * x.z > 7.5 - R: c.append([Vector3(0, 0, -side), 0.62 if x.y < 1.1 else 0.34, 0.4 if x.y < 1.1 else 0.6])
			var post := Vector3(x.x - 13.0, 0, x.z - side * 1.35)
			if x.y < 1.8 and post.length() < R + 0.05: c.append([post.normalized(), 0.70, 0.35])
		var bar := Vector3(x.x - 13.0, x.y - 1.75, 0)
		if absf(x.z) <= 1.35 and bar.length() < R + 0.05: c.append([bar.normalized(), 0.70, 0.35])
		if x.x > 13.0 - R and (absf(x.z) >= 1.35 or x.y >= 1.75): c.append([Vector3(-1, 0, 0), 0.62 if x.y < 1.1 else 0.34, 0.4 if x.y < 1.1 else 0.6])
		for k: Array in c:
			var n: Vector3 = k[0]; var vn := u.dot(n)
			if vn >= 0.0: continue
			var e: float = k[1]; if n != Vector3.UP: e *= maxf(1.0 - 0.008 * maxf(-vn - 5.0, 0.0), 0.7)
			var arm := -n * R; var slip := u + s.cross(arm); slip -= n * slip.dot(n)
			var jn := -(1.0 + e) * vn * m; var need := slip.length() / (1.0 / m + R * R / inertia); var j := n * jn - slip.normalized() * minf(need, k[2] * jn)
			u += j / m; s += arm.cross(j) / inertia
		if x.x > 13.0 + 0.05 + R: return 1
		if x.x < 11.0 and u.x < 0.0: return 0
	return 0
func ours(p: Vector3, v: Vector3, w: Vector3) -> int:
	var b := ball(p, v, w)
	for i in 240:
		b.step()
		if b.scored >= 0: return 1
		if b.pos.x < 11.0 and b.vel.x < 0.0: return 0          # the same end of a shot as in the reference
	return 0
func _reference(n: int) -> void:
	var same := 0; var close := 0; var wrong := 0; var goals := 0; var finer := 0
	for i in n:
		var p := Vector3(rng.randf_range(1, 12), R if rng.randf() < 0.5 else rng.randf_range(R, 1.6), rng.randf_range(-6.8, 6.8)); var to := Vector3(13, rng.randf_range(-0.2, 2.3), rng.randf_range(-1.9, 1.9)); var s := rng.randf_range(9, 35)
		var d := (to - p).length() / s; var v := (to - p) / d + Vector3(0, 0.5 * 9.81 * d, 0); if rng.randf() < 0.25: v.y = 0.0          # a quarter of them along the ground
		var w := Vector3(rng.randfn(), rng.randfn(), rng.randfn()) * rng.randf_range(0, 35)
		var a := ours(p, v, w); var f := fine(p, v, w); goals += f
		if a != f: finer += 1; f = fine(p, v, w, 38400.0)          # at 2,400 steps a ball is up to 1 cm inside a post before the contact is noticed: let it look closer
		if a == f: same += 1; continue
		# A different answer is only allowed where the reference itself changes its mind when the same shot is aimed 6 mm (at the goal) to one side: such a shot is a matter of the last hair on the post.
		var flip := false
		for o: Vector2 in [Vector2(6, 0), Vector2(-6, 0), Vector2(0, 6), Vector2(0, -6), Vector2(3, 0), Vector2(-3, 0), Vector2(0, 3), Vector2(0, -3)]: flip = flip or fine(p, v + Vector3(0, o.y, o.x) * 0.001 / d, w) != f
		if flip: close += 1
		else: wrong += 1; if wrong < 6: print("    ", p, " ", v, " ", w, " ours ", a, " reference ", f)
	ok(wrong == 0, "%d random shots: goal or no goal as the fine reference says" % n, "%d the same, %d on a knife's edge (6 mm at the goal change the reference too), %d wrong; %d goals; %d looked at again with 38,400 steps" % [same, close, wrong, goals, finer])
	ok(goals > n / 5 and goals < n * 4 / 5 and close < n / 200, "both answers are well represented, and few lie on the edge")
