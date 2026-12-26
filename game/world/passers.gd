class_name Passers
extends Node3D
## People who have somewhere to go (CR-090, LIVE-02). Their bodies come with the place (tools/pipeline/world_walk.py -> ground_<place>.stg: walk_0, walk_1 …), and the same body goes round twice in other clothes.
## They walk with their feet: a foot stands where it was put down until it leaves the ground over its toes, the knee follows from hip and ankle, and the hip is as high as the leg that carries it allows. The numbers are worked out here for each of them, eight turns a frame, and the shader turns the limbs.
## grounds.json: pass [{body, way: [[x, z] or [x, z, seconds he stops there, which way he looks]], pace m/s, and what Folk.wear() knows}]. The way is a round: after the last point comes the first. Where they walk is asked for by tests/world_grounds.gd.
const RUNS := 2.2                          # m/s: from here on he runs: both feet are off the ground for a moment
const ON := [0.62, 0.36]                   # share of a round of his legs that one foot stands, walking and running
const BEAT := [1.06, 0.70]                 # s for one round, for a leg of 0.82 m
const TOE := [-0.62, -0.95]                # rad: how far the heel is up when the foot leaves the ground,
const HEEL := [0.26, 0.10]                 # and the toes when it comes down again
const LIFT := [0.030, 0.25]                # m on the way forward, on top of that,
const KICK := [0.0, 0.55]                  # rad: and the heel still further up
const BALL := 0.115                        # m from the ankle forward to where the foot rolls off
const ARM := [0.36, 0.55]                  # rad: how far an arm swings
const BACK := [0.0, 0.26]                  # and how far behind him the middle of that is
const ELBOW := [0.16, 1.62]
const TURN := 2.4                          # rad/s
const BODY := 0.24                         # m
const ROOM := 1.7                          # m from him they begin to make a bow round him
const HEAD := 3.2                          # and look at him from here on
const OTHER := 3.2                         # m from the lane of the bus to the one on the other side
const SPEED := 8.4                         # m/s
const FAR := 82.0                          # m along the road, to both sides
const EVERY := 31.0                        # s from one scooter to the next
static var _skins := {}
const LINES := [["uniform float beat = 0.0;", """uniform float beat = 0.0;
uniform vec3 leg_l = vec3(0.0);          // how far hip, knee and ankle have turned from the upright stance, forward is more than 0
uniform vec3 leg_r = vec3(0.0);
uniform vec2 toes = vec2(0.0);           // the front of a shoe stays flat while the heel comes up
uniform vec4 arm = vec4(0.0);            // left shoulder and elbow, right shoulder and elbow
uniform vec4 at_leg;                     // y and z of hip and knee,
uniform vec4 at_low;                     // of ankle and shoulder,
uniform vec4 at_top;                     // of elbow and neck
uniform float twist = 0.0;               // shoulders against hips
uniform float lean = 0.0;
uniform float look = 0.0;
vec2 swing(vec2 q, vec2 o, float a) { q -= o; float c = cos(a), s = sin(a); return o + vec2(q.x * c + q.y * s, q.y * c - q.x * s); }"""],
	["float up = smoothstep", "float up = 0.0 * smoothstep"],
	["VERTEX = v; ", """vec3 lim = CUSTOM0.xyz; float wl = abs(lim.x), wa = abs(lim.y), wk = clamp(lim.z, 0.0, 1.0), wf = clamp(lim.z - 1.0, 0.0, 1.0); vec3 lg = lim.x > 0.0 ? leg_l : leg_r; vec2 ar = lim.y > 0.0 ? arm.xy : arm.zw; float all = 0.0;
	if (wl > wa) { float tb = (lim.x > 0.0 ? toes.x : toes.y) * wf * smoothstep(TIP - 0.025, TIP + 0.025, v.z - at_low.y); v.yz = swing(v.yz, vec2(0.012, at_low.y + TIP), tb); all = tb; v.yz = swing(v.yz, at_low.xy, lg.z * wf); v.yz = swing(v.yz, at_leg.zw, lg.y * wk); v.yz = swing(v.yz, at_leg.xy, lg.x * wl); all += lg.z * wf + lg.y * wk + lg.x * wl; }
	else { if (wa > 0.0) { v.yz = swing(v.yz, at_top.xy, ar.y * wk); v.yz = swing(v.yz, at_low.zw, ar.x * wa); all = ar.y * wk + ar.x * wa; } else { float hd = smoothstep(at_top.z, at_top.z + 0.09, v.y) * lean * 0.7; v.yz = swing(v.yz, at_top.zw, hd); all = hd; } float ln = -lean * max(wa, smoothstep(at_leg.x - 0.06, at_leg.x + 0.30, VERTEX.y)); v.yz = swing(v.yz, at_leg.xy, ln); all += ln; }
	float tw = twist * mix(-0.5, 1.0, max(wa, smoothstep(at_leg.x, at_low.z, VERTEX.y))) + look * smoothstep(at_top.z, at_top.z + 0.09, VERTEX.y) * (1.0 - wa); mat2 rt = mat2(vec2(cos(tw), -sin(tw)), vec2(sin(tw), cos(tw))); v.xz = rt * v.xz; VERTEX = v; """],
	["nrm = NORMAL; open_ = step(0.45, max(up, lone));", "NORMAL.yz = swing(NORMAL.yz, vec2(0.0), all); NORMAL.xz = rt * NORMAL.xz; nrm = normalize(mat3(MODEL_MATRIX) * NORMAL); open_ = 0.0;"]]
