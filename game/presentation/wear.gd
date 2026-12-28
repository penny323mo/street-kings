class_name Wear
## Accessories (CR-059): what a character wears on top of his kit, in both sports. They change nothing but the look. The pieces are made by tools/pipeline/wear.py for each body and bend with it.
const SLOTS := {"head": ["none", "band", "knot"], "arm": ["none", "wrist", "sleeve", "sleeves"], "leg": ["none", "calf", "calves"]}
const PIECES := {"band": ["band"], "knot": ["knot"], "wrist": ["wristL", "wristR"]}          # these are meshes; the close-fitting ones are painted on the skin:
const TIGHT := {"sleeve": Vector4(0, 1, 0, 0), "sleeves": Vector4(1, 1, 0, 0), "calf": Vector4(0, 0, 0, 1), "calves": Vector4(0, 0, 1, 1)}
## [id, main colour, trim, stars it takes]
const COLOURS := [["white", Color("f2efe6"), Color("d8433b"), 0], ["black", Color("23262e"), Color("e9e4d6"), 0], ["red", Color("d8362f"), Color("f6f0e2"), 0], ["blue", Color("2a5fc4"), Color("f6f0e2"), 0], ["orange", Color("f07a1c"), Color("23262e"), 0], ["jade", Color("12a08a"), Color("f3d264"), 12], ["violet", Color("7a49c8"), Color("f3d264"), 24], ["gold", Color("e8b52c"), Color("23262e"), 36]]
const NONE := {"head": 0, "arm": 0, "leg": 0, "col": 0}
static var _files := {}          # the older six in one file, those who came later in another, which lies in their pack (CR-225)

static func of(id: String) -> Dictionary: return mend(SaveGame.data.get("wear", {}).get(id))
static func mend(v: Variant) -> Dictionary:
	var r := NONE.duplicate()
	if v is Dictionary: for k: String in r: if SaveGame._in(v.get(k), 0, (COLOURS.size() if k == "col" else SLOTS[k].size()) - 1): r[k] = int(v[k])
	return r
static func bare(w: Dictionary) -> bool: return w.head == 0 and w.arm == 0 and w.leg == 0
static func open(col: int) -> bool: return Career.stars() >= int(COLOURS[col][3])

## Left arm, right arm, left calf, right calf. Mika has a black sleeve of her own on the right arm, so a single one goes on the left; Ning has one on the left, there it is as always.
static func tight(id: String, piece: String) -> Vector4: return Vector4(1, 0, 0, 0) if id == "mika" and piece == "sleeve" else TIGHT.get(piece, Vector4.ZERO)
## Puts w on a built character; what he wore before comes off. Bands and knot together are one mesh.
static func put(m: CharModel, w: Dictionary) -> void:
	var old := m.skel.get_node_or_null("wear"); if old: m.skel.remove_child(old); old.free()
	var c: Array = COLOURS[w.col]; var t := Vector4.ZERO
	for slot: String in SLOTS: t += tight(m.head.id, SLOTS[slot][w[slot]])
	m.body_mat.set_shader_parameter("tight", t); m.body_mat.set_shader_parameter("cloth", c[1]); m.body_mat.set_shader_parameter("trim", c[2])
	if w.head == 0 and SLOTS.arm[w.arm] != "wrist": return
	var o := MeshInstance3D.new(); o.name = "wear"; o.mesh = _mesh(m.head.id, w); o.skin = m.mesh.skin; m.skel.add_child(o); o.skeleton = NodePath(".."); o.custom_aabb = m.mesh.custom_aabb
	var im := Image.create(2, 1, false, Image.FORMAT_RGB8); im.set_pixel(0, 0, c[1]); im.set_pixel(1, 0, c[2]); var mat := ShaderMaterial.new(); mat.shader = preload("res://shaders/toon.gdshader"); mat.set_shader_parameter("atlas", ImageTexture.create_from_image(im))
	o.set_surface_override_material(0, mat); o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; follow(m)          # it lies on the body, whose shadow is there already
## The same edge light and the same outline as the body it lies on.
static func follow(m: CharModel) -> void:
	var o := m.skel.get_node_or_null("wear") as MeshInstance3D; if o == null: return
	var mat := o.get_surface_override_material(0) as ShaderMaterial; mat.next_pass = m.body_mat.next_pass
	for k: String in ["rim_col", "rim_amount", "grey"]:
		var v: Variant = m.body_mat.get_shader_parameter(k); if v != null: mat.set_shader_parameter(k, v)
static func _open(id: String) -> Dictionary:
	var p := "res://assets/chars/%s.bin" % ("wear_six" if id in Packs.CAST else "wear"); if _files.has(p): return _files[p]
	var b := FileAccess.get_file_as_bytes(p); assert(b.slice(0, 4).get_string_from_ascii() == "WEA2"); b = b.slice(8).decompress(b.decode_u32(4), FileAccess.COMPRESSION_DEFLATE); var n := b.decode_u32(0); _files[p] = {"head": JSON.parse_string(b.slice(4, 4 + n).get_string_from_utf8()), "b": b, "at": 4 + n}; return _files[p]
## The place along arm and leg of every vertex of a body (UV2).
static func zone(id: String) -> PackedVector2Array:
	var _file := _open(id); var h: Array = _file.head[id].zone; var o: int = _file.at + int(h[0]); var b: PackedByteArray = _file.b; return b.slice(o, o + int(h[1]) * 8).to_vector2_array()
static func _mesh(id: String, w: Dictionary) -> ArrayMesh:
	var _file := _open(id); var v := PackedVector3Array(); var nr := PackedVector3Array(); var uv := PackedVector2Array(); var bo := PackedInt32Array(); var we := PackedFloat32Array(); var ix := PackedInt32Array(); var b: PackedByteArray = _file.b
	for slot: String in SLOTS:
		for piece: String in PIECES.get(SLOTS[slot][w[slot]], []):
			var h: Array = _file.head[id][piece]; var o: int = _file.at + int(h[0]); var n := int(h[1]); var base := v.size(); var p := o; var q := p + n * 6; var r := q + n * 3; var s := r + n * 4; var c := s + n * 4; var t := c + n
			for i in n:
				v.append(Vector3(b.decode_s16(p + i * 6), b.decode_s16(p + i * 6 + 2), b.decode_s16(p + i * 6 + 4)) / 8000.0); nr.append(Vector3(b.decode_s8(q + i * 3), b.decode_s8(q + i * 3 + 1), b.decode_s8(q + i * 3 + 2)).normalized()); uv.append(Vector2(0.25 + 0.5 * b[c + i], 0.9))
				for k in 4: bo.append(b[r + i * 4 + k]); we.append(b[s + i * 4 + k] / 255.0)
			for i in int(h[2]) * 3: ix.append(base + b.decode_u16(t + i * 2))
	var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_NORMAL] = nr; a[Mesh.ARRAY_TEX_UV] = uv; a[Mesh.ARRAY_BONES] = bo; a[Mesh.ARRAY_WEIGHTS] = we; a[Mesh.ARRAY_INDEX] = ix
	var am := ArrayMesh.new(); am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); return am
