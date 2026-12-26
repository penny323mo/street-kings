class_name StreetBus
extends Node3D
## The bus of line 33 (tools/pipeline/world_bus.py), as it stands at the stop of Tap Seac: brings him to the other grounds and drives from place to place on the map. It looks along +x of its own.
const DIR := "res://assets/world/"
static var _kit := {}
var v := 0.0
var gone := 0.0                            # m since it left the stop
var left := 0.0                            # m to the stop, on its way there
const AWAY := 78.0                         # m from the stop it comes into the picture
## The bus, and "ride": somebody on a scooter (Passers).
static func kit() -> Dictionary:
	if _kit.is_empty(): _kit = Stage._mesh(DIR + "bus.stg")
	return _kit
## mat: what the walls of this place are drawn with, so that it stands in the same light.
static func make(mat: Material, dim := 1.0) -> StreetBus:
	var b := StreetBus.new(); var s := StandardMaterial3D.new(); s.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; s.albedo_texture = load(DIR + "ground_signs.jpg"); s.albedo_color = Color(dim, dim, dim)
	for k: String in ["solid", "signs"]: var i := MeshInstance3D.new(); i.mesh = kit()[k]; i.material_override = mat if k == "solid" else s; i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; b.add_child(i)
	return b
## yaw as everywhere: the way it looks is (sin, cos).
func face(yaw: float) -> void: rotation.y = yaw - PI / 2
## Comes to the stop at (x, z) from as far away as one sees it; false when it stands there.
func start(stop: Vector3) -> void: left = AWAY; v = 11.0; position = stop - basis.x * left; visible = true
func come(dt: float) -> bool:
	v = minf(11.0, sqrt(2.0 * 1.9 * left) + 0.05); var d := minf(v * dt, left); left -= d; position += basis.x * d; if left <= 0.0: v = 0.0; gone = 0.0
	return left > 0.0
## Pulls away from the stop; false when it is so far away that it can go.
func leave(dt: float) -> bool: v = minf(v + 3.4 * dt, 11.0); gone += v * dt; position += basis.x * v * dt; return gone < 62.0
