class_name WorldMap
extends Node3D
## The map of Macau: the chosen character walks from ground to ground along the paths. Tap a place, or arrows and stick step by step; the card on the right says what can be played there.
## At a bus stop of the street it opens to choose a stop instead (CR-056): nobody walks, a tap picks a stop, "ride" sends the bus there, and explore says where he gets off; "back" is explore with the stop he came from.
## Use: add_child(map); map.setup(who, progress). progress is a Journey, changed in place (at, news). Everything it needs, camera and overlay included, hangs under this node; free it when a signal has come.
signal play(cfg: Dictionary)
signal explore(place: String, who: String)
signal closed
const DIR := "res://assets/world/"
const TALL := 1.45                         # his size: about two houses high, as a playing piece has to be
const PACE := 5.4
const CARD_W := 452.0
const NEAR := 25.0
const FAR := 70.0
static var walk := false                    # the shell switches it on when there is a street to walk in
static var from := ""                      # the stop he wants to leave: told by the street, read once by the next setup()
var stop := ""                             # he stands at this stop and chooses another; "" = he walks on the map as always
var bus: StreetBus
var ride_t := -1.0                         # seconds since it left, < 0 = it has not
var ride_len := 0.0
var line: PackedVector3Array = []
const RIDE := 2.2                          # seconds the longest ride takes; a tap or any key ends it
const BUS := 0.27                          # the bus against a real one
static var kit := {}                       # meshes and plan, read once
var who := "lok"
var d := {}
var at := "tapseac"
var look := "tapseac"                      # the place the card talks about
var route: Array = []                      # places still to pass
var way: PackedVector3Array = []
var run_l := 0.0
var run_s := 0.0
var walking := false
var model: CharModel
var anim: Animator
var sim: MatchSim
var pos := Vector3.ZERO
var face := 0.0
var speed := 0.0
var cam := Camera3D.new()
var focus := Vector3.ZERO
var pan := Vector3.ZERO
var zoom := 1.0                            # 0 the whole map, 1 close
var zoom_to := 1.0
var ui := CanvasLayer.new()
var aside := {}                            # place -> how far its name stands from where it belongs
var over := Control.new()                  # names of the places
var card := Control.new()
var tools_ := Control.new()
var nodes := {}                            # id -> {i, at, col, pop, crown}
var rings: MultiMesh
var crowns: MultiMesh
var pips: MultiMesh                        # the stones of all paths
var dots: Dictionary = {}                  # "a+b" -> {mm, n, open}
var clock := 0.0
var fleet: Array = []                      # things on rails: {node, path, len, s, v}
var ships := {}                            # kind -> MultiMesh
var sky: MultiMesh                         # the clouds, seen on the whole map only
const CLOUDS := [[-24.0, 7.5, -13.0, 6.0], [18.0, 8.5, -13.0, 7.5], [30.0, 9.5, 25.0, 6.5], [6.0, 8.0, 20.0, 5.0], [52.0, 8.0, 1.0, 6.5]]
var sea: ShaderMaterial
var shadow: MeshInstance3D
var device := "":                          # keys, pad or touch: what he used last. "" = nothing yet
	set(v):
		if v != device: device = v; hint_t = 0.0
var hint_t := 0.0
const HINT := 7.0                          # a thumb is told once how it works, then the line goes away
var about: Label
var in_card := false                       # keys and pad: the focus is on the buttons of the card
var finger := -(1 << 40)
var finger_o := Vector2.ZERO
var finger_p := Vector2.ZERO
var dragging := false
var stick := false                         # the stick is held over: one step for one push
var intro := 0.0
var news: Array = []                       # places whose opening is still to be shown
var news_t := -1.0
var said := {"s": "", "t": 9.0}
var bump := 0.0

static func ready_kit() -> Dictionary:
	if kit.is_empty(): kit = {"m": Stage._mesh(DIR + "map.stg"), "plan": JSON.parse_string(FileAccess.get_file_as_string(DIR + "map.json"))}
	return kit
func setup(who_: String, progress: Dictionary) -> WorldMap:
	if is_inside_tree(): Keep.world(get_tree().root)          # the match he comes from is still there in this picture
	who = who_; d = progress; d.merge(Journey.mend(progress, who_)); d.who = who_; at = d.at; look = at; ready_kit(); _build(); news = d.news.duplicate()
	stop = from if Places.has(from) else ""; from = ""; if stop != "": at = stop; look = stop; news = []
	pos = _node_at(at); focus = pos; if stop != "": look = nearest()
	device = Main.inst.input.device if Main.inst != null else "touch" if DisplayServer.is_touchscreen_available() else ""; _figure(); _nodes(); _paths(); _overlay(); _card(); _aim(1.0); return self
static func _v3(a: Array) -> Vector3: return Vector3(a[0], a[1], a[2])
func _node_at(id: String) -> Vector3: return _v3(kit.plan.nodes[id])

# ---------------------------------------------------------------- the model
func _inst(m: Mesh, mat: Material, to: Node = self) -> MeshInstance3D:
	var i := MeshInstance3D.new(); i.mesh = m; i.material_override = mat; i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; to.add_child(i); return i
static func _sm(path: String, p := {}) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = load("res://world/shaders/%s.gdshader" % path)
	for k: String in p: m.set_shader_parameter(k, p[k])
	return m
