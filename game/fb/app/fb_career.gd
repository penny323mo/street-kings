class_name FbCareer
## The football half of one's progress (CR-057): district leagues, growth, feats and records. All of it lives in SaveGame.data.fb; nothing here touches basketball.
const DISTRICTS := [{"pitch": "tapseac", "lv": 0}, {"pitch": "areia", "lv": 1}, {"pitch": "southshore", "lv": 2}, {"pitch": "taipa", "lv": 3}]      # level of the league matches; the final is one higher
const TIME := 120; const TARGET := 3        # of a league match
const FINAL := 3                           # the round after the three of the league
const WIN := 3; const GOLD_WIN := 2; const GOLD_LOSS := 1
const GROW := ["pace", "stamina", "strength", "control", "dribbling", "technique", "passing", "weak_foot", "shooting", "finishing", "tackling", "interception"]
const GROW_MAX := 8; const GROW_TOTAL := 30
const PAST := 20                           # seasons kept
const TOTALS := {"games": 0, "wins": 0, "goals": 0, "assists": 0, "shots": 0, "on_target": 0, "passes": 0, "completed": 0, "dribbles": 0, "nutmegs": 0, "tackles": 0, "interceptions": 0, "blocks": 0, "mvp": 0, "kept": 0, "live": 0, "clean": 0, "best_goals": 0, "row": 0, "best_row": 0}
const FROM_STATS := ["goals", "assists", "shots", "on_target", "passes", "completed", "dribbles", "nutmegs", "tackles", "interceptions", "blocks"]
const FEATS := [
	{"id": "hat", "k": "goals", "n": 3}, {"id": "ast3", "k": "assists", "n": 3}, {"id": "meg", "k": "nutmegs", "n": 1}, {"id": "drb5", "k": "dribbles", "n": 5},
	{"id": "tkl4", "k": "tackles", "n": 4}, {"id": "cut3", "k": "interceptions", "n": 3}, {"id": "blk3", "k": "blocks", "n": 3}, {"id": "pass10", "k": "completed", "n": 10},
	{"id": "clean", "k": "clean", "n": 1}, {"id": "lead3", "k": "lead", "n": 3}, {"id": "lv4", "k": "level", "n": 4}, {"id": "champ", "k": "champ", "n": 1}]
const FRESH := {"totals": TOTALS, "chars": {}, "league": {}, "feats": {}, "near": {}, "season": {}, "past": [], "drill": {}, "best": {}, "duel": {}, "called": {}, "told": {}, "tops": {}, "mates": [], "arts": {}, "hold": {"best": 0}, "setup": {"time": 1, "goal": 1, "pitch": 0}}

static func d() -> Dictionary:
	if not SaveGame.data.fb.has("totals"): SaveGame.data.fb = FRESH.duplicate(true)          # nobody has played football here yet
	return SaveGame.data.fb
static func stars() -> int:
	var n: int = d().feats.size()
	for k: String in d().league: n += int(d().league[k])
	for k: String in d().drill: n += int(d().drill[k])
	return n + FbCalled.total()
static func district(i: int) -> String: return Places.title(DISTRICTS[i].pitch)
static func open_district(i: int) -> bool: return i == 0 or int(d().league.get(str(i - 1), 0)) >= 2

# ---------------------------------------------------------------- growth
static func sheet(id: String) -> Dictionary: var c: Dictionary = d().chars.get(id, {}); return {"points": int(c.get("points", 0)), "earned": int(c.get("earned", 0)), "up": c.get("up", {})}
static func train(id: String, key: String) -> bool:
	var s := sheet(id); var now := int(s.up.get(key, 0))
	if s.points <= 0 or not key in GROW or now >= GROW_MAX or int(FbRoster.by_id(id).fb[key]) + now >= 99: return false
	s.points -= 1; s.up[key] = now + 1; d().chars[id] = s; SaveGame.store(); return true
## Growth points for a character, up to what one can earn in all. Returns how many he got.
static func earn(id: String, n: int) -> int:
	var s := sheet(id); var gain := clampi(n, 0, GROW_TOTAL - int(s.earned))
	if gain > 0: s.points += gain; s.earned += gain; d().chars[id] = s
	return gain
