extends SceneTree
## CR-060: goals, blocked shots, won tackles and hits on the post as pictures one remembers. Real matches, AI against AI, drawn as FbMatch draws them: 60 pictures a second of real time, with its slow motion.
## godot --headless --path game -s ../tests/fb_moments.gd [-- seeds=5,34 cheers=1 why]
##   G1 a goal has three pictures, each at least 0.25 s: net, last touch, cheer; the replay begins before the touch and goes on until after the line
##   G2 from the line to the next kick-off 3.0 s of real time at most
##   G3 a tap ends it at once, one in the first 0.35 s does not; the match goes on exactly as without it
##   G4 all six at all four pitches, and every goal of the matches: the scorer from his raised hands to his feet in the picture 95 % of his cheer, somebody before him 15 % at most
##   G5 the replay is what was drawn: foot and ball within 1 cm
##   G6 a goal that ends the match, watched or tapped away: the match camera is back as it was, with its own angle of view, and the effects are seen
##   G7 the replay shows the touch itself: in 90 % of the goals the ball is in the picture then and nobody else is before it
##   G8 in training (CR-062) the next try comes 66 ticks after a goal: no replay is begun there that would be cut off, and with moments.on = false or without effects a goal of a match passes as well
##   G10 (CR-086) he is the biggest thing in it: from feet to head or raised hand 60 % of the height of the picture in the middle of all cheers, somebody nearer to the camera in the picture 15 % of the time at most; his cheer lasts 1.1 s
##   G11 (CR-162) an overhead kick, a header and a volley are seen from before he takes off: at least 0.25 s of real time before the touch, all of him in the picture for 90 % of that, and nobody at the camera
##   P1 in open play nothing is cut and nothing jumps: camera 24 m/s at most, ball and own man in the picture 99 %, clear of the thumbs 97 %
##   P2 slow motion 0.35 s at most, a stop of 5 pictures at most, 4 for a tackle
##   P3 with the shaking switched off the camera does not come nearer
const DT := 1.0 / 60.0
const SIZE := Vector2(844, 390)
var bad := 0; var why := false
func ok(c: bool, n: String, s: String) -> void: print("%s %s  %s" % ["PASS" if c else "FAIL", n, s]); bad += int(not c)

## A match on the screen, without the screen.
class Show extends RefCounted:
	var run: Node; var view: FbView; var stage: FbStage; var acc := 0.0; var slow := 0.0; var asked := 0.0; var last := {}; var longest := 0; var tree: SceneTree; var player := -1          # player: who is played by hand
	func _init(t: SceneTree, r: Node, pitch := "") -> void:
		tree = t; run = r; t.root.add_child(run); run.set_physics_process(false); run.fixed_alpha = 1.0
		if pitch != "": stage = FbStage.new(); t.root.add_child(stage); stage.build(pitch); stage.set_process(false)
		view = FbView.new(); t.root.add_child(view); view.set_process(false); view.size_ = SIZE; view.setup(run); view.wants_slow.connect(func(s: float) -> void: asked = maxf(asked, s); slow = maxf(slow, s))
		run.happened.connect(func(e: Dictionary) -> void: last = e; if e.type == "GOAL": slow = 0.55)
	func frame(own := -1) -> void:
		var k := 0.35 if slow > 0.0 else 1.0; slow -= DT; acc += k
		while acc >= 1.0:
			acc -= 1.0; if run.hold > 0: run.hold -= 1; run._snap()
			else: run.tick(); longest = maxi(longest, run.hold)
		run.fixed_alpha = clampf(acc, 0.0, 1.0); Engine.time_scale = k; run.human = own; view.draw(DT * k); run.human = player; Engine.time_scale = 1.0
	func on_screen(q: Vector3) -> Vector2:
		var l := view.cam.transform.affine_inverse() * q; var th := tan(deg_to_rad(view.cam.fov * 0.5)); return Vector2(l.x / (-l.z * th * SIZE.x / SIZE.y), l.y / (-l.z * th)) if l.z < -0.1 else Vector2(9, 9)
	func done() -> void:
		view.free(); run.free(); if stage: stage.free()
static func match_(seed_: int, opts := {}) -> Node:
	var L := Roster.LIST; var r: Node = load("res://fb/app/fb_runner.gd").new(); r.start([L[0], L[3], L[5]], [L[1], L[2], L[4]], [3, 3, 3, 3, 3, 3], seed_, opts); return r
