extends SceneTree
## CR-057: football seasons, growth, feats and their place in the save. godot --headless --path game -s ../tests/fb_career.gd ; exit 1 on failure.
## C1 2,000 seasons add up and nobody plays on both sides. C2 growth stays inside its limits and out of basketball. C3 old, broken and repeated saves. C4 feats and records. C5 results between the others.
var bad := 0; var n := 0
func ok(c: bool, t: String, s := "") -> void: n += 1; bad += int(not c); print("%s %s  %s" % ["PASS" if c else "FAIL", t, s])
func same(a: Variant, b: Variant) -> bool: return JSON.stringify(a, "", true) == JSON.stringify(b, "", true)
func stat(more := {}) -> Dictionary:
	var s := {}
	for k: String in FbCareer.FROM_STATS: s[k] = int(more.get(k, 0))
	return s
func res(a: int, b: int, more := {}, gold := false, mvp := 0) -> Dictionary: return {"score": [a, b], "won": a > b, "mvp": mvp, "kept": [600, 400], "gold": gold, "stats": [stat(more)]}
func _initialize() -> void:
	SaveGame.path = "user://test_fb_career.json"; seed(57); var rng := RandomNumberGenerator.new(); rng.seed = 57
	_seasons(rng); _growth(); _save(rng); _feats(); _others()
	for x: String in ["", ".bak", ".bak2", ".tmp", ".damaged"]: if FileAccess.file_exists(SaveGame.path + x): DirAccess.remove_absolute(ProjectSettings.globalize_path(SaveGame.path + x))
	print("fb_career: %d checks, %d failed" % [n, bad]); quit(int(bad > 0))
func fresh() -> void: SaveGame.data = SaveGame.DEFAULTS.duplicate(true)
func _seasons(rng: RandomNumberGenerator) -> void:
	var twins := 0; var sums := 0; var long := 0; var places := [0, 0, 0, 0]; var self_ := 0; var changed := 0; var levels := 0; var order := 0; var stopped := 0
	for g in 2000:
		fresh(); var i := g % 4; var me: String = Roster.LIST[g % 6].id; FbCareer.d().season = FbCareer.new_season(i, me); var m := 0; var w := {}; var out: Variant = null
		while m < 5:
			var s: Dictionary = FbCareer.d().season; if s.is_empty(): break
			var c := FbCareer.cfg(s); var all := {}; for x: String in c.home + c.away: all[x] = 1
			twins += int(all.size() != 6 or c.home[0] != me or c.home.size() != 3); self_ += int(FbCareer.foe(s) < 1); levels += int(c.level != mini(FbCareer.DISTRICTS[i].lv + int(m == 3), 4)); m += 1
			var a := rng.randi() % 4; var b := rng.randi() % 4; if a == b: a += 1
			# what a reload would give is what is played on
			var again: Dictionary = FbCareer.mend(JSON.parse_string(JSON.stringify(SaveGame.data.fb)), Roster.LIST.map(func(q: Dictionary) -> String: return q.id)); changed += int(not same(again, SaveGame.data.fb)); SaveGame.data.fb = again; s = FbCareer.d().season
			w = FbCareer.play(s, a, b, absi(a - b) == 1 and rng.randf() < 0.4)
			if not w.over:
				var W := 0; var L := 0; var F := 0; var A := 0; var P := 0
				for r: Dictionary in s.rows: W += r.w; L += r.l; F += r.gf; A += r.ga; P += r.pts
				sums += int(W != L or W != 2 * mini(int(s.round), 3) or F != A or P != 3 * W); var t := FbCareer.table(s)
				for k in 3: order += int(s.rows[t[k]].pts < s.rows[t[k + 1]].pts)
		long += int(m > 4 or m < 3); stopped += int(not w.get("over", false)); if w.get("over", false): places[w.place] += 1; order += int(w.stars != 3 - w.place or FbCareer.d().past.size() != 1 or FbCareer.d().past[0].place != w.place)
	ok(twins == 0 and self_ == 0, "C1 six different people, mine first, never against myself", "%d, %d" % [twins, self_]); ok(sums == 0 and order == 0, "C1 the table adds up and is in order", "%d, %d" % [sums, order]); ok(long == 0 and stopped == 0, "C1 three or four matches, then it is over", "%d, %d" % [long, stopped]); ok(places.all(func(x: int) -> bool: return x > 100), "C1 every place is possible", str(places)); ok(changed == 0, "C1 a season goes through the file unchanged", str(changed)); ok(levels == 0, "C1 the final is one level higher", str(levels))
	fresh(); ok(range(4).map(FbCareer.open_district) == [true, false, false, false], "C1 only the first district is open"); FbCareer.d().season = FbCareer.new_season(0, "lok"); var o := {}
	while not FbCareer.d().season.is_empty(): o = FbCareer.play(FbCareer.d().season, 3, 0, false)
	ok(o.champ and o.opened == 1 and FbCareer.open_district(1) and FbCareer.stars() == 3, "C1 champions: three stars and the next district", str(o)); FbCareer.d().season = FbCareer.new_season(0, "lok")
	while not FbCareer.d().season.is_empty(): FbCareer.play(FbCareer.d().season, 0, 3, false)
	ok(FbCareer.stars() == 3 and FbCareer.d().past.size() == 2, "C1 a bad season takes nothing away")
	for i in 30:
		FbCareer.d().season = FbCareer.new_season(0, "lok")
		while not FbCareer.d().season.is_empty(): FbCareer.play(FbCareer.d().season, 0, 3, false)
	ok(FbCareer.d().past.size() == FbCareer.PAST, "C1 twenty seasons are kept", str(FbCareer.d().past.size()))
