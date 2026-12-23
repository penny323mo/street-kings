class_name FocusLines
extends Control
## Focus lines of a comic page: thin wedges from the edges of the picture that point at the action. Real triangles, so a phone only fills what is seen.
var power := 0.0
var secs := 0.3
var aim := Vector2(0.5, 0.42)
var col := Color.WHITE
var beat := 0.0
var drawn := 0
func _init() -> void: set_anchors_preset(Control.PRESET_FULL_RECT); mouse_filter = Control.MOUSE_FILTER_IGNORE; visible = false
func show_at(p: Vector2, k: float, s: float, c: Color) -> void: aim = p.clamp(Vector2(0.2, 0.15), Vector2(0.8, 0.8)); power = k; secs = maxf(s, 0.05); col = c; visible = true; beat = 0.0; queue_redraw()
func step(dt: float) -> void:
	if not visible: return
	power -= dt / secs * 0.75; beat += dt; visible = power > 0.0; modulate.a = clampf(power, 0.0, 0.8)
	if beat > 0.05: beat = 0.0; queue_redraw()          # redrawn like every third frame of a cartoon
func _draw() -> void:
	drawn += 1; var c := aim * size; var far := size.length(); var n := 46
	for i in n:
		var a := TAU * (i + randf() * 0.8) / n; var w := randf_range(0.004, 0.022); var r := size.y * randf_range(0.46, 0.80); var d := Vector2.from_angle(a); var s := d.orthogonal() * w * far
		draw_primitive(PackedVector2Array([c + d * r, c + d * far + s, c + d * far - s]), PackedColorArray([Color(col, 0.0), Color(col, 1.0), Color(col, 1.0)]), PackedVector2Array())
