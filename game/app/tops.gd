class_name Tops
## The most a man has done in one match (CR-139). Each sport has a book of its own: {id: {"n": matches in it, what: the most}}.
## What is kept, in the order in which it is said, and from how many on a new one is worth a word.
const BB := {"pts": 4, "reb": 3, "ast": 2, "tpm": 2, "stl": 2, "blk": 2}
const FB := {"goals": 2, "assists": 2, "tackles": 3, "dribbles": 3}
const MOST := 9999
## Writes a match into the book. Returns what is new: [[what, now, before], ...]. The first match of a man fills his page and nothing is said about it.
static func note(book: Dictionary, id: String, st: Dictionary, what: Dictionary) -> Array:
	var b: Dictionary = book.get(id, {}); var out := []; var n := int(b.get("n", 0))
	for k: String in what:
		var now := mini(int(st.get(k, 0)), MOST); var was := int(b.get(k, 0))
		if now <= was: continue
		b[k] = now
		if n > 0 and now >= what[k]: out.append([k, now, was])
	b["n"] = mini(n + 1, MOST); book[id] = b; return out
static func book(foot: bool) -> Dictionary: return FbCareer.d().tops if foot else SaveGame.data.tops
## His best match so far in a few numbers, those that are not nothing: [[what, the most], ...].
static func best(id: String, foot: bool, many := 3) -> Array:
	var b: Dictionary = book(foot).get(id, {}); return (FB if foot else BB).keys().filter(func(k: String) -> bool: return int(b.get(k, 0)) > 0).slice(0, many).map(func(k: String) -> Array: return [k, int(b[k])])
static func mend(raw: Variant, ids: Array, what: Dictionary) -> Dictionary:
	var r := {}
	if raw is Dictionary:
		for id: Variant in raw:
			if id in ids and raw[id] is Dictionary: r[id] = SaveGame._known(raw[id], func(k: String) -> bool: return k == "n" or what.has(k), 1, MOST)
	return r
