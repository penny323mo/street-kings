extends SceneTree
## Free roam paints with copies of the shaders of the match that have a line more (Peep, Thin and what is made from those). Without a window nothing compiles them, so a file they include and that is not there was seen by nobody before the release of 1.1.0-alpha.33: the streets were grey.
## Every walkable place is opened, and every #include of every shader in it has to name a file that exists. godot --headless --path game -s ../tests/world_shaders.gd [-- place…] ; exit 1 on failure.
var fails := 0
var done := 0
var rule := RegEx.create_from_string('#include\\s+"([^"]*)"')
func ok(c: bool, n: String) -> void:
	done += 1
	if not c: fails += 1; print("FAIL ", n)
func _initialize() -> void: _go.call_deferred()
## A shader made from words has no folder: it must name the whole path. One from a file may name its neighbour.
func check(s: Shader, where: String) -> void:
	for m in rule.search_all(s.code):
		var f := m.get_string(1); if not f.begins_with("res://") and s.resource_path != "": f = s.resource_path.get_base_dir().path_join(f)
		ok(f.begins_with("res://") and FileAccess.file_exists(f), "%s: a shader includes %s, and that is not there" % [where, f])
func shaders(n: Node) -> Dictionary:
	var out := {}; var todo: Array = [n]; var mats: Array = []
	while not todo.is_empty():
		var q: Node = todo.pop_back(); todo.append_array(q.get_children()); if q is CanvasItem: mats.append((q as CanvasItem).material)
		if q is WorldEnvironment and (q as WorldEnvironment).environment != null and (q as WorldEnvironment).environment.sky != null: mats.append((q as WorldEnvironment).environment.sky.sky_material)
		if q is GeometryInstance3D: mats.append((q as GeometryInstance3D).material_override); mats.append((q as GeometryInstance3D).material_overlay)
		var me: Mesh = (q as MeshInstance3D).mesh if q is MeshInstance3D else (q as MultiMeshInstance3D).multimesh.mesh if q is MultiMeshInstance3D and (q as MultiMeshInstance3D).multimesh != null else null
		if me != null: for i in me.get_surface_count(): mats.append(me.surface_get_material(i)); if q is MeshInstance3D: mats.append((q as MeshInstance3D).get_surface_override_material(i))
	while not mats.is_empty():
		var m: Material = mats.pop_back(); if m == null: continue
		mats.append(m.next_pass); if m is ShaderMaterial and (m as ShaderMaterial).shader != null: out[(m as ShaderMaterial).shader] = true
	return out
func _go() -> void:
	SaveGame.path = "user://test_world_shaders.json"; var A := OS.get_cmdline_user_args(); var L: Array = Street.places().filter(func(p: String) -> bool: return A.is_empty() or p in A); ok(L.size() == (8 if A.is_empty() else A.size()), "the places one can walk in: %s" % [L])
	for id: String in L:
		var e := Explore.new(); root.add_child(e); e.setup("lok", id, "", Journey.fresh("lok")); for i in 3: await process_frame
		var S := shaders(e); var own := S.keys().filter(func(s: Shader) -> bool: return s.resource_path == ""); ok(own.size() >= 5, "%s: only %d shaders of the walk were found" % [id, own.size()]); for s: Shader in S: check(s, id)
		print("%s: %d shaders, %d of them made for the walk" % [id, S.size(), own.size()]); e.queue_free(); await process_frame; await process_frame
	for M: Dictionary in [Peep.made, Thin.made]: ok(M.size() > 1, "Peep and Thin have made nothing"); for k: String in M: check(M[k], k.get_file() + " of the walk")
	print("world_shaders: %d checks, %d failed" % [done, fails]); quit(int(fails > 0))
