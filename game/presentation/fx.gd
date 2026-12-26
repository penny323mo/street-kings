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
const RIM := Vector3(0, Court.HOOP_Y, 0)
const ULT_COL := {"phantom": Color("7de3ff"), "rain": Color("ffd257"), "bull": Color("ff6a3d"), "sky": Color("b79bff"), "gift": Color("6ff0b4"), "quake": Color("ffa52e")}
const DUST := {"macau": Color(0.90, 0.83, 0.74, 0.70), "harbor": Color(0.70, 0.86, 1.0, 0.62), "kuniam": Color(0.86, 0.90, 0.88, 0.66), "rooftop": Color(0.96, 0.87, 0.72, 0.70), "coloane": Color(0.78, 0.82, 0.86, 0.60)}

func _ready() -> void:
	add_child(pop); var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.vertex_color_use_as_albedo = true; m.cull_mode = BaseMaterial3D.CULL_DISABLED; m.no_depth_test = false
	trail.mesh = im; trail.material_override = m; trail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(trail)
	var l := CanvasLayer.new(); l.layer = 0; add_child(l); l.add_child(focus)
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
	if on: pop.add(Pop.K.SHOCK if at.y < 0.2 and r > 0.8 else Pop.K.RING, at, r * 0.12, r, 0.45, col, Vector3.ZERO, 0.0, true, 0.0)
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
func confetti(at: Vector3, n := 30) -> void:
	if not on: return
	for i in n: pop.add(Pop.K.PAPER, at, 0.055, 0.055, randf_range(0.9, 1.6), [Kit.GOLD, Kit.TEAL, Kit.ORANGE, Kit.MIST][i % 4], Vector3(randfn(0.0, 2.2), randf_range(1.5, 5.0), randfn(0.0, 2.2)), 5.0)
func flashes(spots: Array, n: int) -> void:                   # telephones in the crowd
	if not on or spots.is_empty(): return
	for i in n: var p: Vector3 = spots.pick_random() + Vector3(randf_range(-0.2, 0.2), 0.12, 0.0); var w := randf() * 1.3; pop.add(Pop.K.GLINT, p, 0.10, 0.46, 0.17, Color.WHITE, Vector3.ZERO, 0.0, false, 0.0, w); pop.add(Pop.K.GLOW, p, 0.55, 0.55, 0.20, Color(0.92, 0.96, 1.0, 0.8), Vector3.ZERO, 0.0, false, 0.0, w)
func lines_to(at: Vector3, power: float, secs: float, c := Color.WHITE) -> void:              # focus lines towards a place on the court
	if not on or not is_inside_tree(): return
	var cam := get_viewport().get_camera_3d(); if cam and not cam.is_position_behind(at): focus.show_at(cam.unproject_position(at) / get_viewport().get_visible_rect().size, power, secs, c)
func ribbon(c: Color, w: float, n: int, secs: float) -> void: tr = {"c": c, "w": w, "n": n}; tr_left = secs; pts.clear()

# ---------------------------------------------------------------- baskets
func swish_fx(three: bool) -> void:                          # nothing but net: needles straight down through the ring, one clean ring, a few drops
	for i in 12: var a := TAU * i / 12.0; var r := randf_range(0.05, 0.20); line(RIM + Vector3(cos(a) * r, 0.42, sin(a) * r), Vector3(0, 0.30, 0), Vector3(0, -7.5, 0), 0.011, Color(1, 1, 1, 0.95) if i % 3 else Kit.GOLD, 0.24, i % 4 * 0.012)
	ring(RIM, Color.WHITE, 0.62); ring(RIM + Vector3(0, -0.42, 0), Kit.GOLD, 0.42); burst(RIM + Vector3(0, -0.45, 0), Color.WHITE, 14, 2.2, 0.035, -0.6, 0.55); glow(RIM, 0.9, Color(1, 0.9, 0.6, 0.7), 0.35)
	if three: ring(RIM, Kit.GOLD, 1.35); rays(RIM + Vector3(0, -0.1, 0), 16, 0.45, 0.22, 4.5, 0.020, [Kit.GOLD, Color.WHITE], 0.32); confetti(RIM)
