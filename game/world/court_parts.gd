class_name CourtParts
extends Node3D
## What moves at the court of the match, as it is drawn for somebody who walks about: in parts, so that what lies behind the camera costs nothing, and with fewer people on the benches, because no match is on. Its walls and houses are among the blocks of the street (street_blocks.gd).
## Which triangles: assets/world/street_<place>_court.bin, made by world_street.py cull, packed as Peep.whole() reads it. Inside a line of JSON {name: [[offset, count] of every part]}, then pairs (first triangle, how many) as 32 bit numbers, then the triangles of the traffic for the distance: "traffic" says from which number on and how many.
const BENCH := [4.5, 10.0, 24.0]            # m from the camera to a bench: full, half (the list of the stage), a quarter, an eighth of the triangles
const ROAD := [12.0]                        # m from the camera to the avenue: beyond that cars and riders have a third of the triangles
var parts := 0
## Takes the place of the big meshes of the stage. False when there is no list or it does not fit: then everything stays as it was.
## more: live_0..2 of the street file, the sides of the same trees and cars that a match never shows.
func build(s: Stage, place: String, lod: WorldLod, more: Dictionary) -> bool:
	var p := "res://assets/world/street_%s_court.bin" % place; var big := {}
	if not FileAccess.file_exists(p): return false
	for c in s.get_children():
		if not c is MeshInstance3D or c == s.back: continue
		var k := "crowd" if c == s.people else "live" if c.material_override == s.live_mat else "solid" if c.material_override == s.back.material_override else ""; if k != "": big[k] = c
	var b := Peep.whole(p); var line := b.find(10); if line < 0: return false
	var head: Dictionary = JSON.parse_string(b.slice(0, line).get_string_from_utf8()); var runs := b.slice(line + 1).to_int32_array()
	if big.size() != 3 or head.key.map(func(n: float) -> int: return int(n)) != key(big): push_error("court_parts: the court has changed, run tools/pipeline/world_street.sh"); return false
	(big.solid as MeshInstance3D).mesh = null
	for k: String in ["live", "crowd"]:
		var i: MeshInstance3D = big[k]; var a := (i.mesh as ArrayMesh).surface_get_arrays(0)
		for j in head[k].size():
			var m := WorldLod.cut(a, _pick(a[Mesh.ARRAY_INDEX], runs, head[k][j])); if k == "live": m = WorldLod.join(m, more["live_%d" % j])
			var n := _add(m, i.material_override); parts += 1
			if k == "live": n.custom_aabb = m.get_aabb().grow(1.2)          # leaves and flags move
			if k == "live" and j == 1:                       # the traffic: the shader drives it along the whole avenue
				var r: Array = Street.PLAN[place].road; var road := AABB(Vector3(r[0], 0, r[1]), Vector3(r[2] - r[0], 5, r[3] - r[1])); n.custom_aabb = n.custom_aabb.merge(road)
				lod.add(n, road, [m, WorldLod.join(WorldLod.cut(a, runs.slice(int(head.traffic[0]), int(head.traffic[0]) + int(head.traffic[1]))), WorldLod.cut((more.live_1 as ArrayMesh).surface_get_arrays(0), more.live_1_lo))], ROAD, true)
			if k == "crowd": n.custom_aabb = WorldLod.room(m); lod.add(n, n.custom_aabb, [m] + WorldLod.coarser(WorldLod.cut(a, _pick(s.crowd_ix, runs, head.crowd_lo[j])), [0.5, 0.2]), BENCH)
		i.mesh = null
	s.people = null; s.crowd_ix = PackedInt32Array(); return true          # Stage.simple has nothing left to do
static func key(big: Dictionary) -> Array: return ["solid", "live", "crowd"].map(func(k: String) -> int: return (big[k].mesh as ArrayMesh).surface_get_array_index_len(0) / 3)
func _add(m: Mesh, mat: Material) -> MeshInstance3D: var i := MeshInstance3D.new(); i.mesh = m; i.material_override = mat; i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(i); return i
static func _pick(all: PackedInt32Array, runs: PackedInt32Array, q: Array) -> PackedInt32Array:
	var ix := PackedInt32Array(); for r in range(int(q[0]), int(q[0]) + int(q[1])): ix.append_array(all.slice(runs[r * 2] * 3, (runs[r * 2] + runs[r * 2 + 1]) * 3))
	return ix
