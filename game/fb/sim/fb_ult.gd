class_name FbUlt
extends RefCounted
## Signature moves: everybody has one of his own, good for six seconds, paid with a full bar. The bar fills with good play (a man beaten, a ball won, a pass that arrives, a shot on goal), not by waiting.
## A signature move makes one thing he is good at much better. It never decides alone: a phantom can still be tackled, a bent shot can still be blocked.
## phantom: his moves fool more men and for longer, and he can do one after the other.  bend: his shots go where he wants and curl round the man in the way.  iron: wins the ball, nobody pushes him over.
## sky: fresh legs, volleys and headers are clean and hard.  tide: his passes are true and quick, and are read late; with nobody to pass to it is his next shot (KI-100).  quake: a shot nobody stands in the way of twice.
const LAST := 360                            # ticks
const A := FbPlayer.Act

static func on(p: FbPlayer, kind: String) -> bool: return p.ult > 0 and p.data.fb.ult == kind
## What each of them is good at comes along more or less often in a match: a dribbler beats men all the time, a cannon shoots three times. Measured so that every bar gets full about as often as the others.
const FILL := {"phantom": 1.25, "bend": 1.75, "iron": 1.25, "sky": 1.30, "tide": 2.00, "quake": 2.10}
static func gain(p: FbPlayer, n: float) -> void: if p.ult <= 0: p.energy = minf(p.energy + n * float(FILL.get(p.data.fb.ult, 1.35)), 100.0)
static func ready(p: FbPlayer) -> bool: return p.energy >= 100.0 and p.ult <= 0 and p.out <= 0 and not p.act in [A.FALL, A.GETUP]

static func buttons(m: FbSim, p: FbPlayer) -> void:
	if not p.it.ult or p.prev_ult or not ready(p): return
	p.energy = 0.0; p.ult = LAST; var k: String = p.data.fb.ult
	if k == "sky": p.stamina = 1.0
	if k == "tide": for q in m.players: if q.team == p.team: q.stamina = minf(q.stamina + 0.3, 1.0)
	m.emit("ULT", p.id, {"kind": k})

# ---- what it changes ----
static func pace(p: FbPlayer) -> float: return 1.08 if on(p, "phantom") else (1.06 if on(p, "sky") else 1.0)
## The tide of a man who has no team-mate in this match (KI-100): a full bar must never buy nothing, so his next shot gets what his pass would have had. It strays as little and is read as late, once.
static func alone(m: FbSim, p: FbPlayer) -> bool: return not m.players.any(func(q: FbPlayer) -> bool: return q.team == p.team and q != p)
static func lone(m: FbSim, p: FbPlayer) -> bool: return on(p, "tide") and alone(m, p)
static func late(m: FbSim, p: FbPlayer) -> void: for q in m.players: if q.team != p.team: q.aware += 8          # nobody sees it coming
## That shot has used it up. The last ticks are only for the eye: his foot is busy for longer.
static func spend(m: FbSim, p: FbPlayer) -> void: late(m, p); p.ult = mini(p.ult, 12)
## How much his kicks stray, against the ordinary.
static func stray(p: FbPlayer, act: int, lone_ := false) -> float:
	if act == A.PASS or lone_: return 0.3 if on(p, "tide") else 1.0
	if on(p, "bend"): return 0.40
	if on(p, "quake"): return 0.80
	return 0.45 if on(p, "sky") and act in [A.VOLLEY, A.HEADER, A.BICYCLE] else 1.0
static func force(p: FbPlayer, act: int) -> float:
	if act == A.PASS: return 1.10 if on(p, "tide") else 1.0
	return 1.22 if on(p, "quake") else (1.15 if on(p, "sky") and act in [A.VOLLEY, A.HEADER, A.BICYCLE] else 1.0)
## The curl of a bent shot nobody asked a side for: away from the man who stands in the way, and back in behind him.
static func curl(m: FbSim, p: FbPlayer, from: Vector2, d: Vector2, asked: float) -> float:
	if not on(p, "bend") or absf(asked) > 0.1: return asked
	var best := 6.0; var out := 1.0 if p.foot < 0 else -1.0
	for o in m.players:
		if o.team == p.team or o.out > 0: continue
		var e := o.pos - from; var along := e.dot(d); var side := d.cross(e)
		if along > 0.5 and along < best and absf(side) < 1.2: best = along; out = 1.0 if side >= 0.0 else -1.0
	return out
## 0..1: how little a man in the way of his shot matters now; so much the AI knows about it.
static func past(p: FbPlayer) -> float: return 0.55 if on(p, "quake") else (0.35 if on(p, "bend") else 0.0)
## In a tackle: for the man who goes in, against the man who has it.
static func tackle(p: FbPlayer, o: FbPlayer) -> float: return (0.30 if on(p, "iron") else 0.0) - (0.25 if on(o, "iron") else 0.0) - (0.12 if on(o, "phantom") else 0.0)
static func weight(p: FbPlayer) -> float: return 1.7 if on(p, "iron") else 1.0
static func firm(p: FbPlayer) -> bool: return on(p, "iron")
## A quake shot hits a man: he goes down on one knee and the ball goes on, slower and not quite straight.
static func through(m: FbSim, p: FbPlayer, v: float) -> void:
	if m.shot.is_empty() or v < 7.0 or not on(m.players[m.shot.by], "quake") or m.players[m.shot.by].team == p.team or firm(p): return
	var d: Vector3 = m.shot.get("dir", Vector3.ZERO); if d.length() < 1.0: return
	FbDuel.stumble(m, p); p.lock = m.tick + 14; m.ball.vel = (d.normalized() * v * m.rng.randf_range(0.40, 0.65)).rotated(Vector3.UP, m.rng.randfn() * 0.17); m.fresh()
