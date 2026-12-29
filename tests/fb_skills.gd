extends "res://../tests/fb_play.gd"
## CR-142: the skills of the footballers, their simulation. godot --headless --path game -s ../tests/fb_skills.gd [-- names of skills, or: same, computer]
##   S1 without skills every tick is as before     S2 each lights its button in its situation and not elsewhere, goes off when the button is pressed while it is lit, and then rests
##   S3 each does something and none always works     S4 the computer has them by the same rules, who has none uses none     S10 the same buttons give the same match again
var n := 0
func ok(c: bool, what: String, d := "") -> void: n += 1; bad += int(not c); if not c: print("FAIL %s  %s" % [what, d])
## me: 0. us, them: [who, place, speed]. ball: who has it. stick: where 0 runs. away: a scene in which it must not light. late: the longest a man waits before he presses, ticks.
const S := {
	"cannon": {"us": [["bao", Vector2(0.5, 1.0), Vector2(2.0, 0)]], "them": [["rocco", Vector2(6.0, -3.0), Vector2.ZERO]], "ball": 0, "hold": 20, "away": Vector2(7.0, 1.0)},
	"calm": {"us": [["bao", Vector2(9.0, 1.6), Vector2(1.5, 0)]], "them": [["rocco", Vector2(8.6, 2.5), Vector2(1.5, 0)]], "ball": 0, "hold": 8, "away": Vector2(2.0, 1.6)},
	"onetouch": {"us": [["mika", Vector2(5.0, 1.5), Vector2.ZERO], ["chiu", Vector2(4.0, -4.5), Vector2.ZERO]], "them": [["rocco", Vector2(-4.0, -6.0), Vector2.ZERO]], "ball": 1, "hold": 90, "away": Vector2(-6.0, 1.5)},
	"swerve": {"us": [["mika", Vector2(6.5, 3.6), Vector2.ZERO]], "them": [["rocco", Vector2(9.1, 2.16), Vector2.ZERO]], "ball": 0, "hold": 14, "away": Vector2(6.5, 0.2)},
	"boards": {"us": [["chiu", Vector2(-1.5, 5.2), Vector2.ZERO], ["mika", Vector2(4.6, 5.0), Vector2.ZERO]], "them": [["rocco", Vector2(1.0, 5.2), Vector2.ZERO]], "ball": 0, "spread": Vector2(0.6, 0.2), "hold": 3, "to": 1, "away": Vector2(4.4, -3.0)},
	"thread": {"us": [["chiu", Vector2(-3.0, 0.0), Vector2.ZERO], ["mika", Vector2(4.5, 0.4), Vector2.ZERO]], "them": [["rocco", Vector2(1.2, 0.70), Vector2.ZERO]], "ball": 0, "hold": 3, "to": 1, "away": Vector2(4.4, -5.0)},
	"givego": {"us": [["lok", Vector2(-1.0, 0.0), Vector2(1.0, 0)], ["mika", Vector2(1.0, 4.5), Vector2.ZERO]], "them": [["rocco", Vector2(0.6, -0.6), Vector2.ZERO]], "ball": 0, "hold": 3, "to": 1, "away": Vector2(-5.0, 0.0)},
	"burst": {"us": [["lok", Vector2(-1.0, 0.0), Vector2(4.5, 0)]], "them": [["rocco", Vector2(1.9, 1.0), Vector2.ZERO]], "ball": 0, "hold": 1, "away": Vector2(4.0, 0.0)},
	"nutmeg": {"us": [["lok", Vector2(-1.0, 0.0), Vector2(2.4, 0)]], "them": [["rocco", Vector2(1.0, 0.05), Vector2.ZERO]], "ball": 0, "hold": 1, "stance": true, "away": Vector2(4.0, 0.0)},
	"chain": {"us": [["lok", Vector2(-1.0, 0.0), Vector2(3.5, 0)]], "them": [["rocco", Vector2(1.3, 0.1), Vector2.ZERO]], "ball": 0, "hold": 1, "before": true, "away": Vector2(4.0, 0.0)},
	"spin": {"us": [["chiu", Vector2(-1.0, 0.0), Vector2(1.6, 0)]], "them": [["rocco", Vector2(-1.35, 0.95), Vector2(1.6, 0)]], "ball": 0, "hold": 1, "away": Vector2(4.0, 0.0)},
	"hook": {"us": [["rocco", Vector2(0.0, 0.5), Vector2(-2.0, 0)]], "them": [["mika", Vector2(1.8, 0.0), Vector2(-5.2, 0)]], "ball": 1, "hold": 1, "away": Vector2(-4.5, 0.5)},
	"recover": {"us": [["imani", Vector2(1.5, 0.35), Vector2(-5.6, 0)]], "them": [["chiu", Vector2(0.0, 0.0), Vector2(-4.4, 0)]], "ball": 1, "hold": 1, "away": Vector2(-4.5, 0.5)},
	"sweep": {"us": [["rocco", Vector2(0.0, 0.0), Vector2(0.5, 0)]], "them": [["mika", Vector2(3.4, 2.2), Vector2(-4.2, -0.6)]], "ball": 1, "hold": 1, "away": Vector2(-4.5, 0.5)},
	"shutter": {"us": [["bao", Vector2(-8.6, 0.45), Vector2.ZERO]], "them": [["mika", Vector2(-5.6, 1.5), Vector2(-1.0, 0)]], "ball": 1, "hold": 1, "away": Vector2(-4.0, 1.5)},
	"anchor": {"us": [["rocco", Vector2(-1.6, 0.1), Vector2.ZERO]], "them": [["lok", Vector2(1.6, 0.0), Vector2(-4.4, 0)]], "ball": 1, "hold": 200, "away": Vector2(4.5, 0.5)}}

