extends SceneTree
## The plates over the heads never hide the ball (CR-149), in played matches with the page of a phone. godot --headless --path game --fixed-fps 60 -s ../tests/plates.gd   exit 1 on failure.
## P1 the ball in the air is free of them. P2 never hidden for long. P3 they slide and do not jump about. P4 inside the picture, and over the head as long as nothing is in the way.
const TICKS := 2400
const OLD := {3: 60, 8: 0, 21: 13}          # counted with this very script in 1.1.0-alpha.41, before the change
var hidden := 0
var n := 0
var bad := 0
var main: Main
func ok(c: bool, what: String, d := "") -> void:
	n += 1; bad += int(not c); print("PASS " if c else "FAIL ", what, "  ", d)
func _initialize() -> void: _go.call_deferred()
func _go() -> void:
	Kit.side = 54.0; root.size = Vector2i(1558, 720); SaveGame.path = "user://test_plates.json"; SaveGame.data = SaveGame.DEFAULTS.duplicate(true); SaveGame.data.flags.tutorial = true; Versus.off = true; main = Main.new(); root.add_child(main)
	for i in 8: await process_frame
	for seed_: int in OLD: await _match(seed_)
	var before := 0
	for v: int in OLD.values(): before += v
	ok(hidden * 5 <= before, "P1 the ball in the air is free: a fifth of before at the most", "%d, before %d" % [hidden, before])
	print("plates: %d checks, %d failed" % [n, bad]); quit(int(bad > 0))
func _match(seed_: int) -> void:
	main.start_match({"kind": "quick", "home": ["lok", "imani", "bao"], "away": ["mika", "rocco", "chiu"], "level": 3, "court": "macau", "seed": seed_, "first": 0, "rules": RuleSet.make("street")}); for i in 20: await process_frame
	main.input.device = "touch"; main.touch.visible = true; var run := main.run; run.human_input = func(_it: Intent) -> void: run.ai.think(run.sim, run.intents, range(1, 6))
	var flying := [MatchSim.B.SHOT, MatchSim.B.PASS, MatchSim.B.REBOUND, MatchSim.B.BLOCKED, MatchSim.B.LOOSE]; var seen := 0; var hid := 0; var row := 0; var longest := 0; var jump := 0.0; var most := 0; var out := 0; var went := 0; var idle := 0; var gap := {}; var was := {}; var last := -1; var guard := 0
	while run.sim.tick < TICKS and guard < TICKS * 2:
		guard += 1
		if paused: main.resume()
		await process_frame; var s := run.sim
		if s.tick == last: continue
		last = s.tick; var cam := main.view.cam; var b := main.view.ball.global_position; var hud := main.hud; var now := {}; var hit := false
		if hud.tags.is_empty() or cam.is_position_behind(b): row = 0; was = {}; continue
		var c := cam.unproject_position(b); var r := cam.unproject_position(b + cam.global_basis.x * Court.R).distance_to(c)
		for i in mini(hud.said.size(), hud.tags.size()):
			var q: Rect2 = hud.said[i]; var t: Dictionary = hud.tags[i]
			if not t.has("shown"): continue          # said in this very tick and not drawn yet: the rectangle is still that of the word before
			most = maxi(most, t.get("moves", 0)); hit = hit or c.clamp(q.position, q.end).distance_to(c) < r * 0.6
			var ch: Node3D = main.view.chars[t.id]; var over := cam.unproject_position(ch.position + Vector3(0, ch.height + 0.36 + minf(t.t, 0.5) * 0.24, 0)); var key := "%d %s" % [t.id, t.text]
			if t.t < 0.03: gap.erase(key)
			gap[key] = minf(gap.get(key, 1e9), c.clamp(over - q.size * 0.5, over + q.size * 0.5).distance_to(c) - r)
			if t.get("side", 0) != 0 and not t.has("seen"): t["seen"] = true; went += 1; idle += int(gap[key] > 190.0)          # a pass covers that much of the picture in the 0.3 s it looks ahead
			if q.position.x < Kit.safe(hud).position.x - 1.0 or q.end.x > Kit.safe(hud).end.x + 1.0: out += 1
			now[t.id] = [t.text, q.get_center(), hud._in(over, q.size.x, 0.5)]          # against the place over his head, which goes up and down with him and stops at the edge of the picture
			if was.has(t.id) and was[t.id][0] == t.text and hud.tags.size() == 1: jump = maxf(jump, ((now[t.id][1] - was[t.id][1]) - (now[t.id][2] - was[t.id][2])).length())
		was = now
		if s.bstate in flying: seen += 1; hid += int(hit)
		row = row + 1 if hit else 0; longest = maxi(longest, row)
	var tag := "seed %d: " % seed_
	ok(seen >= 20, tag + "there was something to see", "%d ticks with a plate and the ball in the air" % seen)
	hidden += hid; ok(hid <= OLD[seed_], "P1 " + tag + "not more than before", "%d of %d, before %d" % [hid, seen, OLD[seed_]]); ok(longest <= 9, "P2 " + tag + "never hidden for long", "%d ticks" % longest)
	ok(jump <= 40.0 and most <= 2, "P3 " + tag + "it slides", "%.0f units a tick, %d times" % [jump, most]); ok(out == 0, "P4 " + tag + "inside the picture", str(out)); ok(idle == 0, "P4 " + tag + "it only leaves the head when the ball comes there", "%d of %d plates" % [idle, went])