static func _flat(c: Color) -> StandardMaterial3D: var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.albedo_color = c; return m
func _build() -> void:
	var M: Dictionary = kit.m; var B: Array = kit.plan.box; var e := WorldEnvironment.new(); var env := Environment.new(); env.background_mode = Environment.BG_COLOR; env.background_color = Color("2a7496"); env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color = Color("9a9cc4"); env.ambient_light_energy = 0.8; e.environment = env; add_child(e)
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-42, 38, 0); sun.light_color = Color("fff0d6"); sun.light_energy = 0.95; add_child(sun)
	var walls := Stage._sm("env", {"detail": load("res://assets/env/detail.png")}); var flats := _sm("town")
	for k: String in ["_w", "_e"]: _inst(M["solid" + k], walls); _inst(M["town" + k], flats)          # two halves: close up only one island is drawn
	var cuts: Texture2D = load(DIR + "map_cut.png"); _inst(M.floor, _sm("land", {"tex": cuts})); _inst(M.trees, _sm("cut", {"tex": cuts})); _inst(M.land, _sm("land", {"tex": load(DIR + "map_land.jpg")}))
	sea = _sm("sea", {"shore": load(DIR + "map_sea.png"), "box": Vector4(B[0], B[2], B[1] - B[0], B[3] - B[2])}); var pl := PlaneMesh.new(); pl.size = Vector2(320, 300); var s := _inst(pl, sea); s.position = Vector3(12, 0, 4)
	for k: String in kit.plan.lanes:
		var i := 0
		for lane: Array in kit.plan.lanes[k]:
			var c := Curve3D.new(); var n := lane.size()
			for j in n + 1: var t := (_v3(lane[(j + 1) % n]) - _v3(lane[(j + n - 1) % n])) / 6.0; c.add_point(_v3(lane[j % n]), -t, t)
			for q in {"fish": 2, "ferry": 2, "dragon": 1}[k]: fleet.append({"kind": k, "path": c, "len": c.get_baked_length(), "s": c.get_baked_length() * (q * 0.5 + i * 0.2), "v": {"fish": 0.45, "ferry": 1.5, "dragon": 0.9}[k], "y": 0.0, "amp": 0.03})
			i += 1
	var r: Array = kit.plan.runway; var a := Vector3(r[0][0], 0.7, r[0][1]); var b := Vector3(r[1][0], 0.7, r[1][1]); var c2 := Curve3D.new(); c2.add_point(a - (b - a) * 5.0 + Vector3(0, 16, 0)); c2.add_point(a - (b - a) * 1.2 + Vector3(0, 3.4, 0)); c2.add_point(a, Vector3(-1.2, 0.02, -1.6), Vector3(1.2, 0, 1.6)); c2.add_point(b, Vector3(-1.2, 0, -1.6), Vector3(1.2, 0.02, 1.6)); c2.add_point(b + (b - a) * 1.2 + Vector3(0, 4.0, 0)); c2.add_point(b + (b - a) * 6.0 + Vector3(0, 18, 0))
	fleet.append({"kind": "plane", "path": c2, "len": c2.get_baked_length(), "s": 30.0, "v": 4.2, "y": 0.0, "amp": 0.0, "pause": 14.0})
	for f: Dictionary in fleet: f.i = int(ships.get(f.kind, 0)); ships[f.kind] = f.i + 1
	for k: String in ships: ships[k] = _many(M["solid_" + k], walls, ships[k])
	var cell := PlaneMesh.new(); cell.size = Vector2(1, 1); cell.orientation = PlaneMesh.FACE_Z; var cm := StandardMaterial3D.new(); cm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; cm.albedo_texture = cuts; cm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; cm.uv1_scale = Vector3(0.496, 0.246, 1); cm.uv1_offset = Vector3(0.002, 0.252, 0); cm.no_depth_test = true; sky = _many(cell, cm, CLOUDS.size())
	add_child(cam); cam.fov = 30.0; cam.near = 0.5; cam.far = 260.0; cam.current = true
func _figure() -> void:
	model = CharModel.new().build(who); add_child(model); anim = StreetView.Walker.new(model)
	sim = MatchSim.new(); sim.setup([Roster.by_id(who)], [], 1, {"practice": true}); sim.owner = -1; sim.bstate = MatchSim.B.DEAD
	var g := GradientTexture2D.new(); g.fill = GradientTexture2D.FILL_RADIAL; g.fill_from = Vector2(0.5, 0.5); g.fill_to = Vector2(1.0, 0.5); g.gradient = Gradient.new(); g.gradient.colors = PackedColorArray([Color(0.10, 0.08, 0.20, 0.62), Color(0.10, 0.08, 0.20, 0.0)])
	var m := _flat(Color.WHITE); m.albedo_texture = g; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; var p := PlaneMesh.new(); p.size = Vector2(1.5, 1.2); shadow = _inst(p, m)
## Many of one thing cost one order to the renderer.
func _many(m: Mesh, mat: Material, n: int) -> MultiMesh:
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.mesh = m; mm.instance_count = n; var i := MultiMeshInstance3D.new(); i.multimesh = mm; i.material_override = mat; i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; i.custom_aabb = AABB(Vector3(-60, -5, -60), Vector3(150, 60, 130)); add_child(i)
	for k in n: mm.set_instance_color(k, Color.WHITE); mm.set_instance_transform(k, GONE)
	return mm
const GONE := Transform3D(Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3(0, -50, 0))
static func _lit() -> StandardMaterial3D: var m := StandardMaterial3D.new(); m.roughness = 0.9; m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED; m.vertex_color_use_as_albedo = true; m.vertex_color_is_srgb = true; return m
static func _rim(n: int) -> ArrayMesh:                                       # a low rounded rim round a place
	var P := [Vector2(1.14, 0.0), Vector2(1.20, 0.12), Vector2(1.33, 0.13), Vector2(1.45, 0.0)]; var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in n: for j in 3: for q: Array in [[0, 0], [1, 0], [1, 1], [0, 0], [1, 1], [0, 1]]: var a: float = TAU * (i + q[0]) / n; var p: Vector2 = P[j + q[1]]; st.set_smooth_group(0); st.add_vertex(Vector3(sin(a) * p.x, p.y, cos(a) * p.x))
	st.index(); st.generate_normals(); return st.commit()
static func _pip(n: int) -> CylinderMesh: var c := CylinderMesh.new(); c.top_radius = 0.0; c.bottom_radius = 0.165; c.height = 0.045; c.radial_segments = n; c.rings = 0; c.cap_bottom = false; c.cap_top = false; return c
var close := {}                            # the small things in two versions: {ring, pip, crown} as [close up, on the whole map]
var is_close := true
func _swap(on: bool) -> void: if on != is_close: is_close = on; var i := 0 if on else 1; rings.mesh = close.ring[i]; pips.mesh = close.pip[i]; crowns.mesh = close.crown[i]
func _nodes() -> void:
	close = {"ring": [_rim(22), _rim(14)], "pip": [_pip(9), _pip(6)], "crown": [_crown(true), _crown(false)]}; rings = _many(close.ring[0], _lit(), Places.LIST.size()); crowns = _many(close.crown[0], _gold(), Places.LIST.size())
	for id: String in Places.ids(): nodes[id] = {"i": nodes.size(), "at": _node_at(id), "col": Color.WHITE, "pop": 1.0, "crown": false}
	_dress()
