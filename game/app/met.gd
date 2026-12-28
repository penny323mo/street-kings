class_name Met
## They remember (CR-198): how it went the last times between the player and everybody he has played against, in both sports together, for the card before the match.
## {id: {"won": n, "lost": n, "row": n, "at": where}}; row: how often in a row, above 0 the player has won, below 0 the other; at: which words that match began with (Versus.said).
const MANY := 3                              # from so many in a row on it is another thing to say
const MOST := 9999
static func note(book: Dictionary, away: Array, won: bool, at: String) -> void:
	for id: Variant in away:
		if not Roster.LIST.any(func(c: Dictionary) -> bool: return c.id == id): continue
		var m: Dictionary = book.get(id, {"won": 0, "lost": 0, "row": 0, "at": ""}); var s := 1 if won else -1; var k := "won" if won else "lost"
		m[k] = mini(int(m[k]) + 1, MOST); m.row = clampi(int(m.row) + s, -MOST, MOST) if signi(int(m.row)) == s else s; m.at = at; book[id] = m
## How it stands between the two, once they have met: "3 won, 1 lost" (CR-211).
static func tally(book: Dictionary, id: String) -> String: var m: Dictionary = book.get(id, {}); return Tx.s("met.tally", [int(m.won), int(m.lost)]) if count(book, id) > 0 else ""
## The same as a line of the results, from the second match on: against the first of the other side, whose card stood before the match.
static func line(book: Dictionary, cfg: Dictionary) -> Array:
	var away: Array = cfg.get("away", []); if away.is_empty() or cfg.get("kind", "") in ["clutch", "sit", "drill"] or count(book, away[0]) < 2: return []
	return [tally(book, away[0]), Tx.s("met.against", [Roster.title(away[0])])]
static func count(book: Dictionary, id: String) -> int: var m: Dictionary = book.get(id, {}); return int(m.get("won", 0)) + int(m.get("lost", 0))
## What he remembers: "" nothing yet or nothing new to say, "l" he lost the last time, "s" again and again, "w" he won, "t" again and again.
static func mood(book: Dictionary, id: String) -> String:
	var row := int(book.get(id, {}).get("row", 0)); var n := absi(row)
	if row == 0 or n > MANY and n % 2 == 0: return ""          # a long row: every other time his usual words
	return ("s" if row > 0 else "t") if n >= MANY else ("l" if row > 0 else "w")
## The words of the card. First what belongs to this place; there he only comes back to the last time when the player has lost here and tries again.
static func words(book: Dictionary, id: String, first: String) -> String:
	var k := mood(book, id); if k == "": return first
	return "%s.%s" % [id, k] if first == id or k in ["w", "t"] and str(book[id].at) == first else first
static func mend(raw: Variant) -> Dictionary:
	var r := {}
	if raw is Dictionary:
		for c: Dictionary in Roster.LIST:
			var m: Variant = raw.get(c.id); if not m is Dictionary: continue
			var one := {}; for k: String in ["won", "lost"]: one[k] = int(m[k]) if SaveGame._in(m.get(k), 0, MOST) else 0
			one["row"] = int(m.row) if SaveGame._in(m.get("row"), -MOST, MOST) else 0; one["at"] = m.at if m.get("at") is String and m.at.length() < 24 else ""; r[c.id] = one
	return r
