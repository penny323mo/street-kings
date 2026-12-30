class_name FbCalled
extends RefCounted
## Called out (CR-083): five crews with a ground, rules and a way of playing of their own, and six matches that are taken over half way. Pure data and judging; the match knows only how it starts.
## Stars are kept in SaveGame.data.fb.called: {id: 1 to 3}. A crew is a whole match and counts in the records, a situation does not.
const CREWS := [
	{"id": "quick", "pitch": "tapseac", "lv": 1, "who": ["imani", "sena", "ning"], "time": 120, "target": 3, "third": "won"},
	{"id": "gate", "pitch": "areia", "lv": 1, "who": ["rocco", "teo", "hoi"], "time": 180, "target": 2, "third": "clean"},
	{"id": "guns", "pitch": "southshore", "lv": 2, "who": ["bao", "nuno", "lou"], "time": 120, "target": 3, "third": "two"},
	{"id": "weave", "pitch": "taipa", "lv": 3, "who": ["chiu", "mika", "lok"], "time": 180, "target": 3, "third": "kept"},
	{"id": "crown", "pitch": "tapseac", "lv": 4, "who": ["imani", "chiu", "rocco"], "time": 180, "target": 5, "third": "part"}]
const SITS := [                             # "waits": measured and not good enough yet (CAL-A6), so it is neither shown nor played; what is saved of it stays
	{"id": "chase", "home": 3, "time": 120, "target": 4, "start": {"score": [0, 2], "first": 0}, "waits": true},
	{"id": "hold", "home": 2, "time": 60, "target": 3, "start": {"score": [1, 0], "first": 1}},
	{"id": "golden", "home": 3, "time": 60, "target": 1, "start": {"golden": true, "first": 1}, "waits": true},
	{"id": "thirty", "home": 3, "time": 30, "target": 1, "start": {"draw": 1, "first": 0}},
	{"id": "short", "home": 2, "time": 120, "target": 2, "start": {"first": 0}},
	{"id": "tie", "home": 3, "time": 60, "target": 4, "start": {"score": [2, 2], "first": 1}}]
const GAMES := [                            # street rules (CR-238): a whole match with one rule that turns it round
	{"id": "bank", "home": 3, "time": 180, "target": 10, "start": {"house": "bank"}},
	{"id": "out", "home": 3, "time": 180, "target": 3, "start": {"house": "out"}}]
const STEPS := [1, 2, 4]                     # the level of the first, second and third star of a situation
const MATE := 2                             # my team-mates in a situation, at every step: good enough to play with, not good enough to do it for me
const NEED := 4                              # crews beaten before the last one answers

static func by_id(id: String) -> Dictionary:
	for d: Dictionary in CREWS + SITS + GAMES: if d.id == id: return d
	return {}
static func sits() -> Array: return SITS.filter(func(d: Dictionary) -> bool: return not d.get("waits", false))
static func is_game(id: String) -> bool: return GAMES.any(func(d: Dictionary) -> bool: return d.id == id)
static func most() -> int: return (CREWS.size() + sits().size() + GAMES.size()) * 3
static func is_crew(id: String) -> bool: return CREWS.any(func(d: Dictionary) -> bool: return d.id == id)
static func stars(id: String) -> int: return int(FbCareer.d().called.get(id, 0))
static func total() -> int:
	var n := 0; for k: String in FbCareer.d().called: n += int(FbCareer.d().called[k])
	return n
## May it be played now? Of a situation: at step 0 to 2.
static func open(id: String, step := 0) -> bool:
	if not is_crew(id): return (sits() + GAMES).any(func(d: Dictionary) -> bool: return d.id == id) and step >= 0 and step <= mini(stars(id), 2)
	return id != CREWS[-1].id or CREWS.slice(0, NEED).all(func(d: Dictionary) -> bool: return stars(d.id) > 0)

## Never the same man twice: whoever I am made from does not play. Who stands in for him comes from those who are left.
static func crew(id: String, me: String) -> Array:
	var twin := me if me != MyPlayer.ID else MyPlayer.look(); var w: Array = by_id(id).who; var left: Array = Roster.LIST.map(func(c: Dictionary) -> String: return c.id).filter(func(c: String) -> bool: return c != twin and not c in w)
	return w.map(func(c: String) -> String: return left[-1] if c == twin else c)
static func cfg(id: String, me: String, step := 0) -> Dictionary:
	var d := by_id(id); var twin := me if me != MyPlayer.ID else MyPlayer.look(); var ids: Array = Roster.LIST.map(func(c: Dictionary) -> String: return c.id).filter(func(c: String) -> bool: return c != twin)
	var c := {"sport": "football", "called": id, "time": d.time, "target": d.target}
	if is_crew(id):
		var away := crew(id, me); c.merge({"kind": "crew", "home": [me] + ids.filter(func(x: String) -> bool: return not x in away).slice(0, 2), "away": away, "level": d.lv, "mate_level": AIDirector.mate(d.lv), "pitch": d.pitch})
		return c
	ids.shuffle(); var lv: int = STEPS[clampi(step, 0, 2)]
	c.merge({"kind": "sit", "step": clampi(step, 0, 2), "home": [me] + ids.slice(0, d.home - 1), "away": ids.slice(d.home - 1, d.home + 2), "level": lv, "mate_level": MATE, "start": (d.start as Dictionary).duplicate(true)}); return c

## The third star of a crew: what they do not like to see.
static func third(id: String, r: Dictionary) -> bool:
	var s: Dictionary = r.stats[0]
	match by_id(id).third as String:
		"won": return int(s.get("tackles", 0)) + int(s.get("interceptions", 0)) >= 2
		"clean": return int(r.score[1]) == 0
		"two": return int(s.get("goals", 0)) >= 2
		"kept": return int(r.kept[0]) > int(r.kept[1])
		"part": return int(s.get("goals", 0)) + int(s.get("assists", 0)) >= 3
	return false
static func earned(c: Dictionary, r: Dictionary) -> int:
	if not r.won: return 0
	if c.kind == "sit": return int(c.step) + 1
	return 3 if third(c.called, r) else 2 if int(r.score[0]) - int(r.score[1]) >= 2 else 1
## What it brings: every new star is a growth point for whoever did it. Returns lines for the results.
static func settle(c: Dictionary, r: Dictionary) -> Array:
	var id: String = c.called; var got := earned(c, r); var had := stars(id); var was := open(CREWS[-1].id); var out := []
	if not open(id, int(c.get("step", 0))): return out
	if got > had: FbCareer.d().called[id] = got
	out.append([star(maxi(got, had)), FbText.s("ca." + id) if got <= had else FbText.s("ca.new", [FbText.s("ca." + id)])])
	if not was and open(CREWS[-1].id): out.append([FbText.s("ca.answer"), FbText.s("ca." + CREWS[-1].id)])
	var g := FbCareer.earn(c.home[0], maxi(0, got - had))
	if g > 0: out.append([FbText.s("line.points", [g]), FbText.s("line.points_d", [Roster.title(c.home[0])])])
	return out
static func star(n: int) -> String: return "★".repeat(n) + "☆".repeat(3 - n)
