class_name FbFx
extends Fx
## What football looks like at the moment it happens (FB-CAM-01). The same pieces as in basketball (Pop, ribbon, focus lines), other events.
const FLOOR_DUST := Color(0.92, 0.88, 0.80, 0.62)
const HARD := 0.30                           # power from which a shot leaves a ribbon; most shots of a match have half of the bar (CR-086)
var slide_t := 0.0
func dust(at: Vector3, n: int, speed: float, size: float, dir := Vector3.ZERO) -> void:          # the football grounds are none of the three courts Fx knows
	if not on: return
	for i in n: var a := TAU * (i + randf() * 0.8) / n; var o := Vector3(cos(a), 0, sin(a)); pop.add(Pop.K.PUFF, Vector3(at.x, 0.05, at.z) + o * 0.08, size * 0.30, size * randf_range(0.7, 1.15), randf_range(0.30, 0.52), FLOOR_DUST, (o * (0.5 if dir != Vector3.ZERO else 1.0) + dir) * speed * randf_range(0.6, 1.1) + Vector3(0, 0.35, 0), -1.0)

## Every event of FbSim. b: the ball as it is drawn; chars: the characters on the pitch.
func play(e: Dictionary, sim: FbSim, b: Vector3, chars: Array) -> void:
	if not on: return
	var who: int = e.get("id", -1); var man: Vector3 = (chars[who] as Node3D).position if who >= 0 and who < chars.size() else b; var v := sim.ball.vel; var sp := v.length(); var to := v / sp if sp > 0.1 else Vector3.RIGHT
	match e.type as String:
		"TOUCH": tr_left = minf(tr_left, 0.0)
		"PASS": dust(b, 2, 0.8, 0.10, to * 0.5); if sp > 9.0: _kick(b, to, 0.25)
		"SHOT":
			var p := clampf(sp / 26.0, 0.0, 1.0) if not e.has("power") else float(e.power); _kick(b, to, p); dust(Vector3(b.x, 0, b.z), 3 + int(p * 5.0), 1.0 + p * 1.6, 0.13 + p * 0.10, to * 0.6); var bent := absf(sim.ball.spin.y) > 18.0
			if p > HARD or bent: ribbon(Color(1.0, 0.93, 0.66, 0.62) if not bent else Color(0.55, 0.95, 1.0, 0.62), lerpf(0.075, 0.17, p), 14 + int(p * 7.0), 1.2)
			if p > 0.5: bang(b - to * 0.08, 0.26 + 0.36 * p, Color(1.0, 0.94, 0.66), 0.16); ring(Vector3(b.x, 0.03, b.z), Color(1, 1, 1, 0.75), 0.45 + 0.85 * p)          # the crack of it, big enough for the match camera
			if p > 0.8: lines_to(b, 0.35, 0.22)
		"TRAP": ring(Vector3(b.x, 0.03, b.z), Color(1, 1, 1, 0.55), 0.5); tr_left = 0.0
		"TACKLE", "SLIDE", "STEAL": if e.get("ok", e.type == "STEAL"): burst(b, Color.WHITE, 8, 2.6, 0.06, 0.5, 0.35); dust(b, 5, 1.6, 0.17)
		"INTERCEPT", "CLEAR": halo(b, Color(1, 1, 1, 0.8), 0.45); tr_left = 0.0
		"BLOCK": bang(b, 0.42, Kit.ORANGE); burst(b, Color.WHITE, 8, 3.0, 0.05); tr_left = 0.0
		"SKILL": slash(Vector3(b.x, 0.05, b.z), 0.55, Color(1, 1, 1, 0.75), true)
		"BEAT": ring(Vector3(man.x, 0.03, man.z), Kit.GOLD, 0.9); dust(man, 5, 1.8, 0.16)
		"NUTMEG": ring(Vector3(b.x, 0.03, b.z), Kit.GOLD, 0.9); burst(b, Kit.GOLD, 12, 2.4, 0.06, 0.8)
		"POST", "BAR":          # it rings: a star where it was hit, and light that runs along the wood both ways
			bang(b, 0.85, Kit.GOLD, 0.34); rays(b, 16, 0.24, 0.34, 4.2, 0.020, [Color.WHITE, Kit.GOLD], 0.34); tr_left = 0.0; var along := Vector3.UP if e.type == "POST" else Vector3(0, 0, 1)
			for i in 6: line(b + along * 0.1 * (i - 2.5), along * 0.22, along * (4.5 if i % 2 == 0 else -4.5), 0.022, Color(1.0, 0.93, 0.62, 0.95), 0.30, i / 2 * 0.05)
		"WALL": if float(e.get("v", sp)) > 5.0: burst(b, Color(1, 1, 1, 0.9), 5, 1.8, 0.05); dust(b, 2, 1.0, 0.12)
		"NET": if float(e.get("v", sp)) > 3.0: for i in 10: line(b + Vector3(0, randf_range(-0.2, 0.3), randf_range(-0.3, 0.3)), to * 0.12, to * randf_range(1.0, 3.0) + Vector3(0, randf_range(-0.5, 1.5), 0), 0.010, Color(1, 1, 1, 0.9), 0.30, i % 3 * 0.02)
		"BOUNCE": if float(e.get("v", 0.0)) > 3.0: dust(b, 3, 0.9, 0.11)
		"FALL": dust(man, 8, 1.7, 0.22)
		"STUMBLE": dust(man, 4, 1.4, 0.17)
		"GOAL": tr_left = 0.0; goal(b, int(e.get("team", 0)))
