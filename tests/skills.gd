extends SceneTree
## CR-141: the skills of the characters. godot --headless --path game -s ../tests/skills.gd [-- one skill]
##   K1 without skills nothing is different     K2 each lights its button in its situation and nowhere else, goes off when the button is pressed and then rests     K3 each does something, and none of them always works
##   K4 the computer has them by the same rules, the easiest opponents have none     K7 K8 three at a time, the fourth and the fifth come with matches, stars come with use, and all of it lives in the file and in a code     K10 a recording gives the same match again
const Act := PlayerSim.Act
const B := MatchSim.B
var bad := 0; var n := 0
func ok(c: bool, t: String, s := "") -> void: n += 1; bad += int(not c); if not c: print("FAIL %s  %s" % [t, s])
func _initialize() -> void: _go.call_deferred()
## Where everybody stands. me: 0 with the skill. us, them: places. ball: who has it. go: the stick; v: speed; press: what he does. away: a place where the skill does not fit.
const S := {
	"corner": {"who": "mika", "us": [Vector2(6.95, 0.9), Vector2(0, 8.0), Vector2(-6, 5)], "them": [Vector2(5.75, 0.8), Vector2(0, 6.4), Vector2(-4.6, 4)], "ball": 0, "press": "shoot", "away": Vector2(0.4, 7.6)},
	"catch": {"who": "mika", "us": [Vector2(3.2, 6.9), Vector2(-2, 7.6), Vector2(-6, 5)], "them": [Vector2(2.6, 5.7), Vector2(-1.6, 6.2), Vector2(-4.6, 4)], "ball": 0, "press": "shoot", "fed": true, "away": Vector2(0.2, 1.8)},
	"glass": {"who": "chiu", "us": [Vector2(2.9, 2.7), Vector2(0, 8.0), Vector2(-6, 5)], "them": [Vector2(2.1, 1.8), Vector2(0, 6.4), Vector2(-4.6, 4)], "ball": 0, "press": "shoot", "away": Vector2(0.1, 4.6)},
	"space": {"who": "mika", "us": [Vector2(1.5, 5.6), Vector2(-4, 7.6), Vector2(-6, 5)], "them": [Vector2(1.2, 4.5), Vector2(-3, 6.2), Vector2(-4.6, 4)], "ball": 0, "dribble": true, "back": true, "press": "shoot", "away": Vector2(0.4, 2.4)},
	"teardrop": {"who": "lok", "us": [Vector2(1.6, 3.9), Vector2(-4, 7.6), Vector2(-6, 5)], "them": [Vector2(0.55, 1.5), Vector2(-3, 6.2), Vector2(-4.6, 4)], "tall": true, "ball": 0, "dribble": true, "in": 4.6, "press": "shoot", "away": Vector2(0.4, 7.6)},
	"power": {"who": "rocco", "us": [Vector2(1.2, 2.6), Vector2(-4, 7.6), Vector2(-6, 5)], "them": [Vector2(0.55, 1.3), Vector2(-3, 6.2), Vector2(-4.6, 4)], "ball": 0, "dribble": true, "in": 3.6, "press": "shoot", "away": Vector2(0.4, 7.6)},
	"poster": {"who": "imani", "tall": true, "us": [Vector2(1.3, 3.7), Vector2(-4, 7.6), Vector2(-6, 5)], "them": [Vector2(0.45, 1.25), Vector2(-3, 6.2), Vector2(-4.6, 4)], "ball": 0, "dribble": true, "in": 5.2, "press": "shoot", "away": Vector2(0.4, 7.6)},
	"needle": {"who": "lok", "loose": [4], "us": [Vector2(1.0, 7.6), Vector2(-5.2, 4.6), Vector2(5.6, 1.0)], "them": [Vector2(1.0, 6.0), Vector2(-2.5, 5.45), Vector2(4.6, 0.8)], "ball": 0, "to": 1, "press": "pass", "away": Vector2(-5.0, 7.6)},
	"kick": {"who": "lok", "us": [Vector2(1.2, 2.4), Vector2(-5.6, 5.0), Vector2(6.0, 4.4)], "them": [Vector2(0.6, 1.4), Vector2(-1.0, 1.8), Vector2(4.6, 1.6)], "ball": 0, "to": 1, "press": "pass", "away": Vector2(0.4, 7.6)},
	"first": {"who": "lok", "us": [Vector2(0.6, 6.6), Vector2(-5.6, 5.0), Vector2(6.0, 4.4)], "them": [Vector2(0.5, 5.2), Vector2(-4.4, 4.2), Vector2(4.6, 3.6)], "ball": 0, "dribble": true, "in": 0.0, "press": "skill", "away": Vector2(0.4, 1.6)},
	"bully": {"who": "bao", "us": [Vector2(1.2, 3.6), Vector2(-5.6, 5.0), Vector2(6.0, 4.4)], "them": [Vector2(0.85, 2.6), Vector2(-4.4, 4.2), Vector2(4.6, 3.6)], "ball": 0, "dribble": true, "in": 0.0, "press": "skill", "away": Vector2(0.4, 7.6)},
	"pick": {"who": "lok", "us": [Vector2(0.55, 5.45), Vector2(-4.4, 4.2), Vector2(4.6, 3.6)], "them": [Vector2(0.6, 6.4), Vector2(-5.6, 5.0), Vector2(6.0, 4.4)], "ball": 3, "dribble": true, "press": "pass", "away": Vector2(0.4, 1.0)},
	"lane": {"who": "rocco", "loose": [0], "off": 1.6, "us": [Vector2(-2.2, 5.3), Vector2(0.9, 5.4), Vector2(4.6, 3.6)], "them": [Vector2(0.9, 7.2), Vector2(-5.4, 4.6), Vector2(6.0, 4.4)], "ball": 3, "press": "guard", "foe": "pass", "foe_to": 4, "away": Vector2(0.4, 1.0)},
	"wall": {"who": "rocco", "us": [Vector2(0.55, 5.2), Vector2(-4.4, 4.2), Vector2(4.6, 3.6)], "them": [Vector2(0.6, 6.5), Vector2(-5.6, 5.0), Vector2(6.0, 4.4)], "ball": 3, "dribble": true, "press": "guard", "foe": "skill", "away": Vector2(-5.4, 1.0)},
	"chase": {"who": "imani", "loose": [0], "us": [Vector2(1.55, 4.15), Vector2(-4.4, 4.2), Vector2(4.6, 3.6)], "them": [Vector2(1.0, 3.0), Vector2(-5.6, 5.0), Vector2(6.0, 4.4)], "ball": 3, "dribble": true, "in": 4.4, "run": 5.4, "press": "shoot", "foe": "shoot", "away": Vector2(-6.4, 6.0)},
	"roof": {"who": "bao", "loose": [0], "us": [Vector2(0.35, 1.0), Vector2(-4.4, 4.2), Vector2(4.6, 3.6)], "them": [Vector2(1.0, 3.1), Vector2(-5.6, 5.0), Vector2(6.0, 4.4)], "ball": 3, "dribble": true, "in": 4.0, "press": "shoot", "foe": "shoot", "away": Vector2(-6.4, 6.0)},
	"box": {"who": "bao", "us": [Vector2(0.6, 1.7), Vector2(-4.4, 4.2), Vector2(4.6, 3.6)], "them": [Vector2(0.75, 0.9), Vector2(-5.6, 5.0), Vector2(6.0, 4.4)], "ball": -1, "press": "shoot", "away": Vector2(-6.4, 6.0)}}
