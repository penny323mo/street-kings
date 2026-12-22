class_name Career
## Structured play: the street road (12 stages), hold the court, challenges, character growth, chemistry and unlocks.
const STAGES := [
	{"t": "街口熱身", "n": 1, "lv": 0, "court": "macau", "away": ["mika"], "target": 7, "goal": ["pts", 7, "自己取 7 分"]},
	{"t": "兄弟搭檔", "n": 2, "lv": 0, "court": "macau", "away": ["mika", "rocco"], "target": 9, "goal": ["ast", 2, "2 次助攻"]},
	{"t": "騎樓三人賽", "n": 3, "lv": 1, "court": "macau", "away": ["mika", "imani", "chiu"], "target": 11, "goal": ["reb", 3, "3 個籃板"]},
	{"t": "舊城之戰", "n": 3, "lv": 1, "court": "macau", "away": ["rocco", "imani", "bao"], "target": 11, "goal": ["stl", 1, "1 次抄截"], "boss": true},
	{"t": "碼頭夜場", "n": 3, "lv": 1, "court": "harbor", "away": ["mika", "rocco", "bao"], "target": 11, "goal": ["tpm", 1, "投入 1 個三分"]},
	{"t": "貨櫃單挑", "n": 1, "lv": 2, "court": "harbor", "away": ["rocco"], "target": 9, "goal": ["perfect", 2, "2 次完美出手"]},
	{"t": "潮汐快攻", "n": 3, "lv": 2, "court": "harbor", "away": ["lok", "imani", "chiu"], "target": 0, "time": 120, "goal": ["pts", 6, "兩分鐘內取 6 分"]},
	{"t": "碼頭之王", "n": 3, "lv": 2, "court": "harbor", "away": ["rocco", "chiu", "bao"], "target": 15, "goal": ["ast", 3, "3 次助攻"], "boss": true},
	{"t": "晨光天台", "n": 2, "lv": 3, "court": "rooftop", "away": ["imani", "bao"], "target": 11, "goal": ["blk", 1, "1 次封阻"]},
	{"t": "高樓三分戰", "n": 3, "lv": 3, "court": "rooftop", "away": ["lok", "mika", "chiu"], "target": 15, "goal": ["tpm", 2, "投入 2 個三分"]},
	{"t": "宿敵單挑", "n": 1, "lv": 4, "court": "rooftop", "away": ["imani"], "target": 11, "goal": ["tov", -1, "失誤不多於 1 次"]},
	{"t": "街頭王者", "n": 3, "lv": 4, "court": "rooftop", "away": ["rocco", "imani", "bao"], "target": 21, "goal": ["pts", 8, "自己取 8 分"], "boss": true}]
const CHALLENGES := [
	{"id": "tri3", "t": "神射手", "d": "單場投入 3 個三分", "k": "tpm", "n": 3}, {"id": "ast5", "t": "穿針引線", "d": "單場 5 次助攻", "k": "ast", "n": 5}, {"id": "reb6", "t": "籃下霸主", "d": "單場 6 個籃板", "k": "reb", "n": 6},
	{"id": "blk3", "t": "禁區鐵門", "d": "單場 3 次封阻", "k": "blk", "n": 3}, {"id": "stl3", "t": "快手", "d": "單場 3 次抄截", "k": "stl", "n": 3}, {"id": "perf5", "t": "節拍大師", "d": "單場 5 次完美出手", "k": "perfect", "n": 5},
	{"id": "dunk2", "t": "起飛", "d": "單場 2 次入樽", "k": "dunk", "n": 2}, {"id": "pts11", "t": "一人球隊", "d": "單場取 11 分", "k": "pts", "n": 11}, {"id": "clean", "t": "滴水不漏", "d": "三對三零失誤勝出", "k": "clean", "n": 1},
	{"id": "lead8", "t": "大比數", "d": "贏對手 8 分以上", "k": "lead", "n": 8}, {"id": "l4", "t": "擊敗球王", "d": "在球王難度勝出", "k": "level", "n": 4}, {"id": "htc5", "t": "守擂五關", "d": "守擂連勝 5 場", "k": "streak", "n": 5}]