static func _gold() -> StandardMaterial3D: var g := _lit(); g.albedo_color = Kit.GOLD; g.emission_enabled = true; g.emission = Color("7a4d08"); return g
static func _crown(fine: bool) -> ArrayMesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var b := CylinderMesh.new(); b.top_radius = 0.36; b.bottom_radius = 0.30; b.height = 0.20; b.radial_segments = 12; b.rings = 0; b.cap_bottom = false; st.append_from(b, 0, Transform3D.IDENTITY)
	for i in 5:
		var a := TAU * i / 5.0; var c := CylinderMesh.new(); c.top_radius = 0.0; c.bottom_radius = 0.13; c.height = 0.30; c.radial_segments = 5; c.rings = 0; c.cap_bottom = false; c.cap_top = false; st.append_from(c, 0, Transform3D(Basis.IDENTITY, Vector3(sin(a) * 0.28, 0.23, cos(a) * 0.28)))
		if not fine: continue
		var s := SphereMesh.new(); s.radius = 0.065; s.height = 0.13; s.radial_segments = 5; s.rings = 1; st.append_from(s, 0, Transform3D(Basis.IDENTITY, Vector3(sin(a) * 0.29, 0.40, cos(a) * 0.29)))
	return st.commit()
func _place(id: String) -> void:
	var n: Dictionary = nodes[id]; rings.set_instance_transform(n.i, Transform3D(Basis().scaled(Vector3.ONE * float(n.pop)), n.at + Vector3(0, 0.01, 0))); rings.set_instance_color(n.i, n.col)
func shown_open(id: String) -> bool: return Journey.is_open(d, id) and not id in news
## The colour of a marker says at a glance where he can play now: gold where he is king, orange where a match can start, pale where nothing is built yet, grey where he may not go.
func tint(id: String) -> Color:
	if not shown_open(id): return Color("9a9eac")
	if stop != "": return Kit.TEAL if id == stop else Kit.ORANGE if can_ride(id) else Color("9a9eac")
	return Kit.GOLD if Journey.rank(d, id) == 4 else Kit.ORANGE if not Places.ready(id).is_empty() else Color("cfc8b8")
func _dress() -> void:
	for id: String in nodes: var n: Dictionary = nodes[id]; n.crown = Journey.rank(d, id) == 4; n.col = tint(id); _place(id)
## A row of round stones on every path: warm where he can go, grey where he cannot yet.
func _paths() -> void:
	var sum := 0
	for k: String in kit.plan.ways: var P := _line(k); var l := _length(P); var n := maxi(int((l - 2.7) / 0.62), 0); dots[k] = {"from": sum, "line": P, "len": l, "n": n}; sum += n
	var m := _flat(Color.WHITE); m.vertex_color_use_as_albedo = true; m.vertex_color_is_srgb = true; pips = _many(close.pip[0], m, sum)
	for k: String in dots: _stones(k, 1.0)
func _way_open(k: String) -> bool: var a := k.split("+"); return shown_open(a[0]) and shown_open(a[1])
func _stones(k: String, part: float) -> void:
	var q: Dictionary = dots[k]; var on := _way_open(k); var both := Array(k.split("+")).all(func(p: String) -> bool: return not Places.ready(p).is_empty())
	for i: int in q.n:
		var p := _along(q.line, 1.35 + (q.len - 2.7) * (i + 0.5) / q.n); var pop := clampf(part * q.n - i, 0.0, 1.0); var c := Color("ffd28a") if i % 2 == 0 else Color("f27a1a") if both else Color("f3e2bd")
		pips.set_instance_transform(q.from + i, Transform3D(Basis().scaled(Vector3.ONE * (1.0 if not on else 0.4 + 0.6 * pop)), p + Vector3(0, 0.05, 0))); pips.set_instance_color(q.from + i, c if on and pop > 0.0 else Color("b9b2a6"))

# ---------------------------------------------------------------- paths
func _line(k: String) -> PackedVector3Array: return PackedVector3Array(kit.plan.ways[k].map(func(a: Array) -> Vector3: return _v3(a)))
func _between(a: String, b: String) -> PackedVector3Array:
	if kit.plan.ways.has(a + "+" + b): return _line(a + "+" + b)
	if kit.plan.ways.has(b + "+" + a): var l := _line(b + "+" + a); l.reverse(); return l
	return PackedVector3Array()
static func _length(P: PackedVector3Array) -> float:
	var l := 0.0
	for i in range(1, P.size()): l += P[i].distance_to(P[i - 1])
	return l
static func _along(P: PackedVector3Array, s: float) -> Vector3:
	for i in range(1, P.size()):
		var l := P[i].distance_to(P[i - 1])
		if s <= l or i == P.size() - 1: return P[i - 1].lerp(P[i], clampf(s / maxf(l, 0.0001), 0.0, 1.0))
		s -= l
	return P[0] if P.size() > 0 else Vector3.ZERO
## The places to pass from a to b through open ones only, [] when there is no way.
func find(a: String, b: String, any := false) -> Array:
	var from_ := {a: ""}; var q := [a]
	while not q.is_empty():
		var c: String = q.pop_front()
		if c == b:
			var out := []
			while c != a: out.push_front(c); c = from_[c]
			return out
		for n: String in Places.by_id(c).next: if not from_.has(n) and (any or shown_open(n)): from_[n] = c; q.append(n)
	return []
