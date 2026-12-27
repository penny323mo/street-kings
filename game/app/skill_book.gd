class_name SkillBook
## Which skills each of one's own takes into a match, and how often he has used them (CR-141). {who: {"on": [up to three], "n": {skill: times}}}. Free, changed at any time; it grows by playing and by nothing else.
const STAR := [15, 45]                       # times used: two stars, three stars. They only make it rest shorter (Arts.REST)
const OPEN := [4, 10]                        # growth points earned (Career): the fourth, the fifth skill
const MOST := 99999
static func d() -> Dictionary: return SaveGame.data.arts
static func pool(id: String) -> Array: return Arts.OF[MyPlayer.look() if id == MyPlayer.ID else id]
## Points he still has to earn before he may use this one; 0 = it is his.
static func need(id: String, a: String) -> int: var i := pool(id).find(a) - Arts.SLOTS; return 0 if i < 0 else maxi(OPEN[i] - int(Career.sheet(id).earned), 0)
static func on(id: String) -> Array:
	var p := pool(id); var r: Array = d().get(id, {}).get("on", p.slice(0, Arts.SLOTS)).filter(func(a: String) -> bool: return a in p and need(id, a) == 0)
	return r
static func times(id: String, a: String) -> int: return int(d().get(id, {}).get("n", {}).get(a, 0))
static func star(n: int) -> int: return 2 if n >= STAR[1] else (1 if n >= STAR[0] else 0)
## Takes it along or leaves it at home. False: three are the most, or it is not his yet.
static func turn(id: String, a: String) -> bool:
	var now := on(id)
	if a in now: now.erase(a)
	elif need(id, a) > 0 or now.size() >= Arts.SLOTS: return false
	else: now.append(a)
	var b: Dictionary = d().get(id, {}); b["on"] = now; d()[id] = b; SaveGame.store(); return true
## For a match: {skill: stars}. std: everybody starts from the same (Career.rated is left out there too).
static func give(id: String, std := false) -> Dictionary:
	var r := {}; for a: String in on(id): r[a] = 0 if std else star(times(id, a))
	return r
## After a match. Returns the lines for the results: a new star, or a skill that has just become his. before: growth points before this match.
static func note(id: String, used: Dictionary, before: int) -> Array:
	var out := []; var b: Dictionary = d().get(id, {}); var n: Dictionary = b.get("n", {})
	for a: String in used:
		if not a in pool(id): continue
		var was := star(times(id, a)); n[a] = mini(int(n.get(a, 0)) + int(used[a]), MOST); var now := star(n[a])
		if now > was: out.append([Tx.s("line.art", [Tx.s("art." + a)]), Tx.s("line.art_d", [now + 1, Arts.REST[now] / 60])])
	b["n"] = n; d()[id] = b
	for i in OPEN.size(): if before < OPEN[i] and int(Career.sheet(id).earned) >= OPEN[i]: out.append([Tx.s("line.art_new"), Tx.s("line.art_new_d", [Roster.title(id), Tx.s("art." + pool(id)[Arts.SLOTS + i])])])
	return out
## What a file may say.
static func mend(raw: Variant, ids: Array) -> Dictionary:
	var r := {}; if not raw is Dictionary: return r
	for id: Variant in raw:
		if not id in ids or not raw[id] is Dictionary: continue
		var one := {}; var had: Dictionary = raw[id]
		if had.get("on") is Array:
			var l := []; for a: Variant in had.on: if a is String and Arts.ALL.has(a) and not a in l and l.size() < Arts.SLOTS: l.append(a)
			one["on"] = l
		one["n"] = SaveGame._known(had.n, func(k: String) -> bool: return Arts.ALL.has(k), 1, MOST) if had.get("n") is Dictionary else {}
		r[id] = one
	return r
