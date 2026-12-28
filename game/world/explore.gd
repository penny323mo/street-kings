class_name Explore
extends Node3D
## Free roam: one character walks through the street of a place, plays with the ball that lies on the court, talks to the neighbours, and accepts a game from the three who wait at the court or in the football cage.
## Use: add_child(e); e.setup(who, place, spawn, journey); then e.play.connect(...), e.map.connect(...). Everything hangs under this node; free it when a signal has come.
## state() and restore() put him back where he stood; setup() without a spawn does it from journey.street, and both signals have written that before they come.
## Tap Seac is a street of its own (StreetScene); every other ground is the place of its match with a few things added (GroundScene, assets/world/grounds.json). By bus: ride() -> map in "choose a stop" mode -> WorldMap.explore -> setup() with came = "bus".
## One MatchSim serves both: strolling I steer his body myself and keep it out of the walls, with the ball the free court of the basketball game takes over unchanged.
signal play(cfg: Dictionary)
signal map
const BODY := 0.30                         # half his width against walls
const EDGE := Rect2(-8.6, -2.4, 17.2, 13.4)          # where the free court holds a player (MatchSim._separate)
const HINT := 7.0
const WAYS := ["walk", "look"]             # what a thumb is shown until he has done it, kept with the lessons of the match (CR-218)
const ARRIVE := 5.2                       # seconds the plate with the name of the place is there
const NEAR := 5.4                          # so close the three are looked at
const CALL := [2.0, 7.5, 18.0]             # seconds: he has come and nobody has spoken yet, how long they call, when they try again with somebody who has never played
const LINE := 6.5                          # m from him: so close they have a dark patch under their feet
const INK := 8.6                           # m from the camera: further off the ink round a figure is thinner than a pixel, and it costs as much as the figure
const TINY := 26.0
var who := "lok"
var place := "tapseac"
var d := {}
var stage: Stage
var run: MatchRunner
var view: StreetView
var street: Street
var scene: StreetScene
var input := PlayerInput.new()
var touch := TouchControls.new()
var pad := WalkPad.new()
var ui := CanvasLayer.new()
var over := Control.new()
var sheet: Control                         # the question of the three, null when nobody asks
var hoop_casts: Array = []                 # what of the hoop throws a shadow; from far away nothing does
var hoop_shade := true
var hoop_far: MeshInstance3D               # the same in one piece
var hoop_parts: Array = []                 # what it stands for
const HOOP := 26.0                         # m from the camera
var gangs: Array = []                      # who waits for a game: {sport, offer: the match they propose, sim, men: [{model, anim, p, home, late}], fine}
var caller := {}                           # the gang that calls him over now
var call_t := 0.0                          # seconds of this call, or since the last one
var calls := 0
var asked := {}                            # the gang that asks him now
var talking := ""                          # the neighbour he talks to
var chats := {}                            # who -> how many times he has been spoken to, so that nobody says the same twice running
var with_ball := false
var chute: Chute                           # the slide of this place, null where there is none
var thin := Thin.new()                     # whoever stands right before the lens is not drawn
var peep := Peep.new()                     # and what covers him has a hole
var kings: Array = []                      # the king of the ground, one for each sport, like a gang of one; none where he is one of today's three
static var came := ""                      # how he gets here, "bus": told by the map, read once by the next setup()
var fade := 0.0                            # the picture comes up after a ride
var hoops := true                          # a basketball court; on a football ground there is neither hoop nor basketball
var going := false                         # on his way to the ball he asked for
var away_t := 0                            # ticks since he last had to do with it
var out_t := 0                             # ticks he has been pushing out of the court
var put := false                           # he wants to put it down as soon as his hands are free
var held_a := false
var photo := StreetPhoto.new()             # he has his picture taken (CR-137)
var snap: ModeButton                       # the small button for it, beside the one of the map
var clock := 0.0
var hint_t := 0.0
var lods: Array = []                       # [FbLod, model]: the lighter bodies of the football view (game/fb/view), when they are there
const LOD := "res://fb/view/fb_lod.gd"
var device := "":                          # keys, pad or touch: what he used last. "" = nothing yet, and nothing is explained
	set(v): if v != device: device = v; hint_t = 0.0

static func ready_for(place_: String) -> bool: return Street.has(place_)
func setup(who_: String, place_: String, spawn := "", progress := {}) -> Explore:
	who = who_; place = place_ if Street.has(place_) else "tapseac"; d = progress; d.merge(Journey.mend(progress, who_)); d.who = who_; street = Street.new(place)
	hoops = "basketball" in Places.ready(place); stage = Stage.new().build(Places.by_id(place).court) if hoops else FbStage.new().build(Places.by_id(place).pitch); add_child(stage); process_priority = 20
	scene = (StreetScene.new() if Street.PLAN.has(place) else GroundScene.new()).build(stage, place); add_child(scene); if scene is GroundScene: for q: Vector2 in GroundScene.feet(stage): street.add_round(q.x, q.y, 0.26)
	chute = Chute.of(street.plan)
	run = MatchRunner.new(); add_child(run); run.set_physics_process(false)
	var o := RuleSet.opts(RuleSet.make("court")); o.human = 0; run.start([Career.rated(who)], [], [1], randi(), o); var m := run.sim; var b: Array = street.plan.get("ball", [0.0, -400.0])
	m.phase = MatchSim.Phase.LIVE; m.cleared = true; m.owner = -1; m.ball.pos = Vector3(b[0], Court.R, b[1]); BallPlay.set_free(m, MatchSim.B.LOOSE, Vector3.ZERO); m.events.clear(); run.human_input = _fill
	view = StreetView.new(); view.street = street; view.boots = not hoops; add_child(view); view.setup(run); view.ball_skin(SaveGame.data.settings.ball); view.shake_scale = SaveGame.data.settings.shake; view.fx.on = SaveGame.data.settings.fx
	if not hoops: for n: Node3D in [view.hoop, view.ball, view.ball_shadow]: n.visible = false
	view.chars[0].rim(_rim(), 0.75); run.happened.connect(func(e: Dictionary) -> void: stage.event(e)); add_child(input); input.enabled = false; input.me = m.players[0]; input.assist = SaveGame.data.settings.assist; input.offset_ms = SaveGame.data.settings.offset_ms
	for c in view.get_children(): if c is MeshInstance3D and c.scale.x < 0.02: c.visible = false          # the speck that keeps the close-up picture of the matches warm
	for l: FbLod in view.lods: if l.shade != null: l.shade.mesh = _one(view.chars[0].body, l.shade.mesh)
	_far_hoop()
	hoop_casts = view.hoop.find_children("*", "MeshInstance3D", true, false).filter(func(m: MeshInstance3D) -> bool: return m.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_ON); if d.fit != "own": view.chars[0].body_mat.set_shader_parameter("kit", Journey.kit(d))          # the outfit he has earned; in a match he wears the kit of his team
	Keep.world(self); if peep.read(place): _give_way()
	thin.add([scene.people] as Array[ShaderMaterial]); thin.add(scene.skins); _crew(); _overlay(); var by := came if street.plan.spawn.has(came) else ""; came = ""; if by != "": spawn = by; fade = 1.0; d.at = place
	if scene is GroundScene: (scene as GroundScene).bring(place, by != "")
	var s: Dictionary = d.street.get(place, {}); if spawn != "" or s.is_empty() or not restore(s): var a: Array = street.plan.spawn.get(spawn, street.plan.spawn[""]); _stand(Vector2(a[0], a[1]), a[2], a[2]); if by != "" and a.size() > 3: view.show_ = wrapf(a[3], -PI, PI); view.show_in = 2.3
	if scene is GroundScene and (scene as GroundScene).bus != null and not peep.mats.is_empty(): peep.watch((scene as GroundScene).bus)
	for g: Dictionary in gangs + kings: _gang_step(g, 0.0)
	peep.skins = thin.mats; for q: Array in street.rnd: if q[3] >= 1.7 and q[3] <= 1.8: peep.folk.append(Vector2(q[0], q[1]))
	device = "touch" if DisplayServer.is_touchscreen_available() or Main.inst != null and Main.inst.input.device == "touch" else ""; if Main.inst != null: Main.inst.sound.bind(run)
	photo.e = self; add_child(photo); _draw_all_once(); return self