static func state(sim: FbSim) -> String:
	var s := "%d %s %s %d" % [sim.tick, sim.score, sim.ball.pos, sim.owner]
	for p in sim.players: s += " %s %.5f %d" % [p.pos, p.face, p.act]
	return s
static func foot(c: CharModel, k: int) -> Vector3: return c.global_transform * c.skel.get_bone_global_pose(15 if k == 0 else 18).origin

func _initialize() -> void: _go.call_deferred()
func _go() -> void:
	var seeds := ["5", "34"]; var cheers := true
	for x in OS.get_cmdline_user_args():
		if x.begins_with("seeds="): seeds = Array(x.trim_prefix("seeds=").split(","))
		elif x.begins_with("cheers="): cheers = x.ends_with("1")
		elif x == "why": why = true
		elif x == "tricks": _tricks(); print("fb_moments: %d failed" % bad); quit(1 if bad else 0); return          # only G11
		elif x == "styles": _styles(); print("fb_moments: %d failed" % bad); quit(1 if bad else 0); return          # only the cheers of others (CR-131)
		elif x == "screen": await _screen(); quit(1 if bad else 0); return          # only the match screen
	for s: String in seeds: _match_of(int(s))
	_seen("goals of the matches", goals.size()); ok(night > 0.5 and shade < 0.02, "G12 he cheers by daylight", "the net %.2f dark, his cheer %.2f" % [night, shade]); _goals(); _plays(); _skip(int(seeds[0])); _last(int(seeds[0])); _training(int(seeds[0])); _tricks()
	if cheers: _cheers()
	await _screen()
	print("fb_moments: %d failed" % bad); quit(1 if bad else 0)

## A ball that comes through the air to a man near the goal: what he does with it is his own affair, the first seed with a goal of that kind is taken.
const FLY := {"BICYCLE": [1.5, 4.2, -1.0], "HEADER": [1.9, 3.6, 1.0], "VOLLEY": [0.8, 2.9, 1.0]}          # height of the ball, its speed upwards, and where he faces
func _ball_for_him(kind: String, sd: int) -> Node:
	var r: Node = load("res://fb/app/fb_runner.gd").new(); r.start(["imani", "lok", "bao"].map(Roster.by_id), ["mika", "rocco", "chiu"].map(Roster.by_id), [3, 3, 3, 3, 3, 3], sd, {"human": 0})
	while r.sim.phase != FbSim.Phase.LIVE or r.sim.tick < 100: r.tick()
	var m: FbSim = r.sim; var x := FbPitch.HALF_L - 6.5; var at := [Vector2(x, -1.0), Vector2(x - 6.0, 3.0), Vector2(x - 9.0, -4.0), Vector2(x - 1.5, 2.2), Vector2(x + 2.0, 1.6), Vector2(x - 8.0, 0.0)]; var F: Array = FLY[kind]
	for i in 6: var q := m.players[i]; q.pos = at[i]; q.vel = Vector2.ZERO; q.act = FbPlayer.Act.NONE; q.t = 0
	var p := m.players[0]; p.face = FbPitch.yaw(Vector2(F[2], 0.0)); p.look = p.face; m.ball.place(p.pos + p.fwd() * 5.0, F[0]); m.ball.vel = FbPitch.up(-p.fwd() * 7.0, F[1]); m.last_touch = 0; m.owner = -1; m.fresh(); m.passing = {"by": 1, "to": 0, "tick": m.tick, "at": p.pos, "bank": false}; r._snap(); r._snap(); var t0 := m.tick
	r.human_input = func(it: FbIntent) -> void: var j := m.tick - t0; it.move = Vector2(1.0, 0.1 * (sd % 5 - 2)); it.shoot = j < 9 + sd % 6
	return r
## how: the kind of his last shot, as long as nobody has had the ball since, and whether it has touched somebody.
func _heard_(e: Dictionary, how: Array) -> void:
	match e.type as String:
		"SHOT": how[0] = int(e.kind) if int(e.id) == 0 else -1; how[1] = false
		"PASS", "TRAP": how[0] = -1
		"TOUCH", "BLOCK": how[1] = how[1] or int(e.get("id", -1)) != 0
