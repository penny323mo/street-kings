class_name RackView
extends Node3D
## What a shooting contest puts on the court (CR-066): five racks with their balls, a mark on the floor at each, and the balls that fly or roll while the next one is in the hands.
const POOL := 6
const GOLD := [Color("f2b51c"), Color("3a2408")]
var run: MatchRunner
var ball: MeshInstance3D                   # the ball of the match
var skin := []                             # its two colours
var stock: Array[MultiMeshInstance3D] = [] # on the racks: plain, gold
var loose: Array[MeshInstance3D] = []
var shade: Array[MeshInstance3D] = []
var ring := MeshInstance3D.new()
var shown := -1

func setup(r: MatchRunner, b: MeshInstance3D) -> void:
	run = r; ball = b; var id := Stage.now; var C: Dictionary = Stage.COURTS[id]; var paint := Stage._sm("prop", {"pano": Stage.pano(id), "lit": C.lit, "shade": C.shade})
	var m := Mesher.new(); for i in 5: _rack(m, i)
	_put(m.mesh(), paint, self)
	var f := Mesher.new(); f.paint(Color("f6efe2"), 0.0, 0.25); for i in 5: f.torus(Court.up(Shootout.SPOTS[i], 0.004), 0.46, 0.014, 40, 6)
	_put(f.mesh(), paint, self)
	var g := Mesher.new(); g.paint(Kit.GOLD, 0.0, 0.9); g.torus(Vector3.ZERO, 0.46, 0.026, 40, 6); ring = _put(g.mesh(), paint, self)
	for k in 2:
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = ball.mesh; mm.instance_count = 20 if k == 0 else 5; var n := MultiMeshInstance3D.new(); n.multimesh = mm; n.material_override = _mat(k == 1); add_child(n); stock.append(n)
	for i in POOL: var q := _put(ball.mesh, _mat(false), self); q.visible = false; loose.append(q); var s := MatchView.blob(0.20, 0.55); s.visible = false; add_child(s); shade.append(s)
	_fill()

func _put(mesh: Mesh, mt: Material, to: Node3D) -> MeshInstance3D:
	var i := MeshInstance3D.new(); i.mesh = mesh; i.material_override = mt; i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; to.add_child(i); return i
func _mat(gold: bool) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = preload("res://shaders/ball.gdshader"); if gold: _dye(m, GOLD)
	return m
static func _dye(m: ShaderMaterial, c: Array) -> void: m.set_shader_parameter("base", c[0]); m.set_shader_parameter("line", c[1])
## The balls have the colours the player has chosen.
func wear(a: Color, b: Color) -> void: skin = [a, b]; _dye(stock[0].material_override, skin)

## Two bent side frames on small wheels, two rails the balls lie on, a bar below that keeps it stiff.
func _rack(m: Mesher, i: int) -> void:
	var u := Court.up(Shootout.ALONG[i]); var w := Vector3(-u.z, 0, u.x); var c := Court.up(Shootout.RACKS[i]); var l := Shootout.LONG * 0.5 + 0.05; var rail := Shootout.HIGH + Court.R - sqrt(pow(Court.R + 0.014, 2.0) - 0.0064)
	for s: float in [-1.0, 1.0]:
		m.paint(Color("e9e4da"), 0.35); m.tube(c + w * 0.08 * s + u * -l + Vector3.UP * rail, c + w * 0.08 * s + u * l + Vector3.UP * rail, 0.014, 0.014, 10)
		var e := c + u * l * s; m.paint(Color("20232b"), 0.25)
		m.pipe([e + w * 0.24 + Vector3.UP * 0.075, e + w * 0.225 + Vector3.UP * 0.30, e + w * 0.13 + Vector3.UP * (rail - 0.10), e + w * 0.10 + Vector3.UP * (rail + 0.05), e + w * 0.05 + Vector3.UP * (rail + 0.085), e - w * 0.05 + Vector3.UP * (rail + 0.085), e - w * 0.10 + Vector3.UP * (rail + 0.05), e - w * 0.13 + Vector3.UP * (rail - 0.10), e - w * 0.225 + Vector3.UP * 0.30, e - w * 0.24 + Vector3.UP * 0.075], 0.018, 10)
		m.pipe([e + w * 0.225 + Vector3.UP * 0.30, e + w * 0.10 + Vector3.UP * 0.27, e - w * 0.10 + Vector3.UP * 0.27, e - w * 0.225 + Vector3.UP * 0.30], 0.014, 8)
		m.paint(Kit.ORANGE, 0.10); m.tube(e + w * 0.145 + Vector3.UP * (rail - 0.22), e - w * 0.145 + Vector3.UP * (rail - 0.22), 0.045, 0.045, 14)
		m.paint(Color("3a3d45"), 0.05); for q: float in [-1.0, 1.0]: m.tube(e + w * 0.24 * q + u * -0.016 + Vector3.UP * 0.038, e + w * 0.24 * q + u * 0.016 + Vector3.UP * 0.038, 0.038, 0.038, 14)
	m.paint(Color("20232b"), 0.25); m.tube(c - u * l + Vector3.UP * 0.27, c + u * l + Vector3.UP * 0.27, 0.016, 0.016, 10)

