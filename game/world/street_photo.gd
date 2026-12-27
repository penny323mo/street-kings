class_name StreetPhoto
extends Node3D
## A photo in the street (CR-137). He stops, turns to the camera and shows his cheer again and again; who plays walks round him, comes near or goes far enough for the place to be in the picture. Then he stands where he stood.
## Frame and photo are those of CR-136 (PhotoFrame, Photos). Nothing is won, counted or saved.
class Pose extends Party:                  # the cheer of one man, where he stands in the street; the picture of the street shows him by it (MatchView.party)
	# A cheer goes to the camera of the matches, which stands on the side of +z. Here the camera stands anywhere: he does it in a room of his own whose +z is the way to the camera (by), and is drawn turned by that.
	var at := Vector3.ZERO
	var by := 0.0
	func inward(q: Vector3) -> Vector3: return (q - at).rotated(Vector3.UP, -by)
	func step(v: Node3D, dt: float) -> void:
		super(v, dt); if n >= ROUND: again()
		var c: CharModel = v.chars[men[0]]; c.position = at + c.position.rotated(Vector3.UP, by); c.rotation.y = wrapf(c.rotation.y + by, -PI, PI); if v is MatchView: v.rings[men[0]].position = Vector3(c.position.x, 0.012, c.position.z)
	func again() -> void: var f := sim.players[0].face; super(); sim.players[0].face = f; sim.players[0].look = f; for k in 2: _snap()          # he goes on from where he has turned to
const ROUND := 136                          # ticks from one cheer to the next, as in Studio
const LENS := [{"far": 3.9, "look": 1.02, "fov": 42.0, "ask": 2.3}, {"far": 2.15, "look": 1.42, "fov": 38.0, "ask": 1.7}, {"far": 8.0, "look": 2.15, "fov": 50.0, "ask": 4.2}]          # the whole man, from the hips up, with the place: [m from him, what it looks at (m up), degrees, so much room is looked for first]
const NEAR := 1.25                          # m: nearer than that it does not go; that way is shut then
const SEEK := 0.9                           # rad: so far aside it looks for the room it asks for
const UP := Vector2(0.35, 2.75)            # m, how low and how high the camera goes
const OUT := 4.4                            # m over the edge of the ground: not further out than the camera of the walk
const TURNS := 1.1                          # s at most until he has turned round
const ASIDE := 1.15                         # rad: so far aside he can still look into the camera; further round he turns after it when his cheer is over
var e: Explore
var on := false
var style := ""                             # Party asks for it: everybody his own
var pose: Pose
var box: Control
var frame: PhotoFrame
var lens := 0
var want := 0.0                             # the way from him to the camera the finger asks for,
var goal := 0.0                             # the nearest one with room,
var turn := 0.0                             # and where it is
var up := 1.1
var high := 1.1
var far := 3.9
var t := 0.0
var turns := 0.0                            # s he has been turning round
var shooting := false
var _at := Vector3.ZERO                     # he
var _was := {}
var _from := Transform3D()                  # the picture of the walk: the camera comes from there
var _asked := []
func can() -> bool: return not on and e.sheet == null and not e.with_ball and not e.going and e.view.beside == INF and (e.chute == null or not e.chute.busy()) and e.fade <= 0.0
func open() -> void:
	if not can(): return
	var p := e.me(); var v := e.view; on = true; t = 0.0; turns = 0.0; lens = 0; shooting = false; _asked = []; p.vel = Vector2.ZERO; _at = Vector3(p.pos.x, 0, p.pos.y); _was = {"pos": p.pos, "face": p.face, "yaw": v.yaw, "pitch": v.pitch}
	_from = v.cam.transform; want = atan2(_from.origin.x - _at.x, _from.origin.z - _at.z); up = clampf(_from.origin.y * 0.7, 0.9, 1.5); high = up; goal = seek(want); turn = want; far = Vector2(_from.origin.x - _at.x, _from.origin.z - _at.z).length()
	e.pad.let_go(); e.over.visible = false; _build()
func close() -> void:
	if not on: return
	on = false; var p := e.me(); var v := e.view; box.queue_free(); box = null; frame = null; if pose != null: _end(_was.face); v.chars[0].expression(0)
	p.pos = _was.pos; p.was = p.pos; p.vel = Vector2.ZERO; p.face = _was.face; v.yaw = _was.yaw; v.pitch = _was.pitch; v.show_ = INF; v.jump(); e.over.visible = true