const BALLS := [{"id": "classic", "t": "經典橙", "need": 0, "a": "db4d12", "b": "1a0d0d"}, {"id": "teal", "t": "海水藍", "need": 4, "a": "1fa39a", "b": "0c2430"}, {"id": "gold", "t": "鍍金", "need": 12, "a": "e8b42e", "b": "4a2c08"}, {"id": "night", "t": "夜光紫", "need": 20, "a": "5a35b8", "b": "7ff5ea"}, {"id": "king", "t": "王者紅", "need": 30, "a": "c02a2a", "b": "f4d27a"}]
const COURT_NEED := {"macau": 0, "harbor": 4, "rooftop": 12}
const GROW_MAX := 8                        # largest gain of one rating
const GROW_TOTAL := 30                     # points one character can spend, reached after about 15 matches
const GROW := [["speed", "速度"], ["handle", "運球"], ["passing", "傳球"], ["mid", "中投"], ["three", "三分"], ["layup", "上籃"], ["dunk", "入樽"], ["defense", "防守"], ["steal", "抄截"], ["block", "封阻"], ["rebound", "籃板"], ["vertical", "彈跳"]]
const CARDS := [
	{"id": "legs", "t": "輕功鞋", "d": "全隊速度、加速 +5", "k": {"speed": 5, "accel": 5}}, {"id": "range", "t": "準星", "d": "全隊三分、中投 +6", "k": {"three": 6, "mid": 6}}, {"id": "wall", "t": "鐵閘", "d": "全隊防守、封阻 +7", "k": {"defense": 7, "block": 7}},
	{"id": "glass", "t": "籃板手套", "d": "全隊籃板、彈跳 +7", "k": {"rebound": 7, "vertical": 7}}, {"id": "silk", "t": "絲滑", "d": "全隊運球、傳球 +7", "k": {"handle": 7, "passing": 7}}, {"id": "rim", "t": "破框", "d": "全隊上籃、入樽 +7", "k": {"layup": 7, "dunk": 7}}, {"id": "thief", "t": "三隻手", "d": "全隊抄截 +10", "k": {"steal": 10}}]

static func d() -> Dictionary: return SaveGame.data
static func stars() -> int:
	var n := 0
	for k in d().career: n += int(d().career[k])
	return n + d().challenges.size()
static func open_stage(i: int) -> bool: return i == 0 or int(d().career.get(str(i - 1), 0)) > 0
static func court_open(c: String) -> bool: return stars() >= COURT_NEED[c]

# ---------------------------------------------------------------- characters
static func sheet(id: String) -> Dictionary:
	var c: Dictionary = d().chars.get(id, {}); return {"points": int(c.get("points", 0)), "earned": int(c.get("earned", 0)), "up": c.get("up", {})}
static func put(id: String, s: Dictionary) -> void: d().chars[id] = s
static func train(id: String, key: String) -> bool:
	var s := sheet(id); var now := int(s.up.get(key, 0))
	if s.points <= 0 or now >= GROW_MAX or Roster.by_id(id)[key] + now >= 99: return false
	s.points -= 1; s.up[key] = now + 1; put(id, s); SaveGame.store(); return true
static func reset(id: String) -> void: var s := sheet(id); s.points = s.earned; s.up = {}; put(id, s); SaveGame.store()
## Ratings used by the player's own team: base, growth and the cards of the current run.
static func rated(id: String, cards := []) -> Dictionary:
	var r := Roster.by_id(id).duplicate(true); var up: Dictionary = sheet(id).up
	for k: String in up: if r.has(k): r[k] = mini(99, r[k] + clampi(int(up[k]), 0, GROW_MAX))
	for c in cards:
		for x in CARDS: if x.id == c: for k: String in x.k: r[k] = mini(99, r[k] + x.k[k])
	return r

static func boosted(d_: Dictionary, add: int) -> Dictionary:
	var r := d_.duplicate(true)
	for k: String in Roster.KEYS: r[k] = mini(99, r[k] + add)
	return r

# ---------------------------------------------------------------- chemistry: matches played together, 0..3
static func pair(a: String, b: String) -> String: return a + "+" + b if a < b else b + "+" + a
static func chem(a: String, b: String) -> int: var n := int(d().chem.get(pair(a, b), 0)); return 3 if n >= 12 else (2 if n >= 6 else (1 if n >= 2 else 0))
static func team_chem(ids: Array) -> int:
	if ids.size() < 2: return 0
	var s := 0
	for i in range(1, ids.size()): s += chem(ids[0], ids[i])
	return roundi(float(s) / (ids.size() - 1))