func _tricks() -> void:
	for c: Array in [["BICYCLE", false], ["HEADER", false], ["VOLLEY", false], ["VOLLEY", true]]:          # the last one goes in off somebody else
		var kind: String = c[0]; var off: bool = c[1]; var hit := -1; var name_ := kind + (" off a leg" if off else "")
		for sd in range(1, 120):
			var r := _ball_for_him(kind, sd); var how := [-1, false]; r.happened.connect(_heard_.bind(how))
			for i in 150: if r.sim.phase == FbSim.Phase.LIVE: r.tick()
			var good: bool = r.sim.phase == FbSim.Phase.GOAL and int(how[0]) == FbPlayer.Act.keys().find(kind) and how[1] == off and r.sim.score[0] == 1; r.free()
			if good: hit = sd; break
		ok(hit > 0, "G11 a goal by " + name_, "seed %d" % hit); if hit < 0: continue
		var show := Show.new(self, _ball_for_him(kind, hit)); show.player = 0; var m := show.view.moments; var guard := 0; var before := 0; var whole := 0; var near := 9.0; var secs := 0.0
		while show.run.sim.phase != FbSim.Phase.GOAL and guard < 400: guard += 1; show.frame(0)
		while show.run.sim.phase == FbSim.Phase.GOAL and secs < 6.0:
			show.frame(0); secs += DT; if m.s != FbMoments.S.TOUCH: continue
			for i in show.view.chars.size(): var o := show.view.chars[i]; if o.visible and i != 0: near = minf(near, Vector2(o.position.x - show.view.cam.position.x, o.position.z - show.view.cam.position.z).length())
			if m.now >= m.touch_t: continue
			before += 1; var he := show.view.chars[0]; whole += int([he.global_transform * he.skel.get_bone_global_pose(4).origin + Vector3(0, 0.1, 0), foot(he, 0), foot(he, 1)].all(func(q: Vector3) -> bool: var o := show.on_screen(q); return absf(o.x) < 1.0 and absf(o.y) < 1.0))
		ok(before * DT >= 0.25, "G11 %s: one sees how he begins" % name_, "%.2f s before the touch" % (before * DT)); ok(whole >= before * 0.90 and before > 0, "G11 %s: all of him" % name_, "%d of %d pictures" % [whole, before]); ok(near > 1.5, "G11 %s: nobody at the camera" % name_, "%.2f m" % near); ok(secs <= 3.0, "G11 %s: three seconds at most" % name_, "%.2f s" % secs); show.done()

var goals: Array = []                        # [name, pictures as [kind, seconds], seconds until the kick-off, began before the touch, ended after the line, cm, tick, seed]
var plays := {"n": 0, "seen": 0, "clear": 0, "fast": 0.0, "slow": 0.0, "hold": 0, "tackle": 0, "calm": 0.0, "POST": 0, "BLOCK": 0, "TACKLE": 0}
## What happens in this match is looked up first, then it is played again and drawn where something happens.
func _match_of(sd: int) -> void:
	var at: Array = []; var r := match_(sd); var shot := [-999]
	r.happened.connect(func(e: Dictionary) -> void:
		if e.type == "SHOT": shot[0] = r.sim.tick
		if e.type in ["GOAL", "POST", "BAR"] or e.type == "BLOCK" and r.sim.tick - int(shot[0]) < 60 or e.type == "TACKLE" and e.ok and at.size() % 3 == 0: at.append([r.sim.tick, e.type]))
	while r.sim.phase != FbSim.Phase.OVER and r.sim.tick < 13000: r.tick()
	r.free(); var show := Show.new(self, match_(sd)); var i := 0
	while i < at.size():
		var T: int = at[i][0]; if T < show.run.sim.tick + 10: i += 1; continue
		while show.run.sim.tick < T - 125: show.run.tick(); show.run.hold = 0
		if at[i][1] == "GOAL": sd_ = sd; _goal(show, "seed %d tick %d" % [sd, T], T)
		else: _play(show, T, at[i][1])
		i += 1
	show.done()
## Where the feet were drawn, under the time they were drawn for: who is far from the ball is one picture late (CR-078), and the replay has him where he was at that time. On the way into that and out of it he is between two times: not counted.
static func _drawn(live: Dictionary, v: FbView) -> void:
	var T: Array = v.moments.tape.shots
	for i in v.chars.size():
		var late: float = v.anims[i].behind; if late > 0.0 and late < 1.0 or late >= 1.0 and T.size() < 2: continue
		var t: float = T[-1 if late <= 0.0 else -2][0]; if not live.has(t): live[t] = {}
		live[t][i] = [foot(v.chars[i], 0), foot(v.chars[i], 1)]
