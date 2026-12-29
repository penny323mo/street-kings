extends SceneTree
## godot --headless --path game -s ../tests/features.gd   My player, save codes, shooting help, the after-match breakdown, bundles. Exit 1 on failure.
var fails := 0
var done := 0
func ok(c: bool, n: String, info := "") -> void:
	done += 1
	if not c: fails += 1; print("FAIL ", n, " ", info)
func _initialize() -> void: SaveGame.path = "user://test_features.json"; SaveGame.data = SaveGame.DEFAULTS.duplicate(true); _go.call_deferred()
func _go() -> void: _mine(); _habit(); _checks(); _code(); _assist(); _clock(); _tape(); _bundle(); print("features: %d checks, %d failed" % [done, fails]); quit(1 if fails else 0)

func _mine() -> void:                                   # every legal character has the same budget and sane ratings
	var sets := [[]]
	for t in MyPlayer.TRAITS: for s: Array in sets.duplicate(): if s.size() < 4: sets.append(s + [t.id])
	var n := 0; var bad := ""; var lo := 999; var hi := 0
	for b in Roster.LIST: for st in MyPlayer.STYLES.size(): for s: Array in sets:
		var d := MyPlayer.data({"body": b.id, "style": st, "traits": s, "kit": 0, "name": 0}); n += 1
		if MyPlayer.total(d) != MyPlayer.BUDGET: bad = "%s %d %s = %d" % [b.id, st, s, MyPlayer.total(d)]
		for k: String in Roster.KEYS: lo = mini(lo, d[k]); hi = maxi(hi, d[k])
		if d.height != b.height or d.id != "me": bad = "body"
	ok(sets.size() == 386 and n == 386 * MyPlayer.STYLES.size() * Roster.LIST.size() and bad == "", "every legal character is on budget", bad); ok(lo >= 25 and hi <= 99, "ratings in range", "%d..%d" % [lo, hi])
	SaveGame.data.mine = {"made": true, "body": "nobody", "style": 99, "traits": ["deep", "gone", "deep", 5, "mid", "rim", "glue", "eyes"], "kit": "x", "name": -4}; var m := MyPlayer.saved()
	ok(m.body == "lok" and m.style == MyPlayer.STYLES.size() - 1 and m.traits == ["deep", "mid", "rim", "glue"] and m.kit == 1 and m.name == 0, "odd or old saves become a legal character", str(m))
	SaveGame.data.mine = {"made": "yes", "traits": 7}; ok(not MyPlayer.made() and MyPlayer.saved().traits == [], "wrong types are ignored")
	SaveGame.data.mine = {"made": true, "body": "bao", "style": 1, "traits": ["eyes"], "kit": 3, "name": 2}; var base := Roster.by_id("me"); SaveGame.data.chars["me"] = {"points": 1, "earned": 1, "up": {}}
	ok(base.name == MyPlayer.NAMES[2] and Career.train("me", "three") and Career.rated("me").three == base.three + 1 and Roster.by_id("me").three == base.three, "my player grows, the standard form does not")
	var a := MyPlayer.data(); SaveGame.data.mine.kit = 5; SaveGame.data.mine.name = 7; var b2 := MyPlayer.data(); ok(Roster.KEYS.all(func(k: String) -> bool: return a[k] == b2[k]), "colours and names change nothing in play")

func _habit() -> void:                                  # REQ-AI-012: the defender reads what the attacker keeps doing, and notices a change within five attempts
	var m := MatchSim.new(); m.setup([Roster.LIST[0]], [Roster.LIST[1]], 3, {}); var ai := AIDirector.new(); ai.setup(m, [3, 3], 3); var g := []
	for kind: int in [0, 0, 0, 0, 0, 0, 0, 0, 2, 2, 2, 2, 2, 0, 0, 0, 0, 0]: ai.learn(0, kind); g.append(ai.shade(m, 0, 1, 3))
	ok(g[7] < -0.05 and g[12] > 0.05 and g[17] < -0.05, "the defence follows a change of habit in five", str(g)); ok(ai.shade(m, 0, 1, 1) == 0.0, "beginners do not read habits")