func _growth() -> void:
	fresh(); var c := {"kind": "football", "home": ["bao", "lok", "mika"], "away": ["rocco", "imani", "chiu"], "level": 1}; var before := SaveGame.data.duplicate(true); before.erase("fb"); before.erase("cheers"); var met_: Dictionary = before.met; before.erase("met"); var heard: Dictionary = before.gossip; before.erase("gossip"); var body := Career.rated("bao")
	for i in 40: FbCareer.settle(c, res(2, 1))
	var s := FbCareer.sheet("bao"); ok(s.earned == FbCareer.GROW_TOTAL and s.points == FbCareer.GROW_TOTAL, "C2 thirty points at most", str(s)); var base: int = FbRoster.FB.bao.pace
	for i in 12: FbCareer.train("bao", "pace")
	s = FbCareer.sheet("bao"); ok(s.up.pace == FbCareer.GROW_MAX and s.points == 22 and FbCareer.rated("bao").fb.pace == base + 8, "C2 eight on one rating at most", str(s)); ok(FbRoster.FB.bao.pace == base and FbCareer.rated("mika").fb == FbRoster.FB.mika, "C2 nobody else grows, the table stays")
	ok(not FbCareer.train("bao", "three") and not FbCareer.train("lok", "pace"), "C2 no foreign rating, no points no growth"); for i in 9: FbCareer.train("bao", "shooting")
	ok(FbCareer.rated("bao").fb.shooting <= 99, "C2 never above 99", str(FbCareer.rated("bao").fb.shooting)); var now := SaveGame.data.duplicate(true); now.erase("fb"); var ch: Dictionary = now.cheers; now.erase("cheers"); var met2: Dictionary = now.met; now.erase("met"); var heard2: Dictionary = now.gossip; now.erase("gossip"); ok(same(before, now) and same(body, Career.rated("bao")), "C2 basketball is as it was")
	ok(met_.is_empty() and heard.is_empty() and met2.size() == 3 and c.away.all(func(x: String) -> bool: return Met.count(met2, x) == 40) and heard2.keys() == ["bao"], "C2 the three he played remember all forty matches, and the neighbours speak of him alone (CR-198, CR-200)", str(met2.keys(), heard2.keys()))
	ok(ch.use.is_empty() and ch.got.size() == 3 and c.away.all(func(x: String) -> bool: return ch.got.has(x)), "C2 what both sports share: the cheers of the three he has beaten, nothing else (CR-131)", str(ch)); FbCareer.reset("bao"); ok(FbCareer.sheet("bao").points == 30 and FbCareer.sheet("bao").up.is_empty(), "C2 all points come back")
	var kept: Dictionary = SaveGame.data.fb.duplicate(true); Career.train("bao", "three"); SaveGame.data.totals.games += 5; SaveGame.data.chars["bao"] = {"points": 3, "earned": 5, "up": {"dunk": 2}}; ok(same(kept, SaveGame.data.fb), "C2 and basketball leaves football alone")
