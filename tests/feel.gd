extends SceneTree
## What the Owner found on the first play-test (KI-24), kept as checks: a tap fakes and a hold shoots (CR-068), no press is lost during a move, the net moves, a catch stays in front, the graphics choice sticks.
## godot --headless --path game -s ../tests/feel.gd   exit 1 on failure. SIMULATED fingers; no real phone.
var done := 0
var fails := 0
var F := {}
var aid := false                           # the setting "one tap"
func ok(c: bool, n: String, info := "") -> void:
	done += 1
	if not c: fails += 1
	print("PASS " if c else "FAIL ", n, "  ", info)
func _initialize() -> void:
	SaveGame.path = "user://test_feel_%d.json" % OS.get_process_id(); _clean()          # its own file: several copies of this test may run at once
	_go.call_deferred()
func _clean() -> void:
	for x: String in ["", ".bak", ".bak2", ".tmp"]: if FileAccess.file_exists(SaveGame.path + x): DirAccess.remove_absolute(ProjectSettings.globalize_path(SaveGame.path + x))
func _go() -> void:
	_shots(); _roll(); await _net(); await _warmed(); _runners(); _hands(); _raised(); _dribble(); _framed(); _in_view(); _carry(); await _quality()
	_clean(); print("feel: %d checks, %d failed" % [done, fails]); quit(1 if fails else 0)

## Plays until the player dribbles outside, then presses. c: sprint, skill, tick of the press, ticks held, swipe down. Returns [first outcome, ticks from press to it].
func _press(sd: int, dev: String, sprint: bool, skill: int, at: int, held: int, fake := false) -> Array:
	var run := MatchRunner.new(); root.add_child(run); run.set_physics_process(false); run.start(Roster.LIST.slice(0, 1), Roster.LIST.slice(3, 4), [3, 0], sd, {"human": 0, "first": 0}); var m := run.sim
	var pi := PlayerInput.new(); pi.device = dev; pi.assist = aid; pi.me = m.players[0]; var clk := {"n": 0}; pi.clock = func() -> int: clk.n += 1; return clk.n * 16667
	run.human_input = func(it: Intent) -> void: it.move = F.mv; it.sprint = F.sp; it.skill = F.sk; it.shoot = F.sh; pi.has_ball = m.owner == 0; pi._keep(it); pi._auto(it, pi._tick_us())
	var ev := []; run.happened.connect(func(e: Dictionary) -> void: if e.get("who", -1) == 0: ev.append([m.tick, e.type]))
	F = {"mv": Vector2.ZERO, "sp": false, "sk": 0, "sh": false}; var t0 := -1; var p := m.players[0]
	for k in 1500:
		F.mv = Vector2(0.6 - p.pos.x, 6.6 - p.pos.y).limit_length(1.0) * 0.8; run.tick()
		if m.owner == 0 and m.cleared and m.phase == MatchSim.Phase.LIVE and m.bstate == MatchSim.B.DRIBBLE and p.act == 0 and k > 60 + sd % 31: t0 = m.tick; break
	var res := ["no ball", 0]
	if t0 >= 0:
		ev.clear()
		for j in 150:
			F = {"mv": Vector2(0.6, 0.1) if j < at else Vector2.ZERO, "sp": sprint, "sk": skill if j == 0 else 0, "sh": j >= at and j < at + held}
			if fake and j == at + held: pi.fake = true
			run.tick()
			for e: Array in ev: if res[0] == "no ball" and e[0] - t0 > at and e[1] in ["SHOT", "PUMP", "CANCELLED", "EXPIRED", "REJECTED"]: res = [e[1], e[0] - t0 - at]
			if res[0] != "no ball" or m.owner != 0 and p.act != PlayerSim.Act.SHOT: break
	run.free(); pi.free(); return res