## What stands behind him in the first picture is not drawn, and its paint is not made before he turns round: the football in the cage of Tap Seac stopped the picture for a third of a second there. So in the first picture nothing is left out: everything is drawn once, where it stands, and the edge of the picture cuts it off.
func _draw_all_once() -> void:
	var was := {}; for n: Node in find_children("*", "GeometryInstance3D", true, false): was[n] = (n as GeometryInstance3D).extra_cull_margin; (n as GeometryInstance3D).extra_cull_margin = 16384.0
	await RenderingServer.frame_post_draw
	for n: Variant in was: if is_instance_valid(n): (n as GeometryInstance3D).extra_cull_margin = was[n]
func _give_way() -> void: peep.gather(stage); peep.gather(scene); if hoops: peep.gather(view.hoop)
func _exit_tree() -> void:
	peep.leave(); if Main.inst != null and Main.inst.sound.run == run: Main.inst.sound.run = null
func me() -> PlayerSim: return run.sim.players[0]
func _rim() -> Color: return FbStage.rim() if stage is FbStage else Stage.COURTS[Stage.now].rim

# ---------------------------------------------------------------- where he stands
func state() -> Dictionary: var p := me(); return {"x": snappedf(p.pos.x, 0.01), "z": snappedf(p.pos.y, 0.01), "face": snappedf(p.face, 0.01), "yaw": snappedf(view.yaw, 0.01)}
## Back to a spot of state(). Whatever the save file holds: if somebody cannot stand there the answer is false and nothing has changed.
func restore(s: Dictionary) -> bool:
	for k: String in ["x", "z", "face", "yaw"]: if not (s.get(k) is float or s.get(k) is int) or not is_finite(float(s[k])): return false
	var q := Vector2(s.x, s.z); if absf(q.x) > 60.0 or absf(q.y) > 60.0 or street.push(q, BODY).distance_to(q) > 0.05 or not _inside(q): return false
	_stand(q, float(s.face), float(s.yaw)); return true
func _inside(q: Vector2) -> bool: var a: Array = street.plan.area; return q.x > a[0] and q.x < a[2] and q.y > a[1] and q.y < a[3]
func _stand(q: Vector2, face: float, yaw: float) -> void: var p := me(); p.pos = q; p.was = q; p.vel = Vector2.ZERO; p.face = wrapf(face, -PI, PI); view.yaw = wrapf(yaw, -PI, PI); view.pitch = StreetView.WALK.up; view.jump(); view.fresh(); run._snap(); run._snap()
func _remember() -> void:
	photo.close()          # he leaves as he stood before it
	if chute != null and chute.phase > Chute.P.GO: chute.phase = Chute.P.NO; view.street = street; view.beside = INF; me().y = 0.0; _stand(chute.foot(), chute.face_in(), view.yaw)          # who leaves in the middle of it stands before the ladder when he comes back
	d.street[place] = state()

# ---------------------------------------------------------------- the three who wait, at the court and in the cage
func _crew() -> void:
	for sport: String in Places.ready(place):
		if not street.plan.crew.has(sport): continue
		var offer := Journey.cfg(d, place, sport); gangs.append(_gang(sport, offer, offer.away, street.plan.crew[sport])); var king: String = Places.rivals(place, sport, [who if who != MyPlayer.ID else MyPlayer.look()]).king
		gangs[-1]["crown"] = offer.away.find(king) if street.plan.has("king") else -1
		if street.plan.has("king") and not king in offer.away: kings.append(_gang(sport, Journey.cfg(d, place, sport, true), [king], [street.plan.king]))
func _gang(sport: String, offer: Dictionary, ids: Array, spots: Array) -> Dictionary:
	var g := {"sport": sport, "offer": offer, "sim": MatchSim.new(), "men": [], "fine": false, "far": 99.0}; var m: MatchSim = g.sim; m.setup(ids.map(Roster.by_id), [], 5, {"practice": true}); m.owner = -1; m.bstate = MatchSim.B.DEAD
	for i in m.players.size():
		var s: Array = spots[i]; var c := CharModel.new().build(ids[i], true, sport == "football"); c.dress(1); add_child(c)          # the kit of the other side: who waits for a game is seen from afar
		c.rim(_rim(), 0.75); var p := m.players[i]; p.pos = Vector2(s[0], s[1]); p.was = p.pos; p.vel = Vector2.ZERO; p.face = s[2]
		g.men.append({"model": c, "anim": StreetView.Walker.new(c), "p": p, "home": float(s[2]), "late": 0.0, "ink": false}); street.add_round(s[0], s[1], 0.34); _lighten(c); thin.add(Thin.body(c))
	g.blob = _patches(spots); return g
## The dark patches under the feet of the three, in one piece: they stand still.
func _patches(at: Array) -> MeshInstance3D:
	var b := MatchView.blob(0.42); var st := SurfaceTool.new(); for s: Array in at: st.append_from(b.mesh, 0, Transform3D(Basis.IDENTITY, Vector3(s[0], 0.012, s[1])))
	b.mesh = st.commit(); add_child(b); return b
## From across the square the hoop is a few pixels: what is painted alike is drawn in one piece then.
func _far_hoop() -> void:
	var by := {}; for n: MeshInstance3D in view.hoop.find_children("*", "MeshInstance3D", true, false): if n != view.hoop.net: by.get_or_add(n.material_override, []).append(n)
	for mat: Material in by:
		if by[mat].size() < 2: continue
		var st := SurfaceTool.new(); for n: MeshInstance3D in by[mat]: st.append_from(n.mesh, 0, view.hoop.global_transform.affine_inverse() * n.global_transform)
		hoop_far = MeshInstance3D.new(); hoop_far.mesh = st.commit(); hoop_far.material_override = mat; hoop_far.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; hoop_far.visible = false; view.hoop.add_child(hoop_far); hoop_parts = by[mat]; return
func gang(sport: String) -> Dictionary:
	for g: Dictionary in gangs: if g.sport == sport: return g
	return {}
## Fewer triangles for whoever is far from the camera and a coarse figure for his shadow. Football brings them; without football he is drawn as in a match and the three get their lines and shadows only close by.
func _lighten(m: CharModel) -> void:
	if not ResourceLoader.exists(LOD): return
	var l: RefCounted = (load(LOD) as GDScript).new(m); if l.light != null: lods.append([l, m, l.shade.mesh]); l.shade.mesh = _one(m.body, l.shade.mesh)
## Who waits always has the lighter body: its head has every triangle of the full one, and it is the head one looks at. At the far end of the street the figure of the shadow is enough and needs no shadow. He himself is served by MatchView.
func _light(l: RefCounted, m: CharModel, small: Mesh) -> void:
	var tiny := view.cam.position.distance_to(m.position + Vector3.UP) > TINY; l.step(99.0); (l.shade as MeshInstance3D).visible = not tiny
	if tiny: m.mesh.mesh = small
	elif m.mesh.mesh == small: m.mesh.mesh = l.light