var men: Array = []
var shade: MultiMeshInstance3D
var clock := 0.0
var scooter: MeshInstance3D; var road: Array; var rides := EVERY - 9.0; var hum: Dictionary
static func skin(people: ShaderMaterial) -> ShaderMaterial:
	var code := people.shader.code
	if not _skins.has(code):
		var s := Shader.new(); _skins[code] = s; var c := code
		for q: Array in LINES: assert(c.count(q[0]) == 1, q[0]); c = c.replace(q[0], q[1].replace("TIP", str(BALL)))
		s.code = c
	var m := people.duplicate() as ShaderMaterial; m.shader = _skins[code]; return m
## Those who stay where they are: at a table, on a bench, beside a cart (grounds.json, sit), a group in one order.
static func seats(scene: StreetScene, file: Dictionary) -> void:
	var mat: ShaderMaterial = null; var i := 0
	while file.has("walk_sit_%d" % i):
		var m: ArrayMesh = file["walk_sit_%d" % i]; if mat == null: mat = skin(scene.people); scene.skins.append(mat); scene.sitting = mat
		var n := MeshInstance3D.new(); n.mesh = m; n.material_override = mat; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.custom_aabb = m.get_aabb().grow(0.2); n.name = "Sit%d" % i; scene.add_child(n); scene.lod.add(n, m.get_aabb(), WorldLod.people(m, [0.5, 0.25]), scene.FOLK, false, scene.FACE); i += 1
