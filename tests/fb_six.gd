extends "res://../tests/fb_play.gd"
## CR-226, football: the six who came later. S1 nobody has more than the others, everybody has something of his own. S2 when each signature move can be started. S3 to S8 each does what it says, against the same scene without it, and has its answer. S9 it leaves nothing behind. S10 the computer finds the moment for each. Short: set scenes and two minutes of play.
##   godot --headless --path game -s ../tests/fb_six.gd
const NEW := ["ning", "nuno", "hoi", "teo", "sena", "lou"]
func sum(d: Dictionary) -> int: return FbRoster.KEYS.reduce(func(s: int, k: String) -> int: return s + int(d[k]), 0)
func _go() -> void:
	_who(); _when(); _shadow(); _still(); _net(); _gate(); _comet(); _glide(); _after(); _used(); print("fb_six: %d failed" % bad); quit(1 if bad else 0)

func _who() -> void:
	var ids := Roster.LIST.map(func(d: Dictionary) -> String: return d.id); var F := FbRoster.FB
	ok(ids.size() == 12 and ids.all(func(i: String) -> bool: return F.has(i) and FbRoster.KEYS.all(func(k: String) -> bool: return F[i][k] is int and F[i][k] >= 25 and F[i][k] <= 99)), "S1 twelve footballers with seventeen ratings each")
	var old := ids.slice(0, 6).map(func(i: String) -> int: return sum(F[i])); var add := ids.slice(6).map(func(i: String) -> int: return sum(F[i])); ok(add.min() >= old.min() and add.max() <= old.max(), "S1 the new ones lie inside the range of the first six", "%s %s" % [old, add])
	for what: String in ["ult", "role"]:
		var s := {}; for i: String in ids: s[F[i][what]] = 1
		ok(s.size() == 12, "S1 twelve of a kind: " + what, str(s.size()))
	var sets := {}; for i: String in ids: var l: Array = FbArts.OF[i].duplicate(); l.sort(); sets[str(l)] = 1
	ok(sets.size() == 12 and ids.all(func(i: String) -> bool: return FbArts.OF[i].size() == 5 and FbArts.OF[i].all(func(a: String) -> bool: return FbArts.ALL.has(a))), "S1 five skills each, no two sets alike", str(sets.size()))
	ok(NEW.all(func(i: String) -> bool: var l: Array = FbArts.OF[i].slice(0, 3); return l.any(func(a: String) -> bool: return a in FbArts.DEFENCE) and l.any(func(a: String) -> bool: return not a in FbArts.DEFENCE)), "S1 the first three serve both ends")
	var best := func(i: String, f: Callable) -> bool: return ids.all(func(q: String) -> bool: return q == i or f.call(FbRoster.by_id(i)) > f.call(FbRoster.by_id(q)))          # what nobody else has
	for q: Array in [["ning", "accel"], ["hoi", "interception"], ["teo", "balance"], ["sena", "stamina"]]: ok(best.call(q[0], func(d: Dictionary) -> float: return d.fb[q[1]]), "S1 %s is the best at %s" % q)
	ok(best.call("nuno", func(d: Dictionary) -> float: return d.fb.finishing * 0.6 + d.fb.shooting * 0.4), "S1 nuno has the calmest foot at a penalty (FbDead.sway)"); ok(best.call("lou", func(d: Dictionary) -> float: return d.fb.finishing if d.height > 1.95 else 0.0), "S1 lou finishes best of the tall ones")
	for i: String in NEW: var k: String = F[i].ult; ok(FbUlt.FILL.has(k) and FbUlts.COL.has(k) and FbUlts.SECOND.has(k) and Sound.ULT.has(k) and FbNow.SAY.has(k) and FbNow.FOE.has(k) and FbNow.LIT.has(k) and FbNow.ANSWER.has(k) and FbText.TABLE.has("now." + k) and FbText.TABLE.has("foe." + k) and FbText.TABLE.has("role." + F[i].role), "S1 look, sound and words for " + i)

