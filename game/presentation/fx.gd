class_name Fx
extends Node3D
## What every basketball action looks like at the moment it happens (CR-028 D). All of it is drawn by Pop in one call; only the ribbon behind the ball and the focus lines are extra.
var pop := Pop.new()
var trail := MeshInstance3D.new()
var im := ImmediateMesh.new()
var pts: Array[Vector3] = []
var hot := 0.0                                            # > 0: the shot was timed perfectly, the ball burns
var on := true
var focus := FocusLines.new()
var tr := {"c": Color(1, 1, 1, 0), "w": 0.0, "n": 0}        # ribbon: colour, half width, length in frames
var tr_left := 0.0                                        # seconds it still shows; the flight of a pass or a shot keeps it alive
var ember := 0.0
const CALM := Vector4(1, 1, 1, 0)
static var dark := CALM                                   # what the shaders of the place were told last (CR-140)
const REST := 2.2                           # s of ordinary light before a small one may follow
var h_col := Color.WHITE; var h_far := 0.0; var h_hold := 0.0; var h_out := 0.4; var h_t := 99.0
var edge := EdgeGlow.new()
const RIM := Vector3(0, Court.HOOP_Y, 0)
const ULT_COL := {"phantom": Color("7de3ff"), "rain": Color("ffd257"), "bull": Color("ff6a3d"), "sky": Color("b79bff"), "gift": Color("6ff0b4"), "quake": Color("ffa52e"),
	"shadow": Color("5b86ff"), "still": Color("e2ecff"), "net": Color("2fd3dc"), "gate": Color("c9d64a"), "comet": Color("ff74c4"), "glide": Color("f6e3b4")}
const DUST := {"macau": Color(0.90, 0.83, 0.74, 0.70), "harbor": Color(0.70, 0.86, 1.0, 0.62), "kuniam": Color(0.86, 0.90, 0.88, 0.66), "rooftop": Color(0.96, 0.87, 0.72, 0.70), "coloane": Color(0.78, 0.82, 0.86, 0.60)}

func _ready() -> void:
	add_child(pop); var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.vertex_color_use_as_albedo = true; m.cull_mode = BaseMaterial3D.CULL_DISABLED; m.no_depth_test = false
	trail.mesh = im; trail.material_override = m; trail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(trail)
	var l := CanvasLayer.new(); l.layer = 0; add_child(l); l.add_child(focus); l.add_child(edge)
func _exit_tree() -> void: _tell(CALM)
## The first drawing of a shader makes a browser stop for 0.1 s: everything is drawn once, unseen, before play starts.
func warm(at: Vector3) -> void:
	for k: int in Pop.K.values(): pop.add(k, at, 0.02, 0.02, 0.4, Color(1, 1, 1, 0.004))
	focus.show_at(Vector2(0.5, 0.5), 0.004, 0.3, Color.WHITE)

# ---------------------------------------------------------------- pieces
func wet() -> bool: return Stage.now == "harbor"
func dust(at: Vector3, n: int, speed: float, size: float, dir := Vector3.ZERO) -> void:
	if not on: return
	var c: Color = DUST[Stage.now]
	for i in n: var a := TAU * (i + randf() * 0.8) / n; var o := Vector3(cos(a), 0, sin(a)); pop.add(Pop.K.PUFF, Vector3(at.x, 0.05, at.z) + o * 0.08, size * 0.30, size * randf_range(0.7, 1.15), randf_range(0.30, 0.52), c, (o * (0.5 if dir != Vector3.ZERO else 1.0) + dir) * speed * randf_range(0.6, 1.1) + Vector3(0, 0.35, 0), -1.0)
	if wet(): for i in n + 2: var a := randf() * TAU; pop.add(Pop.K.GLINT, Vector3(at.x, 0.05, at.z), 0.05, 0.02, randf_range(0.28, 0.5), Color(0.82, 0.94, 1.0, 0.9), Vector3(cos(a) * speed * 0.9, randf_range(1.2, 2.6), sin(a) * speed * 0.9) + dir * speed, 9.0)
func burst(at: Vector3, col: Color, n: int, speed: float, size := 0.07, up := 0.4, life := 0.5) -> void:
	if not on: return
	for i in n: var v := Vector3(randfn(0.0, 1.0), randfn(0.0, 1.0) + up, randfn(0.0, 1.0)).normalized() * speed * randf_range(0.4, 1.0); pop.add(Pop.K.GLINT if size < 0.09 else Pop.K.PUFF, at, size * 0.9, size * 0.35, life * randf_range(0.7, 1.1), col, v, 7.0)
func ring(at: Vector3, col: Color, r := 1.4) -> void:
	if on: pop.add(Pop.K.SHOCK if at.y < 0.2 and r > 0.8 else Pop.K.RING, at, r * 0.12, r, 0.45 + 0.06 * r, col, Vector3.ZERO, 0.0, true, 0.0)
func halo(at: Vector3, col: Color, r: float, life := 0.26, from := 0.15) -> void:          # a ring that faces the camera
	if on: pop.add(Pop.K.RING, at, r * from, r, life, col)
func still(p: Vector3, d: Vector3, w: float, c: Color, life: float) -> void:          # drawn anew every frame
	if on: pop.hold(p, d, w, c, life)
func line(p: Vector3, d: Vector3, v: Vector3, w: float, c: Color, life: float, wait := 0.0) -> void:
	if on: pop.streak(p, d, v, w, c, life, wait)
## Rays from a point, flat to the screen: the comic-book impact.
func rays(at: Vector3, n: int, r0: float, len_: float, speed: float, w: float, cols: Array, life: float) -> void:
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null; var x := cam.global_basis.x if cam else Vector3.RIGHT; var y := cam.global_basis.y if cam else Vector3.UP
	for i in n: var a := TAU * (i + randf() * 0.7) / n; var d := x * cos(a) + y * sin(a); var l := len_ * randf_range(0.55, 1.2); line(at + d * (r0 + l), d * l, d * speed, w, cols[i % cols.size()], life * randf_range(0.7, 1.1))