var sd_ := 0
var night := 0.0; var shade := 0.0           # how dark the place is while the ball is in the net, and while the man is shown (CR-191)
func _goal(show: Show, name_: String, T: int) -> void:
	var m := show.view.moments; var live := {}; var kinds: Array = []; var secs := 0.0; var began := INF; var ended := -INF; var cm := -1.0; var guard := 0
	while show.run.sim.phase != FbSim.Phase.GOAL and guard < 400:
		guard += 1; show.frame(); if m.tape.shots.size(): _drawn(live, show.view)
	if guard >= 400: return
	kinds.append([FbMoments.S.NET, 0.0])
	while show.run.sim.phase == FbSim.Phase.GOAL and secs < 6.0:
		if int(kinds[-1][0]) != m.s: kinds.append([m.s, 0.0])
		kinds[-1][1] += DT; secs += DT
		if m.s == FbMoments.S.TOUCH: began = minf(began, m.now); ended = maxf(ended, m.now)
		if m.s == FbMoments.S.TOUCH and cm < 0.0:          # the picture of the touch, put back, against the one that was drawn
			var near := -1.0; for t: float in live: if absf(t - m.touch_t) < absf(near - m.touch_t): near = t
			m.tape.put(near, show.view.chars); cm = 0.0
			for c: int in live[near]: for k in 2: cm = maxf(cm, 100.0 * foot(show.view.chars[c], k).distance_to(live[near][c][k]))
		var n0 := m.now if m.s == FbMoments.S.TOUCH else INF; show.frame(); if m.s == FbMoments.S.CHEER: _see(show, name_)
		if m.s == FbMoments.S.NET: night = maxf(night, Fx.dark.w)
		if m.s == FbMoments.S.CHEER and kinds[-1][0] == m.s and kinds[-1][1] > 0.2: shade = maxf(shade, Fx.dark.w)
		if m.s == FbMoments.S.TOUCH and n0 <= m.touch_t and m.now > m.touch_t: var q := show.on_screen(show.view.ball_at); var hid := _before(show.view, show.view.ball_at, m.man); touches.append([name_, absf(q.x) < 0.95 and absf(q.y) < 0.95 and not hid, hid])
	goals.append([name_, kinds, secs, began <= m.touch_t - 0.05 or began <= m.line_t - FbMoments.AGAIN * 1.40, ended >= m.line_t + 0.2, cm, T, sd_])
	if why: print("     %s: %.2f s, %s" % [name_, secs, str(kinds.map(func(k: Array) -> String: return "%s %.2f" % [FbMoments.S.keys()[k[0]], k[1]]))])
func _play(show: Show, T: int, kind: String) -> void:
	var was := Vector3.INF; plays[kind if kind != "BAR" else "POST"] += 1; show.asked = 0.0; show.longest = 0
	while show.run.sim.tick < T - 2: show.frame(0)
	show.longest = 0; show.view.shake_scale = 1.0; var own_stop := -1          # the stop of the tackle itself; a post that is hit a second later has its own
	while show.run.sim.tick < T + 95 and show.run.sim.phase == FbSim.Phase.LIVE:
		show.frame(0); if own_stop < 0 and show.run.sim.tick > T + 8: own_stop = show.longest; show.longest = 0
		var v := show.view; var c := v.cam.seat; if was != Vector3.INF: plays.fast = maxf(plays.fast, was.distance_to(c) * 60.0)
		was = c; var man := v.chars[0].position; var pts := [show.on_screen(v.ball_at), show.on_screen(man), show.on_screen(man + Vector3.UP * FbCamera.TALL)]; plays.n += 1
		if show.view.cam.without: pts = [pts[0]]          # a team-mate shoots and his own man is too far behind for one picture: there the ball and the goal are shown, and the overlay says where he is (FbCamera.without). The ball still has to be seen
		plays.seen += int(pts.all(func(p: Vector2) -> bool: return absf(p.x) < 1.0 and absf(p.y) < 1.0)); plays.clear += int(pts.all(func(p: Vector2) -> bool: return FbCamera.clear(p, 1.0, 1.0)))
	plays.slow = maxf(plays.slow, show.asked)
	if own_stop < 0: own_stop = show.longest; show.longest = 0
	if kind == "TACKLE": plays.tackle = maxi(plays.tackle, own_stop); own_stop = 0
	plays.hold = maxi(plays.hold, maxi(own_stop, show.longest))
	var cam := FbCamera.new(); cam.shake_scale = 0.0; cam.push_in(Vector3(13, 0.9, 0), 0.45, 1.7)          # the same push for somebody who wants none
	for n in 60: cam.step(Vector3(11, 0.1, 1), Vector3.ZERO, Vector3(10, 0, 1), Vector3.ZERO, [] as Array[Vector3], 2.1, DT); plays.calm = maxf(plays.calm, cam.eased)
	cam.free()

