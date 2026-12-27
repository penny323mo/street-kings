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
const LENS := [{"far": 3.9, "look": 1.02, "fov": 42.0, "ask": 3.4}, {"far": 2.15, "look": 1.42, "fov": 38.0, "ask": 1.7}, {"far": 8.0, "look": 2.15, "fov": 50.0, "ask": 4.2}]          # the whole man, from the hips up, with the place: [m from him, what it looks at (m up), degrees, so much room is looked for first], for a man of MAN
const NEAR := 1.25                          # m: nearer than that it does not go; that way is shut then
const MAN := 1.85                           # m
const SEEK := 0.9                           # rad: so far aside it looks for the room it asks for
const UP := Vector2(0.35, 2.75)            # m, how low and how high the camera goes
const SWING := 3.6                          # rad/s: when the next way with room is on the other side of a lane it walks there and is not thrown
const OUT := 4.4                            # m over the edge of the ground: not further out than the camera of the walk
const TURNS := 1.1                          # s at most until he has turned round
const ASIDE := 1.15                         # rad: so far aside he can still look into the camera; further round he turns after it when his cheer is over
var e: Explore
var on := false
var style := ""                             # Party asks for it: everybody his own
var pose: Pose
var box: Control
var frame: Finder
var lens := 0
var tall := 1.0                             # his height in MAN: the camera stands further off and looks higher for a tall one, so that he has his feet and his hair on the photo
var want := 0.0                             # the way from him to the camera the finger asks for,
var goal := 0.0                             # the nearest one with room,
var turn := 0.0                             # and where it is
var up := 1.1
var high := 1.1
var far := 3.9
var span := 3.9                             # these three glide from one lens to the next: how far it may stand,
var fov := 42.0
var aim := 1.02                             # how high it looks
var t := 0.0
var turns := 0.0                            # s he has been turning round
var shooting := false
var _at := Vector3.ZERO                     # he
var _was := {}
var _from := Transform3D()                  # the picture of the walk: the camera comes from there
var _asked := []
var _walls: Array = []; var _all: Array = []                      # he does not move, so only what stands near him is asked, or a phone would have no time for it
var _rounds: Array = []
var _still: Array = []                      # who stands about here
var _known := {}                            # [way, height, lens] -> how much room there is, for seek()
func can() -> bool: return not on and e.sheet == null and not e.with_ball and not e.going and e.view.beside == INF and (e.chute == null or not e.chute.busy()) and e.fade <= 0.0
func open() -> void:
	if not can(): return
	var p := e.me(); var v := e.view; on = true; t = 0.0; turns = 0.0; lens = 0; shooting = false; _asked = []; p.vel = Vector2.ZERO; _at = Vector3(p.pos.x, 0, p.pos.y); _was = {"pos": p.pos, "face": p.face, "yaw": v.yaw, "pitch": v.pitch}
	_gather(); _from = v.cam.transform; want = atan2(_from.origin.x - _at.x, _from.origin.z - _at.z); span = _full(); fov = LENS[0].fov; aim = 1.02 * tall; up = clampf(_from.origin.y * 0.7, 0.9, 1.5); high = up; goal = seek(want); turn = want; far = Vector2(_from.origin.x - _at.x, _from.origin.z - _at.z).length()
	e.pad.let_go(); e.over.visible = false; _build()
func _full() -> float: return float(LENS[lens].far) * (tall if lens < 2 else 1.0)
func _ask() -> float: return float(LENS[lens].ask) * (tall if lens < 2 else 1.0)
func _gather() -> void:
	tall = e.view.chars[0].height / MAN; _known.clear(); var r := float(LENS[2].far) + 1.0; _all = e.street.box.filter(func(b: Array) -> bool: return b[0] < _at.x + r and b[2] > _at.x - r and b[1] < _at.z + r and b[3] > _at.z - r); _walls = _all.filter(func(b: Array) -> bool: return b[6]); _rounds = e.street.rnd.filter(func(c: Array) -> bool: return c[2] >= 0.12 and Vector2(c[0] - _at.x, c[1] - _at.z).length() < r + c[2])
	_still = []; for q: Dictionary in e.scene.locals.values(): if q.node != null and float(q.eye) > 1.25: _still.append(q.p)
