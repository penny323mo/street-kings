class_name Career
## Structured play: the street road (12 stages), hold the court, challenges, character growth, chemistry and unlocks. Names and descriptions are in game/data/text.gd.
const STAGES := [
	{"n": 1, "lv": 0, "court": "macau", "away": ["mika"], "target": 7, "goal": ["pts", 7]},
	{"n": 2, "lv": 0, "court": "macau", "away": ["mika", "rocco"], "target": 9, "goal": ["ast", 2]},
	{"n": 3, "lv": 1, "court": "macau", "away": ["mika", "imani", "chiu"], "target": 11, "goal": ["reb", 3]},
	{"n": 3, "lv": 1, "court": "macau", "away": ["rocco", "imani", "bao"], "target": 21, "goal": ["stl", 1], "boss": true},
	{"n": 3, "lv": 1, "court": "harbor", "away": ["hoi", "nuno", "lou"], "target": 15, "goal": ["tpm", 1]},
	{"n": 1, "lv": 2, "court": "harbor", "away": ["teo"], "target": 9, "goal": ["perfect", 2]},
	{"n": 3, "lv": 2, "court": "harbor", "away": ["ning", "sena", "imani"], "target": 0, "time": 120, "goal": ["pts", 6]},
	{"n": 3, "lv": 2, "court": "harbor", "away": ["chiu", "hoi", "teo"], "target": 21, "goal": ["ast", 3], "boss": true},
	{"n": 2, "lv": 3, "court": "rooftop", "away": ["imani", "bao"], "target": 11, "goal": ["blk", 1]},
	{"n": 3, "lv": 3, "court": "rooftop", "away": ["mika", "nuno", "sena"], "target": 21, "goal": ["tpm", 2]},
	{"n": 1, "lv": 4, "court": "rooftop", "away": ["imani"], "target": 11, "goal": ["tov", -1]},
	{"n": 3, "lv": 4, "court": "rooftop", "away": ["rocco", "imani", "bao"], "target": 21, "goal": ["pts", 8], "boss": true}]
const CHALLENGES := [
	{"id": "tri3", "k": "tpm", "n": 3}, {"id": "ast5", "k": "ast", "n": 5}, {"id": "reb6", "k": "reb", "n": 6},
	{"id": "blk3", "k": "blk", "n": 3}, {"id": "stl3", "k": "stl", "n": 3}, {"id": "perf5", "k": "perfect", "n": 5},
	{"id": "dunk2", "k": "dunk", "n": 2}, {"id": "pts11", "k": "pts", "n": 11}, {"id": "clean", "k": "clean", "n": 1},
	{"id": "lead8", "k": "lead", "n": 8}, {"id": "l4", "k": "level", "n": 4}, {"id": "htc5", "k": "streak", "n": 5}]
const BALLS := [{"id": "classic", "need": 0, "a": "db4d12", "b": "1a0d0d"}, {"id": "teal", "need": 4, "a": "1fa39a", "b": "0c2430"}, {"id": "gold", "need": 12, "a": "e8b42e", "b": "4a2c08"}, {"id": "night", "need": 20, "a": "5a35b8", "b": "7ff5ea"}, {"id": "king", "need": 30, "a": "c02a2a", "b": "f4d27a"}]
const CLEAR_WIN := 4                       # points ahead for the third star of a stage
const COURT_NEED := {"macau": 0, "harbor": 4, "kuniam": 8, "rooftop": 12, "coloane": 16}
const GROW_MAX := 8                        # largest gain of one rating
const GROW_TOTAL := 30                     # points one character can spend, reached after about 15 matches
const GROW := ["speed", "handle", "passing", "mid", "three", "layup", "dunk", "defense", "steal", "block", "rebound", "vertical"]
const CARDS := [
	{"id": "legs", "k": {"speed": 5, "accel": 5}}, {"id": "range", "k": {"three": 6, "mid": 6}}, {"id": "wall", "k": {"defense": 7, "block": 7}},
	{"id": "glass", "k": {"rebound": 7, "vertical": 7}}, {"id": "silk", "k": {"handle": 7, "passing": 7}}, {"id": "rim", "k": {"layup": 7, "dunk": 7}}, {"id": "thief", "k": {"steal": 10}}]

