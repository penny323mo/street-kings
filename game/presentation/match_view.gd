class_name MatchView
extends Node3D
## Draws the running match: characters, ball, hoop, contact shadows and the camera.
var run: MatchRunner
var chars: Array[CharModel] = []
var lods: Array[FbLod] = []                 # lighter bodies away from the camera, coarse shadows (CR-051)
var anims: Array[Animator] = []
var rings: Array[MeshInstance3D] = []
var boots := false                         # in football clothes: the free walk to a place where only football is played (CR-184)
var tuck := Vector3.ZERO                   # how far the ball is moved out of the chest of the man who holds it
var marks := FbMarks.new()                # the ring in the colour of the team under each team-mate, as in football (CR-076)
var ball := MeshInstance3D.new()
var ball_shadow: MeshInstance3D
var ball_through := MeshInstance3D.new()   # shows where it is while a body hides it
var hoop := Hoop.new()
var fx := Fx.new()
var cam := Camera3D.new()
var cam_pos := Vector3(0, 5.2, 15.0)
var cam_look := Vector3(0, 1.2, 2.0)
var shake := 0.0
var shake_scale := 1.0
var punch := 0.0                         # how far the camera goes in on a basket, 0..1; the ball is dead then, so nobody loses sight of his player in play
var punch_t := 9.0
func lean_in(k: float) -> void:
	if run.sim.free: return                  # play goes on there: the camera stays with the player
	if punch_t > 0.5 or k > punch: punch = k; punch_t = 0.0
const CLOSE := 2                         # render layer of ring, net, ball and sparks: all the close-up shows
const CLOSE_MAN := 8                      # render layer the scorer is put on while the close-up shows him, so that nobody stands before him (CR-087 FS-06)
var close := SubViewport.new()           # the close-up, drawn by the HUD for a second after a basket: the ball in the net, then the one who made it
var close_cam := Camera3D.new()
var close_t := 9.0
const CLOSE_LEN := 1.45
const CLOSE_NET := 0.34                   # s of it that show the net; a dunk begins with the man, the ring is in his picture
var close_k := ""
var close_who := -1
var close_at := Vector3.ZERO              # his head as the close-up follows it
var close_yaw := 0.0
func _close_up() -> void:
	close.size = Vector2i(560, 500); close.transparent_bg = true; close.msaa_3d = Viewport.MSAA_4X; close.render_target_update_mode = SubViewport.UPDATE_DISABLED; add_child(close)
	var c := close_cam; c.cull_mask = CLOSE; c.fov = 21.0; c.near = 0.1; c.far = 12.0; var en := Environment.new(); en.background_mode = Environment.BG_CLEAR_COLOR; en.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; en.ambient_light_color = Color.WHITE; en.ambient_light_energy = 0.75; c.environment = en
	close.add_child(c); c.current = true; _net_shot()
	ball.layers |= CLOSE; fx.trail.layers |= CLOSE; for q: Node in hoop.rim_node.get_children() + [hoop.net]: if q is MeshInstance3D: q.layers |= CLOSE
var warming := 12                          # frames in which everything a basket needs is drawn once, unseen, so that the first one does not stutter
func _warm() -> void:
	var at := Vector3(0, Court.HOOP_Y - 0.2, 0); close.render_target_update_mode = SubViewport.UPDATE_ALWAYS; fx.warm(at)
	var speck := MeshInstance3D.new(); speck.mesh = ball.mesh; speck.material_override = ball.material_override; speck.layers = CLOSE; speck.scale = Vector3.ONE * 0.01; add_child(speck); speck.position = at   # the ball as the close-up draws it, one millimetre wide
	get_tree().create_timer(0.5, false).timeout.connect(speck.queue_free)
func _net_shot() -> void: close_cam.cull_mask = CLOSE; close_cam.fov = 21.0; close_cam.look_at_from_position(Vector3(0.75, 2.62, 2.75), Vector3(0, 2.86, 0))
func show_close(k: String, who := -1) -> void:
	if not fx.on or not cine.is_empty(): return
	_leave(); close_k = k; close_t = 0.0; close_who = who; close.render_target_update_mode = SubViewport.UPDATE_ALWAYS; _net_shot()
	if k == "dunk": _to_man()
## True while the close-up shows him.
func close_man() -> bool: return close_who >= 0 and close_cam.cull_mask & CLOSE_MAN != 0
func _on_layer(c: CharModel, on: bool) -> void:
	for q: Node in c.skel.get_children(): if q is MeshInstance3D and (q as MeshInstance3D).cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY: q.layers = q.layers | CLOSE_MAN if on else q.layers & ~CLOSE_MAN
func _to_man() -> void:
	if close_who < 0: return
	var w := chars[close_who]; _on_layer(w, true); close_at = _head(w); close_yaw = w.rotation.y; close_cam.cull_mask = CLOSE_MAN | (CLOSE if close_k == "dunk" else 0); close_cam.fov = 30.0
func _leave() -> void:
	if close_who >= 0: _on_layer(chars[close_who], false)
	close_who = -1
