class_name Hype
## Momentum (CR-028 G1) and the street rules of a quick match (CR-028 G2).
## Stylish play fills the bar of a team; the same thing again is worth half of what it was. A full bar sets the court on fire for twelve seconds: the team gets its breath and its energy back faster.
## It never touches a shot, a pass or a steal, so it cannot decide a match by itself.
const Act = PlayerSim.Act
const FULL := 100.0
const TICKS := 720                          # live ticks on fire
const LAST := 6                             # so many plays back a repeat is noticed
const ENERGY := 1.5                         # on fire: energy counts so much more
const BREATH := 5.0                         # and so much stamina a second comes back on top
## What a play is worth to the crowd.
const WORTH := {"oop": 34.0, "putdunk": 28.0, "bigdunk": 26.0, "dunk": 18.0, "tip": 14.0, "hook": 16.0, "fancy": 14.0, "three": 14.0, "basket": 6.0, "feed": 12.0, "assist": 5.0, "pin": 26.0, "grab": 24.0, "swat": 20.0, "steal": 13.0, "ankles": 22.0, "fooled": 10.0, "chain": 6.0}
const BIG := ["windmill", "tomahawk", "spin360", "reverse"]
const FANCY := ["reverse", "spin", "scoop", "finger"]
const COSTS := 12.0                         # a ball given away

static func add(m: MatchSim, p: PlayerSim, k: String) -> void:
	if m.practice or m.phase == MatchSim.Phase.OVER: return
	if k in ["ankles", "fooled"]: trick(m, p, k)
	var t := p.team; var again: int = m.recent[t].count(k); m.recent[t].append(k)
	if m.recent[t].size() > LAST: m.recent[t].pop_front()
	if m.fire[t] > 0: return
	m.hype[t] = minf(FULL, m.hype[t] + float(WORTH[k]) * pow(0.5, again))
	if m.hype[t] >= FULL: m.hype[t] = 0.0; m.fire[t] = TICKS; m.emit("FIRE", p.id, {"team": t})
## Was this basket a shot from outside the arc? Its points alone do not say so on every day.
static func is_three(e: Dictionary) -> bool: return e.get("three", e.get("pts", 2) >= 3)
static func lost(m: MatchSim, team: int) -> void: m.hype[team] = maxf(0.0, m.hype[team] - COSTS)
static func tick(m: MatchSim) -> void:
	if m.tricks_of != m.offense: m.tricks_of = m.offense; m.tricks = []          # the others attack
	for t in 2:
		if m.fire[t] <= 0: continue
		m.fire[t] -= 1
		for p in m.players: if p.team == t: p.stamina = minf(100.0, p.stamina + BREATH * Court.TICK)
		if m.fire[t] == 0: m.emit("FIRE_END", -1, {"team": t})

## The name of a basket for the crowd, out of what BallPlay knows about the shot.
static func name_of(s: Dictionary) -> String:
	if s.get("oop", false): return "oop"
	if s.kind == Act.DUNK: return "putdunk" if s.get("put", false) else ("bigdunk" if s.get("st", "") in BIG else "dunk")
	if s.get("put", false): return "tip"
	if s.kind == Act.LAYUP: return "hook" if s.get("st", "") == "hook" else ("fancy" if s.get("st", "") in FANCY or s.get("clutch", false) else "basket")
	return "three" if s.pts == 3 else "basket"

# ---------------------------------------------------------------- street rules
## bank: tricks put points by, a basket brings them in; when the others score first they are gone, and a block or a steal takes them over (CR-240).
## share: everybody of a side who scores gets his light, and with the last one three points come on top (CR-241).
## "" is the ordinary game. flash: a stylish basket is worth one more. long: four points from outside the arc. paint: three points for a lay-up or a dunk. lock: a block or a steal is worth a point.
const HOUSE := ["", "flash", "long", "paint", "lock", "bank", "share"]
const PUTS := {"ankles": 2, "fooled": 1, "combo": 1, "pass": 1}          # what a trick puts by: also the second and third move of a combination, and a ball caught that came behind the back or without a look
const TIMES := {"combo": 2, "pass": 1}       # so often in one attack: nobody gets rich by dancing on the spot
const ALL := 3                              # share: what the last one of a side brings on top, with two of them or three
const MOST := 5                             # that much can lie there: from then on only a basket is of use
const STYLISH := ["oop", "putdunk", "bigdunk", "hook", "fancy"]
const BROKEN := 150                         # so many ticks after the ankles of a defender went, a basket is still a stylish one