static func reset(id: String) -> void: var s := sheet(id); s.points = s.earned; s.up = {}; d().chars[id] = s; SaveGame.store()
## A character with his football side as it has grown; basketball ratings stay what they are.
static func rated(id: String) -> Dictionary:
	var r := FbRoster.by_id(id); var up: Dictionary = sheet(id).up
	for k: String in up: r.fb[k] = mini(99, int(r.fb[k]) + clampi(int(up[k]), 0, GROW_MAX))
	return r

# ---------------------------------------------------------------- a season: three rounds, then the first two play the final
static func new_season(i: int, me: String) -> Dictionary:
	var rng := RandomNumberGenerator.new(); rng.seed = randi(); var twin := me if me != MyPlayer.ID else MyPlayer.look()
	var all: Array = Roster.LIST.map(func(c: Dictionary) -> String: return c.id).filter(func(c: String) -> bool: return c != twin); _shuffle(all, rng); var teams := []
	for k in 3:                               # three captains, each with two of the others
		var rest := all.filter(func(c: String) -> bool: return c != all[k]); _shuffle(rest, rng); teams.append([all[k], rest[0], rest[1]])
	return {"d": i, "me": me, "seed": rng.randi() & 0x7fffffff, "round": 0, "teams": teams, "rows": [_row(), _row(), _row(), _row()], "foe": 0}
static func _row() -> Dictionary: return {"pts": 0, "w": 0, "l": 0, "gf": 0, "ga": 0}
static func _shuffle(a: Array, rng: RandomNumberGenerator) -> void:
	for i in range(a.size() - 1, 0, -1): var j := rng.randi() % (i + 1); var t: Variant = a[i]; a[i] = a[j]; a[j] = t
static func team_title(s: Dictionary, i: int) -> String: return FbText.s("lg.team", [Roster.title(s.me if i == 0 else s.teams[i - 1][0])])
## Places 0 to 3 in the order of the table: points, then goal difference, then goals.
static func table(s: Dictionary) -> Array:
	var o := [0, 1, 2, 3]; o.sort_custom(func(a: int, b: int) -> bool:
		var x: Dictionary = s.rows[a]; var y: Dictionary = s.rows[b]; var p := [x.pts - y.pts, (x.gf - x.ga) - (y.gf - y.ga), x.gf - y.gf]
		for v: int in p: if v != 0: return v > 0
		return a < b)
	return o
static func foe(s: Dictionary) -> int: return int(s.foe) if int(s.round) == FINAL else int(s.round) + 1
static func level(s: Dictionary) -> int: return mini(DISTRICTS[s.d].lv + int(int(s.round) == FINAL), 4)
## The next match of the season. Who is on neither side of it plays with me.
static func cfg(s: Dictionary) -> Dictionary:
	var away: Array = s.teams[foe(s) - 1]; var twin: String = s.me if s.me != MyPlayer.ID else MyPlayer.look(); var home := [s.me]
	for c in Roster.LIST: if not c.id in away and c.id != twin and home.size() < 3: home.append(c.id)
	return {"sport": "football", "kind": "league", "final": int(s.round) == FINAL, "home": home, "away": away.duplicate(), "level": level(s), "mate_level": AIDirector.mate(level(s)), "pitch": DISTRICTS[s.d].pitch, "time": TIME, "target": TARGET}
static func _book(s: Dictionary, a: int, b: int, ga: int, gb: int, gold: bool) -> void:
	for x: Array in [[a, ga, gb], [b, gb, ga]]:
		var r: Dictionary = s.rows[x[0]]; var won: bool = x[1] > x[2]; r.gf += x[1]; r.ga += x[2]; r.w += int(won); r.l += int(not won); r.pts += (GOLD_WIN if gold else WIN) if won else (GOLD_LOSS if gold else 0)
