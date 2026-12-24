class_name Explore
extends Node3D
## Free roam: one character walks through the street of a place, plays with the ball that lies on the court, and accepts a game from the three who wait there.
## Use: add_child(e); e.setup(who, place, spawn, journey); then e.play.connect(...), e.map.connect(...). Everything hangs under this node; free it when a signal has come.
## state() and restore() put him back where he stood; setup() without a spawn does it from journey.street, and both signals have written that before they come.
## One MatchSim serves both: strolling I steer his body myself and keep it out of the walls, with the ball the free court of the basketball game takes over unchanged.
signal play(cfg: Dictionary)
signal map
const BODY := 0.30                         # half his width against walls
const EDGE := Rect2(-8.6, -2.4, 17.2, 13.4)          # where the free court holds a player (MatchSim._separate)
const HINT := 7.0
const NEAR := 5.4                          # so close the three are looked at
var who := "lok"
var place := "tapseac"
var d := {}
var stage: Stage
var run: MatchRunner
var view: StreetView
var street: Street
var input := PlayerInput.new()
var touch := TouchControls.new()
var pad := WalkPad.new()
var ui := CanvasLayer.new()
var over := Control.new()
var sheet: Control                         # the question of the three, null when nobody asks
var crew: Array = []                       # {model, anim, p, at, face, home}
var crew_sim := MatchSim.new()
var offer := {}                            # the match they propose
var with_ball := false
var going := false                         # on his way to the ball he asked for
var away_t := 0                            # ticks since he last had to do with it
var out_t := 0                             # ticks he has been pushing out of the court
var put := false                           # he wants to put it down as soon as his hands are free
var held_a := false
var clock := 0.0
var hint_t := 0.0
var fine := false
var lods: Array = []                       # [FbLod, model]: the lighter bodies of the football view (game/fb/view), when they are there
const LOD := "res://fb/view/fb_lod.gd"
var device := "":                          # keys, pad or touch: what he used last. "" = nothing yet, and nothing is explained
	set(v): if v != device: device = v; hint_t = 0.0

static func ready_for(place_: String) -> bool: return Street.has(place_)
func setup(who_: String, place_: String, spawn := "", progress := {}) -> Explore:
	who = who_; place = place_ if Street.has(place_) else "tapseac"; d = progress; d.merge(Journey.mend(progress, who_)); d.who = who_; street = Street.new(place)
	stage = Stage.new().build(Places.by_id(place).court); add_child(stage); process_priority = 20; var more := Stage._mesh("res://assets/world/street_%s.stg" % place); stage._inst(more.solid, Stage._sm("env", {"detail": load("res://assets/env/detail.png")})); run = MatchRunner.new(); add_child(run); run.set_physics_process(false)
	var o := RuleSet.opts(RuleSet.make("court")); o.human = 0; run.start([Career.rated(who)], [], [1], randi(), o); var m := run.sim; var b: Array = street.plan.ball
	m.phase = MatchSim.Phase.LIVE; m.cleared = true; m.owner = -1; m.ball.pos = Vector3(b[0], Court.R, b[1]); BallPlay.set_free(m, MatchSim.B.LOOSE, Vector3.ZERO); m.events.clear(); run.human_input = _fill
	view = StreetView.new(); view.street = street; add_child(view); view.setup(run); view.ball_skin(SaveGame.data.settings.ball); view.shake_scale = SaveGame.data.settings.shake; view.fx.on = SaveGame.data.settings.fx
	run.happened.connect(func(e: Dictionary) -> void: stage.event(e)); add_child(input); input.enabled = false; input.me = m.players[0]; input.assist = SaveGame.data.settings.assist; input.offset_ms = SaveGame.data.settings.offset_ms
	_lighten(view.chars[0]); _crew(); _overlay(); var s: Dictionary = d.street.get(place, {}); if spawn != "" or s.is_empty() or not restore(s): var a: Array = street.plan.spawn.get(spawn, street.plan.spawn[""]); _stand(Vector2(a[0], a[1]), a[2], a[2])
	device = "touch" if DisplayServer.is_touchscreen_available() or Main.inst != null and Main.inst.input.device == "touch" else ""; if Main.inst != null: Main.inst.sound.bind(run)
	return self
func _exit_tree() -> void: if Main.inst != null and Main.inst.sound.run == run: Main.inst.sound.run = null
func me() -> PlayerSim: return run.sim.players[0]