## The figure that only the sun sees needs no surfaces of its own for skin and clothes: one is drawn in one go.
static var _shades := {}
static func _one(id: String, m: Mesh) -> Mesh:
	if _shades.has(id): return _shades[id]
	var out := m.surface_get_arrays(0); var how: int = (m as ArrayMesh).surface_get_format(0) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS
	for s in range(1, m.get_surface_count()):
		var a := m.surface_get_arrays(s); var n: int = out[Mesh.ARRAY_VERTEX].size(); var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]; for i in ix.size(): ix[i] += n
		a[Mesh.ARRAY_INDEX] = ix; for k: int in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_BONES, Mesh.ARRAY_WEIGHTS, Mesh.ARRAY_INDEX]: var to: Variant = out[k]; to.append_array(a[k]); out[k] = to
	for k in Mesh.ARRAY_MAX: if not k in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_BONES, Mesh.ARRAY_WEIGHTS, Mesh.ARRAY_INDEX]: out[k] = null
	var one := ArrayMesh.new(); one.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, out, [], {}, how); _shades[id] = one; return one
func _crew_step(dt: float) -> void:
	if not photo.shooting: thin.step(view.cam.position, view.chars[0].position)
	peep.step(dt, view.cam, view.chars[0].position, view.talk_yaw != INF or view.beside != INF or photo.on)          # no hole on a photo: its camera stands where he can be seen
	for g: Dictionary in gangs + kings: _gang_step(g, dt)
	var plain: bool = AutoQuality.rung < 3 or gangs.any(func(g: Dictionary) -> bool: return g.fine); stage.simple(plain or me().pos.y > 24.0); scene.lod.step(view.cam.position, plain); if scene.blocks != null: scene.blocks.step(view.cam.position)
	var off := view.cam.position.distance_to(view.hoop.global_position); var casts := off < 13.0          # with somebody close by the crowd at the court is the plain one
	if casts != hoop_shade: hoop_shade = casts; for m: MeshInstance3D in hoop_casts: m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if casts else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if hoop_far != null and hoop_far.visible != (off > HOOP): hoop_far.visible = off > HOOP; for m: MeshInstance3D in hoop_parts: m.visible = off <= HOOP
func _gang_step(g: Dictionary, dt: float) -> void:
	var p := me(); var men: Array = g.men; var near: float = men.reduce(func(a: float, c: Dictionary) -> float: return minf(a, p.pos.distance_to(c.p.pos)), 99.0); var eye := view.chars[0].position + Vector3(0, 1.55, 0); g.far = near
	g.fine = near < (NEAR + 0.6 if g.fine else NEAR)          # only close by they are drawn like players of a match; further off the ink line is thinner than a pixel
	var seen := near < 9.0 or view.cam.is_position_behind(men[men.size() / 2].model.position + Vector3.UP) == false          # who stands behind the camera costs nothing
	g.blob.visible = near < LINE or near > TINY - 5.0 or lods.is_empty()          # in between their shadows do alone, further off they have none
	for c: Dictionary in men:
		c.ink = view.cam.position.distance_to(c.model.position + Vector3.UP) < (INK + 0.3 if c.ink else INK); c.model.outline(AutoQuality.rung > 1 and c.ink and (g.fine or not lods.is_empty()))
		if lods.is_empty(): c.model.mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if g.fine else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in men.size():
		var c: Dictionary = men[i]; var q: PlayerSim = c.p; var to := p.pos - q.pos; var goal: float = Court.yaw(to) if near < 4.2 or is_same(g, caller) else c.home; q.face = lerp_angle(q.face, goal, 1.0 - exp(-dt * 4.0)); c.late += dt
		if dt > 0.0 and (near > 14.0 and (Engine.get_process_frames() + i) % 3 != 0 or not seen): continue          # far away nobody sees the difference
		var at := Vector3(q.pos.x, 0, q.pos.y); var other: PlayerSim = men[(i + 1) % men.size()].p; c.model.transform = Transform3D(Basis(Vector3.UP, q.face), at)
		c.anim.update(g.sim, q, at, q.face, StreetView.gaze(at, eye if near < 7.0 else Vector3(other.pos.x, 1.5, other.pos.y) if other != q else at + Vector3(sin(q.face), 1.5, cos(q.face))), 1.0, minf(c.late, 0.1)); c.late = 0.0
## Who has just come does not know where to go: the nearest three call him over and one of them waves. Once each time he comes, again and again only for somebody who has never played a game of the street. Whoever is close, has the ball or talks needs no call.
func _call_step(dt: float) -> void:
	if photo.on: return          # he would neither see nor hear them
	var busy := with_ball or sheet != null or chute != null and chute.busy() or _crew_far() < 6.0; call_t += dt
	if not caller.is_empty():
		if busy or call_t > CALL[1]: (caller.men[1].p as PlayerSim).finish(); caller = {}; call_t = 0.0
		return
	if busy: calls = maxi(calls, 1); call_t = 0.0; return
	if hail.is_empty() and not gangs.is_empty() and call_t > (CALL[0] if calls == 0 else CALL[2]) and (calls == 0 or d.won.is_empty() and d.lost.is_empty()): caller = _nearest(); call_t = 0.0; calls += 1; (caller.men[1].p as PlayerSim).start(PlayerSim.Act.CELEBRATE); Wx.ping("ui", 0.35)
## Where the call is drawn: {at: tip of the bubble, side: -1 or 1 when they stand outside the picture, else 0}. a: the part of the screen that is free.
func call_spot(a: Rect2) -> Dictionary:
	var q := middle(caller.men); var w := Vector3(q.x, 2.25, q.y); var s := Vector2.ZERO if view.cam.is_position_behind(w) else view.cam.unproject_position(w); var in_ := a.grow_individual(-150.0, -96.0, -150.0, -a.size.y * 0.3)
	if not view.cam.is_position_behind(w) and s.x > in_.position.x and s.x < in_.end.x: return {"at": Vector2(s.x, clampf(s.y, in_.position.y, in_.end.y)), "side": 0}
	var to := q - me().pos; var right := Vector2(-cos(view.yaw), sin(view.yaw)); var k := 1 if to.dot(right) >= 0.0 else -1; return {"at": Vector2(a.end.x - 14.0 if k > 0 else a.position.x + 14.0, a.position.y + a.size.y * 0.42), "side": k}
func _draw_call(a: Rect2) -> void:
	if caller.is_empty() or sheet != null: return
	var al := smoothstep(0.0, 0.25, call_t) * smoothstep(CALL[1], CALL[1] - 0.5, call_t); var c := call_spot(a); var side: int = c.side; var s := Wx.s("street.call" if caller.sport == "basketball" else "street.call_f"); var w := Kit.width(s, 22) + 78.0; var hop := 3.0 * sin(call_t * 5.0); var tip: Vector2 = c.at
	var r := Rect2(clampf(tip.x - w / 2, a.position.x, a.end.x - w), tip.y - 66.0 + hop, w, 44) if side == 0 else Rect2(tip.x - w - 18.0 - hop if side > 0 else tip.x + 18.0 + hop, tip.y - 22.0, w, 44); var col := Color(Kit.MIST, 0.95 * al)
	_over_icons(r.grow(18.0)); Kit.panel(over, Rect2(r.position + Vector2(3, 4), r.size), Color(0, 0, 0, 0.28 * al), 0.10)
	if side == 0: var x := clampf(tip.x, r.position.x + 26.0, r.end.x - 26.0); Ink.tri(over, Vector2(x - 11, r.end.y - 1), Vector2(x + 11, r.end.y - 1), Vector2(tip.x, r.end.y + 15), col)
	else: var x := r.end.x if side > 0 else r.position.x; Ink.tri(over, Vector2(x - 4 * side, r.position.y + 6), Vector2(x - 4 * side, r.end.y - 6), Vector2(x + 17 * side, tip.y), Color(Kit.GOLD, al))
	Kit.panel(over, r, col, 0.10); Ink.disc(over, Vector2(r.position.x + 28, r.get_center().y), 15, Color(Kit.INK, al)); icons.append([caller.sport, Vector2(r.position.x + 28, r.get_center().y), 11.0, al]); Kit.text(over, s, Vector2(r.position.x + 28 + (w - 28) / 2, r.get_center().y), 22, Color(Kit.INK, al), null, 1, 0, Kit.INK)