var touches: Array = []                      # [goal, the ball is seen at the touch, somebody is before it]
## Somebody else on the way from the camera to there, as he is drawn: the replay has its own places.
func _before(v: FbView, to: Vector3, but: int) -> bool:
	var e := v.cam.position; var l := to - e
	for o in v.chars.size():
		if o == but: continue
		for k: int in [4, 3, 1, 0, 14, 17, 15, 18]: var p := v.chars[o].global_transform * v.chars[o].skel.get_bone_global_pose(k).origin - e; var u := clampf(p.dot(l) / l.length_squared(), 0.0, 0.96); if (p - l * u).length() < (0.10 if k > 4 else 0.17): return true
	return false
func _goals() -> void:
	var good := touches.filter(func(t: Array) -> bool: return t[1]).size(); if why: print("     the touch is not seen: ", touches.filter(func(t: Array) -> bool: return not t[1]))
	ok(touches.size() == goals.size() and good >= touches.size() * 0.90, "G7 the last touch is seen", "%d of %d" % [good, goals.size()])
	var three := 0; var short := INF; var most := 0.0; var span := 0; var cm := 0.0; var who := ""
	for g: Array in goals:
		var ks: Array = (g[1] as Array).map(func(k: Array) -> int: return k[0]); three += int(ks == [FbMoments.S.NET, FbMoments.S.TOUCH, FbMoments.S.CHEER]); for k: Array in g[1]: short = minf(short, k[1])
		if g[2] > most: most = g[2]; who = g[0]
		span += int(g[3] and g[4]); cm = maxf(cm, g[5])
	var n := goals.size(); ok(n > 0 and three == n and short >= 0.25 and span == n, "G1 net, last touch, cheer", "%d of %d goals, shortest picture %.2f s, the replay shows touch and net in %d" % [three, n, short, span])
	ok(n > 0 and most <= 3.0, "G2 three seconds at most", "longest %.2f s, %s" % [most, who]); ok(n > 0 and cm <= 1.0, "G5 the replay is what was drawn", "feet %.2f cm off at most" % cm)
func _plays() -> void:
	var n: int = maxi(plays.n, 1); ok(plays.n > 0 and plays.fast <= 24.0 and plays.seen >= n * 0.99 and plays.clear >= n * 0.97, "P1 open play goes on", "%d posts, %d blocked shots, %d tackles: camera %.1f m/s at most, ball and own man in the picture %.1f %%, clear of thumbs %.1f %%" % [plays.POST, plays.BLOCK, plays.TACKLE, plays.fast, 100.0 * plays.seen / n, 100.0 * plays.clear / n])
	ok(plays.slow <= 0.35 and plays.slow > 0.0 and plays.hold <= 5 and plays.tackle <= 4, "P2 short", "slow motion %.2f s, stop %d pictures, tackle %d" % [plays.slow, plays.hold, plays.tackle]); ok(plays.calm == 0.0, "P3 nothing comes nearer without the shaking", "%.3f" % plays.calm)

