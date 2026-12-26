class_name Clutch
extends RefCounted
## The last seconds (CR-084): six matches of basketball that are taken over near their end. Pure data and judging; the match knows only its score and its clock.
## Stars are kept in SaveGame.data.clutch: {id: 1 to 3}. None of these matches goes into the totals.
const SITS := [
	{"id": "last", "secs": 10.0, "start": {"score": [18, 18], "first": 0}},
	{"id": "two", "secs": 20.0, "start": {"score": [15, 17], "first": 0}},
	{"id": "stop", "secs": 14.0, "start": {"score": [17, 16], "first": 1}},
	{"id": "three", "secs": 60.0, "start": {"score": [13, 16], "first": 0}},
	{"id": "point", "secs": 60.0, "start": {"score": [19, 20], "first": 0}},
	{"id": "golden", "secs": 60.0, "start": {"score": [19, 19], "first": 1, "golden": true}}]
const STEPS := [1, 2, 4]                     # the level of the first, second and third star
const MATE := 2                             # my team-mates at every step: good enough to play with, not good enough to do it for me
const TARGET := 21

static func by_id(id: String) -> Dictionary:
	for d: Dictionary in SITS: if d.id == id: return d
	return {}
static func stars(id: String) -> int: return int(SaveGame.data.clutch.get(id, 0))
static func total() -> int:
	var n := 0; for d: Dictionary in SITS: n += stars(d.id)
	return n
## May this step (0 to 2) be played now?
static func open(id: String, step: int) -> bool: return step >= 0 and step <= mini(stars(id), 2)
static func cfg(id: String, me: String, step: int, court := "macau") -> Dictionary:
	var d := by_id(id); var twin := me if me != MyPlayer.ID else MyPlayer.look(); var ids: Array = Roster.LIST.map(func(c: Dictionary) -> String: return c.id).filter(func(c: String) -> bool: return c != twin)
	ids.shuffle(); step = clampi(step, 0, 2)
	return {"kind": "clutch", "clutch": id, "step": step, "home": [me] + ids.slice(0, 2), "away": ids.slice(2, 5), "level": STEPS[step], "mate_level": MATE, "rules": RuleSet.make("street", {"time": d.secs, "target": TARGET}), "start": (d.start as Dictionary).duplicate(true), "court": court}
## What it brings: every new star is a growth point for whoever did it. Returns lines for the results.
static func settle(c: Dictionary, won: bool) -> Array:
	var id: String = c.clutch; var had := stars(id); var got := int(c.step) + 1 if won and open(id, c.step) else 0; var out := []
	if got > had: SaveGame.data.clutch[id] = got
	out.append([star(maxi(got, had)), Tx.s("clu." + id) + Tx.s("gap") + Tx.s("level." + str(c.level))])
	var s := Career.sheet(c.home[0]); var gain := mini(Career.GROW_TOTAL - int(s.earned), maxi(0, got - had))
	if gain > 0: s.points += gain; s.earned += gain; Career.put(c.home[0], s); out.append([Tx.s("line.points", [gain]), Tx.s("line.points_d", [Roster.title(c.home[0])])])
	return out
static func star(n: int) -> String: return "★".repeat(n) + "☆".repeat(3 - n)
