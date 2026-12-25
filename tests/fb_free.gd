extends "res://../tests/fb_play.gd"
## A free man at the opponents' goal: his friends see him (the better they are, the sooner), he gets the ball when he calls, and a defender goes back to him. The cage has no offside, so standing there must neither be useless nor a free goal.
##   godot --headless --path game -s ../tests/fb_free.gd [-- n=40 show]
var n := 40
func _go() -> void:
	for a in OS.get_cmdline_user_args(): if a.begins_with("n="): n = int(a.substr(2))
	var one := []; var two := []
	for level in 5: one.append(_scene("open", level, false, false)); two.append(_scene("over", level, false, false))
	for level in 5: print("level %d  %s | one man in the lane: %s" % [level, _text(one[level]), _text(two[level])])
	for level in range(1, 5):
		ok(one[level].ball >= 0.60, "level %d: a free man with an open lane has the ball or has shot within 2 s" % level, "%d%%" % roundi(one[level].ball * 100)); ok(two[level].tried >= 0.45, "level %d: one man in the lane, and he is still looked for" % level, "a pass to him within 2 s in %d%%" % roundi(two[level].tried * 100))
	var new := []; for level in 5: new.append(_scene("open", level, false, false, true))
	ok(new[4].when < new[1].when and new[1].when <= new[0].when + 6, "a man who has just got free: good players see him sooner", "half of the passes after %d, %d, %d, %d, %d ticks" % new.map(func(r: Dictionary) -> int: return r.when))
	for level in [0, 2, 4]:
		var c := _scene("open", level, true, true); ok(c.tried >= 0.85, "level %d: the human calls and the pass comes" % level, "%d%% within 2 s, has it %d%%" % [roundi(c.tried * 100), roundi(c.ball * 100)])
	for kind: String in ["open", "over"]:
		var s := []; for level in [1, 2, 4]: s.append(_scene(kind, level, true, true, false, true))
		ok(s.all(func(r: Dictionary) -> bool: return r.ball >= (0.80 if kind == "open" else 0.40)), "he calls and stands still, %s: the ball reaches him" % ("the lane is open" if kind == "open" else "one man in the lane"), "at levels 1, 2, 4 he has it in %d, %d, %d%%" % s.map(func(r: Dictionary) -> int: return roundi(r.ball * 100)))
	_alone()
	var back := []
	for level in 5: back.append(_back(level))
	ok(back[1] < 240 and back[4] <= 110 and back[4] <= back[1], "a defender goes back to a man who stands at the goal", "half of the time after %d, %d, %d, %d, %d ticks" % back)
	print("fb_free: %d failed" % bad); quit(1 if bad else 0)

## Alone in front of the open goal, his man a stride behind him: a goal, at every level. And a person who only runs on between the posts takes the ball over the line with him.
func _alone() -> void:
	for level in [0, 2, 4, -1]:
		var n := 40; var goals := 0; var when := []
		for i in n:
			var s := _place(i, maxi(level, 0), level < 0); var m: FbSim = s[0]; var ai: FbAI = s[1]; var rr: RandomNumberGenerator = s[2]; var at := Vector2(rr.randf_range(6.5, 9.0), rr.randf_range(-1.2, 1.2) if level >= 0 else rr.randf_range(-0.5, 0.5)); var v := rr.randf_range(3.5, 5.5)
			put(m, 0, at, Vector2.RIGHT); m.players[0].vel = Vector2.RIGHT * v; put(m, 3, at + Vector2(-1.3, rr.randf_range(-0.8, 0.8)), Vector2.RIGHT); m.players[3].vel = Vector2.RIGHT * v * 0.8
			for k in [1, 2, 4, 5]: put(m, k, Vector2(-9.0 + k, 5.0 if k % 2 == 0 else -5.0), Vector2.RIGHT)
			give(m, 0)
			for j in 150:
				ai.think(m, its, [0] if level < 0 else []); if level < 0: its[0].clear(); its[0].move = Vector2.RIGHT; its[0].sprint = true
				m.step(its); var got := m.events.any(func(e: Dictionary) -> bool: return e.type == "GOAL" and e.team == 0); m.events.clear()
				if got: goals += 1; when.append(j); break
		when.sort(); ok(goals >= n * 0.85, "alone in front of the open goal, %s: a goal" % ("level %d" % level if level >= 0 else "a person who only runs on"), "%d of %d within 2.5 s, half of them after %.1f s" % [goals, n, (when[when.size() / 2] if when.size() else 0) / 60.0])