## The neighbours have heard how his last match went (CR-200). Who has something to say about it says it as he walks by, over his own head, once; whoever has a story for him keeps to that.
var hail := {}                             # who speaks now: {k, q: the bubble, t: seconds of it, long}
const HEAR := 7.0                          # m: so near he has to come
const LOST := 11.0                         # and so far away he does not hear the end
func _hail_step(dt: float) -> void:
	if not hail.is_empty():
		hail.t += dt; if sheet != null or photo.on or hail.t > hail.long or (scene.locals[hail.k].p as Vector2).distance_to(me().pos) > LOST or not _hail_at(): _hush()
		return
	if sheet != null or photo.on or with_ball or not caller.is_empty() or clock < ARRIVE or chute != null and chute.busy(): return
	for k: String in scene.locals:
		var l: Dictionary = scene.locals[k]; if (l.p as Vector2).distance_to(me().pos) > HEAR or not Folk.sees(l, me().pos) or not Gossip.has(SaveGame.data.gossip, who, k) or not Journey.story(d, place, k).is_empty(): continue
		var h := Vector3(l.p.x, l.eye, l.p.y); if view.cam.is_position_behind(h) or not Kit.safe(over).grow_individual(-120.0, -150.0, -120.0, -120.0).has_point(view.cam.unproject_position(h)) or street.sight(view.cam.position, h, 0.02) < 0.99 or street.hides(view.cam.position, h): continue
		var say := _news(k); hail = {"k": k, "q": Quip.of(say, 430.0, 22), "t": 0.0, "long": clampf(1.3 + say.length() * (0.055 if Tx.en() else 0.13), 2.6, 5.2)}; over.add_child(hail.q); _hail_at(); hail.q.pop(0.0); _speak(k, say); Wx.ping("ui", 0.35); return
## The bubble stays over his head while both of them move. False when the head is out of the picture.
func _hail_at() -> bool:
	var l: Dictionary = scene.locals[hail.k]; var h := Vector3(l.p.x, float(l.eye) + 0.30, l.p.y); var a := Kit.safe(over); if view.cam.is_position_behind(h): return false
	var p := view.cam.unproject_position(h); if not a.has_point(p): return false
	var q: Quip = hail.q; q.position = Vector2(clampf(p.x - q.size.x * 0.4, a.position.x + 8.0, a.end.x - q.size.x - 8.0), clampf(p.y - q.size.y - 30.0, a.position.y + 70.0, a.end.y - q.size.y)); q.tip = p - q.position; q.queue_redraw(); return true
func _hush() -> void: var q: Quip = hail.q; hail = {}; var tw := q.create_tween(); tw.tween_property(q, "modulate:a", 0.0, 0.18); tw.tween_callback(q.queue_free)
func _news(k: String) -> String: var b: Dictionary = SaveGame.data.gossip; var w := Gossip.words(b, who, k); Gossip.told(b, who, k); return Wx.s(w[0], [Roster.title(w[1])])
func _speak(k: String, say: String) -> void: scene.says = k; scene.says_t = clampf(say.length() * Folk.MOUTH * (0.35 if Tx.en() else 1.0), 0.8, 3.6)
func _nearest() -> Dictionary: return gangs.reduce(func(a: Dictionary, g: Dictionary) -> Dictionary: return g if a.is_empty() or g.far < a.far else a, {})
func _crew_far() -> float: var g := _nearest(); return g.get("far", 99.0)
static func middle(men: Array) -> Vector2: return men.reduce(func(a: Vector2, c: Dictionary) -> Vector2: return a + c.p.pos, Vector2.ZERO) / men.size()

# ---------------------------------------------------------------- his body, sixty times a second
## The way the stick points on the screen (x right, y down), 1 at its rim.
func wish() -> Vector2:
	if sheet != null or photo.on: return Vector2.ZERO
	if pad.steering() or touch.steering(): return pad.stick_v if pad.steering() else touch.stick_v
	var v := Vector2(float(input.down("right") or _key(KEY_RIGHT)) - float(input.down("left") or _key(KEY_LEFT)), float(input.down("down") or _key(KEY_DOWN)) - float(input.down("up") or _key(KEY_UP))).limit_length(1.0)
	var j := Vector2(Input.get_joy_axis(0, JOY_AXIS_LEFT_X), Input.get_joy_axis(0, JOY_AXIS_LEFT_Y)); if j.length() > 0.18: v = j / j.length() * clampf((j.length() - 0.18) / 0.72, 0.0, 1.0)
	return v * (1.5 if v.length() > 0.5 and (input.down("sprint") or Input.get_joy_axis(0, JOY_AXIS_TRIGGER_RIGHT) > 0.4) else 1.0)
static func _key(k: Key) -> bool: return Input.is_physical_key_pressed(k)
## From the screen to the ground.
func ground(v: Vector2) -> Vector2: var f := Vector2(sin(view.yaw), cos(view.yaw)); return Vector2(-f.y, f.x) * v.x - f * v.y
func _physics_process(_dt: float) -> void: if run != null and view != null: tick()
func tick() -> void:
	for g: Dictionary in gangs + kings: g.sim.tick += 1
	if not caller.is_empty(): caller.men[1].p.t += 1          # these three play no match, so nobody else counts the ticks of his waving
	if with_ball: _court()
	elif chute != null and chute.busy(): _glide()
	else: _stroll()
	if scene.toy != null:
		var v0 := scene.toy.v; var s := scene.toy.tick(me(), street); if stage is FbStage: (stage as FbStage).ball_at(scene.toy.p, scene.toy.v); if s in ["board", "goal"]: stage.event({"type": "WALL" if s == "board" else "NET", "at": scene.toy.p, "v": v0.length()})
		var foot := stage is FbStage          # football has sounds of its own (CR-180)
		if s == "goal": stage.cheer(0.9); Wx.ping("fb_net" if foot else "net", 0.7); Wx.ping("cheer", 0.45)
		elif s != "": Wx.ping(("fb_kick" if foot else "bounce1") if s == "kick" else ("fb_wall" if foot and s == "board" else "fence"), 0.55 if foot and s == "kick" else 0.30)
func _stroll() -> void:
	run._snap(); var m := run.sim; var p := me(); m.tick += 1; p.was = p.pos; var v := wish(); var l := v.length(); var go := ground(v)
	p.intent.clear(); p.intent.sprint = l > 1.3; p.stance = false; p.hands_up = false; var top := p.top_speed(false); var pace := 0.0 if l < 0.12 else lerpf(1.0, 1.9, l / 0.6) if l < 0.6 else lerpf(1.9, top, clampf((l - 0.6) / 0.36, 0.0, 1.0))
	p.motor(go.normalized() * pace, Court.yaw(go) if l > 0.12 else _face_at_rest(p), 10.0); var q := street.push(scene.make_way(p.pos, BODY), BODY)
	if q != p.pos and not street.free_at(q, BODY - 0.01) and street.free_at(p.was, BODY - 0.01): q = p.was          # between two things that leave less room than he needs: no further
	if q != p.pos: var n := (q - p.pos).normalized(); p.pos = q; p.vel -= n * minf(p.vel.dot(n), 0.0)          # along the wall he keeps his speed, into it he has none
	if m.ball.vel.length() > 0.03 or m.ball.pos.y > Court.R + 0.02 or Court.flat(m.ball.pos).distance_to(p.pos) < 1.0: _roll()