func rim_fx() -> void: burst(RIM, Kit.ORANGE, 14, 3.0, 0.05, 0.5, 0.4); ring(RIM, Kit.ORANGE, 0.55)
func layup_fx(fancy: bool) -> void:                          # soft: ribbons that turn round the ring with the ball and fall with it
	var c := Kit.GOLD if fancy else Kit.TEAL
	for i in 30 if fancy else 20:
		var a := TAU * i / 12.0; var q := Vector3(cos(a), 0, sin(a)); var tan_ := Vector3(-q.z, -0.22, q.x); line(RIM + q * (0.36 + 0.12 * (i % 2)) + Vector3(0, 0.16 - 0.022 * i, 0), tan_ * 0.17, tan_ * 2.4 + q * 0.7, 0.030, c if i % 2 else Color.WHITE, 0.46, i * 0.011)
	ring(RIM, c, 0.72); halo(RIM + Vector3(0, 0.05, 0), Color(c, 0.9), 0.75, 0.30, 0.4); burst(RIM + Vector3(0, -0.3, 0), c, 12, 2.0, 0.055, 0.2, 0.5); glow(RIM, 0.7, Color(c, 0.55), 0.3)
func dunk_fx(big: bool) -> void:                             # everything at once: impact, rays, ring, floor
	bang(RIM + Vector3(0, 0.05, 0.1), 1.25 if big else 0.95, Kit.GOLD, 0.34); rays(RIM, 30, 0.45, 0.55, 8.5, 0.034, [Color.WHITE, Kit.GOLD, Kit.ORANGE], 0.30); halo(RIM, Color.WHITE, 1.9, 0.34); ring(RIM, Kit.GOLD, 1.2); ring(Vector3(0, 0.03, 0.4), Kit.MIST, 2.8); glow(RIM, 1.6, Color(1, 0.85, 0.5, 0.8), 0.28)
	for i in 18: pop.add(Pop.K.GLINT, RIM + Vector3(randf_range(-0.2, 0.2), 0, randf_range(-0.2, 0.2)), 0.06, 0.02, randf_range(0.5, 0.9), Kit.GOLD if i % 2 else Color.WHITE, Vector3(randfn(0, 2.0), randf_range(0.5, 3.5), randfn(0, 2.0)), 9.8)
	dust(Vector3(0, 0, 0.4), 12, 3.4, 0.34); lines_to(RIM, 0.75 if big else 0.55, 0.34 if big else 0.26)
	if big: rays(RIM, 24, 0.8, 0.9, 13.0, 0.05, [Kit.GOLD, Kit.RED], 0.42); confetti(RIM, 40)
var lens := 0.0                                             # where the close-up of a signature move is taken from: no light between it and the face
func ult_fx(at: Vector3, kind: String) -> void:
	var c: Color = ULT_COL[kind]; var f := Vector3(at.x, 0.03, at.z)
	for i in 40: var a := TAU * i / 40.0; var r := randf_range(0.35, 0.75); if sin(a + lens) < 0.25: line(f + Vector3(cos(a) * r, 0.2, sin(a) * r), Vector3(0, randf_range(0.25, 0.6), 0), Vector3(0, randf_range(3.5, 8.0), 0), 0.014, c if i % 3 else Color.WHITE, randf_range(0.35, 0.6), randf() * 0.12)
	ring(f, c, Ult.QUAKE_R if kind == "quake" else 1.7); ring(f, Color.WHITE, 1.0); rays(f + Vector3(0, 1.1, 0), 26, 0.7, 0.6, 7.0, 0.024, [c, Color.WHITE], 0.45); glow(f + Vector3(0, 1.0, 0), 1.5, Color(c, 0.8), 0.5); dust(f, 10, 3.0, 0.28)
	if kind == "quake": dust(f, 18, 5.0, 0.42); ring(f, Kit.ORANGE, 2.2)
func aura(at: Vector3, kind: String) -> void:                # a signature move is running
	var a := randf() * TAU; line(at + Vector3(cos(a) * 0.42, 0.15, sin(a) * 0.42), Vector3(0, 0.16, 0), Vector3(0, randf_range(1.2, 2.6), 0), 0.016, ULT_COL[kind], 0.5)

