extends SceneTree
## Momentum and the street rules of a quick match (CR-028 G1, G2). godot --headless --path game -s ../tests/hype.gd [-- bar|rules|ai] ; exit 1 on failure.
const Act = PlayerSim.Act
var n_ok := 0; var n_bad := 0
func ok(v: bool, what: String, d := "") -> void:
	if v: n_ok += 1
	else: n_bad += 1
	print("%s  %s  %s" % ["PASS" if v else "FAIL", what, d])
func _init() -> void:
	var a := OS.get_cmdline_user_args(); var only: String = a[0] if a.size() > 0 else ""
	for k: String in ["bar", "rules", "ai"]: if only == "" or only == k: call("_" + k)
	print("hype: %d checks, %d failed" % [n_ok + n_bad, n_bad]); quit(1 if n_bad else 0)

static func fresh(opts := {}, sd := 3) -> MatchSim:
	var m := MatchSim.new(); m.setup(Roster.LIST.slice(0, 3), Roster.LIST.slice(3, 6), sd, {"first": 0}.merged(opts)); var its := []; for p in m.players: its.append(Intent.new())
	while m.phase != MatchSim.Phase.LIVE: m.step(its)
	m.events.clear(); return m
static func idle(m: MatchSim, n: int) -> void:
	var its := []; for p in m.players: its.append(Intent.new())
	for i in n: m.step(its)

# ---------------------------------------------------------------- G1
func _bar() -> void:
	var m := fresh(); var p := m.players[0]
	for i in 4: Hype.add(m, p, "ankles")
	var same: float = m.hype[0]; m = fresh(); p = m.players[0]
	for k: String in ["ankles", "swat", "fancy", "steal"]: Hype.add(m, p, k)
	ok(same < float(Hype.WORTH.ankles) * 2.0 and m.hype[0] > same * 1.3, "G1 the same play again is worth less", "ankles four times %.0f, four different plays %.0f" % [same, m.hype[0]])
	ok(m.hype[1] == 0.0, "G1 only the team that did it"); var was: float = m.hype[0]; Hype.lost(m, 0); ok(m.hype[0] < was, "G1 a ball given away costs some")
	for k: String in ["oop", "pin", "bigdunk", "hook"]: Hype.add(m, p, k)
	var ev := m.events.filter(func(e: Dictionary) -> bool: return e.type == "FIRE"); ok(ev.size() == 1 and m.fire[0] == Hype.TICKS and m.hype[0] == 0.0 and m.fire[1] == 0, "G1 a full bar sets the court on fire")
	Hype.add(m, p, "oop"); ok(m.hype[0] == 0.0, "G1 no second bar while it burns")
	m.use_shot_clock = false; for q in m.players: q.stamina = 20.0; q.energy = 0.0
	idle(m, 120); var up := m.players[1].stamina - m.players[4].stamina; ok(up > 5.0 and up < 15.0, "G1 breath comes back faster on fire", "%.1f more in two seconds" % up)
	Ult.gain(m, m.players[1], 10.0); Ult.gain(m, m.players[4], 10.0); ok(is_equal_approx(m.players[1].energy, 15.0) and is_equal_approx(m.players[4].energy, 10.0), "G1 energy counts half as much again")
	idle(m, Hype.TICKS); ok(m.fire[0] == 0 and m.events.any(func(e: Dictionary) -> bool: return e.type == "FIRE_END"), "G1 it burns out after twelve seconds")
	# the bar must not touch a shot: the same shots with the same luck, on fire and not
	var made := []
	for on: bool in [false, true]:
		var got := []
		for i in 200:
			var s := fresh({}, 40 + i); var q := s.players[0]; s.fire[0] = Hype.TICKS if on else 0; s.cleared = true; q.stamina = 100.0; q.pos = Vector2(0, 5.0).rotated(i * 0.011 - 1.1); q.vel = Vector2.ZERO; q.face = Court.yaw(-q.pos)
			q.start(Act.SHOT, {"k": 0, "at": s.tick, "feet": q.pos}); BallPlay.release_shot(s, q, float(i % 7) * 20.0 - 60.0); got.append(s.ball.vel)
		made.append(got)
	ok(made[0] == made[1], "G1 shots fly exactly the same on fire", "200 shots")
	m = fresh({"practice": true}); Hype.add(m, m.players[0], "oop"); ok(m.hype[0] == 0.0, "G1 nothing to win in practice")

