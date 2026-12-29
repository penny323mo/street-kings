class_name FbHold
extends RefCounted
## Hold the pitch (CR-206): two goals and the losers go off, whoever wins stays and meets the next team. The steps in which it becomes harder are those of basketball
## (Career.hold_level, hold_boost). Six people make two teams, so it is not other faces that come but another way of playing, and how to meet it is said before.
const TIME := 120.0; const TARGET := 2
const CARDS := [
	{"id": "dash", "k": {"pace": 6, "accel": 6}}, {"id": "boot", "k": {"shooting": 7, "finishing": 7}}, {"id": "lock", "k": {"tackling": 7, "interception": 7}},
	{"id": "tricks", "k": {"dribbling": 7, "technique": 7}}, {"id": "eye", "k": {"passing": 7, "vision": 7}}, {"id": "body", "k": {"strength": 8, "balance": 8}}, {"id": "touch", "k": {"control": 8, "weak_foot": 8}}]
## ai: added to what each of them likes anyway (FbRoster, -1 to 1), and two things only a whole team does: far, it shoots on sight; break, all of them run when they win the ball; keys: what makes a man of such a team dangerous.
const STYLES := [
	{"id": "press", "ai": {"press": 0.6, "run": 0.1, "hunt": 1.0}, "keys": ["tackling", "interception"]}, {"id": "shots", "ai": {"shoot": 0.6, "far": 1.0, "pass": -0.1}, "keys": ["shooting", "finishing"]},
	{"id": "passes", "ai": {"pass": 0.6, "dribble": -0.3, "keep": 1.0}, "keys": ["passing"]}, {"id": "tricks", "ai": {"dribble": 0.6, "pass": -0.2}, "keys": ["dribbling", "technique"]}, {"id": "rush", "ai": {"run": 0.6, "break": 1.0, "press": 0.1}, "keys": ["pace"]}]

static func is_run(r: Dictionary) -> bool: return r.get("sport", "") == "football"
static func is_card(id: String) -> bool: return CARDS.any(func(c: Dictionary) -> bool: return c.id == id)
static func best() -> int: return int(FbCareer.d().hold.best)
static func new_run(me: String, mates: Array, pitch: String) -> Dictionary: return {"sport": "football", "streak": 0, "me": me, "mates": mates, "cards": [], "seed": randi(), "pitch": pitch}
## Every way of playing once before one comes again.
static func style(r: Dictionary) -> Dictionary:
	var n := STYLES.size(); var rng := RandomNumberGenerator.new(); rng.seed = int(r.seed) + 41 * (int(r.streak) / n); var l := STYLES.duplicate()
	for i in range(n - 1, 0, -1): var j := rng.randi() % (i + 1); var t: Dictionary = l[i]; l[i] = l[j]; l[j] = t
	return l[int(r.streak) % n]
static func run_match(r: Dictionary) -> Dictionary:
	var rng := RandomNumberGenerator.new(); rng.seed = int(r.seed) + int(r.streak) * 977; var lv := Career.hold_level(int(r.streak))
	return {"sport": "football", "kind": "hold", "run": r, "home": [r.me] + r.mates, "away": Career.next_team(r, rng), "level": lv, "mate_level": clampi(lv + 1, 2, 3), "boost": Career.hold_boost(int(r.streak)), "style": style(r).id, "pitch": r.pitch, "time": TIME, "target": TARGET}
## One of my own, with the cards of this run.
static func helped(x: Dictionary, cards: Array) -> Dictionary:
	for c: Dictionary in CARDS: if c.id in cards: for k: String in c.k: x.fb[k] = mini(99, int(x.fb[k]) + int(c.k[k]))
	return x
## One of the next team: how it plays, and what it has gained when nobody has beaten me for long.
static func foe(id: String, c: Dictionary) -> Dictionary:
	var x := FbRoster.by_id(id); var add := int(c.get("boost", 0))
	for k: String in FbRoster.KEYS: x.fb[k] = mini(99, int(x.fb[k]) + add)
	for s: Dictionary in STYLES: if s.id == c.get("style", ""): for k: String in s.ai: x.fb.ai[k] = clampf(float(x.fb.ai.get(k, 0.0)) + float(s.ai[k]), -1.0, 1.0)
	return x
## What to expect: how they play, and who of them does it best. The same shape as Career.scout.
static func scout(r: Dictionary) -> Dictionary:
	var m := run_match(r); var st := style(r); var out := {}; var top := -INF
	for k: String in st.keys:
		var all := FbRoster.all().map(func(x: Dictionary) -> float: return float(x.fb[k])); var mean: float = all.reduce(func(a: float, b: float) -> float: return a + b, 0.0) / all.size()
		for id: String in m.away: var v := int(foe(id, m).fb[k]); if v - mean > top: top = v - mean; out = {"id": id, "key": k, "value": v, "average": mean}
	out.kind = st.id; out.away = m.away; out.level = m.level; out.foot = true; return out
## A match of the run is over. Lines for the page of results.
static func settle(c: Dictionary, r: Dictionary) -> Array:
	if not r.won: c.run["over"] = true; return []
	c.run.streak += 1; var b: Dictionary = FbCareer.d().hold
	if int(c.run.streak) <= int(b.best): return []
	b.best = int(c.run.streak); return [[FbText.s("line.hold"), FbText.s("line.hold_d", [b.best])]]