## The slide of the playground (Chute). Until he has the ladder in his hands he walks, and the stick calls him back.
func slide() -> void: chute.begin(); view.walker().rides = chute; Wx.ping("ui_ok", 0.4)
func _glide() -> void:
	run._snap(); var p := me(); run.sim.tick += 1; p.was = p.pos; p.intent.clear(); p.stance = false; p.hands_up = false; var was := chute.phase; var rung := int(chute.u)
	if was == Chute.P.GO and wish().length() > 0.3: chute.phase = Chute.P.NO; return
	var done := chute.tick(p); var now := chute.phase
	if now == Chute.P.GO: var q := street.push(scene.make_way(p.pos, BODY), BODY); p.pos = q
	elif was == Chute.P.GO: view.street = null; view.still = 9.0
	if now > Chute.P.GO: view.beside = chute.side(); view.off_ = lerpf(view.off_, chute.off(), 0.14); view.sits = now in [Chute.P.SIT, Chute.P.GLIDE] or now == Chute.P.RISE and chute.t < 0.3
	if int(chute.u) != rung: Wx.ping("step", 0.35)
	if now != was and now in [Chute.P.GLIDE, Chute.P.RISE]: Wx.ping("whoosh" if now == Chute.P.GLIDE else "step", 0.55)
	if done: _down()
func _down() -> void: var old := view.walker(); view.street = street; view.beside = INF; view.fresh(); Chute.hand_over(old, view.walker(), me().face)
func _face_at_rest(p: PlayerSim) -> float:
	if photo.on: return photo.goal
	if p.vel.length() > 0.5: return p.face
	if talking != "": return Court.yaw(_mate() - p.pos)
	if view.show_ != INF and view.show_in < 0.4: return view.show_          # he looks round first, the camera after him
	return Court.yaw(middle(_nearest().men) - p.pos) if _crew_far() < 2.2 else p.face
## Where the one stands he talks to.
func _mate() -> Vector2: return Vector2(target.x, target.z) if talking == "look" else scene.locals[talking].p if talking != "king" else kings[0].men[0].p.pos
## The ball lies about, rolls on, and goes where his feet send it.
func _roll() -> void:
	var m := run.sim; m._loose_physics(); if m.ball.pos.y < Court.R + 0.02: m.ball.vel *= 0.985          # it comes to rest near him
	run.ball_now = m.ball.pos; if m.ball.vel.length() < 0.10 and m.ball.pos.y < Court.R + 0.02: m.ball.vel = Vector3.ZERO
	var ev := m.events.duplicate(); m.events.clear(); for e: Dictionary in ev: run.happened.emit(e)

# ---------------------------------------------------------------- with the ball
func take() -> void:
	var m := run.sim; with_ball = true; going = true; away_t = 0; out_t = 0; put = false; m.phase = MatchSim.Phase.LIVE; m.cleared = true; m.free_age = 10; if m.owner < 0: m.bstate = MatchSim.B.LOOSE
	input.enabled = true; input.drop(); input.reset_clock(); view.play_to = 1.0; _hands()
func leave_ball() -> void: put = true
func _put_down() -> void:
	var m := run.sim; var p := me(); if p.act != PlayerSim.Act.NONE or p.air: return
	if m.owner == 0: Moves.lost_ball(m, p); var v := p.vel * 0.12; m.ball.pos.y = maxf(m.ball.pos.y, Court.R); BallPlay.set_free(m, MatchSim.B.LOOSE, Vector3(v.x, 0, v.y))
	with_ball = false; put = false; input.enabled = false; input.drop(); input.has_ball = false; view.play_to = 0.0; _hands()
## The finger on the stick stays on it when the buttons change.
func _hands() -> void:
	var a: Control = pad if with_ball else touch; var b: Control = touch if with_ball else pad; var id: int = a.stick_id; var o: Vector2 = a.stick_o; var v: Vector2 = a.stick_v; a.let_go()
	b.let_go(); b.stick_id = id; b.stick_o = o; b.stick_v = v; pad.small = with_ball; touch.visible = with_ball and device == "touch"
func _fill(it: Intent) -> void:
	input.touch = touch if touch.visible else null; input.fill(it); it.call_screen = false; it.pass_ball = false; it.move = ground(it.move).limit_length(1.0); var m := run.sim; var p := me()
	if going and m.owner < 0 and it.move.length() < 0.2: var to := Court.flat(m.ball.pos + m.ball.vel * 0.2) - p.pos; it.move = to.normalized() * clampf(to.length() * 1.6, 0.25, 0.8)          # he asked for it, so he goes and gets it
func _court() -> void:
	var m := run.sim; var p := me(); run.tick(); input.has_ball = m.owner == 0; var hand := float(m.db.get("hand", 1)); input.side_hint = hand * (1.0 if p.right().x >= 0.0 else -1.0); input.ball_dir = p.right() * hand
	touch.mode = Main.role(m); touch.energy = p.energy / Ult.FULL; touch.ult_left = p.ult / float(Ult.TICKS[Ult.kind(p)]); touch.ult_side = Ult.side(p); touch.finish = "shot"
	if m.owner == 0: touch.finish = ("clutch" if p.air and not p.info.has("ct") else "dunk" if p.act == PlayerSim.Act.DUNK else "layup") if p.act in [PlayerSim.Act.LAYUP, PlayerSim.Act.DUNK] else "shot" if p.act == PlayerSim.Act.SHOT and not p.info.get("wait", false) else Moves.finish_kind(m, p, 0.12)
	if m.owner == 0: going = false; away_t = 0
	else: away_t += 1
	var w := ground(wish()); var off := w.length() > 0.5 and (p.pos.x <= EDGE.position.x + 0.02 and w.x < -0.4 or p.pos.x >= EDGE.end.x - 0.02 and w.x > 0.4 or p.pos.y >= EDGE.end.y - 0.02 and w.y > 0.4 or p.pos.y <= EDGE.position.y + 0.02 and w.y < -0.4)
	out_t = out_t + 1 if off else 0; var lost := m.owner < 0 and away_t > 210 and Court.flat(m.ball.pos).distance_to(p.pos) > 3.0 and m.ball.pos.y < 1.0
	if put or out_t > (22 if m.owner == 0 else 8) or lost: _put_down()