func flame(at: Vector3) -> void:                            # small flames that rise round the feet of a team on fire
	var a := randf() * TAU; var r := randf_range(0.20, 0.44); var d := Vector3(cos(a), 0, sin(a)); var c: Color = [Kit.GOLD, Kit.ORANGE, Kit.ORANGE, Kit.RED].pick_random()
	line(at + d * r + Vector3(0, 0.05, 0), Vector3(0, randf_range(0.10, 0.22), 0) - d * 0.05, Vector3(0, randf_range(0.5, 1.3), 0) - d * 0.35, randf_range(0.030, 0.055), c, randf_range(0.28, 0.46)); pop.add(Pop.K.GLINT, at + d * r * 0.8 + Vector3(0, 0.25, 0), 0.07, 0.02, 0.6, Kit.GOLD, Vector3(-d.x * 0.3, randf_range(1.2, 2.2), -d.z * 0.3), 0.0)

# ---------------------------------------------------------------- what happens on the court
func event(e: Dictionary, sim: MatchSim) -> void:
	var b := sim.ball.pos; var who: PlayerSim = sim.players[e.who] if e.get("who", -1) >= 0 else null; var at := Vector3(who.pos.x, 0.03, who.pos.y) if who else Vector3.ZERO; var team: Color = Kit.TEAM[who.team] if who else Kit.MIST; var bv := sim.ball.vel
	if e.type in ["RIM", "CHECK"] or e.type == "GAIN": hot = 0.0; tr_left = minf(tr_left, 0.08)
	if not on: return
	match e.type:
		"PASS":                                              # the ball leaves both hands: a cone of air and a ribbon in the colour of the team
			var d := bv.normalized(); var s := d.cross(Vector3.UP).normalized(); halo(b, Color.WHITE, 0.27, 0.15); for i in 8: var a := TAU * i / 8.0; var o := (s * cos(a) + s.cross(d) * sin(a)); line(b + o * 0.13 - d * 0.1, d * 0.20 + o * 0.05, d * 4.2 + o * 0.9, 0.016, Color.WHITE if i % 2 else team, 0.22)
			var st: String = e.get("st", "")
			if st in ["behind", "nolook"]: slash(b, 0.50, Color(Kit.GOLD, 0.85), st == "behind", 0.28); pop.add(Pop.K.GLINT, b, 0.08, 0.34, 0.24, Kit.GOLD, Vector3.ZERO, 0.0, false, 0.0)          # a fancy one shows it
			if st == "oop": ribbon(Color(Kit.GOLD, 0.78), 0.13, 30, 2.4); rays(b, 10, 0.16, 0.24, 3.2, 0.02, [Kit.GOLD, Color.WHITE], 0.26); return
			ribbon(Color(team.lerp(Color.WHITE, 0.45), 0.72), 0.10 if e.kind == 1 else 0.08, 20 if e.kind == 1 else 13, 2.0)
		"CATCH":
			if e.get("st", "") == "oop": pop.add(Pop.K.RING, b, 0.95, 0.18, 0.24, Kit.GOLD); bang(b, 0.44, Color.WHITE, 0.22); rays(b, 14, 0.22, 0.30, 4.6, 0.024, [Kit.GOLD, Color.WHITE, team], 0.28); glow(b, 0.9, Color(1.0, 0.84, 0.4, 0.8), 0.3); ribbon(Color(Kit.GOLD, 0.7), 0.10, 16, 0.5); return
			var good: bool = e.get("feed", 0.0) > 0.55; var c := Kit.GOLD if good else Color.WHITE; tr_left = 0.0; pop.add(Pop.K.GLINT, b, 0.10, 0.30, 0.20, c, Vector3.ZERO, 0.0, false, 0.0); halo(b, Color(c, 0.9), 0.42 if good else 0.30, 0.22, 0.5)
			var d := bv.normalized(); for i in 5: line(b - d * 0.25 + Vector3(randf_range(-0.12, 0.12), randf_range(-0.12, 0.12), 0), d * 0.16, -d * 1.2, 0.012, Color(c, 0.8), 0.18)
		"SHOT":
			hot = 1.0 if e.tc == 0 else 0.0; if e.kind == PlayerSim.Act.DUNK: return
			halo(b, Kit.GOLD if hot > 0.0 else Color(1, 1, 1, 0.75), 0.42 if hot > 0.0 else 0.28, 0.24)
			if e.kind == PlayerSim.Act.LAYUP: ribbon(Color(team.lerp(Color.WHITE, 0.4), 0.62), 0.075, 14, 1.5); return
			ribbon(Color(1.0, 0.66, 0.20, 0.75) if hot > 0.0 else Color(1, 1, 1, 0.34), 0.11 if hot > 0.0 else 0.05, 24 if hot > 0.0 else 16, 3.0)
			for i in 6: line(b + Vector3(randf_range(-0.14, 0.14), -0.25, randf_range(-0.14, 0.14)), Vector3(0, 0.18, 0), Vector3(0, 2.6, 0), 0.012, Color(1, 1, 1, 0.8) if i % 2 or hot <= 0.0 else Kit.GOLD, 0.24)
			if hot > 0.0: glow(b, 0.7, Color(1, 0.8, 0.35, 0.8), 0.3); pop.add(Pop.K.GLINT, b, 0.12, 0.55, 0.28, Kit.GOLD, Vector3.ZERO, 0.0, false, 0.0)
		"BLOCK":                                             # the loudest thing a defender can do
			var st: String = e.get("st", "swat")
			if st == "pin":                                  # slammed against the glass
				var g := Vector3(b.x, b.y, Court.BOARD_Z + 0.03); bang(g, 0.85, Color.WHITE, 0.36); halo(g, Kit.TEAL, 1.25, 0.34); rays(g, 22, 0.25, 0.34, 6.0, 0.028, [Color.WHITE, Kit.TEAL, Kit.MIST], 0.30); burst(g, Color.WHITE, 16, 4.2, 0.06); tr_left = 0.0; lines_to(g, 0.55, 0.26); return
			if st == "grab": pop.add(Pop.K.RING, b, 1.10, 0.16, 0.30, Kit.RED); bang(b, 0.52, Kit.GOLD, 0.28); rays(b, 14, 0.6, 0.30, -3.4, 0.026, [Color.WHITE, Kit.RED], 0.24); tr_left = 0.0; lines_to(b, 0.45, 0.22); return          # everything goes into the hands
			bang(b, 0.72, Kit.RED, 0.34); rays(b, 18, 0.25, 0.32, 6.5, 0.028, [Color.WHITE, Kit.RED, Kit.GOLD], 0.26); halo(b, Color.WHITE, 1.15, 0.30); burst(b, Kit.GOLD, 12, 5.0, 0.06); ribbon(Color(1.0, 0.30, 0.22, 0.7), 0.12, 18, 0.7); lines_to(b, 0.50, 0.24)
		"STEAL": slash(b, 0.62, team, false, 0.30); slash(b, 0.44, Color.WHITE, false, 0.24); burst(b, Kit.MIST, 9, 3.4, 0.05); dust(at, 4, 1.6, 0.18)
		"DEFLECT": pop.add(Pop.K.GLINT, b, 0.10, 0.36, 0.20, Color.WHITE, Vector3.ZERO, 0.0, false, 0.0); burst(b, Kit.MIST, 7, 3.0, 0.05); tr_left = 0.0
		"GAIN":
			if e.how == "REBOUND":                           # both hands close round it: the ring shrinks instead of growing
				pop.add(Pop.K.RING, b, 0.75, 0.16, 0.24, team); bang(b, 0.34, Color.WHITE, 0.22); for i in 7: var a := TAU * i / 7.0; line(b + Vector3(cos(a), sin(a), 0) * 0.55, Vector3(cos(a), sin(a), 0) * 0.14, Vector3(cos(a), sin(a), 0) * -2.0, 0.016, Color.WHITE if i % 2 else team, 0.20)
			elif e.how == "LOOSE": halo(b, team, 0.40, 0.24)
		"BOUNCE":                                            # every dribble leaves a thin ring, a hard or fancy one a bigger ring and dust
			if who:
				var big: bool = who.act in PlayerSim.DRIBBLES; pop.add(Pop.K.SHOCK, Vector3(b.x, 0.025, b.z), 0.08, 0.42 if big else 0.24, 0.30, Color(team, 0.75) if big else Color(1, 1, 1, 0.34), Vector3.ZERO, 0.0, true)
				if big: dust(b, 3, 1.1, 0.13)
			else:
				var v: float = e.get("v", 1.0); if v > 1.2: pop.add(Pop.K.SHOCK, Vector3(b.x, 0.025, b.z), 0.10, clampf(0.16 + v * 0.055, 0.2, 0.62), 0.32, Color(1, 1, 1, clampf(v * 0.10, 0.2, 0.65)), Vector3.ZERO, 0.0, true); if v > 3.0: dust(b, 3, 1.2, 0.14)
		"MOVE":
			var k: int = e.get("chain", 1); var c: Color = [Color.WHITE, Kit.MIST, Kit.TEAL, Kit.GOLD][clampi(k - 1, 0, 3)]; var hand := float(sim.db.get("hand", 1)); slash(at + Vector3(0, 0.02, 0), 0.62 + 0.10 * k, Color(c, 0.80), true, 0.34, who.face + PI * 0.5 * hand); dust(at, 3 + k, 1.6, 0.17); ribbon(Color(c, 0.62), 0.085, 14, 0.42)
			if k >= 2: ring(at, c, 0.45 + 0.15 * k)
			if e.get("sig", false): rays(at + Vector3(0, 1.0, 0), 14, 0.5, 0.26, 3.6, 0.022, [c, Color.WHITE], 0.26); glow(at + Vector3(0, 0.9, 0), 0.9, Color(c, 0.6), 0.3)
		"PUTBACK": halo(b, Kit.ORANGE, 0.55, 0.24); rays(b, 10, 0.16, 0.22, 3.4, 0.02, [Kit.ORANGE, Color.WHITE], 0.22); ribbon(Color(Kit.ORANGE, 0.6), 0.09, 12, 0.8)
		"TAKEOFF": dust(at, 7, 1.9, 0.22); pop.add(Pop.K.SHOCK, at, 0.15, 0.60, 0.32, Color(1, 1, 1, 0.55), Vector3.ZERO, 0.0, true); ribbon(Color(team.lerp(Color.WHITE, 0.4), 0.55), 0.08, 14, 1.2); for i in 6: line(at + Vector3(randf_range(-0.25, 0.25), 0.3, randf_range(-0.25, 0.25)), Vector3(0, 0.26, 0), Vector3(0, 2.4, 0), 0.014, Color(1, 1, 1, 0.55), 0.26)
		"DUNK": dunk_fx(who != null and who.ult > 0)
		"RACK": tr_left = 0.0; pts.clear(); hot = 0.0          # another ball: the band behind the last one ends here
		"BASKET":
			if e.has("contest") and not e.gold:
				if e.swish: swish_fx(false)
				else: rim_fx()
			elif e.has("loose") or e.get("kind", 0) == PlayerSim.Act.DUNK: pass
			elif e.get("kind", 0) == PlayerSim.Act.LAYUP: layup_fx(e.get("clutch", false))
			elif e.swish: swish_fx(Hype.is_three(e))
			else: rim_fx(); if Hype.is_three(e): confetti(RIM)
		"BUMP", "SHOVE":
			var o: PlayerSim = sim.players[e.with if e.has("with") else e.on]; var v: float = e.get("v", 3.0); var m := Vector3((who.pos.x + o.pos.x) * 0.5, 1.10 + (who.y + o.y) * 0.5, (who.pos.y + o.pos.y) * 0.5); if v > 2.6: bang(m, clampf(0.12 + 0.05 * v, 0.2, 0.46), Color(1.0, 0.95, 0.84, 0.92), 0.22); burst(m, Kit.MIST, 5, 2.2, 0.05)
			dust(Vector3(o.pos.x, 0, o.pos.y), 3, 1.4, 0.15)
		"ANKLES":
			var o: PlayerSim = sim.players[e.on]; var q := Vector3(o.pos.x, 0.03, o.pos.y); dust(q, 9, 2.4, 0.26); slash(q, 0.8, Kit.GOLD, true, 0.4); rays(q + Vector3(0, 1.0, 0), 12, 0.45, 0.22, 3.0, 0.022, [Kit.GOLD], 0.3)
			for i in 5: var a := TAU * i / 5.0; pop.add(Pop.K.GLINT, q + Vector3(cos(a) * 0.30, o.data.height + 0.05, sin(a) * 0.30), 0.09, 0.05, 0.8, Kit.GOLD, Vector3(-sin(a), 0.15, cos(a)) * 1.1, 0.0)
		"FOOLED": var o: PlayerSim = sim.players[e.on]; dust(Vector3(o.pos.x, 0.03, o.pos.y), 6, 1.8, 0.2)
		"FIRE":                                              # the whole team burns
			for p in sim.players: if p.team == e.team: var q := Vector3(p.pos.x, 0.03, p.pos.y); ring(q, Kit.ORANGE, 1.3); rays(q + Vector3(0, 1.0, 0), 14, 0.4, 0.34, 4.2, 0.026, [Kit.GOLD, Kit.ORANGE, Color.WHITE], 0.36); burst(q + Vector3(0, 0.4, 0), Kit.GOLD, 10, 3.4, 0.06, 0.9, 0.7)
			confetti(RIM, 40); lines_to(at + Vector3(0, 1.2, 0), 0.6, 0.5, Kit.GOLD)
		"STOP_POINT": halo(at + Vector3(0, 1.4, 0), Kit.GOLD, 0.8, 0.34); rays(at + Vector3(0, 1.4, 0), 10, 0.35, 0.22, 3.0, 0.02, [Kit.GOLD, Color.WHITE], 0.26)
		"CLUTCH": slash(b, 0.55, Kit.TEAL, false, 0.34); rays(b, 10, 0.16, 0.16, 2.4, 0.016, [Kit.TEAL, Color.WHITE], 0.24)
		"EURO": dust(at, 7, 2.2, 0.20); slash(at, 0.7, Color(1, 1, 1, 0.7), true, 0.3)
		"ULT": ult_fx(at, e.kind); lines_to(at + Vector3(0, 1.2, 0), 0.7, 0.5, (ULT_COL[e.kind] as Color).lerp(Color.WHITE, 0.4))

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
	pop.step(dt)
	focus.step(dt)
	tr_left -= dt; im.clear_surfaces()
	if tr_left <= 0.0: if pts.is_empty(): return
	if tr_left > 0.0: pts.append(b)
	while pts.size() > int(tr.n) or tr_left <= 0.0 and not pts.is_empty(): pts.pop_front(); if tr_left <= 0.0: break
	if hot > 0.0 and on:                                       # sparks and smoke fall out of a burning ball
		ember += dt; if ember > 0.028: ember = 0.0; pop.add(Pop.K.GLINT, b, 0.055, 0.02, 0.45, Kit.GOLD if randf() < 0.6 else Kit.ORANGE, Vector3(randfn(0, 0.6), randf_range(-0.4, 0.6), randfn(0, 0.6)), 3.0); pop.add(Pop.K.PUFF, b, 0.13, 0.04, 0.30, Color(1.0, 0.52, 0.16, 0.55), Vector3.ZERO, -1.0)
	if pts.size() < 3 or not on: return
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP); var c: Color = tr.c
	for i in pts.size():
		var d := (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]); var s := d.cross(cam.global_position - pts[i]); s = s.normalized() if s.length() > 1e-5 else Vector3.UP; var u := float(i) / (pts.size() - 1)
		for q: float in [-1.0, 1.0]: im.surface_set_color(Color(c, c.a * u)); im.surface_add_vertex(pts[i] + s * q * float(tr.w) * (0.25 + 0.75 * u))
	im.surface_end()