func _checks() -> void:                                 # content that was changed by hand is noticed, and a recording keeps every field of the input
	var j: Dictionary = JSON.parse_string(SaveGame.encode(SaveGame.data)); j.body = String(j.body).replace("\"games\":", "\"games\":9"); var r := SaveGame.decode(JSON.stringify(j)); ok(not r.ok and r.why == "CHECKSUM", "an edited save is refused", str(r.get("why", "accepted")))
	var rec := Replay.new(); rec.begin([{}], [{}], 1, {}); var rows := []; var g := RandomNumberGenerator.new(); g.seed = 2; var bad := 0
	for t in 200:
		var row := []
		for i in 2:
			var it := Intent.new(); it.move = Vector2(g.randf_range(-1, 1), g.randf_range(-1, 1)); it.sprint = g.randi() & 1; it.shoot = g.randi() & 1; it.pass_ball = g.randi() & 1; it.guard = g.randi() & 1; it.call_screen = g.randi() & 1; it.alert = g.randi() & 1; it.ult = g.randi() & 1; it.no = g.randi() & 1; it.hand = g.randi() % 21
			it.pass_kind = g.randi() % 3; it.pass_to = g.randi() % 6 - 1; it.skill = g.randi() % 6; it.sub_ms = g.randf_range(-70, 20); row.append(it)
		rows.append(row); rec.record(row)
	for t in 200:
		var back := [Intent.new(), Intent.new()]; rec.intents(t, back)
		for i in 2: bad += int(not back[i].same(rows[t][i]))
	ok(bad == 0, "a recording keeps every field", str(bad))

func _code() -> void:                                   # a code carries the whole save; damage of any kind is refused and changes nothing
	SaveGame.data.totals.games = 41; SaveGame.data.career["0"] = 3; var c := SaveGame.to_code(); var was := JSON.stringify(SaveGame.data, "", true)
	SaveGame.data = SaveGame.DEFAULTS.duplicate(true); ok(SaveGame.from_code("  " + c.left(30) + "\n" + c.substr(30) + " ") == "" and SaveGame.data.totals.games == 41 and int(SaveGame.data.career["0"]) == 3 and SaveGame.data.mine.body == "bao", "a cleared save comes back from its code")
	ok(JSON.stringify(JSON.parse_string(JSON.stringify(SaveGame.data)), "", true) == JSON.stringify(JSON.parse_string(was), "", true), "nothing is lost"); SaveGame.load_all(); ok(SaveGame.data.totals.games == 41, "and it is stored")
	var r := RandomNumberGenerator.new(); r.seed = 4; var let_in := 0
	for i in 400:
		var k := 4 + r.randi() % (c.length() - 4); var x := c.left(k) + "ABCDwxyz0189+/"[r.randi() % 14] + c.substr(k + 1)
		if x != c and SaveGame.from_code(x) == "" and SaveGame.data.totals.games != 41: let_in += 1
	for x: String in ["", "hello", "SK1.", "SK1.AAAA", c.left(c.length() / 2), "SK2." + c.substr(4), "SK1." + "A".repeat(100)]: if SaveGame.from_code(x) == "": let_in += 1
	ok(let_in == 0 and SaveGame.data.totals.games == 41, "damaged codes never change the save", str(let_in, " ", SaveGame.data.totals.games)); ok(c.length() < 4000, "a code is short enough to paste", str(c.length()))

func key(k: Key, on: bool) -> void: var e := InputEventKey.new(); e.physical_keycode = k; e.pressed = on; Input.parse_input_event(e); Input.flush_buffered_events()
func _assist() -> void:                                 # one tap of the key: a real shot with fair timing, not a fake and never perfect
	for id in ["lok", "mika", "bao"]:
		var m := MatchSim.new(); m.setup([Roster.by_id(id)], [Roster.LIST[2]], 9, {"first": 0, "human": 0}); var its := [Intent.new(), Intent.new()]; var pi := PlayerInput.new(); pi.assist = true; pi.me = m.players[0]
		while m.phase != MatchSim.Phase.LIVE: m.step(its)
		m.events.clear(); key(PlayerInput.binds.shoot[0], true)
		for i in 70:
			if i == 3: key(PlayerInput.binds.shoot[0], false)
			its[0].clear(); pi.fill(its[0]); m.step(its)
		var s := m.events.filter(func(e: Dictionary) -> bool: return e.type == "SHOT"); ok(s.size() == 1 and s[0].tc == 1, "a tap shoots with good, not perfect timing: " + id, str(m.events.map(func(e: Dictionary) -> String: return e.type))); pi.free()

