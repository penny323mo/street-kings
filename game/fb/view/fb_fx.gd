class_name FbFx
extends Fx
## What football looks like at the moment it happens (FB-CAM-01). The same pieces as in basketball (Pop, ribbon, focus lines), other events.
const FLOOR_DUST := Color(0.92, 0.88, 0.80, 0.62)
const FLAMES := 0.72                         # power from which it burns (CR-140)
const HARD := 0.30                           # power from which a shot leaves a ribbon; most shots of a match have half of the bar (CR-086)
const COLD := ["TOUCH", "TRAP", "INTERCEPT", "CLEAR", "BLOCK", "NET", "GOAL", "PASS", "KICKOFF", "OUT", "POST", "BAR"]
const WIDE := 1.5                            # how much larger than on the basketball court, for the camera stands further off (CR-140)
var slide_t := 0.0
func dust(at: Vector3, n: int, speed: float, size: float, dir := Vector3.ZERO) -> void:          # the football grounds are none of the three courts Fx knows
	if not on: return
	for i in n: var a := TAU * (i + randf() * 0.8) / n; var o := Vector3(cos(a), 0, sin(a)); pop.add(Pop.K.PUFF, Vector3(at.x, 0.05, at.z) + o * 0.08, size * 0.30, size * randf_range(0.7, 1.15), randf_range(0.30, 0.52), FLOOR_DUST, (o * (0.5 if dir != Vector3.ZERO else 1.0) + dir) * speed * randf_range(0.6, 1.1) + Vector3(0, 0.35, 0), -1.0)

