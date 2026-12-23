class_name Rebounder
extends RefCounted
## The partner of the free practice court (CR-025). He waits behind the baseline, out of everybody's way, and never takes a ball he was not asked for.
## Asked for it (MatchSim.fetch), he runs after the ball and passes it to the player at once, from where he picked it up.
var side := 1.0

func fill(ai: AIDirector, m: MatchSim, p: PlayerSim, me: PlayerSim, it: Intent) -> void:
	it.clear()
	if m.phase != MatchSim.Phase.LIVE: return
	if m.owner == p.id:                                      # turn, then throw; a few steps nearer first when it is a long way
		var d := me.pos - p.pos
		if d.length() > 9.0: ai.steer(p, it, me.pos, true, 0.3)
		elif p.act == PlayerSim.Act.NONE: it.pass_ball = not p.prev_pass; it.pass_to = me.id; it.pass_kind = 0
		return
	if m.fetch and m.owner < 0 and m.bstate != MatchSim.B.PASS:
		var b := m.ball; var fly := clampf((b.vel.y + sqrt(maxf(b.vel.y * b.vel.y + 2.0 * Court.G * (b.pos.y - 1.0), 0.0))) / Court.G, 0.0, 1.2) if b.pos.y > 1.0 else 0.25
		var at := Court.flat(b.pos + b.vel * fly).clamp(Vector2(-8.5, -2.3), Vector2(8.5, 10.9))
		ai.steer(p, it, _round(p.pos, at), true, 0.05); return
	if me.pos.y < 3.0 and absf(me.pos.x) > 2.5: side = -signf(me.pos.x)          # not in the corner he shoots from
	ai.steer(p, it, _round(p.pos, Vector2(4.6 * side, -2.1)), false, 0.3)

## The post of the hoop is in the way behind the board: he goes round it in front.
func _round(from: Vector2, to: Vector2) -> Vector2:
	if from.x * to.x >= 0.0: return to
	var z := lerpf(from.y, to.y, from.x / (from.x - to.x)); return Vector2(-0.15 * signf(from.x), 0.7) if z < 0.4 else to