# ---------------------------------------------------------------- where he stands
func state() -> Dictionary: var p := me(); return {"x": snappedf(p.pos.x, 0.01), "z": snappedf(p.pos.y, 0.01), "face": snappedf(p.face, 0.01), "yaw": snappedf(view.yaw, 0.01)}
## Back to a spot of state(). Whatever the save file holds: if somebody cannot stand there the answer is false and nothing has changed.
func restore(s: Dictionary) -> bool:
	for k: String in ["x", "z", "face", "yaw"]: if not (s.get(k) is float or s.get(k) is int) or not is_finite(float(s[k])): return false
	var q := Vector2(s.x, s.z); if absf(q.x) > 60.0 or absf(q.y) > 60.0 or street.push(q, BODY).distance_to(q) > 0.05 or not _inside(q): return false
	_stand(q, float(s.face), float(s.yaw)); return true
func _inside(q: Vector2) -> bool: var a: Array = street.plan.area; return q.x > a[0] and q.x < a[2] and q.y > a[1] and q.y < a[3]
func _stand(q: Vector2, face: float, yaw: float) -> void: var p := me(); p.pos = q; p.was = q; p.vel = Vector2.ZERO; p.face = wrapf(face, -PI, PI); view.yaw = wrapf(yaw, -PI, PI); view.pitch = StreetView.WALK.up; view.jump(); view.fresh(); run._snap(); run._snap()
func _remember() -> void: d.street[place] = state()

# ---------------------------------------------------------------- the three who wait
func _crew() -> void:
	offer = Journey.cfg(d, place, "basketball"); crew_sim.setup(offer.away.map(Roster.by_id), [], 5, {"practice": true}); crew_sim.owner = -1; crew_sim.bstate = MatchSim.B.DEAD
	for i in crew_sim.players.size():
		var s: Array = street.plan.crew[i]; var c := CharModel.new().build(offer.away[i]); add_child(c); c.rim(Stage.COURTS[Stage.now].rim, 0.75); var p := crew_sim.players[i]; p.pos = Vector2(s[0], s[1]); p.was = p.pos; p.vel = Vector2.ZERO; p.face = s[2]
		var b := MatchView.blob(0.42); add_child(b); b.position = Vector3(s[0], 0.012, s[1]); crew.append({"model": c, "anim": Animator.new(c), "p": p, "home": float(s[2]), "late": 0.0}); street.add_round(s[0], s[1], 0.34); _lighten(c)
## Fewer triangles for whoever is far from the camera and a coarse figure for his shadow. Football brings them; without football he is drawn as in a match and the three get their lines and shadows only close by.
func _lighten(m: CharModel) -> void:
	if not ResourceLoader.exists(LOD): return
	var l: RefCounted = (load(LOD) as GDScript).new(m); if l.light != null: lods.append([l, m])
func _crew_step(dt: float) -> void:
	var p := me(); var near := _crew_far(); var eye := view.chars[0].position + Vector3(0, 1.55, 0)
	fine = near < (NEAR + 0.6 if fine else NEAR)          # only close by they are drawn like players of a match, and then the crowd behind them is the plain one; further off the ink line is thinner than a pixel
	for c: Dictionary in crew:
		c.model.outline(AutoQuality.rung > 1 and (fine or not lods.is_empty()))
		if lods.is_empty(): c.model.mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if fine else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	stage.simple(fine or AutoQuality.rung < 3)
	for i in crew.size():
		var c: Dictionary = crew[i]
		var q: PlayerSim = c.p; var to := p.pos - q.pos; var goal: float = Court.yaw(to) if near < 4.2 else c.home; q.face = lerp_angle(q.face, goal, 1.0 - exp(-dt * 4.0)); c.late += dt
		if near > 14.0 and (Engine.get_process_frames() + i) % 3 != 0: continue          # far away nobody sees the difference
		var at := Vector3(q.pos.x, 0, q.pos.y); var other: PlayerSim = crew[(i + 1) % crew.size()].p; c.model.transform = Transform3D(Basis(Vector3.UP, q.face), at)
		c.anim.update(crew_sim, q, at, q.face, StreetView.gaze(at, eye if near < 7.0 else Vector3(other.pos.x, 1.5, other.pos.y)), 1.0, c.late); c.late = 0.0
func _crew_far() -> float: return crew.reduce(func(a: float, c: Dictionary) -> float: return minf(a, me().pos.distance_to(c.p.pos)), 99.0)

