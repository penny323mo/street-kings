class_name SlantButton
extends Button
## Comic-style slanted button. Focusable, so keyboard and gamepad work in every menu.
var label := ""
var sub := ""
var tint := Kit.INK
var fsize := 26
var on := false
var left := false
var k := 0.0
static func make(t: String, cb: Callable, sz := Vector2(320, 62), sub_ := "", tint_ := Kit.INK) -> SlantButton:
	var b := SlantButton.new(); b.label = t; b.sub = sub_; b.tint = tint_; b.custom_minimum_size = sz; b.pressed.connect(cb); return b
func _ready() -> void:
	flat = true; focus_mode = FOCUS_ALL
	for s: String in ["normal", "hover", "pressed", "focus", "disabled", "hover_pressed"]: add_theme_stylebox_override(s, StyleBoxEmpty.new())
	mouse_entered.connect(func() -> void: if not disabled: grab_focus())
	accessibility_name = label
func _process(dt: float) -> void:
	var t := 1.0 if has_focus() or on else 0.0
	if absf(k - t) > 0.005: k = lerpf(k, t, 1.0 - exp(-dt * 18.0)); queue_redraw()
func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size); var hot := has_focus()
	var c := tint if not on else Kit.TEAL
	Kit.panel(self, Rect2(r.position + Vector2(5, 5), r.size), Color(0, 0, 0, 0.28)); Kit.panel(self, r, Color(c.lerp(Kit.ORANGE, 1.0 if hot else 0.0), 0.94 if not disabled else 0.45))
	if hot: Kit.frame(self, r, Kit.MIST, 3.0)
	var col := Color(Kit.MIST, 1.0 if not disabled else 0.45); var x := r.size.y * 0.22 + 18 + 8 * k if left else r.size.x / 2; var y := r.size.y / 2 - (fsize * 0.38 if sub != "" else 0.0)
	var w := room(); Kit.text(self, label, Vector2(x, y), fsize, col, null, 0 if left else 1, 0, Kit.INK, w)
	if sub != "": Kit.text(self, sub, Vector2(x, y + fsize * 0.98), maxi(16, int(fsize * 0.64)), Color(col, 0.85), Kit.body, 0 if left else 1, 0, Kit.INK, w)
## Width inside the slanted sides, for text that is not at mid height as well.
func room() -> float: return size.x - size.y * 0.22 - (30.0 if left else size.y * 0.066 + 12.0)
