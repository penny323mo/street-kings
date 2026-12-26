class_name Ult
## Energy and the six signature moves (CR-020 §4). The same rules for the player and the computer; no basket is ever worth more.
const Act = PlayerSim.Act
const FULL := 100.0
const TICKS := {"phantom": 360, "rain": 480, "bull": 360, "sky": 480, "gift": 480, "quake": 360}
const QUAKE_R := 2.8

static func kind(p: PlayerSim) -> String: return p.data.get("ult", "phantom")
static func on(p: PlayerSim, k: String) -> bool: return p.ult > 0 and kind(p) == k
static func unstoppable(p: PlayerSim) -> bool: return p.ult > 0 and (kind(p) in ["bull", "quake"] or kind(p) == "sky" and p.act == Act.DUNK)

static func gain(m: MatchSim, p: PlayerSim, v: float) -> void:
	if p.ult > 0 or p.energy >= FULL: return
	p.energy = minf(FULL, p.energy + v * (Hype.ENERGY if m.fire[p.team] > 0 else 1.0))
	if p.energy >= FULL: m.emit("ENERGY_FULL", p.id)

static func ready(m: MatchSim, p: PlayerSim) -> bool: return p.energy >= FULL and p.ult == 0 and m.owner == p.id and m.phase == MatchSim.Phase.LIVE and not p.air
static func fire(m: MatchSim, p: PlayerSim) -> void:
	if p.energy < FULL: Moves.reject(m, p, "ENERGY"); return
	if not ready(m, p): Moves.reject(m, p, "NO_BALL"); return
	var k := kind(p); p.energy = 0.0; p.ult = TICKS[k]; p.stamina = maxf(p.stamina, 60.0)
	m.emit("ULT", p.id, {"kind": k})
	if k == "gift" and m.n < 2: p.mark = TICKS[k]; m.emit("MARKED", p.id, {"by": p.id})          # nobody to give it to: he keeps it for his own next shot (KI-98)
	if k == "quake":
		for o in m.opp_team(p.team): if not o.air and o.pos.distance_to(p.pos) < QUAKE_R: stagger(o)
static func stagger(o: PlayerSim) -> void:
	if o.act in [Act.STUMBLE, Act.FALL]: return
	o.start(Act.STUMBLE); o.slow = maxi(o.slow, 24); o.vel *= 0.3
static func end(m: MatchSim, p: PlayerSim) -> void:
	if p.ult > 0: p.ult = 0; m.emit("ULT_END", p.id)
static func tick(m: MatchSim) -> void:
	for p in m.players:
		if p.mark > 0: p.mark -= 1
		if p.ult > 0: p.ult -= 1; if p.ult == 0: m.emit("ULT_END", p.id)