# ---------------------------------------------------------------- what is possible here
## {word, icon, do}: the one thing the button does now.
func near() -> Dictionary:
	if sheet != null: return {}
	if chute != null and chute.busy(): return {}
	if with_ball: return {"word": Wx.s("street.put"), "icon": "", "do": leave_ball} if run.sim.owner == 0 else {}
	var p := me(); var b := run.sim.ball.pos; var L: Array = []          # [distance, what]
	if hoops and b.y < 1.2 and EDGE.has_point(p.pos): L.append([Court.flat(b).distance_to(p.pos) + 0.7, {"word": Wx.s("street.take"), "icon": "basketball", "do": take}])
	var g := _nearest(); if not g.is_empty(): L.append([g.far, {"word": Wx.s("street.game"), "icon": g.sport, "do": ask.bind(g.sport)}])
	for k: Dictionary in kings: L.append([k.far, {"word": Wx.s("street.king"), "icon": "crown", "do": meet_king.bind(k)}])
	for k: String in scene.locals: if Folk.sees(scene.locals[k], p.pos) and not street.between(Vector3(p.pos.x, 1.2, p.pos.y), Vector3(scene.locals[k].p.x, 1.2, scene.locals[k].p.y)): L.append([(scene.locals[k].p as Vector2).distance_to(p.pos) + (0.2 if k != "cat" else 0.9), {"word": Wx.s("street.pet" if k == "cat" else "street.talk"), "icon": "talk", "do": talk.bind(k)}])
	for s: Dictionary in Journey.looks(d, place): L.append([spot(s.id).at.distance_to(p.pos) + 0.7, {"word": Wx.s("street.look"), "icon": "eye", "do": look.bind(s)}])
	var bus: Array = street.plan.get("bus", []); if not bus.is_empty(): L.append([Vector2(bus[0], bus[1]).distance_to(p.pos) + 0.5, {"word": Wx.s("street.bus" if not street.plan.get("stairs", false) else "street.down"), "icon": "bus", "do": ride}])
	if chute != null: L.append([chute.foot().distance_to(p.pos) + 0.3, {"word": Wx.s("street.slide"), "icon": "", "do": slide}])
	L = L.filter(func(q: Array) -> bool: return q[0] < 2.6); L.sort_custom(func(x: Array, y: Array) -> bool: return x[0] < y[0]); return L[0][1] if not L.is_empty() else {}
func act() -> void: var n := near(); if not n.is_empty(): Wx.ping("ui_ok", 0.5); n.do.call()
func to_map() -> void: Wx.ping("ui_back", 0.6); _remember(); map.emit()
## The bus: the map opens to choose a stop (WorldMap.from) and brings him there; "back" sets him down here again.
func ride() -> void: WorldMap.from = place; to_map()
func _start(king: bool, sport := "basketball") -> void: _remember(); d.at = place; play.emit(Journey.cfg(d, place, sport, king))
## The three ask: who they are, how good, what a win brings.
func ask(sport := "basketball") -> void:
	if sheet != null: return
	asked = gang(sport); view.talk_yaw = _best_yaw(asked.men.map(func(c: Dictionary) -> Vector2: return c.p.pos)); var L := [[Wx.s("street.yes"), Wx.brings(d, asked.offer), Kit.TEAL.darkened(0.18), _start.bind(false, sport)]]
	if Journey.king_ready(d, place, sport): var r := Places.rivals(place, sport, [who]); L.append([Wx.s("card.king", [Roster.title(r.king), Wx.s("sport." + sport)]), Wx.s("card.king_sub", [Tx.s("level." + str(r.level)), Journey.CROWN]), Kit.RED.darkened(0.12), _start.bind(true, sport)])
	L.append([Wx.s("street.later"), "", Kit.INK, close_sheet]); _sheet(L)
## The king of the ground plays whoever has a name there, and says how much is missing to anybody else.
func meet_king(k: Dictionary) -> void:
	if sheet != null: return
	view.talk_yaw = _best_yaw([k.men[0].p.pos]); var sport: String = k.sport
	if not Journey.king_ready(d, place, sport): talking = "king"; words = Wx.s("king.yours" if Journey.is_king(d, place, sport) else "king.wait", [Journey.KING_AT, Journey.rep(d, place)]); Wx.ping("ui", 0.5); _sheet([[Wx.s("street.bye"), "", Kit.TEAL.darkened(0.18), close_sheet]]); return
	asked = k; _sheet([[Wx.s("king.go"), Wx.s("card.king_sub", [Tx.s("level." + str(k.offer.level)), Journey.CROWN]), Kit.RED.darkened(0.12), _start.bind(true, sport)], [Wx.s("street.later"), "", Kit.INK, close_sheet]])
## A neighbour says one thing: the story that is due from him, else something of every day.
func talk(k: String) -> void:
	if sheet != null: return
	talking = k; var s := Journey.story(d, place, k); if k == "cat" and not "cat" in d.seen: s = {"id": "cat"}
	if s.is_empty() and (hail.get("k", "") == k or Gossip.has(SaveGame.data.gossip, who, k)): words = _news(k); _say(k); return          # what he was saying as one came by, or would have
	var n := int(chats.get(k, 0)); var due := Journey.asked(d, place, k); var id := "story." + str(s.id) if not s.is_empty() else "story." + due if due != "" and n % 2 == 1 else "say.%s.%d" % [k, (n / 2 if due != "" else n) % (2 if k == "cat" else 3)]          # what he waits for he says every other time
	if id == chats.get(k + ".", ""): n += 1; id = "say.%s.%d" % [k, n % (2 if k == "cat" else 3)]          # never the same twice running
	chats[k + "."] = id; if s.is_empty(): chats[k] = n + 1
	else: gained = Journey.told(d, s.id)
	words = Wx.s(id); _say(k)
func _say(k: String) -> void:
	view.talk_yaw = _best_yaw([scene.locals[k].p]); _speak(k, words); Wx.ping("ui", 0.5); _sheet([[Wx.s("street.bye"), "", Kit.TEAL.darkened(0.18), close_sheet]])
var gained := 0                            # reputation what was just said has brought
## Where the tale sends him to see for himself: at, where he stands, and to, what he looks at.
func spot(id: String) -> Dictionary: var a: Array = street.plan.look[id]; var g := scene as GroundScene; var to := g.tales.now(id) if g != null and g.tales != null else Vector3.INF; return {"at": Vector2(a[0], a[1]), "to": to if to != Vector3.INF else Vector3(a[2], a[4], a[3])}
var target := Vector3.ZERO
var eyed := ""                             # the tale that sent him to look
func look(s: Dictionary) -> void:
	if sheet != null: return
	eyed = s.id; target = spot(eyed).to; talking = "look"; gained = Journey.told(d, s.id); words = Wx.s("story." + s.id); view.talk_yaw = _best_yaw([Vector2(target.x, target.z)], 2); Wx.ping("ui", 0.5); _sheet([[Wx.s("street.bye"), "", Kit.TEAL.darkened(0.18), close_sheet]])
var words := ""                            # what he says
func _sheet(L: Array) -> void:
	pad.let_go(); touch.let_go(); sheet = Control.new(); sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE; ui.add_child(sheet); sheet.size = over.size; sheet.draw.connect(_draw_sheet); var box := _sheet_box(L.size()); var w := (box.size.x - 40.0 - 12.0 * (L.size() - 1)) / L.size(); var i := 0; sheet.set_meta("list", L)
	if talking != "": w = 190.0
	for e: Array in L: var b := SlantButton.make(e[0], e[3], Vector2(w, 76 if talking == "" else 58), e[1], e[2]); b.fsize = 24; b.position = Vector2(box.position.x + 20 + i * (w + 12.0), box.end.y - 92) if talking == "" else Vector2(box.end.x - w - 20.0, box.end.y - 72); b.size = b.custom_minimum_size; sheet.add_child(b); i += 1
	if talking != "": var l := Label.new(); l.text = Wx.lines(words, box.size.x - 92, 23); l.add_theme_font_override("font", Kit.body); l.add_theme_font_size_override("font_size", 23); l.add_theme_color_override("font_color", Kit.MIST); l.position = box.position + Vector2(44, 58); l.size = Vector2(box.size.x - 88, 0); l.custom_minimum_size.x = box.size.x - 88; sheet.add_child(l)
	if device != "touch": (sheet.get_child(0) as Control).grab_focus()