func close() -> void:
	if not on: return
	on = false; _page += 1; _as_before(); var p := e.me(); var v := e.view; box.queue_free(); box = null; frame = null; if pose != null: _end(_was.face); v.chars[0].expression(0)
	p.pos = _was.pos; p.was = p.pos; p.vel = Vector2.ZERO; p.face = _was.face; v.yaw = _was.yaw; v.pitch = _was.pitch; v.show_ = INF; v.jump(); e.over.visible = true
# ---- where the camera stands ----
## How far it can go that way: walls, trunks, the edge of the ground, and whatever is as high as the lens. A fence too: the camera of the walk goes through the wire, on a photo it would lie across him.
func room(a: float, h: float, full := _full()) -> float:
	var d := Vector2(sin(a), cos(a)); var o := _at + Vector3.UP * 1.25; var b := o + Vector3(d.x, 0, d.y) * full; b.y = h; var m: float = full * e.street.sight(o, b, StreetView.SKIN, _walls); m = minf(m, full * e.street.sight(Vector3(o.x, h, o.z), b, StreetView.SKIN - 0.04, _all)); var q := Vector2(_at.x, _at.z); var A: Array = e.street.plan.area
	if d.x != 0.0: m = minf(m, ((A[2] + OUT if d.x > 0.0 else A[0] - OUT) - q.x) / d.x)
	if d.y != 0.0: m = minf(m, ((A[3] + OUT if d.y > 0.0 else A[1] - OUT) - q.y) / d.y)
	for c: Array in _rounds:
		var w := Vector2(c[0], c[1]) - q; var l := w.dot(d); var r: float = c[2] + 0.25; if l <= 0.0 or l > m + r or absf(w.cross(d)) >= r or c[3] + 0.1 < minf(h, lerpf(1.25, h, l / full)): continue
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
	var d := Vector3(sin(a), 0, cos(a)); var s := Vector3(d.z, 0, -d.x); var eye := _at + d * m + Vector3.UP * lerpf(1.35, h, clampf(m / _full(), 0.0, 1.0))
	for q: Vector2 in [Vector2(-0.20, 1.15), Vector2(0.20, 1.15), Vector2(0.0, 1.55)]: if e.peep.solid(_at + s * q.x + Vector3.UP * q.y + d * 0.18, eye): return false
	return not e.peep.solid(eye - s * 0.35, eye + s * 0.35)
func _open(b: float) -> float:
	var k := [roundi(wrapf(b, -PI, PI) * 50.0), roundi(up * 10.0), lens]; if _known.has(k): return _known[k]
	var m := room(b, up); if m >= _ask(): m = _past(b, seen(b, up, m))
	_known[k] = m; return m
## Nobody who stands there turns his back to the camera right in front of him. Only the way it looks for asks this: when a finger goes past somebody the camera does not start forward and back.
func _past(a: float, m: float) -> float:
	var d := Vector2(sin(a), cos(a))
	for q: Vector2 in _still: var w := q - Vector2(_at.x, _at.z); var l := w.dot(d); if l > 0.0 and l < m and absf(w.cross(d)) < 0.30 + 0.55 * (m - l) / m: m = maxf(l - 0.75, 0.6)
	return m
## No corner of a house right before the lens, or a quarter of the picture is wall.
func _wide(a: float, m: float) -> bool:
	if e.peep.bits.is_empty(): return true
	var d := Vector3(sin(a), 0, cos(a)); var s := Vector3(d.z, 0, -d.x); var eye := _at + d * m + Vector3.UP * lerpf(1.35, up, clampf(m / _full(), 0.0, 1.0)); var l := minf(m, 3.0)
	for k: float in [-0.62, -0.35, 0.35, 0.62]: if e.peep.solid(eye, eye + (s * k - d) * l): return false
	return true
## The nearest way that has room: first as much as the lens asks for, a little aside; else the one with the most there is.
func seek(a: float) -> float:
	var best := a; var most := -1.0; var n := ceili(PI / 0.08); var tight := INF
	for i in n:
		for s: float in [1.0, -1.0]:
			if i == 0 and s < 0.0: continue
			var b := a if i == 0 else snappedf(a, 0.04) + s * i * 0.08; var m := _open(b)
			if m >= _ask():
				if _wide(b, m): return wrapf(b, -PI, PI)
				if tight == INF: tight = b
			if m > most + 0.05: most = m; best = b
		if i * 0.08 > SEEK and tight != INF: return wrapf(tight, -PI, PI)
		if i * 0.08 > SEEK and most >= NEAR: break
	return wrapf(best if tight == INF else tight, -PI, PI)