func bang(at: Vector3, r: float, c: Color, life := 0.32) -> void: if on: pop.add(Pop.K.BANG, at, r * 0.55, r, life, c, Vector3.ZERO, 0.0, false, 0.0)
func slash(at: Vector3, r: float, c: Color, flat := false, life := 0.30, turn := NAN) -> void: if on: pop.add(Pop.K.SLASH, at, r * 0.8, r, life, c, Vector3.ZERO, 0.0, flat, turn)
func glow(at: Vector3, r: float, c: Color, life := 0.3) -> void: if on: pop.add(Pop.K.GLOW, at, r, r * 1.3, life, c)
## The place round the players goes dark for a moment and takes a colour: light needs a dark page. A weaker call never ends a stronger one, and a small one does not come straight after another: the place has to be seen as it is in between.
func quiet(c: Color, far: float, hold: float, out := 0.40) -> void:
	if not on or _dim() > far or far < 0.70 and h_t >= h_hold + h_out and h_t < h_hold + h_out + REST: return
	h_col = c; h_far = far; h_hold = hold; h_out = out; h_t = 0.045 if _dim() > 0.02 else 0.0
func _dim() -> float: return h_far * smoothstep(-0.01, 0.06, h_t) * (1.0 - smoothstep(h_hold, h_hold + h_out, h_t))
## Another picture begins, and it is about somebody and not about the light: the day comes back at once (CR-191).
func day(out := 0.14) -> void: var k := _dim(); if k > 0.0 and h_t < h_hold + h_out: h_far = k; h_hold = 0.06; h_t = 0.06; h_out = minf(out, h_out)
static func _tell(v: Vector4) -> void: if v != dark: dark = v; RenderingServer.global_shader_parameter_set("hush", v)
func beam(at: Vector3, c: Color, w: float, h: float, life := 0.5, wait := 0.0) -> void: if on: pop.add(Pop.K.BEAM, at, w, h, life, c, Vector3.ZERO, 0.0, false, 0.0, wait)          # stands on `at`
func fire(at: Vector3, c: Color, r: float, life: float, v := Vector3.ZERO, lean := 0.0, wait := 0.0) -> void: if on: pop.add(Pop.K.FLAME, at, r, r * 0.45, life, c, v, 0.0, false, lean, wait)
func bolt(a: Vector3, b: Vector3, c: Color, w := 0.45, life := 0.26, wait := 0.0) -> void: if on: pop.bolt(a, b, w, c, life, wait)
func bolts(at: Vector3, n: int, len_: float, c: Color, life := 0.28) -> void:          # out of one place, flat to the screen
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null; var x := cam.global_basis.x if cam else Vector3.RIGHT; var y := cam.global_basis.y if cam else Vector3.UP
	for i in n: var a := TAU * (i + randf() * 0.7) / n; var d := x * cos(a) + y * sin(a); bolt(at + d * 0.12, at + d * len_ * randf_range(0.7, 1.15), c, 0.34 * len_, life * randf_range(0.8, 1.2), 0.03 * (i % 3))
func floor_light(at: Vector3, c: Color, r: float, life: float) -> void: if on: for k in 2: pop.add(Pop.K.GLOW, Vector3(at.x, 0.022 + 0.002 * k, at.z), r * 0.6, r * (1.25 - 0.5 * k), life, c, Vector3.ZERO, 0.0, true, 0.0)
## The crown of the street over the head of the man who has just done it. He wears it: it goes with him, and it is there only while one sees his head and no thumb is in the way (CR-154). A crown of its own in the corner of the picture says nothing. Gold for one's own side, red for the others.
const CROWN_T := 1.25
const CROWN_R := 0.40                        # m, half of it across
const CROWN_MOST := 0.062                    # and that share of the height of the picture at the most: over a man near the camera it hid the basket
var worn: Array = []                         # {id: who, c: its colour, t: for how long, big: of his sport, seen: 0..1, p: the piece once it has been drawn, at: where}
var thumbs := Callable()                     # gives the buttons and the stick on the screen as [centre, radius], not valid while there are none
func king(p: PlayerSim) -> void: if p: crown(p.id, p.team == 0)
func crown(id: int, own := true) -> void: if on and id >= 0: worn = worn.filter(func(w: Dictionary) -> bool: return w.id != id); worn.append({"id": id, "c": Kit.GOLD if own else Kit.RED, "t": 0.0, "big": pop.big, "seen": 0.0, "p": []})
func wear(chars: Array, cam: Camera3D, dt: float) -> void:
	if worn.is_empty(): return
	if not on: worn.clear(); return
	var size_ := cam.get_viewport().get_visible_rect().size; var btn: Array = thumbs.call() if thumbs.is_valid() else []; var up := cam.global_basis.y
	for w: Dictionary in worn.duplicate():
		w.t += dt; if w.t >= CROWN_T or w.id >= chars.size(): _off(w); continue
		var ch: Node3D = chars[w.id]; var tall: float = ch.get("height"); var head := skull(ch, tall); var free := ch.visible and not cam.is_position_behind(head); var px := cam.unproject_position(head).distance_to(cam.unproject_position(head + up)) if free else 1e9
		var r := minf(CROWN_R * w.big, size_.y * CROWN_MOST / maxf(px, 1.0)); var at := head + Vector3.UP * (tall * 0.12 + 0.05 + r)
		if free:
			var c := cam.unproject_position(at); var q := r * px; free = Rect2(Vector2.ZERO, size_).has_point(cam.unproject_position(head)) and Rect2(Vector2.ZERO, size_).grow(-q * 0.6).has_point(c) and btn.all(func(b: Array) -> bool: return c.distance_to(b[0]) > float(b[1]) + q * 0.85)
		if w.p.is_empty():
			if not free: continue
			if w.t > CROWN_T * 0.6: _off(w); continue
			var was := pop.big; pop.big = w.big; pop.add(Pop.K.CROWN, at, 0.06, 0.40, CROWN_T - w.t, w.c, Vector3(0, 0.12, 0), 0.0, false, 0.0); w.p = pop.newest(); halo(at, Color(w.c as Color, 0.9), r * 2.4 / w.big, 0.30); pop.big = was; w.seen = 1.0
		w["at"] = at; w.seen = move_toward(w.seen, 1.0 if free else 0.0, dt / 0.12); if not pop.carry(w.p, at, Color(w.c as Color, w.seen), r): _off(w)
## Where the head really is: he bends and leans, and a crown at the height of a man who stands upright was over somebody else's.
static func skull(ch: Node3D, tall: float) -> Vector3: return ch.skel.global_transform * ch.skel.get_bone_global_pose(ch.skel.find_bone("head")).origin if ch is CharModel else ch.global_position + Vector3.UP * tall * 0.88
func _off(w: Dictionary) -> void:
	worn.erase(w)
	if not w.p.is_empty(): pop.carry(w.p, Vector3(0, -99, 0), Color(w.c as Color, 0.0))