const GOES := ["swerve", "boards", "nutmeg", "chain", "burst", "hook"]          # in these scenes the situation goes away by itself
const ONLY := ["onetouch", "anchor"]         # nothing of them is left when the situation is over: the ball has been stopped, the move has been made

func _go() -> void:
	var only := OS.get_cmdline_user_args(); var part := func(k: String) -> bool: return only.is_empty() or k in only
	ok(S.size() == FbArts.ALL.size() and FbArts.ALL.keys().all(func(a: String) -> bool: return S.has(a)), "every skill is tried"); for id: String in FbArts.OF: ok(FbArts.OF[id].size() == 5 and FbArts.OF[id].all(func(a: String) -> bool: return FbArts.ALL.has(a)), "five for " + id)
	ok(FbArts.ALL.keys().all(func(a: String) -> bool: return FbArts.OF.values().any(func(l: Array) -> bool: return a in l)), "no skill without an owner"); ok(FbArts.DEFENCE.all(func(a: String) -> bool: return FbArts.ALL.has(a)), "the skills of the defence are skills")
	ok(FbArts.plain(FbRoster.by_id("lok")) == {"burst": 0, "nutmeg": 0, "chain": 0}, "the first three, without stars", str(FbArts.plain(FbRoster.by_id("lok"))))
	for a: String in FbArts.ALL: if part.call(a): _one(a)
	if part.call("cannon"): _stride(); _kick_off(); _round()
	if part.call("sweep"): _in_that_tick(); _thumb()
	if part.call("same"): _same()
	if part.call("computer"): _computer()
	print("fb_skills: %d checks, %d failed" % [n, bad]); quit(1 if bad else 0)

func stage(a: String, with_: bool, seed_: int, at := Vector2.INF) -> FbSim:
	var q: Dictionary = S[a]; sd = seed_; var home: Array = q.us.map(func(x: Array) -> Dictionary: return man(x[0])); if with_: home[0]["arts"] = {a: 0}
	var m := scene(home, q.them.map(func(x: Array) -> Dictionary: return man(x[0])), {"human": 0}); var all: Array = q.us + q.them; var ball: int = q.us.size() if q.ball == 1 and q.us.size() == 1 else q.ball
	for i in all.size():
		var to: Vector2 = all[i][1]; if i == q.us.size() and seed_ >= 100: to += Vector2.from_angle(seed_ * 2.4) * (0.02 + 0.006 * (seed_ % 20)) + (q.get("spread", Vector2.ZERO) as Vector2) * Vector2(fmod(seed_ * 0.618, 1.0) * 2.0 - 1.0, fmod(seed_ * 0.382 + 0.5, 1.0) * 2.0 - 1.0)          # nobody stands quite where the table says
		if i == 0 and at != Vector2.INF: to = at
		var v: Vector2 = all[i][2]; var look := v if v != Vector2.ZERO else ((all[ball][1] as Vector2) - to if i != ball else (Vector2(13, 0) if i < q.us.size() else Vector2(-13, 0)) - to); put(m, i, to, look, v)
	give(m, ball); m.players[0].lit.clear(); return m          # he was put here from the kick-off: no light comes with him (as in FbSim._line_up)