func _save(rng: RandomNumberGenerator) -> void:
	# a save from before football
	fresh(); SaveGame.data.totals.games = 44; SaveGame.data.career = {"0": 3, "1": 2}; SaveGame.data.chars = {"lok": {"points": 2, "earned": 6, "up": {"three": 4}}}; SaveGame.data.world = {"me": "lok", "by": {"lok": Journey.fresh("lok")}}; var old := SaveGame.data.duplicate(true); old.erase("fb"); old.last.erase("sport"); var r := SaveGame.decode(SaveGame.encode(old)); var got: Dictionary = r.data.duplicate(true); got.erase("fb"); got.last.erase("sport")
	ok(r.ok and same(got, JSON.parse_string(JSON.stringify(old))) or same(JSON.parse_string(JSON.stringify(got)), JSON.parse_string(JSON.stringify(old))), "C3 an old save opens and its basketball is the same"); ok(r.data.last.sport == "basketball" and FbCareer.mend(r.data.fb, []).totals.games == 0, "C3 football starts from nothing")
	SaveGame.data = r.data; FbCareer.d().season = FbCareer.new_season(2, "chiu"); FbCareer.play(FbCareer.d().season, 2, 1, true); FbCareer.settle({"kind": "football", "home": ["chiu"], "level": 4}, res(3, 0, {"goals": 3, "passes": 12, "completed": 11})); FbCareer.train("chiu", "pace"); SaveGame.data.last.sport = "football"
	var a: Dictionary = SaveGame.decode(SaveGame.encode(SaveGame.data)).data; var b: Dictionary = SaveGame.decode(SaveGame.encode(a)).data; ok(same(a, SaveGame.data) and same(a, b), "C3 saving again and again changes nothing"); var code := SaveGame.to_code(); var was := SaveGame.data.duplicate(true); fresh(); ok(SaveGame.from_code(code) == "" and same(SaveGame.data, was), "C3 football goes along in the save code")
	# a file with something wrong in it, 4,000 times
	var good: Dictionary = JSON.parse_string(JSON.stringify(was)); var wrong := 0; var hoop := 0; var junk := [null, -1, 1e12, "x", [], {}, true, 0.5, [[]], {"a": 1}, "lok", NAN]; var why := ""
	for i in 4000:
		var x: Dictionary = good.duplicate(true); for k in 1 + i % 3: _spoil(x.fb, rng, junk)
		var d := FbCareer.mend(x.fb, ["lok", "mika", "rocco", "imani", "chiu", "bao"]); var e := _legal(d); if e != "": wrong += 1; why = e
		if i % 100 == 0: var f: Dictionary = SaveGame.decode(SaveGame.encode(x)).data; var h := f.duplicate(true); h.erase("fb"); var h2 := was.duplicate(true); h2.erase("fb"); hoop += int(not same(h, h2))
	ok(wrong == 0, "C3 whatever the file says, what comes out can be played", "%d %s" % [wrong, why]); ok(hoop == 0, "C3 and basketball beside it is untouched", str(hoop)); ok(FbCareer.mend(good.fb, ["lok"]).season.is_empty(), "C3 a season of somebody who is not there is dropped")
	var half: Dictionary = good.fb.duplicate(true); half.totals.goals = "many"; var m := FbCareer.mend(half, ["chiu", "lok", "mika", "rocco", "imani", "bao"]); ok(m.totals.goals == 0 and m.totals.games == 1 and not m.season.is_empty() and m.chars.chiu.up.pace == 1, "C3 one bad number costs only itself", str(m.totals))
func _spoil(v: Variant, rng: RandomNumberGenerator, junk: Array) -> void:
	var keys: Array = v.keys() if v is Dictionary else range(v.size()); if keys.is_empty(): return
	var k: Variant = keys[rng.randi() % keys.size()]
	if (v[k] is Dictionary or v[k] is Array) and rng.randf() < 0.75: _spoil(v[k], rng, junk)
	elif rng.randf() < 0.2 and v is Dictionary: v.erase(k)
	else: v[k] = junk[rng.randi() % junk.size()]