func _skip(sd: int) -> void:
	var r := match_(sd); var hit := [0]; r.happened.connect(func(e: Dictionary) -> void: if e.type == "GOAL" and hit[0] == 0: hit[0] = r.sim.tick)
	while hit[0] == 0: r.tick()
	while r.sim.tick < int(hit[0]) + 420: r.tick()
	var want := state(r.sim); r.free(); var early := true; var gone := true; var same := true; var home := true
	for at: float in [0.6, 1.7]:
		var show := Show.new(self, match_(sd)); while show.run.sim.tick < int(hit[0]) - 125: show.run.tick(); show.run.hold = 0
		while show.run.sim.phase != FbSim.Phase.GOAL: show.frame()
		var t := 0.0
		while t < 0.2: show.frame(); t += DT
		early = early and not show.view.skip()
		while t < at: show.frame(); t += DT
		gone = gone and show.view.skip() and show.run.sim.phase == FbSim.Phase.KICKOFF and not show.view.moments.away() and not show.view.skip()
		home = home and absf(show.view.cam.position.x) < 2.0 and absf(show.view.cam.fov - FbCamera.FOV) < 0.01 and show.view.fx.visible
		while show.run.sim.tick < int(hit[0]) + 420: show.run.tick()
		same = same and state(show.run.sim) == want; show.done()
	ok(early and gone and home and same, "G3 a tap ends it", "too early a tap is refused: %s, kick-off at once: %s, camera back in the middle: %s, the match is the same 7 s later: %s" % [early, gone, home, same])

## The first goal is enough here: it is over with the celebration.
func _last(sd: int) -> void:
	var said := []; var all := true
	for tap: float in [-1.0, 0.6, 1.7]:
		var r := match_(sd, {"target": 1}); var hit := [0]; r.happened.connect(func(e: Dictionary) -> void: if e.type == "GOAL" and hit[0] == 0: hit[0] = r.sim.tick)
		while hit[0] == 0: r.tick()
		r.free(); var show := Show.new(self, match_(sd, {"target": 1})); var t := 0.0; var tapped := false; var away := false
		while show.run.sim.tick < int(hit[0]) - 125: show.run.tick(); show.run.hold = 0
		while show.run.sim.phase != FbSim.Phase.GOAL: show.frame()
		while show.run.sim.phase == FbSim.Phase.GOAL and t < 6.0:
			if tap > 0.0 and t >= tap and not tapped: tapped = true; show.view.skip(); continue
			show.frame(); t += DT; away = away or show.view.moments.away()
		show.frame(); var v := show.view; var good: bool = away and show.run.sim.phase == FbSim.Phase.OVER and t <= 3.0 and absf(v.cam.fov - FbCamera.FOV) < 0.01 and v.fx.visible and v.moments.s == FbMoments.S.NONE and v.cam.position.y > 4.0
		all = all and good; said.append("%s: over after %.2f s, angle %.0f, camera %.1f m up, effects %s" % ["watched" if tap < 0.0 else "tap at %.1f s" % tap, t, v.cam.fov, v.cam.position.y, v.fx.visible]); show.done()
	ok(all, "G6 the goal that ends the match", "; ".join(said))

var tall := PackedFloat32Array(); var bigger := 0          # G10: his share of the height in every picture of a cheer, and in how many somebody nearer is in it
var seen := {}                               # goal -> [pictures, he is whole in it, somebody is before him]
func _training(sd: int) -> void:
	var L := Roster.LIST; var r: Node = load("res://fb/app/fb_runner.gd").new(); r.start([L[0]], [], [5], sd, {"free": true}); var show := Show.new(self, r); var n := [0]; r.happened.connect(func(e: Dictionary) -> void: n[0] += int(e.type == "GOAL"))
	var drill := FbDrill.new(); drill.begin(r, "finish", sd); var away_ := 0; var tap := 0; for i in 3600:
		show.frame(); away_ += int(show.view.moments.away()); tap += int(show.view.moments.can_skip()); if drill.over: break
	show.done(); var said := "%d goals in training, %d pictures away from the match camera, %d with something to skip" % [n[0], away_, tap]; var all: bool = n[0] >= 1 and away_ == 0 and tap == 0
	for how: String in ["moments off", "effects off"]:
		var T: int = goals[0][6] if goals.size() else -1; if T < 0: continue
		show = Show.new(self, match_(goals[0][7])); while show.run.sim.tick < T - 125: show.run.tick(); show.run.hold = 0
		show.view.moments.on = how != "moments off"; show.view.fx.on = how != "effects off"; var seen := 0; var goal_ := false
		for i in 900:
			show.frame(); seen += int(show.view.moments.away()); goal_ = goal_ or show.run.sim.phase == FbSim.Phase.GOAL; if goal_ and show.run.sim.phase != FbSim.Phase.GOAL: break
		var fine: bool = goal_ and show.run.sim.phase != FbSim.Phase.GOAL and show.view.moments.s == FbMoments.S.NONE and (seen == 0) == (how == "moments off"); all = all and fine; said += "; %s: %d pictures away, back %s" % [how, seen, fine]; show.done()
	ok(all, "G8 where no replay belongs", said)
