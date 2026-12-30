class_name FbView
extends Node3D
## Draws a running football match: characters, ball, marks on the floor, effects and the camera. The shape of MatchView: setup(run), cam, chars, anims, ball, ball_skin(id), shake_scale, fx.on, thumb, orbit_in.
## run: anything with the public shape of MatchRunner over an FbSim (sim, human, hold, happened, alpha(), pos_of, face_of, ball_at). The pitch itself is FbStage and stands beside this node.
var run: Node
var chars: Array[CharModel] = []
var anims: Array[FbAnimator] = []
var lods: Array[FbLod] = []
var puppets: Array[PlayerSim] = []
var ball := FbBallView.new()
var marks := FbMarks.new()
var fx := FbFx.new()
var ults := FbUlts.new()
var cam := FbCamera.new()
var auto := AutoQuality.new()
var moments := FbMoments.new()             # goals as pictures (CR-060); moments.on false: only the match camera
var goal_team := 0
signal wants_slow(s: float)                  # so many seconds of slow motion would do this moment good: whoever owns the clock of the match decides (FbMatch)
var shot_t := -999                           # tick of the last shot and who took it
var shot_by := -1
var shake_scale := 1.0
var thumb := 1.0                             # where the buttons are: 1 right, -1 left, 0 none on the screen
var orbit_in := -1.0                         # s until the camera goes to the winners
var orbit := -1.0
var parties := false                     # the winners come together before the camera when the match is over (CR-133); the match on the screen says so
var party: Party
var no_ball := false                      # it lies where they stand: not drawn while they are in the picture
var target := -1                             # the man a pass would go to now; written by whoever reads the input
var hint := true                             # ring, arrow and target of the player's man
var ball_at := Vector3.ZERO                  # as drawn
var clock := 0.0
var size_ := Vector2.ZERO                    # tests: a picture of this size
var fresh := true
func setup(r: Node) -> void:
	run = r; var sim: FbSim = r.sim; add_child(marks); add_child(fx); ults.fx = fx; ults.rim_ = FbStage.rim(); add_child(ults.ghosts)
	for p in sim.players:
		var c := CharModel.new().build(p.data.id, true, true); add_child(c); chars.append(c); var an := FbAnimator.new(c); anims.append(an); lods.append(FbLod.new(c)); puppets.append(an.pup); an.pup.setup(p.id, p.team, p.data); c.rim(FbStage.rim(), 0.75)
	CharModel.dress_teams(chars, sim.players, r.human)
	add_child(ball); ball.for_match(); ball.skin("classic"); add_child(cam); cam.current = true; auto.chars = chars; add_child(auto); auto.extras.call_deferred(); fx.warm.call_deferred(Vector3(0, 0.5, 0)); run.happened.connect(_event)
func ball_skin(id: String) -> void: ball.skin(id)
## Where a man or the ball (-1) is on the screen, for the HUD: x, y in pixels; inside says whether it is in the picture.
func screen_of(i: int, up := 0.0) -> Dictionary:
	var q := (chars[i].position if i >= 0 else ball_at) + Vector3.UP * up; var s := get_viewport().get_visible_rect().size
	if cam.is_position_behind(q): return {"at": s * 0.5, "inside": false}
	var p := cam.unproject_position(q); return {"at": p, "inside": Rect2(Vector2.ZERO, s).has_point(p)}

