class_name EdgeGlow
extends Control
## The edge of the picture burns while one's own side is on fire or one's signature move runs (CR-140). Only the edge is filled: a phone pays for what is seen, and the middle stays clear.
const DEEP := 0.11                          # of the height
const TEETH := 15                          # tongues along the long sides
var col := Color.WHITE
var want := 0.0                             # asked for since the last picture
var power := 0.0
var beat := 0.0
var turn := 0
func _init() -> void: set_anchors_preset(Control.PRESET_FULL_RECT); mouse_filter = Control.MOUSE_FILTER_IGNORE; visible = false
## To be called as long as it lasts.
func burn(c: Color, k := 1.0) -> void: col = c; want = maxf(want, k); beat = maxf(beat, 0.0)
func step(dt: float) -> void:
	hold -= dt; if want > 0.0: hold = 0.12; aim = want; want = 0.0
	var to := aim if hold > 0.0 else 0.0; power = move_toward(power, to, dt * (5.0 if to > power else 2.4)); visible = power > 0.01; modulate.a = power
	if not visible: return
	beat += dt; if beat > 0.07: beat = 0.0; turn += 1; queue_redraw()
var hold := 0.0
var aim := 0.0
func _side(a: Vector2, b: Vector2, into: Vector2, n: int) -> void:
	var clear := Color(col, 0.0); draw_primitive_quad(a, b, b + into, a + into, Color(col, 0.62), clear)
	for i in n:
		var u := (i + 0.5) / n + 0.5 / n * sin(turn * 2.1 + i * 5.3); var w := 0.62 / n; var h := 0.45 + 0.55 * absf(sin(turn * 1.3 + i * 2.7)); var p := a.lerp(b, u); var s := (b - a) * w * 0.5
		draw_primitive(PackedVector2Array([p - s, p + s, p + into * h]), PackedColorArray([Color(col, 0.85), Color(col, 0.85), Color(col.lerp(Color.WHITE, 0.5), 0.0)]), PackedVector2Array())
func draw_primitive_quad(a: Vector2, b: Vector2, c: Vector2, d: Vector2, near: Color, far: Color) -> void: draw_polygon(PackedVector2Array([a, b, c, d]), PackedColorArray([near, near, far, far]))
func _draw() -> void:
	var z := size; var d := z.y * DEEP; _side(Vector2(0, z.y), z, Vector2(0, -d), TEETH); _side(Vector2.ZERO, Vector2(z.x, 0), Vector2(0, d * 0.55), TEETH); _side(Vector2.ZERO, Vector2(0, z.y), Vector2(d, 0), 7); _side(Vector2(z.x, 0), z, Vector2(-d, 0), 7)