## Tapping a place, or a push towards it.
func go(id: String) -> void:
	pan = Vector3.ZERO
	if stop != "": if ride_t < 0.0: look = id; bump = 0.0 if can_ride(id) else 1.0; _leave_card(); _card(); Wx.ping("ui" if can_ride(id) else "ui_back", 0.5)
	if stop != "": return
	if not shown_open(id): look = id; _card(); bump = 1.0; Wx.ping("ui_back", 0.4); return
	var f := at if not walking else String(route[0]) if not route.is_empty() else at
	if walking and not route.is_empty(): var rest := find(f, id); route = [f] + rest; look = id; _card(); return
	var r := find(at, id); if id == at: look = at; _card(); return
	if r.is_empty(): look = id; _card(); return
	route = r; _start(); look = id; _leave_card(); _card(); Wx.ping("ui", 0.5)
var walked := false                        # he has found out how to walk
func _start() -> void: walked = true; way = _between(at, route[0]); run_l = _length(way); run_s = 0.0; walking = true
func _arrive() -> void:
	at = route.pop_front(); d.at = at
	if route.is_empty(): walking = false; look = at; _card(); Wx.ping("ui_ok", 0.5)
	else: _start()
# ---------------------------------------------------------------- the bus
## Where line 33 goes: open places somebody can walk in, but not where he is.
func can_ride(id: String) -> bool: return id != stop and shown_open(id) and Places.has_street(id)
## The stop it opens with: the shortest ride he can take, or here when there is none yet.
func nearest() -> String:
	var best := stop; var l := INF
	for id: String in Places.ids():
		if can_ride(id): var n := _length(bus_way(id)); if n < l: l = n; best = id
	return best
func bus_way(id: String) -> PackedVector3Array:
	var P := PackedVector3Array([_node_at(stop)]); var a := stop
	for b: String in find(stop, id, true): P.append_array(_between(a, b)); a = b
	return P
func ride(id: String) -> void:
	if not can_ride(id) or ride_t >= 0.0: return
	look = id; line = bus_way(id); ride_len = _length(line); ride_t = 0.0; bus = StreetBus.make(Stage._sm("env", {"detail": load("res://assets/env/detail.png")})); add_child(bus); bus.scale = Vector3.ONE * BUS; model.visible = false; shadow.visible = false; card.visible = false; tools_.visible = false; _leave_card(); Wx.ping("whoosh", 0.6); _bus()
func _bus() -> void:
	var k := smoothstep(0.0, 1.0, clampf(ride_t / ride_time(), 0.0, 1.0)); var s := ride_len * k; pos = _along(line, s); var v := _along(line, minf(s + 0.6, ride_len)) - _along(line, maxf(s - 0.6, 0.0)); bus.position = pos + Vector3(0, 0.10 + 0.015 * sin(ride_t * 40.0), 0)
	if Vector2(v.x, v.z).length() > 0.02: var y := atan2(v.x, v.z); bus.scale = Vector3.ONE; bus.face(y); bus.scale = Vector3.ONE * BUS
func ride_time() -> float: return clampf(ride_len / 17.0, 1.1, RIDE)
## He gets off: at the stop he has chosen, or, when he only went to look, where he stood.
func get_off(id: String) -> void:
	if done: return
	done = true; Explore.came = "bus" if id != stop else ""; if id != stop: d.at = id
	explore.emit(id, who)
var done := false
## The neighbour that lies in this direction on the screen (x right, y down).
func towards(v: Vector2) -> String:
	var here := look if stop != "" else at; var best := ""; var bd := 0.45; var o := _node_at(here)
	for n: String in Places.by_id(here).next:
		var P := _between(here, n); var a := _along(P, 2.6) - o; var b := _node_at(n) - o; var u := (Vector2(a.x, a.z).normalized() + Vector2(b.x, b.z).normalized()).normalized(); var k := u.dot(v.normalized())
		if k > bd: bd = k; best = n
	return best
func step(v: Vector2) -> void:
	if walking or news_t >= 0.0 or ride_t >= 0.0: return
	var n := towards(v); if n != "": go(n)
	else: bump = 1.0

# ---------------------------------------------------------------- every frame
func _process(dt: float) -> void:
	dt = minf(dt, 0.1); clock += dt; intro = minf(intro + dt / 1.6, 1.0); said.t += dt; hint_t += dt; bump = maxf(bump - dt * 3.0, 0.0); sea.set_shader_parameter("now", fmod(clock, 4000.0)); _news(dt)
	var want := 0.0
	if ride_t >= 0.0:
		ride_t += dt; _bus()
		if ride_t >= ride_time() + 0.12: get_off(look)
	elif walking:
		var left := run_l - run_s; for i in range(1, route.size()): left += 3.0
		want = minf(PACE, 1.4 + left * 2.4); speed = move_toward(speed, want, dt * 12.0); run_s += speed * dt; var p := _along(way, run_s); var q := _along(way, run_s + 0.35); var v := q - p
		if Vector2(v.x, v.z).length() > 0.02: face = lerp_angle(face, atan2(v.x, v.z), 1.0 - exp(-dt * 11.0))
		pos = p
		if run_s >= run_l: pos = way[-1]; _arrive()
	else: speed = move_toward(speed, 0.0, dt * 16.0); face = lerp_angle(face, 0.35, 1.0 - exp(-dt * 6.0))
	var pl := sim.players[0]; var dir := Vector2(sin(face), cos(face)); pl.was = pl.pos; pl.vel = dir * speed / TALL * 0.95; pl.pos += pl.vel * dt; pl.face = face; sim.tick += 1
	var there := Vector3(pl.pos.x, 0, pl.pos.y); model.transform = Transform3D(Basis(Vector3.UP, face), there); anim.update(sim, pl, there, face, there + Vector3(sin(face) * 5.0, 1.6, cos(face) * 5.0), 1.0, dt)          # the legs are worked out in life size on a floor of their own
	model.transform = Transform3D(Basis(Vector3.UP, face).scaled(Vector3.ONE * TALL), pos + Vector3(0, 0.04, 0)); shadow.position = pos + Vector3(0, 0.055, 0)
	for f: Dictionary in fleet:
		f.s = fmod(f.s + f.v * dt, f.len + f.get("pause", 0.0) * f.v); var s: float = minf(f.s, f.len - 0.01); var a: Vector3 = f.path.sample_baked(s); var v: Vector3 = f.path.sample_baked(minf(s + 0.3, f.len)) - a
		if v.length() > 0.02: f.basis = Basis(Vector3.UP, atan2(-v.z, v.x)) * Basis(Vector3.BACK, asin(clampf(v.y / v.length(), -0.5, 0.5)))
		ships[f.kind].set_instance_transform(f.i, Transform3D(f.get("basis", Basis.IDENTITY), a + Vector3(0, sin(clock * 1.7 + f.len) * f.amp, 0)) if f.s < f.len else GONE)
	for i in CLOUDS.size(): var c: Array = CLOUDS[i]; sky.set_instance_transform(i, Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-55.0)).scaled(Vector3(c[3], c[3] * 0.5, c[3] * 0.5)), Vector3(fposmod(c[0] + clock * 0.22 + 40.0, 104.0) - 40.0, c[1], c[2])) if zoom < 0.55 else GONE)
	var kings: Array = nodes.values().filter(func(n: Dictionary) -> bool: return n.crown); crowns.visible_instance_count = kings.size()
	for i in kings.size(): var n: Dictionary = kings[i]; crowns.set_instance_transform(i, Transform3D(Basis(Vector3.UP, clock * 0.9), n.at + Vector3(0, (3.55 if pos.distance_to(n.at) < 1.6 else 1.5) + sin(clock * 1.8) * 0.08, 0)))
	model.outline(zoom > 0.4); _swap(zoom > 0.4)
	_aim(dt); over.queue_redraw(); _read_stick()