# ---- where the camera stands ----
## How far it can go that way: walls, trunks, the edge of the ground, and nothing low that it would stand in.
func room(a: float, h: float) -> float:
	var d := Vector2(sin(a), cos(a)); var full: float = LENS[lens].far; var o := _at + Vector3.UP * 1.25; var b := o + Vector3(d.x, 0, d.y) * full; b.y = h; var m: float = full * e.street.sight(o, b, StreetView.SKIN); var q := Vector2(_at.x, _at.z); var A: Array = e.street.plan.area
	if d.x != 0.0: m = minf(m, ((A[2] + OUT if d.x > 0.0 else A[0] - OUT) - q.x) / d.x)
	if d.y != 0.0: m = minf(m, ((A[3] + OUT if d.y > 0.0 else A[1] - OUT) - q.y) / d.y)
	for c: Array in e.street.rnd:
		if c[2] < 0.12: continue
		var w := Vector2(c[0], c[1]) - q; var l := w.dot(d); var r: float = c[2] + 0.25; if l <= 0.0 or l > m + r or absf(w.cross(d)) >= r or c[3] + 0.1 < lerpf(1.25, h, l / full): continue
		m = minf(m, l - sqrt(r * r - w.cross(d) ** 2))
	while m > NEAR and not _clear(q + d * m, h): m -= 0.12
	return m
func _clear(p: Vector2, h: float) -> bool:
	var L: Array = e.street.grid.get(Vector2i(floori(p.x / Street.CELL), floori(p.y / Street.CELL)), [[], []])
	for i: int in L[0]: var b: Array = e.street.box[i]; if b[4] < h + 0.15 and b[5] > h - 0.15 and p.x > b[0] - 0.2 and p.x < b[2] + 0.2 and p.y > b[1] - 0.2 and p.y < b[3] + 0.2: return false
	for i: int in L[1]: var c: Array = e.street.rnd[i]; if c[3] > h - 0.15 and p.distance_to(Vector2(c[0], c[1])) < c[2] + 0.2: return false
	return true
## How far it can go and still see him: a post, a chair or an awning between them counts as well. Peep knows them all, so the hole it opens for the walk is not on a photo.
func seen(a: float, h: float, most: float) -> float:
	if e.peep.bits.is_empty() or _free(a, h, most): return most
	var lo := 0.0; var hi := most
	for i in 6:
		var m := (lo + hi) * 0.5
		if _free(a, h, m): lo = m
		else: hi = m
	return lo
func _free(a: float, h: float, m: float) -> bool:
	var d := Vector3(sin(a), 0, cos(a)); var s := Vector3(d.z, 0, -d.x); var eye := _at + d * m + Vector3.UP * lerpf(1.35, h, clampf(m / float(LENS[lens].far), 0.0, 1.0))
	for q: Vector2 in [Vector2(-0.20, 1.15), Vector2(0.20, 1.15), Vector2(0.0, 1.55)]: if e.peep.solid(_at + s * q.x + Vector3.UP * q.y + d * 0.18, eye): return false
	return not e.peep.solid(eye - s * 0.35, eye + s * 0.35)
## The nearest way that has room: first as much as the lens asks for, a little aside; else the one with the most there is.
func seek(a: float) -> float:
	var best := a; var most := -1.0; var n := ceili(PI / 0.08)
	for i in n:
		for s: float in [1.0, -1.0]:
			if i == 0 and s < 0.0: continue
			var b := a + s * i * 0.08; var m := room(b, up); if m >= float(LENS[lens].ask): m = seen(b, up, m)
			if m >= float(LENS[lens].ask): return wrapf(b, -PI, PI)
			if m > most + 0.05: most = m; best = b
		if i * 0.08 > SEEK and most >= NEAR: break
	return wrapf(best, -PI, PI)
## Who walks through between the camera and him: it comes nearer before that, and is never in him.
func _people(a: float, m: float) -> float:
	var g := e.scene as GroundScene; if g == null or g.passers == null: return m
	var d := Vector2(sin(a), cos(a)); var s := m
	for q: Dictionary in g.passers.men: var w := (q.p as Vector2) - Vector2(_at.x, _at.z); var l := w.dot(d); if l > 0.0 and l < m + 0.7 and absf(w.cross(d)) < 0.62: s = minf(s, maxf(l - 0.75, 0.9))
	return s