func _many(n: String, want: String, ms: int, dev: String, sprint: bool, skill: int, at: int, held: int, fake := false) -> void:
	var out := {}; var t := []; var had := 0
	for i in 40:
		var r := _press(500 + i, dev, sprint, skill, at, held, fake)
		if r[0] == "no ball": continue                     # stolen or bumped away: not a question of the button
		had += 1; out[r[0]] = out.get(r[0], 0) + 1; if r[0] == want: t.append(r[1])
	if want == "": ok(had >= 25 and not out.has("SHOT"), n, str(out)); return
	t.sort(); var mid: int = t[t.size() / 2] * 1000 / 60 if t.size() else 0; ok(had >= 25 and t.size() == had and (ms == 0 or mid <= ms), n, "%s, typical %d ms" % [out, mid])
func _shots() -> void:
	var S := Intent.Skill
	for dev: String in ["touch", "keys"]:                   # the length of the press decides (Owner, 2026-12-25): until his feet leave the floor it is a fake
		for h: int in [1, 5, 11] if dev == "touch" else [5]: _many("%s: a tap of %d ms fakes" % [dev, h * 1000 / 60], "PUMP" if dev == "touch" else "", 400, dev, false, 0, 3, h)
	_many("a tap while sprinting fakes", "PUMP", 400, "touch", true, 0, 3, 5)
	for h: int in [12, 18, 26, 34]: _many("held for %d ms it is a shot" % (h * 1000 / 60), "SHOT", 900, "touch", false, 0, 3, h)
	_many("held while sprinting", "SHOT", 900, "touch", true, 0, 3, 26); aid = true; _many("the setting \"one tap\" still shoots with a tap", "SHOT", 600, "touch", false, 0, 3, 5); aid = false
	for sk: Array in [["crossover", S.CROSS], ["behind the back", S.BEHIND], ["hesitation", S.HESI], ["step-back", S.STEPBACK], ["spin", S.SPIN]]: _many("a tap 0.15 s after " + sk[0], "PUMP", 1100, "touch", false, sk[1], 9, 5); _many("SHOOT held 0.15 s after " + sk[0], "SHOT", 1500, "touch", false, sk[1], 9, 40)
	_many("SHOOT held through a crossover with a key", "SHOT", 1300, "keys", false, S.CROSS, 9, 90); _many("a swipe down on SHOOT fakes", "PUMP", 0, "touch", false, 0, 3, 3, true)
	var early := {}
	for i in 20: var r := _press(700 + i, "keys", false, 0, 3, 1); early[r[0]] = early.get(r[0], 0) + 1
	ok(not early.has("SHOT"), "with keys a tap is still a fake or taken back", str(early))
## Sliding the thumb from SPRINT to SHOOT, and a tap that begins and ends between two ticks.
func _roll() -> void:
	var t := TouchControls.new(); var pi := PlayerInput.new(); root.add_child(pi); root.add_child(t); t.owner_input = pi; t.mode = "ball"; var s := t.spots()
	var touch := func(at: Vector2, down: bool) -> void: var e := InputEventScreenTouch.new(); e.index = 2; e.position = at; e.pressed = down; t._input(e)
	touch.call(s.sprint[0], true); var d := InputEventScreenDrag.new(); d.index = 2; d.position = s.shoot[0]; t._input(d); var it := Intent.new(); t.fill(it, Vector2.ZERO, pi); ok(it.shoot and not it.sprint, "the thumb rolls from SPRINT onto SHOOT")
	touch.call(s.shoot[0], false); t.let_go(); touch.call(s.shoot[0], true); touch.call(s.shoot[0], false); it = Intent.new(); t.fill(it, Vector2.ZERO, pi); var first := it.shoot; it = Intent.new(); t.fill(it, Vector2.ZERO, pi); ok(first and not it.shoot, "a tap between two ticks counts once"); t.free(); pi.free()
