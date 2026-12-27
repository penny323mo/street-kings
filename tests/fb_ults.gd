extends "res://../tests/fb_play.gd"
## Signature moves: when one starts, how long it lasts, and what each does, measured against the same scene without it. None may decide alone (FB-SKILL-01, FB-BALL-02).
##   godot --headless --path game -s ../tests/fb_ults.gd
func _go() -> void:
	_start(); _phantom(); _bend(); _iron(); _sky(); _tide(); _lone(); _quake()
	print("fb_ults: %d failed" % bad); quit(1 if bad else 0)

func _start() -> void:
	var m := scene([man("lok")], [man("rocco")]); var p := put(m, 0, Vector2(-3, 0), Vector2.RIGHT); put(m, 1, Vector2(9, 5), Vector2.LEFT); give(m, 0)
	p.energy = 99.0; var ev := go(m, 5, func(j: int) -> void: its[0].ult = j == 1); ok(not has(ev, "ULT") and p.ult == 0, "with the bar not full nothing happens", "%.0f" % p.energy)
	p.energy = 100.0; ev = go(m, 5, func(j: int) -> void: its[0].ult = j >= 1); var e := first(ev, "ULT"); ok(e.get("id", -1) == 0 and e.get("kind", "") == "phantom" and p.energy == 0.0 and p.ult > 350, "with a full bar it starts and says which", str(e))
	FbUlt.gain(p, 50.0); ok(p.energy == 0.0, "while it lasts the bar does not fill"); ev = go(m, 370, func(_j: int) -> void: its[0].ult = true); ok(p.ult == 0 and not has(ev, "ULT"), "after six seconds it is over, holding the button starts none")
	FbUlt.gain(p, 10.0); ok(p.energy > 0.0, "and the bar fills again")

## Runs at a man who stands two metres off and shows him a body feint.
func _phantom() -> void:
	var a := [0, 0]; var n := 60
	for on in 2:
		for i in n:
			var m := scene([man("lok")], [man("rocco")]); var p := put(m, 0, Vector2(-3, 0), Vector2.RIGHT, Vector2(4.6, 0)); put(m, 1, Vector2(-0.3, 0.2), Vector2.LEFT); give(m, 0); p.ult = 300 * on
			var ev := go(m, 40, func(j: int) -> void: its[0].move = Vector2.RIGHT; its[0].sprint = true; its[0].skill = FbIntent.Skill.BODY_FEINT if j == 1 else FbIntent.Skill.NONE); a[on] += int(has(ev, "FOOLED"))
	ok(a[1] >= a[0] + n * 0.15 and a[1] < n * 0.97, "phantom: more men fall for his moves, not all", "%d and %d of %d" % [a[0], a[1], n])

## From 7 m, a man three metres off in the line who throws a leg out.
func _bend() -> void:
	var goals := [0, 0]; var n := 60
	for on in 2:
		for i in n:
			var m := scene([man("mika")], [man("rocco")]); var p := put(m, 0, Vector2(6, 0.4), Vector2.RIGHT); put(m, 1, Vector2(9.2, 0.25), Vector2.LEFT); give(m, 0); p.ult = 300 * on
			p.kick = {"k": "shot", "power": 0.6, "left": 40, "curl": 0.0, "chip": false, "aim": Vector2.RIGHT}; var ev := go(m, 90, func(j: int) -> void: its[0].move = Vector2(0.01, 0); its[1].slide = j == i % 14); goals[on] += int(has(ev, "GOAL"))
	ok(goals[1] >= goals[0] + n * 0.15 and goals[1] < n * 0.97, "bend: the ball goes round the man in the way", "%d and %d goals of %d" % [goals[0], goals[1], n])

