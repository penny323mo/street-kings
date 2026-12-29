extends SceneTree
## CR-221: nobody walks with the ball. Whole matches of the computer, the feet as they are drawn, from the catch until the first bounce has left his hand.
##   godot --headless --path game -s ../tests/travel.gd [-- why] [seeds=3,4]
##   W1 he catches on the run and goes on with a dribble: the ball is gone before his second step. The foot that is on the floor at the catch, or the first one to come down, is no step yet (the gather). Who stops in between, below 1 m/s, may take two steps to do it and then go
##   W2 the same from standing: once one foot has stepped away the other one is the pivot and stays, until the ball is gone. Who catches in the air chooses after he has come down
const RUN := 1.6                             # m/s at the catch: from here on he is on the run
const FLOOR := 0.022                         # m an ankle may be over its height when standing
const PLACE := 0.12                          # m: less than that is the same place, he turned on his ball or shifted his weight
const ALLOWED := 0.05                        # share of the starts
var bad := 0; var why := false; var seeds := [3, 4]
func ok(c: bool, t: String, s := "") -> void: bad += int(not c); print("%s %s  %s" % ["PASS" if c else "FAIL", t, s])
func _initialize() -> void: _go.call_deferred()
## Follows the feet of one man from the catch on.
class Feet:
	var who := -1; var from := 0; var speed := 0.0; var done := false; var place := [Vector2.INF, Vector2.INF]; var steps := 0; var last := -1; var landed := false; var pivot := -1; var walked := false; var log_ := []; var slow := INF; var down := 0; var when := [-9, -9]
	func see(t: int, on: Array, at: Array, air: bool) -> void:
		if air and steps == 0: landed = false; last = -1; place = [Vector2.INF, Vector2.INF]; return          # he jumped for it: what counts begins when he is down
		if not landed:
			landed = on[0] or on[1]; down = t
			if landed: for k in 2: if on[k]: place[k] = at[k]; last = k if last < 0 else 2          # 2: both of them
			return
		for k in 2:
			if not on[k]: continue
			if place[k] == Vector2.INF:
				place[k] = at[k]
				if last != 2 and t - down > 3: steps += 1; log_.append([t - from, k])          # the foot that was in the air when the first one stood
			elif at[k].distance_to(place[k]) > PLACE:
				place[k] = at[k]; if t - int(when[k]) < 5: when[k] = t; continue          # still the same step: he comes down and slides
				when[k] = t; steps += 1; log_.append([t - from, k]); walked = walked or pivot == k; if pivot < 0: pivot = 1 - k
func _go() -> void:
	for x in OS.get_cmdline_user_args():
		if x == "why": why = true
		elif x.begins_with("seeds="): seeds = Array(x.substr(6).split(",")).map(func(q: String) -> int: return int(q))
	var runs := []; var stands := []
	for sd: int in seeds:
		var L := Roster.LIST; var run := MatchRunner.new(); root.add_child(run); run.set_physics_process(false); run.start(L.slice(0, 3), L.slice(3, 6), [3, 3, 3, 3, 3, 3], sd); run.human = -1; run.fixed_alpha = 1.0
		var v := MatchView.new(); root.add_child(v); v.setup(run); v.set_process(false); var m := run.sim; var f := Feet.new()
		for t in 60 * 150:
			run.tick(); run.hold = 0; v._process(1.0 / 60.0); if m.phase == MatchSim.Phase.OVER: break
			var o := m.owner
			if o < 0 or m.phase != MatchSim.Phase.LIVE: f = Feet.new(); continue
			if f.who != o: f = Feet.new(); f.who = o; f.from = m.tick; f.speed = m.players[o].vel.length(); f.done = m.bstate != MatchSim.B.HELD
			if f.done: continue
			f.slow = minf(f.slow, m.players[o].vel.length())
			if m.bstate == MatchSim.B.DRIBBLE and m.db.air:
				f.done = true; var wrong: bool = f.steps >= (3 if f.slow < 1.0 else 2) if f.speed >= RUN else f.walked; (runs if f.speed >= RUN else stands).append(wrong)
				if why: print("     %s seed %d tick %d %s: %.1f m/s at the catch, %.1f now, out after %d, steps %s pivot %d" % ["WALKS" if wrong else "     ", sd, m.tick, m.players[o].data.id, f.speed, m.players[o].vel.length(), m.tick - f.from, f.log_, f.pivot])
			elif m.bstate != MatchSim.B.HELD and m.bstate != MatchSim.B.DRIBBLE: f.done = true
			else: f.see(m.tick, [_high(v, o, 0) < FLOOR, _high(v, o, 1) < FLOOR], [_foot(v, o, 0), _foot(v, o, 1)], m.players[o].air)
		v.free(); run.free()
	_say("W1 caught on the run", runs); _say("W2 from standing", stands)
	print("travel: %d failed" % bad); quit(int(bad > 0))
func _say(what: String, a: Array) -> void: var w := a.count(true); ok(a.size() >= 8 and w <= ceili(a.size() * ALLOWED), what, "%d of %d starts are travelling" % [w, a.size()])
func _foot(v: MatchView, i: int, k: int) -> Vector2: var q: Vector3 = v.anims[i].gp[15 if k == 0 else 18]; return Vector2(q.x, q.z)
func _high(v: MatchView, i: int, k: int) -> float: var an: Animator = v.anims[i]; return an.gp[15 if k == 0 else 18].y - an.model.global_position.y - an.model.ankle