# ---------------------------------------------------------------- after a match
static func _met(k: String, n: int, st: Dictionary, s: MatchSim, cfg: Dictionary) -> bool:
	match k:
		"clean": return s.winner == 0 and s.n == 3 and st.tov == 0
		"lead": return s.score[0] - s.score[1] >= n
		"level": return s.winner == 0 and int(cfg.level) >= n
		"streak": return s.winner == 0 and int(cfg.get("run", {}).get("streak", 0)) + 1 >= n
		"tov": return st.tov <= -n
	return st.get(k, 0) >= n
static func settle(cfg: Dictionary, s: MatchSim) -> Array:           # lines shown on the results screen
	var out := []; var st: Dictionary = s.stats[0]; var won := s.winner == 0; var before := stars()
	var id: String = cfg.home[0]; var c := sheet(id); var gain: int = mini(GROW_TOTAL - c.earned, 2 if won else 1)
	if gain > 0: c.points += gain; c.earned += gain; put(id, c); out.append(["訓練點 +%d" % gain, "%s　可在「角色」提升能力" % Roster.by_id(id).name])
	for i in range(1, cfg.home.size()):
		var a := chem(id, cfg.home[i]); var p := pair(id, cfg.home[i]); d().chem[p] = mini(int(d().chem.get(p, 0)) + 1, 99)
		if chem(id, cfg.home[i]) > a: out.append(["默契提升", "%s 與 %s 去到 %d 級" % [Roster.by_id(id).name, Roster.by_id(cfg.home[i]).name, a + 1]])
	if cfg.kind == "career":
		var g: Array = STAGES[cfg.stage].goal; var hit := _met(g[0], g[1], st, s, cfg); var n := 0
		if won: n = 1 + int(hit) + int(s.score[0] - s.score[1] >= 4)
		var old := int(d().career.get(str(cfg.stage), 0)); d().career[str(cfg.stage)] = maxi(old, n)
		out.append(["★".repeat(n) + "☆".repeat(3 - n), "勝出　%s（%s）　贏 4 分以上" % [g[2], "達成" if hit else "未達成"]])
	for x in CHALLENGES:
		if not d().challenges.has(x.id) and _met(x.k, x.n, st, s, cfg): d().challenges[x.id] = 1; out.append(["挑戰完成", "%s：%s" % [x.t, x.d]])
	var now := stars()
	for k: String in COURT_NEED: if before < COURT_NEED[k] and now >= COURT_NEED[k]: out.append(["解鎖球場", Stage.COURTS[k].name])
	for b in BALLS: if before < b.need and now >= b.need: out.append(["解鎖籃球", b.t])
	return out

# ---------------------------------------------------------------- hold the court
static func new_run(me: String, mates: Array) -> Dictionary: return {"streak": 0, "me": me, "mates": mates, "cards": [], "seed": randi()}
static func run_match(r: Dictionary) -> Dictionary:
	var rng := RandomNumberGenerator.new(); rng.seed = int(r.seed) + int(r.streak) * 977
	var home: Array = [r.me] + r.mates; var away := []
	for x in Roster.LIST: if not x.id in home: away.append(x.id)
	if away.size() > home.size() and r.me == MyPlayer.ID: away.erase(MyPlayer.look())          # not against a twin
	while away.size() > home.size(): away.remove_at(rng.randi() % away.size())
	var lv := mini(4, int(r.streak) / 2 + (1 if r.streak > 0 else 0)); var open: Array = COURT_NEED.keys().filter(court_open)
	return {"kind": "htc", "run": r, "home": home, "away": away, "level": lv, "mate_level": 3, "boost": maxi(0, int(r.streak) - 7), "time": 120, "target": 7, "court": open[rng.randi() % open.size()], "names": ["擂主", "第 %d 隊" % (int(r.streak) + 1)]}
static func offer(r: Dictionary) -> Array:
	var rng := RandomNumberGenerator.new(); rng.seed = int(r.seed) + int(r.streak) * 31; var l := CARDS.filter(func(c: Dictionary) -> bool: return not c.id in r.cards); var o := []
	while o.size() < 3 and not l.is_empty(): o.append(l.pop_at(rng.randi() % l.size()))
	return o