## What everybody holds in tick j. press: 0 presses his button since so many ticks, -1 not yet.
func hold(a: String, m: FbSim, j: int, press: int, sd_: int) -> void:
	var q: Dictionary = S[a]; var me := m.players[0]; var it: FbIntent = its[0]; var down: bool = press >= 0 and press < q.hold; var o := m.players[q.us.size()]; var oi: FbIntent = its[q.us.size()]; for x: FbIntent in its: x.clear()
	var goal := FbPitch.goal(0) - me.pos
	match a:
		"cannon", "calm": it.move = goal.normalized() * 0.5; it.aim = goal + Vector2(0, 0.45); it.shoot = down; if a == "calm": oi.move = it.move
		"swerve": it.move = goal.normalized() * 0.05; it.aim = goal; it.shoot = down; oi.slide = j == 12 + sd_ % 16
		"onetouch": its[1].pass_ball = j == 0; its[1].pass_to = 0; its[1].move = me.pos - m.players[1].pos; it.aim = goal + Vector2(0, 0.3); it.move = goal.normalized() * 0.05; it.shoot = down
		"boards", "thread", "givego":
			it.move = (m.players[1].pos - me.pos).normalized() * (0.4 if a != "givego" else 0.7); it.pass_ball = down; it.pass_to = 1
			if a == "givego" and not me.info.get("pass", false) and press > 3 or a == "givego" and me.act == A.PASS and me.t >= me.info.hit: it.move = Vector2.RIGHT; it.sprint = true
			if a != "givego" and m.owner < 0 and m.tick >= o.aware: oi.move = (m.ball.flat() + m.ball.flat_vel() * 0.25 - o.pos).normalized(); oi.sprint = true
		"burst", "chain":
			it.move = Vector2.RIGHT if press < 0 or a == "chain" else Vector2(1.0, -0.7).normalized(); it.sprint = a == "burst"; it.skill = FbIntent.Skill.AUTO if down else FbIntent.Skill.NONE; if a == "chain" and j == 1: it.skill = FbIntent.Skill.BODY_FEINT
			oi.move = (me.pos - o.pos).normalized() * 0.3
		"nutmeg": it.move = Vector2.RIGHT; it.skill = FbIntent.Skill.AUTO if down else FbIntent.Skill.NONE; oi.shield = press < 10 + sd_ % 40; oi.move = Vector2(0, 0.25 * (sd_ % 3 - 1)) if press >= 0 else Vector2.ZERO          # he does not stand still for ever
		"spin": it.move = Vector2.RIGHT * 0.7; it.skill = FbIntent.Skill.AUTO if down else FbIntent.Skill.NONE; oi.move = (m.ball.flat() - o.pos).normalized(); oi.tackle = press == 8 + sd_ % 14
		"hook": oi.move = Vector2.LEFT; oi.sprint = true; it.move = Vector2.LEFT * 0.6; it.tackle = down
		"recover": oi.move = Vector2.LEFT; oi.sprint = true; it.move = (o.pos + o.vel * 0.2 - me.pos).normalized(); it.sprint = true; it.tackle = down
		"sweep": oi.move = Vector2(-4.2, -0.6).normalized(); it.slide = down
		"shutter": oi.move = (FbPitch.goal(1) - o.pos).normalized() * 0.3; oi.aim = FbPitch.goal(1) + Vector2(0, [-0.8, 0.0, 0.8][sd_ % 3]) - o.pos; oi.shoot = j < 16; it.slide = down
		"anchor": oi.move = Vector2.LEFT; oi.skill = FbIntent.Skill.BODY_FEINT if j >= 6 + sd_ % 8 and j < 9 + sd_ % 8 else FbIntent.Skill.NONE; it.shield = press >= 0