static func d() -> Dictionary: return SaveGame.data
static func goal_text(i: int) -> String:
	var s: Dictionary = STAGES[i]; var g: Array = s.goal; return Tx.s("goal.pts_timed", [g[1], int(s.time / 60.0)]) if g[0] == "pts" and s.has("time") else Tx.s("goal." + g[0], [absi(g[1])])
static func challenge_title(c: Dictionary) -> String: return Tx.s("chal_t." + c.id)
static func challenge_text(c: Dictionary) -> String: return Tx.s("chal_d." + c.id, [c.n])
static func card_title(id: String) -> String: return FbText.s("card_t." + id) if FbHold.is_card(id) else Tx.s("card_t." + id)
static func card_text(c: Dictionary) -> String: return FbText.s("card_d." + c.id, [c.k.values()[0]]) if FbHold.is_card(c.id) else Tx.s("card_d." + c.id, [c.k.values()[0]])
static func names(ids: Array) -> String: return Tx.s("list").join(ids.map(Roster.title))
static func stars() -> int:
	var n := 0
	for k in d().career: n += int(d().career[k])
	return n + d().challenges.size()
static func open_stage(i: int) -> bool: return i == 0 or int(d().career.get(str(i - 1), 0)) > 0
static func court_open(c: String) -> bool: return stars() >= COURT_NEED[c]

# ---------------------------------------------------------------- characters
static func sheet(id: String) -> Dictionary:
	var c: Dictionary = d().chars.get(id, {}); return {"points": int(c.get("points", 0)), "earned": int(c.get("earned", 0)), "up": c.get("up", {})}
static func put(id: String, s: Dictionary) -> void: d().chars[id] = s
static func train(id: String, key: String) -> bool:
	var s := sheet(id); var now := int(s.up.get(key, 0))
	if s.points <= 0 or now >= GROW_MAX or Roster.by_id(id)[key] + now >= 99: return false
	s.points -= 1; s.up[key] = now + 1; put(id, s); SaveGame.store(); return true
static func reset(id: String) -> void: var s := sheet(id); s.points = s.earned; s.up = {}; put(id, s); SaveGame.store()
## Ratings used by the player's own team: base, growth and the cards of the current run.
static func rated(id: String, cards := []) -> Dictionary:
	var r := Roster.by_id(id).duplicate(true); var up: Dictionary = sheet(id).up
	for k: String in up: if r.has(k): r[k] = mini(99, r[k] + clampi(int(up[k]), 0, GROW_MAX))
	for c in cards:
		for x in CARDS: if x.id == c: for k: String in x.k: r[k] = mini(99, r[k] + x.k[k])
	return r

static func boosted(d_: Dictionary, add: int) -> Dictionary:
	var r := d_.duplicate(true)
	for k: String in Roster.KEYS: r[k] = mini(99, r[k] + add)
	return r

# ---------------------------------------------------------------- chemistry: matches played together, 0..3
static func pair(a: String, b: String) -> String: return a + "+" + b if a < b else b + "+" + a
static func chem(a: String, b: String) -> int: var n := int(d().chem.get(pair(a, b), 0)); return 3 if n >= 12 else (2 if n >= 6 else (1 if n >= 2 else 0))
static func team_chem(ids: Array) -> int:
	if ids.size() < 2: return 0
	var s := 0
	for i in range(1, ids.size()): s += chem(ids[0], ids[i])
	return roundi(float(s) / (ids.size() - 1))