## From where everybody is seen best: nobody hides another, no wall and no passer-by stands before them, and the camera does not travel far. With one neighbour it stands well to the side, so that both faces are seen.
func _best_yaw(men: Array, turn := 9) -> float:
	var at := me().pos; var best := view.yaw; var top := -INF; var all: Array = men.duplicate(); var mid: Vector2 = men.reduce(func(a: Vector2, q: Vector2) -> Vector2: return a + q, Vector2.ZERO) / men.size() - at; all.append(at); var want := 0.13 if men.size() > 1 else 0.24
	for i in range(-turn, turn + 1):
		var y := Court.yaw(mid) + i * 0.16; var f := Court.dir(y); var o := Vector3(at.x, 1.4, at.y); var room := street.sight(o, o - Vector3(f.x, 0, f.y) * StreetView.WALK.far, 0.26); var cam := at + Vector2(-f.y, f.x) * StreetView.WALK.side - f * StreetView.WALK.far * room; var gap := 1.0; var way := 0.0; var front := 0.0
		for a in all.size(): for b in range(a + 1, all.size()): gap = minf(gap, absf((all[a] - cam).angle_to(all[b] - cam)))
		for q: Array in street.rnd:
			if q[3] < 1.5 or all.any(func(a: Vector2) -> bool: return a.distance_to(Vector2(q[0], q[1])) < 0.2): continue
			for a: Vector2 in all:          # what is lower than the line from the lens to the face there, as the rim of a fountain, hides nothing
				var n := Geometry2D.get_closest_point_to_segment(Vector2(q[0], q[1]), cam, a); if q[3] > lerpf(2.1, 1.4, n.distance_to(cam) / maxf(a.distance_to(cam), 0.1)): way = maxf(way, 1.0 - smoothstep(q[2] * 0.6, q[2] + 0.45, n.distance_to(Vector2(q[0], q[1]))))
		for q: Array in street.rnd: var v := Vector2(q[0], q[1]) - cam; if q[3] >= 1.5 and v.length() < 3.0 and absf(v.angle_to(f)) < 0.8 and not all.any(func(a: Vector2) -> bool: return a.distance_to(Vector2(q[0], q[1])) < 0.2): front = minf(front + 0.14, 0.42)          # who stands large at the edge of the picture hides nobody, but is better not there
		for a: Vector2 in all: if street.between(Vector3(cam.x, 2.1, cam.y), Vector3(a.x, 1.0, a.y)): way = 1.6
		var v := minf(gap, want) * 0.78 / want + room * 1.2 - way * 1.1 - front - absf(wrapf(y - view.yaw, -PI, PI)) * 0.12 - absf(i) * 0.02
		if v > top: top = v; best = y
	return wrapf(best, -PI, PI)
func close_sheet() -> void: if sheet != null: Wx.ping("ui_back", 0.4); sheet.queue_free(); sheet = null; view.talk_yaw = INF; talking = ""; asked = {}; gained = 0
func _sheet_box(n: int) -> Rect2: var a := Kit.safe(over); var w := minf(420.0 * n if talking == "" else 860.0, a.size.x - 40.0); var h := 226.0 if talking == "" else 196.0; return Rect2(a.get_center().x - w / 2, a.end.y - h - 8.0, w, h)
func _draw_sheet() -> void:
	if sheet == null: return
	var n := sheet.get_children().filter(func(c: Node) -> bool: return c is SlantButton).size(); var r := _sheet_box(n); Kit.hold(); Kit.panel(sheet, Rect2(r.position + Vector2(5, 6), r.size), Color(0, 0, 0, 0.28), 0.06); Kit.panel(sheet, r, Color(Kit.INK, 0.94), 0.06)
	if talking != "":
		Kit.text(sheet, Wx.s("by." + talking) if talking != "king" else Wx.s("by.king", [Roster.title(kings[0].offer.away[0])]), Vector2(r.position.x + 44, r.position.y + 34), 24, Kit.GOLD, null, 0, 0, Kit.INK, r.size.x - 88)
		if gained > 0: var g := Wx.s("story.rep", [gained]); Kit.text(sheet, g, Vector2(r.end.x - 40 - Kit.width(g, 20), r.position.y + 34), 20, Kit.MIST, null, 0)
		Kit.flush(sheet); return
	Kit.text(sheet, Wx.s("king.ask" if asked.men.size() == 1 else "street.ask" if asked.sport == "basketball" else "street.ask_f"), Vector2(r.position.x + 38, r.position.y + 36), 26, Kit.MIST, null, 0, 0, Kit.INK, r.size.x - 76);
	var men: Array = asked.offer.away; var cw := minf((r.size.x - 72.0) / men.size(), 250.0)          # by their faces, as everywhere else one meets a side (CR-113)
	for i in men.size(): var f := Vector2(r.position.x + 34.0 + i * cw, r.position.y + 60.0); SlantButton.portrait(sheet, Rect2(f, Vector2(54, 56)), men[i], true); Kit.text(sheet, Roster.title(men[i]), f + Vector2(80, 28), 22, Kit.GOLD, null, 0, 0, Kit.INK, cw - 92.0)
	Kit.flush(sheet)

# ---------------------------------------------------------------- overlay and input
func _overlay() -> void:
	add_child(ui); ui.layer = 1; over.mouse_filter = Control.MOUSE_FILTER_IGNORE; ui.add_child(over); ui.add_child(touch); touch.owner_input = input; touch.solo = true; touch.visible = false; ui.add_child(pad)
	var S: Dictionary = SaveGame.data.settings; touch.size_k = S.touch_size; touch.alpha = S.touch_alpha; touch.flip = S.flip; pad.size_k = S.touch_size; pad.alpha = S.touch_alpha; pad.flip = S.flip
	pad.pressed.connect(act); pad.turned.connect(view.turn); pad.turned.connect(func(by: Vector2) -> void: if pad.look_id != WalkPad.MOUSE: _way("look", by.length() / 0.35)); over.draw.connect(_draw_over); get_viewport().size_changed.connect(_fit); _fit()
func _fit() -> void:
	over.size = get_viewport().get_visible_rect().size; for c in over.get_children(): c.queue_free()
	var a := Kit.safe(over); var b := SlantButton.make(Wx.s("street.map"), to_map, Vector2(136, 60)); b.fsize = 22; b.position = a.position; b.size = b.custom_minimum_size; b.focus_mode = Control.FOCUS_NONE; over.add_child(b); snap = ModeButton.of("camera", "", func() -> void: Wx.ping("ui_ok", 0.5); photo.open(), Vector2(72, 60)); snap.focus_mode = Control.FOCUS_NONE; snap.position = a.position + Vector2(148, 0); snap.size = snap.custom_minimum_size; over.add_child(snap); photo.fit(); if sheet != null: var L: Array = sheet.get_meta("list"); sheet.free(); sheet = null; _sheet(L)