func _iron() -> void:
	var won := [0, 0]; var down := [0, 0]; var n := 80
	for on in 2:
		for i in n:
			var m := scene([man("rocco")], [man("lok")]); var p := put(m, 0, Vector2(1.1, 0), Vector2.LEFT); put(m, 1, Vector2(0, 0), Vector2.RIGHT); give(m, 1); p.ult = 300 * on
			var ev := go(m, 16, func(j: int) -> void: its[0].tackle = j == 0; its[0].move = Vector2.LEFT * 0.2); won[on] += int(has(ev, "STEAL", 0))
			m = scene([man("lok")], [man("bao")]); p = put(m, 0, Vector2(0, 0), Vector2.RIGHT, Vector2(1, 0)); p.data.fb.ult = "iron"; p.ult = 300 * on; put(m, 1, Vector2(1.6, 0), Vector2.LEFT, Vector2(-5.5, 0)); m.ball.place(Vector2(-8, 5)); m.fresh()
			ev = go(m, 20, func(_j: int) -> void: its[0].move = Vector2.RIGHT; its[0].sprint = true; its[1].move = Vector2.LEFT; its[1].sprint = true); down[on] += int(has(ev, "STUMBLE", 0))
	ok(won[1] >= won[0] + n * 0.12 and won[1] < n * 0.97, "iron: he wins more tackles, not every one", "%d and %d of %d" % [won[0], won[1], n]); ok(down[1] == 0 and down[0] > 0, "iron: nobody pushes him over", "%d and %d of %d" % [down[0], down[1], n])

func _sky() -> void:
	var st := [[], []]; var v := [0.0, 0.0]; var n := 60; var fresh := 0.0
	for on in 2:
		for i in n:
			var m := scene([man("imani")], [man("lok")]); var p := put(m, 0, Vector2(6, 0), Vector2.RIGHT); put(m, 1, Vector2(-10, 5), Vector2.RIGHT); p.ult = 300 * on
			m.ball.place(Vector2(10.5, 0.15)); m.ball.pos.y = 0.9; m.ball.vel = Vector3(-6.5, 3.2, 0); m.ball.spin = Vector3.ZERO; m.owner = -1; m.fresh(); p.aware = 0
			var ev := go(m, 60, func(j: int) -> void: its[0].move = Vector2(0.01, 0); its[0].shoot = j < 14); var e := first(ev, "SHOT")
			if e.is_empty() or not e.kind in [A.VOLLEY, A.HEADER]: continue
			st[on].append(absf(rad_to_deg(Vector2.RIGHT.angle_to(Vector2(e.dir.x, e.dir.z))))); v[on] += e.v
	var m2 := scene([man("imani")], []); m2.players[0].stamina = 0.1; m2.players[0].energy = 100.0; go(m2, 3, func(j: int) -> void: its[0].ult = j == 1); fresh = m2.players[0].stamina
	for on in 2: v[on] /= maxf(st[on].size(), 1.0)
	ok(st[0].size() > n / 2 and st[1].size() > n / 2 and pct(st[1], 0.5) < pct(st[0], 0.5) * 0.75 and v[1] > v[0] * 1.05, "sky: his volleys are cleaner and harder", "half stray by more than %.1f and %.1f degrees, %.1f and %.1f m/s" % [pct(st[0], 0.5), pct(st[1], 0.5), v[0], v[1]]); ok(fresh > 0.95, "sky: his legs are fresh", "%.2f" % fresh)

## Passes 9 m to a friend at a run.
func _tide() -> void:
	var st := [[], []]; var got := [0, 0]; var n := 60
	for on in 2:
		for i in n:
			var m := scene([man("chiu", {"passing": 60}), man("bao", {"control": 45})], [man("rocco")]); var p := put(m, 0, Vector2(-5, 0), Vector2.RIGHT); put(m, 1, Vector2(4, 0), Vector2.LEFT, Vector2(0, 0)); put(m, 2, Vector2(3.0, 2.6), Vector2.LEFT); give(m, 0); p.ult = 300 * on; m.passing = {}
			var ev := go(m, 90, func(j: int) -> void: its[0].move = Vector2.RIGHT * 0.3; its[0].pass_ball = j < 8; its[0].pass_to = 1; its[0].pass_kind = FbIntent.PassKind.GROUND; its[2].move = (m.ball.flat() - m.players[2].pos).limit_length(1.0); its[2].sprint = true)
			var t: Dictionary = first(ev, "TRAP"); got[on] += int(t.get("id", -1) == 1 and t.get("ok", false))
			for j in 1: m = scene([man("chiu", {"passing": 60}), man("bao")], []); p = put(m, 0, Vector2(-5, 0), Vector2.RIGHT); put(m, 1, Vector2(4, 0), Vector2.LEFT); give(m, 0); p.ult = 300 * on; ev = go(m, 30, func(k: int) -> void: its[0].move = Vector2.RIGHT * 0.3; its[0].pass_ball = k < 4; its[0].pass_to = 1; if has(m.events, "PASS"): st[on].append(absf(rad_to_deg(Vector2.RIGHT.angle_to(m.ball.flat_vel())))))
	ok(got[1] >= got[0] + n * 0.1, "tide: a hard pass past a man arrives and sticks", "%d and %d of %d" % [got[0], got[1], n])

