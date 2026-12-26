class_name Keep
## What the graphics driver has made once stays made (CR-091). A shader whose last material is gone is thrown away, and the next court or the next sport had it built again: the picture stood still for one to four seconds at the start of a match. Here one user of each stays alive; textures are not kept.
static var shaders := {}
static var plain := {}
## Has the football pitch been drawn before? The first time takes long.
static func pitch() -> bool: return shaders.keys().any(func(s: Shader) -> bool: return s.resource_path.begins_with("res://fb/view/stage/"))
static func world(n: Node) -> void:
	if n is GeometryInstance3D: _node(n)
	for c in n.get_children(true): world(c)
static func _node(g: GeometryInstance3D) -> void:
	_mat(g.material_override); _mat(g.material_overlay); var mesh: Mesh = null
	if g is MultiMeshInstance3D and g.multimesh: mesh = g.multimesh.mesh
	if g is MeshInstance3D and g.mesh:
		mesh = g.mesh; for i in mesh.get_surface_count(): _mat(g.get_active_material(i))
	if mesh: for i in mesh.get_surface_count(): _mat(mesh.surface_get_material(i))
static func _mat(m: Material) -> void:
	while m:
		if m is ShaderMaterial: _shader(m.shader)
		elif m is BaseMaterial3D: _plain(m)
		m = m.next_pass
static func _shader(s: Shader) -> void: if s: shaders[s] = true
## The engine writes the shader of a plain material from its switches: one empty copy for every setting of them.
static func _plain(m: BaseMaterial3D) -> void:
	var k := ""
	for p: Dictionary in m.get_property_list(): if p.type in [TYPE_INT, TYPE_BOOL] and p.usage & PROPERTY_USAGE_STORAGE and p.name != "render_priority": k += str(int(m.get(p.name))) + ","
	if plain.has(k): return
	var c := m.duplicate() as BaseMaterial3D; c.next_pass = null
	for i in BaseMaterial3D.TEXTURE_MAX: c.set_texture(i, null)
	c.get_rid(); plain[k] = c          # the engine makes the shader of a material only when somebody asks for it
