class_name CharModel
extends Node3D
## Loads a .skm character (tools/pipeline/build_chars.py) into a Skeleton3D whose rest pose is an identity T-pose.
static var cache := {}
var skel := Skeleton3D.new()
var mesh := MeshInstance3D.new()
var head: Dictionary
var body_mat: ShaderMaterial
var face_mat: ShaderMaterial
var line_mat: Material
var hip := 0.95
var ankle := 0.1
var height := 1.8
var body := ""                             # the file of what he wears: his name, on a football pitch with _fb behind it (CR-088)

static func _load(id: String) -> Dictionary:
	if cache.has(id): return cache[id]
	var b := FileAccess.get_file_as_bytes("res://assets/chars/%s.skm" % id)
	if b.slice(0, 4).get_string_from_ascii() == "SKM2": b = b.slice(8).decompress(b.decode_u32(4), FileAccess.COMPRESSION_DEFLATE)          # packed as a whole (tools/pipeline/skm.py); inside is the plain layout
	if b.slice(0, 4).get_string_from_ascii() != "SKM1": push_error("assets/chars/%s.skm is neither SKM1 nor SKM2, or it is damaged" % id); return {}
	var n := b.decode_u32(4)
	var hd: Dictionary = JSON.parse_string(b.slice(8, 8 + n).get_string_from_utf8())
	var am := ArrayMesh.new(); var own: ArrayMesh = _load(hd.base).mesh if hd.has("base") else null
	for s: Dictionary in hd.surfaces:
		var nv := int(s.nv); var ni := int(s.ni); var o := 8 + n
		var a := []; a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = b.slice(o + int(s.v), o + int(s.v) + nv * 12).to_vector3_array()
		a[Mesh.ARRAY_NORMAL] = b.slice(o + int(s.n), o + int(s.n) + nv * 12).to_vector3_array()
		a[Mesh.ARRAY_TEX_UV] = b.slice(o + int(s.uv), o + int(s.uv) + nv * 8).to_vector2_array()
		if am.get_surface_count() == 0: a[Mesh.ARRAY_TEX_UV2] = b.slice(o + int(hd.z), o + int(hd.z) + nv * 8).to_vector2_array() if own else Wear.zone(id)          # painted sleeves (CR-059)
		a[Mesh.ARRAY_BONES] = b.slice(o + int(s.b), o + int(s.b) + nv * 16).to_int32_array()
		a[Mesh.ARRAY_WEIGHTS] = b.slice(o + int(s.w), o + int(s.w) + nv * 16).to_float32_array()
		a[Mesh.ARRAY_INDEX] = b.slice(o + int(s.i), o + int(s.i) + ni * 4).to_int32_array()
		if own: _head_on(a, own.surface_get_arrays(0), int(hd.from[0]), int(hd.from[1]))
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	if own: am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, own.surface_get_arrays(1))
	var sk := Skin.new()
	for i in hd.bones.size():
		var q: Array = hd.bind[i]
		var t := Transform3D(Basis(Vector3(q[0], q[1], q[2]), Vector3(q[3], q[4], q[5]), Vector3(q[6], q[7], q[8])), Vector3(q[9], q[10], q[11]))
		sk.add_bind(i, t.affine_inverse())
	cache[id] = {"hd": hd, "mesh": am, "skin": sk}
	return cache[id]

## A second outfit has no neck, head and hair of its own: they are the last part of the first one, from vertex v0 and index i0 on.
static func _head_on(a: Array, b: Array, v0: int, i0: int) -> void:
	var at: int = a[Mesh.ARRAY_VERTEX].size() - v0
	for k: int in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2]: a[k].append_array(b[k].slice(v0))
	for k: int in [Mesh.ARRAY_BONES, Mesh.ARRAY_WEIGHTS]: a[k].append_array(b[k].slice(v0 * 4))
	var ix: PackedInt32Array = b[Mesh.ARRAY_INDEX].slice(i0)
	for i in ix.size(): ix[i] += at
	a[Mesh.ARRAY_INDEX].append_array(ix)
## Are the football clothes here? On the web they come after the start (CR-064); until then he plays in what he has on.
static func has_kit(id: String) -> bool: return Packs.has("cast_fb" if id in Packs.CAST else "fb_kit") and FileAccess.file_exists("res://assets/chars/%s_fb.skm" % id)

