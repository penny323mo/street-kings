class_name Ult
## Energy and the twelve signature moves (CR-020 §4, CR-226). The same rules for the player and the computer; no basket is ever worth more.
## Six need the ball. Three are for defence, and one serves both ways: whoever defends well has his moment too. Every one has an answer (foe.* in text.gd).
## shadow: moves do not shake her, steals land more often: pass it on. net: passes near her are hers, blocks reach further: keep it and go. gate: nobody runs through him, boards come to him: shoot from outside.
## still: those beside him lag and his next jump shot cannot be blocked: stay in front, it is still harder with a hand up. comet: the whole side runs, lay-ups are bothered less: a man who stands in the way stops it. glide: a centre as quick as a guard: he falls for a fake as before.
const Act = PlayerSim.Act
const FULL := 100.0
const TICKS := {"phantom": 360, "rain": 480, "bull": 360, "sky": 480, "gift": 480, "quake": 360, "shadow": 360, "still": 480, "net": 360, "gate": 480, "comet": 360, "glide": 360}
const SIDE := {"shadow": "def", "net": "def", "gate": "def", "glide": "any"}          # the others need the ball
const NEAR := 3.2                            # m: who lags when time stands still
const LAG := 40                              # ticks
const QUAKE_R := 2.8

static func kind(p: PlayerSim) -> String: return p.data.get("ult", "phantom")
static func on(p: PlayerSim, k: String) -> bool: return p.ult > 0 and kind(p) == k
static func side(p: PlayerSim) -> String: return SIDE.get(kind(p), "off")
static func unstoppable(p: PlayerSim) -> bool: return p.ult > 0 and (kind(p) in ["bull", "quake"] or kind(p) == "sky" and p.act == Act.DUNK or kind(p) == "still" and p.act == Act.SHOT)
## Out of the comic: neither stopped by a man who stands there nor whistled for it. The runs of comet and glide are ordinary runs, only faster.
static func wild(p: PlayerSim) -> bool: return p.ult > 0 and not kind(p) in ["still", "comet", "glide", "shadow", "net", "gate"]

static func gain(m: MatchSim, p: PlayerSim, v: float) -> void:
	if p.ult > 0 or p.energy >= FULL: return
	p.energy = minf(FULL, p.energy + v * (Hype.ENERGY if m.fire[p.team] > 0 else 1.0))
	if p.energy >= FULL: m.emit("ENERGY_FULL", p.id)

static func ready(m: MatchSim, p: PlayerSim) -> bool:
	if p.energy < FULL or p.ult > 0 or m.phase != MatchSim.Phase.LIVE or p.air: return false
	var s := side(p); if s == "off" or m.practice and m.owner == p.id: return m.owner == p.id          # on the practice court nobody attacks: there a move for defence can be tried with the ball, or the training would never end (CR-226)
	return m.owner >= 0 and not p.act in [Act.STUMBLE, Act.FALL] and (s == "any" or m.players[m.owner].team != p.team)
static func fire(m: MatchSim, p: PlayerSim) -> void:
	if p.energy < FULL: Moves.reject(m, p, "ENERGY"); return
	if not ready(m, p):
		if side(p) == "def": Moves.reject(m, p, "THEIR_BALL")
		else: Moves.reject(m, p, "NO_BALL")
		return
	var k := kind(p); p.energy = 0.0; p.ult = TICKS[k]; p.stamina = maxf(p.stamina, 60.0)
	m.emit("ULT", p.id, {"kind": k})
	if k == "gift" and m.n < 2: p.mark = TICKS[k]; m.emit("MARKED", p.id, {"by": p.id})          # nobody to give it to: he keeps it for his own next shot (KI-98)
	if k == "quake":
		for o in m.opp_team(p.team): if not o.air and o.pos.distance_to(p.pos) < QUAKE_R: stagger(o)
	if k == "comet": for q in [p] + m.mates(p): q.rush = TICKS[k]; q.stamina = maxf(q.stamina, 60.0)
	if k == "still": for o in m.opp_team(p.team): if not o.air and o.pos.distance_to(p.pos) < NEAR: o.slow = maxi(o.slow, LAG)
static func stagger(o: PlayerSim) -> void:
	if o.act in [Act.STUMBLE, Act.FALL]: return
	o.start(Act.STUMBLE); o.slow = maxi(o.slow, 24); o.vel *= 0.3
static func end(m: MatchSim, p: PlayerSim) -> void:
	if p.ult > 0: p.ult = 0; m.emit("ULT_END", p.id)
static func tick(m: MatchSim) -> void:
	for p in m.players:
		if p.mark > 0: p.mark -= 1
		if p.rush > 0: p.rush -= 1
		if p.ult > 0: p.ult -= 1; if p.ult == 0: m.emit("ULT_END", p.id)