## The camera follows him, leaves room for the card and comes down from the whole map at the start.
func _aim(dt: float) -> void:
	zoom = lerpf(zoom, zoom_to, 1.0 - exp(-dt * 5.0)); var tgt := pos if stop != "" and ride_t >= 0.0 else _node_at(look) if stop != "" else pos if news_t < 0.0 or news.is_empty() else _node_at(news[0]); focus = focus.lerp(tgt + pan, 1.0 - exp(-dt * 6.5)); var k := zoom * smoothstep(0.0, 1.0, intro); var v := get_viewport().get_visible_rect().size if is_inside_tree() else Vector2(1280, 720); var wide := v.x / v.y
	var far := FAR * maxf(1.0, 1.95 / wide); var dist := lerpf(far, NEAR, k); var tilt := deg_to_rad(lerpf(60.0, 47.0, k)); var o := Vector3(12.2, 0, 4.4).lerp(focus, k); var side := (CARD_W + 40.0) / v.y * tan(deg_to_rad(15.0)) * dist * k
	cam.transform = Transform3D(Basis(Vector3.RIGHT, -tilt), o + Vector3(side, 0.7 * k, 0) + Vector3(0, sin(tilt), cos(tilt)) * dist)
func _news(dt: float) -> void:
	if news.is_empty() or intro < 1.0 or walking: return
	if news_t < 0.0: news_t = 0.0; said = {"s": Wx.s("map.new", [Places.title(news[0])]), "t": 0.0}
	var was := news_t; news_t += dt
	if was < 0.7 and news_t >= 0.7: var id: String = news[0]; news.remove_at(0); _dress(); news.push_front(id); nodes[id].col = Kit.ORANGE if not Places.ready(id).is_empty() else Color("cfc8b8"); _place(id); Wx.ping("ui_ok", 0.8)
	if news_t > 0.7:
		var id: String = news[0]; var q := clampf((news_t - 0.7) / 0.9, 0.0, 1.0); news.remove_at(0)
		for k: String in dots: if id in k.split("+"): _stones(k, q)
		news.push_front(id); nodes[id].pop = 1.0 + sin(minf(q * 1.6, 1.0) * PI) * 0.35; _place(id)
	if news_t > 2.3: nodes[news[0]].pop = 1.0; d.news.erase(news[0]); news.remove_at(0); news_t = -1.0; _dress(); _card()

# ---------------------------------------------------------------- overlay
func _overlay() -> void:
	add_child(ui); ui.layer = 1; for c: Control in [over, card, tools_]: c.mouse_filter = Control.MOUSE_FILTER_IGNORE; ui.add_child(c)
	over.draw.connect(_draw_over); card.draw.connect(_draw_card); get_viewport().size_changed.connect(_fit); _fit()
func _fit() -> void:
	var v := get_viewport().get_visible_rect().size; for c: Control in [over, card, tools_]: c.size = v
	for c in tools_.get_children(): c.queue_free()
	var a := Kit.safe(over); var b := SlantButton.make(Wx.s("map.back"), leave, Vector2(136, 60)); b.fsize = 22; b.position = a.position; b.size = b.custom_minimum_size; b.focus_mode = Control.FOCUS_NONE; tools_.add_child(b)
	var z := SlantButton.make(Wx.s("map.all") if zoom_to > 0.5 else Wx.s("map.near"), overview, Vector2(136, 60)); z.fsize = 22; z.position = Vector2(a.position.x, a.end.y - 60); z.size = z.custom_minimum_size; z.focus_mode = Control.FOCUS_NONE; tools_.add_child(z); _card()
func overview() -> void: zoom_to = 0.0 if zoom_to > 0.5 else 1.0; card.visible = zoom_to > 0.5; in_card = false; pan = Vector3.ZERO; Wx.ping("ui", 0.5); _fit()
func leave() -> void:
	Wx.ping("ui_back", 0.6)
	if stop != "": get_off(stop)
	else: closed.emit()
func _screen(p: Vector3) -> Vector2: return cam.unproject_position(p)
## What lies over the map: the two buttons, the title, the line of help, the card. No name of a place goes under them (CR-122).
func taken() -> Array[Rect2]:
	var a := Kit.safe(over); var o: Array[Rect2] = [Rect2(a.position.x + 156.0, a.position.y, 392, 60)]
	for c: Control in tools_.get_children(): if not c.is_queued_for_deletion(): o.append(Rect2(c.position, c.size))
	if hint_now() != "": o.append(_hint_box())
	if card.visible: o.append(_box())
	return o