var hits := true                             # tests: false shows nobody the blow he gets
var block_t := -999
func _event(e: Dictionary) -> void:
	var sim: FbSim = run.sim
	if e.type == "BLOCK": var again := sim.tick - block_t < 6; block_t = sim.tick; if again: return          # a ball between two bodies is one block, not sixteen
	var b: Vector3 = sim.ball.pos if e.type in ["SHOT", "PASS", "POST", "BAR", "WALL", "NET", "BOUNCE", "GOAL"] else ball_at; fx.play(e, sim, b, chars); ults.event(e, sim, b, chars); moments.event(e, sim); var id: int = e.get("id", -1)
	match e.type as String:
		"SHOT":
			shot_t = sim.tick; shot_by = id; var pw := float(e.get("power", 0.0)); if id >= 0 and pw > 0.5: cam.shake = maxf(cam.shake, 0.02 + 0.10 * pw); run.hold = maxi(run.hold, 4 if pw > 0.75 else 2)          # the harder, the longer the picture stands on the contact
		"POST", "BAR":
			cam.shake = maxf(cam.shake, 0.16); run.hold = maxi(run.hold, 5); cam.push_in(Vector3(b.x, 0.9, b.z), 0.45, 1.7); wants_slow.emit(0.32); if id >= 0: anims[id].feels("oh")
		"BLOCK":
			var shot_: bool = sim.tick - shot_t < 60 and shot_by >= 0 and id >= 0 and sim.players[shot_by].team != sim.players[id].team; cam.shake = maxf(cam.shake, 0.12 if shot_ else 0.08); run.hold = maxi(run.hold, 4 if shot_ else 2)
			if shot_: shot_t = -999; cam.push_in(Vector3(b.x, 0.9, b.z), 0.32, 1.9); wants_slow.emit(0.20); anims[id].feels("yes"); anims[shot_by].feels("oh"); fx.kept_out(b, sim.players[id].team)
			if hits and id >= 0: anims[id].hit(sim.shot.get("dir", Vector3.ZERO), deg_to_rad(remap(clampf(float(e.get("v", 0.0)), 5.0, 22.0), 5.0, 22.0, 14.0, 34.0)))
		"TACKLE", "SLIDE":
			if e.get("ok", false): cam.shake = maxf(cam.shake, 0.05); run.hold = maxi(run.hold, 3); _taken(int(e.get("on", -1)), id, b)
		"STEAL": _taken(int(e.get("from", -1)), id, b)          # also a ball that is only picked off his foot
		"INTERCEPT": won_by = id; won_for = 0.0; lost_by = -1
		"ART": run.hold = maxi(run.hold, 2)          # a skill goes off (CR-142)
		"ULT": cam.shake = maxf(cam.shake, 0.08); if id >= 0: chars[id].expression(1)
		"GOAL":
			cam.shake = 0.26; cam.push_in(Vector3(b.x, 0.9, b.z * 0.6), 1.0); run.hold = maxi(run.hold, 5); goal_t = 0.0; goal_team = int(e.team); scorer = id if not e.get("own", false) else -1
			for i in anims.size(): anims[i].cheer = 1 if i == scorer else 2 if sim.players[i].team == int(e.team) else 0
			for i in chars.size(): chars[i].expression(1 if sim.players[i].team == int(e.team) else 2)
		"FOUL":
			if e.has("kind"): cam.shake = maxf(cam.shake, 0.07); run.hold = maxi(run.hold, 4); cam.push_in(Vector3(e.at.x, 0.9, e.at.y), 0.30, 1.7); ults.lit.erase(id); ults.shine[id] = [Kit.RED, 0.8]; anims[id].feels("oh")          # who did it shows it (CR-223)
		"PEN_MISS": if id >= 0: anims[id].feels("oh")
		"KICKOFF": scorer = -1; cam.follow = -1; for c in chars: c.expression(0)
		"GAME_OVER": orbit_in = maxf(orbit_in, 1.2 if not parties else 0.5 if scorer >= 0 else 0.9); for i in chars.size(): chars[i].expression(1 if sim.players[i].team == int(e.get("winner", 0)) else 2)
var won_by := -1                             # who has just taken the ball, and from whom; shown for as long as won_for is short (CR-086, 6)
var won_for := 9.0
var lost_by := -1
var lost_at := -999
var rings := [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]          # how far the ring of each is open, m; for tests
## One man has taken the ball off another, whichever way. A tackle and the loss come as two events of one tick.
func _taken(from: int, by: int, b: Vector3) -> void:
	if from < 0 or by < 0 or from == lost_by and run.sim.tick - lost_at < 3: return
	lost_by = from; lost_at = run.sim.tick; won_by = by; won_for = 0.0; fx.won(b, chars[from].position, chars[by].position, run.sim.players[by].team)
	if hits: anims[from].hit(chars[from].position - chars[by].position, 0.30); anims[from].shoved = true
var goal_t := 9.0
var scorer := -1