func _head(w: CharModel) -> Vector3: return w.skel.global_transform * w.skel.get_bone_global_pose(w.skel.find_bone("head")).origin
## From the waist up, a little from below and from the side; it follows him softly, so that he moves in the picture and does not stand still in it.
func _close_step(dt: float) -> void:
	if close_who < 0: return
	if close_t >= CLOSE_LEN: _leave(); return
	if not close_man():
		if close_t < CLOSE_NET: return
		_to_man()
	var w := chars[close_who]; var to := _head(w); close_at = Vector3(lerpf(close_at.x, to.x, 1.0 - exp(-dt * 9.0)), lerpf(close_at.y, to.y, 1.0 - exp(-dt * 20.0)), lerpf(close_at.z, to.z, 1.0 - exp(-dt * 9.0))); close_yaw = lerp_angle(close_yaw, w.rotation.y, 1.0 - exp(-dt * 3.0)); var f := close_yaw + FACE_SIDE; var d := lerpf(2.55, 1.95, smoothstep(0.0, CLOSE_LEN, close_t)) + (0.5 if close_k == "dunk" else 0.0)
	close_cam.look_at_from_position(close_at + Vector3(sin(f) * d, -0.36, cos(f) * d), close_at + Vector3(0, -0.04, 0))
var ghosts := Ghosts.new()
var show_ult := UltShow.new()
var path := BallPath.new()                 # shows a free ball going round bodies
var ball_off := Vector3.ZERO               # shown ball against the simulated one, while it is held
const FACE_SIDE := 0.42                       # from which side a close-up looks at the face, radians from straight ahead
var focus := -1                          # player in close-up while a signature move starts
var aura_t := 0.0
const FOV := 42.0
var orbit := -1.0                        # >= 0 shows the winner
var parties := false                     # the winners come together before the camera (CR-132); the application says so
var party: Party
var last_by := -1                        # who has decided the match with a basket
var thumb := 0.0                         # where the buttons are: 1 right, -1 left, 0 none on the screen
var orbit_in := -1.0                     # that long until it does: a winning basket is seen first
var ball_rot := Basis.IDENTITY
var cine := {}                           # highlight being replayed: {tick, who, side: where its camera begins}
var cine_t := 0.0
var racks: RackView                       # only in a shooting contest (CR-066)
var auto := AutoQuality.new()            # lowers the picture when frames stay late

static func blob(r: float, a := 0.42) -> MeshInstance3D:
	var q := PlaneMesh.new(); q.size = Vector2(r * 2, r * 2); var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var g := GradientTexture2D.new(); g.width = 64; g.height = 64; g.fill = GradientTexture2D.FILL_RADIAL; g.fill_from = Vector2(0.5, 0.5); g.fill_to = Vector2(1.0, 0.5); var gr := Gradient.new(); gr.set_color(0, Color(0.05, 0.04, 0.10, a)); gr.set_color(1, Color(0.05, 0.04, 0.10, 0)); g.gradient = gr
	m.albedo_texture = g; var i := MeshInstance3D.new(); i.mesh = q; i.material_override = m; i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; return i

## The way to the ring in front of the man with the ball (CR-222). In defence: where to stand; it fills when the player stands in it. With the ball: it fills in red while somebody stands in his way.
var fan_a := 0.0; var fan_s := 0.0; var fan_of := -1
func _fan(sim: MatchSim, dt: float) -> void:
	var me := run.human; var show := me >= 0 and sim.phase == MatchSim.Phase.LIVE and sim.owner >= 0 and sim.cleared and not sim.practice and racks == null and party == null and cine.is_empty() and orbit < 0.0
	if show:
		var h := sim.players[sim.owner]; var mine := h.team == sim.players[me].team; show = not h.air and h.pos.length() > 1.4 and h.pos.length() < 9.0 and (h.id == me if mine else sim.matchup(sim.players[me]) == h or sim.players[me].pos.distance_to(h.pos) < 3.0)
		if show:
			if fan_of != h.id: fan_of = h.id; fan_a = 0.0; fan_s = 0.0
			fan_s = lerpf(fan_s, Guard.best(sim, h) if mine else Guard.fan(h, sim.players[me]) if Guard.fit(sim.players[me]) else 0.0, 1.0 - exp(-dt * 14.0))
	fan_a = move_toward(fan_a, 1.0 if show else 0.0, dt * 6.0); if fan_a <= 0.0 or fan_of < 0: return
	var q := sim.players[fan_of]; var own := q.team == sim.players[me].team; var at := chars[fan_of].position; var to := Court.HOOP - Vector2(at.x, at.z)
	var now_: bool = not own and fan_s > 0.5 and q.act in [PlayerSim.Act.SHOT, PlayerSim.Act.PUMP, PlayerSim.Act.LAYUP]          # he brings the ball up: gold says that a jump would meet it, and a fake looks the same
	marks.put(FbMarks.K.FAN, at, Guard.FAR, Color(Kit.RED if own else Kit.GOLD if now_ else FbMarks.TEAM_COL[0], fan_a * (fan_s if own else 1.0)), atan2(to.x, to.y), Guard.HALF, fan_s)