func _hint_box() -> Rect2: var a := Kit.safe(over); return Rect2(a.position.x + 152, a.end.y - 42, Kit.width(hint_now(), 18, Kit.body) + 40, 36)
## The name of a place belongs under its ring.
func plate_home(id: String, f: int) -> Rect2:
	var p := _screen(_node_at(id) + Vector3(0, 0, 1.55)); var bw: float = Kit.width(Places.title(id), f) + 26.0 + Places.by_id(id).sports.size() * (f + 7.0); return Rect2(p.x - bw / 2, p.y + 4.0, bw, f + 15.0)
## Where it goes when something lies there or the picture ends: a little to the side, above the ring, or nowhere if the ring itself is covered.
func plate(id: String, f: int, busy: Array[Rect2]) -> Rect2:
	var c := _screen(_node_at(id)); var full := Rect2(Vector2.ZERO, over.size).grow(-6.0); if not full.has_point(c): return Rect2()
	for b in busy: if b.has_point(c): return Rect2()
	var r := plate_home(id, f); var ways: Array[Rect2] = [r, Rect2(r.position.x, 2.0 * c.y - r.end.y, r.size.x, r.size.y)]
	for q: Rect2 in ways.duplicate():
		for b in busy:
			if b.grow(6.0).intersects(q): ways.append(Rect2(b.position.x - 8.0 - q.size.x, q.position.y, q.size.x, q.size.y)); ways.append(Rect2(b.end.x + 8.0, q.position.y, q.size.x, q.size.y))
	for q in ways:
		q.position.x = clampf(q.position.x, full.position.x, full.end.x - q.size.x)
		if absf(q.get_center().x - c.x) < q.size.x * 0.5 + 20.0 and full.encloses(q) and not busy.any(func(b: Rect2) -> bool: return b.grow(4.0).intersects(q)): return q
	return Rect2()
func _draw_over() -> void:
	var a := Kit.safe(over); var right := a.end.x - CARD_W - 16.0 if card.visible else a.end.x; Kit.hold(); var small := zoom < 0.5
	var busy := taken()
	for id: String in Places.ids():
		var f := 17 if small else 21; var r := plate(id, f, busy); if r.size.x <= 0.0: aside.erase(id); continue
		var home := plate_home(id, f); var go_ := r.position - home.position; aside[id] = go_ if not aside.has(id) else (aside[id] as Vector2).lerp(go_, 1.0 - exp(-get_process_delta_time() * 14.0)); r.position = home.position + aside[id]          # it slides out of the way, it does not jump
		var open := shown_open(id); var s := Places.title(id); var w := Kit.width(s, f); var P := Places.by_id(id); var n: int = P.sports.size(); var bw := r.size.x; var hot := id == look; var live := open and not Places.ready(id).is_empty() if stop == "" else can_ride(id) or id == stop
		if hot and not open: r.position.x += sin(bump * 25.0) * bump * 7.0
		Kit.panel(over, Rect2(r.position + Vector2(3, 4), r.size), Color(0, 0, 0, 0.25)); Kit.panel(over, r, Color(Kit.ORANGE if hot and live else Color("6d7284") if hot else Kit.INK, 0.94 if live or hot else 0.62)); var x := r.position.x + 10.0 + f * 0.5
		if open:
			for sp: String in P.sports: Wx.icon(over, sp, Vector2(x, r.get_center().y), f * 0.56, 1.0 if Places.built(id, sp) else 0.40); x += f + 7.0
		else: Wx.icon(over, "lock", Vector2(x + n * (f + 7.0) * 0.5 - f * 0.5, r.get_center().y), f * 0.52, 0.8)
		Kit.text(over, s, Vector2(r.position.x + bw - 11.0 - w, r.get_center().y), f, Color(Kit.MIST, 1.0 if live or hot else 0.72), null, 0)
	var x0 := a.position.x + 156.0; Kit.panel(over, Rect2(x0, a.position.y, 392, 60), Color(Kit.INK, 0.90)); Kit.text(over, Wx.s("map.title" if stop == "" else "map.stop"), Vector2(x0 + 24, a.position.y + 21), 23, Kit.MIST, null, 0, 0, Kit.INK, 200.0)
	Kit.text(over, Roster.title(who) + Tx.s("gap") + Wx.s("city.%d" % Journey.city_rank(d)), Vector2(x0 + 22, a.position.y + 45), 17, Kit.GOLD, Kit.body, 0, 0, Kit.INK, 230.0); Wx.icon(over, "crown", Vector2(x0 + 296, a.position.y + 30), 17.0); Kit.text(over, "%d / %d" % [Journey.crowns(d), _all_crowns()], Vector2(x0 + 320, a.position.y + 31), 22, Kit.MIST, Kit.num, 0)
	if said.t < 2.6: var w2 := Kit.width(said.s, 26) + 70.0; var r2 := Rect2((right + a.position.x) / 2 - w2 / 2, a.position.y + 96, w2, 58); Kit.panel(over, r2, Color(Kit.TEAL, 0.96 * clampf((2.6 - said.t) * 3.0, 0.0, 1.0))); Kit.text(over, said.s, r2.get_center(), 26, Kit.MIST)
	var hint := hint_now()
	if hint != "": var k := 1.0 if device != "touch" else clampf(HINT - hint_t, 0.0, 1.0); Kit.panel(over, _hint_box(), Color(Kit.INK, 0.66 * k)); Kit.text(over, hint, Vector2(a.position.x + 172, a.end.y - 24), 18, Color(Kit.MIST, 0.95 * k), Kit.body, 0)
	Kit.flush(over)
	if ride_t >= 0.0: var k := clampf((ride_t - ride_time() + 0.22) / 0.2, 0.0, 1.0); if k > 0.0: Ink.box(over, Rect2(Vector2.ZERO, over.size), Color(Kit.INK, k))          # after the words, or they would shine through
## The line at the bottom belongs to what he holds in his hands: keys, a pad, or nothing at all.
func hint_now() -> String: return "" if device == "" or device == "touch" and (hint_t >= HINT or walked) or ride_t >= 0.0 else Wx.s(("map." if stop == "" else "map.stop_") + device)

