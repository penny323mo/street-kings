class_name Gossip
## The neighbours have heard (CR-200): how the last match of a man went, for those who meet him on the street. Football and basketball are the same news to them.
## {who walks: {"who": whom he played, "won": bool, "told": {neighbour: what he has spoken of last}}}
static func note(book: Dictionary, id: String, away: Array, won: bool) -> void:
	if away.is_empty() or not _known(away[0]): return
	var b: Dictionary = book.get(id, {"told": {}}); b["who"] = away[0]; b["won"] = won; book[id] = b
static func _known(id: Variant) -> bool: return Roster.LIST.any(func(c: Dictionary) -> bool: return c.id == id)
static func _news(b: Dictionary) -> String: return "%s%d" % [b.who, int(b.won)]
## Has neighbour k something to say about it? Not when he has said just that before: another win against the same one is no news.
static func has(book: Dictionary, id: String, k: String) -> bool: return k != "cat" and book.has(id) and str(book[id].told.get(k, "")) != _news(book[id])
## [which words, whom they are about]
static func words(book: Dictionary, id: String, k: String) -> Array: return ["news.%s.%s" % [k, "g" if book[id].won else "s"], str(book[id].who)]
static func told(book: Dictionary, id: String, k: String) -> void: book[id].told[k] = _news(book[id])
static func mend(raw: Variant, ids: Array) -> Dictionary:
	var r := {}
	if raw is Dictionary:
		for id: Variant in raw:
			var b: Variant = raw[id]; if not id in ids or not b is Dictionary or not _known(b.get("who")) or not b.get("won") is bool: continue
			var t := {}
			if b.get("told") is Dictionary:
				for k: Variant in b.told: if k is String and k.length() < 12 and t.size() < 40 and b.told[k] is String and b.told[k].length() < 12: t[k] = b.told[k]
			r[id] = {"who": b.who, "won": b.won, "told": t}
	return r