## Where a ball off the ring comes down (CR-237): a ring that closes as it falls, gold when a jump from where he stands would meet it.
var fall_a := 0.0; var fall_at := Vector2.ZERO
func _falls(sim: MatchSim, dt: float) -> void:
	var me := run.human; var show := me >= 0 and sim.phase == MatchSim.Phase.LIVE and sim.owner < 0 and sim.bstate == MatchSim.B.REBOUND and not HoopEase.low(sim) and not sim.practice and racks == null and party == null and cine.is_empty() and orbit < 0.0 and run.ai != null
	if show: fall_at = run.ai.land if fall_a <= 0.0 else fall_at.lerp(run.ai.land, 1.0 - exp(-dt * 16.0))
	fall_a = move_toward(fall_a, 1.0 if show else 0.0, dt * 8.0); if fall_a <= 0.0: return
	var far := clampf((sim.ball.pos.y - 1.6) / 2.6, 0.0, 1.0); var now_ := show and sim.players[me].pos.distance_to(fall_at) < 1.15
	marks.put(FbMarks.K.LAND, Vector3(fall_at.x, 0.0, fall_at.y), 0.62, Color(Kit.GOLD if now_ else Color.WHITE, 0.9 * fall_a), 0.0, 0.0, far)
## Who has a ring under him: the team-mates of the human player, while the match is seen from its own camera (CR-076).
func ringed() -> Array[int]:
	var r: Array[int] = []
	if run.human >= 0 and focus < 0 and orbit < 0.0:
		for p in run.sim.players: if p.id != run.human and p.team == run.sim.players[run.human].team: r.append(p.id)
	return r
func setup(r: MatchRunner) -> void:
	run = r
	add_child(marks); add_child(hoop); add_child(fx); add_child(ghosts); show_ult.fx = fx
	for p in r.sim.players:
		var c := CharModel.new().build(p.data.id, true, boots); add_child(c); chars.append(c); anims.append(Animator.new(c)); lods.append(FbLod.new(c)); c.rim(Stage.COURTS[Stage.now].rim, 0.75)
		var b := blob(0.42); add_child(b); rings.append(b)
	CharModel.dress_teams(chars, r.sim.players, r.human)
	var s := SphereMesh.new(); s.radius = Court.R; s.height = Court.R * 2; s.radial_segments = 24; s.rings = 12; ball.mesh = s
	_ball_look(); add_child(ball)
	ball_shadow = blob(0.20, 0.55); add_child(ball_shadow)
	if r.sim.contest: racks = RackView.new(); add_child(racks); racks.setup(r, ball)
	cam.fov = FOV; cam.near = 0.1; cam.far = 160; add_child(cam); cam.current = true
	_close_up(); _warm(); auto.chars = chars; add_child(auto); auto.extras.call_deferred()
	run.happened.connect(_event)

## The ball has its true size from everywhere (CR-145; it was drawn up to 1.22 times as big with a pale line outside, and looked bigger than a head). It is found by its colour, a dark line like that of the people, and a disc where a body hides it.
func _ball_look() -> void:
	var m := ShaderMaterial.new(); m.shader = preload("res://shaders/ball.gdshader"); var dark := ShaderMaterial.new(); dark.shader = preload("res://fb/view/fb_ball_line.gdshader")
	m.next_pass = dark; ball.material_override = m
	var t := ShaderMaterial.new(); t.shader = preload("res://fb/view/fb_ball_through.gdshader"); t.render_priority = 2; t.set_shader_parameter("gap", 0.22); var q := QuadMesh.new(); q.size = Vector2(0.5, 0.5); ball_through.mesh = q; ball_through.material_override = t; ball_through.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; ball.add_child(ball_through)
	t.set_shader_parameter("from_to", Vector2(5.5, 10.0)); t.set_shader_parameter("radius", Court.R)          # not in close pictures
	t.set_shader_parameter("edge", Color("fff3d6")); t.set_shader_parameter("inside", 0.80); t.set_shader_parameter("fill", Color("db4d12").lightened(0.12))
## Can anything stand between the camera and the ball? Only then the disc is drawn at all.
func _behind(b: Vector3) -> bool:
	if b.z < Court.BOARD_Z + 0.5: return true
	var from := Vector2(cam.position.x, cam.position.z); var way := Vector2(b.x, b.z) - from; var l := maxf(way.length(), 0.01); way /= l
	for c in chars:
		var d := Vector2(c.position.x, c.position.z) - from; var k := d.dot(way)
		if k > 0.0 and k < l + 0.05 and absf(way.cross(d)) < 0.75: return true
	return false
func ball_skin(id: String) -> void:
	for b: Dictionary in Career.BALLS: if b.id == id: var m: ShaderMaterial = ball.material_override; m.set_shader_parameter("base", Color(b.a)); m.set_shader_parameter("line", Color(b.b)); ball_through.material_override.set_shader_parameter("fill", Color(b.a).lightened(0.12)); if racks: racks.wear(Color(b.a), Color(b.b))