func _net() -> void:
	var peak := []
	for fps: float in [60.0, 30.0]:
		for off: Vector2 in [Vector2.ZERO, Vector2(0.06, 0.0)]:
			var h := Hoop.new(); root.add_child(h); await process_frame; var b := Vector3(off.x, 3.6, off.y); var v := Vector3(0, -4.0, 0); var big := 0.0; var seen := 0.0; var late := 0.0
			for i in int(fps * 4.0):
				v.y -= 9.81 / fps; b += v / fps; h.step(b, v, 1.0 / fps); var mv := 0.0
				for k in h.P.size(): mv = maxf(mv, h.P[k].distance_to(h.rest[k]))
				big = maxf(big, mv); seen += float(mv > 0.02) / fps; if i > fps * 3.5: late = maxf(late, mv)
			peak.append(big); ok(big > 0.06 and big < 0.19 and seen > 0.4 and late < 0.01, "the net moves and comes to rest, %d frames a second, %.0f cm off centre" % [fps, off.x * 100], "%.1f cm for %.1f s" % [big * 100, seen]); h.free()
	ok(absf(peak[0] - peak[2]) < 0.03, "the same at 30 and 60 frames a second", str(peak))
## A browser stops for 0.1 s when a spark needs a shader that was thrown away: the materials that were drawn first must outlive their sparks.
func _warmed() -> void:
	var run := MatchRunner.new(); root.add_child(run); run.set_physics_process(false); run.start([Roster.LIST[0]], [Roster.LIST[1]], [1, 1], 5)
	var v := MatchView.new(); root.add_child(v); v.setup(run); var p := v.fx.pop; var mat := p.material_override
	ok(p.last.size() == Pop.K.size() and p.visible and p.ends > 0.2 and v.fx.focus.visible, "every kind of effect is drawn once before play", str(p.last))
	for e: Dictionary in [{"type": "DUNK", "who": 0}, {"type": "BLOCK", "who": 1, "on": 0}, {"type": "STEAL", "who": 1, "on": 0}]: v.fx.event(e, run.sim)
	var kids := v.fx.find_children("*", "GeometryInstance3D", true, false); ok(kids.size() == 2 and p.material_override == mat and (mat as ShaderMaterial).shader == Pop.SHADER, "the same material draws them in play, nothing new is made", str(kids.size()))
	ok(v.close.render_target_update_mode == SubViewport.UPDATE_ALWAYS, "the close-up is drawn once before play"); v.queue_free(); run.queue_free(); await process_frame
## A pass to a free man on the run is caught: he slows down for the spot where it comes down instead of running through it.
func _runners() -> void:
	for kind in 3:
		var n := 0; var got := 0; var worst := ""
		for sd in 2500:
			var r := RandomNumberGenerator.new(); r.seed = 900 + sd; var m := MatchSim.new(); m.setup(Roster.LIST.slice(0, 3), Roster.LIST.slice(3, 6), 50 + sd, {"first": 0, "target": 0, "time": 600.0, "practice": true}); m.phase = MatchSim.Phase.LIVE; m.tick = 1000; m.cleared = true; m.use_shot_clock = false
			var its := []; for i in 6: its.append(Intent.new())
			var a := m.players[0]; var b := m.players[1]; a.pos = Vector2(r.randf_range(-5, 5), 6.5); b.pos = Vector2(r.randf_range(-5, 5), r.randf_range(1, 7)); m.players[2].pos = Vector2(6.5, 7.0 if b.pos.x < 0.0 else 0.6)
			for i in 3: m.players[3 + i].pos = Vector2(-6.8 + i, 9.0)
			if b.pos.distance_to(a.pos) < 2.5: continue
			var way := Vector2.from_angle(r.randf() * TAU); BallPlay.give(m, a)
			for i in 45:                                     # up to full speed
				its[1].clear(); its[1].move = way; its[1].sprint = true; m.step(its); m.events.clear()
			if not Court.in_bounds(b.pos + b.vel * 0.6, 0.5) or (b.pos + b.vel * 0.6).length() < 1.6 or b.vel.length() < 4.5 or m.owner != 0 or b.pos.distance_to(a.pos) < 5.0: continue
			n += 1; a.info = {"to": 1, "kind": kind}; m.ball.pos = Vector3(a.pos.x, 1.5, a.pos.y); BallPlay.release_pass(m, a); its[1].clear()
			for i in 110:
				m.step(its); m.events.clear()
				if m.owner >= 0 or m.bstate != MatchSim.B.PASS: break
			got += int(m.owner == 1)
			if m.owner != 1: worst = "seed %d, %.2f m from it" % [sd, b.pos.distance_to(Court.flat(m.ball.pos))]
		ok(n >= 150 and got >= n * 0.95, "a free man on the run catches a %s" % ["straight pass", "lob", "bounce pass"][kind], "%d of %d %s" % [got, n, worst])