## KI-100: the tide of a man who has nobody to pass to is his next shot, once. With a team-mate there a shot is as before.
func _lone() -> void:
	var st := [0.0, 0.0]; var late := [0, 0]; var n := 60; var left := 0; var after := 0; var same := 0; var kept := 0
	for i in n:
		var v := []
		for on in 2:
			for mates in 2:
				sd = 5000 + i; var m := scene([man("chiu", {"finishing": 40, "shooting": 40})] + ([man("bao")] if mates else []), [man("rocco")]); var p := put(m, 0, Vector2(2, 0), Vector2.RIGHT); if mates: put(m, 1, Vector2(-8, 5), Vector2.RIGHT)
				var foe := m.players[1 + mates]; put(m, foe.id, Vector2(-6, -5), Vector2.RIGHT); give(m, 0); p.ult = 300 * on
				p.kick = {"k": "shot", "power": 0.6, "left": 40, "curl": 0.0, "chip": false, "aim": Vector2.RIGHT}; var j := 0
				while m.shot.is_empty() and j < 60: go(m, 1); j += 1
				var way := m.ball.flat_vel(); var due := foe.aware - m.tick; var lasts := p.ult; go(m, 14)
				if mates: v.append([way, due]); kept += int(on == 1 and p.ult > 200); continue
				st[on] += absf(rad_to_deg(Vector2.RIGHT.angle_to(way))) / n; late[on] += due
				if on: left += int(lasts <= 12); after += int(p.ult == 0 and not FbUlt.lone(m, p))
		same += int(v[0] == v[1])
	ok(st[1] < st[0] * 0.45 and st[1] > st[0] * 0.15 and late[1] - late[0] == 8 * n, "tide, alone: his shot strays as little as his pass and is read as late", "%.2f and %.2f degrees, %.1f ticks later" % [st[0], st[1], (late[1] - late[0]) / float(n)])
	ok(left == n and after == n, "tide, alone: that shot has used it up", "%d, %d of %d" % [left, after, n])
	ok(same == n and kept == n, "tide, with a team-mate: a shot is exactly as before and does not end it", "%d, %d of %d" % [same, kept, n])
	var other := 0; var found := 0; var i := -1          # the same match one against one: the move at the moment the computer would use it, and without it, until eight have had such a moment
	while found < 8 and i < 23:
		i += 1
		var h := []
		for on in 2:
			var r := FbRunner.new(); r.start([man("chiu")], [man("rocco")], [3, 3], 700 + i, {"time": 60.0, "target": 0}); var m := r.sim; var p := m.players[0]; var t := 0; var out := 0
			while t < 3600 and not (m.live() and r.ai._moment(m, p)): r.tick(); t += 1
			if t >= 3600: r.free(); break
			p.ult = FbUlt.LAST * on
			for j in FbUlt.LAST: r.tick(); out = hash([out, m.ball.pos, p.pos, m.players[1].pos])
			h.append(out); r.free()
		if h.size() == 2: found += 1; other += int(h[0] != h[1])
	ok(found == 8 and other >= 6, "tide, alone: the same match goes on differently with it", "%d of %d, %d matches" % [other, found, i + 1])

func _quake() -> void:
	var goals := [0, 0]; var down := [0, 0]; var n := 60
	for on in 2:
		for i in n:
			var m := scene([man("bao")], [man("rocco")]); var p := put(m, 0, Vector2(5, 0), Vector2.RIGHT); put(m, 1, Vector2(8.4, 0), Vector2.LEFT); m.players[1].lock = 1 << 30; give(m, 0); p.ult = 300 * on
			p.kick = {"k": "shot", "power": 0.7, "left": 40, "curl": 0.0, "chip": false, "aim": Vector2.RIGHT}; var ev := go(m, 90, func(_j: int) -> void: its[0].move = Vector2(0.01, 0)); goals[on] += int(has(ev, "GOAL")); down[on] += int(has(ev, "STUMBLE", 1))
	ok(down[1] > down[0] + n * 0.2 and goals[1] >= goals[0] + n * 0.15 and goals[1] < n * 0.97, "quake: who stands in the way is knocked off his feet and the ball goes on", "goals %d and %d, men down %d and %d of %d" % [goals[0], goals[1], down[0], down[1], n])