func _legal(d: Dictionary) -> String:
	SaveGame.data.fb = d
	for k: String in FbCareer.TOTALS:
		if not d.totals.get(k) is int or d.totals[k] < 0: return "total " + k
	for id: String in d.chars:
		var c: Dictionary = d.chars[id]; var u := 0
		for k: String in c.up: u += c.up[k]
		if c.points + u != c.earned or c.earned > 30: return "growth " + id
	for k: String in d.near: if d.feats.has(k) or not FbCareer.FEATS.any(func(x: Dictionary) -> bool: return x.id == k and d.near[k] is int and d.near[k] >= 1 and d.near[k] < x.n): return "near " + k
	if d.past.size() > 20: return "past"
	if d.season.is_empty(): return ""
	var i := 0
	while not FbCareer.d().season.is_empty() and i < 6:
		var c := FbCareer.cfg(d.season); i += 1
		if c.home.size() != 3 or c.away.size() != 3 or c.home.any(func(x: String) -> bool: return x in c.away): return "line-up"
		FbCareer.play(d.season, 1, 0, false)
	return "" if i <= 4 else "endless"
func _feats() -> void:
	fresh(); var c := {"kind": "football", "home": ["lok"], "level": 4}; FbCareer.settle(c, res(0, 3, {"goals": 0}, false, 4)); ok(FbCareer.d().feats.is_empty() and FbCareer.d().totals.games == 1 and FbCareer.d().totals.wins == 0, "C4 a bad match brings no feat")
	FbCareer.settle(c, res(5, 0, {"goals": 3, "assists": 3, "nutmegs": 1, "dribbles": 5, "tackles": 4, "interceptions": 3, "blocks": 3, "completed": 10, "passes": 12, "shots": 6, "on_target": 5})); var f: Dictionary = FbCareer.d().feats; ok(f.size() == 11 and not f.has("champ"), "C4 eleven in one great match", str(f.keys())); var t: Dictionary = FbCareer.d().totals
	ok(t.goals == 3 and t.best_goals == 3 and t.kept == 1200 and t.live == 2000 and t.clean == 1 and t.row == 1 and t.mvp == 1, "C4 the records add up", str(t)); FbCareer.d().season = FbCareer.new_season(0, "lok"); c.kind = "league"; var l := []
	while not FbCareer.d().season.is_empty(): l = FbCareer.settle(c, res(3, 1))
	ok(FbCareer.d().feats.has("champ") and l[0][0] == "★★★", "C4 champions of a district", str(l)); ok(FbCareer.FEATS.all(func(x: Dictionary) -> bool: return FbText.TABLE.has("feat." + x.id) and FbText.TABLE.has("feat_d." + x.id)) and FbCareer.GROW.all(func(x: String) -> bool: return FbText.TABLE.has("grow." + x) and x in FbRoster.KEYS), "C4 every feat and rating has its words")
func _others() -> void:
	fresh(); var s := FbCareer.new_season(1, "lok"); var hi := 0; var odd := 0; s.teams = [["chiu", "mika", "rocco"], ["bao", "imani", "rocco"], ["bao", "imani", "mika"]]
	for i in 3000: s.seed = i * 97; var r := FbCareer.drawn(s, 1, 2); odd += int(r[0] == r[1] or maxi(r[0], r[1]) > FbCareer.TARGET or mini(r[0], r[1]) < 0 or not same(r, FbCareer.drawn(s, 1, 2)) or r[2] and absi(r[0] - r[1]) != 1); hi += int((r[0] > r[1]) == (FbCareer._worth(s, 1) > FbCareer._worth(s, 2)))
	ok(odd == 0, "C5 a result one could see on a pitch, the same every time", str(odd)); ok(hi > 1560 and hi < 2300, "C5 the better team wins more often, not always", "%d of 3000, %.1f against %.1f" % [hi, FbCareer._worth(s, 1), FbCareer._worth(s, 2)])
