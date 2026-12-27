class_name Studio
extends Node3D
## One's own side before the camera, on the court or the pitch it has just won on (CR-136). They show their cheers again and again; who plays walks round them with the camera. Nothing of a match is here.
const ROUND := 136                          # ticks from one time to the next: the cheer is over and the arms are down again
const LENS := [[1.0, 1.0, 0.0], [0.60, 1.46, 0.34], [1.72, 1.45, 0.0]]          # all of them, from the hips up, with the place: [how far, what it looks at (m up), how much nearer the hero]
const TURN := 0.95                           # rad to either side: further round stands the fence
const UP := Vector2(0.30, 2.70)            # m, how low and how high the camera goes
var stage: Node3D
var party := Party.new()
var chars: Array[CharModel] = []
var cam := Camera3D.new()
var foot := false
var turn := 0.16
var up := 1.05
var lens := 0
var style := ""                              # the cheer all of them do; "": everybody his own
var _at := Vector3.ZERO
var _to := Vector3.ZERO
var _new := true
## Who is on it: those of one's own side, the best of the match first if he is one of them, else who was played.
static func crew(r: Dictionary) -> Array:
	var l := []; for i in r.ids.size(): if int(r.teams[i]) == 0: l.append(r.ids[i])
	var m := int(r.mvp); if m >= 0 and int(r.teams[m]) == 0: l.erase(r.ids[m]); l.push_front(r.ids[m])
	return l
## stands: the court is there already, with its basket.
func setup(ids: Array, football: bool, place: String, ball: String, stands := false) -> void:
	foot = football
	if not stands:
		if foot: stage = FbStage.new().build(place)
		else: stage = Stage.new().build(place); add_child(Hoop.new())
		add_child(stage)
	party.mid = Party.PITCH if foot else Party.COURT; add_child(party); var rim_: Color = FbStage.rim() if foot else Stage.COURTS[Stage.now].rim
	for i: String in ids: var c := CharModel.new().build(i, true, foot); add_child(c); c.dress(0); c.rim(rim_, 0.75); chars.append(c); var b := MatchView.blob(0.42); add_child(b); c.set_meta("blob", b)
	party.last = ROUND - 14; party.stand(self, ids); _ball(ball); cam.fov = MatchView.FOV; cam.near = 0.1; cam.far = 160.0; add_child(cam); cam.current = true; _process(1.0 / 60.0)
## It lies on the ground beside the hero's foot.
func _ball(id: String) -> void:
	var at := Vector3(0.62, 0.0, party.mid + 0.50); var b := MatchView.blob(0.18, 0.5); b.position = at + Vector3.UP * 0.012; add_child(b)
	if foot: var f := FbBallView.new(); add_child(f); f.skin("classic"); f.position = at + Vector3.UP * FbPitch.R; return
	var s := SphereMesh.new(); s.radius = Court.R; s.height = Court.R * 2.0; s.radial_segments = 24; s.rings = 12; var m := ShaderMaterial.new(); m.shader = preload("res://shaders/ball.gdshader"); var o := MeshInstance3D.new(); o.mesh = s; o.material_override = m
	for k: Dictionary in Career.BALLS: if k.id == id: m.set_shader_parameter("base", Color(k.a)); m.set_shader_parameter("line", Color(k.b))
	o.position = at + Vector3.UP * Court.R; o.rotation = Vector3(0.5, 0.4, 0.3); add_child(o)
func _process(dt: float) -> void:
	party.gaze = (_at - Vector3(0, 0, party.mid)) * Vector3(0.62, 0.0, 0.62) + Vector3.UP * lerpf(1.55, _at.y, 0.6)          # they look into the camera
	party.step(self, dt); if party.n >= ROUND: party.again()
	for c in chars: var b: Node3D = c.get_meta("blob"); b.position = Vector3(c.position.x, 0.012, c.position.z); b.scale = Vector3.ONE * clampf(1.0 - c.position.y * 0.45, 0.4, 1.0)
	var z := get_viewport().get_visible_rect().size; var e := eye(z.x / maxf(z.y, 1.0)); var w := 1.0 if _new else 1.0 - exp(-dt * 12.0); _new = false; _at = _at.lerp(e[0], w); _to = _to.lerp(e[1], w); cam.look_at_from_position(_at, _to)
## Where the camera stands and what it looks at: as near as the width of the picture allows.
func eye(asp: float) -> Array[Vector3]:
	var L: Array = LENS[lens]; var wide := 0.0; for j in party.men.size(): wide = maxf(wide, absf((Party.SPOTS[j] as Vector2).x) + 0.95)
	var far := maxf(4.15, wide / (tan(deg_to_rad(MatchView.FOV * 0.5)) * asp * 0.92) + 0.4) * float(L[0]); var c := Vector3(0.0, 0.0, party.mid - 0.3 + float(L[2]))
	return [c + Vector3(sin(turn) * far, up if lens != 1 else maxf(up, 0.75), cos(turn) * far), c + Vector3.UP * lerpf(float(L[1]), float(L[1]) - 0.25, smoothstep(1.2, UP.y, up))]
## A finger on the picture, in parts of its height.
func drag(d: Vector2) -> void: turn = clampf(turn - d.x * 1.9, -TURN, TURN); up = clampf(up + d.y * 2.6, UP.x, UP.y)
func next_lens() -> void: lens = (lens + 1) % LENS.size()
## What they can do together: everybody his own, or one of the cheers that one of them knows.
func styles() -> Array: return [""] + FbCheer.ALL.filter(func(c: String) -> bool: return party.who.any(func(i: String) -> bool: return Cheers.knows(i, c)))
func next_style() -> void: var l := styles(); style = l[(l.find(style) + 1) % l.size()]; party.again()
func next_place() -> void: party.shift += 1; party.again()
