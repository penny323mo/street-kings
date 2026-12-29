class_name Records
## Turns a finished match into saved totals and the results screen content.
static func finish(cfg: Dictionary, s: MatchSim, rec: Replay = null) -> Dictionary:
	var aim := Goals.next()
	if cfg.kind == "clutch": var was := int(Career.sheet(cfg.home[0]).earned); var c := _sheet(cfg, s, rec, Clutch.settle(cfg, s.winner == 0) + SkillBook.note(cfg.home[0], s.players[0].used, was)); c["goal"] = Goals.moved(aim, Goals.next()); SaveGame.store(); return c          # the last seconds are no whole match: nothing of them is counted (CR-084)
	var st: Dictionary = s.stats[0]; var won := s.winner == 0; var t: Dictionary = SaveGame.data.totals
	t.games += 1; t.wins += int(won); Met.note(SaveGame.data.met, cfg.away, won, Versus.said(cfg)); Gossip.note(SaveGame.data.gossip, cfg.home[0], cfg.away, won)          # CR-198, CR-200
	for k: String in ["pts", "fgm", "fga", "tpm", "tpa", "reb", "ast", "stl", "blk", "tov", "dunk", "perfect"]: t[k] += st[k]
	t.best_pts = maxi(t.best_pts, st.pts); t.streak = t.streak + 1 if won else 0; t.best_streak = maxi(t.best_streak, t.streak)
	var had := int(Career.sheet(cfg.home[0]).earned); var end_ := FinaleView.open(false); var got := Career.settle(cfg, s); if won: for l: Array in Cheers.learn(cfg.away, s.stats.slice(cfg.home.size()).map(func(x: Dictionary) -> int: return int(x.pts))): got.insert(mini(1, got.size()), l)          # CR-131
	got.append_array(SkillBook.note(cfg.home[0], s.players[0].used, had))          # CR-141
	var r := _sheet(cfg, s, rec, got); r["tops"] = Tops.note(SaveGame.data.tops, cfg.home[0], st, Tops.BB); r["finale"] = not end_ and FinaleView.open(false)          # CR-195
	if cfg.kind == "world": r["world"] = Journey.settle(Journey.of(SaveGame.data.world, cfg.home[0]), cfg, won, absi(s.score[0] - s.score[1])); r.lines = Career.world_lines(cfg, r.world) + r.lines
	if cfg.kind == "quick":                       # matches in a row on this level, for the advice on the result screen (CR-029 A7)
		if t.row_level != cfg.level: t.row_level = cfg.level; t.row_won = 0; t.row_lost = 0
		t.row_won = t.row_won + 1 if won else 0; t.row_lost = 0 if won else t.row_lost + 1
	if cfg.kind == "duel" and won and int(cfg.level) + 1 > int(SaveGame.data.duel.get(cfg.away[0], 0)):          # whom one has beaten alone, and at which level (CR-233)
		SaveGame.data.duel[cfg.away[0]] = int(cfg.level) + 1; r.lines.append([FbText.s("line.duel"), FbText.s("line.duel_d", [Roster.title(cfg.away[0]), Tx.s("level." + str(cfg.level))])])
	if cfg.kind == "htc":
		if won: cfg.run.streak += 1; SaveGame.data.htc.best = maxi(SaveGame.data.htc.best, cfg.run.streak)
		else: cfg.run["over"] = true
	r["goal"] = Goals.moved(aim, Goals.next()); SaveGame.store(); return r
static func _sheet(cfg: Dictionary, s: MatchSim, rec: Replay, lines: Array) -> Dictionary: return {"cfg": cfg, "won": s.winner == 0, "score": s.score.duplicate(), "stats": s.stats.duplicate(true), "ids": s.players.map(func(p: PlayerSim) -> String: return p.data.id), "teams": s.players.map(func(p: PlayerSim) -> int: return p.team), "mvp": mvp(s), "why": s.over_reason, "rec": rec, "lines": lines}
## A shooting contest (CR-066) has its own book: nothing of it goes into the totals of the matches.
static func shootout(cfg: Dictionary, s: MatchSim) -> Dictionary:
	var f: ShootField = cfg.field; var c := s.contest; var b: Dictionary = SaveGame.data.shoot; f.mine = {"pts": c.pts, "got": c.got.duplicate(true)}; var r := {"cfg": cfg, "pts": c.pts, "rank": f.rank(), "new": c.pts > int(b.best), "table": f.table()}
	b.best = maxi(int(b.best), c.pts); b.played += 1; b.wins += int(r.rank == 1); SaveGame.store(); return r
## The level a player should try next: one down after two defeats in a row, one up after three wins in a row, otherwise the same (CR-029 A7).
static func advice(cfg: Dictionary) -> int:
	var t: Dictionary = SaveGame.data.totals; var lv: int = cfg.get("level", 0)
	if cfg.get("kind", "") != "quick" or t.row_level != lv: return lv
	return maxi(lv - 1, 0) if t.row_lost >= 2 else (mini(lv + 1, AIDirector.LEVELS.size() - 1) if t.row_won >= 3 else lv)
## Leaving a hold-the-court match, or starting it again, is a defeat: the run ends and nothing is earned.
static func forfeit(cfg: Dictionary) -> bool:
	if not cfg.get("kind", "") in ["htc", "hold"] or cfg.run.get("over", false): return false
	cfg.run["over"] = true; var foot := FbHold.is_run(cfg.run); var t: Dictionary = FbCareer.d().totals if foot else SaveGame.data.totals          # each sport has a book of its own
	t.games += 1; t["row" if foot else "streak"] = 0; SaveGame.store(); return true
static func value(d: Dictionary) -> float: return d.pts + 0.7 * d.reb + 0.9 * d.ast + 1.2 * d.stl + 1.2 * d.blk - 0.7 * d.tov - 0.35 * (d.fga - d.fgm)
static func mvp(s: MatchSim) -> int:
	var b := -1
	for i in s.players.size(): if s.players[i].team == s.winner and (b < 0 or value(s.stats[i]) > value(s.stats[b])): b = i
	return b