static func _all_crowns() -> int:
	var n := 0
	for p in Places.LIST: n += p.sports.size()
	return n
# ---------------------------------------------------------------- the card
func _box() -> Rect2: var a := Kit.safe(over); return Rect2(a.end.x - CARD_W, a.position.y, CARD_W, a.size.y)
func _btn(t: String, y: float, h: float, sub: String, tint: Color, cb: Callable, on := true) -> SlantButton:
	var r := _box(); var b := SlantButton.make(t, func() -> void: Wx.ping("ui_ok"); cb.call(), Vector2(r.size.x - 44, h), sub, tint); b.fsize = 25; b.disabled = not on; b.position = Vector2(r.position.x + 22, y); b.size = b.custom_minimum_size; card.add_child(b); return b
func _card() -> void:
	for c in card.get_children(): card.remove_child(c); c.queue_free()
	card.queue_redraw(); var here := look == at and not walking; var r := _box(); if not shown_open(look): return
	var l := Label.new(); l.text = Wx.lines(Places.about(look), r.size.x - 66, 19); l.add_theme_font_override("font", Kit.body); l.add_theme_font_size_override("font_size", 19); l.add_theme_color_override("font_color", Kit.MIST); about = l; l.position = r.position + Vector2(36, 92); l.custom_minimum_size.x = r.size.x - 66; l.size = Vector2(r.size.x - 66, 0); card.add_child(l)
	var y := r.end.y - 18.0; var P := Places.by_id(look); var list := []
	if stop != "":
		if can_ride(look): _btn(Wx.s("card.ride"), y - 86.0, 78.0, Wx.s("card.ride_sub", [Places.title(look)]), Kit.ORANGE.darkened(0.12), ride.bind(look))
		else: var n := Label.new(); n.text = Wx.s("card.here" if look == stop else "card.nostop"); n.add_theme_font_override("font", Kit.body); n.add_theme_font_size_override("font_size", 21); n.add_theme_color_override("font_color", Kit.GOLD); n.position = Vector2(r.position.x + 36, y - 46.0); card.add_child(n)
		return
	if walk and Places.has_street(look): list.append([Wx.s("card.walk"), Wx.s("card.walk_sub"), Kit.ORANGE.darkened(0.25), func() -> void: explore.emit(look, who)])
	for i in range(P.sports.size() - 1, -1, -1):
		var sp: String = P.sports[i]; if not Places.built(look, sp): continue
		if Journey.king_ready(d, look, sp): list.append([Wx.s("card.king", [Roster.title(Places.rivals(look, sp, [who]).king), Wx.s("sport." + sp)]), Wx.s("card.king_sub", [Tx.s("level." + str(Places.rivals(look, sp, [who]).level)), Journey.CROWN]), Kit.RED.darkened(0.12), func() -> void: play.emit(Journey.cfg(d, look, sp, true))])
		var c := Journey.cfg(d, look, sp); list.append([Wx.s("card.play", [Wx.s("sport." + sp)]), Wx.brings(d, c), Kit.TEAL.darkened(0.18), func() -> void: play.emit(Journey.cfg(d, look, sp))])
	var h := 78.0 if list.size() < 5 else 66.0
	for e: Array in list: y -= h; _btn(e[0], y, h - 8.0, e[1], e[2], e[3], here); y -= 2.0
func _draw_card() -> void:
	var r := _box(); var open := shown_open(look); var P := Places.by_id(look); Kit.hold(); Kit.panel(card, Rect2(r.position + Vector2(-6, 6), r.size), Color(0, 0, 0, 0.25), 0.03); Kit.panel(card, r, Color(Kit.INK, 0.93), 0.03); Ink.box(card, Rect2(r.position + Vector2(24, 78), Vector2(r.size.x - 48, 3)), Kit.ORANGE)
	var x := r.position.x + 36; var y := r.position.y; Kit.text(card, Places.title(look), Vector2(x, y + 30), 34, Kit.MIST, null, 0, 0, Kit.INK, r.size.x - 60); Kit.text(card, Places.area(look), Vector2(x, y + 60), 18, Kit.GOLD, Kit.body, 0)
	if not open:
		var m := Journey.missing(d, look); Wx.icon(card, "lock", Vector2(r.get_center().x, y + 200), 46.0, 0.85); Kit.text(card, Wx.s("card.locked"), Vector2(r.get_center().x, y + 278), 30, Kit.MIST)
		if not m.is_empty(): Kit.text(card, Wx.s("card.locked_d", [Places.title(m[0]), m[1]]), Vector2(r.get_center().x, y + 318), 19, Kit.MIST, Kit.body, 1, 0, Kit.INK, r.size.x - 60)
		Kit.flush(card); return
	y += 92.0 + about.get_combined_minimum_size().y + 26.0; var rp := Journey.rep(d, look); Kit.text(card, Wx.s("card.rep"), Vector2(x, y), 18, Kit.GREY.lightened(0.3), Kit.body, 0); var nm := Wx.s("rank.%d" % Journey.rank(d, look)); Kit.text(card, nm, Vector2(r.end.x - 30, y), 20, Kit.GOLD, null, 2); var bar := Rect2(x, y + 15, r.size.x - 72, 14); Kit.panel(card, bar, Color(1, 1, 1, 0.14), 0.5)
	if rp > 0: Kit.panel(card, Rect2(bar.position, Vector2(maxf(bar.size.x * rp / 100.0, 14.0), 14)), Kit.GOLD if rp >= 40 else Kit.ORANGE, 0.5)
	Ink.box(card, Rect2(bar.position + Vector2(bar.size.x * 0.4 - 1, -3), Vector2(2, 20)), Color(Kit.MIST, 0.7)); y += 58.0
	for sp: String in P.sports:
		var made := Places.built(look, sp); var a := 1.0 if made else 0.45; Wx.icon(card, sp, Vector2(x + 15, y + 8), 17.0, a); var t := ""
		if not made: t = Wx.s("card.soon", [Wx.s("sport." + sp)])
		elif Journey.is_king(d, look, sp): t = Wx.s("card.you"); Wx.icon(card, "crown", Vector2(r.end.x - 48, y + 7), 17.0)
		else: t = Wx.s("card.holder", [Roster.title(Places.rivals(look, sp, [who]).king)])
		Kit.text(card, t, Vector2(x + 42, y + 8), 20, Color(Kit.MIST, 1.0 if made else 0.6), Kit.body, 0, 0, Kit.INK, r.size.x - 110); y += 40.0
	if not Journey.king_ready(d, look, "basketball") and not Journey.king_ready(d, look, "football") and rp < Journey.KING_AT and not Places.ready(look).is_empty(): Kit.text(card, Wx.s("card.need_king", [Journey.KING_AT]), Vector2(x, y + 6), 17, Color(Kit.MIST, 0.7), Kit.body, 0, 0, Kit.INK, r.size.x - 60)
	Kit.flush(card)