func _hands() -> void:
	var tot := 0; var back := 0; var twist := 0; var head := 0; var held := 0
	for sd in 3:
		var run := MatchRunner.new(); root.add_child(run); run.set_physics_process(false); run.start(Roster.LIST.slice(0, 3), Roster.LIST.slice(3, 6), [3, 3, 3, 3, 3, 3], 300 + sd); run.fixed_alpha = 1.0
		var v := MatchView.new(); root.add_child(v); v.setup(run); v.set_process(false); var m := run.sim; var got := {}
		for i in 4000:
			run.tick(); v._process(1.0 / 60.0)
			for p in m.players:
				var an: Animator = v.anims[p.id]; got[p.id] = got.get(p.id, 0) + 1 if m.owner == p.id else 0; var fw := Vector3(sin(p.face), 0, cos(p.face))
				if m.owner == p.id and got[p.id] > 4 and m.bstate == MatchSim.B.HELD and not (p.act == PlayerSim.Act.PASS and p.info.get("st", "") == "behind"): held += 1; var o := m.ball.pos - Vector3(p.pos.x, p.y, p.pos.y); head += int(o.y < p.data.height + 0.1 and o.dot(fw) < -0.05)
				if not (m.bstate == MatchSim.B.PASS and m.passing.get("to", -1) == p.id or got[p.id] in range(1, 13) or an.claim > 0.1 and m.owner < 0): continue
				for k in 2:
					if an.ik_w[k] < 0.5: continue
					var a: int = Animator.L_ARM + 1 if k == 0 else Animator.R_ARM + 1; tot += 1; back += int((an.gp[a + 2] - an.gp[a]).dot(fw) < -0.10)
					twist += int(rad_to_deg((an.gp[a + 2] - an.gp[a + 1]).normalized().angle_to(an.g[a + 2] * Vector3(1.0 if k == 0 else -1.0, 0, 0))) > 100.0)
		run.free(); v.free()
	ok(tot > 3000 and back < tot * 0.02, "hands that take a ball stay in front of the shoulders", "%d of %d behind" % [back, tot]); ok(twist < tot * 0.01, "no wrist bends over 100 degrees", "%d of %d" % [twist, tot]); ok(held > 500 and head < held * 0.01, "a held ball is not carried behind the body", "%d of %d" % [head, held])