## Plays it out: he presses when the situation is there, up to `late` ticks after it; without the skill at the same moment.
## first: he presses in the tick in which the button turns gold, whether the situation is there or only on its way.
func play(a: String, with_: bool, s: int, first := -1) -> Dictionary:          # first: 0 waits for the gold, more: the tick in which it came (for the play without the skill)
	var m := stage(a, with_, 100 + s); var q: Dictionary = S[a]; var me := m.players[0]; var foe: int = q.us.size(); var r := {"art": 0, "named": 0, "said": 0, "late": 0, "in": 0, "v": 0.0, "stray": 0.0, "got": 0, "lost": 0, "blocked": 0, "fooled": 0, "through": 0, "moves": 0, "run": 0.0, "foul": 0, "up": 0.0, "since": -1, "before": 0}
	var b: String = FbArts.ALL[a]; var since := -1; var seen := 0; var last := -1; var from := Vector2.INF; var t0 := -1
	for j in 150:
		if first >= 0:
			if since < 0 and j > 0 and (j == first or first == 0 and FbArts.now(m, me).get(b, "") == a): since = j; r.since = j; r.before = int(not FbArts.fits(m, me, a))
		elif since < 0 and j > 0:          # every other time he presses up to eight ticks after it has begun, else up to a quarter of a second after it has gone
			if FbArts.fits(m, me, a) and (a != "chain" or j > 4): seen += 1; last = j
			if (s % 2 == 0 or a in ONLY) and seen == 1: since = j + (s / 2) % (9 if a != "anchor" else 4)
			elif s % 2 == 1 and last >= 0 and (j - last == 1 + (s / 2) % FbArts.HOLD or seen > 40): since = j; r.late = int(j > last)
		if j == since: r.named = int(FbArts.now(m, me).get(b, "") == a); ok(with_ or FbArts.now(m, me).is_empty(), "S1 no name on a button without skills")
		if since >= 0 and r.art == 0 and FbArts.now(m, me).get(b, "") == a: r.said = 1
		hold(a, m, j, j - since if since >= 0 else -1, s); m.step(its)
		if a in ["burst", "givego"] and t0 < 0 and (a == "burst" and me.act == A.SKILL and me.info.n >= 1 or a == "givego" and me.act == A.PASS and me.t >= me.info.hit): t0 = j; from = me.pos
		if t0 >= 0 and j == t0 + 45: r.run = me.pos.distance_to(from)
		if a == "sweep" and since >= 0 and r.up == 0.0 and j > since + 5 and me.act == A.NONE: r.up = float(j - since)
		for e: Dictionary in m.events:
			match e.type:
				"ART": if e.id == 0: r.art += 1; ok(e.art == a, "S2 the right one goes off " + a, str(e))
				"SHOT":
					if e.id == 0: r.v = e.v; r.stray = absf(rad_to_deg(Vector2(e.dir.x, e.dir.z).angle_to(FbKick.shot_dir(m, me, me.info.aim))))          # from where he meant it to go
				"GOAL": if e.id == 0: r["in"] = 1; ok(e.get("art", "") == (a if with_ and r.art > 0 and a in FbArts.SHOTS else ""), "GOAL says what it came out of " + a, str(e))
				"BLOCK": if e.id == 0: r.blocked = 1; ok(e.get("art", "") == (a if with_ and r.art > 0 and a in ["shutter", "sweep"] else ""), "BLOCK says what it came out of " + a, str(e))
				"STEAL": r.got = maxi(r.got, int(e.id == 0)); r.lost = maxi(r.lost, int(e.id != 0))
				"TRAP": if e.id == 1 and foe == 2 and e.ok: r.got = 1
				"FOOLED": if (e.id == 0) == (a == "anchor"): r.fooled += 1
				"NUTMEG": if e.id == 0: r.through = 1
				"SKILL": if e.id == 0: r.moves += 1
				"FOUL": if e.id == 0: r.foul = 1
		m.events.clear()
		if not m.live(): break
	ok(r.art == 0 or r.said == 1, "S2 %s: nothing goes off that the button did not say" % a, "play %d" % s); return r

