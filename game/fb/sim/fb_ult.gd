class_name FbUlt
extends RefCounted
## Signature moves: everybody has one of his own, good for six seconds, paid with a full bar. The bar fills with good play (a man beaten, a ball won, a pass that arrives, a shot on goal), not by waiting.
## A signature move makes one thing he is good at much better. It never decides alone: a phantom can still be tackled, a bent shot can still be blocked.
## phantom: his moves fool more men and for longer, and he can do one after the other.  bend: his shots go where he wants and curl round the man in the way.  iron: wins the ball, nobody pushes him over.
## sky: fresh legs, volleys and headers are clean and hard.  tide: his passes are true and quick, and are read late; with nobody to pass to it is his next shot (KI-100).  quake: a shot nobody stands in the way of twice.
## CR-226. Three are for the side without the ball and can only be started then, so that who defends well has his moment too. Each has an answer (foe.* in fb_text.gd).
## shadow: no move fools her, she keeps up and wins more tackles: pass early.  net: she sees a pass at once, gets to it and holds it, and her block is wider: run with it yourself.  gate: he stands as broad as a gate, who runs into him stops and loses the ball, nothing goes between his legs; but he is slow: round him, or a pass.
## still: who is close to him lags, and his next shot is true and seen late, once: get the ball off him before, a body in the line still stops it.  comet: the whole side runs faster and does not tire: drop back and stand in the way.  glide: a tall man as quick as a winger, at both ends: with the ball at his foot he is no better than before.
const LAST := 360                            # ticks
const A := FbPlayer.Act

static func on(p: FbPlayer, kind: String) -> bool: return p.ult > 0 and p.data.fb.ult == kind
## What each of them is good at comes along more or less often in a match: a dribbler beats men all the time, a cannon shoots three times. Measured so that every bar gets full about as often as the others.
const FILL := {"phantom": 1.25, "bend": 1.75, "iron": 1.25, "sky": 1.30, "tide": 2.00, "quake": 2.10, "shadow": 1.25, "net": 1.35, "gate": 1.35, "still": 1.80, "comet": 1.40, "glide": 1.45}          # the six of CR-226 are set after those that are like them, not measured
static func gain(p: FbPlayer, n: float) -> void: if p.ult <= 0: p.energy = minf(p.energy + n * float(FILL.get(p.data.fb.ult, 1.35)), 100.0)
static func ready(p: FbPlayer) -> bool: return p.energy >= 100.0 and p.ult <= 0 and p.out <= 0 and not p.act in [A.FALL, A.GETUP]

## Which side it is for: "def" without the ball, "off" with it; the others whenever he likes.
const SIDE := {"shadow": "def", "net": "def", "gate": "def", "still": "off", "comet": "off"}
static func side(p: FbPlayer) -> String: return SIDE.get(p.data.fb.ult, "any")
## Whose ball it is: of him who has it, or passed it, or touched it last. -1 before anybody has.
static func whose(m: FbSim) -> int: return m.players[m.owner].team if m.owner >= 0 else m.players[m.passing.by].team if not m.passing.is_empty() else m.players[m.last_touch].team if m.last_touch >= 0 else -1
## Is it any use now? While the wrong side has the ball the bar stays full and waits.
static func fits(m: FbSim, p: FbPlayer) -> bool: var s := side(p); return s == "any" or whose(m) == (p.team if s == "off" else 1 - p.team)
static func buttons(m: FbSim, p: FbPlayer) -> void:
	if not p.it.ult or p.prev_ult or not ready(p): return
	if not fits(m, p): m.emit("NOT_NOW", p.id, {"side": side(p)}); return
	p.energy = 0.0; p.ult = LAST; var k: String = p.data.fb.ult
	if k == "sky": p.stamina = 1.0
	if k == "tide": for q in m.players: if q.team == p.team: q.stamina = minf(q.stamina + 0.3, 1.0)
	if k == "comet": for q in m.players: if q.team == p.team: q.rush = LAST; q.stamina = minf(q.stamina + 0.5, 1.0)
	if k == "still": for q in m.players: if q.team != p.team and q.pos.distance_to(p.pos) < NEAR: q.slow = maxi(q.slow, LAG); q.aware = maxi(q.aware, m.tick + LAG / 2)
	m.emit("ULT", p.id, {"kind": k})

# ---- what it changes ----
const NEAR := 3.2                            # m: who lags when his clock stands still
const LAG := 40                              # ticks
## Top speed, push and turn of his legs, against his own. They are multiplied in once, when it begins, and taken out when it ends: everything that asks how fast he is, the computer too, then knows it.
const LEGS := {"shadow": Vector3(1.06, 1.12, 1.15), "net": Vector3(1.0, 1.35, 1.20), "gate": Vector3(0.88, 1.0, 1.0), "glide": Vector3(1.16, 1.28, 1.25)}
const RUSH := Vector3(1.10, 1.08, 1.0)
static func legs(p: FbPlayer) -> void:
	var f: Vector3 = LEGS.get(p.data.fb.ult, Vector3.ONE) if p.ult > 0 else Vector3.ONE; if p.rush > 0: f *= RUSH
	if f != p.quick: p.vmax *= f.x / p.quick.x; p.acc *= f.y / p.quick.y; p.cut *= f.z / p.quick.z; p.quick = f
## Who runs into the gate stops, and the ball is no longer his.
static func stops(m: FbSim, g: FbPlayer, o: FbPlayer) -> void:
	if not on(g, "gate") or g.team == o.team or o.slow > 12 or g.act in [A.FALL, A.GETUP]: return
	o.slow = 36; o.boost = 0; o.zip = 0
	if m.owner == o.id: FbDuel.lost(o); m.owner = -1; o.lock = m.tick + 24; m.loose(o, 0)          # the ball he had pushed past him already is anybody's
	m.emit("STOPPED", g.id, {"on": o.id})
static func broad(a: FbPlayer, b: FbPlayer) -> float: return 0.20 if a.team != b.team and (on(a, "gate") or on(b, "gate")) else 0.0          # m: he stands with his arms and legs wide
static func shut(p: FbPlayer) -> bool: return on(p, "gate") or on(p, "shadow")          # nothing goes between his legs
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
	if on(p, "bend") or on(p, "still"): return 0.40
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
static func past(p: FbPlayer) -> float: return 0.55 if on(p, "quake") else (0.35 if on(p, "bend") else (0.20 if on(p, "still") else 0.0))
## In a tackle: for the man who goes in, against the man who has it.
static func tackle(p: FbPlayer, o: FbPlayer) -> float: return (0.30 if on(p, "iron") else (0.20 if on(p, "shadow") else 0.0)) - (0.25 if on(o, "iron") else 0.0) - (0.12 if on(o, "phantom") else 0.0)
static func weight(p: FbPlayer) -> float: return 1.7 if on(p, "iron") else (2.4 if on(p, "gate") else 1.0)
static func firm(p: FbPlayer) -> bool: return on(p, "iron") or on(p, "gate")
## A quake shot hits a man: he goes down on one knee and the ball goes on, slower and not quite straight.
static func through(m: FbSim, p: FbPlayer, v: float) -> void:
	if m.shot.is_empty() or v < 7.0 or not on(m.players[m.shot.by], "quake") or m.players[m.shot.by].team == p.team or firm(p): return
	var d: Vector3 = m.shot.get("dir", Vector3.ZERO); if d.length() < 1.0: return
	FbDuel.stumble(m, p); p.lock = m.tick + 14; m.ball.vel = (d.normalized() * v * m.rng.randf_range(0.40, 0.65)).rotated(Vector3.UP, m.rng.randfn() * 0.17); m.fresh()