## Who walks by has a circle round him the camera stays out of, on the side where it stands: there he crosses the picture as in any street, and it neither goes through him nor starts towards the player. Over a head it may stand.
const HEAD := 2.0
func _people(m: float, r: float) -> float:
	var g := e.scene as GroundScene; if g == null or g.passers == null or high > HEAD: return m
	var d := Vector2(sin(turn), cos(turn)); var most := -1.0
	for q: Dictionary in g.passers.men:
		var w := (q.p as Vector2) - Vector2(_at.x, _at.z); var l := w.dot(d); var c := absf(w.cross(d)); if c >= r or l <= 0.0: continue
		var k := sqrt(r * r - c * c); if absf(m - l) >= k: continue
		if most < 0.0: most = room(turn, high, span + 1.2)
		m = l + k if (far >= l and l + k <= most) or l - k < 0.6 else l - k
	return m
## Runs after the picture of the street, which has set its own camera.
func step(dt: float) -> void:
	if not on: return
	t += dt; var v := e.view; var L: Dictionary = LENS[lens]; var glide := 1.0 - exp(-dt * 5.0); span = lerpf(span, _full(), glide); fov = lerpf(fov, L.fov, glide); var ask := [snappedf(want, 0.01), snappedf(up, 0.02), lens]; if ask != _asked: _asked = ask; goal = seek(want)
	# It follows the finger a little late, and what is in the way there counts already: so it comes nearer before the corner of a house and does not jump at it.
	var tip := lerpf(high, up, 1.0 - exp(-dt * 9.0)); var over := room(turn, tip, span)          # up and down past the top of a fence, too
	if far <= over + 0.12 or t < 0.3: high = tip
	var next := wrapf(turn + clampf(wrapf(goal - turn, -PI, PI) * (1.0 - exp(-dt * 7.5)), -SWING * dt, SWING * dt), -PI, PI); var there := room(next, high, span)
	if far <= there + 0.12 or t < 0.3: turn = next          # else it comes nearer first and goes round then
	var m := room(turn, high, span); var s := _people(seen(turn, high, m), 1.0); var off := clampf(wrapf(goal - turn, -PI, PI), -0.6, 0.6)
	s = minf(s, minf(there, over)); for k: float in [0.4, 0.8, 1.2]: if absf(off) > 0.01: s = minf(s, room(turn + off * k, high, span))
	far = _people(minf(far + clampf((s - far) * (1.0 - exp(-dt * (18.0 if s < far else 3.5))), -14.0 * dt, 9.0 * dt), maxf(m, 0.6)), 0.58)
	var d := Vector3(sin(turn), 0, cos(turn)); var look := tall * lerpf(lerpf(1.42, 1.42 if lens == 1 else 1.02, smoothstep(1.3, 2.6, far)), L.look, smoothstep(3.0, 7.0, far)) - 0.25 * smoothstep(1.4, UP.y, high); aim = lerpf(aim, look, 1.0 - exp(-dt * 10.0)); var pos := _at + d * far + Vector3.UP * high; var k := smoothstep(0.0, 0.55, t); var z := v.cam.get_viewport().get_visible_rect().size
	var to := Transform3D(Basis.IDENTITY, pos).looking_at(_at + Vector3.UP * aim); v.cam.transform = _from.interpolate_with(to, k); v.cam.fov = lerpf(StreetView.WALK.fov, fov, k) * clampf(1.9 / (z.x / maxf(z.y, 1.0)), 1.0, 1.25); v.cam.near = clampf(minf(e.street.room(v.cam.position, 1.6) * StreetView.CLIP, far * 0.35), 0.05, 0.85)
	v.lods[0].step(v.cam.position.distance_to(_at + Vector3.UP))
	if pose != null and pose.n >= ROUND - 1 and absf(wrapf(goal - pose.by, -PI, PI)) > ASIDE: _end(v.chars[0].rotation.y); turns = 0.0
	if pose == null: turns += dt; if absf(wrapf(e.me().face - goal, -PI, PI)) < 0.12 and turns > 0.3 or turns > TURNS: _begin()
	if pose != null: var q := pose.inward(v.cam.position); pose.gaze = q * Vector3(0.62, 0.0, 0.62) + Vector3.UP * lerpf(1.55, q.y, 0.6)          # he looks into the camera
	var told := clampf(5.0 - t, 0.0, 1.0); if frame != null and frame.tip_a != told: frame.tip_a = told; frame.queue_redraw()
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
func drag(by: Vector2) -> void: want = wrapf(want - by.x * 2.4, -PI, PI); up = clampf(up + by.y * 2.6, UP.x, UP.y)          # in parts of the height of the picture
func next_lens() -> void:
	lens = (lens + 1) % LENS.size(); if frame != null: frame.queue_redraw()