## Every event of FbSim. b: the ball as it is drawn; chars: the characters on the pitch.
func play(e: Dictionary, sim: FbSim, b: Vector3, chars: Array) -> void:
	if not on: return
	var who: int = e.get("id", -1); var man: Vector3 = (chars[who] as Node3D).position if who >= 0 and who < chars.size() else b; var v := sim.ball.vel; var sp := v.length(); var to := v / sp if sp > 0.1 else Vector3.RIGHT
	if who >= 0 and who < sim.players.size(): ours = sim.players[who].team == 0          # CR-197
	if e.type in COLD: hot = 0.0
	pop.big = WIDE if e.type != "GOAL" else 1.0
	match e.type as String:
		"TOUCH": tr_left = minf(tr_left, 0.0)
		"PASS": dust(b, 3, 1.0, 0.14, to * 0.5); if sp > 7.0: _kick(b, to, 0.30); ribbon(Color(1, 1, 1, 0.42), 0.085, 14, 1.0)
		"SHOT":
			var p := clampf(sp / 26.0, 0.0, 1.0) if not e.has("power") else float(e.power); _kick(b, to, p); dust(Vector3(b.x, 0, b.z), 3 + int(p * 5.0), 1.0 + p * 1.6, 0.13 + p * 0.10, to * 0.6); var bent := absf(sim.ball.spin.y) > 18.0
			if p > HARD or bent: ribbon(lit(Color(1.0, 0.86, 0.48, 0.80) if not bent else Color(0.55, 0.95, 1.0, 0.80)), lerpf(0.13, 0.28, p), 18 + int(p * 12.0), 1.2)
			if p > 0.5: bang(b - to * 0.08, 0.50 + 0.70 * p, lit(Color(1.0, 0.94, 0.66)), 0.20); ring(Vector3(b.x, 0.03, b.z), Color(1, 1, 1, 0.80), 0.8 + 1.7 * p); floor_light(b, Color(lit(Kit.GOLD), 0.75), 1.4 + p, 0.4)          # the crack of it, big enough for the match camera
			if p > FLAMES: hot = 1.0; hot_ours = ours; lines_to(b, 0.45, 0.26); rays(b, 16, 0.35, 0.6, 9.0, 0.046, [lit(Kit.GOLD), Color.WHITE, lit(Kit.ORANGE)], 0.30); quiet(NIGHT, 0.42, 0.22, 0.45)          # a cannon: the ball burns until somebody stops it
		"ART": art_fx(man, e.art, sim.players[who].team == 0, side(sim, who))          # a skill goes off (CR-142)
		"TRAP": ring(Vector3(b.x, 0.03, b.z), Color(1, 1, 1, 0.65), 0.85); tr_left = 0.0
		"TACKLE", "SLIDE", "STEAL": if e.get("ok", e.type == "STEAL"): var c := side(sim, who); burst(b, Color.WHITE, 12, 4.2, 0.085, 0.5, 0.40); dust(b, 7, 2.4, 0.26); bang(b, 0.62, c, 0.26); bolts(b, 4, 1.15, c, 0.26); ring(Vector3(b.x, 0.03, b.z), c, 1.9); glow(b, 1.2, Color(c, 0.8), 0.30); quiet(NIGHT, 0.32, 0.12, 0.30)
		"INTERCEPT", "CLEAR": halo(b, Color(1, 1, 1, 0.9), 0.95, 0.30); slash(b, 0.95, side(sim, who), false, 0.30); ring(Vector3(b.x, 0.03, b.z), side(sim, who), 1.5); tr_left = 0.0
		"BLOCK": bang(b, 0.95, lit(Kit.ORANGE), 0.34); burst(b, Color.WHITE, 12, 4.6, 0.085); halo(b, Color.WHITE, 1.6, 0.32); tr_left = 0.0
		"SKILL": slash(Vector3(b.x, 0.05, b.z), 1.05, Color(side(sim, who).lerp(Color.WHITE, 0.3), 0.85), true, 0.38); dust(b, 3, 1.4, 0.17); ribbon(Color(side(sim, who).lerp(Color.WHITE, 0.3), 0.70), 0.12, 16, 0.45)
		"BEAT": ring(Vector3(man.x, 0.03, man.z), lit(Kit.GOLD), 1.9); floor_light(man, Color(lit(Kit.GOLD), 0.75), 1.8, 0.5); slash(Vector3(man.x, 0.05, man.z), 1.3, lit(Kit.GOLD), true, 0.42); dust(man, 7, 2.4, 0.24); bolts(man + Vector3(0, 0.8, 0), 5, 1.2, lit(Kit.GOLD), 0.30); beam(man, Color(side(sim, who), 0.75), 0.7, 3.4, 0.45); quiet(NIGHT, 0.34, 0.16, 0.30)
		"NUTMEG": ring(Vector3(b.x, 0.03, b.z), lit(Kit.GOLD), 2.2); burst(b, lit(Kit.GOLD), 16, 3.8, 0.085, 0.8); beam(Vector3(b.x, 0, b.z), Color(lit(Kit.GOLD), 0.95), 1.2, 4.8, 0.60); paint(Vector3(b.x, 0, b.z), side(sim, who), 1.5, true); crown(who, sim.players[who].team == 0); quiet(NIGHT, 0.55, 0.40)
		"POST", "BAR":          # it rings: a star where it was hit, and light that runs along the wood both ways
			bang(b, 1.5, lit(Kit.GOLD), 0.36); rays(b, 22, 0.40, 0.70, 9.0, 0.045, [Color.WHITE, lit(Kit.GOLD)], 0.36); bolts(b, 5, 1.6, lit(Kit.GOLD)); glow(b, 1.9, Color(lit(Kit.GOLD), 0.9), 0.36); quiet(NIGHT, 0.55, 0.26); tr_left = 0.0; var along := Vector3.UP if e.type == "POST" else Vector3(0, 0, 1)
			for i in 6: line(b + along * 0.1 * (i - 2.5), along * 0.34, along * (5.5 if i % 2 == 0 else -5.5), 0.045, lit(Color(1.0, 0.93, 0.62, 0.95)), 0.30, i / 2 * 0.05)
		"WALL": if float(e.get("v", sp)) > 5.0: burst(b, Color(1, 1, 1, 0.9), 5, 1.8, 0.05); dust(b, 2, 1.0, 0.12)
		"NET": if float(e.get("v", sp)) > 3.0: for i in 10: line(b + Vector3(0, randf_range(-0.2, 0.3), randf_range(-0.3, 0.3)), to * 0.12, to * randf_range(1.0, 3.0) + Vector3(0, randf_range(-0.5, 1.5), 0), 0.010, Color(1, 1, 1, 0.9), 0.30, i % 3 * 0.02)
		"BOUNCE": if float(e.get("v", 0.0)) > 3.0: dust(b, 3, 0.9, 0.11)
		"FALL": dust(man, 8, 1.7, 0.22)
		"FOUL":          # a stamp on the ground where it was: always red, whoever did it (CR-223)
			if e.has("kind"):
				var f := Vector3(e.at.x, 0.03, e.at.y); var c: Color = FbMarks.TEAM_COL[1]; ring(f, c, 2.0); paint(f, c, 1.15, false, 1.5); floor_light(f, Color(c, 0.85), 2.0, 0.7); bolts(f + Vector3(0, 0.5, 0), 5, 1.2, c, 0.30); quiet(NIGHT, 0.35, 0.18)
				slash(Vector3(f.x, 0.05, f.z), 0.72, Color.WHITE, true, 0.40, 0.6); beam(Vector3(man.x, 0.0, man.z), Color(c, 0.95), 0.9, 2.7, 0.55); glow(man + Vector3(0, 1.0, 0), 0.8, Color(c, 0.75), 0.45)          # and who did it stands in a red light
		"SET":
			if e.k == "pen": var c := side(sim, who); ring(Vector3(b.x, 0.03, b.z), c, 2.0); floor_light(b, Color(c, 0.7), 1.4, 0.6)
		"STUMBLE": dust(man, 4, 1.4, 0.17)
		"FOOLED":          # he went for it: his feet slide the wrong way, and the ground under him says so (CR-229)
			var f_ := sim.players[who].fool; var way_ := Vector3(f_.x, 0, f_.y); var c := side(sim, e.by); ours = sim.players[e.by].team == 0; dust(man, 9, 2.2, 0.24, way_); ring(Vector3(man.x, 0.03, man.z), c, 1.35); floor_light(man, Color(c, 0.65), 1.3, 0.55)
			for i in 6: line(man + Vector3(0, 0.10 + 0.25 * i, 0) - way_ * 0.2, way_ * 0.35, way_ * randf_range(2.6, 4.2), 0.020, Color(1, 1, 1, 0.85), 0.24, i % 3 * 0.03)
		"GOAL": tr_left = 0.0; goal(b, int(e.get("team", 0)))
	pop.big = 1.0
