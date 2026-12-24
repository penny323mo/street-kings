class_name CourtParts
extends Node3D
## The court of the match as it is drawn for somebody who walks about: without the triangles that nobody can see from the street, in quarters, so that what lies behind the camera costs nothing, and with fewer people on the benches, because no match is on.
## Which triangles: assets/world/street_<place>_court.bin, made by world_street.py cull. A line of JSON {name: [[offset, count] of every quarter]}, then pairs (first triangle, how many) as 32 bit numbers.
const BENCH := [4.5, 10.0, 24.0]            # m from the camera to a bench: full, half (the list of the stage), a quarter, an eighth of the triangles
const TREES := [14.0]
var parts := 0
## Takes the place of the big meshes of the stage. False when there is no list or it does not fit: then everything stays as it was.
func build(s: Stage, place: String, lod: WorldLod) -> bool:
	var p := "res://assets/world/street_%s_court.bin" % place; var big := {}
	if not FileAccess.file_exists(p): return false
	for c in s.get_children():
		if not c is MeshInstance3D or c == s.back: continue
		var k := "crowd" if c == s.people else "live" if c.material_override == s.live_mat else "solid" if c.material_override == s.back.material_override else ""; if k != "": big[k] = c
	var f := FileAccess.open(p, FileAccess.READ); var head: Dictionary = JSON.parse_string(f.get_line()); var runs := f.get_buffer(f.get_length() - f.get_position()).to_int32_array()
	if big.size() != 3 or head.key.map(func(n: float) -> int: return int(n)) != key(big): push_error("court_parts: the court has changed, run tools/pipeline/world_street.sh"); return false
	for k: String in big:
		var i: MeshInstance3D = big[k]; var a := (i.mesh as ArrayMesh).surface_get_arrays(0)
		for j in head[k].size():
			var m := WorldLod.cut(a, _pick(a[Mesh.ARRAY_INDEX], runs, head[k][j])); var n := _add(m, i.material_override); parts += 1
			if k == "live": n.custom_aabb = m.get_aabb().grow(1.2); lod.add(n, n.custom_aabb, WorldLod.coarser(m, [0.45]), TREES)          # leaves and flags move
			if k == "crowd": n.custom_aabb = WorldLod.room(m); lod.add(n, n.custom_aabb, [m] + WorldLod.coarser(WorldLod.cut(a, _pick(s.crowd_ix, runs, head.crowd_lo[j])), [0.5, 0.2]), BENCH)
		i.mesh = null
	s.people = null; s.crowd_ix = PackedInt32Array(); return true          # Stage.simple has nothing left to do
static func key(big: Dictionary) -> Array: return ["solid", "live", "crowd"].map(func(k: String) -> int: return (big[k].mesh as ArrayMesh).surface_get_array_index_len(0) / 3)
func _add(m: Mesh, mat: Material) -> MeshInstance3D: var i := MeshInstance3D.new(); i.mesh = m; i.material_override = mat; i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(i); return i
static func _pick(all: PackedInt32Array, runs: PackedInt32Array, q: Array) -> PackedInt32Array:
	var ix := PackedInt32Array(); for r in range(int(q[0]), int(q[0]) + int(q[1])): ix.append_array(all.slice(runs[r * 2] * 3, (runs[r * 2] + runs[r * 2 + 1]) * 3))
	return ix