func _text(r: Dictionary) -> String: return "tried %3d%%, has it or shot %3d%% within 2 s, half of the passes after %d ticks" % [roundi(r.tried * 100), roundi(r.ball * 100), r.when]

func _place(i: int, level: int, human: bool) -> Array:
	var rr := RandomNumberGenerator.new(); rr.seed = i * 7 + 3; var all := FbRoster.all(); var m := FbSim.new(); m.setup([all[i % 6], all[(i + 1) % 6], all[(i + 2) % 6]], [all[(i + 3) % 6], all[(i + 4) % 6], all[(i + 5) % 6]], 500 + i); its = []; for p in m.players: its.append(FbIntent.new())
	for j in 200:
		if m.phase == FbSim.Phase.LIVE: break
		m.step(its)
	m.direct = -1; m.circle = -1; m.only = -1; m.began = m.tick - 600; m.events.clear()
	var ai := FbAI.new(); ai.setup(m, [level, level, level, level, level, level], 900 + i); ai.human = 0 if human else -1
	return [m, ai, rr]

func _scene(kind: String, level: int, human: bool, calls: bool, just := false, still := false) -> Dictionary:          # just: he gets free in this moment, else he has stood there for a while
	var tried := 0; var has_it := 0; var when := []
	for i in n:
		var s := _place(i, level, human); var m: FbSim = s[0]; var ai: FbAI = s[1]; var rr: RandomNumberGenerator = s[2]
		var y := rr.randf_range(-2.5, 2.5); var cx := rr.randf_range(-3.0, 2.0); var cy := -signf(y) * rr.randf_range(1.0, 4.5); var side := signf(cy)
		put(m, 0, Vector2(rr.randf_range(9.0, 10.8), y), Vector2.LEFT); put(m, 1, Vector2(cx, cy), Vector2.RIGHT); put(m, 2, Vector2(cx - 4.0, -cy * 0.6), Vector2.RIGHT)
		put(m, 3, Vector2(cx + 2.4, cy + side * 1.9).clamp(Vector2(-12, -6.9), Vector2(12, 6.9)), Vector2.LEFT); put(m, 4, Vector2(cx + 0.6, cy - side * 3.4), Vector2.LEFT); put(m, 5, Vector2(cx - 2.5, 0.0), Vector2.LEFT)
		if kind == "over": m.players[3].pos = m.players[1].pos.lerp(m.players[0].pos, 0.40)
		if just: ai.free_at.resize(6); ai.free_at.fill(m.tick)
		give(m, 1); m.players[1].aware = 0; var t := -1; var got := false
		for j in 170:
			var auto: bool = not human or m.owner == 0 or not m.passing.is_empty() and m.passing.to == 0; ai.think(m, its, [] if auto else [0])
			if still: auto = false          # a person who has called, lets go of the stick and waits: nobody steers him
			if not auto: its[0].clear(); its[0].pass_ball = calls and j >= 8 and j < 12
			m.step(its)
			for e in m.events:
				if e.type == "PASS" and e.get("to", -1) == 0 and t < 0: t = j
				if e.type == "SHOT" and e.id == 0: got = true
			m.events.clear(); got = got or m.owner == 0
			if got or m.phase != FbSim.Phase.LIVE or j >= 120 and t < 0: break
		tried += int(t >= 0 and t <= 120); has_it += int(got); if t >= 0: when.append(t)
	when.sort(); return {"tried": tried / float(n), "ball": has_it / float(n), "when": when[when.size() / 2] if when.size() > 0 else 999}

## His friends keep the ball in their own half; he stands at the other goal with nobody near. After how long is somebody with him?
func _back(level: int) -> int:
	var t := []
	for i in n:
		var s := _place(i, level, true); var m: FbSim = s[0]; var ai: FbAI = s[1]
		put(m, 0, Vector2(9.6, 1.0), Vector2.LEFT); put(m, 1, Vector2(-7, 3), Vector2.RIGHT); put(m, 2, Vector2(-7.5, -3), Vector2.RIGHT); put(m, 3, Vector2(-3, 2), Vector2.LEFT); put(m, 4, Vector2(-3.5, -2), Vector2.LEFT); put(m, 5, Vector2(-1, 0), Vector2.LEFT); give(m, 1); var at := 300
		for j in 300:
			ai.think(m, its, [0, 1, 2]); for k in 3: its[k].clear()
			its[1].shield = true; m.step(its); m.events.clear()
			if FbAI.room(m, 0, m.players[0].pos) < 3.0: at = j; break
			if m.owner >= 3: ai.side = 0; give(m, 1)
		t.append(at)
	t.sort(); return t[n / 2]
