class_name SkillBook
## Which skills each of one's own takes into a match, and how often he has used them (CR-141). {who: {"on": [up to three], "n": {skill: times}}}. Free, changed at any time; it grows by playing and by nothing else.
const STAR := [15, 45]                       # times used: two stars, three stars. They only make it rest shorter (Arts.REST)
const OPEN := [4, 10]                        # growth points earned (Career): the fourth, the fifth skill
const MOST := 99999
## fb: the skills of street football (CR-142). They have names of their own, so a skill says by itself which sport it belongs to; the football ones lie in the football part of the file.
static func foot(a: String) -> bool: return FbArts.ALL.has(a)
static func d(fb := false) -> Dictionary: return FbCareer.d().get_or_add("arts", {}) if fb else SaveGame.data.arts
static func pool(id: String, fb := false) -> Array: return (FbArts.OF if fb else Arts.OF)[MyPlayer.look() if id == MyPlayer.ID else id]
static func earned(id: String, fb := false) -> int: return int((FbCareer.sheet(id) if fb else Career.sheet(id)).earned)
## Points he still has to earn before he may use this one; 0 = it is his.
static func need(id: String, a: String) -> int: var i := pool(id, foot(a)).find(a) - Arts.SLOTS; return 0 if i < 0 else maxi(OPEN[i] - earned(id, foot(a)), 0)
static func on(id: String, fb := false) -> Array:
	var p := pool(id, fb); var r: Array = d(fb).get(id, {}).get("on", p.slice(0, Arts.SLOTS)).filter(func(a: String) -> bool: return a in p and need(id, a) == 0)
	return r
static func times(id: String, a: String) -> int: return int(d(foot(a)).get(id, {}).get("n", {}).get(a, 0))
static func star(n: int) -> int: return 2 if n >= STAR[1] else (1 if n >= STAR[0] else 0)
## Takes it along or leaves it at home. False: three are the most, or it is not his yet.
static func turn(id: String, a: String) -> bool:
	var fb := foot(a); var now := on(id, fb)
	if a in now: now.erase(a)
	elif need(id, a) > 0 or now.size() >= Arts.SLOTS: return false
	else: now.append(a)
	var b: Dictionary = d(fb).get(id, {}); b["on"] = now; d(fb)[id] = b; SaveGame.store(); return true
## For a match: {skill: stars}. std: everybody starts from the same (Career.rated is left out there too).
static func give(id: String, std := false, fb := false) -> Dictionary:
	var r := {}; for a: String in on(id, fb): r[a] = 0 if std else star(times(id, a))
	return r
## After a match. Returns the lines for the results: a new star, or a skill that has just become his. before: growth points before this match.
static func note(id: String, used: Dictionary, before: int, fb := false) -> Array:
	var out := []; var b: Dictionary = d(fb).get(id, {}); var n: Dictionary = b.get("n", {})
	for a: String in used:
		if not a in pool(id, fb): continue
		var was := star(times(id, a)); n[a] = mini(int(n.get(a, 0)) + int(used[a]), MOST); var now := star(n[a])
		if now > was: out.append([Tx.s("line.art", [Tx.s("art." + a)]), Tx.s("line.art_d", [now + 1, Arts.REST[now] / 60])])
	b["n"] = n; d(fb)[id] = b
	for i in OPEN.size(): if before < OPEN[i] and earned(id, fb) >= OPEN[i]: out.append([Tx.s("line.art_new"), Tx.s("line.art_new_d", [Roster.title(id), Tx.s("art." + pool(id, fb)[Arts.SLOTS + i])])])
	return out
## What a file may say.
static func mend(raw: Variant, ids: Array, fb := false) -> Dictionary:
	var all: Dictionary = FbArts.ALL if fb else Arts.ALL; var r := {}; if not raw is Dictionary: return r
	for id: Variant in raw:
		if not id in ids or not raw[id] is Dictionary: continue
		var one := {}; var had: Dictionary = raw[id]
		if had.get("on") is Array:
			var l := []; for a: Variant in had.on: if a is String and all.has(a) and not a in l and l.size() < Arts.SLOTS: l.append(a)
			one["on"] = l
		one["n"] = SaveGame._known(had.n, func(k: String) -> bool: return all.has(k), 1, MOST) if had.get("n") is Dictionary else {}
		r[id] = one
	return r