func _process(dt: float) -> void: if run != null and not run.before.is_empty(): draw(dt)
func first_picture() -> void: _process(1.0 / 60.0)          # drawn once while the match stands (CR-095)
var held := -1                               # the tick at which the picture stands or stood last
var shown := 0.0                             # time of the match in the last picture, s
## Who is far from the ball and only runs or stands is worked out in every second picture (CR-078). Never the player's man, who has the ball or who gets it. Two of them take turns, so that every picture has as much to do as the next.
var halves := true                           # tests: false works everybody out in every picture
var calm: Array[bool] = [false, false, false, false, false, false]
var due: Array[bool] = [false, false, false, false, false, false]
const FAR_BALL := 2.5; const FAR_CAM := 7.0; const SLOW := 0.0255          # m, m, s: under 40 pictures a second a pose in two would be too few
func _who_waits(sim: FbSim, bp: Vector3, dt: float, still: bool) -> void:
	var play := halves and sim.phase == FbSim.Phase.LIVE and not still and dt > 0.0 and dt <= SLOW and orbit < 0.0 and not moments.away(); var last := 0; var now_ := 0; var to: int = sim.passing.get("to", -1)
	for i in chars.size():
		var p := sim.players[i]; var an := anims[i]; var more := 0.0 if calm[i] else 0.5; last += int(an.skipped)
		calm[i] = play and i != run.human and i != sim.owner and i != to and p.act == FbPlayer.Act.NONE and not p.air and p.ult <= 0 and not an.plan.on and an.touches.is_empty() and p.next_touch.is_empty() and Vector2(p.pos.x - bp.x, p.pos.y - bp.z).length() > FAR_BALL + more and cam.position.distance_to(chars[i].position) > FAR_CAM + more
		due[i] = calm[i] and an.since_skip == 1; now_ += int(due[i])
	for i in chars.size():
		if calm[i] and not due[i] and not anims[i].skipped and anims[i].behind >= 0.75 and (now_ <= last or run.ai.busy): due[i] = true; now_ += 1          # when somebody has thought about what to do in this tick, everybody who can waits
	run.ai.busy = false
## One picture. Tests call it themselves.
func draw(dt: float) -> void:
	var sim: FbSim = run.sim; if run.hold > 0: held = sim.tick
	var still := sim.tick == held; var a: float = 1.0 if still else run.alpha(); var bp: Vector3 = run.ball_at(a); clock += dt; goal_t += dt          # the picture stands for a few frames on a hard contact: men, joints and ball all at the end of that tick, until the next one
	var at_t := FbMoments.time(sim, a); var bt := maxf(minf(at_t - shown, FbPitch.TICK), dt * 0.04) if still else dt; shown = at_t
	_who_waits(sim, bp, dt, still); if parties and party == null and orbit_in >= 0.0 and orbit_in < dt and sim.phase == FbSim.Phase.OVER: _gather(sim)
	for i in chars.size():
		if party and i in party.men: continue
		if sim.players[i].gone == chars[i].visible and not gathered(): chars[i].visible = not sim.players[i].gone          # out for good (CR-238)
		var p := sim.players[i]; var at: Vector3 = run.pos_of(i, a); var f: float = run.face_of(i, a); chars[i].position = at; chars[i].rotation.y = f; anims[i].picture(sim, p, at, f, bp, a, bt, calm[i], due[i])
	if party: ball.visible = not (gathered() and no_ball); ball.through.visible = not gathered()
	if gathered():
		party.step(self, dt); for i in chars.size(): chars[i].visible = party.seen(self, i)
	if party == null: Animator.make_room(anims, puppets, bt); if moments.s != FbMoments.S.REEL: moments.tape.take(FbMoments.time(sim, a), bp, sim, chars, anims)
	ball.step(bp, sim.ball.spin, sim.ball.vel, 0.0 if still else dt); ball_at = bp
	mark_dt = dt; _mark(sim, bp); fx.step(bp, cam, dt); if party == null: fx.runners(sim, chars, dt); ults.mine = run.human; ults.step(sim, chars, anims, bp, 0.0 if still else dt, dt, moments.s == FbMoments.S.CHEER)
	else: ults.ghosts.step(dt)
	_camera(sim, bp, dt); fx.wear(chars if party == null else [], cam, dt)
	if moments.step(self, sim, dt / maxf(Engine.time_scale, 0.05)): _finish(); draw(0.001); return
	for i in lods.size(): lods[i].step(cam.position.distance_to(chars[i].position + Vector3.UP))

