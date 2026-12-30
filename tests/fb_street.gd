extends SceneTree
## Street rules in football (CR-238). godot --headless --path game -s ../tests/fb_street.gd   exit 1 on failure.
## B: the bank of tricks. O: who scores leaves. N: without a rule nothing changes. Short scenes and two whole matches.
const A := FbPlayer.Act
var n := 0; var bad := 0
func ok(b: bool, what: String, more := "") -> void:
	n += 1
	if not b: bad += 1; print("FAIL ", what, "  ", more)
func match_(house: String, human := -1, seed_ := 5) -> FbRunner:
	var c := FbCalled.cfg(house if house in FbStreet.HOUSES else "short", "lok", 0); var ids: Array = Roster.LIST.map(func(x: Dictionary) -> String: return x.id); var r := FbRunner.new(); root.add_child(r); r.set_physics_process(false)
	var o := {"human": human, "time": 180.0, "target": int(c.target) if house != "" else 5, "house": house}; r.start(ids.slice(0, 3).map(Roster.by_id), ids.slice(3, 6).map(Roster.by_id), [2, 2, 2, 2, 2, 2], seed_, o); return r
func live(r: FbRunner) -> FbSim: var m := r.sim; m.phase = FbSim.Phase.LIVE; m.phase_t = 0; m.circle = -1; m.direct = -1; return m
func types(m: FbSim, t: String) -> Array: return m.events.filter(func(e: Dictionary) -> bool: return e.type == t)
func score(m: FbSim, by: int, team := -1) -> void: m.phase = FbSim.Phase.LIVE; m.direct = -1; m.last_touch = by; m.shot = {}; m._scored(m.players[by].team if team < 0 else team)
func _init() -> void: _go.call_deferred()
func _go() -> void:
	# B1 what a trick is worth, and the most that can lie there
	var r := match_("bank"); var m := live(r); m.events.clear(); m.emit("BEAT", 1, {"on": 4}); m.emit("FOOLED", 4, {"by": 1}); m.emit("NUTMEG", 3, {"on": 0})
	ok(m.bank == [2, 3] and types(m, "BANK").size() == 3 and types(m, "BANK")[1].id == 1, "B1 a man beaten 1, fooled 1, through the legs 3", str(m.bank))
	m.emit("NUTMEG", 0, {"on": 3}); m.emit("BEAT", 0, {"on": 3}); ok(m.bank == [5, 3] and types(m, "BANK").size() == 4, "B1 five at most, and no word when nothing is added", str(m.bank))
	# B2 a goal cashes it in, the other bank is gone
	score(m, 2); ok(m.score == [6, 0] and m.bank == [0, 0] and types(m, "GOAL")[-1].worth == 6, "B2 one and what lies there; theirs is gone", "%s %s" % [m.score, m.bank]); m.emit("BEAT", 1, {"on": 4}); ok(m.bank == [0, 0], "B2 nothing counts while a goal is celebrated")
	score(m, 4); ok(m.score == [6, 1] and not types(m, "GOAL")[-1].has("worth"), "B2 without tricks a goal is one"); score(m, 4, 0); ok(m.score == [7, 1], "B2 an own goal counts for the others", str(m.score)); r.free()
	# O1 who goes: who scored, for the captain and after an own goal the last in the row; the captain stays
	r = match_("out", 0); m = live(r); score(m, 1); ok(m.leaving == 1, "O1 who scored goes"); m._after_goal(); ok(m.players[1].gone and FbStreet.left(m, 0) == 2 and types(m, "LEAVES")[-1].left == 2 and m.phase == FbSim.Phase.KICKOFF, "O1 he is out and it goes on")
	score(m, 0); m._after_goal(); ok(m.players[2].gone and not m.players[0].gone and FbStreet.left(m, 0) == 1, "O1 the captain scores: a friend goes, he stays"); score(m, 1 + 3, 0); ok(m.leaving == -1 and m.score[0] == 3, "O1 alone, nobody is left to go"); m._after_goal(); ok(m.phase == FbSim.Phase.OVER and m.winner == 0, "O1 with the third goal it is won")
	r.free(); r = match_("out"); m = live(r); score(m, 3); m._after_goal(); ok(m.players[5].gone and not m.players[3].gone, "O1 the same for the others: their captain stays")
	# O2 fouls while men are missing: who is out neither takes a kick nor stands in the wall nor is put on the pitch
	score(m, 4); m._after_goal(); ok(FbStreet.left(m, 1) == 1, "O2 one left"); m = live(r)
	for k: String in ["free", "pen", "goal"]:
		for t in 2:
			m.phase = FbSim.Phase.LIVE; m.dead = {}; FbDead.begin(m, k, t, Vector2(2.0 if k == "free" else 0.0, 1.0), 3 - 3 * t, 3 * t); var by: int = m.dead.by; FbDead._place(m)
			ok(by >= 0 and not m.players[by].gone and (m.dead.wall < 0 or not m.players[m.dead.wall].gone) and m.players.all(func(p: FbPlayer) -> bool: return not p.gone or p.pos == FbStreet.FAR), "O2 %s for team %d" % [k, t], "by %d wall %d" % [by, m.dead.wall])
	r.free()
	# O3 whole matches: who is out never touches the ball again and comes near nobody; it ends
	for k in 2:
		r = match_("out", -1, 31 + k); m = r.sim; var wrong := 0; var t := 0; var had := {}
		while m.phase != FbSim.Phase.OVER and t < 60 * 330:
			r.tick(); t += 1
			for p in m.players:
				if not p.gone: continue
				if not had.has(p.id): had[p.id] = p.stats.touches
				wrong += int(p.stats.touches != had[p.id] or p.pos != FbStreet.FAR or m.owner == p.id or m.passing.get("to", -1) == p.id)
		ok(m.phase == FbSim.Phase.OVER and wrong == 0 and had.size() == mini(m.score[0], 2) + mini(m.score[1], 2), "O3 a whole match", "%d wrong, out %s, %s after %d s" % [wrong, had, m.score, t / 60]); r.free()
	# N1 without a rule: one goal is one, nobody goes, nothing is put by; a name nobody knows is no rule
	r = match_(""); m = live(r); m.emit("NUTMEG", 1, {"on": 4}); score(m, 1); m._after_goal(); ok(m.score == [1, 0] and m.bank == [0, 0] and m.players.all(func(p: FbPlayer) -> bool: return not p.gone) and types(m, "BANK").is_empty() and types(m, "LEAVES").is_empty(), "N1 a match as always"); r.free(); r = match_("nonsense"); ok(r.sim.house == "", "N1 no rule"); r.free()
	# N2 it stays out of the records, and brings a star and a point like a situation
	SaveGame.data = SaveGame.DEFAULTS.duplicate(true); var c := FbCalled.cfg("bank", "lok", 0); var before: Dictionary = FbCareer.d().totals.duplicate(); FbCareer.settle(c, {"cfg": c, "won": true, "score": [10, 4], "stats": [{"goals": 2}], "mvp": 0, "kept": [1, 1]})
	ok(FbCalled.stars("bank") == 1 and FbCareer.d().totals == before and FbCareer.sheet("lok").points == 1 and FbCalled.open("bank", 1) and not FbCalled.open("bank", 2), "N2 a star, a growth point, no record")
	print("fb_street: %d checks, %d failed" % [n, bad]); quit(1 if bad else 0)