func _event(e: Dictionary) -> void:
	if e.type == "ULT": fx.lens = chars[e.who].rotation.y + FACE_SIDE
	fx.event(e, run.sim); show_ult.event(e, run.sim)
	if e.has("contest"):                                      # one ball a second: the net and the light, and more only for gold
		hoop.light(Kit.GOLD if e.gold else Kit.TEAL); hoop.splash("swish" if e.swish else "rim"); chars[0].expression(1); if e.gold: lean_in(0.35)
		return
	match e.type:
		"RACK": racks.hand(e.gold); path.off = Vector3.ZERO; ball_off = Vector3.ZERO
		"RIM", "BOARD": hoop.hit(e.get("v", 1.0), e.type == "BOARD")
		"DUNK": _shine(e.who, Fx.tint(Kit.GOLD, run.sim.players[e.who].team == 0), 0.9); hoop.pull(1.0); hoop.splash("dunk", Vector3(0, 0, 1)); shake = 0.24; lean_in(1.0); run.hold = maxi(run.hold, 4)
		"ULT": focus = e.who; run.hold = 40 if run.human == e.who else 26; shake = 0.20 if e.kind == "quake" else 0.05; chars[e.who].expression(1)
		"ART": _shine(e.who, Kit.GOLD if run.sim.players[e.who].team == 0 else Kit.RED, 0.55); run.hold = maxi(run.hold, 2)          # a skill goes off (CR-141)
		"ANKLES": _shine(e.who, Fx.tint(Kit.GOLD, run.sim.players[e.who].team == 0), 0.8); shake = maxf(shake, 0.05)
		"BLOCK": _shine(e.who, Kit.TEAM[run.sim.players[e.who].team], 0.45); shake = maxf(shake, 0.18 if e.get("st", "") == "pin" else 0.12); run.hold = maxi(run.hold, 4)
		"CATCH": if e.get("st", "") == "oop": lean_in(0.7); run.hold = maxi(run.hold, 3)          # a breath before the slam
		"FOUL", "CHARGE": _shine(e.who, Kit.RED, 0.8); shake = maxf(shake, 0.10); run.hold = maxi(run.hold, 5); chars[e.who].expression(2)
		"STOPPED": _shine(e.who, Kit.TEAM[run.sim.players[e.who].team], 0.35); shake = maxf(shake, 0.06); run.hold = maxi(run.hold, 2)
		"STEAL": _shine(e.who, Kit.TEAM[run.sim.players[e.who].team], 0.35); shake = maxf(shake, 0.04); run.hold = maxi(run.hold, 2)
		"NET": hoop.splash("layup")
		"BASKET":
			fives.basket(e); var team: int = e.team; last_by = e.who if Replay.decisive(e, run.sim) else -1; hoop.light(Kit.TEAL if team == 0 else Kit.RED)
			if e.get("tend", false): anims[e.who].rejoice()          # it counts, but it is still in the air: the net moves when the ball comes (NET)
			elif not e.has("loose"):
				var v := run.sim.ball.vel; var lay: bool = e.kind == PlayerSim.Act.LAYUP; hoop.splash("layup" if lay else (("three" if Hype.is_three(e) else "swish") if e.swish else "rim"), Vector3(v.x, 0, v.z) * 0.35)
				lean_in(0.4 if lay else 0.6); show_close("dunk" if e.kind == PlayerSim.Act.DUNK else "layup" if lay else (("three" if Hype.is_three(e) else "swish") if e.swish else "rim"), e.who); anims[e.who].rejoice()
			else: hoop.splash("rim")
			for i in chars.size():
				chars[i].expression(1 if run.sim.players[i].team == team else 2)
		"CHECK", "LIVE": for c in chars: c.expression(0)
		"GAME_OVER": orbit_in = maxf(orbit_in, 0.0); for i in chars.size(): chars[i].expression(1 if run.sim.players[i].team == e.winner else 2)
		"SHOT": chars[e.who].expression(1)

## Who does something great is lit in the colour of his side for a moment, who runs his signature move as long as it lasts (CR-140).
var fives := Fives.new()                     # two of the same side slap hands after their basket (CR-201)
var lit := {}                                # player -> [colour, seconds left]
var shines: Array[Color] = []                # what he was told last
func _shine(id: int, c: Color, secs: float) -> void: if fx.on and id >= 0: lit[id] = [c, secs]
func _lights(sim: MatchSim, dt: float) -> void:
	if shines.size() != chars.size(): shines.resize(chars.size()); shines.fill(Color.TRANSPARENT)
	for i in chars.size():
		var p: PlayerSim = sim.players[i]; var c := Color.TRANSPARENT
		if lit.has(i): lit[i][1] -= dt; c = lit[i][0]; if lit[i][1] <= 0.0: lit.erase(i); c = Color.TRANSPARENT
		if p.ult > 0 and fx.on: c = Fx.tint(Fx.ULT_COL[Ult.kind(p)], p.team == 0)
		elif sim.fire[p.team] > 0 and fx.on and c == Color.TRANSPARENT: c = Fx.tint(Kit.ORANGE, p.team == 0)
		if c == shines[i]: continue
		shines[i] = c; var plain := c == Color.TRANSPARENT; chars[i].rim(Stage.COURTS[Stage.now].rim if plain else c, 0.75 if plain else 1.9)