func _see(show: Show, name_: String) -> void:
	var v := show.view; var i := v.moments.man; var q := v.anims[i]; var r: Array = seen.get_or_add(name_, [0, 0, 0]); var pts := [show.on_screen(q.gp[4] + Vector3.UP * 0.24), show.on_screen(foot(v.chars[i], 0)), show.on_screen(foot(v.chars[i], 1)), show.on_screen(q.gp[8] + Vector3.UP * 0.15), show.on_screen(q.gp[12] + Vector3.UP * 0.15)]
	var y0 := INF; var y1 := -INF; for p: Vector2 in pts: y0 = minf(y0, p.y); y1 = maxf(y1, p.y)
	tall.append((y1 - y0) * 0.5); var his := -(v.cam.transform.affine_inverse() * (v.chars[i].position + Vector3.UP)).z; var big := false
	for o in v.chars.size(): if o != i: var q2 := v.cam.transform.affine_inverse() * (v.chars[o].position + Vector3.UP); var at := show.on_screen(v.chars[o].position + Vector3.UP); big = big or -q2.z > 0.3 and -q2.z < his * 0.87 and absf(at.x) < 0.95
	bigger += int(big)
	r[0] += 1; r[1] += int(pts.all(func(p: Vector2) -> bool: return absf(p.x) < 0.98 and absf(p.y) < 0.98)); r[2] += int(_covered(v, i) > 0.5)
func _seen(what: String, n: int) -> void:
	var least := 1.0; var worst := 0.0; var a := "-"; var b := "-"; var enough := true
	for k: String in seen:
		var r: Array = seen[k]; var w: float = float(r[1]) / r[0]; var h: float = float(r[2]) / r[0]; enough = enough and r[0] > 30; if why: print("     %s: %d pictures of his cheer, whole %.0f %%, somebody before him %.0f %%" % [k, r[0], w * 100.0, h * 100.0])
		if w < least: least = w; a = k
		if h > worst: worst = h; b = k
	ok(seen.size() == n and enough and least >= 0.95 and worst <= 0.15, "G4 the man who did it", "%s, %d of %d: whole in the picture %.0f %% at least (%s), somebody before him %.0f %% at most (%s)" % [what, seen.size(), n, least * 100.0, a, worst * 100.0, b]); seen.clear()
	var last := INF; for g: Array in goals: for k: Array in g[1]: if k[0] == FbMoments.S.CHEER: last = minf(last, k[1])
	tall.sort(); var mid := tall[tall.size() / 2] if tall.size() else 0.0; var share := float(bigger) / maxi(tall.size(), 1); ok(mid >= 0.60 and share <= 0.15 and (what == "staged goals" or last >= 1.1), "G10 he is the biggest", "%s: %.0f %% of the height, worst twentieth %.0f %%, somebody nearer %.0f %% of the time%s" % [what, mid * 100.0, (tall[tall.size() / 20] if tall.size() else 0.0) * 100.0, share * 100.0, "" if what == "staged goals" else ", shortest cheer %.2f s" % last]); tall.clear(); bigger = 0
func _cheers() -> void:
	var S := load("res://../tests/fb_anim_goals.gd")
	for pitch: String in FbStage.PITCHES:
		for w in 6:
			var show := Show.new(self, S.make("d6", w), pitch); var guard := 0; var name_ := "%s at %s" % [S.WHO[w], pitch]
			while guard < 500 and not (seen.has(name_) and show.view.moments.s == FbMoments.S.NONE):
				guard += 1; show.frame(); if show.view.moments.s == FbMoments.S.CHEER: _see(show, name_)
			show.done()
	_seen("staged goals", 24)
## Everybody does the cheer of everybody else, twelve cheers by the six who score here, one pitch after the other (CR-131).
func _styles() -> void:
	var S := load("res://../tests/fb_anim_goals.gd"); var P := FbStage.PITCHES.keys(); var i := 0
	for c: String in FbCheer.ALL:
		for w in 6:
			var pitch: String = P[i % P.size()]; i += 1; var show := Show.new(self, S.make("d6", w), pitch); show.view.anims[0].style = c; var guard := 0; var name_ := "%s does %s at %s" % [S.WHO[w], c, pitch]
			while guard < 500 and not (seen.has(name_) and show.view.moments.s == FbMoments.S.NONE):
				guard += 1; show.frame(); if show.view.moments.s == FbMoments.S.CHEER: _see(show, name_)
			show.done()
	_seen("everybody's cheer done by everybody", FbCheer.ALL.size() * 6)