## Runs after the picture of the street, which has set its own camera.
func step(dt: float) -> void:
	if not on: return
	t += dt; var v := e.view; var L: Dictionary = LENS[lens]; var ask := [snappedf(want, 0.01), snappedf(up, 0.02), lens]; if ask != _asked: _asked = ask; goal = seek(want)
	turn = wrapf(lerp_angle(turn, goal, 1.0 - exp(-dt * 12.0)), -PI, PI); high = lerpf(high, up, 1.0 - exp(-dt * 12.0)); var m := room(turn, high); var s := _people(turn, seen(turn, high, m))
	far = minf(lerpf(far, s, 1.0 - exp(-dt * (9.0 if s < far else 4.0))), maxf(m, 0.6))
	var d := Vector3(sin(turn), 0, cos(turn)); var look := lerpf(1.42, float(L.look), smoothstep(1.3, 2.6, far)) - 0.25 * smoothstep(1.4, UP.y, high); var pos := _at + d * far + Vector3.UP * high; var k := smoothstep(0.0, 0.55, t); var z := v.cam.get_viewport().get_visible_rect().size
	var to := Transform3D(Basis.IDENTITY, pos).looking_at(_at + Vector3.UP * look); v.cam.transform = _from.interpolate_with(to, k); v.cam.fov = lerpf(StreetView.WALK.fov, L.fov, k) * clampf(1.9 / (z.x / maxf(z.y, 1.0)), 1.0, 1.25); v.cam.near = clampf(minf(e.street.room(v.cam.position, 1.6) * StreetView.CLIP, far * 0.35), 0.05, 0.85)
	v.lods[0].step(v.cam.position.distance_to(_at + Vector3.UP))
	if pose != null and pose.n >= ROUND - 1 and absf(wrapf(goal - pose.by, -PI, PI)) > ASIDE: _end(v.chars[0].rotation.y); turns = 0.0
	if pose == null: turns += dt; if absf(wrapf(e.me().face - goal, -PI, PI)) < 0.12 and turns > 0.3 or turns > TURNS: _begin()
	if pose != null: var q := pose.inward(v.cam.position); pose.gaze = q * Vector3(0.62, 0.0, 0.62) + Vector3.UP * lerpf(1.55, q.y, 0.6)          # he looks into the camera
	if frame != null and hint != null: hint.modulate.a = clampf(5.0 - t, 0.0, 1.0)
## He has turned round as he does when somebody speaks to him; from here on the cheers move him, and go on from the pose he stands in.
func _begin() -> void:
	var v := e.view; var face := e.me().face; pose = Pose.new(); pose.at = _at; pose.by = goal; pose.mid = 0.0; add_child(pose); chars = [v.chars[0]]; pose.gaze = Vector3(0, 1.5, 2.0); pose.stand(self, [e.who]); pose.sim.players[0].face = wrapf(face - goal, -PI, PI); for i in 2: pose._snap()
	_hand(v.anims[0], face, pose.figures[0], face - goal); var b := pose.figures[0]; b.tail_p = pose.inward(b.tail_p); b.tail_v = b.tail_v.rotated(Vector3.UP, -goal); v.party = pose
func _end(face: float) -> void:
	var v := e.view; var a := pose.figures[0]; var drawn := v.chars[0].rotation.y; var tail := [pose.at + a.tail_p.rotated(Vector3.UP, pose.by), a.tail_v.rotated(Vector3.UP, pose.by)]; v.fresh(); var b := v.walker(); _hand(a, drawn - pose.by, b, face); b.tail_p = tail[0]; b.tail_v = tail[1]; b.calm = 1.0
	v.party = null; pose.queue_free(); pose = null; e.me().face = wrapf(face, -PI, PI); e.run._snap(); e.run._snap()
## One animator goes on from the pose in which the other has left him, as at the slide (Chute.hand_over).
static func _hand(a: Animator, a_face: float, b: Animator, b_face: float) -> void:
	b.last[0] = (Quaternion(Vector3.UP, a_face).inverse() * a.g[0]).normalized(); for i in range(1, Animator.NB): b.last[i] = (a.g[Animator.PAR[i]].inverse() * a.g[i]).normalized()
	b.last_hips = a.hips; b.key = "street"; b.face_now = b_face; b.tail_p = a.tail_p; b.tail_v = a.tail_v