func _fill() -> void:
	var c := run.sim.contest; shown = c.left.reduce(func(a: int, b: int) -> int: return a + b, 0)
	for r in 5:
		for k in 5:
			var there: bool = k >= Shootout.PER - c.left[r]; var turn := Basis.from_euler(Vector3(r * 1.3 + k * 2.1, k * 1.7 + r, r * 0.6)); var t := Transform3D(turn if there else Basis.from_scale(Vector3.ONE * 0.0001), Shootout.place(r, k))
			if k == 4: stock[1].multimesh.set_instance_transform(r, t)
			else: stock[0].multimesh.set_instance_transform(r * 4 + k, t)

## a: how far this picture is between two ticks. Returns the ball the net has to feel: [where, how fast].
func step(a: float, dt: float, bp: Vector3, v: Vector3) -> Array:
	var c := run.sim.contest; if c.left.reduce(func(x: int, y: int) -> int: return x + y, 0) != shown: _fill()
	ball.visible = not c.idle; var near := [bp, v]; var hoop := Vector3(0, Court.HOOP_Y - 0.15, 0)
	for i in POOL:
		var on: bool = i < c.flying.size(); loose[i].visible = on; shade[i].visible = on; if not on: continue
		var f: Dictionary = c.flying[-1 - i]; var b: BallSolver = f.ball; var at := b.pos - b.vel * Court.TICK * (1.0 - a); var k := clampf((Shootout.REST - f.age) / 18.0, 0.01, 1.0)
		if not f.has("turn"): f["turn"] = Basis.IDENTITY
		if b.rot.length() > 0.1: f.turn = (Basis(b.rot.normalized(), minf(b.rot.length(), 45.0) * dt) * f.turn).orthonormalized()
		loose[i].transform = Transform3D((f.turn as Basis).scaled(Vector3.ONE * k), at); shade[i].position = Vector3(at.x, 0.014, at.z); shade[i].scale = Vector3.ONE * clampf(1.25 - at.y * 0.22, 0.45, 1.2) * k
		_dye(loose[i].material_override, GOLD if f.get("gold", false) else skin)
		if at.distance_to(hoop) < near[0].distance_to(hoop): near = [at, b.vel]
	var r := c.rack(run.sim.players[0]); ring.visible = r >= 0 and c.stage != Shootout.OVER
	if r >= 0: var beat := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.006); ring.position = Court.up(Shootout.SPOTS[r], 0.008); ring.scale = Vector3(1.0 + 0.07 * beat, 1.0, 1.0 + 0.07 * beat)
	return near
## The colours of the ball in the hands.
func hand(gold: bool) -> void: _dye(ball.material_override, GOLD if gold else skin)