# ---------------------------------------------------------------- his body, sixty times a second
## The way the stick points on the screen (x right, y down), 1 at its rim.
func wish() -> Vector2:
	if sheet != null: return Vector2.ZERO
	if pad.steering() or touch.steering(): return pad.stick_v if pad.steering() else touch.stick_v
	var v := Vector2(float(input.down("right") or _key(KEY_RIGHT)) - float(input.down("left") or _key(KEY_LEFT)), float(input.down("down") or _key(KEY_DOWN)) - float(input.down("up") or _key(KEY_UP))).limit_length(1.0)
	var j := Vector2(Input.get_joy_axis(0, JOY_AXIS_LEFT_X), Input.get_joy_axis(0, JOY_AXIS_LEFT_Y)); if j.length() > 0.18: v = j / j.length() * clampf((j.length() - 0.18) / 0.72, 0.0, 1.0)
	return v * (1.5 if v.length() > 0.5 and (input.down("sprint") or Input.get_joy_axis(0, JOY_AXIS_TRIGGER_RIGHT) > 0.4) else 1.0)
static func _key(k: Key) -> bool: return Input.is_physical_key_pressed(k)
## From the screen to the ground.
func ground(v: Vector2) -> Vector2: var f := Vector2(sin(view.yaw), cos(view.yaw)); return Vector2(-f.y, f.x) * v.x - f * v.y
func _physics_process(_dt: float) -> void: if run != null and view != null: tick()
func tick() -> void:
	crew_sim.tick += 1
	if with_ball: _court()
	else: _stroll()
func _stroll() -> void:
	run._snap(); var m := run.sim; var p := me(); m.tick += 1; p.was = p.pos; var v := wish(); var l := v.length(); var go := ground(v)
	p.intent.clear(); p.intent.sprint = l > 1.3; p.stance = false; p.hands_up = false; var top := p.top_speed(false); var pace := 0.0 if l < 0.12 else lerpf(1.0, 1.9, l / 0.6) if l < 0.6 else lerpf(1.9, top, clampf((l - 0.6) / 0.36, 0.0, 1.0))
	p.motor(go.normalized() * pace, Court.yaw(go) if l > 0.12 else _face_at_rest(p), 10.0); var q := street.push(p.pos, BODY)
	if q != p.pos: var n := (q - p.pos).normalized(); p.pos = q; p.vel -= n * minf(p.vel.dot(n), 0.0)          # along the wall he keeps his speed, into it he has none
	if m.ball.vel.length() > 0.03 or m.ball.pos.y > Court.R + 0.02 or Court.flat(m.ball.pos).distance_to(p.pos) < 1.0: _roll()
func _face_at_rest(p: PlayerSim) -> float: return Court.yaw((crew[0].p.pos + crew[1].p.pos + crew[2].p.pos) / 3.0 - p.pos) if _crew_far() < 2.2 and p.vel.length() < 0.5 else p.face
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
	touch.mode = Main.role(m); touch.energy = p.energy / Ult.FULL; touch.ult_left = p.ult / float(Ult.TICKS[Ult.kind(p)]); touch.finish = "shot"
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
	if with_ball: return {"word": Wx.s("street.put"), "icon": "", "do": leave_ball} if run.sim.owner == 0 else {}
	var p := me(); var b := run.sim.ball.pos; var bd := Court.flat(b).distance_to(p.pos); var cd := _crew_far(); var ball_ok := bd < 1.9 and b.y < 1.2 and EDGE.has_point(p.pos)
	if cd < 2.6 and not (ball_ok and bd < cd): return {"word": Wx.s("street.game"), "icon": "talk", "do": ask}
	return {"word": Wx.s("street.take"), "icon": "basketball", "do": take} if ball_ok else {}