func _one(a: String) -> void:
	var b: String = FbArts.ALL[a]; var m := stage(a, true, 7); var me := m.players[0]; var seen := false; var q: Dictionary = S[a]
	for j in 60:          # until it lights; what is shown is what the button would do
		if FbArts.now(m, me) == {b: a}: seen = true; break
		hold(a, m, j, -1, 7); m.step(its)
	ok(seen, "S2 %s lights %s" % [a, b]); if seen: me.rest[a] = m.tick + 30; ok(FbArts.now(m, me) == {} and FbArts.rested(m, me, a) > 0.9 and FbArts.rested(m, me, a) < 1.0, "S2 %s rests" % a, str(FbArts.rested(m, me, a)))
	var y := stage(a, true, 7, q.away); for j in 25: ok(FbArts.now(y, y.players[0]) == {}, "S2 %s: elsewhere the button stays as it is" % a, "tick %d %s" % [j, FbArts.now(y, y.players[0])]); hold(a, y, j, -1, 7); y.step(its)
	var tot := [{}, {}]; const MANY := 60; var went := 0; var ran := 0; var s := 0; var early := [0, 0, 0]; var late := [0, 0, 0]          # pairs of plays, the same but for the skill, until it has gone off often enough. plays, named at the press, went off
	while went < MANY and s < 3 * MANY:
		var r := [play(a, false, s), play(a, true, s)]; ok(r[0].art == 0, "S1 %s: nobody uses what he has not got" % a); ok(r[1].art <= 1, "S2 %s goes off once and rests" % a, str(r[1].art))
		var l := late if r[1].late == 1 else early; l[0] += 1; l[1] += r[1].named; l[2] += int(r[1].art > 0); s += 1
		if r[1].art == 0: continue
		went += 1; if r[0].run <= 0.0 or r[1].run <= 0.0: r[0].run = 0.0; r[1].run = 0.0
		else: ran += 1
		for w in 2: for k: String in r[w]: tot[w][k] = tot[w].get(k, 0) + (r[w][k] if r[w][k] is int else r[w][k] / MANY)
	var X: Dictionary = tot[0]; var Z: Dictionary = tot[1]; var better := false; for d: Dictionary in tot: d.run *= float(MANY) / maxi(ran, 1)          # m, over the pairs in which both have moved
	match a:
		"cannon": better = Z.v > X.v * 1.05 and Z.stray < X.stray and Z.in < MANY
		"calm", "onetouch": better = Z.stray < X.stray * 0.85
		"swerve": better = Z.in > X.in + MANY * 0.1 and Z.in < MANY
		"boards", "thread": better = Z.got > X.got + MANY * 0.1 and Z.got < MANY
		"givego", "burst": better = Z.run > X.run + 0.15
		"nutmeg": better = Z.through > X.through + MANY * 0.1 and Z.through < MANY
		"chain": better = Z.moves > X.moves and Z.fooled > X.fooled and Z.fooled < 2 * MANY
		"spin": better = Z.lost < X.lost - MANY * 0.1 or maxi(X.lost, Z.lost) <= MANY * 0.1 and Z.fooled > X.fooled + MANY * 0.1          # since CR-229 an ordinary move of a person hardly loses the ball either: what the spin adds is that he falls for it
		"hook", "recover": better = Z.got > X.got + MANY * 0.1 and Z.got < MANY
		"sweep": better = Z.got > X.got and Z.up < X.up - 8.0
		"shutter": better = Z.blocked > X.blocked + MANY * 0.1 and Z.blocked < MANY
		"anchor": better = Z.fooled < X.fooled
	var fast := [0, 0, 0, 0]; var E := [{}, {}]          # pressed at the first gold: plays, of these before the situation was there, named, went off
	for i in 40:
		var y1 := play(a, true, i, 0); if y1.since < 0: continue
		var y0 := play(a, false, i, y1.since); fast[0] += 1; fast[1] += y1.before; fast[2] += y1.named; fast[3] += int(y1.art > 0)
		if y1.before == 1:
			for w in 2: for k: String in y1: E[w][k] = E[w].get(k, 0) + [y0, y1][w][k]
	if fast[1] > 0: for w in 2: for k: String in ["v", "stray", "run", "up"]: E[w][k] /= float(fast[1])
	print("%-9s pressed at the first gold %d, %d of them before the situation was there, named %d, went off %d   those before it: without %s   with %s" % ([a] + fast + [_short(E[0]), _short(E[1])]))
	ok(fast[0] >= 30 and fast[2] == fast[0] and fast[3] >= fast[2] * 0.9, "S2 %s: pressed as soon as it is gold, it goes off" % a, str(fast))
	print("%-9s pressed soon %d, named %d, went off %d; pressed up to a quarter of a second after it was over %d, still named %d, went off %d   without %s   with %s" % ([a] + early + late + [_short(X), _short(Z)]))
	ok(went == MANY and early[1] >= early[0] * 0.85 and early[2] >= early[1] * 0.9, "S2 %s goes off when it is pressed" % a, str(early)); ok(late[2] >= late[1] * 0.9 and (not a in GOES or late[2] > 0), "S2 %s: a thumb that is late" % a, str(late)); ok(better, "S3 %s does something and is no promise, %d pairs" % [a, went], "%s | %s" % [_short(X), _short(Z)])