func _kick(b: Vector3, to: Vector3, p: float) -> void:          # the crack of a foot on a ball: a star, and short lines the way it goes
	halo(b, Color(1, 1, 1, 0.55 + 0.4 * p), 0.24 + 0.30 * p, 0.20); if p > 0.45: bang(b - to * 0.05, 0.20 + 0.22 * p, Color(1.0, 0.86, 0.40), 0.20)
	for i in int(4 + p * 8.0): var o := Vector3(randfn(0, 0.09), randfn(0, 0.09), randfn(0, 0.09)); line(b + o, -to * (0.07 + 0.12 * p), to * (3.0 + 6.0 * p) * randf_range(0.6, 1.1), 0.010, Color(1, 1, 1, 0.85), 0.14 + 0.06 * randf())
## Somebody has stopped a shot: a wall of light in the colour of his team, where the ball met him.
func kept_out(b: Vector3, team: int) -> void:
	if not on: return
	var c: Color = FbMarks.TEAM_COL[clampi(team, 0, 1)]; ring(Vector3(b.x, 0.03, b.z), c, 1.5); glow(b, 0.9, Color(c, 0.75), 0.35); rays(b, 14, 0.25, 0.34, 4.5, 0.020, [c, Color.WHITE], 0.34)
## The ball has gone from one man's feet to another's: a stroke that way. Who has it now is told by his own ring (FbView._mark), not by one on the spot where the other still stands.
func won(b: Vector3, from: Vector3, to: Vector3, team: int) -> void:
	if not on: return
	var c: Color = FbMarks.TEAM_COL[clampi(team, 0, 1)]; var d := to - from; d.y = 0.0; d = d.normalized() if d.length() > 0.1 else Vector3.RIGHT
	for i in 5: line(b + Vector3(0, randf_range(-0.05, 0.12), 0) + d.cross(Vector3.UP) * randf_range(-0.14, 0.14), d * 0.16, d * randf_range(2.4, 4.0), 0.013, Color(c, 0.95), 0.24, i % 2 * 0.02)
func goal(b: Vector3, team: int) -> void:
	var c: Color = FbMarks.TEAM_COL[clampi(team, 0, 1)]; var g := Vector3(signf(b.x) * FbPitch.HALF_L, 0.03, 0.0); var m := Vector3(signf(b.x) * (FbPitch.HALF_L + 0.3), FbPitch.GOAL_H * 0.6, b.z)
	rays(m, 26, 0.5, 0.7, 7.5, 0.028, [c, Color.WHITE, Kit.GOLD], 0.5); glow(m, 1.8, Color(c, 0.8), 0.5); ring(g, c, 2.4); burst(m, Color.WHITE, 16, 4.0, 0.07, 0.6, 0.6); lines_to(m, 0.8, 0.45)
	for z: float in [-1.0, 1.0]: confetti(Vector3(g.x, 0.3, z * (FbPitch.GOAL_W * 0.5 + 0.5)), 26)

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