const FOES := {"lok": ["mika", "rocco", "imani"], "mika": ["lok", "rocco", "chiu"], "rocco": ["mika", "imani", "bao"], "imani": ["chiu", "rocco", "bao"], "chiu": ["rocco", "mika", "bao"], "bao": ["chiu", "rocco", "imani"]}

func man(id: String, arts: Variant = null) -> Dictionary:
	var d: Dictionary = Roster.by_id(id).duplicate(true)
	if arts != null: d["arts"] = arts
	return d
## sd >= 100: nobody stands quite where the table says.
func scene(a: String, with_: bool, sd: int, at := Vector2.INF) -> Array:
	var q: Dictionary = S[a]; var m := MatchSim.new(); var foes: Array = FOES[q.who]; if q.get("tall", false): foes = ["bao", "rocco", "chiu"]
	var mates: Array = Roster.LIST.map(func(c: Dictionary) -> String: return c.id).filter(func(i: String) -> bool: return i != q.who and not i in foes).slice(0, 2)
	m.setup([man(q.who, {a: 0} if with_ else null)] + mates.map(func(i: String) -> Dictionary: return man(i)), foes.map(func(i: String) -> Dictionary: return man(i)), sd, {"first": 0 if q.ball == 0 else 1, "shot_clock": false, "time": 900.0}); var its := []; for i in 6: its.append(Intent.new())
	while m.phase != MatchSim.Phase.LIVE: m.step(its)
	place(a, m, its, sd, at); return [m, its]