## Who is far from the ball and only runs or stands is worked out in every second picture (CR-082, as in football since CR-078). Never the player's man, who has the ball or who gets it. Men who may wait take turns, so that every picture has as much to do as the next.
var halves := true                           # tests: false works everybody out in every picture
var calm: Array[bool] = [false, false, false, false, false, false]
var due: Array[bool] = [false, false, false, false, false, false]
const FAR_BALL := 2.5; const SLOW := 0.0255          # m, s: under 40 pictures a second a pose in two would be too few
func _who_waits(sim: MatchSim, bp: Vector3, dt: float) -> void:
	var play := halves and sim.phase == MatchSim.Phase.LIVE and run.hold <= 0 and dt > 0.0 and dt <= SLOW and orbit < 0.0 and focus < 0 and cine.is_empty() and racks == null; var last := 0; var now_ := 0; var to := sim.receiver()
	for i in chars.size():
		var p := sim.players[i]; var more := 0.0 if calm[i] else 0.5; last += int(anims[i].skipped)
		calm[i] = play and i != run.human and i != sim.owner and i != to and p.act == PlayerSim.Act.NONE and not p.air and p.ult <= 0 and Vector2(p.pos.x - bp.x, p.pos.y - bp.z).length() > FAR_BALL + more
		due[i] = calm[i] and anims[i].since_skip == 1; now_ += int(due[i])
	for i in chars.size():
		if calm[i] and not due[i] and not anims[i].skipped and anims[i].behind >= 0.75 and now_ <= last: due[i] = true; now_ += 1
## Drawn once while the match stands (CR-095): everybody and the camera are where the match begins.
func first_picture() -> void: _process(1.0 / 60.0); _camera(run.ball_at(1.0), 3.0)
func _process(dt: float) -> void:
	if run == null or run.before.is_empty(): return
	var a := run.alpha(); var sim := run.sim
	var bp := run.ball_at(a); var off := Vector3.ZERO
	if sim.owner >= 0 and sim.bstate != MatchSim.B.DRIBBLE:          # a ball on its way to the chest goes round it, not into it
		var gone := run.pos_of(sim.owner, a) - chars[sim.owner].position; off = (anims[sim.owner].joints.beside(bp - gone) + gone - bp).limit_length(0.26)
	ball_off = ball_off.lerp(off, 1.0 - exp(-dt * (90.0 if off.length() > ball_off.length() else 14.0))); bp += ball_off
	if sim.owner < 0 or sim.bstate != MatchSim.B.DRIBBLE and not sim.players[sim.owner].act in Animator.FINISH: bp += path.step(bp, (run.ball_now - run.ball_before) / Court.TICK, anims, sim.players, sim.owner, sim.receiver(), dt)
	else: path.off = path.off.move_toward(Vector3.ZERO, BallPath.HELD * dt); bp += path.off
	var need := Vector3.ZERO          # his own chest has the last word: a man who stands close moves the ball aside, never into the one who holds it (KI-91)
	if sim.owner >= 0 and sim.bstate != MatchSim.B.DRIBBLE: var gone := run.pos_of(sim.owner, a) - chars[sim.owner].position; need = (anims[sim.owner].joints.beside(bp - gone) + gone - bp).limit_length(0.14)
	tuck = tuck.lerp(need, 1.0 - exp(-dt * (90.0 if need.length() > tuck.length() else 14.0))); bp += tuck          # out at once, back slowly: the arms go with the ball
	_who_waits(sim, bp, dt)
	if party == null and run.hold <= 0: fives.step(sim, run, anims, a, dt)
	if party: party.step(self, dt)
	for i in chars.size():
		if party and i in party.men: continue
		var p := sim.players[i]; var at := run.pos_of(i, a); var f := run.face_of(i, a); var an := anims[i]
		chars[i].position = at; chars[i].rotation.y = f
		if calm[i] or an.behind > 0.0 or an.newer.size():
			an.late(at, p.air, dt, calm[i], due[i], func(d: float) -> void: an.update(sim, p, at, f, bp, a, d))
			if an.skipped: an.weigh_only(sim, p, f, dt)
			at = chars[i].position          # the ring is under him where he is drawn
		else: an.update(sim, p, at, f, bp, a, dt)
		rings[i].position = Vector3(at.x, 0.012, at.z); rings[i].scale = Vector3.ONE * clampf(1.0 - at.y * 0.45, 0.4, 1.0)
	if party == null: Animator.make_room(anims, sim.players, dt)
	marks.begin()
	for i in ringed(): marks.put(FbMarks.K.TEAM, chars[i].position, 0.48, Color(FbMarks.TEAM_COL[0], 0.85 * rings[i].scale.x), 0.0, 0.0, FbMarks.EDGE[0])
	_fan(sim, dt); _falls(sim, dt)
	marks.end()
	ball.position = bp
	if party == null: ball_through.visible = warming > 0 or racks != null or _behind(bp)          # while the picture is still covered everything is drawn once
	var v := sim.ball.vel; var w := sim.ball.rot
	if sim.owner < 0:
		if w.length() > 0.1: ball_rot = (Basis(w.normalized(), minf(w.length(), 45.0) * dt) * ball_rot).orthonormalized()
	elif sim.bstate == MatchSim.B.DRIBBLE: ball_rot = (Basis(Vector3(cos(sim.players[sim.owner].face), 0, -sin(sim.players[sim.owner].face)), 6.0 * dt) * ball_rot).orthonormalized()
	ball.basis = ball_rot
	ball_shadow.position = Vector3(bp.x, 0.014, bp.z); ball_shadow.scale = Vector3.ONE * clampf(1.25 - bp.y * 0.22, 0.45, 1.2)
	var near := [bp, v if sim.owner < 0 else Vector3.ZERO]; if racks: near = racks.step(a, dt, bp, near[1]); ball_shadow.visible = ball.visible
	hoop.step(near[0], near[1], dt); hoop.show_time(sim.shot_clock, sim.use_shot_clock, sim.clock, dt)
	aura_t += dt; close_t += dt; _close_step(dt)
	_camera(bp, dt); warming -= 1
	if warming == 6 and close_who < 0: close_who = 0; close_k = "warm"; close_t = 0.0; _to_man(); _close_step(0.0)          # a man is drawn there once as well, unseen
	elif warming == 1 and close_k == "warm": _leave(); _net_shot(); close_t = 9.0; close_k = ""
	for i in lods.size(): lods[i].step(2.5 if i == close_who and close_man() else cam.position.distance_to(chars[i].position + Vector3.UP))          # after the warming, so that the close-up has the full body from its first picture
	if close_t > CLOSE_LEN and warming <= 0 and close.render_target_update_mode != SubViewport.UPDATE_DISABLED: close.render_target_update_mode = SubViewport.UPDATE_DISABLED
	if aura_t > 0.035:
		aura_t = 0.0
		for p in sim.players:
			if p.ult > 0: fx.aura(chars[p.id].position, Ult.kind(p), p.team == 0)
			elif sim.fire[p.team] > 0 and fx.on: fx.flame(chars[p.id].position, p.team == 0)
		if run.human >= 0 and close_who < 0 and focus < 0:          # the edge of the picture burns for one's own side only
			var h: PlayerSim = sim.players[run.human]
			if h.ult > 0: fx.edge.burn(Fx.ULT_COL[Ult.kind(h)])
			elif sim.fire[h.team] > 0: fx.edge.burn(Kit.ORANGE)
	_lights(sim, dt)
	ghosts.on = fx.on; ghosts.follow(sim, chars, dt); ghosts.step(dt); show_ult.close = focus; show_ult.step(sim, chars, bp, dt)
	fx.bodies(sim, chars, dt); fx.step(bp, cam, dt); fx.wear(chars, cam, dt)