# ---------------------------------------------------------------- after a match
static func _met(k: String, n: int, st: Dictionary, s: MatchSim, cfg: Dictionary) -> bool: return _got(k, st, s, cfg) >= n
## How far this match came with it, in the unit of its goal.
static func _got(k: String, st: Dictionary, s: MatchSim, cfg: Dictionary) -> int:
	match k:
		"clean": return int(s.winner == 0 and s.n == 3 and st.tov == 0)
		"lead": return s.score[0] - s.score[1]
		"level": return int(cfg.level) if s.winner == 0 else 0
		"streak": return int(cfg.run.get("streak", 0)) + 1 if s.winner == 0 and cfg.has("run") else 0
		"tov": return -int(st.tov)
	return int(st.get(k, 0))
static func settle(cfg: Dictionary, s: MatchSim) -> Array:           # lines shown on the results screen
	var out := []; var st: Dictionary = s.stats[0]; var won := s.winner == 0; var before := stars()
	var id: String = cfg.home[0]; var c := sheet(id); var gain: int = mini(GROW_TOTAL - c.earned, 2 if won else 1)
	if gain > 0: c.points += gain; c.earned += gain; put(id, c); out.append([Tx.s("line.points", [gain]), Tx.s("line.points_d", [Roster.title(id)])])
	for i in range(1, cfg.home.size()):
		var a := chem(id, cfg.home[i]); var p := pair(id, cfg.home[i]); d().chem[p] = mini(int(d().chem.get(p, 0)) + 1, 99)
		if chem(id, cfg.home[i]) > a: out.append([Tx.s("line.chem"), Tx.s("line.chem_d", [Roster.title(id), Roster.title(cfg.home[i]), a + 1])])
	if cfg.kind == "career":
		var g: Array = STAGES[cfg.stage].goal; var hit := _met(g[0], g[1], st, s, cfg); var n := 0
		if won: n = 1 + int(hit) + int(s.score[0] - s.score[1] >= CLEAR_WIN)
		var old := int(d().career.get(str(cfg.stage), 0)); d().career[str(cfg.stage)] = maxi(old, n)
		out.append(["★".repeat(n) + "☆".repeat(3 - n), Tx.s("line.stage", [goal_text(cfg.stage), Tx.s("line.met") if hit else Tx.s("line.unmet"), CLEAR_WIN])])
	var close := {}
	for x in CHALLENGES:
		if d().challenges.has(x.id): continue
		if _met(x.k, x.n, st, s, cfg): d().challenges[x.id] = 1; d().near.erase(x.id); out.append([Tx.s("line.challenge"), Tx.s("line.challenge_d", [challenge_title(x), challenge_text(x)])])
		else: var v := _got(x.k, st, s, cfg); keep_near(d().near, x, v); close = closer(close, x, v)
	if not close.is_empty(): out.append(close_line(challenge_title(close.x), challenge_text(close.x), close))
	var now := stars()
	for k: String in COURT_NEED: if before < COURT_NEED[k] and now >= COURT_NEED[k]: out.append([Tx.s("line.court"), Tx.s("court." + k)])
	for b in BALLS: if before < b.need and now >= b.need: out.append([Tx.s("line.ball"), Tx.s("ball." + b.id)])
	return out

## The nearest one has come to a goal that is still open (CR-172): kept as long as it is the best.
static func keep_near(all_: Dictionary, x: Dictionary, v: int) -> void: if counted(x) and v > int(all_.get(x.id, 0)): all_[x.id] = mini(v, x.n - 1)
## The open goal this match came nearest to (CR-176): only one that was one short, or three fifths of the way; of two alike the first in the list.
static func closer(best: Dictionary, x: Dictionary, v: int) -> Dictionary:
	if not counted(x) or v < 1 or (x.n - v > 1 and v < x.n * 0.6): return best
	return {"x": x, "v": v} if best.is_empty() or float(v) / x.n > float(best.v) / best.x.n else best