func place(a: String, m: MatchSim, its: Array, sd: int, at := Vector2.INF) -> void:
	var q: Dictionary = S[a]
	for i in 6:
		var p := m.players[i]; p.pos = q.us[i] if i < 3 else q.them[i - 3]; if i == 0 and at != Vector2.INF: p.pos = at
		elif sd >= 100 and i in q.get("loose", [3]): p.pos += Vector2.from_angle(sd * 2.4) * (0.10 + 0.012 * (sd % 40)) * q.get("off", 1.0)
		p.was = p.pos; p.vel = Vector2.ZERO; p.act = 0; p.info = {}; p.air = false; p.y = 0.0; p.face = Court.yaw(-p.pos) if p.team == m.offense else Court.yaw(p.pos)
	m.cleared = true; m.offense = 0 if q.ball == 0 or q.ball < 0 else 1; m.shot = {}; m.passing = {}
	if q.ball >= 0:
		var h := m.players[q.ball]; m.owner = -1; BallPlay.give(m, h); m.ball.pos = BallPlay.hold_point(h); m.hold_blend = 0
		if q.get("fed", false): m.passing = {"last": 1, "to_": 0, "at": m.tick}
		if q.get("dribble", false): BallPlay.start_dribble(m, h); for i in 24: h.pos = h.was; h.vel = Vector2.ZERO; m.step(its)
		if q.ball != 0 or at == Vector2.INF: h.pos = q.us[0] if q.ball == 0 else q.them[0]
		h.was = h.pos; if q.get("in", 0.0) > 0.0: h.vel = -h.pos.normalized() * q.in; h.ran_at = m.tick; h.face = Court.yaw(h.vel)
		if q.has("run"): m.players[0].vel = -m.players[0].pos.normalized() * q.run
	else:                                          # a miss that comes down beside the ring
		m.owner = -1; m.bstate = B.REBOUND; m.free_age = 30; m.ball.pos = Vector3(0.45, 3.5, 0.75); m.ball.vel = Vector3(0.3, 1.6, 0.5); m.last_touch = 1
	m.events.clear(); _aim(q, m, its)
## The sticks as they are held in this situation, without a press.
func _aim(q: Dictionary, m: MatchSim, its: Array) -> void:
	var me := m.players[0]; var it: Intent = its[0]
	if q.ball == 0:
		if q.get("back", false): it.move = me.pos.normalized()
		elif q.has("in"): it.move = -me.pos.normalized(); it.sprint = q.in > 0.0
		if q.has("to"): it.move = (m.players[q.to].pos - me.pos).normalized() * 0.5; it.pass_to = -1
	elif q.ball > 0 and q.has("in"): its[q.ball].move = -m.players[q.ball].pos.normalized(); its[q.ball].sprint = true
	me.intent.copy_from(it); if q.press == "guard": it.guard = true
func press(it: Intent, b: String, down: bool) -> void:
	match b:
		"shoot": it.shoot = down
		"pass": it.pass_ball = down
		"skill": it.skill = Intent.Skill.CROSS if down else 0
		"guard": it.guard = true