## At a sprint the ball is a stride ahead of him when he lets go of the bar: the shot comes later, and it is still the one the button named.
func _stride() -> void:
	var ahead := 0; var shots := 0; var went := 0
	for s in 40:
		var m := stage("cannon", true, 7, Vector2(-1.5, 1.0)); var me := m.players[0]; var it: FbIntent = its[0]; var named := false; var free := false; me.vel = Vector2(5.5, 0)
		for j in 110:
			for x: FbIntent in its: x.clear()
			it.move = Vector2.RIGHT; it.sprint = true; it.aim = FbPitch.goal(0) - me.pos; it.shoot = j >= 10 + s and j < 18 + s
			if j == 18 + s: named = me.mark == "cannon"
			m.step(its)
			if j == 18 + s: free = named and me.act == A.NONE and not me.kick.is_empty(); ahead += int(free)
			if free and not m.shot.is_empty(): shots += 1; went += me.used.get("cannon", 0); break
	print("cannon let go with the ball a stride ahead: %d, shots %d, went off %d" % [ahead, shots, went]); ok(ahead >= 8 and shots >= 5 and went == shots, "S2 a shot that waits for his foot keeps its name", "%d of %d" % [went, shots])
## No goal counts straight from the kick-off: the button must not call for a shot there, though he stands thirteen metres from the goal.
func _kick_off() -> void:
	var gold := 0; var looked := 0
	for i in 3:
		var home: Array = ["bao", "lok", "mika"].map(func(x: String) -> Dictionary: var d := man(x); d["arts"] = {"cannon": 0, "swerve": 0, "calm": 0}; return d)
		var m := FbSim.new(); m.setup(home, ["rocco", "imani", "chiu"].map(func(x: String) -> Dictionary: return man(x)), 40 + i, {"human": i, "first": 0}); its.clear(); for p in m.players: its.append(FbIntent.new())
		while not m.live(): m.step(its)
		for j in 90:
			if m.direct < 0: break
			var p := m.players[m.direct]; looked += 1; gold += int(FbArts.now(m, p).has("shoot")); m.step(its)
	print("kick-off: looked at %d ticks, a shot was gold in %d" % [looked, gold]); ok(looked > 60 and gold == 0, "S2 no shot is gold at the kick-off", "%d of %d ticks" % [gold, looked])
## The man with the ball lifts his foot for a shot in the very tick in which the sweep is pressed (he comes first in the row): the button said sweep, so it is a slide and not a block.
func _in_that_tick() -> void:
	var gold := 0; var slides := 0; var went := 0
	for i in 20:
		var m := stage("sweep", true, 100 + i); var me := m.players[0]; var o := m.players[1]
		for j in 120:
			hold("sweep", m, j, -1, i); var now_: bool = FbArts.now(m, me).get("pass", "") == "sweep" and m.owner == o.id
			if now_: its[0].slide = true; o.charge = 0.02
			m.step(its)
			if now_: gold += 1; slides += int(me.act == A.SLIDE); went += int(me.act == A.SLIDE and me.used.get("sweep", 0) == 1 and FbArts.doing(me, "sweep")); break
	print("sweep pressed in the tick in which he begins his shot: %d, slides %d, went off %d" % [gold, slides, went]); ok(gold >= 10 and went == gold, "S2 the sweep stays a sweep when he begins his shot in that tick", "%d of %d" % [went, gold])
## A thumb that still points away from the goal when it presses the golden SHOOT: he comes round to the goal while the bar fills, and the shot is the cannon. With his back to the goal the button is not gold.
func _round() -> void:
	var gold := 0; var went := 0; var at_goal := 0; var back := 0; var left := 0
	for i in 20:
		var m := stage("cannon", true, 100 + i, Vector2(1.5, 1.0 if i % 2 == 0 else -1.0)); var me := m.players[0]; var it: FbIntent = its[0]; m.players[1].pos = Vector2(-8, 6); var to := FbPitch.goal(0) - me.pos; var off := to.normalized().rotated((1.0 if i % 2 == 0 else -1.0) * (1.15 + 0.02 * i))          # 66 to 88 degrees beside it
		for j in 40:
			for x: FbIntent in its: x.clear()
			it.move = to.normalized() * 0.4; m.step(its); if FbArts.now(m, me).get("shoot", "") == "cannon": break
		if FbArts.now(m, me).get("shoot", "") != "cannon": continue
		gold += 1; m.events.clear(); var done_ := false
		for j in 80:
			for x: FbIntent in its: x.clear()
			it.move = off * 0.8; it.shoot = j < 14; m.step(its)
			for e: Dictionary in m.events:
				if e.type == "ART" and e.id == 0 and e.art == "cannon": went += 1; done_ = true
				if e.type == "SHOT" and e.id == 0: var g := FbPitch.goal(0) - m.ball.flat(); at_goal += int(absf(rad_to_deg(Vector2(e.dir.x, e.dir.z).angle_to(g))) < 15.0)
			m.events.clear(); if done_: break
		m = stage("cannon", true, 200 + i, Vector2(1.5, 0.5)); me = m.players[0]; it = its[0]; m.players[1].pos = Vector2(-8, 6); me.face = FbPitch.yaw(Vector2(-1, 0)); me.look = me.face; me.vel = Vector2(-1.0, 0.0); m.fresh()
		for j in 30:
			for x: FbIntent in its: x.clear()
			it.move = Vector2(-0.5, 0); m.step(its); if absf(me.fwd().angle_to(FbPitch.goal(0) - me.pos)) > 2.1: back += 1; left += int(FbArts.now(m, me).get("shoot", "") == "cannon")
	print("the golden SHOOT with the stick beside the goal: %d, went off %d, at the goal %d; with his back to it gold in %d of %d ticks" % [gold, went, at_goal, left, back])
	ok(gold >= 15 and went >= gold * 0.9, "S2 he comes round for a golden shot", "%d of %d" % [went, gold]); ok(at_goal >= went * 0.9, "S2 and it goes at the goal", "%d of %d" % [at_goal, went]); ok(back >= 100 and left == 0, "S2 no gold with his back to the goal", "%d of %d" % [left, back])