## Its line after the match. The third word tells the page that nothing has been won here.
static func close_line(name_: String, what: String, c: Dictionary) -> Array: return [Tx.s("line.near"), Tx.s("line.near_d", [name_, c.v, c.x.n, what]), "near"]
## Goals one can be half way to. Not those that are met or not: a clean match, a level.
static func counted(x: Dictionary) -> bool: return x.n > 1 and x.k != "level"
## What a file may say about it: of a goal that is known and still open, and always short of it.
static func mend_near(raw: Variant, goals: Array, done: Dictionary) -> Dictionary:
	var r := {}
	if raw is Dictionary: for x: Dictionary in goals: if not done.has(x.id) and counted(x) and SaveGame._in(raw.get(x.id), 1, x.n - 1): r[x.id] = int(raw[x.id])
	return r
## What a match on the map of Macau brought (CR-050).
static func world_lines(cfg: Dictionary, w: Dictionary) -> Array:
	var out := []; var j := Journey.of(d().world, cfg.home[0])
	if w.crown: out.append([Tx.s("world.crown"), Tx.s("world.crown_d", [Places.title(cfg.place), Journey.crowns(j)])])
	out.append([Tx.s("world.rep"), Tx.s("world.rep_d", [Places.title(cfg.place), w.gain, w.rep]) if w.gain > 0 else Tx.s("world.rep_full", [Places.title(cfg.place), w.rep])])
	if not w.opened.is_empty(): out.append([Tx.s("world.open"), Tx.s("list").join(w.opened.map(Places.title))])
	elif Journey.king_ready(j, cfg.place, cfg.sport) and w.rep - w.gain < Journey.KING_AT: out.append([Tx.s("world.king"), Tx.s("world.king_d", [Roster.title(Places.rivals(cfg.place, cfg.sport, [cfg.home[0]]).king)])])
	return out

# ---------------------------------------------------------------- hold the court
## The next team after so many wins in a row: how clever it is, and from when its abilities rise.
static func hold_level(won: int) -> int: return mini(4, won / 2 + (1 if won > 0 else 0))
static func hold_boost(won: int) -> int: return maxi(0, won - 7)
static func new_run(me: String, mates: Array) -> Dictionary: return {"streak": 0, "me": me, "mates": mates, "cards": [], "seed": randi()}
## The same run from the beginning.
static func again(r: Dictionary) -> Dictionary: return FbHold.new_run(r.me, r.mates, r.pitch) if FbHold.is_run(r) else new_run(r.me, r.mates)
static func next_team(r: Dictionary, rng: RandomNumberGenerator) -> Array:
	var home: Array = [r.me] + r.mates; var away := []
	for x in Roster.LIST: if not x.id in home: away.append(x.id)
	if away.size() > home.size() and r.me == MyPlayer.ID: away.erase(MyPlayer.look())          # not against a twin
	while away.size() > home.size(): away.remove_at(rng.randi() % away.size())
	return away
static func run_match(r: Dictionary) -> Dictionary:
	if FbHold.is_run(r): return FbHold.run_match(r)
	var c := _run_match(r); c.style = scout(r).kind; return c
## How a team plays that is known for this (CR-207): what the page before the match says is what it does. ai: added to what each of them likes anyway, and one thing
## nobody does otherwise: wall, he goes up against every shot he can reach, and close, he stands a quarter of a metre nearer to the man with the ball; glass is in their ratings alone (two of three go for a rebound anyway, a third changed nothing);
## tactic: [offence, defence] as in AIDirector.tactic.
const STYLES := {"outside": {"ai": {"shoot": 0.8}, "tactic": [1, 0]}, "drive": {"ai": {"risk": 1.0}, "tactic": [2, 0]}, "block": {"ai": {"wall": 1.0}, "tactic": [0, 2]}, "hands": {"ai": {"gamble": 1.6}, "tactic": [0, 1]},
	"lock": {"ai": {"close": 1.0}, "tactic": [0, 1]}, "glass": {"ai": {}, "tactic": [0, 0]}, "pass": {"ai": {"pass": 1.8, "discipline": 0.8}, "tactic": [0, 0]}}