## What everybody presses in tick i. st: what this play remembers.
func drive(a: String, m: MatchSim, its: Array, sd: int, i: int, st: Dictionary) -> void:
	var q: Dictionary = S[a]; var me := m.players[0]; var foe: PlayerSim = m.players[q.ball] if q.ball > 0 else null
	if q.ball == 0:
		if q.press != "shoot" or q.has("in"): press(its[0], q.press, i < 3)
		else:                                          # a jumper: let go near the right moment, like a man
			if me.act == Act.SHOT and not me.info.get("wait", false) and me.t + 1 >= Moves.ideal(me) - 4 + sd % 9: st["gone"] = true
			its[0].shoot = not st.has("gone")
		if a in ["first", "bully"]: its[0].move = -me.pos.normalized()
		var up: bool = me.act in [Act.LAYUP, Act.DUNK] and me.t >= 6 + sd % 12 or me.act == Act.SHOT and not me.info.get("wait", false) and me.t >= 10 + sd % 10
		if up and not st.has("jump"): st["jump"] = i
		its[3].shoot = i < st.get("jump", -9) + 3; its[3].guard = not up; its[4].guard = true; its[5].guard = true
	elif q.ball > 0:
		if a != "wall" or i > 6: press(its[q.ball], q.foe if q.has("foe") else "", i < (3 if a != "wall" else 9))
		if q.get("foe", "") == "pass": its[q.ball].pass_to = q.foe_to; its[q.ball].move = (m.players[q.foe_to].pos - foe.pos).normalized() * 0.4
		match a:
			"wall": its[0].guard = true; its[0].move = (-foe.pos.normalized()).orthogonal() * (0.9 if sd % 2 else -0.9) if i < 16 else Vector2.ZERO; foe.intent.move = -foe.pos.normalized(); its[q.ball].move = -foe.pos.normalized()
			"chase", "roof":
				if a == "chase": its[0].move = (foe.pos * 0.6 - me.pos).normalized(); its[0].sprint = true
				if not st.has("since") and foe.act in [Act.LAYUP, Act.DUNK] and foe.t >= sd % 9: st["since"] = i
				its[0].shoot = i < st.get("since", -9) + 3
			_: press(its[0], q.press, i < 3)
	else: its[0].shoot = i >= 6 + sd % 12 and i < 9 + sd % 12; its[3].shoot = i >= 6 + sd % 7 and i < 9 + sd % 7
## Plays it out, against somebody who does what he can: a man in the way goes up for the ball, a man under the ring jumps for it as well. The seed moves people a little and changes when they press.
func play(a: String, with_: bool, sd: int) -> Dictionary:
	var x := scene(a, with_, sd); var m: MatchSim = x[0]; var its: Array = x[1]; var me := m.players[0]; var o := m.players[3]
	var r := {"art": 0, "post": false, "caught": false, "feed": 0.0, "slow": 0, "got": false, "block": false, "in": false, "ready": false, "push": 0.0, "c": 0.0, "named": false, "kept": false}; var from := o.pos.length(); var st := {}
	for i in 200:
		drive(a, m, its, sd, i, st); var b: String = Arts.ALL[a]
		var down: bool = its[0].shoot and not me.prev_shoot if b == "shoot" else its[0].pass_ball and not me.prev_pass if b == "pass" else its[0].skill != 0 and me.prev_skill == 0
		if down and not r.named and Arts.now(m, me).get(b, "") == a: r.named = true
		m.step(its); r.slow = maxi(r.slow, me.slow if a == "wall" else o.slow); r.push = maxf(r.push, from - o.pos.length()); r.ready = r.ready or me.ready > 0; r.post = r.post or me.act == Act.POST
		for e: Dictionary in m.events:
			if e.type == "ART" and e.who == 0: r.art += 1; r.kept = r.named; ok(e.art == a, "K2 the right skill " + a, str(e))
			if e.type == "CATCH": r.feed = maxf(r.feed, m.players[e.who].feed); r.caught = true
			if e.type in ["GAIN", "STEAL"] and e.who == 0: r.got = true
			if e.type in ["SHOT", "DUNK"] and e.who == 0: r.c = e.get("c", 0.0)
			if e.type == "BLOCK" and e.who == 0: r.block = true
			if e.type == "BASKET" and e.who == 0: r["in"] = true
		m.events.clear()
		if m.phase != MatchSim.Phase.LIVE or i > 70 and a in ["first", "bully", "wall"]: break
	return r

