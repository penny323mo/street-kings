extends SceneTree
## CR-207: in "hold the court" a team plays the way the page before the match says. Counted in the same matches with and without it (SIMULATED, says nothing about who wins).
##   godot --headless --path game -s ../tests/hold_styles.gd [-- kind=outside …]     exit 1 on failure
##   B1 what a run asks for is what was announced, and only the others get it     B2 every kind shows on the court
const LEAST := {"outside": 1.15, "drive": 1.15, "block": 1.3, "hands": 1.3, "lock": 1.05, "pass": 1.15}
const HOME := ["lok", "bao", "mika"]; const AWAY := ["rocco", "imani", "chiu"]
var n := 0; var bad := 0
func ok(yes: bool, what: String, more := "") -> void:
	n += 1
	if not yes: bad += 1; print("FAIL %s  %s" % [what, more])

func _initialize() -> void:
	var only := []
	for x in OS.get_cmdline_user_args(): if x.begins_with("kind="): only.append(x.trim_prefix("kind="))
	_asked()
	var plain := {}
	for k: String in Career.STYLES:
		if not only.is_empty() and not k in only: continue
		if not LEAST.has(k): ok(Career.STYLES[k].ai.is_empty() and Career.STYLES[k].tactic == [0, 0], "B1 %s promises no way of playing" % k); continue
		var many := 48 if k in ["block", "lock"] else 16          # blocks are rare and a step nearer is small: sixteen matches said 1.18 where forty-eight say 1.45 (CR-235)
		if not plain.has(many): plain[many] = counts("", many)
		_shows(k, plain[many], counts(k, many))
	print("hold_styles: %d checks, %d failed" % [n, bad]); quit(1 if bad else 0)

func _asked() -> void:
	var seen := {}
	for sd in 40:
		var r := {"streak": sd % 9, "me": "lok", "mates": ["bao", "mika"], "cards": [], "seed": sd}; var c := Career.run_match(r); var s := Career.scout(r); seen[c.style] = true
		ok(c.style == s.kind and Career.STYLES.has(c.style), "B1 the way that was announced", str([c.get("style"), s.kind])); ok(c.away == s.away and c.level == s.level, "B1 the same team")
	ok(seen.size() >= 3, "B1 not always the same", str(seen.keys()))
	for k: String in Career.STYLES: ok(Tx.s("scout." + k) != "scout." + k, "B1 there are words for it", k)
	var before := str(Roster.by_id("chiu")); var x := Career.styled(Roster.by_id("chiu"), "hands"); ok(x.ai.gamble > Roster.by_id("chiu").ai.gamble and str(Roster.by_id("chiu")) == before, "B1 nobody else is changed"); ok(x.three == Roster.by_id("chiu").three, "B1 no rating is changed")

func counts(kind: String, many: int) -> Dictionary:
	var c := {"fga": 0, "tpa": 0, "rim": 0, "steals": 0, "passes": 0, "poss": 0, "gap": 0.0, "guarded": 0, "blocks": 0, "against": 0}
	for sd in many:
		var run := MatchRunner.new(); var away: Array = AWAY.map(Roster.by_id); var opts := RuleSet.opts(RuleSet.make("hold"))
		if kind != "": away = away.map(Career.styled.bind(kind)); opts.foe = Career.STYLES[kind].tactic
		run.start(HOME.map(Roster.by_id), away, [2, 2, 2, 2, 2, 2], 300 + sd, opts); var m := run.sim; var was := {}; var had := -1; var t := 0
		while m.phase != MatchSim.Phase.OVER and t < 60 * 200:
			t += 1; run.hold = 0; run.tick(); if m.phase != MatchSim.Phase.LIVE: was.clear(); had = -1; continue
			if m.offense == 1 and had != 1: c.poss += 1
			had = m.offense
			for p in m.players:
				var a: int = p.act; var fresh: bool = a != was.get(p.id, 0); was[p.id] = a; var shoots: bool = fresh and a in [PlayerSim.Act.SHOT, PlayerSim.Act.LAYUP, PlayerSim.Act.DUNK]
				if p.team != 1: c.against += int(shoots); continue
				if shoots: c.fga += 1; c.tpa += int(a == PlayerSim.Act.SHOT and Court.is_three(p.pos)); c.rim += int(a != PlayerSim.Act.SHOT)
				if fresh and a == PlayerSim.Act.STEAL: c.steals += 1
				if fresh and a == PlayerSim.Act.PASS: c.passes += 1
				if fresh and a == PlayerSim.Act.BLOCK: c.blocks += 1
			if m.offense == 0 and m.owner >= 0:
				var h := m.players[m.owner]; var near := 99.0
				for p in m.players: if p.team == 1: near = minf(near, p.pos.distance_to(h.pos))
				if h.pos.length() > 4.0: c.gap += near; c.guarded += 1
		run.free()
	return c
func _shows(kind: String, p: Dictionary, c: Dictionary) -> void:
	var per := func(x: Dictionary, a: String, b: String) -> float: return float(x[a]) / maxf(float(x[b]), 1.0)
	var v: float; var w: float
	match kind:
		"outside": v = per.call(c, "tpa", "fga"); w = per.call(p, "tpa", "fga")
		"drive": v = per.call(c, "rim", "fga"); w = per.call(p, "rim", "fga")
		"block": v = per.call(c, "blocks", "against"); w = per.call(p, "blocks", "against")
		"hands": v = per.call(c, "steals", "guarded"); w = per.call(p, "steals", "guarded")
		"lock": v = per.call(p, "gap", "guarded"); w = per.call(c, "gap", "guarded")          # nearer to the man with the ball
		"pass": v = per.call(c, "passes", "poss"); w = per.call(p, "passes", "poss")
	print("     %s: %.4f against %.4f, that is %.2f times" % [kind, v, w, v / maxf(w, 0.0001)]); ok(v >= w * float(LEAST[kind]), "B2 %s: they play the way it was said" % kind, "%s against %s" % [c, p])
