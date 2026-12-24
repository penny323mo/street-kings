extends SceneTree
## FB-CAM-01: how much the football view gives the graphics chip to draw, without the pitch. Counted from the meshes, so it runs without a window.
## godot --headless --path game -s ../tests/fb_load.gd
##   L1 every character has a lighter body that fits the one he has now
##   L2 six players at the distance of a match, with outlines, their shadow (one split), ball, marks and effects: under 130,000 triangles
##   L3 near the camera he is drawn in full, further away light, and at the edge between the two he does not flicker
var bad := 0
func ok(c: bool, n: String, s: String) -> void: print("%s %s  %s" % ["PASS" if c else "FAIL", n, s]); bad += int(not c)
static func tris(m: Mesh) -> int:
	var n := 0
	for s in m.get_surface_count(): var a := m.surface_get_arrays(s); n += ((a[Mesh.ARRAY_INDEX] as PackedInt32Array).size() if a[Mesh.ARRAY_INDEX] != null else (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()) / 3
	return n
func _initialize() -> void:
	var cost := PackedInt32Array(); var none := []
	for d: Dictionary in Roster.LIST:
		var c := CharModel.new().build(d.id); var l := FbLod.new(c)
		if l.light == null: none.append(d.id); c.free(); continue
		l.step(12.0); var out: Array = l.light.surface_get_arrays(0); cost.append(tris(c.mesh.mesh) + (out[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3 + tris(l.shade.mesh))          # body, outline of the body, shadow
		if d.id == "lok":
			var seen := []; for x: float in [12.0, 7.9, 7.3, 7.0, 7.3, 7.9, 8.2]: l.step(x); seen.append(c.mesh.mesh == l.full)
			ok(seen == [false, false, false, true, true, true, false] and c.mesh.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "L3 full near the camera, light far away", str(seen))
		c.free()
	ok(none.is_empty(), "L1 a lighter body for everybody", "missing or out of date: %s" % [none])
	cost.sort(); var six := 0; for i in mini(6, cost.size()): six += cost[-1 - i]
	var ball := FbBallView.new(); var marks := FbMarks.new(); var fx := FbFx.new(); var rest := tris(ball.mesh) * 2 + tris(marks.multimesh.mesh) * FbMarks.N; var pool := 1152
	ok(six + rest + pool < 130000 and none.is_empty(), "L2 triangles of the view", "%d: six players %d, ball and marks %d, effects %d" % [six + rest + pool, six, rest, pool]); ball.free(); marks.free(); fx.free()
	print("fb_load: %d failed" % bad); quit(1 if bad else 0)