static func styled(d_: Dictionary, kind: String) -> Dictionary:
	var r := d_.duplicate(true); var add: Dictionary = STYLES[kind].ai
	for k: String in add: r.ai[k] = float(r.ai.get(k, 0.0)) + float(add[k])
	return r
static func _run_match(r: Dictionary) -> Dictionary:
	var rng := RandomNumberGenerator.new(); rng.seed = int(r.seed) + int(r.streak) * 977; var home: Array = [r.me] + r.mates; var away := next_team(r, rng); var lv := hold_level(int(r.streak)); var open: Array = COURT_NEED.keys().filter(court_open).filter(Packs.has)          # nobody waits for a court between two matches of a run
	return {"kind": "htc", "run": r, "home": home, "away": away, "level": lv, "mate_level": 3, "boost": hold_boost(int(r.streak)), "rules": RuleSet.make("hold"), "court": open[rng.randi() % open.size()]}
## Up to three cards, each with its title t and description d.
static func offer(r: Dictionary) -> Array:
	var rng := RandomNumberGenerator.new(); rng.seed = int(r.seed) + int(r.streak) * 31; var l: Array = (FbHold.CARDS if FbHold.is_run(r) else CARDS).filter(func(c: Dictionary) -> bool: return not c.id in r.cards); var o := []
	while o.size() < 3 and not l.is_empty(): var c: Dictionary = l.pop_at(rng.randi() % l.size()).duplicate(); c.t = card_title(c.id); c.d = card_text(c); o.append(c)
	return o
## What to expect from the next opponents of a run (REQ-CORE-012): one player, the rating that stands out most, and an answer to it. Read from the same line-up and the same
## ratings the match will use. A different opponent, with a different kind of strength, is the topic of each match, so the advice changes during a run.
const SKILL_KIND := {"three": "outside", "mid": "outside", "speed": "drive", "handle": "drive", "layup": "drive", "dunk": "drive", "block": "block", "steal": "hands", "defense": "lock", "rebound": "glass", "passing": "pass"}
static func scout(r: Dictionary) -> Dictionary:           # {away, level, id, key, value, average, kind}
	if FbHold.is_run(r): return FbHold.scout(r)
	var q := r.duplicate(); var last := []; var out := {}          # from the first team on: what the two before were known for is not said again (CR-226)
	for st in int(r.streak) + 1: q.streak = st; out = _known(q, last); last = [out.kind] + last.slice(0, 1)
	return out
static func _known(r: Dictionary, last: Array) -> Dictionary:
	var m := _run_match(r); var all := []
	for id: String in m.away:
		var c := boosted(Roster.by_id(id), m.boost)
		for k: String in SKILL_KIND: all.append({"id": id, "key": k, "value": c[k], "average": Roster.average(k), "kind": SKILL_KIND[k], "z": (Roster.by_id(id)[k] - Roster.average(k)) / _spread(k)})
	all.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.z > b.z or a.z == b.z and a.id + a.key < b.id + b.key)
	var picks := []                         # strongest first: one per opponent, no kind twice
	for x: Dictionary in all: if picks.all(func(p: Dictionary) -> bool: return p.id != x.id and p.kind != x.kind): picks.append(x)
	var fresh := picks.filter(func(p: Dictionary) -> bool: return not p.kind in last)
	var out: Dictionary = (fresh if fresh else picks)[int(r.streak) % (fresh.size() if fresh else picks.size())].duplicate(); out.away = m.away; out.level = m.level; return out
static func _spread(k: String) -> float:                  # standard deviation of a rating among the characters
	var a := Roster.average(k); var v := 0.0
	for d_ in Roster.LIST: v += pow(d_[k] - a, 2.0)
	return maxf(sqrt(v / Roster.LIST.size()), 1.0)