func _when() -> void:
	for i: String in NEW:
		var got := []
		for with_ball in 2:
			var m := scene([man(i)], [man("lok")]); put(m, 0, Vector2(-4, 0), Vector2.RIGHT); put(m, 1, Vector2(4, 0), Vector2.LEFT); give(m, 1 - with_ball); m.players[0].energy = 100.0; var ev := go(m, 3, func(j: int) -> void: its[0].ult = j == 1); got.append(has(ev, "ULT", 0)); ok(has(ev, "NOT_NOW", 0) != got[-1] and (m.players[0].energy == 100.0) != got[-1], "S2 %s: it starts, or he is told and keeps his bar" % i)
		var s := FbUlt.side(m_(i)); ok(got == [s != "off", s != "def"], "S2 %s: without the ball, with it" % i, "%s %s" % [s, got])
func m_(i: String) -> FbPlayer: return scene([man(i)], [man("lok")]).players[0]

## He shows her a body feint; and she goes in on a man who runs.
func _shadow() -> void:
	var a := [0, 0]; var won := [0, 0]; var n := 60
	for on in 2:
		for i in n:
			var m := scene([man("lok")], [man("ning")]); put(m, 0, Vector2(-3, 0), Vector2.RIGHT, Vector2(4.6, 0)); var d := put(m, 1, Vector2(-0.3, 0.2), Vector2.LEFT); give(m, 0); d.ult = 300 * on
			a[on] += int(has(go(m, 40, func(j: int) -> void: its[0].move = Vector2.RIGHT; its[0].sprint = true; its[0].skill = FbIntent.Skill.BODY_FEINT if j == 1 else FbIntent.Skill.NONE), "FOOLED", 1))
			m = scene([man("ning")], [man("lok")]); put(m, 0, Vector2(1.1, 0), Vector2.LEFT).ult = 300 * on; put(m, 1, Vector2(0, 0), Vector2.RIGHT); give(m, 1); won[on] += int(has(go(m, 16, func(j: int) -> void: its[0].tackle = j == 0; its[0].move = Vector2.LEFT * 0.2), "STEAL", 0))
	ok(a[1] == 0 and a[0] > n * 0.2, "S3 shadow: no move fools her", "%d and %d of %d" % [a[0], a[1], n]); ok(won[1] >= won[0] + n * 0.08 and won[1] < n * 0.97, "S3 shadow: she wins more tackles, not every one", "%d and %d of %d" % [won[0], won[1], n])

func _still() -> void:
	var st := [[], []]; var over := 0; var n := 60
	var m := scene([man("nuno")], [man("bao"), man("lok")]); put(m, 0, Vector2.ZERO, Vector2.RIGHT); var near := put(m, 1, Vector2(2.4, 0), Vector2.LEFT); var far := put(m, 2, Vector2(5.0, 0), Vector2.LEFT); give(m, 0); m.players[0].energy = 100.0; go(m, 3, func(j: int) -> void: its[0].ult = j == 1); ok(near.slow > 30 and far.slow == 0, "S4 still: who is close lags, who is not does not", "%d %d" % [near.slow, far.slow])
	for on in 2:
		for i in n:
			m = scene([man("nuno")], [man("rocco")]); var p := put(m, 0, Vector2(4, 0), Vector2.RIGHT); put(m, 1, Vector2(-8, 5), Vector2.RIGHT); give(m, 0); p.ult = 300 * on; p.kick = {"k": "shot", "power": 0.6, "left": 40, "curl": 0.0, "chip": false, "aim": Vector2.RIGHT}
			var e := first(go(m, 60), "SHOT"); if not e.is_empty(): st[on].append(absf(rad_to_deg(Vector2.RIGHT.angle_to(Vector2(e.dir.x, e.dir.z)))))
			over += int(on == 1 and p.ult == 0)
	ok(st[0].size() > n * 0.9 and st[1].size() > n * 0.9 and pct(st[1], 0.5) < pct(st[0], 0.5) * 0.7, "S4 still: his shot is truer", "half stray by more than %.1f and %.1f degrees" % [pct(st[0], 0.5), pct(st[1], 0.5)]); ok(over == n, "S4 still: one shot, and it is over", "%d of %d" % [over, n])
	var in_ := 0          # the answer: a body in the line
	for i in 30: m = scene([man("nuno")], [man("rocco")]); var p := put(m, 0, Vector2(4, 0), Vector2.RIGHT); put(m, 1, Vector2(6.0, 0.0), Vector2.LEFT); give(m, 0); p.ult = 300; p.kick = {"k": "shot", "power": 0.3, "left": 40, "curl": 0.0, "chip": false, "aim": Vector2.RIGHT}; in_ += int(has(go(m, 90, func(_j: int) -> void: its[1].shield = true), "GOAL"))
	ok(in_ < 15, "S4 still: a man in the line stops it", "%d goals of 30" % in_)