## file: the opened file of the place
static func put(scene: StreetScene, list: Array, file: Dictionary) -> Passers:
	var P := Passers.new(); var H: Array = file.head.get("walk", []); scene.add_child(P)
	for i in list.size():
		var q: Dictionary = list[i]; var h: Dictionary = H[int(q.body)]; var m := Folk.wear(file["walk_%d" % int(q.body)], h.cloth, q, i + 31, false, true); var tall: float = q.get("tall", 1.0); var J := {}; for k: String in h.joint: J[k] = Vector2(h.joint[k][0], h.joint[k][1]) * Vector2(tall, 1.0)
		var node := MeshInstance3D.new(); var mat := skin(scene.people); node.mesh = m; node.material_override = mat; node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; var b := m.get_aabb(); node.custom_aabb = AABB(b.position - Vector3(0.3, 0.1, 0.6), b.size + Vector3(0.6, 0.3, 1.2)); P.add_child(node); scene.skins.append(mat)
		mat.set_shader_parameter("at_leg", Vector4(J.hip.x, J.hip.y, J.knee.x, J.knee.y)); mat.set_shader_parameter("at_low", Vector4(J.ankle.x, J.ankle.y, J.shoulder.x, J.shoulder.y)); mat.set_shader_parameter("at_top", Vector4(J.elbow.x, J.elbow.y, J.neck.x, J.neck.y))
		scene.lod.add(node, AABB(), WorldLod.people(m, [0.45, 0.2]), scene.FOLK, false, scene.FACE); var way: Array = q.way; var k := int(q.get("from", 0)); var a := Vector2(way[k][0], way[k][1]); var z: Array = way[(k + 1) % way.size()]
		var pace: float = q.get("pace", 1.2); var run := int(pace > RUNS); var l1: float = J.hip.distance_to(J.knee); var l2: float = J.knee.distance_to(J.ankle); var beat: float = BEAT[run] * sqrt((l1 + l2) / 0.82) * (pow(1.25 / pace, 0.35) if run == 0 else 1.0)
		P.men.append({"node": node, "mat": mat, "lod": scene.lod.list[-1], "way": way, "to": (k + 1) % way.size(), "p": a, "yaw": atan2(z[0] - a.x, z[1] - a.y), "v": pace, "pace": pace, "run": run, "J": J, "l1": l1, "l2": l2, "beat": beat, "step": pace * float(ON[run]) * beat, "ph": i * 0.37, "wait": 0.0, "turned": 0.0, "face": INF, "look": 0.0, "low": 0.0, "full": bool(h.who in ["mum", "grandma"]), "t0": lay(J.hip, J.knee), "s0": lay(J.knee, J.ankle), "feet": [Vector3.ZERO, Vector3.ZERO], "down": [1.0, 1.0]})
	var mm := MultiMesh.new(); var blob := MatchView.blob(0.40); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = blob.mesh; mm.instance_count = P.men.size(); P.shade = MultiMeshInstance3D.new(); P.shade.multimesh = mm; P.shade.material_override = blob.material_override; P.shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; P.add_child(P.shade); blob.free()
	P.step(0.0, Vector2(1000, 1000), null, 0.0); return P
## Somebody rides past on the other side of the road, against the way of the bus.
## who: the colours of the scooter, the shirt and the trousers.
func drive(scene: StreetScene, lane: Array, who: Array) -> void:
	scooter = MeshInstance3D.new(); scooter.mesh = _painted(StreetBus.kit().ride, who); var mat := skin(scene.people); scooter.material_override = mat; scooter.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; scooter.visible = false; scooter.rotation.y = float(lane[2]) + PI; add_child(scooter); scene.skins.append(mat); scene.lod.add(scooter, AABB(), WorldLod.people(scooter.mesh, [0.45, 0.2]), scene.FOLK, false, scene.FACE); hum = scene.lod.list[-1]
	var f := Vector3(sin(lane[2]), 0, cos(lane[2])); road = [Vector3(lane[0], 0, lane[1]) + Vector3(-f.z, 0, f.x) * OTHER, -f]
## One body for all places: what is only red in it is the paint of the scooter, in its shades, what is only green the shirt, only blue the trousers (tools/pipeline/world_walk.py).
static func _painted(m: ArrayMesh, who: Array) -> ArrayMesh:
	var a := m.surface_get_arrays(0); var c: PackedColorArray = a[Mesh.ARRAY_COLOR]; var P := who.map(func(s: String) -> Color: return Color(s))
	for i in c.size():
		var q := c[i]; var k := 0 if q.g + q.b < 0.004 and q.r > 0.1 else 1 if q.r + q.b < 0.004 and q.g > 0.1 else 2 if q.r + q.g < 0.004 and q.b > 0.1 else -1
		if k >= 0: var d: Color = P[k] * (q.r + q.g + q.b); d.a = q.a; c[i] = d.clamp()
	a[Mesh.ARRAY_COLOR] = c; var out := ArrayMesh.new(); out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, WorldLod._how(a)); return out