func _go() -> void:
	await process_frame; var only := OS.get_cmdline_user_args(); var all: Array = Arts.ALL.keys().filter(func(a: String) -> bool: return only.is_empty() or a in only)
	ok(S.keys().size() == Arts.ALL.size() and Arts.ALL.keys().all(func(a: String) -> bool: return S.has(a)), "every skill is tried"); for id: String in Arts.OF: ok(Arts.OF[id].size() == 5 and Arts.OF[id].all(func(a: String) -> bool: return Arts.ALL.has(a)), "five for " + id)
	ok(Arts.ALL.keys().all(func(a: String) -> bool: return Arts.OF.values().any(func(l: Array) -> bool: return a in l)), "no skill without an owner")
	for a: String in all: _one(a)
	if only.is_empty() or "same" in only: _same()
	if only.is_empty() or "book" in only: _book()
	if only.is_empty() or "page" in only: await _page()
	print("skills: %d checks, %d failed" % [n, bad]); quit(int(bad > 0))
func _one(a: String) -> void:
	var b: String = Arts.ALL[a]; var x := scene(a, true, 7); var m: MatchSim = x[0]; var me := m.players[0]; ok(Arts.now(m, me) == {b: a}, "K2 %s lights %s" % [a, b], str(Arts.now(m, me), " ", me.pos, " d ", me.pos.length(), " fin ", Moves.finish_kind(m, me, 0.12), " state ", m.bstate, " lane ", Moves._lane(m, me, me.pos)))
	var y := scene(a, true, 7, S[a].away); ok(Arts.now(y[0], y[0].players[0]) == {}, "K2 %s: elsewhere the button stays as it is" % a, str(Arts.now(y[0], y[0].players[0]))); var z := scene(a, false, 7); ok(Arts.now(z[0], z[0].players[0]) == {}, "K2 %s: without it nothing" % a)
	me.rest[a] = m.tick + 30; ok(Arts.now(m, me) == {} and Arts.rested(m, me, a) > 0.9 and Arts.rested(m, me, a) < 1.0, "K2 %s rests" % a, str(Arts.rested(m, me, a))); me.rest.erase(a)
	var tot := [{}, {}]; const MANY := 40; var went := 0; var named := 0; var kept := 0
	for sd in MANY:
		for w in 2:
			var r := play(a, w == 1, 100 + sd); if w == 1: went += int(r.art > 0); named += int(r.named); kept += int(r.kept); ok(r.art <= 1, "K2 %s goes off once and rests" % a, str(r.art))
			else: ok(r.art == 0, "K1 %s: nobody uses what he has not got" % a)
			var t: Dictionary = tot[w]
			for k: String in r: if not k in ["art", "named", "kept"]: t[k] = t.get(k, 0) + int(r[k]) if r[k] is bool else t.get(k, 0.0) + float(r[k]) / MANY
	var A: Dictionary = tot[0]; var Z: Dictionary = tot[1]; var better := false
	match a:
		"corner", "catch", "glass", "space", "teardrop", "power", "poster": better = Z.in > A.in and Z.in < MANY
		"needle": better = Z.caught > A.caught and Z.caught < MANY
		"kick": better = Z.feed > A.feed
		"first": better = Z.slow > A.slow
		"bully": better = Z.post > A.post and Z.push > A.push
		"pick", "lane", "box": better = Z.got > A.got and Z.got < MANY
		"wall": better = Z.ready > A.ready and Z.slow < A.slow
		"chase", "roof": better = Z.block > A.block and Z.block < MANY
	print("%-9s named %d, kept %d" % [a, named, kept])
	print("%-9s went off %d/%d   without %s   with %s" % [a, went, MANY, _short(A), _short(Z)]); ok(went >= {"lane": 4, "wall": 8, "chase": 8, "box": 12}.get(a, MANY * 0.7), "K2 %s goes off when it is pressed" % a, "%d of %d" % [went, MANY]); ok(named == kept and (named >= MANY * 0.7 or a in ["lane", "wall"]), "G1 %s: what the button names is what the press does" % a, "%d of %d" % [kept, named]); ok(better, "K3 %s does something and is no promise" % a, "%s | %s" % [_short(A), _short(Z)])