## Paint on the ground in the colour of the side, for the best of what one can do with the crown of the street in it. It dries and goes.
func paint(at: Vector3, c: Color, r: float, king := false, life := 1.9) -> void:
	if not on: return
	pop.add(Pop.K.SPLAT, Vector3(at.x, 0.018, at.z), r * 0.25, r, life, Color(c, 0.86), Vector3.ZERO, 0.0, true); if king: pop.add(Pop.K.CROWN, Vector3(at.x, 0.024, at.z), r * 0.10, r * 0.40, life, Color(1, 1, 1, 0.95), Vector3.ZERO, 0.0, true, PI, 0.05)
## Whose light it is (CR-197): ours as it is written, theirs just as bright, but red, and never so pale that it is pink. White stays white. Set by the event that is drawn.
var ours := true
var hot_ours := true                         # whose shot the ball burns from
static func tint(c: Color, own: bool) -> Color: return c if own or c.s < 0.25 else Color.from_hsv(Kit.RED.h, maxf(c.s, 0.68), c.v, c.a)
func lit(c: Color) -> Color: return tint(c, ours)
func confetti(at: Vector3, n := 30) -> void:
	if not on: return
	for i in n: pop.add(Pop.K.PAPER, at, 0.055, 0.055, randf_range(0.9, 1.6), [lit(Kit.GOLD), lit(Kit.TEAL), lit(Kit.ORANGE), Kit.MIST][i % 4], Vector3(randfn(0.0, 2.2), randf_range(1.5, 5.0), randfn(0.0, 2.2)), 5.0)
func flashes(spots: Array, n: int) -> void:                   # telephones in the crowd
	if not on or spots.is_empty(): return
	for i in n: var p: Vector3 = spots.pick_random() + Vector3(randf_range(-0.2, 0.2), 0.12, 0.0); var w := randf() * 1.3; pop.add(Pop.K.GLINT, p, 0.10, 0.46, 0.17, Color.WHITE, Vector3.ZERO, 0.0, false, 0.0, w); pop.add(Pop.K.GLOW, p, 0.55, 0.55, 0.20, Color(0.92, 0.96, 1.0, 0.8), Vector3.ZERO, 0.0, false, 0.0, w)
func lines_to(at: Vector3, power: float, secs: float, c := Color.WHITE) -> void:              # focus lines towards a place on the court
	if not on or not is_inside_tree(): return
	var cam := get_viewport().get_camera_3d(); if cam and not cam.is_position_behind(at): focus.show_at(cam.unproject_position(at) / get_viewport().get_visible_rect().size, power, secs, c)
func ribbon(c: Color, w: float, n: int, secs: float) -> void: tr = {"c": c, "w": w, "n": n}; tr_left = secs; pts.clear()

# ---------------------------------------------------------------- baskets
const NIGHT := Color(0.20, 0.22, 0.46)                     # what is left of the light when the place goes dark
const HOME := Vector3(0, 0, 0.45)                           # the ground under the ring
func swish_fx(three: bool, side := Color.WHITE) -> void:                          # nothing but net: needles straight down through the ring, light over the ring, a few drops
	for i in 12: var a := TAU * i / 12.0; var r := randf_range(0.05, 0.24); line(RIM + Vector3(cos(a) * r, 0.42, sin(a) * r), Vector3(0, 0.38, 0), Vector3(0, -7.5, 0), 0.020, Color(1, 1, 1, 0.95) if i % 3 else lit(Kit.GOLD), 0.28, i % 4 * 0.012)
	ring(RIM, Color.WHITE, 1.0); ring(RIM + Vector3(0, -0.42, 0), lit(Kit.GOLD), 0.62); burst(RIM + Vector3(0, -0.45, 0), Color.WHITE, 14, 3.0, 0.06, -0.6, 0.55); glow(RIM, 1.5, lit(Color(1, 0.9, 0.6, 0.8)), 0.40); beam(HOME, Color(side.lerp(Color.WHITE, 0.25), 0.90), 1.25, 6.0, 0.60); ring(HOME + Vector3(0, 0.03, 0), side, 2.6); floor_light(HOME, Color(side, 0.75), 3.0, 0.7)
	if three:
		quiet(NIGHT, 0.62, 0.45); beam(HOME, Color(lit(Kit.GOLD), 1.0), 2.0, 8.0, 0.90); halo(RIM, lit(Kit.GOLD), 2.3, 0.42); bolts(RIM, 5, 2.0, lit(Kit.GOLD), 0.34); ring(RIM, lit(Kit.GOLD), 1.9); rays(RIM + Vector3(0, -0.1, 0), 22, 0.6, 0.55, 9.0, 0.045, [lit(Kit.GOLD), Color.WHITE, side], 0.40); confetti(RIM, 44); paint(Vector3(0, 0, 1.9), side, 2.7, true, 2.4)
		for i in 10: var a := TAU * i / 10.0; fire(RIM + Vector3(cos(a) * 0.34, 0.10, sin(a) * 0.34), lit(Kit.ORANGE), 0.52, 0.60, Vector3(cos(a) * 0.5, 1.5, sin(a) * 0.5), 0.0, 0.06 * (i % 5))
func rim_fx(side := Color.WHITE) -> void: burst(RIM, lit(Kit.ORANGE), 14, 3.4, 0.07, 0.5, 0.45); ring(RIM, lit(Kit.ORANGE), 0.9); halo(RIM, Color.WHITE, 1.0, 0.28); beam(HOME, Color(side.lerp(Color.WHITE, 0.25), 0.80), 1.05, 5.4, 0.50); ring(HOME + Vector3(0, 0.03, 0), side, 2.1)
## Play is stopped here: a cross on the floor, two rings that run out from it, a light over it.
func whistle(at: Vector3, c: Color) -> void:
	if not on: return
	for k in 2: pop.add(Pop.K.SHOCK, Vector3(at.x, 0.03, at.z), 0.12, 1.5 + 1.1 * k, 0.45 + 0.20 * k, Color(c if k == 0 else Color.WHITE, 0.9), Vector3.ZERO, 0.0, true)
	for t: float in [PI * 0.25, -PI * 0.25]: var d := Vector3(cos(t), 0, sin(t)); line(Vector3(at.x, 0.05, at.z), d * 1.15, Vector3.ZERO, 0.12, c, 0.85)
	floor_light(at, Color(c, 0.85), 2.4, 0.8); beam(at, Color(c, 0.7), 0.5, 3.2, 0.45); quiet(NIGHT, 0.45, 0.30, 0.45)