func _kick(b: Vector3, to: Vector3, p: float) -> void:          # the crack of a foot on a ball: a star, and short lines the way it goes
	halo(b, Color(1, 1, 1, 0.55 + 0.4 * p), 0.24 + 0.30 * p, 0.20); if p > 0.45: bang(b - to * 0.05, 0.20 + 0.22 * p, lit(Color(1.0, 0.86, 0.40)), 0.20)
	for i in int(4 + p * 8.0): var o := Vector3(randfn(0, 0.09), randfn(0, 0.09), randfn(0, 0.09)); line(b + o, -to * (0.07 + 0.12 * p), to * (3.0 + 6.0 * p) * randf_range(0.6, 1.1), 0.010, Color(1, 1, 1, 0.85), 0.14 + 0.06 * randf())
## Somebody has stopped a shot: a wall of light in the colour of his team, where the ball met him.
func kept_out(b: Vector3, team: int) -> void:
	if not on: return
	pop.big = 1.25; var c: Color = FbMarks.TEAM_COL[clampi(team, 0, 1)]; ring(Vector3(b.x, 0.03, b.z), c, 3.0); glow(b, 2.0, Color(c, 0.9), 0.40); rays(b, 22, 0.45, 0.70, 9.5, 0.046, [c, Color.WHITE], 0.36); bang(b, 1.25, c, 0.36); bolts(b, 6, 1.7, c); beam(Vector3(b.x, 0, b.z), Color(c, 0.75), 0.7, 4.4, 0.5); quiet(NIGHT, 0.60, 0.30); pop.big = 1.0
## The ball has gone from one man's feet to another's: a stroke that way. Who has it now is told by his own ring (FbView._mark), not by one on the spot where the other still stands.
func won(b: Vector3, from: Vector3, to: Vector3, team: int) -> void:
	if not on: return
	var c: Color = FbMarks.TEAM_COL[clampi(team, 0, 1)]; var d := to - from; d.y = 0.0; d = d.normalized() if d.length() > 0.1 else Vector3.RIGHT
	for i in 5: line(b + Vector3(0, randf_range(-0.05, 0.12), 0) + d.cross(Vector3.UP) * randf_range(-0.20, 0.20), d * 0.30, d * randf_range(3.4, 5.4), 0.030, Color(c, 0.95), 0.24, i % 2 * 0.02)