var _ways := {}                            # walk, look -> how much of it he has done
func _way(k: String, by: float) -> void: _ways[k] = float(_ways.get(k, 0.0)) + by; if _ways[k] >= 1.0: SaveGame.data.told[k] = Tips.TIMES
static func finds_way() -> bool: return WAYS.all(func(k: String) -> bool: return SaveGame.data.told.has(k))
func hint_now() -> String: return "" if device == "" or device == "touch" and finds_way() or hint_t >= HINT or with_ball or sheet != null or view.beside != INF else Wx.s("street.hint_" + device)
func _draw_over() -> void:
	var a := Kit.safe(over); Kit.hold(); var k := minf(clampf((clock - 0.35) / 0.8, 0.0, 1.0), clampf((ARRIVE - clock) / 0.7, 0.0, 1.0)); var top := a.position.y + 78.0
	k = minf(k, 1.0 - view.high)          # it does not hang over the tower he climbs
	if k > 0.0 and sheet == null: var P := Places.by_id(place); var h := 128.0; var w := TilePlate.width(P.name[0], P.pt, h); TilePlate.draw(over, Rect2(over.size.x / 2 - w / 2, a.position.y + 4.0, w, h), P.name[0], P.pt, k)          # where he has come: the plate of the place, in its own two languages whatever language he plays in
	top += 66.0 * smoothstep(0.0, 1.0, clampf(ARRIVE + 0.4 - clock, 0.0, 1.0)); if sheet == null: _marks()
	_draw_call(a)
	var s := hint_now()
	if s != "": var q := clampf(HINT - hint_t, 0.0, 1.0); var w := Kit.width(s, 22, Kit.body) + 48.0; var r := Rect2(over.size.x / 2 - w / 2, top, w, 42); Kit.panel(over, r, Color(Kit.INK, 0.80 * q)); Kit.text(over, s, r.get_center(), 22, Color(Kit.MIST, q), Kit.body)
	_icons(); Kit.flush(over)
	if fade > 0.0: Ink.box(over, Rect2(Vector2.ZERO, over.size), Color(Kit.INK, fade))
## The icons are another picture than the plates under them, and every change of the picture is an order of its own: they wait and are drawn together, unless something is to lie over one of them.
var icons: Array = []                      # [name, place, radius, alpha]
func _icons() -> void:
	for i: Array in icons: Wx.icon(over, i[0], i[1], i[2], i[3])
	icons.clear()
func _over_icons(r: Rect2) -> void: if icons.any(func(i: Array) -> bool: return r.grow(i[2]).has_point(i[1])): _icons()
## Over the heads: who has something new to tell, and what is played where the three stand. Only what he could see from there; near by the button says it.
func _marks() -> void:
	var L: Array = []
	for k: String in scene.locals: if not Journey.story(d, place, k).is_empty(): L.append([scene.locals[k].p, float(scene.locals[k].eye) + 0.22, "talk"])
	for s: Dictionary in Journey.looks(d, place): L.append([spot(s.id).at, 1.1, "eye"])
	for g: Dictionary in gangs: if not is_same(g, caller): L.append([middle(g.men), 2.25, g.sport])
	for g: Dictionary in kings: L.append([g.men[0].p.pos, 2.05, "crown"])
	for g: Dictionary in gangs: if g.crown >= 0: L.append([g.men[g.crown].p.pos, 2.05, "crown"])          # today he is one of the three
	for q: Array in L:
		var at: Vector2 = q[0]; var w := Vector3(at.x, float(q[1]) + 0.45 + 0.05 * sin(clock * 2.6 + at.x), at.y); var far := view.cam.position.distance_to(w); var near_ := at.distance_to(me().pos); var al := clampf((near_ - 2.4) / 1.2, 0.0, 1.0) * clampf((34.0 - far) / 8.0, 0.0, 1.0)
		if al <= 0.0 or view.cam.is_position_behind(w) or street.sight(view.cam.position, w, 0.02) < 0.99: continue
		var s := view.cam.unproject_position(w); var r := clampf(150.0 / far, 11.0, 21.0); _over_icons(Rect2(s - Vector2(r, r), Vector2(r, r) * 2.0)); Ink.disc(over, s + Vector2(1.5, 2.5), r, Color(0, 0, 0, 0.25 * al)); Ink.disc(over, s, r, Color(Kit.INK, 0.82 * al)); icons.append([q[2], s, r * 0.66, al])
func _process(dt: float) -> void:
	if view == null: return
	dt = minf(dt, 0.1); clock += dt; hint_t += dt; if talking != "": view.told_of = spot(eyed).to if talking == "look" else Vector3.INF
	photo.step(dt); snap.visible = photo.can(); fade = maxf(fade - dt * 3.0, 0.0); pad.modulate.a = 1.0 - fade; _call_step(dt); _hail_step(dt); _crew_step(dt)
	if scene.birds != null: scene.birds.eye = view.cam.position
	scene.step(dt, me().pos, me().vel.length(), street); for l: Array in lods: _light(l[0], l[1], l[2]); var p := view.chars[0].position; var ball := run.sim.ball.pos; view.walker().plays = with_ball; view.walker().eye = Vector3.INF if with_ball else _other_eyes() if talking != "" else Vector3(scene.locals[hail.k].p.x, scene.locals[hail.k].eye, scene.locals[hail.k].p.y) if not hail.is_empty() else ball if ball.distance_to(p) < 5.0 else _other_eyes() if _crew_far() < 5.0 else p + Vector3(sin(me().face), 0, cos(me().face)) * 6.0 + Vector3(0, 1.6, 0)
	if photo.on: view.walker().eye = view.cam.position
	var n := near(); pad.word = n.get("word", ""); pad.icon = n.get("icon", ""); pad.thumbs = device == "touch"; pad.ask = pad.thumbs and not SaveGame.data.told.has("walk") and clock > 1.0; if pad.thumbs and pad.steering() and pad.stick_v.length() > 0.3: _way("walk", dt / 0.8)
	pad.key = ({"keys": "F" if with_ball else "Space", "pad": "↓" if with_ball else "A"} as Dictionary).get(device, ""); touch.visible = with_ball and device == "touch"; touch.fetch = going and run.sim.owner < 0
	var j := Vector2(Input.get_joy_axis(0, JOY_AXIS_RIGHT_X), Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y)); var t := Vector2(float(_key(KEY_E)) - float(_key(KEY_Q)), 0.0); if j.length() > 0.2 and not with_ball: t += j * Vector2(1.0, 0.6)
	if t != Vector2.ZERO and photo.on: photo.drag(t * dt * Vector2(1.1, 0.7))
	elif t != Vector2.ZERO: view.turn(t * dt * 2.6)
	pad.visible = sheet == null and not photo.on; over.queue_redraw(); if sheet != null: sheet.queue_redraw()
func _other_eyes() -> Vector3:
	if talking == "look": return spot(eyed).to          # what drifts by he follows with his eyes
	var q: Vector2 = _mate() if talking != "" else _nearest().men[0].p.pos; return Vector3(q.x, target.y if talking == "look" else float(scene.locals[talking].eye) if scene.locals.has(talking) else 1.5, q.y)
func _done() -> void: get_viewport().set_input_as_handled()
func _input(e: InputEvent) -> void:
	if e is InputEventKey:
		if not e.pressed or e.echo: return
		device = "keys"; var k: int = e.physical_keycode if e.physical_keycode != 0 else e.keycode; if photo.key(e): _done(); return
		if k == KEY_P and photo.can(): _done(); photo.open()
		elif k == KEY_ESCAPE and sheet != null: _done(); close_sheet()
		elif k == KEY_ESCAPE or k == KEY_M and not with_ball: _done(); to_map()          # with the ball M is a bounce pass
		elif sheet == null and (k == KEY_F or not with_ball and k in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]): _done(); act()
	elif e is InputEventJoypadButton and e.pressed:
		device = "pad"; if photo.key(e): _done(); return
		if e.button_index == JOY_BUTTON_Y and photo.can(): _done(); photo.open(); return
		if e.button_index == JOY_BUTTON_B and not with_ball: _done(); if sheet == null: to_map(); return
		if e.button_index == JOY_BUTTON_B and sheet != null: _done(); close_sheet()
		elif e.button_index == JOY_BUTTON_START: _done(); to_map()
		elif sheet == null and (e.button_index == JOY_BUTTON_DPAD_DOWN or not with_ball and e.button_index == JOY_BUTTON_A): _done(); act()
	elif e is InputEventJoypadMotion and absf(e.axis_value) > 0.5: device = "pad"
	elif e is InputEventScreenTouch: device = "touch"
