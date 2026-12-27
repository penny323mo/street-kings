class_name SlantButton
extends Button
## Comic-style slanted button. Focusable, so keyboard and gamepad work in every menu.
var label := ""
var sub := ""
var tint := Kit.INK
var lit := Kit.ORANGE                       # its colour under the finger; another one on a page that is orange itself (CR-195)
var fsize := 26
var on := false
var left := false
var k := 0.0
var face := ""                              # id of the character whose picture stands at the left end (CR-092)
var them := false                          # an opponent: without colour
var place := ""                             # or a court (PlaceCard.ORDER): its picture stands there (CR-096)
var seen := false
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
	if faced() and not seen: queue_redraw()
func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size); var hot := has_focus()
	var c := tint if not on else Kit.TEAL
	Kit.panel(self, Rect2(r.position + Vector2(5, 5), r.size), Color(0, 0, 0, 0.28)); Kit.panel(self, r, Color(c.lerp(lit, 1.0 if hot else 0.0), 0.94 if not disabled else 0.45))
	if place != "": PlaceCard.picture(self, Rect2(0, 0, plate() + size.y * 0.22, size.y), place, 1.0 if not disabled else 0.4, 0.22); seen = true
	elif faced(): seen = portrait(self, Rect2(0, 0, plate(), size.y), face, them, 1.0 if not disabled else 0.45)
	if hot: Kit.frame(self, r, Kit.MIST, 3.0)
	var col := Color(Kit.MIST, 1.0 if not disabled else 0.45); var x := plate() + size.y * 0.22 + 4.0 if faced() else (r.size.y * 0.22 + 18 + 8 * k if left else r.size.x / 2); var side := 0 if left or faced() else 1; var y := r.size.y / 2 - (fsize * 0.38 if sub != "" else 0.0)
	var w := room(); Kit.text(self, label, Vector2(x, y), fsize, col, null, side, 0, Kit.INK, w)
	if sub != "": Kit.text(self, sub, Vector2(x, y + fsize * 0.98), maxi(16, int(fsize * 0.64)), Color(col, 1.0 if on else 0.85), Kit.body, side, 0, Kit.INK, w)
## Width inside the slanted sides, for text that is not at mid height as well.
func room() -> float: return size.x - plate() - size.y * 0.44 - 8.0 if faced() else _room()
## On a very narrow button the name comes first.
func faced() -> bool: return place != "" or face != "" and size.x >= 120.0 and (sub == "" or size.x >= 156.0)
func plate() -> float: return size.y * 1.45 if place != "" else minf(size.y * 0.92, size.x * (0.34 if size.x >= 126.0 else 0.28))
## A face in a slanted plate. r: the plate without its slope, which goes 0.22 of the height to the right. false: the picture is not there yet.
static func portrait(c: CanvasItem, r: Rect2, id: String, away: bool, a := 1.0, dark := false) -> bool:
	var cut := r.size.y * 0.22; var p := PackedVector2Array([r.position + Vector2(cut, 0), Vector2(r.end.x + cut, r.position.y), r.end, Vector2(r.position.x, r.end.y)]); Ink.plate(c, p, Color(Color("333b56") if dark else (Color("8a3a3f") if away else Color("f2b063")), a))
	var pic := Faces.of(id, away); if pic == null: return false
	var s := maxf(r.size.x + cut, r.size.y); var o := r.position - Vector2(s - r.size.x - cut, s - r.size.y) * 0.5; var uv := PackedVector2Array(); for q in p: uv.append((q - o) / s)
	c.draw_polygon(p, PackedColorArray([Color(0.05, 0.06, 0.12, a) if dark else Color(1, 1, 1, a)]), uv, pic); return true
func _room() -> float: return size.x - size.y * 0.22 - (30.0 if left else size.y * 0.066 + 12.0)