## The golden PASS on the screen of a phone while nobody has the ball: it sweeps, and the same press does not call for the ball. Without the gold it calls, as always.
func _thumb() -> void:
	var gold := 0; var went := 0; var called := 0; var usual := 0; var f := FbInput.new(); var t := FbTouch.new(); root.add_child(t); root.add_child(f); f.set_process(false); t.set_process(false); f.touch = t; t.visible = true
	for i in 20:
		for with_: bool in [true, false]:
			var m := stage("sweep", with_, 100 + i); var me := m.players[0]; m.owner = -1; m.last_touch = 1; m.passing = {}; m.ball.place(me.pos + Vector2(2.1, 0.5).rotated(i * 0.05)); m.ball.vel = Vector3(-0.4, 0, 0.2); m.players[1].pos += Vector2(6, 5); m.fresh(); f.sim = m; f.q.clear(); t.held = {}; t.fresh = {}; t.gone = {}; var it: FbIntent = its[0]
			for j in 6:
				for x: FbIntent in its: x.clear()
				m.step(its); if m.owner < 0 and FbArts.now(m, me).get("pass", "") == "sweep": break
			if m.owner >= 0 or with_ and FbArts.now(m, me).get("pass", "") != "sweep": continue
			t.held = {1: {"b": "pass", "o": Vector2.ZERO, "d": Vector2.ZERO, "mode": "loose"}}; t.fresh = {"pass": true}; f.fill(it)
			if not with_: usual += int(it.pass_ball and not it.slide); continue
			gold += 1; called += int(it.pass_ball); m.step(its); went += int(me.act == A.SLIDE and FbArts.doing(me, "sweep"))
			for j in 4: f.fill(it); called += int(it.pass_ball); m.step(its)
			t.held = {}; f.fill(it); t.held = {2: {"b": "pass", "o": Vector2.ZERO, "d": Vector2.ZERO, "mode": "loose"}}; t.fresh = {"pass": true}; f.fill(it); ok(it.pass_ball or it.slide, "S2 the next press counts again")
	t.queue_free(); f.queue_free(); print("a thumb on the golden sweep, nobody has the ball: %d, went off %d, called as well %d; without the skill it calls %d" % [gold, went, called, usual])
	ok(gold >= 10 and went == gold and called == 0, "S2 the golden button sweeps on a phone as well", "%d of %d, called %d" % [went, gold, called]); ok(usual >= 10, "S2 without the gold the button calls for the ball", str(usual))
func _short(d: Dictionary) -> String:
	var o := PackedStringArray()
	for k: String in d: if not k in ["art", "named", "said", "late", "since", "before"] and float(d[k]) > 0.005: o.append("%s %s" % [k, str(d[k]) if d[k] is int else "%.2f" % d[k]])
	return ", ".join(o)