## Those who have won run together in the middle of the pitch. In front of them stands who has just scored, or whoever scored most, or did most.
func _gather(sim: FbSim) -> void:
	var first := scorer if scorer >= 0 and sim.players[scorer].team == sim.winner else -1
	if first < 0: for p in sim.players: if p.team == sim.winner and (first < 0 or p.stats.goals * 100 + int(p.id == sim.mvp) > sim.players[first].stats.goals * 100 + int(first == sim.mvp)): first = p.id
	party = Party.new(); party.mid = Party.PITCH; party.words = false; add_child(party); party.begin(self, first); for j in party.men.size(): anims[party.men[j]] = party.figures[j]
	for c in chars: c.rim(FbStage.rim(), 0.75)          # nobody glows any more
	no_ball = not party.behind(ball_at)
func gathered() -> bool: return party != null and moments.s != FbMoments.S.REEL          # and are in the picture: not while a goal is shown once more

## A tap while the goal is celebrated: on with the match. False: there is nothing to skip, or the tap came too early to be meant for it.
func skip() -> bool:
	if not moments.can_skip(): return false
	_finish(); draw(0.001); return true
## The rest of the celebration runs through at once, tick by tick, so that the match goes on exactly as it would have.
func _finish() -> void:
	var n := 0; while run.sim.phase == FbSim.Phase.GOAL and n < 400: run.tick(); n += 1
	run.hold = 0; moments.leave(self)

func _in_picture(q: Vector3) -> bool:
	var s := size_ if size_ != Vector2.ZERO else get_viewport().get_visible_rect().size; var l := cam.global_transform.affine_inverse() * q; var th := -l.z * tan(deg_to_rad(cam.fov * 0.5)); return l.z < -0.1 and absf(l.y) < th * 0.97 and absf(l.x) < th * 0.97 * s.x / maxf(s.y, 1.0)
## Whom a pass of the player's man goes to: the one the simulation would choose for his stick now, or has chosen; -1 when he has no ball to pass.
func receiver() -> int:
	var sim: FbSim = run.sim; var me: int = run.human; if me < 0 or sim.phase != FbSim.Phase.LIVE or sim.dead.get("k", "") == "pen": return -1
	var p := sim.players[me]; if sim.passing.get("by", -1) == me: return sim.passing.get("to", -1)
	if p.info.get("pass", false) and p.act != FbPlayer.Act.NONE and p.t <= int(p.info.get("hit", 0)): return p.info.get("mate", -1)
	if p.kick.get("k", "") == "pass" and p.kick.has("mate"): return p.kick.mate
	return FbKick.choose(sim, p, p.it.move, p.it.pass_to, p.it.pass_kind) if sim.owner == me or sim.coming(p) else -1