static func _worth(s: Dictionary, i: int) -> float:
	var v := 0.0; for id: String in s.teams[i - 1]: var f: Dictionary = FbRoster.by_id(id).fb; for k: String in ["pace", "control", "passing", "shooting", "tackling"]: v += float(f[k]) / 15.0
	return v
## A result between two other teams, always the same for one season and round. It is drawn, not played.
static func drawn(s: Dictionary, a: int, b: int) -> Array:
	var rng := RandomNumberGenerator.new(); rng.seed = int(s.seed) * 31 + int(s.round) * 7 + a * 3 + b; var win := rng.randf() < clampf(0.5 + (_worth(s, a) - _worth(s, b)) * 0.02, 0.25, 0.75); var gold := rng.randf() < 0.2
	var lo := rng.randi() % 3; var hi := lo + 1 if gold else rng.randi_range(lo + 1, TARGET); return [hi if win else lo, lo if win else hi, gold]
## My match is over. Returns what it brought: {over, place (0 first), champ, opened (district or -1), stars}.
static func play(s: Dictionary, mine: int, theirs: int, gold: bool) -> Dictionary:
	var out := {"over": false, "place": -1, "champ": false, "opened": -1, "stars": 0}; var i := foe(s)
	if int(s.round) < FINAL:
		_book(s, 0, i, mine, theirs, gold); var o := [1, 2, 3].filter(func(k: int) -> bool: return k != i); var r := drawn(s, o[0], o[1]); _book(s, o[0], o[1], r[0], r[1], r[2]); s.round += 1
		if int(s.round) < FINAL: return out
		var t := table(s); var at := t.find(0)
		if at < 2: s.foe = t[1 - at]; return out          # to the final
		out.place = at
	else: out.place = 0 if mine > theirs else 1
	out.over = true; out.champ = out.place == 0; out.stars = 3 - int(out.place); var was: Array = range(DISTRICTS.size()).filter(open_district); var key := str(int(s.d)); d().league[key] = maxi(int(d().league.get(key, 0)), out.stars)
	for k in range(DISTRICTS.size()): if open_district(k) and not k in was: out.opened = k
	var me: Dictionary = s.rows[0]; d().past.push_front({"d": int(s.d), "me": s.me, "place": int(out.place), "w": me.w + int(int(s.round) == FINAL and out.champ), "l": me.l + int(out.place == 1), "gf": me.gf + (mine if out.place < 2 else 0), "ga": me.ga + (theirs if out.place < 2 else 0)})
	if d().past.size() > PAST: d().past.resize(PAST)
	d().season = {}; return out