func fit() -> void: if on: box.queue_free(); _build()
## The frame, the three things to press and the line that says how, in one go: first all shapes, then all words by their size. Each by itself they cost the renderer 14 orders, and there are 80 for the whole picture; so it is 5.
class Finder extends PhotoFrame:
	var keys: Array = []                    # {b: what is pressed, pic, word, sub: () -> String, tint}
	var tip := ""
	var tip_a := 1.0
	var bare := false                       # as it comes on the photo
	func key(at: Rect2, pic: String, word: String, cb: Callable, tint := Kit.INK, sub := Callable()) -> void:
		var b := Button.new(); b.focus_mode = FOCUS_NONE; b.position = at.position; b.size = at.size; add_child(b); b.pressed.connect(cb); b.button_down.connect(queue_redraw); b.button_up.connect(queue_redraw); keys.append({"b": b, "pic": pic, "word": word, "sub": sub, "tint": tint})
		for s: String in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]: b.add_theme_stylebox_override(s, StyleBoxEmpty.new())
	func _draw() -> void:
		Kit.hold(); super()
		if not bare:
			for k: Dictionary in keys: _key(k)
			if tip_a > 0.0: var a := Kit.safe(self).position + Vector2(6, 8); Kit.panel(self, Rect2(a, Vector2(Kit.width(tip, 22) + 44.0, 44)), Color(Kit.INK, 0.80 * tip_a)); Kit.text(self, tip, a + Vector2(22, 22), 22, Color(Kit.MIST, tip_a), null, 0)
		Kit.waiting.sort_custom(func(p: Array, q: Array) -> bool: return p[3] < q[3]); Kit.flush(self)
	func _key(k: Dictionary) -> void:
		var q := Rect2(k.b.position, k.b.size); var c: Color = k.tint; if k.b.button_pressed: c = c.lightened(0.25)
		var m := q.get_center(); Kit.panel(self, Rect2(q.position + Vector2(5, 6), q.size), Color(0, 0, 0, 0.32)); Kit.panel(self, q, Color(c, 0.96))
		if k.tint != Kit.INK: var h := q.size.y * 0.29; var w := Kit.width(k.word, 32); var x := m.x - (w + h * 2.0 + 16.0) * 0.5; Glyph.draw(self, k.pic, Vector2(x + h, m.y), h, Color.WHITE, c); Kit.text(self, k.word, Vector2(x + h * 2.0 + 16.0, m.y), 32, Color.WHITE, null, 0)
		elif k.pic != "": var cut := q.size.y * 0.22; Ink.plate(self, PackedVector2Array([q.position + Vector2(cut, 0), q.position + Vector2(cut + 7.0, 0), q.position + Vector2(7.0, q.size.y), q.position + Vector2(0, q.size.y)]), Kit.ORANGE); Glyph.draw(self, k.pic, Vector2(q.position.x + 50.0, m.y), 19.0, Kit.GOLD, c); Kit.text(self, k.word, Vector2(q.position.x + 84.0, m.y - 15.0), 22, Kit.MIST, null, 0); Kit.text(self, k.sub.call(), Vector2(q.position.x + 84.0, m.y + 16.0), 22, Kit.GOLD, null, 0, 0, Kit.INK, q.size.x - 100.0)
		else: Kit.text(self, k.word, m, 22, Kit.MIST)
