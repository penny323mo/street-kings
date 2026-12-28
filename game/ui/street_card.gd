class_name StreetCard
extends SlantButton
## A street card to be taken after a win (CR-114): what it does as a picture, how much, its name. Each kind has a colour of its own, so that one knows it again in the row of those one has.
const LOOK := {"legs": ["slide", "c98a12"], "range": ["rings", "d9621a"], "wall": ["guard", "168a80"], "glass": ["board", "3a62c4"], "silk": ["skill", "8a45bd"], "rim": ["dunk", "bf3530"], "thief": ["steal", "2c8650"]}
const FOOT := {"dash": ["sprint", "c98a12"], "boot": ["shoot", "bf3530"], "lock": ["guard", "168a80"], "tricks": ["skill", "8a45bd"], "eye": ["pass", "3a62c4"], "body": ["box", "8a5a2c"], "touch": ["foot", "2c8650"]}          # those of football (CR-206)
const CUT := 0.05
const HAND := 38.0                          # height of the small ones one has
var id := "legs"
var add := 0
var age := 0.0
var wait := 0.0                             # dealt one after the other
static func of(card: Dictionary, cb: Callable, n := 0) -> StreetCard:
	var b := StreetCard.new(); b.id = card.id; b.label = card.t; b.sub = card.d; b.add = card.k.values()[0]; b.wait = 0.08 * n; b.pressed.connect(cb); b.tint = tone(b.id); return b
static func look(what: String) -> Array: return LOOK.get(what, FOOT.get(what))
static func tone(what: String) -> Color: return Color(look(what)[1])
func _process(dt: float) -> void: super(dt); if age < 1.0: age += dt; queue_redraw()
func _draw() -> void:
	var a := smoothstep(0.0, 1.0, clampf((age - wait) / 0.22, 0.0, 1.0)); draw_set_transform(Vector2(0, 26.0 * (1.0 - a) - 12.0 * k)); var hot := has_focus(); var r := Rect2(Vector2.ZERO, size); var foot := size.y * 0.30; var art := Rect2(8, 8, size.x - 16, size.y - foot - 8.0)
	Kit.panel(self, Rect2(Vector2(7, 9), size), Color(0, 0, 0, 0.35 * a), CUT); Kit.panel(self, r, Color(Kit.GOLD if hot else Kit.MIST, a), CUT); Kit.panel(self, r.grow(-4.0), Color(Kit.INK, a), CUT); face_of(self, art, id, a)
	var plus := "+%d" % add; var pw := Kit.width(plus, 46, Kit.num) + 26.0; Kit.panel(self, Rect2(art.end.x - pw - 4.0, art.end.y - 46.0, pw, 52), Color(Kit.INK, a), 0.2); Kit.text(self, plus, Vector2(art.end.x - pw / 2.0 - 4.0, art.end.y - 20.0), 46, Color(Kit.GOLD, a), Kit.num, 1)
	Kit.text(self, label, Vector2(20.0, size.y - foot + 32.0), 32, Color(Kit.MIST, a), null, 0, 0, Kit.INK, size.x - 40.0); Kit.text(self, sub, Vector2(20.0, size.y - 24.0), 18, Color(Kit.MIST, 0.9 * a), Kit.body, 0, 0, Kit.INK, size.x - 40.0)
	draw_set_transform(Vector2.ZERO)
## The picture side: rays of its colour, and what it is about in the middle.
static func face_of(c: CanvasItem, r: Rect2, what: String, a := 1.0, rays := true) -> void:
	var col := tone(what); var o := r.get_center(); Kit.panel(c, r, Color(col, a), CUT)
	if rays:
		for i in 10:          # from the middle to the edge of the plate and not beyond
			var p0 := _rim(r, TAU * (i + 0.02) / 10.0); var p1 := _rim(r, TAU * (i + 0.5) / 10.0); Ink.tri(c, o, p0, p1, Color(col.lightened(0.22), 0.55 * a))
	var h := r.size.y * 0.29; var pic: String = look(what)[0]; var foot := FOOT.has(what); Badge.mark(c, pic, o + Vector2(3, 4) * h / 30.0, h, Color(col.darkened(0.55), 0.8 * a), Color(col.darkened(0.55), 0.0), foot); Badge.mark(c, pic, o, h, Color(Color.WHITE, a), Color(col.darkened(0.25), a), foot)
static func _rim(r: Rect2, w: float) -> Vector2: var d := Vector2.from_angle(w); var s := r.size * 0.5 - Vector2(r.size.y * CUT + 1.0, 1.0); return r.get_center() + d * minf(s.x / maxf(absf(d.x), 0.001), s.y / maxf(absf(d.y), 0.001))
## Those one has already, small, in the order in which they came.
static func hand(ids: Array, w: float) -> Control:
	var c := Control.new(); c.mouse_filter = MOUSE_FILTER_IGNORE; c.size = Vector2(w, HAND); var head := Tx.s("hold.have"); var hw := Kit.width(head, 20, Kit.body) + 18.0; var step := minf((w - hw) / ids.size(), 156.0); var x0 := (w - hw - step * ids.size()) / 2.0
	c.draw.connect(func() -> void:
		Kit.text(c, head, Vector2(x0, HAND / 2.0), 20, Kit.MIST, Kit.body, 0)
		for i in ids.size(): var r := Rect2(x0 + hw + i * step, 0, HAND * 0.86, HAND); Kit.panel(c, r.grow(2.0), Kit.MIST, CUT); face_of(c, r, ids[i], 1.0, false); Kit.text(c, Career.card_title(ids[i]), Vector2(r.end.x + 9.0, HAND / 2.0), 18, Kit.GOLD, null, 0, 0, Kit.INK, step - r.size.x - 18.0))
	return c