## How much further back the camera has to go to have the floor at `z` in the picture. Going back flattens the view (the point it looks at follows by 0.55), so the answer is worked out again until it holds (CR-029 C1).
static func feet_back(z: float, want: Vector3, lk: Vector3) -> float:
	var d := 0.0
	for _i in 4: d = maxf(d, z + want.y / tan(minf(atan((want.y - lk.y) / maxf(want.z - lk.z + d * 0.45, 1.0)) + deg_to_rad(FOV * 0.5), 1.4)) - want.z)
	return d
## The picture of a player (CR-087 FS-03): as near as it can be with everything he needs in it. Below: the shoes of whoever counts. Above: the top of the board, just under the score, and the ball in the air. What is left over goes to the floor, not to the houses.
## Gives {where the camera stands in x and z, how far down it looks}. must: they never leave it. mates: they stay in it as long as that costs less than room_ metres. The camera steps aside before it steps back.
const CAM_EYE := 3.6; const CAM_NEAR := 6.6; const CAM_ROOM := 3.2; const CAM_TOP := 0.135; const CAM_LOW := 0.965; const CAM_SIDE := 0.76; const CAM_PACE := 4.4
static func frame(x: float, me: Vector3, must: Array[Vector3], mates: Array[Vector3], ball_: Vector3, asp: float, side := 0.0, room_ := CAM_ROOM) -> Vector3:
	var t := tan(deg_to_rad(FOV * 0.5)); var k := t * asp; var z := me.z + CAM_NEAR * clampf(1.9 / asp, 0.95, 1.2); var hard := Vector2(-INF, INF); var soft := hard
	for q in must: hard = Vector2(maxf(hard.x, q.x + k * CAM_SIDE * q.z), minf(hard.y, q.x - k * CAM_SIDE * q.z))
	soft = Vector2(hard.x, hard.y); for q in mates: soft = Vector2(maxf(soft.x, q.x + k * CAM_SIDE * (q.z + 0.5)), minf(soft.y, q.x - k * CAM_SIDE * (q.z + 0.5)))
	z = maxf(z, (hard.x - hard.y) / (2.0 * k * CAM_SIDE)); var fit := Vector2.ZERO
	fit = _tilt(z, must, ball_, t)
	if fit.x > fit.y:          # both cannot be seen from here: back, just as far as it takes
		var a := z; var b := z + 8.0
		for i in 8:
			z = (a + b) * 0.5; fit = _tilt(z, must, ball_, t)
			if fit.x > fit.y: a = z
			else: b = z
		z = b; fit = _tilt(z, must, ball_, t)
	var far := maxf(z, (soft.x - soft.y) / (2.0 * k * CAM_SIDE)); var under := atan(0.93 * t)
	for q in mates: far = maxf(far, q.z + (CAM_EYE - 1.0) / tan(maxf(fit.y + under, 0.3)))
	if far > z: z = minf(far, z + room_); fit = _tilt(z, must, ball_, t)
	var w := k * CAM_SIDE * z; x = clampf(x, minf(soft.x - w, soft.y + w), maxf(soft.x - w, soft.y + w)); x = clampf(x, hard.x - w, maxf(hard.x - w, hard.y + w))
	if side != 0.0:          # the ball and the own man, as far as he is above the knees, beside the thumbs: aside so that none of them is covered (CR-029 C1, CR-107, CR-119), and back when they are at both sides
		var from := z
		for i in 8:
			var room := _clear_of_thumbs(z, lerpf(fit.x, maxf(fit.x, fit.y), 0.85), me, ball_, side, k, t)
			if room.x <= room.y or z >= from + CAM_BACK: x = clampf(x, minf(room.x, room.y), maxf(room.x, room.y)) if room.x <= room.y else (room.x + room.y) * 0.5; break
			z = minf(z + (room.x - room.y) / (k * 1.3) + 0.02, from + CAM_BACK); fit = _tilt(z, must, ball_, t)
	var down := lerpf(fit.x, fit.y, 0.85); for q in mates: if z - q.z > 1.0: down = maxf(down, atan2(CAM_EYE - 1.0, z - q.z) - under)          # at least from the chest up
	return Vector3(x, z, clampf(down, fit.x, maxf(fit.x, fit.y)))