func act() -> void: var n := near(); if not n.is_empty(): Wx.ping("ui_ok", 0.5); n.do.call()
func to_map() -> void: Wx.ping("ui_back", 0.6); _remember(); map.emit()
func _start(king: bool) -> void: _remember(); d.at = place; play.emit(Journey.cfg(d, place, "basketball", king))
## The three ask: who they are, how good, what a win brings.
func ask() -> void:
	if sheet != null: return
	view.talk_yaw = _best_yaw()
	pad.let_go(); sheet = Control.new(); sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE; ui.add_child(sheet); sheet.size = over.size; sheet.draw.connect(_draw_sheet); var L := [[Wx.s("street.yes"), Wx.brings(d, offer), Kit.TEAL.darkened(0.18), func() -> void: _start(false)]]
	if Journey.king_ready(d, place, "basketball"): var r := Places.rivals(place, "basketball", [who]); L.append([Wx.s("card.king", [Roster.title(r.king)]), Wx.s("card.king_sub", [Tx.s("level." + str(r.level)), Journey.CROWN]), Kit.RED.darkened(0.12), func() -> void: _start(true)])
	L.append([Wx.s("street.later"), "", Kit.INK, close_sheet]); var box := _sheet_box(L.size()); var w := (box.size.x - 40.0 - 12.0 * (L.size() - 1)) / L.size(); var i := 0
	for e: Array in L: var b := SlantButton.make(e[0], e[3], Vector2(w, 76), e[1], e[2]); b.fsize = 24; b.position = Vector2(box.position.x + 20 + i * (w + 12.0), box.end.y - 92); b.size = b.custom_minimum_size; sheet.add_child(b); i += 1
	if device != "touch": (sheet.get_child(0) as Control).grab_focus()
## From where all four are seen best: nobody hides another, a wall is not in the back, and the camera does not travel far.
func _best_yaw() -> float:
	var at := me().pos; var best := view.yaw; var top := -INF; var all: Array = crew.map(func(c: Dictionary) -> Vector2: return c.p.pos); var mid: Vector2 = (all[0] + all[1] + all[2]) / 3.0 - at; all.append(at)
	for i in range(-8, 9):
		var y := Court.yaw(mid) + i * 0.16; var f := Court.dir(y); var o := Vector3(at.x, 1.4, at.y); var room := street.sight(o, o - Vector3(f.x, 0, f.y) * StreetView.WALK.far, 0.26); var cam := at - f * StreetView.WALK.far * room; var gap := 1.0
		for a in all.size(): for b in range(a + 1, all.size()): gap = minf(gap, absf((all[a] - cam).angle_to(all[b] - cam)))
		var v := minf(gap, 0.13) * 6.0 + room * 1.2 - absf(wrapf(y - view.yaw, -PI, PI)) * 0.12 - absf(i) * 0.02
		if v > top: top = v; best = y
	return wrapf(best, -PI, PI)
func close_sheet() -> void: if sheet != null: Wx.ping("ui_back", 0.4); sheet.queue_free(); sheet = null; view.talk_yaw = INF
func _sheet_box(n: int) -> Rect2: var a := Kit.safe(over); var w := minf(420.0 * n, a.size.x - 40.0); return Rect2(a.get_center().x - w / 2, a.end.y - 214, w, 206)
func _draw_sheet() -> void:
	if sheet == null: return
	var n := sheet.get_children().filter(func(c: Node) -> bool: return c is SlantButton).size(); var r := _sheet_box(n); Kit.hold(); Kit.panel(sheet, Rect2(r.position + Vector2(5, 6), r.size), Color(0, 0, 0, 0.28), 0.06); Kit.panel(sheet, r, Color(Kit.INK, 0.94), 0.06)
	Kit.text(sheet, Wx.s("street.ask"), Vector2(r.position.x + 38, r.position.y + 36), 26, Kit.MIST, null, 0, 0, Kit.INK, r.size.x - 76); Kit.text(sheet, Tx.s("gap").join(offer.away.map(Roster.title)), Vector2(r.position.x + 36, r.position.y + 76), 20, Kit.GOLD, Kit.body, 0, 0, Kit.INK, r.size.x - 72); Kit.flush(sheet)

# ---------------------------------------------------------------- overlay and input
func _overlay() -> void:
	add_child(ui); ui.layer = 1; over.mouse_filter = Control.MOUSE_FILTER_IGNORE; ui.add_child(over); ui.add_child(touch); touch.owner_input = input; touch.solo = true; touch.visible = false; ui.add_child(pad)
	var S: Dictionary = SaveGame.data.settings; touch.size_k = S.touch_size; touch.alpha = S.touch_alpha; touch.flip = S.flip; pad.alpha = S.touch_alpha; pad.flip = S.flip
	pad.pressed.connect(act); pad.turned.connect(view.turn); over.draw.connect(_draw_over); get_viewport().size_changed.connect(_fit); _fit()