func layup_fx(fancy: bool, side: Color) -> void:                          # soft: ribbons that turn round the ring with the ball and fall with it
	var c := lit(Kit.GOLD) if fancy else side
	for i in 30 if fancy else 20:
		var a := TAU * i / 12.0; var q := Vector3(cos(a), 0, sin(a)); var tan_ := Vector3(-q.z, -0.22, q.x); line(RIM + q * (0.36 + 0.12 * (i % 2)) + Vector3(0, 0.16 - 0.022 * i, 0), tan_ * 0.27, tan_ * 2.6 + q * 1.0, 0.052, c if i % 2 else Color.WHITE, 0.46, i * 0.011)
	ring(RIM, c, 1.15); halo(RIM + Vector3(0, 0.05, 0), Color(c, 0.9), 1.25, 0.34, 0.4); burst(RIM + Vector3(0, -0.3, 0), c, 14, 2.8, 0.075, 0.2, 0.55); glow(RIM, 1.3, Color(c, 0.75), 0.36); beam(HOME, Color(side.lerp(Color.WHITE, 0.25), 0.82), 1.10, 5.4, 0.52); ring(HOME + Vector3(0, 0.03, 0), side, 2.3); if fancy: quiet(NIGHT, 0.40, 0.25); paint(Vector3(0, 0, 1.6), side, 1.9)
func dunk_fx(big: bool, side := Kit.GOLD) -> void:                             # everything at once: the place goes dark, impact, rays, ring, the ground breaks open in the colour of the side
	quiet(NIGHT, 0.86 if big else 0.72, 0.62 if big else 0.42); var f := HOME + Vector3(0, 0.03, 0)
	bang(RIM + Vector3(0, 0.05, 0.1), 2.3 if big else 1.75, lit(Kit.GOLD), 0.36); rays(RIM, 34, 0.6, 1.0, 14.0, 0.062, [Color.WHITE, lit(Kit.GOLD), lit(Kit.ORANGE), side], 0.34); halo(RIM, Color.WHITE, 3.4, 0.38); ring(RIM, lit(Kit.GOLD), 1.7); glow(RIM, 3.0, lit(Color(1, 0.85, 0.5, 0.95)), 0.36); bolts(RIM, 8 if big else 6, 3.6 if big else 2.7, lit(Kit.GOLD), 0.40)
	for i in 24 if big else 18: var a := TAU * i / 9.0; fire(RIM + Vector3(cos(a) * 0.26, 0.16, sin(a) * 0.26), lit(Kit.ORANGE) if i % 3 else Kit.RED, 0.86 if big else 0.70, 0.62, Vector3(cos(a) * 0.5, 2.0, sin(a) * 0.5), 0.0, 0.035 * i)          # the ring burns for a moment
	ring(f, side, 4.6); ring(f, Color.WHITE, 3.0); floor_light(f, Color(side, 0.95), 4.6, 0.9); beam(HOME, Color(side.lerp(Color.WHITE, 0.2), 1.0), 2.3, 8.5, 0.85); paint(Vector3(0, 0, 1.9), side, 3.6 if big else 3.0, true, 2.6)
	for i in 18: pop.add(Pop.K.GLINT, RIM + Vector3(randf_range(-0.2, 0.2), 0, randf_range(-0.2, 0.2)), 0.12, 0.03, randf_range(0.5, 0.9), lit(Kit.GOLD) if i % 2 else Color.WHITE, Vector3(randfn(0, 2.8), randf_range(0.5, 4.5), randfn(0, 2.8)), 9.8)
	dust(Vector3(0, 0, 0.4), 14, 4.6, 0.46); lines_to(RIM, 0.85 if big else 0.65, 0.40 if big else 0.30, side.lerp(Color.WHITE, 0.6))
	if big: rays(RIM, 24, 0.9, 1.4, 18.0, 0.085, [lit(Kit.GOLD), lit(Kit.ORANGE)], 0.46); confetti(RIM, 40)
var lens := 0.0                                             # where the close-up of a signature move is taken from: no light between it and the face
func ult_fx(at: Vector3, kind: String) -> void:
	var c := lit(ULT_COL[kind]); var f := Vector3(at.x, 0.03, at.z); quiet(c.lerp(Color(0.10, 0.10, 0.30), 0.72), 0.88, 0.95, 0.60)
	for i in 40: var a := TAU * i / 40.0; var r := randf_range(0.35, 0.95); if sin(a + lens) < 0.25: line(f + Vector3(cos(a) * r, 0.2, sin(a) * r), Vector3(0, randf_range(0.35, 0.9), 0), Vector3(0, randf_range(4.5, 10.0), 0), 0.026, c if i % 3 else Color.WHITE, randf_range(0.40, 0.70), randf() * 0.16)
	for i in 14: var a := TAU * i / 14.0; if sin(a + lens) < 0.25: fire(f + Vector3(cos(a) * 0.75, 0.35, sin(a) * 0.75), c, 0.62, 0.75, Vector3(cos(a) * 0.4, 1.8, sin(a) * 0.4), 0.0, 0.03 * (i % 5))
	ring(f, c, Ult.QUAKE_R if kind == "quake" else 3.2); ring(f, Color.WHITE, 1.8); rays(f + Vector3(0, 1.1, 0), 30, 0.9, 1.0, 11.0, 0.046, [c, Color.WHITE], 0.55); floor_light(f, Color(c, 0.95), 4.2, 1.3); dust(f, 12, 4.0, 0.36); paint(f, c, 1.7, false, 2.0)
	if kind == "quake": dust(f, 18, 6.0, 0.55); ring(f, lit(Kit.ORANGE), 3.0)
## A skill goes off (CR-141): gold for one's own side, red for theirs. Smaller than a signature move, larger than an ordinary one.
func art_fx(at: Vector3, a: String, own: bool, team: Color) -> void:
	var c := Kit.GOLD if own else Kit.RED; var f := Vector3(at.x, 0.03, at.z); var mid := at + Vector3(0, 1.1, 0)
	pop.add(Pop.K.SHOCK, f, 0.25, 2.3, 0.46, Color(c, 0.95), Vector3.ZERO, 0.0, true); floor_light(f, Color(c, 0.9), 2.2, 0.62); beam(f, Color(c, 0.85), 0.62, 3.8, 0.46); glow(mid, 1.5, Color(c, 0.8), 0.34)
	rays(mid, 18, 0.65, 0.50, 7.0, 0.042, [c, Color.WHITE, team], 0.30); bolts(mid, 4, 1.25, c, 0.28)
	if a in ["corner", "catch", "glass", "space", "cannon", "swerve", "onetouch", "calm"]: ribbon(Color(c, 0.85), 0.15, 30, 1.6); hot = maxf(hot, 0.7); hot_ours = own
	elif a in ["needle", "kick", "thread", "boards", "givego"]: ribbon(Color(c, 0.85), 0.13, 20, 0.7); lines_to(mid, 0.4, 0.24, c)
	elif a in ["wall", "box", "anchor", "shutter"]: pop.add(Pop.K.SHOCK, f, 0.5, 3.2, 0.55, Color(c, 0.8), Vector3.ZERO, 0.0, true); dust(at, 10, 2.8, 0.30)
	else: slash(mid, 1.4, c, false, 0.34); lines_to(mid, 0.5, 0.30, c)
	if own: quiet(NIGHT, 0.40, 0.20, 0.34)
