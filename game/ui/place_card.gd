class_name PlaceCard
extends SlantButton
## A court or a pitch to choose, as a picture of the place itself (CR-096). A press goes to the next one that is open.
const TEX := preload("res://assets/ui/places.jpg")          # tools/pipeline/places.gd and places.py: 3 x 3 pictures taken in the game
const FINE := "res://assets/ui/places_fine.jpg"          # the same twice as sharp; on the web they come after the game itself (CR-167)
const ORDER := ["macau", "harbor", "kuniam", "rooftop", "coloane", "fb_tapseac", "fb_areia", "fb_southshore", "fb_taipa"]
const COLS := 3
const CUT := 0.12                           # slope of a picture, share of its height
var id := "macau"
var i := 0                                  # which of those that are open
var n := 1
var all := 1                                # how many there are, open or not
var note := ""                              # what opens the next one
static var fine: Texture2D
static func sheet() -> Texture2D:
	if fine == null and Packs.has("pictures"): fine = load(FINE)
	return fine if fine != null else TEX
## r: the picture without its slope. The middle of the picture is used when the shape is another one.
static func picture(c: CanvasItem, r: Rect2, what: String, a := 1.0, k := CUT) -> void:
	var m := maxi(ORDER.find(what), 0); var cell := Vector2.ONE / COLS; var at := Vector2(m % COLS, m / COLS) * cell; var tex := sheet(); var px := Vector2(tex.get_size()) / COLS
	var s := minf(px.x / r.size.x, px.y / r.size.y); var part := r.size * s / px * cell * 0.985; var o := at + (cell - part) * 0.5; var p := Kit.slant(r, k); var uv := PackedVector2Array()
	for q in p: uv.append(o + (q - r.position) / r.size * part)
	c.draw_polygon(p, PackedColorArray([Color(1, 1, 1, a)]), uv, tex)
## Dark at the foot, so that words can stand on the picture.
static func shade(c: CanvasItem, r: Rect2, h: float, k := CUT) -> void:
	var d := r.size.y * k; var t := 1.0 - h / r.size.y; var y := r.position.y + r.size.y * t; var x := r.position.x + d * (1.0 - t); var e := r.end.x - d * t; var none := Color(Kit.INK, 0.0); var full := Color(Kit.INK, 0.95)
	c.draw_polygon(PackedVector2Array([Vector2(x, y), Vector2(e, y), Vector2(r.end.x - d, r.end.y), Vector2(r.position.x, r.end.y)]), PackedColorArray([none, none, full, full]))
func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size); var hot := has_focus(); var d := size.y * CUT; var line := 24.0 if note != "" else 0.0
	Kit.panel(self, Rect2(r.position + Vector2(5, 5), r.size), Color(0, 0, 0, 0.28), CUT); picture(self, r, id); shade(self, r, 74.0 + line)
	if n > 1: Kit.text(self, "▶", Vector2(size.x - d - 14.0, size.y - 26.0 - line), 20, Kit.MIST)
	for q in all if all > 1 else 0: Ink.disc(self, Vector2(d + 20.0 + q * 17.0, 18.0), 6.5, Color(Kit.INK, 0.8)); Ink.disc(self, Vector2(d + 20.0 + q * 17.0, 18.0), 4.5, Kit.ORANGE if q == i else (Kit.MIST if q < n else Kit.GREY.darkened(0.45)))
	Kit.text(self, label, Vector2(18.0, size.y - 26.0 - line), fsize, Kit.MIST, null, 0, 4, Kit.INK, size.x - d - 60.0)
	if note != "": Kit.text(self, note, Vector2(14.0, size.y - 21.0), 16, Kit.GOLD, Kit.body, 0, 3, Kit.INK, size.x - d - 34.0)
	Kit.frame(self, r, Kit.ORANGE if hot else Color(Kit.MIST, 0.55), 4.0 if hot else 2.0, CUT)