## again: he is shown once more. The light is the same, but the place is dark for a shorter time: his cheer comes next (CR-191).
func goal(b: Vector3, team: int, again := false) -> void:
	ours = team == 0; var c: Color = FbMarks.TEAM_COL[clampi(team, 0, 1)]; var g := Vector3(signf(b.x) * FbPitch.HALF_L, 0.03, 0.0); var m := Vector3(signf(b.x) * (FbPitch.HALF_L + 0.3), FbPitch.GOAL_H * 0.6, b.z)
	quiet(NIGHT, 0.80, 0.16 if again else 0.45, 0.20 if again else 0.45); var in_ := Vector3(-signf(b.x), 0, 0)
	rays(m, 34, 0.7, 1.2, 14.0, 0.062, [c, Color.WHITE, lit(Kit.GOLD)], 0.5); bang(m, 2.1, lit(Kit.GOLD), 0.40); glow(m, 3.6, Color(c, 0.95), 0.6); halo(m, Color.WHITE, 3.4, 0.42); ring(g + in_ * 1.2, c, 5.0); ring(g + in_ * 1.2, Color.WHITE, 3.2); burst(m, Color.WHITE, 18, 6.0, 0.085, 0.6, 0.7); lines_to(m, 0.9, 0.55, c.lerp(Color.WHITE, 0.6)); bolts(m, 7, 2.6, c, 0.36)
	floor_light(g + in_ * 1.6, Color(c, 0.95), 5.0, 1.2); paint(g + in_ * 2.4, c, 3.4, true, 2.8)
	for z: float in [-1.0, 1.0]:
		var post := Vector3(g.x, 0.0, z * (FbPitch.GOAL_W * 0.5 + 0.15)); beam(post, Color(c.lerp(Color.WHITE, 0.2), 1.0), 1.7, 9.0, 1.1); for i in 9: fire(post + Vector3(randfn(0, 0.12), 0.4, randfn(0, 0.12)), lit(Kit.ORANGE) if i % 2 else lit(Kit.GOLD), 0.85, 0.75, Vector3(0, 2.6, 0), 0.0, 0.08 * i)
		confetti(Vector3(g.x, 0.3, z * (FbPitch.GOAL_W * 0.5 + 0.5)), 30)
## The colour of the side of a man.
func side(sim: FbSim, id: int) -> Color: return FbMarks.TEAM_COL[clampi(sim.players[id].team, 0, 1)] if id >= 0 and id < sim.players.size() else Color.WHITE

var men := {}                                # id -> [speed of the last frame, was in the air, highest, wait]
## Dust under those who start, cut, sprint, slide and come down.
func runners(sim: FbSim, chars: Array, dt: float) -> void:
	if not on or dt <= 0.0: return
	for p in sim.players:
		var s: Array = men.get_or_add(p.id, [p.vel, p.air, 0.0, 0.0]); var at: Vector3 = (chars[p.id] as Node3D).position; var v := Vector3(p.vel.x, 0, p.vel.y); var sp := v.length(); s[3] -= dt
		if p.air: s[2] = maxf(s[2], p.y)
		elif s[1] and s[2] > 0.18: dust(at, int(4 + s[2] * 7.0), 1.2 + s[2] * 1.8, 0.14 + 0.12 * s[2])
		elif s[3] <= 0.0:
			var cut: float = ((s[0] as Vector2) - p.vel).length() / dt; var was: Vector2 = s[0]
			if p.act == FbPlayer.Act.SLIDE and sp > 1.5: s[3] = 0.035; dust(at + v / sp * 0.35, 1, 1.2, 0.20, -v / sp * 0.5)
			elif cut > 17.0 and was.length() > 2.6: s[3] = 0.22; var w := Vector3(was.x, 0, was.y).normalized(); dust(at + w * 0.2, 4, 1.7, 0.17, w * 0.8)          # soles bite
			elif sp > 5.6: s[3] = 0.13; dust(at - v / sp * 0.25, 1, 0.7, 0.13, -v / sp)
		if not p.air: s[2] = 0.0
		s[0] = p.vel; s[1] = p.air