## A pass of nine metres; she stands 2.7 m beside its line and goes for it.
func _net() -> void:
	var cut := [0, 0]; var n := 60
	for on in 2:
		for i in n:
			var m := scene([man("chiu"), man("lok")], [man("hoi")]); put(m, 0, Vector2(-5, 0), Vector2.RIGHT); put(m, 1, Vector2(4, 0), Vector2.LEFT); var d := put(m, 2, Vector2(0.6, 2.7 + 0.01 * (i % 20)), Vector2(-1, -0.3)); give(m, 0); d.ult = 300 * on
			var ev := go(m, 80, func(j: int) -> void: its[0].pass_ball = j < 8; its[0].pass_to = 1; its[0].pass_kind = FbIntent.PassKind.GROUND; its[2].move = (Geometry2D.get_closest_point_to_segment(d.pos, m.ball.flat(), m.players[1].pos) - d.pos).limit_length(1.0) if m.owner < 0 else Vector2.ZERO; its[2].sprint = m.owner < 0); cut[on] += int(has(ev, "INTERCEPT", 2))
	ok(cut[1] >= cut[0] + n * 0.2, "S5 net: passes near her are hers", "%d and %d of %d" % [cut[0], cut[1], n])
	var m := scene([man("lok")], [man("hoi")]); put(m, 0, Vector2.ZERO, Vector2.RIGHT); var d := put(m, 1, Vector2(1.5, 0), Vector2.LEFT); give(m, 0); d.ult = 300; ok(FbSkill.odds(m.players[0], d, FbIntent.Skill.BODY_FEINT) > 0.05 and FbUlt.tackle(d, m.players[0]) == 0.0, "S5 net: whoever runs with it himself is no worse off than before")

## A man runs at him with the ball.
func _gate() -> void:
	var by := [0, 0]; var held := 0; var through := 0; var n := 40
	for on in 2:
		for i in n:
			var m := scene([man("rocco")], [man("teo")]); var p := put(m, 0, Vector2(-3, 0), Vector2.RIGHT, Vector2(5.0, 0)); var d := put(m, 1, Vector2(0, 0.06 * (i % 9) - 0.24), Vector2.LEFT); give(m, 0); d.ult = 300 * on
			var ev := go(m, 60, func(_j: int) -> void: its[0].move = Vector2.RIGHT; its[0].sprint = true); by[on] += int(m.owner == 0 and p.pos.x > 0.8); held += int(on == 1 and has(ev, "STOPPED", 1)); through += int(on == 1 and (has(ev, "NUTMEG") or has(ev, "STUMBLE", 1)))
	ok(by[1] <= by[0] - n * 0.2 and through == 0 and held > 0, "S6 gate: fewer get past with the ball, none between his legs or over him", "%d and %d of %d, stopped %d" % [by[0], by[1], n, held])
	var g := scene([man("teo")], [man("lok")]); var t := g.players[0]; var was := t.vmax; t.ult = 100; go(g, 2); ok(t.vmax < was * 0.9, "S6 gate: he is slow, one can go round him", "%.2f %.2f" % [was, t.vmax])

