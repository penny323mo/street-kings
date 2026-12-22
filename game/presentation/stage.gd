class_name Stage
extends Node3D
## Court surface, light and surroundings.
func build(_id := "macau") -> Stage:
	var e := WorldEnvironment.new(); var env := Environment.new(); env.background_mode = Environment.BG_COLOR; env.background_color = Color("e79a6a")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color = Color("7f86b5"); env.ambient_light_energy = 0.75; e.environment = env; add_child(e)
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-38, 48, 0); sun.light_color = Color("ffd9ae"); sun.light_energy = 0.9; sun.shadow_enabled = true; sun.directional_shadow_max_distance = 34; sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL; add_child(sun)
	var pl := PlaneMesh.new(); pl.size = Vector2(18, 14.4); var f := MeshInstance3D.new(); f.mesh = pl; f.position = Vector3(0, 0, 4.2)
	var m := StandardMaterial3D.new(); m.albedo_texture = load("res://assets/env/court_macau.jpg"); m.roughness = 0.9; m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC; f.material_override = m; add_child(f)
	return self