func _word() -> String: return Wx.s("photo.whole") if lens == 0 else Tx.s("photo.lens_" + str(lens))
func _build() -> void:
	var z := e.get_viewport().get_visible_rect().size; box = Control.new(); box.size = z; e.ui.add_child(box); var a := Kit.safe(e.over)
	var hand := Control.new(); hand.size = z; box.add_child(hand); hand.gui_input.connect(func(q: InputEvent) -> void: if q is InputEventScreenDrag or q is InputEventMouseMotion and q.button_mask & MOUSE_BUTTON_MASK_LEFT: drag(q.relative / z.y))
	var f := PhotoFrame.of([Roster.title(e.who)], Places.title(e.place), []); frame = Finder.new(); frame.mouse_filter = Control.MOUSE_FILTER_IGNORE; frame.names = f.names; frame.place = f.place; frame.day = f.day; frame.tip = Wx.s("photo.hint"); f.free(); frame.size = z; frame.bare = shooting; box.add_child(frame)
	frame.key(Rect2(a.position.x + 6.0, z.y * 0.5 - 38.0, 226, 76), "rings", Tx.s("photo.lens"), func() -> void: Wx.ping("ui_ok"); next_lens(), Kit.INK, _word)
	frame.key(Rect2(a.end.x - 156.0, a.position.y + 8.0, 150, 56), "", Tx.s("back"), func() -> void: Wx.ping("ui_back", 0.6); close())
	frame.key(Rect2(a.end.x - 236.0, z.y * 0.5 - 60.0, 230, 112), "camera", Tx.s("photo.take"), shoot, Kit.ORANGE)
## In the walk whoever is right before the lens dissolves into dots (Thin). On a photo he is there, or not at all.
const CLEAR := 2.0                          # m from the lens
func _whole() -> void:
	for m in e.thin.mats: m.set_shader_parameter("thin", Vector2(0.0, 0.01))
	var g := e.scene as GroundScene; var c := e.view.cam.position; e.thin.now = Vector2.ZERO; if g == null or g.passers == null: return          # after the photo it is as in the walk again
	for q: Dictionary in g.passers.men: if (q.p as Vector2).distance_to(Vector2(c.x, c.z)) < CLEAR: q.mat.set_shader_parameter("thin", Vector2(90.0, 91.0))
## While a photo is drawn the picture is finer. It is put back by whatever comes first: the photo, the page that is closed, the street that is thrown away; what a new match or AutoQuality has set in between stays.
var _plain := []                            # [viewport, scaling, anti-aliasing] as they were; empty when no photo is drawn
var _page := 0                              # which page of the finder this is: the photo of one that has been closed does not come out in the next
func _finer() -> void:
	var vp := get_viewport(); _plain = [vp, vp.scaling_3d_scale, vp.msaa_3d]; vp.scaling_3d_scale = maxf(vp.scaling_3d_scale, 1.0); vp.msaa_3d = Viewport.MSAA_4X
func _as_before() -> void:
	shooting = false; if _plain.is_empty(): return
	var vp: Viewport = _plain[0]
	if is_equal_approx(vp.scaling_3d_scale, maxf(_plain[1], 1.0)) and vp.msaa_3d == Viewport.MSAA_4X: vp.scaling_3d_scale = _plain[1]; vp.msaa_3d = _plain[2]
	_plain = []
func _exit_tree() -> void: _as_before()          # nobody comes back to shoot() then
## The buttons go, the picture is drawn as finely as it can be, and comes back as it was.
func shoot() -> void:
	if not on or shooting: return
	shooting = true; var mine := _page; Wx.ping("shutter", 0.9); frame.bare = true; frame.queue_redraw()
	if Main.inst != null and Main.inst.screens != null: Main.inst.screens.toast_l.t = Main.inst.screens.toast_l.len
	_whole(); _finer()
	for i in 2:
		await RenderingServer.frame_post_draw
		if mine != _page: return          # closed meanwhile: no photo
	var name_ := Photos.name_of(e.place); var im: Image = null
	if OS.has_feature("web"): Photos.page(name_)
	else: im = get_viewport().get_texture().get_image()
	_as_before(); frame.bare = false; frame.shot(); if im == null: return
	var kept := Photos.give(im, name_); if Main.inst != null and Main.inst.screens != null and kept != "": Main.inst.screens.toast(Tx.s("photo.not") if kept == "-" else Tx.s("photo.kept", [kept.get_file()]))
## Keys and pad. True: it was for the camera.
func key(q: InputEvent) -> bool:
	if not on: return false
	if q is InputEventKey:
		var k: int = q.physical_keycode if q.physical_keycode != 0 else q.keycode
		if k in [KEY_ESCAPE, KEY_P]: close()
		elif k in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]: shoot()
		elif k == KEY_L: next_lens()
	elif q is InputEventJoypadButton:
		if q.button_index in [JOY_BUTTON_B, JOY_BUTTON_Y]: close()
		elif q.button_index == JOY_BUTTON_A: shoot()
		elif q.button_index == JOY_BUTTON_X: next_lens()
	return true
