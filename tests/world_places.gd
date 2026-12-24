extends SceneTree
## godot --headless --path game -s ../tests/world_places.gd   The list of places is whole, its paths join everything, and nothing is offered that cannot be started.
var good := 0; var bad := 0
func ok(c: bool, what: String) -> void:
	if c: good += 1
	else: bad += 1; print("FAIL ", what)
func _initialize() -> void:
	var ids := Places.ids(); ok(ids.size() >= 8 and ids.size() <= 12, "%d places" % ids.size()); var chars: Array = Roster.LIST.map(func(c: Dictionary) -> String: return c.id)
	for p in Places.LIST:
		for k: String in ["name", "area", "about"]: ok(p[k].size() == Tx.LANGS.size() and p[k].all(func(t: String) -> bool: return t != ""), "%s: %s is not there in every language" % [p.id, k])
		ok(p.real in ["seen", "part", "ours"], p.id + ": no word on what is real"); ok(not p.next.is_empty(), p.id + " has no path")
		for n: String in p.next: ok(Places.has(n) and p.id in Places.by_id(n).next, "the path %s - %s goes one way" % [p.id, n]); ok((p.at as Vector2).distance_to(Places.by_id(n).at) > 4.5, "%s and %s are too close for a thumb" % [p.id, n])
		for n: String in p.need: ok(n in p.next or Places.has(n), p.id + " needs an unknown place"); ok(int(p.need[n]) > 0 and int(p.need[n]) <= 100, p.id + " needs an impossible reputation")
		for s: String in p.sports:
			var r := Places.rivals(p.id, s); ok(not r.is_empty() and r.team.size() == 3 and r.team.all(func(c: String) -> bool: return c in chars) and r.level in range(5), "%s %s: rivals %s" % [p.id, s, r])
			for me: String in chars: var q := Places.rivals(p.id, s, [me]); ok(not me in q.team and q.team.size() == 3 and q.team.all(func(c: String) -> bool: return q.team.count(c) == 1), "%s %s: %s plays against himself %s" % [p.id, s, me, q.team])
			ok(not Places.built(p.id, s) or Places.ground(p.id, s) != "", p.id + " is built without an id")
		if "basketball" in p.sports: ok(Places.built(p.id, "basketball") == Stage.COURTS.has(p.court), p.id + ": basketball")
	var seen := {"tapseac": true}; var more := true                # every place can be reached, on foot and by winning
	while more: more = false; for p in Places.LIST: if not seen.has(p.id) and p.need.keys().all(func(n: String) -> bool: return seen.has(n)) and p.next.any(func(n: String) -> bool: return seen.has(n)): seen[p.id] = true; more = true
	ok(seen.size() == ids.size(), "never opens: %s" % [ids.filter(func(i: String) -> bool: return not seen.has(i))])
	var fb := ProjectSettings.get_global_class_list().any(func(c: Dictionary) -> bool: return c["class"] == &"FbStage")
	ok(fb or ids.all(func(i: String) -> bool: return not Places.built(i, "football")), "a pitch is offered although no football stage exists"); ok(Places.built("tapseac", "basketball") and Places.built("saivan", "basketball") and Places.built("guia", "basketball"), "the three courts of the game are on the map")
	print("world_places: %d checks, %d failed; built now: %s" % [good + bad, bad, ids.map(func(i: String) -> String: return i + str(Places.ready(i))).filter(func(s: String) -> bool: return not s.ends_with("[]"))]); quit(1 if bad else 0)
