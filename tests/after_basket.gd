extends SceneTree
## What happens to the ball after a basket until play goes on (CR-038): the net holds it, a man takes it, and he throws it out. It never flies to the top of the court by itself.
## N1 the ball leaves the net slowly; N2 every throw to the man who starts comes out of somebody's hands; N3 it is not in the air by itself above the head of a man again; N4 play goes on soon. N5 the basket that ends the match falls through the net as well (KI-99). N6 one that counts while it is still in the air is held by the net like any other when it comes down through the ring (CR-203).
const MATCHES := 6
const TICKS := 9000
func _init() -> void: _go.call_deferred()
func _go() -> void:
	var L := Roster.LIST; var bad := 0; var out := []; var wild := 0; var throws := 0; var peaks := []; var durs := []; var baskets := 0; var dunks := 0; var tends := 0; var held := 0; var tend := [false]
	for sd in MATCHES:
		var run := MatchRunner.new(); root.add_child(run); run.set_physics_process(false); run.start([L[0], L[3], L[5]], [L[1], L[2], L[4]], [3, 3, 3, 3, 3, 3], 40 + sd); var m := run.sim; tend[0] = false; run.happened.connect(func(e: Dictionary) -> void: if e.type == "BASKET": tend[0] = e.get("tend", false))
		var ph: int = m.phase; var t0 := -1; var low := 9.0; var peak := 0.0; var touched := false; var net := false; var y := 9.0; var threw := true; var kind := -1
		for i in TICKS:
			if m.shot.has("kind"): kind = m.shot.kind
			run.hold = 0; run.tick()
			if m.phase == MatchSim.Phase.OVER: break
			if m.phase == MatchSim.Phase.DEAD and ph == MatchSim.Phase.LIVE:
				t0 = i; low = 9.0; peak = 0.0; touched = false; net = m.bstate == MatchSim.B.SCORING; threw = false
				if net: baskets += 1; dunks += int(kind == PlayerSim.Act.DUNK)
			if m.phase != MatchSim.Phase.LIVE and t0 >= 0:
				if m.owner >= 0: touched = true
				if net and not touched:
					if y > 2.60 and m.ball.pos.y <= 2.60: out.append(-m.ball.vel.y)
					low = minf(low, m.ball.pos.y); peak = maxf(peak, m.ball.pos.y - low)
				if m.tossed and not threw: threw = true; throws += 1; wild += int(not touched)
			if tend[0] and m.owner < 0 and m.phase != MatchSim.Phase.LIVE and y >= Court.HOOP_Y and m.ball.pos.y < Court.HOOP_Y and Vector2(m.ball.pos.x, m.ball.pos.z).length() < Court.RIM_INNER - Court.R: tends += 1; held += int(m.ball.netted); tend[0] = false
			y = m.ball.pos.y
			if m.phase == MatchSim.Phase.LIVE and ph != MatchSim.Phase.LIVE and t0 >= 0:
				durs.append((i - t0) / 60.0); if net: peaks.append(peak)
			ph = m.phase
		run.free()
	for z: Array in [out, peaks, durs]: z.sort()
	var p := func(z: Array, q: float) -> float: return z[mini(int(z.size() * q), z.size() - 1)] if z.size() else 99.0
	for r: Array in [
		["N1 the net holds the ball", out.size() > 40 and p.call(out, 0.95) <= 2.2, "leaves it at %.1f m/s (median), %.1f (P95); %d baskets, %d of them dunks" % [p.call(out, 0.5), p.call(out, 0.95), baskets, dunks]],
		["N2 it is thrown out by a man", throws > 40 and wild == 0, "%d of %d throws with nobody's hands on it" % [wild, throws]],
		["N3 it does not fly up again", peaks.size() > 40 and p.call(peaks, 0.5) < 0.2 and p.call(peaks, 1.0) < 2.0, "bounces %.2f m (median), %.2f (P90), %.2f (most) before he has it" % [p.call(peaks, 0.5), p.call(peaks, 0.9), p.call(peaks, 1.0)]],
		["N4 play goes on soon", durs.size() > 40 and p.call(durs, 0.5) <= 1.9 and p.call(durs, 0.9) <= 2.5, "%.2f s (median), %.2f (P90), %.2f (most)" % [p.call(durs, 0.5), p.call(durs, 0.9), p.call(durs, 1.0)]],
		["N6 the net holds one that has counted before", tends > 0 and held == tends, "%d of %d" % [held, tends]]]:
		print("%s %s  %s" % ["PASS" if r[1] else "FAIL", r[0], r[2]]); bad += int(not r[1])
	bad += _last()
	print("after a basket: %d failed" % bad); quit(int(bad > 0))
func _last() -> int:
	var L := Roster.LIST; var said := []; var good := 0
	for sd in 4:
		var run := MatchRunner.new(); root.add_child(run); run.set_physics_process(false); run.start([L[0], L[3], L[5]], [L[1], L[2], L[4]], [3, 3, 3, 3, 3, 3], 60 + sd, RuleSet.opts(RuleSet.make("street"))); var m := run.sim
		while m.phase != MatchSim.Phase.LIVE: run.tick()
		for i in 60: run.tick()
		m.score = [20, 3] if sd % 2 == 0 else [3, 20]; var guard := 0
		while m.phase != MatchSim.Phase.OVER and guard < 20000: run.hold = 0; run.tick(); guard += 1
		var low := 9.0; var t := -1; for i in 120: run.hold = 0; run.tick(); low = minf(low, m.ball.pos.y); if t < 0 and low < 0.5: t = i
		good += int(m.over_reason == "TARGET" and t >= 0); said.append("%s: on the floor after %.2f s, lowest %.2f m" % [m.over_reason, t / 60.0, low]); run.free()
	print("%s N5 the last basket falls too  %s" % ["PASS" if good == 4 else "FAIL", "; ".join(said)]); return int(good < 4)