func _enter_card() -> void:
	if stop != "": ride(look); return
	for c in card.get_children(): if c is SlantButton and not c.disabled: in_card = true; c.grab_focus(); return
func _leave_card() -> void:
	in_card = false; var f := get_viewport().gui_get_focus_owner(); if f: f.release_focus()

# ---------------------------------------------------------------- input
const ARROWS := {KEY_UP: Vector2.UP, KEY_DOWN: Vector2.DOWN, KEY_LEFT: Vector2.LEFT, KEY_RIGHT: Vector2.RIGHT, KEY_W: Vector2.UP, KEY_S: Vector2.DOWN, KEY_A: Vector2.LEFT, KEY_D: Vector2.RIGHT}
const PADS := {JOY_BUTTON_DPAD_UP: Vector2.UP, JOY_BUTTON_DPAD_DOWN: Vector2.DOWN, JOY_BUTTON_DPAD_LEFT: Vector2.LEFT, JOY_BUTTON_DPAD_RIGHT: Vector2.RIGHT}
func _back() -> void:
	if in_card: _leave_card()
	else: leave()
func _done() -> void: get_viewport().set_input_as_handled()
func _input(e: InputEvent) -> void:
	if ride_t >= 0.0:                        # whoever does not want to watch is there at once
		if ride_t > 0.15 and e.is_pressed() and not e.is_echo() and (e is InputEventKey or e is InputEventJoypadButton or e is InputEventScreenTouch or e is InputEventMouseButton): _done(); get_off(look)
		return
	if e is InputEventKey:
		if not e.pressed or e.echo: return
		device = "keys"; var k: int = e.physical_keycode if e.physical_keycode != 0 else e.keycode
		if k == KEY_ESCAPE: _done(); _back()
		elif k == KEY_M: _done(); overview()
		elif in_card and ARROWS.has(k) and ARROWS[k].x != 0.0: _done(); _leave_card(); step(ARROWS[k])
		elif in_card: pass
		elif ARROWS.has(k): _done(); step(ARROWS[k])
		elif k in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]: _done(); _enter_card()
	elif e is InputEventJoypadButton and e.pressed:
		device = "pad"
		if e.button_index == JOY_BUTTON_B: _done(); _back()
		elif e.button_index == JOY_BUTTON_Y: _done(); overview()
		elif not in_card and PADS.has(e.button_index): _done(); step(PADS[e.button_index])
		elif not in_card and e.button_index == JOY_BUTTON_A: _done(); _enter_card()
	elif e is InputEventJoypadMotion and absf(e.axis_value) > 0.5:
		device = "pad"
		if not in_card and e.axis in [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y]: _done()
	elif e is InputEventScreenTouch or e is InputEventMouseButton and e.device != InputEvent.DEVICE_ID_EMULATION: device = "touch"
func _read_stick() -> void:
	for p in Input.get_connected_joypads():
		var v := Vector2(Input.get_joy_axis(p, JOY_AXIS_LEFT_X), Input.get_joy_axis(p, JOY_AXIS_LEFT_Y))
		if v.length() < 0.35: stick = false
		elif v.length() > 0.6 and not stick and not in_card: stick = true; step(v)
## What no button has taken: a tap picks a place, a drag moves the map. Fingers and the mouse alike.
func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventScreenTouch: _point(e.index, e.position, e.pressed)
	elif e is InputEventScreenDrag: _drag(e.index, e.position)
	elif e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and e.device != InputEvent.DEVICE_ID_EMULATION: _point(-7777, e.position, e.pressed)
	elif e is InputEventMouseMotion and e.device != InputEvent.DEVICE_ID_EMULATION: _drag(-7777, e.position)
	elif e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN] and (e.button_index == MOUSE_BUTTON_WHEEL_UP) != (zoom_to > 0.5): overview()
func _point(i: int, p: Vector2, down: bool) -> void:
	if down:
		if _box().has_point(p) or finger != -(1 << 40): return
		finger = i; finger_o = p; finger_p = p; dragging = false
	elif i == finger:
		finger = -(1 << 40)
		if dragging: return
		var id := pick(p)
		if id == "": return
		if zoom_to < 0.5: overview()
		go(id)
func _drag(i: int, p: Vector2) -> void:
	if i != finger: return
	if p.distance_to(finger_o) > 14.0: dragging = true
	if dragging and zoom_to > 0.5: var k := 2.0 * tan(deg_to_rad(15.0)) * NEAR / over.size.y; pan -= Vector3((p.x - finger_p.x) * k, 0, (p.y - finger_p.y) * k / sin(deg_to_rad(47.0))); var o := pos + pan; pan = Vector3(clampf(o.x, -24.0, 48.0), 0, clampf(o.z, -14.0, 24.0)) - Vector3(pos.x, 0, pos.z)
	finger_p = p
## The place under a thumb: its square or its name, never further than a thumb is wide.
func pick(p: Vector2) -> String:
	var best := ""; var bd := 84.0
	for id: String in Places.ids(): var q := minf(p.distance_to(_screen(_node_at(id))), p.distance_to(_screen(_node_at(id) + Vector3(0, 0, 1.55)) + Vector2(0, 20))); if q < bd: bd = q; best = id
	return best