func _ride(dt: float) -> void:
	rides += dt; if rides > EVERY: rides = 0.0
	var s := rides * SPEED - FAR; scooter.visible = s < FAR; scooter.position = road[0] + road[1] * s; hum.box = AABB(scooter.position - Vector3(0.9, 0, 0.9), Vector3(1.8, 1.7, 1.8))
## The angle of a bone from straight down, forward is more than 0; a and b are (y, z).
static func lay(a: Vector2, b: Vector2) -> float: return atan2(b.y - a.y, a.x - b.x)
## Where the ankle is while the foot stands with its middle at z, turned by p: over the heel when it comes down, over the ball when it leaves. (y, z)
static func ankle(z: float, p: float, high: float) -> Vector2:
	var o := BALL if p < 0.0 else -0.05; var c := cos(p); var s := sin(p); return Vector2(high * c - o * s, z + o - o * c - high * s)
## One foot at u of its round: ankle (y, z), its turn, and whether it stands.
static func foot(u: float, m: Dictionary, g: float) -> Array:
	var r: int = m.run; var on: float = ON[r]; var high: float = m.J.ankle.x; var S: float = m.step * g; var toe: float = TOE[r] * g; var heel: float = HEEL[r] * g
	if u < on: var w := u / on; var p := heel * (1.0 - smoothstep(0.0, 0.20, w)) + toe * smoothstep(0.58 if r == 0 else 0.40, 1.0, w); return [ankle(S * (0.5 - w), p, high), p, 1.0]
	var w := (u - on) / (1.0 - on); var a := ankle(-S * 0.5, toe, high); var b := ankle(S * 0.5, heel, high); var e := smoothstep(0.0, 1.0, w); return [Vector2(lerpf(a.x, b.x, e) + LIFT[r] * g * sin(PI * pow(w, 0.8)), lerpf(a.y, b.y, e)), lerpf(toe, heel, smoothstep(0.15, 0.95, w)) - KICK[r] * g * sin(PI * smoothstep(0.0, 0.8, w)), 1.0 - smoothstep(0.0, 0.35, w)]
func _legs(m: Dictionary, dt: float) -> void:
	var g := clampf(m.v / m.pace, 0.0, 1.0); m.ph = fposmod(m.ph + dt / m.beat * float(g > 0.02), 1.0); var J: Dictionary = m.J; var r: int = m.run; var on: float = ON[r]; var hip: float = J.hip.x - (0.040 + 0.026 * cos(TAU * 2.0 * (m.ph - on * 0.5)) if r == 1 else 0.004) * g; var F := []; var full: float = (m.l1 + m.l2) * 0.997
	for k in 2: var f := foot(fposmod(m.ph + 0.5 * k, 1.0), m, g); F.append(f); if f[2] == 1.0: var d: float = (f[0] as Vector2).y - J.hip.y; hip = minf(hip, f[0].x + sqrt(maxf(full * full - d * d, 0.01)))
	m.low = lerpf(m.low, hip - J.hip.x, 1.0 - exp(-dt * 26.0)) if dt > 0.0 else hip - J.hip.x
	for k in 2:
		var h := Vector2(J.hip.x + m.low, J.hip.y); var a: Vector2 = F[k][0]; var d := clampf(h.distance_to(a), absf(m.l1 - m.l2) + 0.05, full); var on_ := lay(h, a); var t: float = on_ + acos(clampf((m.l1 * m.l1 + d * d - m.l2 * m.l2) / (2.0 * m.l1 * d), -1.0, 1.0)); var s: float = on_ - acos(clampf((m.l2 * m.l2 + d * d - m.l1 * m.l1) / (2.0 * m.l2 * d), -1.0, 1.0))
		var q := Vector3(t - m.t0, (s - m.s0) - (t - m.t0), 0.0); q.z = float(F[k][1]) - q.x - q.y; m.mat.set_shader_parameter("leg_l" if k == 0 else "leg_r", q); m.feet[k] = Vector3(a.x, a.y, F[k][1]); m.down[k] = F[k][2]
	m.mat.set_shader_parameter("toes", Vector2(-minf(m.feet[0].z, 0.0) * m.down[0], -minf(m.feet[1].z, 0.0) * m.down[1])); var c := cos(TAU * m.ph) * g; var A: float = ARM[r]; var B: float = BACK[r] * g; var E: float = lerpf(0.10, ELBOW[r], g); m.mat.set_shader_parameter("arm", Vector4(-A * c - B, E + 0.12 * maxf(-c, 0.0), A * c * (0.25 if m.full else 1.0) - B, E * (0.3 if m.full else 1.0) + 0.12 * maxf(c, 0.0) * float(not m.full)))
	m.mat.set_shader_parameter("twist", (0.11 if r == 0 else 0.20) * c); m.mat.set_shader_parameter("lean", (0.03 if r == 0 else 0.20) * g)
