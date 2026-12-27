class_name Cheers
## What each of one's own does after a goal and after a win, in both sports (CR-131, CR-132). got: the cheers one has learnt by beating their owners; use: who does another one than his own. FbCheer knows how they look.
static func d() -> Dictionary: return SaveGame.data.cheers
static func of(id: String) -> String: return d().use.get(id, FbCheer.own(id))
static func knows(id: String, c: String) -> bool: return c == FbCheer.own(id) or d().got.has(c)
static func choose(id: String, c: String) -> bool:
	if not knows(id, c): return false
	if c == FbCheer.own(id): d().use.erase(id)
	else: d().use[id] = c
	SaveGame.store(); return true
## After a win: one of those one has beaten shows how he does it, whoever scored most of those one has not learnt from yet. Returns the line for the results, or nothing.
static func learn(foes: Array, scored: Array) -> Array:
	var best := ""; var most := -1
	for i in foes.size():
		if not foes[i] in FbCheer.ALL or d().got.has(foes[i]): continue
		var g := int(scored[i]) if i < scored.size() else 0
		if g > most: most = g; best = foes[i]
	if best == "": return []
	d().got[best] = 1; return [[Tx.s("line.cheer"), Tx.s("line.cheer_d", [Roster.title(best), Tx.s("cheer." + best)])]]
## What a file may say. Only what is learnt can be in use; one's own needs no entry.
static func mend(raw: Dictionary, who: Array) -> Dictionary:
	var r := {"got": {}, "use": {}}
	if raw.get("got") is Dictionary: r.got = SaveGame._known(raw.got, func(k: String) -> bool: return k in FbCheer.ALL, 1, 1)
	if raw.get("use") is Dictionary:
		for id: Variant in raw.use: if id in who and raw.use[id] is String and r.got.has(raw.use[id]): r.use[id] = raw.use[id]
	return r