# ---------------------------------------------------------------- after a match
## Everything a finished match of the player brings. r: ids, stats, score, won, mvp, kept [ticks], gold. Returns lines for the results.
static func settle(c: Dictionary, r: Dictionary) -> Array:
	var out := []; var t: Dictionary = d().totals; var st: Dictionary = r.stats[0]; var id: String = c.home[0]
	if c.get("kind", "") != "sit" and not c.get("away", []).is_empty(): Met.note(SaveGame.data.met, c.away, r.won, Versus.said(c)); Gossip.note(SaveGame.data.gossip, id, c.away, r.won)          # CR-198, CR-200
	if c.get("kind", "") == "duel":           # one against one keeps its own list: whom one has beaten, and at which level (CR-062)
		var foe_: String = c.away[0]; var lv := int(c.level) + 1
		out += _learn(c, r); if not r.won or lv <= int(d().duel.get(foe_, 0)): return out
		d().duel[foe_] = lv; out.append([FbText.s("line.duel"), FbText.s("line.duel_d", [Roster.title(foe_), Tx.s("level." + str(c.level))])]); var g := earn(id, 1)
		if g > 0: out.append([FbText.s("line.points", [g]), FbText.s("line.points_d", [Roster.title(id)])])
		return out
	if c.get("kind", "") == "sit": return FbCalled.settle(c, r)          # half a match is none: it stays out of the records (CR-083)
	t.games += 1; t.wins += int(r.won); t.mvp += int(r.mvp == 0); t.clean += int(r.won and r.score[1] == 0); t.best_goals = maxi(t.best_goals, int(st.goals)); t.row = t.row + 1 if r.won else 0; t.best_row = maxi(t.best_row, t.row); t.kept += int(r.kept[0]); t.live += int(r.kept[0]) + int(r.kept[1])
	for k: String in FROM_STATS: t[k] += int(st.get(k, 0))
	r["tops"] = Tops.note(d().tops, id, st, Tops.FB)          # CR-139
	var champ := false; if c.get("kind", "") == "crew": out += FbCalled.settle(c, r)
	if c.get("kind", "") == "hold": out += FbHold.settle(c, r)          # CR-206
	if c.get("kind", "") == "league" and not d().season.is_empty():
		var se: Dictionary = d().season; var at: int = se.d; var final_ := int(se.round) == FINAL; var w := play(se, r.score[0], r.score[1], r.get("gold", false)); champ = w.champ
		if w.over: out.append(["★".repeat(w.stars) + "☆".repeat(3 - w.stars), FbText.s("line.place", [district(at), FbText.s("place.%d" % w.place)])])
		elif int(se.round) == FINAL and not final_: out.append([FbText.s("lg.final"), FbText.s("line.final", [team_title(se, se.foe)])])
		else: out.append([FbText.s("lg.title"), FbText.s("line.rank", [table(se).find(0) + 1, int(se.rows[0].pts)])])
		if w.opened >= 0: out.append([FbText.s("line.open"), district(w.opened)])
	out += _learn(c, r)
	var close := {}
	for x in FEATS:
		if d().feats.has(x.id): continue
		var v: int = {"clean": int(r.won and r.score[1] == 0), "lead": r.score[0] - r.score[1], "level": int(c.get("level", 0)) if r.won else 0, "champ": int(champ)}.get(x.k, int(st.get(x.k, 0)))
		if v < x.n: Career.keep_near(d().near, x, v); close = Career.closer(close, x, v); continue
		d().feats[x.id] = 1; d().near.erase(x.id); out.append([FbText.s("line.feat"), FbText.s("feat." + x.id)])
	if not close.is_empty(): out.append(Career.close_line(FbText.s("feat." + close.x.id), FbText.s("feat_d." + close.x.id), close))
	var gain := earn(id, 2 if r.won else 1)
	if gain > 0: out.append([FbText.s("line.points", [gain]), FbText.s("line.points_d", [Roster.title(id)])])
	return out

static func _learn(c: Dictionary, r: Dictionary) -> Array: return Cheers.learn(c.get("away", []), r.stats.slice(c.home.size()).map(func(s: Dictionary) -> int: return int(s.get("goals", 0)))) if r.won else []          # CR-131

