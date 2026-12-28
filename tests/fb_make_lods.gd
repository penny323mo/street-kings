extends SceneTree
## Makes the lighter triangle lists of the characters for a match (FB-CAM-01): the same vertices, fewer triangles. Run it again when a character has got a new body; tests/fb_load.gd says when that is due.
## godot --headless --path game -s ../tests/fb_make_lods.gd [-- ids=ning,lou]        writes game/fb/view/lod/<id>.bin
const MAIN := 0.45                           # share of the triangles kept for the body at the distance of a match
const SHADE := 0.16                          # and for the figure that only throws the shadow
const HEAD := 4                              # bone
static func _on_head(a: Array, i: int) -> bool:
	var k := (a[Mesh.ARRAY_BONES] as PackedInt32Array).size() / (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	for j in k: if a[Mesh.ARRAY_BONES][i * k + j] == HEAD and a[Mesh.ARRAY_WEIGHTS][i * k + j] > 0.5: return true
	return false
static func _lods(a: Array, idx: PackedInt32Array) -> Array[PackedInt32Array]:
	var out: Array[PackedInt32Array] = [idx]; if idx.is_empty(): return out
	var b := a.duplicate(); b[Mesh.ARRAY_INDEX] = idx; var im := ImporterMesh.new(); im.add_surface(Mesh.PRIMITIVE_TRIANGLES, b); im.generate_lods(25.0, 60.0, [])
	for i in im.get_surface_lod_count(0): out.append(im.get_surface_lod_indices(0, i))
	return out
static func _near(l: Array[PackedInt32Array], aim: float) -> PackedInt32Array:
	var best := l[0]
	for g in l: if absf(g.size() - aim) < absf(best.size() - aim): best = g
	return best
func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://fb/view/lod")); var bad := 0
	var who := Roster.LIST.map(func(x: Dictionary) -> String: return x.id); for i: String in Packs.CAST: if not i in who: who.append(i)
	for q: String in OS.get_cmdline_user_args(): if q.begins_with("ids="): who = Array(q.substr(4).split(","))          # only these; the files of the others stay as they are
	for d: Dictionary in who.map(func(x: String) -> Dictionary: return {"id": x}) + who.map(func(x: String) -> Dictionary: return {"id": x, "fb": true}):          # in the clothes of both sports (CR-088)
		var c := CharModel.new().build(d.id, true, d.has("fb")); var m: ArrayMesh = c.mesh.mesh; var out := {"id": c.body, "key": FbLod.key(m), "main": [], "shade": [], "main_v": [], "shade_v": []}; var n := [0, 0, 0]; var nv := [0, 0, 0]
		for s in m.get_surface_count():
			var a := m.surface_get_arrays(s); var full: PackedInt32Array = a[Mesh.ARRAY_INDEX]; 
			var whole := _lods(a, full); var top := PackedInt32Array(); var rest := PackedInt32Array()          # hair lies a few millimetres over the scalp: fewer triangles there and the skin shows through it, so the head keeps all of them
			for i in range(0, full.size(), 3):
				var on := 0; for q in 3: on += int(_on_head(a, full[i + q]))
				for q in 3: (top if on == 3 else rest).append(full[i + q])
			var below := _lods(a, rest)
			for w in 2:
				var best := _near(whole, full.size() * SHADE) if w == 1 else top + _near(below, rest.size() * MAIN)
				var new_i := {}; var keep := PackedInt32Array(); var idx := PackedInt32Array()          # only the vertices that are still used: all others would be moved with the bones for nothing
				for i in best:
					if not new_i.has(i): new_i[i] = keep.size(); keep.append(i)
					idx.append(new_i[i])
				var k: String = ["main", "shade"][w]; out[k].append(idx); out[k + "_v"].append(keep); n[w + 1] += best.size() / 3; nv[w + 1] += keep.size()
			n[0] += full.size() / 3; nv[0] += (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
		var f := FileAccess.open_compressed("res://fb/view/lod/%s.bin" % c.body, FileAccess.WRITE, FileAccess.COMPRESSION_ZSTD); f.store_var(out); f.close(); print("%s  %d triangles -> %d in a match, %d for the shadow, %d kB" % [c.body, n[0], n[1], n[2], FileAccess.get_file_as_bytes("res://fb/view/lod/%s.bin" % c.body).size() / 1024]); print("   vertices %s" % [nv])
		if n[1] > n[0] * 0.7: bad += 1
		c.free()
	quit(1 if bad else 0)