func step(dt: float, him: Vector2, street: Street, idle: float) -> void:
	clock += dt; if scooter != null: _ride(dt)
	for i in men.size():
		var m: Dictionary = men[i]; var goal := Vector2(m.way[m.to][0], m.way[m.to][1]); var to: Vector2 = goal - m.p; var away: Vector2 = m.p - him; var near := away.length(); var want: float = m.yaw; var v: float = m.pace
		if m.wait > 0.0: m.wait -= dt; v = 0.0; want = m.face if m.face != INF else m.yaw
		elif to.length() < (0.35 if m.way[m.to].size() > 2 else 0.8): var w: Array = m.way[m.to]; m.to = (m.to + 1) % m.way.size(); m.wait = w[2] if w.size() > 2 else 0.0; m.face = w[3] if w.size() > 3 else INF
		else:
			var dir := to.normalized()
			for q: Vector2 in [him] + men.filter(func(o: Dictionary) -> bool: return o != m).map(func(o: Dictionary) -> Vector2: return o.p):          # round whoever is in the way, on the side where he already is
				var e: Vector2 = q - m.p; var d := e.length(); if d > ROOM or e.dot(dir) < -0.1: continue
				var side := signf(dir.cross(e)); dir = (dir - Vector2(-dir.y, dir.x) * (side if side != 0.0 else 1.0) * (ROOM - d) * 1.1).normalized(); v *= clampf((d - 0.45) / 0.5, 0.0 if q == him else 0.4, 1.0)
			want = atan2(dir.x, dir.y)
		var off := wrapf(want - m.yaw, -PI, PI); m.turned = absf(clampf(off * 5.0, -TURN, TURN) * dt); m.yaw = wrapf(m.yaw + clampf(off * 5.0, -TURN, TURN) * dt, -PI, PI); v *= clampf(1.25 - absf(off), 0.3, 1.0); m.v = move_toward(m.v, v, dt * (2.2 if m.run == 0 else 4.0)); var was: Vector2 = m.p; m.p += Vector2(sin(m.yaw), cos(m.yaw)) * m.v * dt
		if street != null: m.p = street.push(m.p, BODY); if was.distance_to(m.p) < m.v * dt * 0.2 and m.v > 0.3: m.v *= 0.9
		_legs(m, dt); var node: MeshInstance3D = m.node; node.position = Vector3(m.p.x, m.low, m.p.y); node.rotation.y = m.yaw; m.lod.box = AABB(Vector3(m.p.x - 0.4, 0, m.p.y - 0.4), Vector3(0.8, 1.7, 0.8)); shade.multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(m.p.x, 0.013, m.p.y)))
		var see := wrapf(atan2(-away.x, -away.y) - m.yaw, -PI, PI); m.look = lerpf(m.look, clampf(see, -0.9, 0.9) if near < HEAD and absf(see) < 1.7 and m.run == 0 else 0.0, 1.0 - exp(-dt * 4.0)); m.mat.set_shader_parameter("look", m.look); m.mat.set_shader_parameter("idle", idle)
## He does not walk through them.
func make_way(p: Vector2, r: float) -> Vector2:
	for m: Dictionary in men: var e: Vector2 = p - m.p; var d := e.length(); if d < r + BODY: p = m.p + (e / d if d > 0.001 else Vector2(1, 0)) * (r + BODY)
	return p
