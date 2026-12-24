class_name Stg
extends RefCounted
## Reads the file of a baked place (tools/pipeline/stg.py writes it and says why it looks like this). Every array of numbers is a grey PNG with one row for each byte of an element; the engine unpacks it, puts the rows side by side and turns the steps into numbers.
## No loop here runs over single points: in the browser that would take longer than everything else.

static func _file(path: String) -> Array:
	var b := FileAccess.get_file_as_bytes(path); assert(b.slice(0, 4).get_string_from_ascii() == "STG3", path); var n := b.decode_u32(8)
	return [JSON.parse_string(b.slice(12, 12 + n).decompress(b.decode_u32(4), FileAccess.COMPRESSION_DEFLATE).get_string_from_utf8()), b.slice(12 + n)]
## Only what stands before the pictures: sizes, and what a place says about itself.
static func head(path: String) -> Dictionary: return _file(path)[0]
## The bytes of n elements, k for each. q.p names the rows that are there, all others are zero.
static func _bytes(b: PackedByteArray, q: Dictionary, n: int) -> PackedByteArray:
	var out := Image.create_empty(int(q.k), n, false, Image.FORMAT_L8); if q.p.is_empty(): return out.get_data()
	var im := Image.new(); im.load_png_from_buffer(b.slice(int(q.at), int(q.at) + int(q.len))); var rows := im.get_data()
	for j: int in q.p.size(): out.blit_rect(Image.create_from_data(1, n, false, Image.FORMAT_L8, rows.slice(j * n, j * n + n)), Rect2i(0, 0, 1, n), Vector2i(int(q.p[j]), 0))
	return out.get_data()
static func _to(b: PackedByteArray, n: int, from: Image.Format, to: Image.Format) -> PackedByteArray:
	var im := Image.create_from_data(n, 1, false, from, b); im.convert(to); return im.get_data()
static func _vec3(b: PackedByteArray, q: Dictionary, n: int) -> PackedVector3Array:
	var a := _bytes(b, q, n); if q.g == 0.0: return a.to_vector3_array()
	var v := _to(a, n, Image.FORMAT_RGB16I, Image.FORMAT_RGBF).to_vector3_array(); var s: float = 1.0 / q.g; var out := PackedVector3Array()
	for i: int in q.r.size(): var r: Array = q.r[i]; out.append_array(Transform3D(Basis.from_scale(Vector3(s, s, s)), Vector3(r[1] * s, r[2] * s, r[3] * s)) * (v if q.r.size() == 1 else v.slice(int(r[0]), int(q.r[i + 1][0]) if i + 1 < q.r.size() else n)))
	return out
static func _vec2(b: PackedByteArray, q: Dictionary, n: int) -> PackedVector2Array:
	var a := _bytes(b, q, n); if q.g == 0.0: return a.to_vector2_array()
	var v := _to(a, n, Image.FORMAT_RG16I, Image.FORMAT_RGF).to_vector2_array(); var s: float = 1.0 / q.g; var out := PackedVector2Array()
	for i: int in q.r.size(): var r: Array = q.r[i]; out.append_array(Transform2D(Vector2(s, 0), Vector2(0, s), Vector2(r[1] * s, r[2] * s)) * (v if q.r.size() == 1 else v.slice(int(r[0]), int(q.r[i + 1][0]) if i + 1 < q.r.size() else n)))
	return out

## CUSTOM0 is where a point can go. People: the way to their second pose and, in w, the normal there in three times seven bits; live.gdshader has its own meaning for three numbers.
const FLAGS := Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
const FLAGS_PEOPLE := Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
static func _poses(way: PackedVector3Array, nrm: PackedByteArray, n: int) -> PackedFloat32Array:
	var w := Transform3D(Vector3(16384, 0, 0), Vector3(128, 0, 0), Vector3(1, 0, 0), Vector3.ZERO) * _to(nrm, n, Image.FORMAT_RGB16I, Image.FORMAT_RGBF).to_vector3_array()          # x = 16384 a + 128 b + c
	var out := Image.create_empty(4, n, false, Image.FORMAT_RF); out.blit_rect(Image.create_from_data(3, n, false, Image.FORMAT_RF, way.to_byte_array()), Rect2i(0, 0, 3, n), Vector2i.ZERO)
	out.blit_rect(Image.create_from_data(3, n, false, Image.FORMAT_RF, w.to_byte_array()), Rect2i(0, 0, 1, n), Vector2i(3, 0)); return out.get_data().to_float32_array()
## name of a surface -> mesh, <name>_lo -> its indices with fewer triangles, "built" and "spots" of the people, "head".
static func open(path: String) -> Dictionary:
	var f := _file(path); var hd: Dictionary = f[0]; var b: PackedByteArray = f[1]; var out := {"head": hd, "built": hd.get("built", []), "spots": hd.get("spots", []).map(func(q: Array) -> Vector3: return Vector3(q[0], q[1], q[2]))}
	for k: String in hd.surfaces:
		var s: Dictionary = hd.surfaces[k]; var n := int(s.nv); var a := []; a.resize(Mesh.ARRAY_MAX); var how := 0
		a[Mesh.ARRAY_VERTEX] = _vec3(b, s.v, n); a[Mesh.ARRAY_TEX_UV] = _vec2(b, s.uv, n); a[Mesh.ARRAY_COLOR] = _to(_bytes(b, s.c, n), n, Image.FORMAT_RGBA8, Image.FORMAT_RGBAF).to_color_array(); a[Mesh.ARRAY_INDEX] = _bytes(b, s.i, int(s.ni)).to_int32_array()
		if s.has("n"): a[Mesh.ARRAY_NORMAL] = _vec3(b, s.n, n)
		if s.has("uv2"): a[Mesh.ARRAY_TEX_UV2] = _vec2(b, s.uv2, n)
		if s.has("m"): a[Mesh.ARRAY_CUSTOM0] = _poses(_vec3(b, s.x, n), _bytes(b, s.m, n), n); how = FLAGS_PEOPLE
		elif s.has("x"): a[Mesh.ARRAY_CUSTOM0] = _vec3(b, s.x, n).to_byte_array().to_float32_array(); how = FLAGS
		var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, how); out[k] = m
		if s.has("lo"): out[k + "_lo"] = _bytes(b, s.lo, int(s.nlo)).to_int32_array()
	return out
