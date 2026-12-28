class_name Guard
## The fan in front of a man with the ball (CR-222): from him towards the ring. Who stands in it is in his way: the hands go up by themselves, the shot is worth less, a drive runs into him. Beside it and behind it he hardly counts.
## The picture on the floor (MatchView) and the rules read the same numbers here, so what one sees is what counts.
const Act = PlayerSim.Act
const HALF := 0.72                          # rad to either side, 41 degrees: as far as a hand in front still counts in full
const FAR := 1.95                           # m
const SOFT_A := 0.30; const SOFT_R := 0.35  # rad, m: how it ends
const SET_T := 18                           # ticks on his feet, facing him: from here on he was there first (FIBA 33.3)
const SET_V := 0.9                          # m/s that still counts as standing
const SEMI := 1.25                          # m: under the ring nobody is charged (FIBA 33.10)
const STOP_V := 3.0                         # m/s into a set man that stops a drive
const STOP_GAP := 60                        # ticks
const PAY := 6.0; const PAY_CHARGE := 20.0  # energy

## 0..1: how well o stands in the way of p.
static func fan(p: PlayerSim, o: PlayerSim) -> float: return at(p.pos, o.pos)
static func at(ball: Vector2, o: Vector2) -> float:
	var d := o - ball; var l := d.length(); if l < 0.05: return 1.0
	var a := absf(d.angle_to(Court.HOOP - ball))
	return clampf(1.0 - (a - HALF) / SOFT_A, 0.0, 1.0) * clampf(1.0 - (l - FAR) / SOFT_R, 0.0, 1.0)
## What standing in front adds against a shot. Nothing against a hook: the shoulder and the hip are between the man and the ball, that is what the shot is for (CR-227).
static func front(p: PlayerSim, o: PlayerSim, st: String) -> float: return 0.0 if st == "hook" else fan(p, o)
static func fit(o: PlayerSim) -> bool: return not o.act in [Act.STUMBLE, Act.FALL]
## The best of the others, 0..1.
static func best(m: MatchSim, p: PlayerSim) -> float:
	var b := 0.0; for o in m.opp_team(p.team): if fit(o): b = maxf(b, fan(p, o))
	return b

## Every tick, for every man without the ball in defence: how long he has been standing there.
static func stand(p: PlayerSim) -> void: p.set_t = mini(p.set_t + 1, 999) if p.stance and not p.air and p.vel.length() < SET_V else 0
static func set_(o: PlayerSim) -> bool: return o.set_t >= SET_T
## Somebody shoots right in front of him: his hands go up, whether his thumb is on GUARD or not.
static func reaches(m: MatchSim, p: PlayerSim) -> bool:
	if m.owner < 0 or p.act != Act.NONE: return false
	var h := m.players[m.owner]; return h.team != p.team and h.act in [Act.SHOT, Act.LAYUP] and fan(h, p) > 0.6

## A shoulder into a man who was there first and stands still is a foul of the attack. Not under the ring, and not in a signature move: those are out of the comic.
static func charged(m: MatchSim, p: PlayerSim, o: PlayerSim) -> bool:
	return m.owner == p.id and not Ult.wild(p) and not m.practice and set_(o) and fan(p, o) > 0.6 and o.pos.length() > SEMI
static func charge(m: MatchSim, p: PlayerSim, o: PlayerSim) -> void:
	Ult.gain(m, o, PAY_CHARGE); Hype.add(m, o, "steal"); m.charge(p, o)

## A drive runs into a man who is set: it stops there.
static func stop(m: MatchSim, p: PlayerSim, o: PlayerSim, v: float) -> void:
	var iron := Ult.on(o, "gate")          # nobody runs through the gate, not even the bull
	if v < (STOP_V * 0.6 if iron else STOP_V) or m.owner != p.id or p.air or not iron and (Ult.wild(p) or p.act == Act.BULL or not o.stance) or fan(p, o) < 0.6 or m.tick - o.stopped < STOP_GAP: return
	o.stopped = m.tick; p.halted = m.tick; p.slow = maxi(p.slow, 12); p.balance = maxf(0.0, p.balance - 0.25); Ult.gain(m, o, PAY); m.emit("STOPPED", o.id, {"on": p.id, "v": v})