func aura(at: Vector3, kind: String, own := true) -> void:                # a signature move is running: he burns in its colour
	var a := randf() * TAU; var c := tint(ULT_COL[kind], own); line(at + Vector3(cos(a) * 0.48, 0.15, sin(a) * 0.48), Vector3(0, 0.26, 0), Vector3(0, randf_range(1.6, 3.4), 0), 0.026, c, 0.55)
	var b := randf() * TAU; fire(at + Vector3(cos(b) * 0.34, randf_range(0.20, 0.55), sin(b) * 0.34 - 0.10), Color(c, 0.80), randf_range(0.30, 0.46), 0.42, Vector3(0, 1.7, 0)); if randf() < 0.18: floor_light(at, Color(c, 0.55), 1.5, 0.40)

func flame(at: Vector3, own := true) -> void:                            # small flames that rise round the feet of a team on fire
	var a := randf() * TAU; var r := randf_range(0.20, 0.44); var d := Vector3(cos(a), 0, sin(a)); var c := tint([Kit.GOLD, Kit.ORANGE, Kit.ORANGE, Kit.RED].pick_random(), own)
	line(at + d * r + Vector3(0, 0.05, 0), Vector3(0, randf_range(0.10, 0.22), 0) - d * 0.05, Vector3(0, randf_range(0.5, 1.3), 0) - d * 0.35, randf_range(0.030, 0.055), c, randf_range(0.28, 0.46)); fire(at + d * r + Vector3(0, 0.16, 0), c, randf_range(0.18, 0.30), 0.40, Vector3(-d.x * 0.3, 1.1, -d.z * 0.3)); pop.add(Pop.K.GLINT, at + d * r * 0.8 + Vector3(0, 0.25, 0), 0.07, 0.02, 0.6, tint(Kit.GOLD, own), Vector3(-d.x * 0.3, randf_range(1.2, 2.2), -d.z * 0.3), 0.0)