# ---------------------------------------------------------------- G2
func _rules() -> void:
	var shots := {"three": {"kind": Act.SHOT, "pts": 3}, "mid": {"kind": Act.SHOT, "pts": 2}, "lay-up": {"kind": Act.LAYUP, "pts": 2, "st": "overhand"}, "dunk": {"kind": Act.DUNK, "pts": 2, "st": "two"}, "windmill": {"kind": Act.DUNK, "pts": 2, "st": "windmill"}, "reverse": {"kind": Act.LAYUP, "pts": 2, "st": "reverse"}, "alley-oop": {"kind": Act.DUNK, "pts": 2, "oop": true}, "hook": {"kind": Act.LAYUP, "pts": 2, "st": "hook"}}
	var want := {"": [3, 2, 2, 2, 2, 2, 2, 2], "flash": [3, 2, 2, 2, 3, 3, 3, 3], "long": [4, 2, 2, 2, 2, 2, 2, 2], "paint": [3, 2, 3, 3, 3, 3, 3, 3], "lock": [3, 2, 2, 2, 2, 2, 2, 2], "bank": [3, 2, 2, 2, 2, 2, 2, 2], "share": [3, 2, 2, 2, 2, 2, 2, 2]}
	for h: String in Hype.HOUSE:
		var m := fresh({"house": h}); var got := []; for k: String in shots: got.append(Hype.points(m, shots[k].merged({"by": 0, "assist": -1})))
		ok(got == want[h], "G2 points on the day '%s'" % h, str(got))
	var f := fresh({"house": "flash"}); f.broke[0] = f.tick; ok(Hype.points(f, {"by": 0, "kind": Act.SHOT, "pts": 3, "assist": -1}) == 4, "G2 style day: a shot over a man whose ankles went")
	f = fresh({"house": "flash"}); f.players[1].last_pass = "nolook"; ok(Hype.points(f, {"by": 0, "kind": Act.SHOT, "pts": 2, "assist": 1}) == 3 and Hype.points(f, {"by": 0, "kind": Act.SHOT, "pts": 2, "assist": 2}) == 2, "G2 style day: fed with a no-look pass")
	var d := fresh({"house": "lock", "target": 3}); Hype.stop(d, d.players[4]); ok(d.score == [0, 1] and d.stats[4].pts == 1, "G2 defence day: a stop is a point"); d.score[1] = 2; Hype.stop(d, d.players[4]); idle(d, 1); ok(d.phase == MatchSim.Phase.OVER and d.winner == 1, "G2 defence day: it can win the match")
	d = fresh({"house": "lock"}); d.overtime = true; Hype.stop(d, d.players[0]); idle(d, 1); ok(d.phase == MatchSim.Phase.OVER and d.winner == 0, "G2 defence day: and overtime")
	d = fresh(); Hype.stop(d, d.players[4]); ok(d.score == [0, 0], "G2 no such point on an ordinary day")
	ok(RuleSet.make("street", {"house": "long"}).house == "long" and RuleSet.make("street", {"house": "x"}).house == "" and RuleSet.make("street", {"house": 3}).house == "" and RuleSet.SETS.values().all(func(r: Dictionary) -> bool: return r.house == ""), "G2 only a quick match asks for one, nonsense is dropped")
	for l: String in ["zh", "en"]: ok(Hype.HOUSE.all(func(h: String) -> bool: return Tx.TABLE.has("house." + (h if h != "" else "std")) and Tx.TABLE.has("house_d." + (h if h != "" else "std"))), "G2 every rule has a name and an explanation (%s)" % l)

# ---------------------------------------------------------------- both, played by the computer
func _ai() -> void:
	var R := {}; var fires := 0; var games := 0; var on := 0; var live := 0
	for h: String in Hype.HOUSE:
		var c := {"n": 0, "three": 0, "rim": 0, "style": 0, "made": 0, "odd": 0, "over": 0, "games": 18 if h in ["", "paint"] else 6}          # six matches are too few to tell 5 % more at the ring from luck
		for g: int in c.games:
			var ids := [0, 1, 2, 3, 4, 5]; var r := RandomNumberGenerator.new(); r.seed = 70 + g
			for i in range(5, 0, -1): var j := r.randi() % (i + 1); var x: int = ids[i]; ids[i] = ids[j]; ids[j] = x
			var L := ids.map(func(i: int) -> Dictionary: return Roster.LIST[i]); var m := MatchSim.new(); var ai := AIDirector.new(); m.setup(L.slice(0, 3), L.slice(3, 6), 300 + g, {"target": 0, "time": 180.0, "house": h}); ai.setup(m, [3, 3, 3, 3, 3, 3], 400 + g); var its := []; for i in 6: its.append(Intent.new())
			while m.phase != MatchSim.Phase.OVER and m.tick < 40000:
				ai.think(m, its); m.step(its)
				if h == "": live += 2; on += int(m.fire[0] > 0) + int(m.fire[1] > 0)
				for e: Dictionary in m.events:
					if e.type == "SHOT" or e.type == "DUNK": c.n += 1; c.three += int(e.pts == 3); c.rim += int(e.kind != Act.SHOT)
					if e.type == "BASKET" and e.has("three"): c.made += 1; c.style += int(e.get("style", false))
					if e.type == "FIRE" and h == "": fires += 1
				m.events.clear()
			games += int(h == ""); c.over += int(m.phase == MatchSim.Phase.OVER)
			for t in 2: c.odd += int(int(m.stats[t * 3].pts) + int(m.stats[t * 3 + 1].pts) + int(m.stats[t * 3 + 2].pts) != m.score[t])
		R[h] = c; print("  day %-6s shots %3d, from three %4.1f %%, at the rim %4.1f %%, stylish baskets %d of %d" % [h, c.n, 100.0 * c.three / c.n, 100.0 * c.rim / c.n, c.style, c.made])
	var share := func(h: String, k: String) -> float: return float(R[h][k]) / R[h].n
	ok(Hype.HOUSE.all(func(h: String) -> bool: return R[h].over == R[h].games and R[h].odd == 0), "G2 every match ends and the score is the sum of its players")
	ok(share.call("long", "three") > share.call("", "three") * 1.15, "G2 the AI goes outside on long day", "%.2f against %.2f" % [share.call("long", "three"), share.call("", "three")])
	ok(share.call("paint", "rim") > share.call("", "rim") * 1.05, "G2 the AI goes to the ring on paint day", "%.2f against %.2f" % [share.call("paint", "rim"), share.call("", "rim")])
	ok(R.flash.style >= R.flash.made * 0.15, "G2 the AI finds stylish baskets on style day", "%d of %d" % [R.flash.style, R.flash.made])
	var per := float(fires) / games / 2.0; ok(per > 0.4 and per < 2.5, "G1 a team is on fire about once in three minutes", "%.2f a team and match, %.0f %% of the time" % [per, 100.0 * on / live])