func _short(d: Dictionary) -> String:
	var o := PackedStringArray()
	for k: String in d:
		if float(d[k]) > 0.005: o.append("%s %s" % [k, str(d[k]) if d[k] is int else "%.2f" % d[k]])
	return ", ".join(o)
## Nothing of an earlier run is read.
func fresh(at: String) -> void:
	SaveGame.path = at
	for x: String in SaveGame.COPIES + [".tmp"]: if FileAccess.file_exists(at + x): DirAccess.remove_absolute(ProjectSettings.globalize_path(at + x))
func frames(k := 3) -> void: for i in k: await process_frame
## The page: five cards, one press takes or leaves a skill, a fourth is refused, one that is not his yet as well. In a match: gold when it is time, the name over the head once, the mark of the rest, nothing at the lowest level for the others.
func _page() -> void:
	fresh("user://test_skills_page.json"); SaveGame.data = SaveGame.DEFAULTS.duplicate(true); SaveGame.data.flags.tutorial = true; Versus.off = true; var main := Main.new(); root.add_child(main); await frames(); main.set_process(true)
	main.screens.go("menu"); await frames(); var l: Array = main.screens.find_children("*", "Button", true, false).filter(func(x: Node) -> bool: return x is ModeButton and x.arts.size() > 0)
	ok(l.size() == 1 and l[0].arts == ["first", "needle", "pick"], "K7 the first page shows what he takes along"); l[0].pressed.emit(); await frames(); ok(main.screens.current == "arts" and main.screens.who == "lok", "K7 and leads to it"); main.screens.back(); await frames(); ok(main.screens.current == "menu", "K7 and back to the first page")
	main.screens.who = "lok"; main.screens.go("chars"); await frames(); var b: Array = main.screens.find_children("*", "Button", true, false).filter(func(x: Node) -> bool: return x is SlantButton and x.label == Tx.s("arts.title")); ok(b.size() == 1, "K7 one button leads there")
	b[0].pressed.emit(); await frames(); var cards: Array = main.screens.find_children("*", "Button", true, false).filter(func(x: Node) -> bool: return x is ArtCard); ok(main.screens.current == "arts" and cards.map(func(c: ArtCard) -> String: return c.art) == Arts.OF.lok and cards.filter(func(c: ArtCard) -> bool: return c.on).size() == 3, "K7 five cards, three taken")
	cards[3].pressed.emit(); await frames(); ok(SkillBook.on("lok") == ["first", "needle", "pick"] and main.screens.toast_l.s == Tx.s("arts.need", [4]), "K7 not his yet, and it is said"); Career.put("lok", {"points": 0, "earned": 30, "up": {}}); cards[3].pressed.emit(); await frames(); ok(main.screens.toast_l.s == Tx.s("arts.full"), "K7 a fourth is refused, and it is said")
	cards[1].pressed.emit(); cards[3].pressed.emit(); await frames(); ok(SkillBook.on("lok") == ["first", "pick", "teardrop"] and cards[3].on and not cards[1].on, "K7 one off, another on"); main.screens.back(); await frames(); ok(main.screens.current == "chars", "K7 back to his page")
	var cfg := {"kind": "quick", "home": ["lok", "mika", "bao"], "away": ["imani", "rocco", "chiu"], "level": 0, "court": "macau", "seed": 5, "first": 0, "rules": RuleSet.make("street")}; main.start_match(cfg); await frames(); var s := main.run.sim
	ok(s.players[0].data.arts.keys() == ["first", "pick", "teardrop"] and s.players[1].data.arts.size() == 3 and not s.players[3].data.has("arts"), "K4 his own three, his mates theirs, the easiest opponents none"); ok(not Roster.by_id("lok").has("arts"), "K1 the list of characters is not touched")
	while s.phase != MatchSim.Phase.LIVE: await physics_frame
	main.hud.tags.clear(); main.hud.pops.clear(); s.players[0].rest.clear(); Arts.use(s, s.players[0], "first", 3); for i in 3: await physics_frame
	await frames(); ok(main.hud.tags.filter(func(t: Dictionary) -> bool: return t.id == 0 and t.has("art") and t.text == Tx.s("art.first")).size() == 1, "K6 the name over his head, once", str(main.hud.tags)); main.hud._tag(0, "x", Kit.MIST, 1.0); ok(not main.hud.tags.any(func(t: Dictionary) -> bool: return t.text == "x"), "K6 nothing pushes it away at once")
	main.hud._on({"type": "BASKET", "team": 0, "who": 0, "pts": 2, "three": false, "swish": false, "kind": PlayerSim.Act.LAYUP, "art": "first", "d": 1.0, "assist": -1}); ok(not main.hud.tags.any(func(t: Dictionary) -> bool: return t.has("art")) and main.hud.pops.any(func(q: Dictionary) -> bool: return q.t == Tx.s("pop.art", [Tx.s("art.first")]) if q.get("t") is String else str(q).contains(Tx.s("art.first"))), "K6 when it has worked there is one word, not two", str(main.hud.pops))
	ok(main.touch.carry.size() == 3 and main.touch.carry[0][0] == "first" and main.touch.carry[0][1] < 0.1 and main.touch.carry[1][1] == 1.0, "K5 what rests is seen", str(main.touch.carry)); ok(s.players[0].used == {"first": 1}, "K7 counted")
	cfg.level = 2; main.to_menu(); await frames(); main.start_match(cfg); await frames(); ok(main.run.sim.players[3].data.arts == Arts.plain(Roster.by_id("imani")), "K4 the others have theirs, without stars"); main.to_menu(); await frames(); main.start_match({"kind": "practice", "home": ["lok", "mika"], "away": [], "level": 1, "rules": RuleSet.make("court"), "court": "macau"}); await frames(); ok(main.run.sim.players[0].data.has("arts"), "K7 on the free court one can try them"); main.to_menu(); await frames(); main.queue_free(); await frames()