# ---------------------------------------------------------------- what happens on the court
func event(e: Dictionary, sim: MatchSim) -> void:
	var b := sim.ball.pos; var who: PlayerSim = sim.players[e.who] if e.get("who", -1) >= 0 else null; var at := Vector3(who.pos.x, 0.03, who.pos.y) if who else Vector3.ZERO; var team: Color = Kit.TEAM[who.team] if who else Kit.MIST; var bv := sim.ball.vel
	ours = who.team == 0 if who else int(e.get("team", 0)) == 0
	if e.type in ["RIM", "CHECK"] or e.type == "GAIN": hot = 0.0; tr_left = minf(tr_left, 0.08)
	if not on: return
	match e.type:
		"PASS":                                              # the ball leaves both hands: a cone of air and a ribbon in the colour of the team
			var d := bv.normalized(); var s := d.cross(Vector3.UP).normalized(); halo(b, Color.WHITE, 0.46, 0.17); for i in 8: var a := TAU * i / 8.0; var o := (s * cos(a) + s.cross(d) * sin(a)); line(b + o * 0.13 - d * 0.1, d * 0.30 + o * 0.07, d * 5.0 + o * 1.2, 0.026, Color.WHITE if i % 2 else team, 0.22)
			var st: String = e.get("st", "")
			if st in ["behind", "nolook"]: slash(b, 0.50, Color(lit(Kit.GOLD), 0.85), st == "behind", 0.28); pop.add(Pop.K.GLINT, b, 0.08, 0.34, 0.24, lit(Kit.GOLD), Vector3.ZERO, 0.0, false, 0.0)          # a fancy one shows it
			if st == "oop": ribbon(Color(lit(Kit.GOLD), 0.78), 0.13, 30, 2.4); rays(b, 10, 0.16, 0.24, 3.2, 0.02, [lit(Kit.GOLD), Color.WHITE], 0.26); return
			ribbon(Color(team.lerp(Color.WHITE, 0.45), 0.72), 0.15 if e.kind == 1 else 0.13, 22 if e.kind == 1 else 16, 2.0)
		"CATCH":
			if e.get("st", "") == "oop": pop.add(Pop.K.RING, b, 0.95, 0.18, 0.24, lit(Kit.GOLD)); bang(b, 0.44, Color.WHITE, 0.22); rays(b, 14, 0.22, 0.30, 4.6, 0.024, [lit(Kit.GOLD), Color.WHITE, team], 0.28); glow(b, 0.9, lit(Color(1.0, 0.84, 0.4, 0.8)), 0.3); ribbon(Color(lit(Kit.GOLD), 0.7), 0.10, 16, 0.5); return
			var good: bool = e.get("feed", 0.0) > 0.55; var c := lit(Kit.GOLD) if good else Color.WHITE; tr_left = 0.0; pop.add(Pop.K.GLINT, b + Vector3(0.10, 0.15, 0.0), 0.06, 0.26 if good else 0.17, 0.20, c, Vector3.ZERO, 0.0, false, 0.0); halo(b, Color(c, 0.9), 0.62 if good else 0.36, 0.22, 0.5)          # on the edge of the ball: a big star in the middle hid the ball and his face just when he had to be seen (CR-147)
			var d := bv.normalized(); for i in 5: line(b - d * 0.25 + Vector3(randf_range(-0.12, 0.12), randf_range(-0.12, 0.12), 0), d * 0.16, -d * 1.2, 0.012, Color(c, 0.8), 0.18)
		"SHOT":
			hot = 1.0 if e.tc == 0 else 0.0; hot_ours = ours; if e.kind == PlayerSim.Act.DUNK: return
			halo(b, lit(Kit.GOLD) if hot > 0.0 else Color(1, 1, 1, 0.75), 0.42 if hot > 0.0 else 0.28, 0.24)
			if e.kind == PlayerSim.Act.LAYUP: ribbon(Color(team.lerp(Color.WHITE, 0.4), 0.70), 0.12, 18, 1.5); return
			ribbon(lit(Color(1.0, 0.60, 0.16, 0.85)) if hot > 0.0 else Color(team.lerp(Color.WHITE, 0.7), 0.50), 0.20 if hot > 0.0 else 0.085, 30 if hot > 0.0 else 20, 3.0)
			for i in 6: line(b + Vector3(randf_range(-0.14, 0.14), -0.25, randf_range(-0.14, 0.14)), Vector3(0, 0.18, 0), Vector3(0, 2.6, 0), 0.012, Color(1, 1, 1, 0.8) if i % 2 or hot <= 0.0 else lit(Kit.GOLD), 0.24)
			if hot > 0.0: glow(b, 1.4, lit(Color(1, 0.8, 0.35, 0.9)), 0.36); pop.add(Pop.K.GLINT, b, 0.14, 0.55, 0.26, lit(Kit.GOLD), Vector3.ZERO, 0.0, false, 0.0); halo(b, lit(Kit.GOLD), 1.0, 0.30); rays(b, 14, 0.30, 0.42, 6.0, 0.036, [lit(Kit.GOLD), Color.WHITE], 0.28); ring(at, lit(Kit.GOLD), 1.7); floor_light(at, Color(lit(Kit.GOLD), 0.8), 2.0, 0.6); beam(at, Color(lit(Kit.GOLD), 0.75), 1.0, 4.4, 0.46); quiet(NIGHT, 0.34, 0.30, 0.5)
		"BLOCK":                                             # the loudest thing a defender can do
			var st: String = e.get("st", "swat")
			if st == "pin":                                  # slammed against the glass
				var g := Vector3(b.x, b.y, Court.BOARD_Z + 0.03); bang(g, 1.5, Color.WHITE, 0.38); halo(g, team, 2.4, 0.38); rays(g, 26, 0.45, 0.70, 10.0, 0.050, [Color.WHITE, team, Kit.MIST], 0.34); burst(g, Color.WHITE, 18, 5.6, 0.085); bolts(g, 7, 2.4, team, 0.34); glow(g, 2.2, Color(team, 0.9), 0.36); quiet(NIGHT, 0.60, 0.26); floor_light(at, Color(team, 0.8), 2.6, 0.6); tr_left = 0.0; lines_to(g, 0.55, 0.26); return
			if st == "grab": pop.add(Pop.K.RING, b, 1.90, 0.20, 0.32, team); bang(b, 0.95, lit(Kit.GOLD), 0.32); rays(b, 18, 1.1, 0.55, -5.4, 0.046, [Color.WHITE, team], 0.28); glow(b, 1.7, Color(team, 0.9), 0.34); quiet(NIGHT, 0.50, 0.22); floor_light(at, Color(team, 0.8), 2.4, 0.6); tr_left = 0.0; lines_to(b, 0.45, 0.22); return          # everything goes into the hands
			bang(b, 1.35, team, 0.36); rays(b, 24, 0.45, 0.70, 11.0, 0.050, [Color.WHITE, team, lit(Kit.GOLD)], 0.32); halo(b, Color.WHITE, 2.2, 0.34); burst(b, lit(Kit.GOLD), 14, 6.4, 0.085); bolts(b, 6, 2.2, team, 0.34); glow(b, 2.0, Color(team, 0.9), 0.34); ribbon(Color(team, 0.8), 0.20, 24, 0.9); lines_to(b, 0.60, 0.28); quiet(NIGHT, 0.60, 0.26); floor_light(at, Color(team, 0.8), 2.6, 0.6)
		"STEAL":
			slash(b, 1.15, team, false, 0.32); slash(b, 0.78, Color.WHITE, false, 0.26); burst(b, Kit.MIST, 12, 4.6, 0.075); dust(at, 5, 2.0, 0.24); bolts(b, 4, 1.05, team, 0.26); glow(b, 1.2, Color(team, 0.85), 0.30); ring(at, team, 1.7); ribbon(Color(team, 0.75), 0.13, 16, 0.6); quiet(NIGHT, 0.34, 0.14, 0.30)
		"DEFLECT": halo(b, Color.WHITE, 0.62, 0.22); pop.add(Pop.K.GLINT, b, 0.16, 0.62, 0.22, Color.WHITE, Vector3.ZERO, 0.0, false, 0.0); burst(b, Kit.MIST, 7, 3.0, 0.05); tr_left = 0.0
		"GAIN":
			if e.how == "REBOUND":                           # both hands close round it: the ring shrinks instead of growing
				pop.add(Pop.K.RING, b, 1.35, 0.20, 0.28, team); bang(b, 0.66, Color.WHITE, 0.26); glow(b, 1.1, Color(team, 0.8), 0.30); beam(at, Color(team, 0.55), 0.42, maxf(b.y, 1.6) + 0.6, 0.34); for i in 9: var a := TAU * i / 9.0; line(b + Vector3(cos(a), sin(a), 0) * 0.95, Vector3(cos(a), sin(a), 0) * 0.26, Vector3(cos(a), sin(a), 0) * -3.4, 0.028, Color.WHITE if i % 2 else team, 0.20)
			elif e.how == "LOOSE": halo(b, team, 0.72, 0.26)
		"BOUNCE":                                            # every dribble leaves a thin ring, a hard or fancy one a bigger ring and dust
			if who:
				var big: bool = who.act in PlayerSim.DRIBBLES; pop.add(Pop.K.SHOCK, Vector3(b.x, 0.025, b.z), 0.08, 0.80 if big else 0.32, 0.32, Color(team, 0.85) if big else Color(1, 1, 1, 0.38), Vector3.ZERO, 0.0, true)
				if big: dust(b, 3, 1.1, 0.13)
			else:
				var v: float = e.get("v", 1.0); if v > 1.2: pop.add(Pop.K.SHOCK, Vector3(b.x, 0.025, b.z), 0.10, clampf(0.16 + v * 0.055, 0.2, 0.62), 0.32, Color(1, 1, 1, clampf(v * 0.10, 0.2, 0.65)), Vector3.ZERO, 0.0, true); if v > 3.0: dust(b, 3, 1.2, 0.14)
		"MOVE":
			var k: int = e.get("chain", 1); var c: Color = [Color.WHITE, Kit.MIST, team, lit(Kit.GOLD)][clampi(k - 1, 0, 3)]; var hand := float(sim.db.get("hand", 1)); slash(at + Vector3(0, 0.02, 0), 0.95 + 0.16 * k, Color(team if k == 1 else c, 0.88), true, 0.40, who.face + PI * 0.5 * hand); slash(at + Vector3(0, 0.75, 0), 0.72 + 0.08 * k, Color(team.lerp(Color.WHITE, 0.35) if k == 1 else c, 0.85), false, 0.34); dust(at, 4 + k, 2.0, 0.22); ribbon(Color(c, 0.72), 0.13, 18, 0.46)
			if k >= 2: ring(at, c, 0.80 + 0.30 * k); floor_light(at, Color(c, 0.60), 1.2 + 0.3 * k, 0.45)
			if k >= 3: bolts(at + Vector3(0, 0.9, 0), 3 + k, 1.1, c, 0.26); for i in 6: var a := TAU * i / 6.0; fire(at + Vector3(cos(a) * 0.36, 0.22, sin(a) * 0.36), c, 0.34, 0.45, Vector3(0, 1.3, 0))
			if e.get("sig", false): rays(at + Vector3(0, 1.0, 0), 18, 0.7, 0.5, 6.4, 0.040, [c, Color.WHITE], 0.32); glow(at + Vector3(0, 0.9, 0), 1.7, Color(c, 0.8), 0.36); quiet(NIGHT, 0.36, 0.16, 0.34)
		"PUTBACK": halo(b, lit(Kit.ORANGE), 1.0, 0.28); rays(b, 14, 0.3, 0.42, 6.0, 0.036, [lit(Kit.ORANGE), Color.WHITE], 0.22); ribbon(Color(lit(Kit.ORANGE), 0.6), 0.09, 12, 0.8)
		"TAKEOFF": dust(at, 9, 2.6, 0.30); pop.add(Pop.K.SHOCK, at, 0.15, 1.20, 0.36, Color(team.lerp(Color.WHITE, 0.4), 0.80), Vector3.ZERO, 0.0, true); ribbon(Color(team.lerp(Color.WHITE, 0.3), 0.70), 0.13, 20, 1.2); for i in 9: line(at + Vector3(randf_range(-0.34, 0.34), 0.4, randf_range(-0.34, 0.34)), Vector3(0, 0.50, 0), Vector3(0, 3.6, 0), 0.026, Color(team.lerp(Color.WHITE, 0.6), 0.75), 0.32, randf() * 0.10)
		"DUNK": dunk_fx(who != null and who.ult > 0, team); king(who)
		"RACK": tr_left = 0.0; pts.clear(); hot = 0.0          # another ball: the band behind the last one ends here
		"BASKET":
			if e.has("contest") and not e.gold:
				if e.swish: swish_fx(false)
				else: rim_fx()
			elif e.has("loose") or e.get("kind", 0) == PlayerSim.Act.DUNK: pass
			elif e.get("kind", 0) == PlayerSim.Act.LAYUP: layup_fx(e.get("clutch", false), team)
			elif e.swish: swish_fx(Hype.is_three(e), team)
			else: rim_fx(team); if Hype.is_three(e): confetti(RIM, 40); paint(Vector3(0, 0, 1.9), team, 2.3, true)
			if who and Hype.is_three(e) and not e.has("contest") and not e.has("loose"): king(who)
		"FOUL", "CHARGE":                                    # the whistle: where it happened is stamped on the floor, in the colour of whoever gains by it (CR-224)
			var o: PlayerSim = sim.players[e.on]; var q := Vector3((who.pos.x + o.pos.x) * 0.5, 0.03, (who.pos.y + o.pos.y) * 0.5); var c := Kit.RED if who.team == 0 else Kit.TEAL; whistle(q, c); bang(q + Vector3(0, 1.15, 0), 1.0, Color.WHITE, 0.30); rays(q + Vector3(0, 1.15, 0), 20, 0.5, 0.6, 7.5, 0.045, [c, Color.WHITE], 0.32)
			if e.type == "CHARGE": slash(q + Vector3(0, 1.1, 0), 1.3, c, false, 0.36); bolts(q + Vector3(0, 1.1, 0), 5, 1.5, c, 0.30); dust(Vector3(o.pos.x, 0, o.pos.y), 9, 2.6, 0.30)
		"VIOLATION", "OUT": whistle(Vector3(b.x, 0.03, b.z), Kit.RED if sim.offense == 0 else Kit.TEAL)
		"GOALTEND": whistle(HOME, team); halo(b, Kit.RED, 1.3, 0.34); bang(b, 0.8, Color.WHITE, 0.28)
		"STOPPED": var o: PlayerSim = sim.players[e.on]; var q := Vector3((who.pos.x + o.pos.x) * 0.5, 1.0, (who.pos.y + o.pos.y) * 0.5); bang(q, 0.62, team, 0.28); halo(q, Color.WHITE, 0.95, 0.24); slash(Vector3(at.x, 0.04, at.z), 1.1, team, true, 0.34); dust(at, 7, 2.2, 0.24)
		"BUMP", "SHOVE":
			var o: PlayerSim = sim.players[e.with if e.has("with") else e.on]; var v: float = e.get("v", 3.0); var m := Vector3((who.pos.x + o.pos.x) * 0.5, 1.10 + (who.y + o.y) * 0.5, (who.pos.y + o.pos.y) * 0.5); if v > 2.6: bang(m, clampf(0.12 + 0.05 * v, 0.2, 0.46), Color(1.0, 0.95, 0.84, 0.92), 0.22); burst(m, Kit.MIST, 5, 2.2, 0.05)
			dust(Vector3(o.pos.x, 0, o.pos.y), 3, 1.4, 0.15)
		"ANKLES":
			var o: PlayerSim = sim.players[e.on]; var q := Vector3(o.pos.x, 0.03, o.pos.y); dust(q, 12, 3.2, 0.36); slash(q, 1.4, lit(Kit.GOLD), true, 0.45); rays(q + Vector3(0, 1.0, 0), 18, 0.7, 0.5, 6.0, 0.042, [lit(Kit.GOLD), Color.WHITE], 0.36); quiet(NIGHT, 0.58, 0.34); paint(q, team, 2.1); king(who); floor_light(at, Color(lit(Kit.GOLD), 0.9), 2.4, 0.7); bolt(at + Vector3(0, 1.1, 0), q + Vector3(0, 0.9, 0), lit(Kit.GOLD), 0.5, 0.34)
			for i in 5: var a := TAU * i / 5.0; pop.add(Pop.K.GLINT, q + Vector3(cos(a) * 0.30, o.data.height + 0.05, sin(a) * 0.30), 0.09, 0.05, 0.8, lit(Kit.GOLD), Vector3(-sin(a), 0.15, cos(a)) * 1.1, 0.0)
		"FOOLED": var o: PlayerSim = sim.players[e.on]; dust(Vector3(o.pos.x, 0.03, o.pos.y), 6, 1.8, 0.2)
		"FIRE":                                              # the whole team burns
			for p in sim.players: if p.team == e.team: var q := Vector3(p.pos.x, 0.03, p.pos.y); ring(q, lit(Kit.ORANGE), 2.4); rays(q + Vector3(0, 1.0, 0), 14, 0.6, 0.6, 7.0, 0.044, [lit(Kit.GOLD), lit(Kit.ORANGE), Color.WHITE], 0.40); beam(q, Color(lit(Kit.ORANGE), 0.9), 0.8, 5.0, 0.8); floor_light(q, Color(lit(Kit.ORANGE), 0.9), 2.6, 1.0); for i in 8: var a := TAU * i / 8.0; fire(q + Vector3(cos(a) * 0.45, 0.35, sin(a) * 0.45), lit(Kit.ORANGE) if i % 2 else Kit.RED, 0.62, 0.8, Vector3(0, 1.7, 0), 0.0, 0.04 * (i % 4))
			quiet(lit(Color(0.62, 0.24, 0.12)), 0.74, 0.70, 0.6); confetti(RIM, 40); lines_to(at + Vector3(0, 1.2, 0), 0.7, 0.6, lit(Kit.GOLD))
		"STOP_POINT": halo(at + Vector3(0, 1.4, 0), lit(Kit.GOLD), 1.5, 0.38); rays(at + Vector3(0, 1.4, 0), 14, 0.6, 0.42, 5.6, 0.036, [lit(Kit.GOLD), Color.WHITE], 0.26)
		"CLUTCH": slash(b, 1.0, team, false, 0.38); rays(b, 14, 0.3, 0.36, 5.0, 0.030, [team, Color.WHITE], 0.24)
		"ART": art_fx(at, e.art, who != null and who.team == 0, team)
		"EURO": dust(at, 8, 2.6, 0.28); slash(at, 1.2, Color(team.lerp(Color.WHITE, 0.4), 0.8), true, 0.36)
		"ULT": ult_fx(at, e.kind); lines_to(at + Vector3(0, 1.2, 0), 0.7, 0.5, lit(ULT_COL[e.kind]).lerp(Color.WHITE, 0.4))