func _clock() -> void:                                  # the same release is judged alike at 30, 60 and 120 pictures a second (docs/09 §4)
	var worst := 0.0; var differ := 0; var r := RandomNumberGenerator.new(); r.seed = 6; var edges := [-66.1, -65.9, -25.1, -24.9, 0.0, 24.9, 25.1, 65.9, 66.1]
	for i in 90:
		var aim: float = 1000.0 + 400.0 + edges[i % 9]; var phase := r.randf() * 33.0; var got := []
		for fps: float in [30.0, 60.0, 120.0]:
			var pi := PlayerInput.new(); var t := {"now": 0.0}; pi.clock = func() -> int: return int(t.now * 1000.0)
			var it := Intent.new(); var n := 0; var up := false; var res := 1e9; var frame := phase
			key(PlayerInput.binds.shoot[0], true)
			while frame < 2200.0 and res > 1e8:
				if not up and frame >= aim: up = true; t.now = aim; key(PlayerInput.binds.shoot[0], false); pi.shoot_up_us = pi.event_us()
				t.now = frame
				while (n + 1) * 1000.0 / 60.0 <= frame - phase + 0.001:
					n += 1; it.clear(); pi.fill(it)
					if up and not it.shoot and res > 1e8: res = n * 1000.0 / 60.0 + it.sub_ms + phase
				frame += 1000.0 / fps
			got.append(res - 1400.0); worst = maxf(worst, absf(res - aim)); key(PlayerInput.binds.shoot[0], false); pi.free()
		if Shooting.timing_class(got[0]) != Shooting.timing_class(got[1]) or Shooting.timing_class(got[1]) != Shooting.timing_class(got[2]): differ += 1
	print("release time error at most %.2f ms, %d of 90 judged differently" % [worst, differ]); ok(worst < 0.1 and differ == 0, "timing does not depend on the frame rate", "%.2f ms, %d differ" % [worst, differ])

func _tape() -> void:                                   # each finding points at something that really happened at that tick
	var seen := 0; var bad := ""; var kinds := {}
	for sd in 24:
		var run := MatchRunner.new(); var tp := Tape.new(); run.happened.connect(func(e: Dictionary) -> void: tp.note(e, run.sim)); run.start(Roster.LIST.slice(0, 3), Roster.LIST.slice(3, 6), [0, 2, 2, 3, 3, 3], 500 + sd, {"target": 15})
		while run.sim.phase != MatchSim.Phase.OVER and run.sim.tick < 40000: run.tick()
		var f := tp.findings(); if f.size() > 3: bad = "more than three"
		for x: Dictionary in f:
			seen += 1; kinds[x.t.left(4)] = 1; var m := run.rec.sim_at(x.tick - 1); var its := []; for i in run.rec.n: its.append(Intent.new())
			run.rec.intents(x.tick - 1, its); m.step(its); if not m.events.any(func(e: Dictionary) -> bool: return e.type in ["SHOT", "STEAL", "BASKET"]): bad = "%s: nothing at tick %d" % [x.t, x.tick]
		run.free()
	ok(seen >= 24 and bad == "" and kinds.size() >= 3, "findings are backed by the match", "%d %s %s" % [seen, bad, kinds.keys()]); ok(Tape.new().findings().is_empty(), "nothing to say about an empty match")

func _bundle() -> void:                                 # a saved bundle runs again with the same AI decisions, tactics and a human's input
	var run := MatchRunner.new(); var r := RandomNumberGenerator.new(); r.seed = 8
	run.start(Roster.LIST.slice(0, 3), Roster.LIST.slice(3, 6), [2, 2, 2, 3, 3, 3], 77, {"target": 7, "human": 0, "tactic": [1, 0], "chem": 2})
	run.human_input = func(it: Intent) -> void: it.move = Vector2.from_angle(run.sim.tick / 50.0); it.shoot = run.sim.tick % 140 < 27; it.pass_ball = run.sim.tick % 190 < 3; it.call_screen = run.sim.tick % 333 == 5
	while run.sim.phase != MatchSim.Phase.OVER and run.sim.tick < 6000: run.tick(); if run.sim.tick == 900: run.set_tactic([2, 1])
	ok(run.rec.save("user://t.skb", run.sim), "bundle written"); var d := Replay.read("user://t.skb"); ok(not d.is_empty(), "bundle read"); var b := MatchRunner.new(); b.start_bundle(Replay.from_bundle(d)); var its := []; var diff := -1
	for p in b.sim.players: its.append(Intent.new())
	while b.sim.tick < d.at: var t := b.sim.tick; b.tick(); b.rec.intents(t, its); run.rec.intents(t, its); for i in its.size(): if diff < 0 and not its[i].same(b.intents[i]): diff = t
	ok(diff < 0 and b.sim.state_hash() == d.hash, "the bundle is the same match, decision for decision", str(diff)); ok(AIOverlay.lines(b, 4).size() >= 2, "decisions can be read"); run.free(); b.free()
	var f := FileAccess.open("user://t.skb", FileAccess.WRITE); f.store_string("junk that is long enough to pass"); f.close(); ok(Replay.read("user://t.skb").is_empty(), "junk is refused")