const STAND_IN := {"ning": "mika", "nuno": "lok", "hoi": "imani", "teo": "rocco", "sena": "imani", "lou": "chiu"}
func build(id: String, outline := true, football := false) -> CharModel:
	var kit := Vector3(0, 1, 1); var w := Wear.of(id)
	if id == MyPlayer.ID: kit = MyPlayer.kit(); id = MyPlayer.look()
	if id in Packs.CAST and not Packs.has("cast"): push_warning("%s is not here yet: whoever asks has to wait for Packs.of_people" % id); id = STAND_IN[id]          # no page and no match comes so far (CR-225); if one did, somebody of that build stands there, not nobody
	body = id + ("_fb" if football and has_kit(id) else ""); var c := _load(body); head = c.hd
	hip = head.hip; ankle = head.ankle; height = head.height
	for i in head.bones.size():
		skel.add_bone(head.bones[i])
		if head.parents[i] >= 0: skel.set_bone_parent(i, int(head.parents[i]))
		var r: Array = head.rest[i]
		skel.set_bone_rest(i, Transform3D(Basis.IDENTITY, Vector3(r[0], r[1], r[2])))
	skel.reset_bone_poses()
	add_child(skel)
	mesh.mesh = c.mesh; mesh.skin = c.skin; skel.add_child(mesh); mesh.skeleton = NodePath("..")
	mesh.custom_aabb = AABB(Vector3(-1.4, -0.4, -1.4), Vector3(2.8, 3.6, 2.8))
	body_mat = _mat("res://assets/chars/%s.png" % body, outline); face_mat = _mat("res://assets/chars/%s_face.png" % id, false)
	body_mat.set_shader_parameter("kit", kit); mesh.set_surface_override_material(0, body_mat); mesh.set_surface_override_material(1, face_mat); face_mat.set_shader_parameter("cast", 0.0)
	Wear.put(self, w); return self

## Team kit (CR-052): 0 light, 1 dark. Cut, print and number stay his own; so do hair, face and shoes.
const TEAM_KIT := ["home", "away"]
func dress(team: int) -> void: body_mat.set_shader_parameter("atlas", load("res://assets/chars/%s_%s.png" % [body, TEAM_KIT[team]])); body_mat.set_shader_parameter("kit", Vector3(0, 1, 1))
## The other side has no colour at all, from the hair to the shoes (CR-076): who plays with you is told from who plays against you by the whole figure, also where only an arm shows behind somebody.
func grey(on: bool) -> void: fade(float(on))
## And half way back to his colours (CR-195).
func fade(k: float) -> void:
	for m: ShaderMaterial in [body_mat, face_mat]: m.set_shader_parameter("grey", k)
	Wear.follow(self)
## Only against somebody: alone on the court everybody wears his own.
## human: the player who is steered, or -1 when nobody is (a match behind the title): there is no other side then, and both keep their colours.
static func dress_teams(chars: Array[CharModel], players: Array, human := -1) -> void:
	if players.any(func(p: Object) -> bool: return p.team != players[0].team): for i in chars.size(): chars[i].dress(players[i].team); chars[i].grey(human >= 0 and players[i].team != players[human].team)
## The light of the place on the edge of the body (the menu keeps the quiet one).
func rim(c: Color, k: float) -> void:
	for m: ShaderMaterial in [body_mat, face_mat]: if m: m.set_shader_parameter("rim_col", c); m.set_shader_parameter("rim_amount", k * (0.5 if m == face_mat else 1.0))
	Wear.follow(self)
func _mat(tex: String, outline: bool) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = preload("res://shaders/toon.gdshader")
	m.set_shader_parameter("atlas", load(tex))
	if outline:
		var o := ShaderMaterial.new(); o.shader = preload("res://shaders/outline.gdshader"); m.next_pass = o
	return m

## Outlines cost a second draw of every character.
func outline(on: bool) -> void:
	if line_mat == null: line_mat = body_mat.next_pass
	body_mat.next_pass = line_mat if on else null; Wear.follow(self)
func expression(i: int) -> void: face_mat.set_shader_parameter("cell", Vector2(0.5 * (i % 2), 0.5 * (i / 2)))
