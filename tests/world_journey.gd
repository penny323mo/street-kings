extends SceneTree
## godot --headless --path game -s ../tests/world_journey.gd   The way from nobody to king, played through as data: nobody can get stuck, nothing that was won is lost, whatever lies in the save file becomes a legal journey.
var good := 0; var bad := 0; var rng := RandomNumberGenerator.new()
func ok(c: bool, what: String) -> void:
	if c: good += 1
	else: bad += 1; print("FAIL ", what)
func chars() -> Array: return Roster.LIST.map(func(c: Dictionary) -> String: return c.id)
func grounds(d: Dictionary) -> Array:
	var L := []; for p: String in Journey.open_places(d): for s: String in Places.ready(p): L.append([p, s])
	return L
## The same match again and again until it is enough, or 200 matches later it still is not.
func play(d: Dictionary, wins: Callable) -> int:
	for n in 200:
		var L := grounds(d); var todo := L.filter(func(g: Array) -> bool: return not Journey.is_king(d, g[0], g[1])); if todo.is_empty(): return n
		var g: Array = todo[n % todo.size()]; var king := Journey.king_ready(d, g[0], g[1]); var before: Dictionary = d.duplicate(true); var c := Journey.cfg(d, g[0], g[1], king); var won: bool = wins.call(n, c); var out := Journey.settle(d, c, won, rng.randi_range(1, 11) if won else -rng.randi_range(1, 11)); legal(d, before, out, c, won)
	return 200
func legal(d: Dictionary, was: Dictionary, out: Dictionary, c: Dictionary, won: bool) -> void:
	for p: String in Places.ids(): ok(Journey.rep(d, p) >= Journey.rep(was, p) and Journey.rep(d, p) <= Journey.TOP, "%s: reputation fell or left its range" % p); ok(Journey.is_open(d, p) or not Journey.is_open(was, p), p + " closed again")
	ok(out.gain == Journey.rep(d, c.place) - Journey.rep(was, c.place) and out.rep == Journey.rep(d, c.place), "what is shown is not what was gained"); ok(was.kings.all(func(k: String) -> bool: return k in d.kings), "a crown got lost"); ok(out.crown == (d.kings.size() > was.kings.size()) and (not out.crown or won and c.king), "a crown without beating the king")
	ok(out.gain > 0 or Journey.rep(was, c.place) == Journey.TOP, "a match without any gain"); ok(out.opened.all(func(p: String) -> bool: return p in d.news and not Places.ready(p).is_empty()), "opened: %s, news %s" % [out.opened, d.news]); ok(var_to_str(Journey.mend(JSON.parse_string(JSON.stringify(d)), "lok")) == var_to_str(d), "saving and loading changes the journey: %s" % [d])