## The share of his body, five points from the shins to the head, with somebody else before it.
func _covered(v: FbView, i: int) -> float:
	var out := 0.0; var a := v.anims[i]; var e := v.cam.position
	for j: int in [4, 2, 0, 14, 17]:
		var to := a.gp[j]; var l := to - e; var cut := false
		for o in v.chars.size():
			if o == i: continue
			for k: int in [4, 3, 1, 0, 14, 17, 15, 18]: var p := v.anims[o].gp[k] - e; var u := clampf(p.dot(l) / l.length_squared(), 0.0, 0.92); cut = cut or (p - l * u).length() < (0.13 if k > 4 else 0.19)
		out += 0.2 * float(cut)
	return out

## The match screen itself: while the pictures run nothing lies over them, a tap ends them and is not a kick as well, and a thumb on the stick stays there.
func _so(c: bool, what: String) -> void: ok(c, "G9", what)
func _screen() -> void:
	SaveGame.path = "user://test_moments.json"; SaveGame.load_all()
	for how: String in ["tap", "wait"]:
		var m := FbMatch.new(); root.add_child(m); m.setup({"sport": "football", "kind": "football", "home": ["lok", "mika", "rocco"], "away": ["imani", "chiu", "bao"], "level": 2, "mate_level": 2, "pitch": "areia", "time": 120.0, "target": 5, "seed": 11}, null)
		m.touch.visible = true; m.input.device = "touch"; var T0 := Time.get_ticks_msec(); while not m.run.sim.live() and Time.get_ticks_msec() - T0 < 8000: await physics_frame          # real time: without a window pictures are not counted
		var stick := InputEventScreenTouch.new(); stick.index = -7; stick.pressed = true; stick.position = Vector2(root.size.x * 0.1, root.size.y * 0.75); root.push_input(stick)
		m.run.sim.owner = -1; m.run.sim.ball.place(Vector2(FbPitch.HALF_L - 0.6, 0.0)); m.run.sim.ball.vel = Vector3(14, 0, 0); var n := Time.get_ticks_msec()
		while not m.view.moments.away() and Time.get_ticks_msec() - n < 6000: await process_frame
		await process_frame; await process_frame; _so(m.view.moments.away() and m.hud.bare and m.touch.modulate.a == 0.0, "%s: the buttons are gone while the goal is shown again (%d ms)" % [how, Time.get_ticks_msec() - n]); _so(m.touch.steering(), how + ": the thumb is on the stick")
		if how == "tap":
			var t := InputEventScreenTouch.new(); t.index = 3; t.pressed = true; t.position = Vector2(root.size.x * 0.912, root.size.y * 0.82); root.push_input(t); await process_frame; await process_frame
			_so(not m.view.moments.away(), "one tap and the match goes on"); var u := t.duplicate(); u.pressed = false; root.push_input(u); await process_frame
			_so(m.input.q.is_empty() and m.run.sim.players[0].charge <= 0.0, "and it is no kick: %s" % m.input.q)
		else:
			n = Time.get_ticks_msec(); var over := Rect2(); while m.view.moments.away() and Time.get_ticks_msec() - n < 8000: over = m.hud.banner if m.hud.banner.size.x > 0.0 else over; await process_frame
			_so(over.size.x > 0.0 and over.position.x >= 0.0 and over.end.x < m.hud.size.x * 0.36, "whose goal it was stands beside him: up to %.0f %% of the width" % (100.0 * over.end.x / m.hud.size.x))
			_so(not m.view.moments.away(), "it ends by itself (%d ms)" % (Time.get_ticks_msec() - n)); await process_frame; await process_frame
		await process_frame; _so(not m.hud.bare and m.touch.modulate.a == 1.0 and m.touch.steering(), how + ": the buttons are back, the thumb still steers"); _so(m.hud.pops.filter(func(p: Dictionary) -> bool: return p.big).is_empty(), how + ": no banner over the kick-off"); _so(m.run.sim.score == [1, 0], "%s: the goal counts once: %s" % [how, m.run.sim.score]); m.free(); Engine.time_scale = 1.0
