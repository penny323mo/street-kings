extends SceneTree
## A dribble move runs into a shot or a lay-up without a break (CR-029 D3): he does not stand up in between, does not sit down, does not change speed at once, and the wait is short.
## godot --headless --path game -s ../tests/combo.gd   exit 1 on failure
const MOVES := ["CROSS", "LEGS", "BEHIND", "HESI", "INOUT", "SPIN", "STEPBACK", "HOP", "SIDE", "BULL", "POST"]
var fails := 0
func _init() -> void: _go.call_deferred()
func ok(c: bool, n: String, info: String) -> void:
	if not c: fails += 1
	print("PASS " if c else "FAIL ", n, "  ", info)

## One play. Returns the ticks from the press to the gather, the lowest hips, how far below the gather, how far they rose and sank again before that, the largest change of speed in a tick, and whether he ran upright in between.
func _play(who: int, sd: int, mv: String, close: bool, late: int) -> Dictionary:
	var run := MatchRunner.new(); root.add_child(run); run.set_physics_process(false); run.start([Roster.LIST[who]], [Roster.LIST[(who + 1) % 6]], [3, 3], sd); run.fixed_alpha = 1.0
	var v := MatchView.new(); root.add_child(v); v.setup(run); v.set_process(false); var m := run.sim; var its := [Intent.new(), Intent.new()]; var p := m.players[0]; var pi := PlayerInput.new(); pi.device = "touch"; pi.me = p; var clk := {"n": 0}; pi.clock = func() -> int: clk.n += 1; return clk.n * 16667          # the presses go through the real input, as a thumb on the screen: a tap for a lay-up, held to the usual moment for a shot (CR-068)
	var an: Animator = v.anims[0]
	while m.phase != MatchSim.Phase.LIVE: m.step(its)
	m.players[1].pos = Vector2(-6.8, 9.0); m.players[1].was = m.players[1].pos; p.pos = Vector2(1.2, 6.2 if close else 7.6); p.was = p.pos; p.vel = Vector2.ZERO; p.act = 0; p.info = {}; p.face = Court.yaw(-p.pos); m.owner = 0; BallPlay.give(m, p)
	m.cleared = true; m.ball.pos = BallPlay.hold_point(p); m.hold_blend = 0; m.use_shot_clock = false; var u := -p.pos.normalized()
	for i in 40 + sd % 20: its[0].move = u * (1.0 if close else 0.5); m.step(its); v._process(1.0 / 60.0)
	m.events.clear(); if mv != "": p.last_moves = {}; Moves._begin(m, p, {"k": "skill", "act": PlayerSim.Act[mv]})
	var at := -1; var gone := false; var r := {"wait": -1, "low": 9.0, "from": 9.0, "sunk": 0.0, "bob": 0.0, "dv": 0.0, "up": false, "out": false}; var pv := p.vel; var top := -9.0; var last := 0.0
	for i in 220:
		if at < 0 and (mv == "" or p.act == PlayerSim.Act[mv] and not p.info.get("wait", false) and p.t >= late): at = i
		its[0].move = u * (0.0 if not close and at >= 0 else 1.0 if close else 0.5); if p.act == PlayerSim.Act.SHOT and not p.info.get("wait", false) and p.t + 1 >= Moves.ideal(p) + 3: gone = true
		its[0].shoot = at >= 0 and (i < at + 5 if close else not gone); pi.has_ball = m.owner == 0; pi._keep(its[0]); pi._auto(its[0], pi._tick_us()); m.step(its); v._process(1.0 / 60.0)
		for e in m.events:
			if e.type == "STARTED" and e.get("what", "") == "shoot": r.wait = i - at
			if e.type in ["SHOT", "DUNK"]: r.out = true
		if p.act in [PlayerSim.Act.SHOT, PlayerSim.Act.LAYUP] and not p.info.get("wait", false): r["kind"] = p.act
		m.events.clear()
		if at >= 0:
			var h := an.gp[0].y - p.y; r.dv = maxf(r.dv, (p.vel - pv).length())
			if r.wait >= 0 and r.from > 8.0: r.from = h
			if r.wait >= 0 and not p.air and not r.out: r.sunk = minf(r.sunk, h - r.from); r["least"] = minf(r.get("least", 9.0), h)
			if not p.air and not r.out:
				if h < r.low: r.low = h; r.bob = maxf(r.bob, r.get("rise", 0.0))          # what he had risen before he sank to a new low
				elif r.wait < 0: r["rise"] = maxf(r.get("rise", 0.0), h - r.low)
				if an.key == "loco" and mv != "": r.up = true
		pv = p.vel
		if r.out: break
	v.free(); run.free(); pi.free(); return r

func _go() -> void:
	await process_frame
	for close: bool in [false, true]:
		var name_ := "lay-up" if close else "shot"; var base := {}
		for who in [0, 1, 3]: base[who] = _play(who, 40 + who, "", close, 0).low
		for mv: String in MOVES:
			var n := 0; var wait := 0; var sink := 0.0; var bob := 0.0; var dv := 0.0; var up := 0; var lost := 0
			for who: int in [0, 1, 3]:
				for late in [2, 8, 14]:
					var r := _play(who, 40 + who + late, mv, close, late); n += 1
					if not r.out or r.wait < 0 or r.kind != (PlayerSim.Act.LAYUP if close else PlayerSim.Act.SHOT): lost += 1; continue
					wait = maxi(wait, r.wait); sink = maxf(sink, minf(base[who], r.from) - r.get("least", 0.0)); bob = maxf(bob, r.bob); dv = maxf(dv, r.dv); up += int(r.up)
			ok(lost == 0 and up == 0 and wait <= 24 and sink < 0.11 and bob < 0.08 and dv < 1.6, "%s into a %s" % [mv, name_], "%d plays, lost %d, upright in between %d, longest wait %d ticks, after the gather lower than a plain one and than the move %.0f cm, up and down again %.0f cm, speed %.1f m/s in a tick" % [n, lost, up, wait, sink * 100.0, bob * 100.0, dv])
	print("combo: %d of %d failed" % [fails, MOVES.size() * 2]); quit(1 if fails else 0)