# ---------------------------------------------------------------- bodies: dust under quick feet, wind behind a sprint, a thud on landing
var body := {}                                             # player -> [speed last time, was in the air, height of the fall, time to the next puff]
func bodies(sim: MatchSim, chars: Array, dt: float) -> void:
	if not on or dt <= 0.0: return
	for p in sim.players:
		var s: Array = body.get_or_add(p.id, [p.vel, p.air, 0.0, 0.0]); var at: Vector3 = chars[p.id].position; var v := Vector3(p.vel.x, 0, p.vel.y); var sp := v.length(); s[3] -= dt
		if p.air: s[2] = maxf(s[2], p.y)
		elif s[1]:
			if s[2] > 0.18: dust(at, int(4 + s[2] * 7.0), 1.2 + s[2] * 1.8, 0.14 + 0.12 * s[2] + 0.0006 * p.mass); if s[2] > 0.45: pop.add(Pop.K.SHOCK, at + Vector3(0, 0.025, 0), 0.2, 0.55 + 0.4 * s[2], 0.34, Color(1, 1, 1, 0.45), Vector3.ZERO, 0.0, true)
			s[2] = 0.0
		elif s[3] <= 0.0:
			var cut: float = (Vector2(s[0]) - p.vel).length() / dt
			if cut > 17.0 and (s[0] as Vector2).length() > 2.6: s[3] = 0.22; var w := Vector3(s[0].x, 0, s[0].y).normalized(); dust(at + w * 0.2, 4, 1.7, 0.17, w * 0.8)          # soles bite
			elif sp > 5.3: s[3] = 0.115; var w := v / sp; dust(at - w * 0.25, 1, 0.7, 0.14, -w)
		s[0] = p.vel; s[1] = p.air