## A match of the computer. arts: none, empty, tired (everybody has his, but they never get ready), own. The intents are written down as the match goes.
var names := {}                              # skill -> [ticks, times] a button bore its name in the matches of the computer
## tired: what is looked up for the skills in every tick must not change anything either.
func match_(arts: String, seed_: int, secs: float) -> Dictionary:
	var L: Array = FbRoster.all(); var m := FbSim.new(); var ai := FbAI.new(); var h := []; var rec := []; var used := {}; var last := {}; var there := {}; var name_ := {}
	if arts != "none": for d: Dictionary in L: d["arts"] = {} if arts == "empty" else FbArts.plain(d)
	m.setup(L.slice(0, 3), L.slice(3, 6), seed_, {"target": 0, "human": seed_ % 6}); ai.setup(m, [3, 3, 3, 3, 3, 3], seed_ + 1); its.clear(); for p in m.players: its.append(FbIntent.new())
	if arts == "tired": for p in m.players: for a: String in FbArts.ALL: p.rest[a] = 1 << 30
	for i in int(secs * 60.0):
		ai.think(m, its); if arts == "own": rec.append(its.map(func(x: FbIntent) -> FbIntent: var y := FbIntent.new(); y.copy_from(x); return y))
		if arts == "tired": for p in m.players: for a: String in FbArts.ALL: FbArts.looks(m, p, a); FbArts.possible(m, p, a)
		m.step(its); h.append(look(m) if arts == "own" else body(m))
		if arts == "own" and m.live():          # a name on a button: the situation is there, or was a quarter of a second ago at most
			for p: FbPlayer in [m.players[m.human_id]]:
				for a: String in p.data.arts:
					var k := "%d %s" % [p.id, a]; if FbArts.looks(m, p, a, name_.get(k, false)) > 0: there[k] = m.tick          # or on its way
					var on: bool = FbArts.now(m, p).values().has(a); if on: ok(m.tick - there.get(k, -999) < FbArts.HOLD or p.mark == a, "S2 the name goes with the situation", k)
					if on: names[a] = [names.get(a, [0, 0])[0] + 1, names.get(a, [0, 0])[1] + int(not name_.get(k, false))]
					name_[k] = on
		for e: Dictionary in m.events:
			if e.type != "ART": continue
			used[e.art] = used.get(e.art, 0) + 1; var k := "%d %s" % [e.id, e.art]; ok(arts == "own" and e.art in FbArts.OF[m.players[e.id].data.id].slice(0, 3), "S4 only his own", str(e)); ok(not last.has(k) or e.tick - last[k] >= FbArts.REST[0], "S4 it rests for the computer as well", k); last[k] = e.tick
		m.events.clear()
	return {"h": h, "rec": rec, "used": used, "sim": m}
func body(m: FbSim) -> int: return hash([m.ball.pos, m.ball.vel, m.ball.spin, m.score, m.players.map(func(p: FbPlayer) -> Array: return [p.pos, p.vel, p.face, p.act, p.t, p.energy, p.stamina, p.aware, p.fooled, p.boost])])
func look(m: FbSim) -> int: return hash([m.ball.pos, m.ball.vel, m.ball.spin, m.score, m.players.map(func(p: FbPlayer) -> Array: return [p.pos, p.vel, p.face, p.act, p.t, p.energy, p.stamina, p.aware, p.fooled, p.boost, p.zip, p.lit, p.rest, p.used, p.mark, p.ask_art])])
func _same() -> void:
	for s in [3, 11]:
		var a := match_("none", s, 50.0)
		for k: String in ["empty", "tired"]:
			var b := match_(k, s, 50.0); var j := 0
			while j < a.h.size() and a.h[j] == b.h[j]: j += 1
			ok(j == a.h.size(), "S1 %s: every tick as without, seed %d" % [k, s], "differs from tick %d" % j)
func _computer() -> void:
	var seen := {}
	for s in [5, 6, 7, 8, 9, 10, 11, 12]:          # not more: each call about a minute
		var r := match_("own", s, 60.0); for k: String in r.used: seen[k] = seen.get(k, 0) + r.used[k]
		var L: Array = FbRoster.all(); for d: Dictionary in L: d["arts"] = FbArts.plain(d)
		var m := FbSim.new(); m.setup(L.slice(0, 3), L.slice(3, 6), s, {"target": 0, "human": s % 6}); var j := 0
		while j < r.rec.size():
			m.step(r.rec[j])
			if look(m) != r.h[j]: break
			j += 1
		ok(j == r.rec.size(), "S10 the same buttons give the same match, seed %d" % s, "differs from tick %d" % j); ok(m.players.map(func(p: FbPlayer) -> Dictionary: return p.used) == r.sim.players.map(func(p: FbPlayer) -> Dictionary: return p.used), "S10 and the same skills")
	for a: String in names: print("  %-9s named %3d times, %4.0f ms on average, used %d" % [a, names[a][1], names[a][0] * 1000.0 / 60.0 / names[a][1], seen.get(a, 0)])
	print("computer, 480 s: ", seen); ok(seen.size() >= 8, "S4 the computer uses them without being told", str(seen))