func _comet() -> void:
	var m := scene([man("sena"), man("bao")], [man("lok"), man("mika")]); var v := m.players.map(func(p: FbPlayer) -> float: return p.vmax); put(m, 0, Vector2(-4, 0), Vector2.RIGHT); give(m, 0); m.players[0].energy = 100.0; m.players[1].stamina = 0.4; go(m, 3, func(j: int) -> void: its[0].ult = j == 1)
	var f := range(4).map(func(i: int) -> float: return m.players[i].vmax / v[i]); ok(f[0] > 1.08 and f[1] > 1.08 and f[2] == 1.0 and f[3] == 1.0, "S7 comet: her side is quicker, the others are not", str(f))
	var top := 0.0; var st: float = m.players[1].stamina; for j in 90: go(m, 1, func(_j: int) -> void: its[1].move = Vector2.RIGHT; its[1].sprint = true); top = maxf(top, m.players[1].vel.length())
	ok(top > v[1] * 1.02 and m.players[1].stamina >= st, "S7 comet: they do run faster, and do not tire", "%.2f m/s, his best is %.2f" % [top, v[1]])

func _glide() -> void:
	var top := [0.0, 0.0]; for on in 2: var m := scene([man("lou")], []); var p := put(m, 0, Vector2(-10, 3), Vector2.RIGHT); m.ball.place(Vector2(0, -6)); m.fresh(); p.ult = 300 * on; for j in 90: go(m, 1, func(_j: int) -> void: its[0].move = Vector2.RIGHT; its[0].sprint = true); top[on] = maxf(top[on], p.vel.length())
	var w: float = scene([man("sena")], []).players[0].vmax; ok(top[1] > top[0] * 1.12 and top[1] < w * 1.05, "S8 glide: as quick as a winger, no quicker", "%.2f and %.2f m/s, a winger %.2f" % [top[0], top[1], w])
	var g := scene([man("lou")], [man("rocco")]); g.players[0].ult = 100; go(g, 1); ok(FbUlt.tackle(g.players[1], g.players[0]) == 0.0 and FbSkill.odds(g.players[1], g.players[0], FbIntent.Skill.BODY_FEINT) > 0.05, "S8 glide: he is robbed and fooled as before")

## When it is over his legs are his own again; and nothing about the first six has changed.
func _after() -> void:
	var left := []
	for i: String in Roster.LIST.map(func(d: Dictionary) -> String: return d.id):
		var m := scene([man(i), man("bao")], [man("lok")]); var p := m.players[0]; var was := [p.vmax, p.acc, p.cut, m.players[1].vmax]; p.ult = 20; if i == "sena": for q in m.players: if q.team == 0: q.rush = 20
		go(m, 5); var now := [p.vmax, p.acc, p.cut, m.players[1].vmax]; if not i in NEW and now != was: left.append(i + " changed")
		go(m, 30); now = [p.vmax, p.acc, p.cut, m.players[1].vmax]; for k in 4: if absf(now[k] - was[k]) > 0.0001: left.append("%s %d" % [i, k])
	ok(left.is_empty(), "S9 nothing is left of it", str(left))

func _used() -> void:
	var run := FbRunner.new(); root.add_child(run); run.set_physics_process(false); run.start(["ning", "nuno", "teo"].map(Roster.by_id), ["hoi", "sena", "lou"].map(Roster.by_id), [3, 3, 3, 3, 3, 3], 11, {"time": 240.0, "target": 0}); var used := {}; run.happened.connect(func(e: Dictionary) -> void: if e.type == "ULT": used[e.kind] = used.get(e.kind, 0) + 1)
	for i in 60 * 120:
		if i % 600 == 0: for p in run.sim.players: if p.ult <= 0: p.energy = 100.0
		run.tick()
	ok(used.size() == 6, "S10 the computer uses all six within two minutes", str(used)); run.free()