# ---------------------------------------------------------------- what a file may say
## Every value inside its range and every name known. What is broken becomes its default, what stands beside it is kept.
static func mend(raw: Variant, who: Array) -> Dictionary:
	var g: Dictionary = raw if raw is Dictionary else {}; var r := FRESH.duplicate(true)
	if g.get("totals") is Dictionary: for k: String in TOTALS: if SaveGame._in(g.totals.get(k), 0, 1e9): r.totals[k] = int(g.totals[k])
	if g.get("setup") is Dictionary: for k: String in r.setup: if SaveGame._in(g.setup.get(k), 0, 3): r.setup[k] = int(g.setup[k])
	if g.get("mates") is Array: for m: Variant in g.mates: if m is String and r.mates.size() < 2 and not m in r.mates and Roster.LIST.any(func(c: Dictionary) -> bool: return c.id == m): r.mates.append(m)
	if g.get("league") is Dictionary: r.league = SaveGame._known(g.league, func(k: String) -> bool: return k.is_valid_int() and str(int(k)) == k and int(k) in range(DISTRICTS.size()), 0, 3)
	if g.get("feats") is Dictionary: r.feats = SaveGame._known(g.feats, func(k: String) -> bool: return FEATS.any(func(f: Dictionary) -> bool: return f.id == k), 1, 1)
	r.near = Career.mend_near(g.get("near"), FEATS, r.feats)
	if g.get("chars") is Dictionary:
		for id: Variant in g.chars:
			var c: Variant = g.chars[id]
			if not id in who or not c is Dictionary: continue
			var up := SaveGame._known(c.get("up") if c.get("up") is Dictionary else {}, func(x: String) -> bool: return x in GROW, 1, GROW_MAX); var used := 0
			for x: String in up: used += up[x]
			if used > GROW_TOTAL: up = {}; used = 0
			var pts: int = int(c.points) if SaveGame._in(c.get("points"), 0, GROW_TOTAL - used) else 0; var got: int = int(c.earned) if SaveGame._in(c.get("earned"), used, GROW_TOTAL) else used + pts; r.chars[id] = {"points": got - used, "earned": got, "up": up}
	if g.get("past") is Array:
		for p: Variant in g.past:
			if p is Dictionary and r.past.size() < PAST and p.get("me") in who and SaveGame._in(p.get("d"), 0, DISTRICTS.size() - 1) and SaveGame._in(p.get("place"), 0, 3) and ["w", "l", "gf", "ga"].all(func(k: String) -> bool: return SaveGame._in(p.get(k), 0, 99)): r.past.append({"d": int(p.d), "me": p.me, "place": int(p.place), "w": int(p.w), "l": int(p.l), "gf": int(p.gf), "ga": int(p.ga)})
	for x: Array in [["drill", 3], ["best", 999]]: if g.get(x[0]) is Dictionary: r[x[0]] = SaveGame._known(g[x[0]], func(k: String) -> bool: return not FbDrill.by_id(k).is_empty(), 1, x[1])
	if g.get("duel") is Dictionary: r.duel = SaveGame._known(g.duel, func(k: String) -> bool: return Roster.LIST.any(func(c: Dictionary) -> bool: return c.id == k), 1, 5)
	if g.get("called") is Dictionary: r.called = SaveGame._known(g.called, func(k: String) -> bool: return not FbCalled.by_id(k).is_empty(), 1, 3)
	if g.get("told") is Dictionary: r.told = SaveGame._known(g.told, func(k: String) -> bool: return not FbTips.by_id(k).is_empty(), 1, FbTips.TIMES)
	if g.get("hold") is Dictionary and SaveGame._in(g.hold.get("best"), 0, 1e6): r.hold.best = int(g.hold.best)
	r.tops = Tops.mend(g.get("tops"), who, Tops.FB); r.arts = SkillBook.mend(g.get("arts"), who, true); r.season = _season(g.get("season"), who); return r
## A season that does not add up is dropped as a whole: half of one cannot be played on.
static func _season(raw: Variant, who: Array) -> Dictionary:
	if not raw is Dictionary or raw.is_empty(): return {}
	var g: Dictionary = raw
	if not (g.get("me") in who and SaveGame._in(g.get("d"), 0, DISTRICTS.size() - 1) and SaveGame._in(g.get("seed"), 0, 0x7fffffff) and SaveGame._in(g.get("round"), 0, FINAL) and SaveGame._in(g.get("foe"), 0, 3) and g.get("teams") is Array and g.teams.size() == 3 and g.get("rows") is Array and g.rows.size() == 4): return {}
	if int(g.round) == FINAL and int(g.foe) < 1: return {}
	var twin: String = g.me if g.me != MyPlayer.ID else MyPlayer.look(); var ids: Array = Roster.LIST.map(func(c: Dictionary) -> String: return c.id); var s := {"d": int(g.d), "me": g.me, "seed": int(g.seed), "round": int(g.round), "foe": int(g.foe), "teams": [], "rows": []}
	for t: Variant in g.teams:
		if not t is Array or t.size() != 3 or not t.all(func(x: Variant) -> bool: return x is String and x in ids and x != twin) or t[0] == t[1] or t[1] == t[2] or t[0] == t[2]: return {}
		s.teams.append(t.duplicate())
	for t: Variant in g.rows:
		if not t is Dictionary: return {}
		var row := _row(); for k: String in row: if SaveGame._in(t.get(k), 0, 99): row[k] = int(t[k])
		s.rows.append(row)
	return s