var lit := [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]          # how much each is shown as the one who gets it
var mark_dt := 0.0
func _mark(sim: FbSim, bp: Vector3) -> void:
	marks.begin(); var hips: Array[Vector3] = []; for an in anims: hips.append(an.seen(0))
	shadows(hips, bp); if moments.away(): marks.end(); return
	var me: int = run.human; var quiet := sim.phase == FbSim.Phase.OVER or orbit >= 0.0; if party: marks.end(); return
	if not quiet:
		var to := receiver() if hint else -1; won_for += mark_dt; var news := 1.0 - smoothstep(0.32, 0.65, won_for)          # his ring opens and closes again: he has it now; the one he has it from goes pale
		for i in chars.size():
			lit[i] = move_toward(lit[i], 1.0 if i == to else 0.0, mark_dt / 0.10); var w: float = lit[i]; var tm: int = sim.players[i].team; var has := news if i == won_by and sim.owner == i else 0.0
			rings[i] = (0.46 if i != me else 0.66) + 0.24 * has
			if i != me: marks.put(FbMarks.K.TEAM, chars[i].position, rings[i] + 0.17 * w + 0.02 * w * sin(clock * 7.0), Color(FbMarks.TEAM_COL[tm], lerpf(0.72, 1.0, maxf(w, has)) * (1.0 - 0.6 * news * float(i == lost_by)) * (0.28 if run.sim.players[i].out > 0 else 1.0)), 0.0, 0.0, FbMarks.EDGE[tm])
			if w > 0.05 and me >= 0 and not _in_picture(chars[i].position + Vector3.UP): var o := chars[i].position - chars[me].position; o.y = 0.0; o = o.normalized(); marks.put(FbMarks.K.POINT, chars[me].position + o * 1.25, 0.42, Color(FbMarks.TEAM_COL[0], w), atan2(o.x, o.z))          # he cannot be seen: this way
			if w > 0.05: var h2 := anims[i].seen(4); marks.put(FbMarks.K.ARROW, Vector3(h2.x, h2.y + 0.44 + 0.03 * sin(clock * 7.0), h2.z), 0.15 * w, Color(FbMarks.TEAM_COL[0], w))          # teal as the pass button, the same mark as in basketball
		if me >= 0 and hint:
			marks.put(FbMarks.K.MINE, chars[me].position, rings[me], Color(FbMarks.MINE, 0.95 * (1.0 - 0.6 * news * float(me == lost_by))), chars[me].rotation.y)
			if target >= 0 and target != me: marks.put(FbMarks.K.TARGET, chars[target].position, 0.60, Color(1, 1, 1, 0.90), 0.0, clock * 1.6)
		var v := sim.ball.vel
		if bp.y > 0.9 and v.length() > 1.0: var fall := (v.y + sqrt(maxf(v.y * v.y + 19.62 * (bp.y - FbPitch.R), 0.0))) / 9.81; var l := bp + v * fall; if absf(l.x) < FbPitch.HALF_L and absf(l.z) < FbPitch.HALF_W: marks.put(FbMarks.K.LAND, l, 0.42, Color(1, 1, 1, 0.75), 0.0, 0.0, clampf(fall / 1.2, 0.0, 1.0))
		if FbDead.waits(sim):          # a dead ball: what is kept free round it, and how long he may still wait (CR-223)
			var by: int = sim.dead.by; var live_ := sim.live(); var pen := FbDead.pen(sim, sim.players[by])
			if not pen: marks.put(FbMarks.K.ZONE, FbPitch.up(sim.dead.at), FbPitch.CIRCLE, Color(FbMarks.TEAM_COL[sim.dead.team], 0.95), 0.0, clampf(sim.dead.left / float(FbDead.FOUR), 0.0, 1.0))
			elif by == me and hint and live_: var z := FbDead.shown(sim, sim.players[by]); marks.put(FbMarks.K.AIM, Vector3(FbPitch.goal_x(sim.dead.team), 0.62, z), 0.34, Color(FbMarks.MINE if absf(z) < FbPitch.GOAL_W * 0.5 - 0.12 else FbMarks.TEAM_COL[1], 1.0))          # yellow: it would go in; red: past the post
		if me >= 0 and hint: var h := anims[me].gp[4]; marks.put(FbMarks.K.ARROW, Vector3(h.x, h.y + 0.46 + 0.03 * sin(clock * 5.0), h.z), 0.15, Color(FbMarks.MINE, 1.0))
	for i in chars.size(): var k := FbUlts.kind(sim.players[i]); if FbUlts.COL.has(k): marks.put(FbMarks.K.TARGET, chars[i].position, 0.84 + 0.04 * sin(clock * 6.0), Color(Fx.tint(FbUlts.COL[k], sim.players[i].team == 0), 0.95), 0.0, clock * 2.2)
	marks.end()