## Points of a basket under the rule of the day, without a foul.
static func points(m: MatchSim, s: Dictionary) -> int:
	var v := base(m, s.pts == 3, s.kind in [Act.LAYUP, Act.DUNK])          # pts of a shot: where it was taken from
	return v + (1 if m.house == "flash" and stylish(m, s) else 0)
static func base(m: MatchSim, three: bool, rim: bool) -> int:
	if three: return 4 if m.house == "long" else 3
	return 3 if rim and m.house == "paint" else 2
## What a player may expect of a basket: on style day about four of ten finishes at the rim are stylish ones.
static func likely(m: MatchSim, three: bool, rim: bool, p: PlayerSim = null) -> float: return base(m, three, rim) + (0.4 if rim and m.house == "flash" else 0.0) + (pull(m, p) if p != null else 0.0)
## +1 when the rule pulls the play outside, -1 when it pulls it to the ring.
static func lean(m: MatchSim) -> float: return 1.0 if m.house == "long" else -1.0 if m.house == "paint" else 0.0
## A bar that is told what a basket was. In the order of BallPlay._count.
static func basket(m: MatchSim, s: Dictionary) -> void:
	add(m, m.players[s.by], name_of(s))
	if s.get("assist", -1) >= 0: var f := m.players[s.assist]; add(m, f, "feed" if f.last_pass in ["behind", "nolook"] else "assist")
static func stylish(m: MatchSim, s: Dictionary) -> bool: return name_of(s) in STYLISH or m.tick - int(m.broke.get(s.by, -9999)) < BROKEN or s.get("assist", -1) >= 0 and m.players[s.assist].last_pass in ["behind", "nolook"]
static func trick(m: MatchSim, p: PlayerSim, k: String) -> void:
	if m.house != "bank" or m.practice or m.phase != MatchSim.Phase.LIVE or m.tricks.count(k) >= int(TIMES.get(k, 99)): return
	m.tricks.append(k); _put(m, p, mini(PUTS[k], MOST - int(m.bank[p.team])), k)
static func _put(m: MatchSim, p: PlayerSim, n: int, of: String) -> void:
	if n > 0: m.bank[p.team] += n; m.emit("BANK", p.id, {"team": p.team, "add": n, "n": m.bank[p.team], "of": of})
## A basket of this side: what lay by comes on top, and both start again from nothing.
static func cash(m: MatchSim, team: int) -> int: var n: int = m.bank[team]; m.bank = [0, 0]; m.tricks = []; return n
## Everybody has to score: is this one still without his light?
static func dark(m: MatchSim, p: PlayerSim) -> bool: return m.house == "share" and m.n > 1 and not m.practice and not p.id in m.lit[p.team]
## A basket of this one. The points that come on top when he was the last. Then all begin again.
static func light(m: MatchSim, p: PlayerSim) -> int:
	if not dark(m, p): return 0
	m.lit[p.team].append(p.id)
	if m.lit[p.team].size() < m.n: return 0
	m.lit[p.team] = []; return ALL
## How much more a basket of his is worth to the side: most for the last one, nothing while all are the same. The next basket ends a golden overtime: then it is worth nothing.
static func pull(m: MatchSim, p: PlayerSim) -> float:
	if not dark(m, p) or m.lit[p.team].is_empty() or m.overtime and m.over_kind != "four": return 0.0
	return 1.5 if last(m, p) else 0.6
static func last(m: MatchSim, p: PlayerSim) -> bool: return dark(m, p) and m.lit[p.team].size() == m.n - 1
## A point for a stop on defence day; when it decides the match, `decided` ends it after everybody has moved.
static func stop(m: MatchSim, p: PlayerSim) -> void:
	if m.house == "bank" and not m.practice and m.phase == MatchSim.Phase.LIVE: var n := mini(int(m.bank[1 - p.team]), MOST - int(m.bank[p.team])); m.bank[1 - p.team] = 0; _put(m, p, n, "stop")
	if m.house != "lock" or m.practice or m.phase != MatchSim.Phase.LIVE: return
	m.score[p.team] += 1; m.stats[p.id].pts += 1; m.emit("STOP_POINT", p.id, {"team": p.team}); m.call_point()
static func decided(m: MatchSim) -> void:
	if m.house != "lock" or m.phase != MatchSim.Phase.LIVE: return
	for t in 2:
		var why := m.decided_by(t); if why != "": m.finish(why); return