## A whole match of the computer: with an empty list it is the same match as without one; with skills they are used by the rules; a recording of it runs the same way.
func run_(arts: String, sd: int, secs: float) -> Dictionary:
	var run := MatchRunner.new(); root.add_child(run); run.set_physics_process(false); var L: Array = []
	for c: Dictionary in Roster.LIST:
		var d: Dictionary = c.duplicate(true); L.append(d); if arts != "none": d["arts"] = {} if arts == "empty" else Arts.plain(d)
	run.start(L.slice(0, 3), L.slice(3, 6), [3, 3, 3, 3, 3, 3], sd, {"first": 0}); var h := []; var used := {}; var last := {}
	run.happened.connect(func(e: Dictionary) -> void:
		if e.type != "ART": return
		used[e.art] = used.get(e.art, 0) + 1; var k := "%d %s" % [e.who, e.art]; ok(not last.has(k) or e.tick - last[k] >= Arts.REST[0], "K4 it rests for the computer as well", k); last[k] = e.tick; ok(e.art in Arts.OF[run.sim.players[e.who].data.id].slice(0, 3), "K4 only his own", str(e)))
	for i in int(secs * 60.0):
		run.tick(); if i % 30 == 0: h.append(run.sim.state_hash())
	var r := {"h": h, "used": used, "rec": run.rec, "end": run.sim.state_hash(), "tick": run.sim.tick}; run.free(); return r
