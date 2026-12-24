extends SceneTree
## Makes the lighter triangle lists of the characters for a match (FB-CAM-01): the same vertices, fewer triangles. Run it again when a character has got a new body; tests/fb_load.gd says when that is due.
## godot --headless --path game -s ../tests/fb_make_lods.gd        writes game/fb/view/lod/<id>.bin
const MAIN := 0.45                           # share of the triangles kept for the body at the distance of a match
const SHADE := 0.16                          # and for the figure that only throws the shadow
func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://fb/view/lod")); var bad := 0
	for d: Dictionary in Roster.LIST:
		var c := CharModel.new().build(d.id); var m: ArrayMesh = c.mesh.mesh; var out := {"id": c.head.id, "key": FbLod.key(m), "main": [], "shade": []}; var n := [0, 0, 0]
		for s in m.get_surface_count():
			var a := m.surface_get_arrays(s); var full: PackedInt32Array = a[Mesh.ARRAY_INDEX]; var im := ImporterMesh.new(); im.add_surface(Mesh.PRIMITIVE_TRIANGLES, a); im.generate_lods(25.0, 60.0, []); var got: Array[PackedInt32Array] = [full]
			for i in im.get_surface_lod_count(0): got.append(im.get_surface_lod_indices(0, i))
			for w in 2:
				var aim := full.size() * ([MAIN, SHADE][w] as float); var best := full
				for g in got: if absf(g.size() - aim) < absf(best.size() - aim): best = g
				out[["main", "shade"][w]].append(best); n[w + 1] += best.size() / 3
			n[0] += full.size() / 3
		var f := FileAccess.open_compressed("res://fb/view/lod/%s.bin" % c.head.id, FileAccess.WRITE, FileAccess.COMPRESSION_ZSTD); f.store_var(out); f.close(); print("%s  %d triangles -> %d in a match, %d for the shadow, %d kB" % [c.head.id, n[0], n[1], n[2], FileAccess.get_file_as_bytes("res://fb/view/lod/%s.bin" % c.head.id).size() / 1024])
		if n[1] > n[0] * 0.7: bad += 1
		c.free()
	quit(1 if bad else 0)