var chars: Array[CharModel] = []
# ---- what is on the screen ----
var hint: Label
func drag(by: Vector2) -> void: want = wrapf(want - by.x * 2.4, -PI, PI); up = clampf(up + by.y * 2.6, UP.x, UP.y)          # in parts of the height of the picture
func next_lens() -> void: lens = (lens + 1) % LENS.size()
func fit() -> void: if on: box.queue_free(); _build()
func _button(pic: String, word: String, at: Vector2, sz: Vector2, cb: Callable, sub := "", tint := Kit.INK) -> ModeButton: var b := ModeButton.of(pic, word, func() -> void: Wx.ping("ui_ok"); cb.call(), sz, sub, "", tint); b.focus_mode = Control.FOCUS_NONE; box.add_child(b); b.position = at; b.size = sz; return b
func _build() -> void:
	var z := e.get_viewport().get_visible_rect().size; box = Control.new(); box.size = z; e.ui.add_child(box); var a := Kit.safe(e.over); var x := a.position.x + 6.0
	var hand := Control.new(); hand.size = z; box.add_child(hand); hand.gui_input.connect(func(q: InputEvent) -> void: if q is InputEventScreenDrag or q is InputEventMouseMotion and q.button_mask & MOUSE_BUTTON_MASK_LEFT: drag(q.relative / z.y))
	frame = PhotoFrame.of([Roster.title(e.who)], Places.title(e.place), []); frame.size = z; box.add_child(frame)
	var word := func() -> String: return Wx.s("photo.whole") if lens == 0 else Tx.s("photo.lens_" + str(lens))
	var l := _button("rings", Tx.s("photo.lens"), Vector2(x, z.y * 0.5 - 35.0), Vector2(214, 70), next_lens, word.call()); l.pressed.connect(func() -> void: l.sub = word.call(); l.queue_redraw())
	var b := SlantButton.make(Tx.s("back"), func() -> void: Wx.ping("ui_back", 0.6); close(), Vector2(150, 56)); b.fsize = 22; b.focus_mode = Control.FOCUS_NONE; box.add_child(b); b.position = Vector2(a.end.x - 156.0, a.position.y + 8.0); b.size = Vector2(150, 56)
	var p := _button("camera", Tx.s("photo.take"), Vector2(a.end.x - 236.0, z.y * 0.5 - 60.0), Vector2(230, 112), shoot, "", Kit.ORANGE); p.big = true; p.fsize = 38
	hint = Label.new(); hint.text = Wx.s("photo.hint"); hint.add_theme_font_override("font", Kit.bold); hint.add_theme_font_size_override("font_size", 20); hint.add_theme_color_override("font_color", Kit.MIST); hint.add_theme_constant_override("outline_size", 8); hint.add_theme_color_override("font_outline_color", Color(Kit.INK, 0.9)); hint.mouse_filter = Control.MOUSE_FILTER_IGNORE; box.add_child(hint); hint.position = Vector2(x + 8.0, a.position.y + 18.0)
## The buttons go, the picture is drawn as finely as it can be, and comes back as it was.
func shoot() -> void:
	if not on or shooting: return
	shooting = true; Wx.ping("shutter", 0.9); var vp := get_viewport(); var was := [vp.scaling_3d_scale, vp.msaa_3d]; var away := box.get_children().filter(func(n: Node) -> bool: return n != frame and n is CanvasItem and n.visible); var here := box
	for n: CanvasItem in away: n.visible = false
	if Main.inst != null and Main.inst.screens != null: Main.inst.screens.toast_l.t = Main.inst.screens.toast_l.len
	vp.scaling_3d_scale = maxf(was[0], 1.0); vp.msaa_3d = Viewport.MSAA_4X; for i in 2: await RenderingServer.frame_post_draw
	var name_ := Photos.name_of(e.place); var im: Image = null
	if OS.has_feature("web"): Photos.page(name_)
	else: im = vp.get_texture().get_image()
	vp.scaling_3d_scale = was[0]; vp.msaa_3d = was[1]; shooting = false; if not on or not is_instance_valid(here): return
	for n: CanvasItem in away: n.visible = true
	frame.shot(); if im == null: return
	var kept := Photos.give(im, name_); if Main.inst != null and Main.inst.screens != null and kept != "": Main.inst.screens.toast(Tx.s("photo.not") if kept == "-" else Tx.s("photo.kept", [kept.get_file()]))
## Keys and pad. True: it was for the camera.
func key(q: InputEvent) -> bool:
	if not on: return false
	if q is InputEventKey:
		var k: int = q.physical_keycode if q.physical_keycode != 0 else q.keycode
		if k in [KEY_ESCAPE, KEY_P]: close()
		elif k in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]: shoot()
		elif k == KEY_L: next_lens(); fit()
	elif q is InputEventJoypadButton:
		if q.button_index in [JOY_BUTTON_B, JOY_BUTTON_Y]: close()
		elif q.button_index == JOY_BUTTON_A: shoot()
		elif q.button_index == JOY_BUTTON_X: next_lens(); fit()
	return true