## From where to where the camera may stand in x, so that no thumb covers the ball or the own man (CR-119). The buttons take more of the picture the lower it is; the stick is smaller, and only low.
const CAM_BACK := 4.0
static func _clear_of_thumbs(z: float, down: float, me: Vector3, ball_: Vector3, side: float, k: float, t: float) -> Vector2:
	var out := Vector2(-INF, INF)
	for q: Vector3 in [ball_, me + Vector3.UP * 1.1, me + Vector3.UP * 1.65, me]:
		var d := maxf(z - q.z, 0.5); var v := tan(clampf(down - atan2(CAM_EYE - q.y, d), -1.2, 1.2)) / t; var b := 0.92; var l := 0.92          # v: -1 the lower edge of the picture, 1 the upper one
		if q == me: b = 0.86; l = 0.86          # his shoes: only in the picture
		elif q == ball_: var low := 1.0 - smoothstep(0.08, 0.31, v); b = lerpf(0.92, 0.50, low); l = lerpf(0.92, 0.60, low)
		else: b = lerpf(lerpf(0.86, 0.70, 1.0 - smoothstep(0.22, 0.34, v)), 0.52, 1.0 - smoothstep(-0.20, -0.08, v)); l = lerpf(0.86, 0.68, 1.0 - smoothstep(-0.28, -0.16, v))
		out = Vector2(maxf(out.x, q.x - (b if side > 0.0 else l) * k * d), minf(out.y, q.x + (l if side > 0.0 else b) * k * d))
	return out
## The least and the most the camera may look down from there.
static func _tilt(z: float, must: Array[Vector3], ball_: Vector3, t: float) -> Vector2:
	var low := 0.0
	for q in must: low = maxf(low, atan2(CAM_EYE, maxf(z - q.z - 0.35, 0.5)))
	var most := atan2(CAM_EYE - Court.BOARD_Y1, z - Court.BOARD_Z) + atan((1.0 - 2.0 * CAM_TOP) * t); most = minf(most, atan2(CAM_EYE - ball_.y - 0.2, maxf(z - ball_.z, 1.0)) + atan(0.94 * t))
	return Vector2(low - atan((2.0 * CAM_LOW - 1.0) * t), most)