func step(b: Vector3, cam: Camera3D, dt: float) -> void:
	pop.step(dt); focus.step(dt); edge.step(dt if on else 9.0); h_t += dt; var far := _dim() if on else 0.0; _tell(Vector4(h_col.r, h_col.g, h_col.b, far) if far > 0.002 else CALM)
	tr_left -= dt; im.clear_surfaces()
	if tr_left <= 0.0: if pts.is_empty(): return
	if tr_left > 0.0: pts.append(b)
	while pts.size() > int(tr.n) or tr_left <= 0.0 and not pts.is_empty(): pts.pop_front(); if tr_left <= 0.0: break
	if hot > 0.0 and on:                                       # sparks and smoke fall out of a burning ball
		ember += dt; if ember > 0.022: ember = 0.0; fire(b + Vector3(randfn(0, 0.03), 0.05, randfn(0, 0.03)), tint(Kit.ORANGE if randf() < 0.7 else Kit.RED, hot_ours), randf_range(0.30, 0.42), 0.34, Vector3(0, 0.5, 0)); pop.add(Pop.K.GLINT, b, 0.085, 0.03, 0.55, tint(Kit.GOLD if randf() < 0.6 else Kit.ORANGE, hot_ours), Vector3(randfn(0, 0.6), randf_range(-0.4, 0.6), randfn(0, 0.6)), 3.0); pop.add(Pop.K.PUFF, b, 0.13, 0.04, 0.30, tint(Color(1.0, 0.52, 0.16, 0.55), hot_ours), Vector3.ZERO, -1.0)
	if pts.size() < 3 or not on: return
	var c: Color = tr.c
	for lay in 2:                                              # the colour, and a white heart in it: that is how light is drawn
		im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		for i in pts.size():
			var d := (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]); var to_cam := cam.global_position - pts[i]; var s := d.cross(to_cam); s = s.normalized() if s.length() > 1e-5 else Vector3.UP; var u := float(i) / (pts.size() - 1); var wd := float(tr.w) * (0.15 + 0.85 * u) * (0.36 if lay == 1 else 1.0)
			for q: float in [-1.0, 1.0]: im.surface_set_color(Color(c, c.a * u) if lay == 0 else Color(c.lerp(Color.WHITE, 0.85), minf(c.a * 1.15, 1.0) * u * u)); im.surface_add_vertex(pts[i] + s * q * wd + (to_cam.normalized() * 0.01 if lay == 1 else Vector3.ZERO))
		im.surface_end()