## An arm that calls for the ball or contests a shot goes up in front of the shoulder with a straight wrist, standing and on the run (KI-28).
func _raised() -> void:
	for what: String in ["calls for the ball", "contests a shot"]:
		var n := 0; var behind := 0.0; var bent := 0.0; var twist := 0.0; var low := 9.0; var who := ["", "", ""]
		for c in 6:
			for mv: Vector2 in [Vector2.ZERO, Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
				var run := MatchRunner.new(); root.add_child(run); run.set_physics_process(false); var l := Roster.LIST; run.start([l[c]], [l[(c + 1) % 6]], [0, 0], 5, {"human": 0, "first": 0}); run.fixed_alpha = 1.0
				var v := MatchView.new(); root.add_child(v); v.setup(run); v.set_process(false); var m := run.sim; var p := m.players[0]; var an: Animator = v.anims[0]; var call := what.begins_with("calls")
				run.human_input = func(it: Intent) -> void: it.clear(); it.move = mv
				while m.phase != MatchSim.Phase.LIVE: run.tick()
				p.pos = Vector2(0, 7) - mv * 2.0; p.vel = Vector2.ZERO; m.owner = -1; m.bstate = MatchSim.B.LOOSE; m.players[1].pos = Vector2(6, 1)
				for i in 75:
					m.ball.pos = Vector3(-6.5, 0.2, 9.5); m.ball.vel = Vector3.ZERO; m.players[1].pos = Vector2(6, 1); run.tick(); m.offense = 0 if call else 1
					if i >= 20: p.calling = 9 if call else 0; p.hands_up = not call; p.stance = not call
					v._process(1.0 / 60.0); if i < 24: continue
					var fw := Vector3(sin(p.face), 0, cos(p.face))
					for k in ([1] if call else [0, 1]):
						var a: int = Animator.L_ARM + 1 if k == 0 else Animator.R_ARM + 1; var x := Vector3(1.0 if k == 0 else -1.0, 0, 0); var arm := an.gp[a + 2] - an.gp[a]; var fore := (an.gp[a + 2] - an.gp[a + 1]).normalized()
						var at := "%s %s tick %d" % [l[c].id, mv, i - 20]; n += 1; var b := rad_to_deg(fore.angle_to(an.g[a + 2] * x)); if b > bent: bent = b; who[1] = at
						var q := an.g[a + 1].inverse() * an.g[a + 2]; var t := absf(rad_to_deg(wrapf(2.0 * atan2(q.x, q.w), -PI, PI))); if t > twist: twist = t; who[2] = at
						if i >= 36: low = minf(low, arm.y); if -arm.dot(fw) > behind: behind = -arm.dot(fw); who[0] = at
				run.free(); v.free()
		ok(n > 1500 and behind < 0.02 and low > 0.35, "an arm that %s is up and not behind the shoulder" % what, "%.0f cm behind (%s), %.0f cm up" % [behind * 100, who[0], low * 100])
		ok(bent < 40.0, "the wrist stays straight when it " + what, "%.0f degrees (%s)" % [bent, who[1]]); ok(twist < 95.0, "nor is it wrung", "%.0f degrees (%s)" % [twist, who[2]])
## Wherever I stand, the man with the ball is in the picture, not under it or beside it (found by playing, rc.8).
func _framed() -> void:
	var run := MatchRunner.new(); root.add_child(run); run.set_physics_process(false); run.start(Roster.LIST.slice(0, 3), Roster.LIST.slice(3, 6), [3, 3, 3, 3, 3, 3], 5, {"human": 0, "first": 1}); run.fixed_alpha = 1.0
	var view := MatchView.new(); root.add_child(view); view.setup(run); view.set_process(false); var m := run.sim; for i in 200: run.tick()
	for i in 600:
		if m.owner >= 0: break
		run.tick()          # somebody has to hold the ball: with the new play it may be in the air just then
	var n := 0; var out := []; var size := view.cam.get_viewport().get_visible_rect().size
	for me: Vector2 in [Vector2(0, 0.4), Vector2(-6, 0.6), Vector2(6, 1.0), Vector2(0, 5), Vector2(-5, 6), Vector2(3, 9)]:
		for at: Vector2 in [Vector2(0, 8.5), Vector2(-6.2, 7.5), Vector2(6.2, 7.5), Vector2(-6.8, 1), Vector2(6.8, 1), Vector2(0, 3), Vector2(3.5, 10.0)]:
			if m.owner < 0: break
			var h := m.players[m.owner]; m.players[0].pos = me; m.players[0].was = me; h.pos = at; h.was = at
			for i in 150: view._camera(Vector3(at.x, 1.0, at.y), 1.0 / 60.0); view.chars[0].position = Vector3(me.x, 0, me.y)
			n += 1
			for q: Vector2 in [me, at]:
				for y: float in [0.0, 1.7]:
					var s := view.cam.unproject_position(Vector3(q.x, y, q.y)) / size
					if s.x < 0.03 or s.x > 0.97 or s.y > 1.0 or s.y < 0.0: out.append("me %s ball %s: %s at %.2f %.2f" % [me, at, "me" if q == me else "ball", s.x, s.y]); break
	ok(n == 42 and out.is_empty(), "the man with the ball stays in the picture", "%d places, out of it: %s" % [n, out.slice(0, 6)]); run.free(); view.free()
## In real play, on a phone and on a folding phone: I and the ball are always in the picture, the men I can pass to nearly always, and the camera does not jerk to do it (CR-024).
func _in_view() -> void:
	for size: Vector2i in [Vector2i(844, 390), Vector2i(951, 669)]:
		var sv := SubViewport.new(); sv.size = size; root.add_child(sv); var n := 0; var me := 0; var ball := 0; var mate := 0; var tall := []; var jerk := []
		for s in 4:
			var run := MatchRunner.new(); sv.add_child(run); run.set_physics_process(false); var l := Roster.LIST.duplicate(); l.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return hash([x.id, s]) < hash([y.id, s])); run.start(l.slice(0, 3), l.slice(3, 6), [3, 3, 3, 3, 3, 3], 100 + s); run.fixed_alpha = 1.0
			var view := MatchView.new(); sv.add_child(view); view.setup(run); view.set_process(false); view.cam.current = true; var m := run.sim; var c0 := Vector3.ZERO; var v0 := Vector3.ZERO; var live := 0
			for t in 60 * 80:
				run.tick(); if t % 2: continue
				for i in 6: view.chars[i].position = Vector3(m.players[i].pos.x, 0, m.players[i].pos.y)
				var bp := m.ball.pos if m.owner < 0 else Vector3(m.players[m.owner].pos.x, 1.0, m.players[m.owner].pos.y)
				run.hold = 0; view.focus = -1; view.cine = {}; view.punch = 0.0; view.shake = 0.0; run.human = 0; view._camera(bp, 1.0 / 30.0); run.human = -1
				var v := (view.cam_pos - c0) * 30.0; live = live + 1 if m.phase == MatchSim.Phase.LIVE else 0
				if live > 3: jerk.append((v - v0).length() * 30.0)
				c0 = view.cam_pos; v0 = v; if live == 0: continue
				var out := func(p: Vector3) -> int: var q := view.cam.unproject_position(p) / Vector2(size); return int(view.cam.is_position_behind(p) or q.x < 0.02 or q.x > 0.98 or q.y < 0.0 or q.y > 0.99)
				var p0 := view.chars[0].position; n += 1; ball += out.call(bp); me += out.call(p0 + Vector3.UP)
				for i in [1, 2]: mate += out.call(view.chars[i].position + Vector3.UP)
				tall.append(absf(view.cam.unproject_position(p0).y - view.cam.unproject_position(p0 + Vector3(0, 1.85, 0)).y) / size.y)
			run.free(); view.free()
		tall.sort(); jerk.sort(); var pc := 100.0 / maxi(n, 1)
		ok(n > 2000 and me * pc < 0.2 and ball * pc < 0.5 and mate * pc / 2 < 5.0, "%d x %d: the game stays in the picture" % [size.x, size.y], "out of it: me %.1f %%, ball %.1f %%, team-mates %.1f %%" % [me * pc, ball * pc, mate * pc / 2])
		ok(tall[tall.size() / 20] >= 0.11, "and nobody gets too small", "I am %.0f %% of the height, %.0f %% at P5; camera acceleration P95 %.1f m/s2" % [100 * tall[tall.size() / 2], 100 * tall[tall.size() / 20], jerk[jerk.size() * 95 / 100]]); sv.free()