func _same() -> void:
	for sd in [3, 11]: ok(run_("none", sd, 60.0).h == run_("empty", sd, 60.0).h, "K1 an empty list changes nothing, seed %d" % sd)
	var seen := {}
	for sd in [5, 6, 7]:
		var r := run_("own", sd, 90.0); for k: String in r.used: seen[k] = seen.get(k, 0) + r.used[k]
		var again: MatchSim = r.rec.sim_at(r.tick); ok(again.state_hash() == r.end, "K10 the recording runs the same way, seed %d" % sd)
	print("computer, 270 s: ", seen); ok(seen.size() >= 8, "K4 the computer uses them without being told", str(seen))
func _book() -> void:
	fresh("user://test_skills.json")
	SaveGame.data = SaveGame.DEFAULTS.duplicate(true); ok(SkillBook.on("lok") == ["first", "needle", "pick"] and SkillBook.give("lok") == {"first": 0, "needle": 0, "pick": 0}, "K7 the first three from the first match"); ok(SkillBook.need("lok", "teardrop") == 4 and SkillBook.need("lok", "kick") == 10, "K7 the others come with matches")
	ok(not SkillBook.turn("lok", "teardrop"), "K7 not his yet"); Career.put("lok", {"points": 0, "earned": 4, "up": {}}); ok(SkillBook.need("lok", "teardrop") == 0 and not SkillBook.turn("lok", "teardrop"), "K7 three are the most"); ok(SkillBook.turn("lok", "first") and SkillBook.turn("lok", "teardrop") and SkillBook.on("lok") == ["needle", "pick", "teardrop"], "K7 one off, another on", str(SkillBook.on("lok")))
	ok(SkillBook.note("lok", {"needle": 14}, 4) == [] and SkillBook.note("lok", {"needle": 1}, 4).size() == 1 and SkillBook.give("lok").needle == 1 and SkillBook.give("lok", true).needle == 0, "K7 fifteen times: a second star, which a match on equal terms leaves out"); ok(SkillBook.note("lok", {}, 3).size() == 1, "K7 a new one is told")
	SkillBook.note("lok", {"needle": 40, "wall": 9}, 4); ok(SkillBook.times("lok", "wall") == 0 and SkillBook.give("lok").needle == 2, "K7 only his own are counted"); var was: Dictionary = SaveGame.data.arts.duplicate(true)
	SaveGame.store(); SaveGame.data = SaveGame.DEFAULTS.duplicate(true); SaveGame.load_all(); ok(SaveGame.data.arts == was, "K8 the file", str(SaveGame.data.arts, was)); var code := SaveGame.to_code(); SaveGame.data = SaveGame.DEFAULTS.duplicate(true); ok(SaveGame.from_code(code) == "" and SaveGame.data.arts == was, "K8 a code")
	var junk := SkillBook.mend({"lok": {"on": ["needle", "needle", "x", 4, "pick", "kick", "first"], "n": {"needle": 3.0, "x": 4, "pick": -2}}, "mika": 4, "nobody": {}, 7: {}}, ["lok", "mika"]); ok(junk == {"lok": {"on": ["needle", "pick", "kick"], "n": {"needle": 3}}}, "K8 junk", str(junk)); ok(SkillBook.mend(null, ["lok"]) == {}, "K8 nothing there")
	SaveGame.data.arts = {"lok": {"on": ["wall", "kick", "needle"], "n": {}}}; Career.put("lok", {"points": 0, "earned": 0, "up": {}}); ok(SkillBook.on("lok") == ["needle"], "K8 what is not his, or not yet, stays at home", str(SkillBook.on("lok"))); var old := SaveGame.data.duplicate(true); old.erase("arts"); ok(SaveGame.legal(SaveGame.merge(SaveGame.DEFAULTS, old)).arts == {}, "K8 an older save")
	ok(SkillBook.pool(MyPlayer.ID) == Arts.OF[MyPlayer.look()], "one's own character has those of the body he chose")