const BALL_SHADE := 0.45                     # m wider for a ball drawn twice its size
## Radius of the shadow under the ball: from the match camera the ball is drawn bigger and would hide its own shadow, which sets it off from worn white paint (CR-086).
static func shade_of(d: float) -> float: return 0.19 + BALL_SHADE * (FbBallView.size_at(d) / FbPitch.R - 1.0)
func shadows(hips: Array[Vector3], bp: Vector3) -> void:
	var dark := Color(0.05, 0.04, 0.10)
	for i in chars.size():
		if gathered() and not chars[i].visible: continue
		var q := hips[i]; var up := chars[i].position.y; marks.put(FbMarks.K.SHADOW, Vector3(lerpf(chars[i].position.x, q.x, 0.6), 0, lerpf(chars[i].position.z, q.z, 0.6)), 0.46 * clampf(1.0 - up * 0.30, 0.5, 1.0), Color(dark, 0.50 * clampf(1.0 - up * 0.45, 0.35, 1.0)))
	if not gathered() or ball.visible: marks.put(FbMarks.K.SHADOW, bp, shade_of(cam.global_position.distance_to(bp) if cam.is_inside_tree() else 0.0) + clampf(bp.y - 0.11, 0.0, 3.0) * 0.05, Color(dark, 0.78 / (1.0 + maxf(bp.y - 0.11, 0.0) * 0.55)))

## A penalty is seen from behind the man who takes it, from the moment they have all been put behind the ball until it is over: a cut there and a cut back (CR-223).
var at_pen := false
var pen_up := 1.0
func _from_behind(sim: FbSim) -> bool:
	if sim.dead.get("k", "") == "pen": pen_up = FbPitch.ahead(sim.dead.team); return sim.phase != FbSim.Phase.DEAD or sim.phase_t >= int(sim.dead.cut)
	return at_pen and sim.phase == FbSim.Phase.GOAL and goal_t < 1.2 and not moments.away()
func _camera(sim: FbSim, bp: Vector3, dt: float) -> void:
	if orbit < 0.0 and party == null and _from_behind(sim): at_pen = true; cam.shake_scale = shake_scale; cam.buttons = thumb if thumb != 0.0 else 1.0; cam.penalty(pen_up, dt); return
	if at_pen: at_pen = false; cam.fov = FbCamera.FOV; fresh = true
	var s := size_ if size_ != Vector2.ZERO else get_viewport().get_visible_rect().size if is_inside_tree() else Vector2(1280, 720); var asp := s.x / maxf(s.y, 1.0); cam.shake_scale = shake_scale; cam.buttons = thumb if thumb != 0.0 else 1.0; cam.thumbs = 1.0 if thumb != 0.0 else 0.0
	if orbit_in >= 0.0: orbit_in -= dt; if orbit_in < 0.0: orbit = 0.0
	if gathered(): var e := party.eye(asp); cam.fov = MatchView.FOV; cam.look_at_from_position(e[0], e[1]); return
	var me: int = run.human; var who := me; var man := bp; var mv := Vector3.ZERO; cam.follow = -1
	if orbit >= 0.0:
		orbit += dt; var win := 0 if sim.score[0] >= sim.score[1] else 1
		for i in chars.size(): if sim.players[i].team == win: who = i; break
		cam.follow = who
	elif sim.phase == FbSim.Phase.GOAL and scorer >= 0: who = scorer; if goal_t > 1.0: cam.follow = who          # first the ball in the net and who put it there, then he alone: he stands still for it from the first second on
	cam.own = who >= 0 and (who == me or who == scorer) and cam.follow < 0; cam.hero = Vector3(chars[who].position.x, 0, chars[who].position.z) if who >= 0 and who == scorer and orbit < 0.0 else Vector3.INF
	if who >= 0: man = Vector3(chars[who].position.x, 0, chars[who].position.z); mv = Vector3(sim.players[who].vel.x, 0, sim.players[who].vel.y)
	var seen: Array[Vector3] = []
	for i in chars.size(): if i != who and Vector2(chars[i].position.x - bp.x, chars[i].position.z - bp.z).length() < 8.5: seen.append(Vector3(chars[i].position.x, 0, chars[i].position.z))
	cam.men.clear()
	for i in chars.size(): var q := Vector3(chars[i].position.x, 0, chars[i].position.z); if i == me or Vector2(q.x - bp.x, q.z - bp.z).length() < 9.5: cam.men.append(q); cam.men.append(q + Vector3(sim.players[i].vel.x, 0, sim.players[i].vel.y) * FbCamera.AHEAD)
	cam.keep.clear(); cam.keep.append(bp)
	if cam.own: cam.keep.append(man); cam.keep.append(man + Vector3.UP * FbCamera.TALL)
	if fresh: fresh = false; cam.cut(bp)
	cam.mouth.clear(); if me >= 0 and _shoots(sim, sim.players[me].team, bp): cam.mouth = FbCamera.corners(FbPitch.goal_x(sim.players[me].team))
	cam.guard = cam.mouth.is_empty() and me >= 0 and _threatened(sim, sim.players[me].team, bp); if cam.guard: cam.mouth = FbCamera.corners(FbPitch.goal_x(1 - sim.players[me].team))
	cam.step(bp, sim.ball.vel, man, mv, seen, asp, dt if run.hold <= 0 else dt * 0.25)