func _camera(bp: Vector3, dt: float) -> void:
	var sim := run.sim
	shake *= exp(-dt * 6.0); if run.hold <= 0: punch_t += dt
	if run.hold <= 0: focus = -1
	for i in chars.size(): chars[i].visible = (focus < 0 or i == focus or not cine.is_empty()) and (party == null or party.seen(self, i))          # nobody stands in front of the face
	var lean := punch * smoothstep(-0.02, 0.10, punch_t) * (1.0 - smoothstep(0.62, 1.05, punch_t)) * clampf(shake_scale, 0.0, 1.0) if cine.is_empty() and orbit < 0.0 else 0.0
	cam.fov = lerpf(cam.fov, FOV - 18.0 * lean, 1.0 - exp(-dt * 30.0))
	if orbit_in >= 0.0: orbit_in -= dt; if orbit_in < 0.0: orbit = 0.0; if parties and not sim.contest and sim.phase == MatchSim.Phase.OVER: party = Party.new(); add_child(party); party.begin(self, Party.hero(sim, last_by)); ball_through.visible = false          # nobody looks for the ball now: it would lie over the men
	if not cine.is_empty():                                  # low replay camera that swings around the play
		cine_t += dt; var line := Replay.camera(chars[cine.who].position, bp, cine.get("side", [0.95 if int(cine.tick) % 2 else -0.95, 0.0])[0], cine_t, cine.get("side", [0.0, 0.0])[1]); var at: Vector3 = line[0]; var lk: Vector3 = line[1]
		if cine_t <= dt * 1.5: cam_pos = at; cam_look = lk
		cam_pos = cam_pos.lerp(at, 1.0 - exp(-dt * 4.0)); cam_look = cam_look.lerp(lk, 1.0 - exp(-dt * 7.0))
	elif party: orbit += dt; var z := cam.get_viewport().get_visible_rect().size if cam.is_inside_tree() else Vector2(1280, 720); var e := party.eye(z.x / maxf(z.y, 1.0)); cam_pos = e[0]; cam_look = e[1]; cam.fov = FOV
	elif orbit >= 0.0:
		orbit += dt
		var c := Vector3.ZERO; var k := 0
		for i in chars.size(): if sim.players[i].team == sim.winner: c += chars[i].position; k += 1
		c /= maxf(k, 1); var an := 0.35 * sin(orbit * 0.25)
		cam_pos = cam_pos.lerp(c + Vector3(sin(an) * 5.6, 1.7, cos(an) * 5.6), 1.0 - exp(-dt * 2.0)); cam_look = cam_look.lerp(c + Vector3(0, 1.25, 0), 1.0 - exp(-dt * 3.0))
	else:
		if racks and sim.owner != 0: bp = chars[0].position + Vector3(0, 1.2, 0)          # five balls roll about: the picture stays with the shooter
		var me := Vector3(bp.x, 0, bp.z)
		if run.human >= 0: me = chars[run.human].position
		var fx_ := me.x * 0.60 + bp.x * 0.30; var fz := me.z * 0.45 + bp.z * 0.35
		var ps := cam.get_viewport().get_visible_rect().size if cam.is_inside_tree() else Vector2(1280, 720); var asp := ps.x / maxf(ps.y, 1.0)
		var back := 8.6 * clampf(1.9 / asp, 0.92, 1.9)
		var want := Vector3(fx_ * 0.70, 4.6, fz * 0.80 + back + 0.95); var lk := Vector3(fx_ * 0.84, 1.40, fz * 0.62 - 0.4)
		if run.human >= 0 and not racks:
			want = Vector3(me.x * 0.52 + bp.x * 0.20, CAM_EYE, me.z + CAM_NEAR); lk = Vector3(me.x * 0.58 + bp.x * 0.24, 0, 0)
		if run.human >= 0:                                     # neither my shoes nor the man with the ball leave the picture
			var wide_ := tan(deg_to_rad(FOV * 0.5)) * asp; var past := (bp.x - want.x) * thumb / maxf((want.z - bp.z) * wide_, 0.1) - 0.34          # the ball low on the side of the buttons: the camera steps over so that no thumb covers it (CR-029 C1)
			if racks and past > 0.0 and bp.z > lk.z - 1.0: var by := minf(past * (want.z - bp.z) * wide_, 3.4) * thumb; want.x += by; lk.x += by
			var seen: Array[Vector3] = [me]; seen.append(Vector3(clampf(bp.x, -8.0, 8.0), 0, minf(bp.z, 11.0))); if sim.owner >= 0: seen.append(chars[sim.owner].position)          # he stands behind the ball he bounces
			var next := sim.receiver() if sim.owner < 0 else -1; if next >= 0: seen.append(chars[next].position)          # a pass on its way: the picture is ready for him before he has it (CR-087)
			if not racks:
				var mates: Array[Vector3] = []
				for i in chars.size(): if not sim.free and i != run.human and sim.players[i].team == sim.offense: mates.append(chars[i].position)          # whom the ball can go to: my own side in attack, theirs when I defend (CR-208)
				var f := frame(want.x, me, seen, mates, bp, asp, thumb, CAM_ROOM if sim.offense == sim.players[run.human].team else CAM_ROOM + 1.0 + 1.2 * clampf((1.75 - asp) / 0.4, 0.0, 1.0)); lk = Vector3(f.x + (lk.x - want.x) * 0.5, CAM_EYE - sin(f.z) * 10.0, f.y - cos(f.z) * 10.0); want = Vector3(f.x, CAM_EYE, f.y)
			else:                                          # a shooting contest: he and his five balls, as before
				for q in seen: want.z = maxf(want.z, q.z + absf(q.x - want.x) / (tan(deg_to_rad(FOV * 0.5)) * asp * 0.74))
				var more := feet_back(maxf(me.z, maxf(seen[1].z, seen[-1].z)) + 0.75, want, lk); lk.z += more * 0.55; want.z += more
		var was := cam_pos.z; cam_pos = cam_pos.lerp(want, 1.0 - exp(-dt * CAM_PACE)); cam_look = cam_look.lerp(lk, 1.0 - exp(-dt * (CAM_PACE + 0.8))); if want.z > was: cam_pos.z = lerpf(was, want.z, 1.0 - exp(-dt * 6.5))          # quicker back than forward: feet first
	if focus >= 0 and cine.is_empty():                       # cut to the face, low and close; the match camera has not moved
		var w := chars[focus]; var f := w.rotation.y + FACE_SIDE; var c := w.skel.global_transform * w.skel.get_bone_global_pose(w.skel.find_bone("head")).origin; cam.fov = 30.0
		cam.transform = Transform3D(Basis.IDENTITY, c + Vector3(sin(f) * 1.95, -0.16, cos(f) * 1.95)).looking_at(c + Vector3(0, -0.10, 0)); return          # the face above the banner with the name of the move, the ball behind it
	var j := Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * shake * shake_scale * 0.35
	cam.transform = Transform3D(Basis.IDENTITY, cam_pos + j).looking_at(cam_look.lerp(Vector3(0, 2.75, 0), 0.80 * lean) + j)