func _fit() -> void:
	over.size = get_viewport().get_visible_rect().size; for c in over.get_children(): c.queue_free()
	var a := Kit.safe(over); var b := SlantButton.make(Wx.s("street.map"), to_map, Vector2(136, 60)); b.fsize = 22; b.position = a.position; b.size = b.custom_minimum_size; b.focus_mode = Control.FOCUS_NONE; over.add_child(b); if sheet != null: sheet.free(); sheet = null; ask()
func hint_now() -> String: return "" if device == "" or hint_t >= HINT or with_ball or sheet != null else Wx.s("street.hint_" + device)
func _draw_over() -> void:
	var a := Kit.safe(over); Kit.hold(); var k := clampf(5.0 - clock, 0.0, 1.0)
	if k > 0.0: var x := a.position.x + 156.0; var w := maxf(Kit.width(Places.title(place), 23), Kit.width(Places.area(place), 17, Kit.body)) + 56.0; Kit.panel(over, Rect2(x, a.position.y, w, 60), Color(Kit.INK, 0.90 * k)); Kit.text(over, Places.title(place), Vector2(x + 24, a.position.y + 21), 23, Color(Kit.MIST, k), null, 0); Kit.text(over, Places.area(place), Vector2(x + 22, a.position.y + 45), 17, Color(Kit.GOLD, k), Kit.body, 0)
	var s := hint_now()
	if s != "": var q := clampf(HINT - hint_t, 0.0, 1.0); var w := Kit.width(s, 18, Kit.body) + 44.0; var r := Rect2(over.size.x / 2 - w / 2, a.position.y + 78, w, 36); Kit.panel(over, r, Color(Kit.INK, 0.66 * q)); Kit.text(over, s, r.get_center(), 18, Color(Kit.MIST, 0.95 * q), Kit.body)
	Kit.flush(over)
func _process(dt: float) -> void:
	if view == null: return
	stage.back.visible = true              # Stage hides the fourth side from a camera behind it; mine never gets there
	dt = minf(dt, 0.1); clock += dt; hint_t += dt; _crew_step(dt); for l: Array in lods: l[0].step(view.cam.position.distance_to(l[1].position + Vector3.UP)); var p := view.chars[0].position; var ball := run.sim.ball.pos; view.walker().eye = Vector3.INF if with_ball else ball if ball.distance_to(p) < 5.0 else crew[0].model.position + Vector3(0, 1.5, 0) if _crew_far() < 5.0 else p + Vector3(sin(me().face), 0, cos(me().face)) * 6.0 + Vector3(0, 1.6, 0)
	var n := near(); pad.word = n.get("word", ""); pad.icon = n.get("icon", ""); pad.thumbs = device == "touch"; pad.key = ({"keys": "F" if with_ball else "Space", "pad": "↓" if with_ball else "A"} as Dictionary).get(device, ""); touch.visible = with_ball and device == "touch"
	var j := Vector2(Input.get_joy_axis(0, JOY_AXIS_RIGHT_X), Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y)); var t := Vector2(float(_key(KEY_E)) - float(_key(KEY_Q)), 0.0); if j.length() > 0.2 and not with_ball: t += j * Vector2(1.0, 0.6)
	if t != Vector2.ZERO: view.turn(t * dt * 2.6)
	pad.visible = sheet == null; over.queue_redraw(); if sheet != null: sheet.queue_redraw()
func _done() -> void: get_viewport().set_input_as_handled()
func _input(e: InputEvent) -> void:
	if e is InputEventKey:
		if not e.pressed or e.echo: return
		device = "keys"; var k: int = e.physical_keycode if e.physical_keycode != 0 else e.keycode
		if k == KEY_ESCAPE and sheet != null: _done(); close_sheet()
		elif k == KEY_ESCAPE or k == KEY_M and not with_ball: _done(); to_map()          # with the ball M is a bounce pass
		elif sheet == null and (k == KEY_F or not with_ball and k in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]): _done(); act()
	elif e is InputEventJoypadButton and e.pressed:
		device = "pad"
		if e.button_index == JOY_BUTTON_B and not with_ball: _done(); if sheet == null: to_map(); return
		if e.button_index == JOY_BUTTON_B and sheet != null: _done(); close_sheet()
		elif e.button_index == JOY_BUTTON_START: _done(); to_map()
		elif sheet == null and (e.button_index == JOY_BUTTON_DPAD_DOWN or not with_ball and e.button_index == JOY_BUTTON_A): _done(); act()
	elif e is InputEventJoypadMotion and absf(e.axis_value) > 0.5: device = "pad"
	elif e is InputEventScreenTouch: device = "touch"