## Nobody stands in the goal, so it is for me to know where it is (CR-209): they have the ball near it, or have shot at it.
var near_mine := 0
func _threatened(sim: FbSim, team: int, bp: Vector3) -> bool:
	if sim.phase != FbSim.Phase.LIVE: near_mine = 0; return false
	var by: int = sim.owner if sim.owner >= 0 else sim.last_touch; var goal := FbPitch.goal_x(1 - team); var v := sim.ball.vel; var soon := bp + Vector3(v.x, 0, v.z).limit_length(20.0) * 0.5
	if by >= 0 and sim.players[by].team != team and minf(Vector2(bp.x - goal, bp.z).length(), Vector2(soon.x - goal, soon.z).length()) < FbCamera.MINE: near_mine = sim.tick + 25
	return sim.tick < near_mine
## The goal he plays at has to be seen (CR-086): the ball is near it, whoever has it (who wins it there shoots at once, and the picture cannot be there in no time), or his team has shot from further away, or the ball has just gone in.
var near_goal := 0                           # tick until which it counts: a ball that goes out of the circle and in again does not move the picture
static func _aims(p: FbPlayer) -> bool:          # he fills the bar, has let go of the button or swings his leg for a shot, with whatever part of him
	return p.charge > 0.0 or p.kick.get("k", "") == "shot" or FbKick.FOLLOW.has(p.act) and not p.info.get("pass", true) and p.t <= int(p.info.get("hit", 0))
func _shoots(sim: FbSim, team: int, bp: Vector3) -> bool:
	if sim.phase == FbSim.Phase.GOAL: return goal_team == team and goal_t < 1.0
	if sim.phase != FbSim.Phase.LIVE: near_goal = 0; return false
	var by: int = sim.owner if sim.owner >= 0 else sim.last_touch; var ours := by >= 0 and sim.players[by].team == team
	if sim.owner < 0 and not ours:          # a loose ball that one of us will have first: he may shoot at once (CR-231)
		var first := INF; for p in sim.players: var d := p.pos.distance_to(FbPitch.flat(bp)) if p.out <= 0 else INF; if d < first: first = d; ours = p.team == team
	var goal := FbPitch.goal_x(team)
	var shot: bool = not sim.shot.is_empty() and sim.players[sim.shot.by].team == team and sim.last_touch == sim.shot.by and sim.owner < 0 and sim.tick - int(sim.shot.tick) < 60
	if not shot and ours: for p in sim.players: shot = shot or p.team == team and _aims(p) and p.pos.distance_to(FbPitch.flat(bp)) < 2.5          # the ball will be quicker than the picture, so it does not wait for the kick
	var v := sim.ball.vel; var soon := bp + Vector3(v.x, 0, v.z).limit_length(20.0) * 0.5; var far_ := minf(Vector2(bp.x - goal, bp.z).length(), Vector2(soon.x - goal, soon.z).length())          # where the ball will be when the picture can be there: a pass or a quick run is faster than any circle round the goal
	if shot or far_ < (FbCamera.SHOOTS if ours else FbCamera.THEIRS): near_goal = sim.tick + 25
	cam.shot = shot; cam.counts = shot or ours and far_ < FbCamera.COUNTS
	return sim.tick < near_goal