## The hand works with the ball (KI-29): it pushes it down, follows through and comes up again to meet it.
func _dribble() -> void:
	for who: String in ["lok", "imani", "bao"]:
		for v: Vector2 in [Vector2.ZERO, Vector2(0, -0.6)]:
			var run := MatchRunner.new(); root.add_child(run); run.set_physics_process(false); run.start([Roster.by_id(who)], [], [0], 5, {"human": 0, "first": 0, "practice": true}); run.fixed_alpha = 1.0
			var view := MatchView.new(); root.add_child(view); view.setup(run); view.set_process(false); var m := run.sim; var p := m.players[0]; var an: Animator = view.anims[0]
			run.human_input = func(it: Intent) -> void: it.clear(); it.move = v if m.dribble_used else Vector2(0, 0.6)
			var lo := 9.0; var hi := 0.0; var hand := []; var touch := 0; var n := 0; var worst := 0.0
			for i in 420:
				if i % 60 == 0: p.pos = Vector2(0, 8.0)
				run.tick(); view._process(1.0 / 60.0); if i < 240 or i % 60 < 12: continue
				var k: int = Animator.R_ARM + 3 if m.db.get("hand", 1) == 1 else Animator.L_ARM + 3; var y := an.gp[k].y; lo = minf(lo, y); hi = maxf(hi, y); hand.append(y); n += 1
				var gap := absf((an.gp[k] + an.g[k] * Vector3(0.085 if k == Animator.L_ARM + 3 else -0.085, 0, 0) * an.model.height / 1.85).distance_to(view.ball.position) - Court.R)
				if not m.db.air: touch += 1; worst = maxf(worst, gap)
			var still := 0; for i in range(1, hand.size()): still += int(absf(hand[i] - hand[i - 1]) < 0.002)
			ok(hi - lo > (0.26 if v == Vector2.ZERO else 0.20) and touch > n * 0.25 and touch < n * 0.5 and still < n * 0.15 and worst < 0.05, "%s dribbles with the hand, %s" % [who, "standing" if v == Vector2.ZERO else "moving"], "hand travels %.0f cm, on the ball %d %% of the time, still %d %%, at most %.0f mm off it" % [(hi - lo) * 100, touch * 100 / maxi(n, 1), still * 100 / maxi(n, 1), worst * 1000]); run.free(); view.free()
