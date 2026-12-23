extends SceneTree
## Credible basketball (CR-026, the Owner's fifth report): what ratings, size and a defender are worth.
##   godot --headless --path game -s ../tests/realism.gd
const Act = PlayerSim.Act
var bad := 0
func _init() -> void: _go.call_deferred()
func ok(c: bool, what: String, d := "") -> void: print("%s %s  %s" % ["PASS" if c else "FAIL", what, d]); bad += int(not c)
func who(id: String, set_ := {}) -> Dictionary: var d := Roster.by_id(id).duplicate(true); d.merge(set_, true); return d
func duel(a: Dictionary, b: Dictionary, at: Vector2, man: Vector2, s := 1) -> MatchSim:
	var m := MatchSim.new(); m.setup([a], [b], s, {"time": 9e9, "target": 0, "shot_clock": false}); m.phase = MatchSim.Phase.LIVE; m.offense = 0; m.cleared = true
	m.players[0].pos = at; m.players[1].pos = man; for p in m.players: p.vel = Vector2.ZERO; p.face = Court.yaw(-p.pos)
	m.ball.pos = Vector3(at.x, 1.2, at.y - 0.3); BallPlay.give(m, m.players[0]); m.hold_blend = 0; return m
## One jumper by a hand that is off by sd milliseconds. True when it goes in. far: distance of the defender with his hands up, 9 = nobody.
func shot(r: float, sd: float, far: float, s: int) -> bool:
	var at := Vector2(0, 6.95); var man := Vector2(0, 6.95 - far) if far < 9.0 else Vector2(-8, 10); var m := duel(who("rocco", {"three": r}), who("rocco"), at, man, s)
	var rng := RandomNumberGenerator.new(); rng.seed = s * 7 + 1; var p := m.players[0]; var its := [Intent.new(), Intent.new()]; var end := Moves.ideal(p) + clampf(rng.randfn(), -2.5, 2.5) * sd * 0.06
	if far < 9.0: m.players[1].face = Court.yaw(p.pos - man)
	for i in 160:
		its[0].shoot = p.act == Act.SHOT and p.t < floori(end) or i < 2; its[0].sub_ms = fmod(end, 1.0) * 1000.0 / 60.0; its[1].guard = true; m.step(its)
		for e: Dictionary in m.events: if e.type == "BASKET": return true
		if m.ball.hit_floor and m.owner < 0: return false
		m.events.clear()
	return false
func rate(r: float, sd: float, far: float, n: int) -> float:
	var k := 0
	for i in n: k += int(shot(r, sd, far, i + 1))
	return 100.0 * k / n
func _shots() -> void:
	var want := {28: [15, 32], 46: [32, 50], 60: [48, 66], 70: [60, 80], 82: [75, 88], 96: [86, 97]}; var last := -1.0; var got := {}; var fine := true; var up := true
	for r: int in want: var x := rate(r, 20.0, 9.0, 500); got[r] = snappedf(x, 0.1); fine = fine and x >= want[r][0] - 2.0 and x <= want[r][1] + 2.0; up = up and x > last; last = x
	ok(fine and up, "R1 open three by rating", str(got) + " wanted " + str(want))
	var g := {}; var less := true
	for r: int in [60, 82, 96]: var x := rate(r, 20.0, 1.0, 400); g[r] = snappedf(x, 0.1); less = less and x <= got[r] * 0.6
	ok(less, "R3 a hand in his face takes at least four tenths of it", str(g))
func _go() -> void:
	_shots()
	print("realism: %d failed" % bad); quit(1 if bad else 0)
