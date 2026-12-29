class_name Advice
## Which button is worth pressing now (CR-087 FS-05). It looks only at what the player can see as well, and it changes nothing: the button is lit, that is all.
## t: what the buttons mean at this moment. "" = nothing stands out.
static func best(s: MatchSim, me: PlayerSim, t: TouchControls) -> String:
	if s.phase != MatchSim.Phase.LIVE or me.act in [PlayerSim.Act.FALL, PlayerSim.Act.STUMBLE]: return ""
	match t.mode:
		"ball":
			if t.finish in ["layup", "dunk", "clutch"]: return "shoot"
			if t.oop: return "pass"
			if not s.cleared: return ""
			var now := UltNow.best(s, me); if now != "": return now          # his signature move runs: the button that uses it (CR-125)
			if me.act == PlayerSim.Act.SHOT or s.use_shot_clock and s.shot_clock < 2.0: return "shoot"
			var near := room(s, me); var three := Court.is_three(me.pos); var hand: float = me.data.three if three else me.data.mid
			if near > 1.7 and hand >= (64.0 if three else 58.0) and me.pos.length() < 7.8: return "shoot"
			if near < 1.6 and not t.solo and not t.court:
				for o in s.players: if o.team == me.team and o.id != me.id and room(s, o) > 2.2 and o.pos.length() < maxf(me.pos.length(), 7.2): return "pass"
			return "skill" if near < 1.5 else ""
		"def":
			if s.owner < 0: return "skill"
			var h := s.players[s.owner]; var d := h.pos.distance_to(me.pos)
			if d < 2.3 and h.act in [PlayerSim.Act.SHOT, PlayerSim.Act.LAYUP, PlayerSim.Act.DUNK]: return "shoot"
			if d < 1.5 and s.bstate == MatchSim.B.DRIBBLE and (Court.flat(s.ball.pos) - h.pos).dot(me.pos - h.pos) > 0.05 * d and Court.flat(s.ball.pos).distance_to(me.pos) < 1.0: return "pass"
			return "skill"          # held, it keeps him with his man, near the ball or far from it
		"loose":
			if t.put: return "shoot"
			var b := s.ball.pos; var d := Court.flat(b).distance_to(me.pos)
			if s.bstate == MatchSim.B.REBOUND and b.y > 1.6 and d < 4.5: return "shoot"          # it runs there and waits for the moment by itself (CR-237)
			if b.y > 2.0 and s.ball.vel.y < 0.0 and d < 2.2: return "shoot"
			return "sprint" if b.y < 1.6 and d > 1.0 else "skill"
		"mate": return "pass" if room(s, me) > (1.4 if t.look.shown == "pass" else 2.0) else ""
	return ""
## Metres to the nearest opponent.
static func room(s: MatchSim, p: PlayerSim) -> float:
	var d := 99.0
	for o in s.players: if o.team != p.team: d = minf(d, o.pos.distance_to(p.pos))
	return d