## A ball won while running must reach the chest on the same path, seen from the body, as when standing still.
func _carry() -> void:
	var off := 0.0
	for ang: float in [0.0, 1.5, 2.6, -2.6]:
		var path := [[], []]
		for run in 2:
			var m := MatchSim.new(); m.setup([Roster.LIST[0]], [Roster.LIST[5]], 5, {"first": 0}); var its := [Intent.new(), Intent.new()]; var v := Vector2(0, -6.0 * run)
			while m.phase != MatchSim.Phase.LIVE: m.step(its)
			var p := m.players[0]; m.players[1].pos = Vector2(-7, 9); p.pos = Vector2(0, 9); its[0].move = v.normalized(); its[0].sprint = run == 1; m.owner = -1; m.bstate = MatchSim.B.LOOSE; m.step(its); p.vel = v; p.face = PI
			m.ball.pos = Vector3(p.pos.x + sin(PI + ang) * 0.6, 1.3, p.pos.y + cos(PI + ang) * 0.6); BallPlay.give(m, p)
			for i in 5: m.step(its); path[run].append((m.ball.pos - Vector3(p.pos.x, p.y, p.pos.y)).dot(Vector3(sin(p.face), 0, cos(p.face))))
		for i in 5: off = maxf(off, absf(path[0][i] - path[1][i]))
	ok(off < 0.03, "a ball won on the run does not trail behind the body", "%.1f cm" % (off * 100))
func _quality() -> void:
	SaveGame.load_all(); SaveGame.data.settings.quality = 1; SaveGame.data.settings.auto_quality = true; var main := Main.new(); root.add_child(main); await process_frame; main.screens.go("settings"); await process_frame
	var b: SlantButton = null
	for c in main.screens.box.get_children(): if b == null and c is SlantButton and c.label.begins_with(Tx.s("quality.1")): b = c
	ok(b != null, "the graphics button shows the level", "%s %s" % [main.screens.current, main.screens.box.get_children().filter(func(c: Node) -> bool: return c is SlantButton).slice(0, 5).map(func(c: SlantButton) -> String: return c.label)]); if b: b.pressed.emit(); await process_frame
	ok(SaveGame.data.settings.quality == 2 and not SaveGame.data.settings.auto_quality, "choosing a level switches the automatic one off, so it stays"); main.queue_free(); await process_frame