func _initialize() -> void:
	rng.seed = 7; var ids := Places.ids()
	# the start
	for who: String in chars() + [MyPlayer.ID]: var d := Journey.fresh(who); ok(d.who == who and Journey.open_places(d) == ["tapseac"] and Journey.rank(d, "tapseac") == 0 and Journey.city_rank(d) == 0 and Journey.fits(d) == ["own"], who + ": the start is not nobody at Tap Seac")
	# every match that can be offered is a match that can be started
	for who: String in chars() + [MyPlayer.ID]:
		for p: String in ids: for s: String in Places.by_id(p).sports: for n in 25: for king: bool in [false, true]:
			var d := Journey.fresh(who); d.won[Journey.key(p, s)] = n; var c := Journey.cfg(d, p, s, king); var all: Array = c.home + c.away; var twin := MyPlayer.look() if who == MyPlayer.ID else who
			ok(c.home[0] == who and c.home.size() == 3 and c.away.size() == 3 and all.all(func(i: String) -> bool: return all.count(i) == 1 and (i == who or i in chars())) and not twin in c.away, "%s %s %s: %s" % [who, p, s, all]); ok(c.level in range(5) and c.place == p and c.sport == s and c.king == king and c.has("court" if s == "basketball" else "pitch"), "%s %s: %s" % [p, s, c])
	var seen := {}; for n in 20: var d := Journey.fresh("lok"); d.won["tapseac/basketball"] = n; seen[str(Journey.cfg(d, "tapseac", "basketball").away)] = true
	ok(seen.size() >= 8, "in 20 games only %d different teams come to the court" % seen.size())
	# who wins everything, who wins half, and who never wins
	var d := Journey.fresh("lok"); var n := play(d, func(_n: int, _c: Dictionary) -> bool: return true); ok(n < 200 and Journey.crowns(d) == grounds(d).size(), "with wins only: %d matches, %d crowns" % [n, Journey.crowns(d)]); print("wins all: %d matches for %d crowns" % [n, Journey.crowns(d)])
	d = Journey.fresh("mika"); n = play(d, func(_n: int, _c: Dictionary) -> bool: return rng.randf() < 0.5); ok(n < 200, "with every second game won the crowns never come"); print("wins half: %d matches for %d crowns" % [n, Journey.crowns(d)])
	d = Journey.fresh("bao"); play(d, func(_n: int, _c: Dictionary) -> bool: return false); ok(Journey.crowns(d) == 0, "a crown for a defeat")
	for p: String in ids: if not Places.ready(p).is_empty(): ok(Journey.is_open(d, p), "who always loses never gets to " + p); for s: String in Places.ready(p): ok(Journey.king_ready(d, p, s), "who always loses never meets the king of " + p)
	# numbers of one match
	d = Journey.fresh("lok"); var c := Journey.cfg(d, "tapseac", "basketball"); var o := Journey.settle(d, c, true, 1); ok(o.gain == Journey.WIN and "guia" in o.opened and o.rank_up, "the first win: %s" % [o]); o = Journey.settle(d, c, true, 40); ok(o.gain == Journey.WIN + Journey.MARGIN and Journey.king_ready(d, "tapseac", "basketball"), "a clear win: %s" % [o]); o = Journey.settle(d, c, false, -9); ok(o.gain == Journey.LOSS, "a defeat: %s" % [o])
	var kc := Journey.cfg(d, "tapseac", "basketball", true); o = Journey.settle(d, kc, true, 2); ok(o.crown and o.gain == Journey.CROWN and Journey.rank(d, "tapseac") == 4 and o.fits == ["tile"], "the crown: %s" % [o]); o = Journey.settle(d, kc, true, 2); ok(not o.crown and Journey.crowns(d) == 1 and Journey.rep(d, "tapseac") <= 100, "the same crown twice: %s" % [o])
	for x: Dictionary in [{}, {"place": "moon"}, {"place": "guia", "sport": "football"}, {"place": "tapseac", "sport": "chess"}]: var s := var_to_str(d); o = Journey.settle(d, x, true, 5); ok(o.gain == 0 and var_to_str(d) == s, "a match from elsewhere counts: %s" % [x])
	# ranks and outfits can all be reached with the crowns there are
	var total: int = Places.LIST.reduce(func(a: int, p: Dictionary) -> int: return a + p.sports.size(), 0); ok(Journey.RANKS[-1] <= total and Journey.FITS[-1].crowns <= total, "%d crowns exist" % total); d = Journey.fresh("lok"); var last := 0; var fits := 1
	for p: String in ids: for s: String in Places.by_id(p).sports: d.kings.append(Journey.key(p, s)); ok(Journey.city_rank(d) >= last and Journey.fits(d).size() >= fits, "a crown takes a rank or an outfit away"); last = Journey.city_rank(d); fits = Journey.fits(d).size()
	ok(last == 4 and fits == Journey.FITS.size(), "with every crown rank %d, %d outfits" % [last, fits]); for f: Dictionary in Journey.FITS: d.fit = f.id; ok(Journey.kit(d) == Vector3(f.kit[0], f.kit[1], f.kit[2]), "outfit " + f.id); for l in Tx.LANGS.size(): ok(Wx.TABLE.has("fit." + f.id) and Wx.TABLE["fit." + f.id][l] != "", "no name for the outfit " + f.id)
	# open, or a reason why not
	for i in 300:
		d = Journey.fresh("lok"); for p: String in ids: if rng.randf() < 0.5: d.rep[p] = rng.randi_range(0, 100)
		for p: String in ids: var m := Journey.missing(d, p); ok(m.is_empty() == Journey.is_open(d, p), "%s: open %s, missing %s" % [p, Journey.is_open(d, p), m]); if not m.is_empty(): ok(not Places.ready(m[0]).is_empty() and Journey.rep(d, m[0]) < m[1], "%s waits for %s, which nobody can do" % [p, m])
	# stories: each once, only when its time has come, with words and a teller
	d = Journey.fresh("lok"); ok(Journey.story(d, "tapseac").get("id") == "hello" and Journey.story(d, "guia").is_empty(), "the first story"); Journey.told(d, "hello"); Journey.told(d, "hello"); ok(d.seen == ["hello"] and Journey.story(d, "tapseac").is_empty(), "a story told twice: %s" % [d.seen])
	d.lost["tapseac/basketball"] = 1; ok(Journey.story(d, "tapseac").get("id") == "first_loss", "after a defeat"); d.won["tapseac/basketball"] = 1; ok(Journey.story(d, "tapseac").get("id") == "first_win", "after a win"); d.won["tapseac/football"] = 1; d.kings = Places.LIST.map(func(p: Dictionary) -> String: return p.id + "/" + p.sports[0]) + ["tapseac/football"]; for p: String in ids: d.rep[p] = 100
	ok(Journey.story(d, "tapseac", "cat").is_empty() and Journey.story(d, "tapseac", "kid").get("id") == "crown" and Journey.story(d, "tapseac", "auntie").get("id") == "first_win", "who tells what"); Journey.told(d, "cat"); ok(Journey.mend(JSON.parse_string(JSON.stringify(d))).seen == d.seen, "the save file forgets a story")
	var told := ["hello", "cat"]
	for i in 20:
		var s := Journey.story(d, "tapseac"); if s.is_empty(): break
		ok(not s.id in told, "twice: " + s.id); told.append(s.id); Journey.told(d, s.id)
	var silent := Journey.STORIES.map(func(s: Dictionary) -> String: return s.id).filter(func(i: String) -> bool: return not i in told); ok(silent == ([] if not Places.ready("taipa").is_empty() else ["bridge"]), "stories nobody ever hears: %s" % [silent])          # nobody talks of Taipa before there is a ground
	for s: Dictionary in Journey.STORIES: ok(Places.has(s.place) and Wx.TABLE.has("story." + s.id) and Wx.TABLE.has("by." + s.by), "no words for the story " + s.id)
	# the save file: whatever it holds
	for x: Variant in [null, 7, "x", [], {}, {"rep": 5, "won": [], "kings": {}, "street": 3, "fit": 9, "who": 4, "at": null, "news": "a", "seen": 0}, {"rep": {"tapseac": 1e9, "moon": 5, "guia": -4, "saivan": "a"}, "kings": ["tapseac/basketball", "tapseac/basketball", "guia/football", "a/b/c", 5], "who": "nobody", "fit": "gold", "at": "hacsa", "seen": ["hello", "hello", "nonsense"], "news": ["moon", "guia", "guia"]}]:
		var m := Journey.mend(x, "mika"); ok(m.keys() == Journey.fresh("lok").keys() and m.who == "mika" and Journey.is_open(m, m.at) and Journey.fits(m).has(m.fit), "mended to %s" % [m]); ok(var_to_str(Journey.mend(m, "bao")) == var_to_str(m), "mending twice changes something: %s" % [m]); ok(m.rep.values().all(func(v: Variant) -> bool: return v is int and v >= 0 and v <= 100) and m.kings.size() <= 1 and m.seen.size() <= 1 and m.news.size() <= 1, "left over: %s" % [m])
	print("world_journey: %d checks, %d failed" % [good + bad, bad]); quit(1 if bad else 0)
