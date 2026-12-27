class_name ModeButton
extends SlantButton
## A button with a picture (CR-087): a mode of the lobby, one of its small ones, or the big one that starts a match.
var pic := ""
var note := ""                             # on the right: how far one has come
var big := false
var glow := 0.0
var arts: Array = []                       # skills he takes along, as badges on the right (CR-141)
static func of(pic_: String, t: String, cb: Callable, sz: Vector2, sub_ := "", note_ := "", tint_ := Kit.INK) -> ModeButton:
	var b := ModeButton.new(); b.pic = pic_; b.label = t; b.sub = sub_; b.note = note_; b.tint = tint_; b.custom_minimum_size = sz; b.size = sz; b.pressed.connect(cb); return b
func _process(dt: float) -> void:
	super(dt)
	if big: glow = fmod(glow + dt / 2.6, 1.0); queue_redraw()
func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size); var hot := has_focus() or button_pressed; var c := tint.lerp(Kit.ORANGE, 0.0 if big or on else k); var cut := size.y * 0.22
	Kit.panel(self, Rect2(Vector2(5, 6), r.size), Color(0, 0, 0, 0.32)); Kit.panel(self, r, Color(c, 0.96 if big or on else 0.88))
	if big:                                  # the light runs across it from time to time: this is the one to press
		var x := lerpf(-0.2, 2.2, glow) * size.x
		if x < size.x - 40.0 and x > cut: Ink.plate(self, PackedVector2Array([Vector2(x, 0), Vector2(minf(x + 40.0, size.x), 0), Vector2(minf(x + 40.0, size.x) - cut, size.y), Vector2(x - cut, size.y)]), Color(1, 1, 1, 0.22))
		var h := size.y * 0.3; var w := Kit.width(label, fsize); var room_ := size.x - cut * 2.0 - h * 2.0 - 34.0; var f := Kit.fit(label, fsize, room_); w = minf(w, Kit.width(label, f)); var x0 := (size.x - w - h * 2.0 - 18.0) / 2.0
		Glyph.draw(self, pic, Vector2(x0 + h, size.y * 0.5), h, Color.WHITE, tint); Kit.text(self, label, Vector2(x0 + h * 2.0 + 18.0, size.y * (0.5 if sub == "" else 0.42)), f, Color.WHITE, null, 0, 8, Color(Kit.INK, 0.55))
		if sub != "": Kit.text(self, sub, Vector2(x0 + h * 2.0 + 20.0, size.y * 0.78), 18, Color(1, 1, 1, 0.92), Kit.body, 0, 0, Kit.INK, size.x - x0 - h * 2.0 - 40.0)
	elif label == "": Glyph.draw(self, pic, size / 2.0, size.y * 0.26, Kit.MIST, c)
	elif sub == "" and note == "" and size.x < 200.0:      # a small one: the picture above, the word below
		Glyph.draw(self, pic, Vector2(size.x / 2.0, size.y * 0.33), size.y * 0.19, Kit.MIST, c); Kit.text(self, label, Vector2(size.x / 2.0, size.y * 0.76), fsize, Kit.MIST, null, 1, 0, Kit.INK, size.x - cut - 8.0)
	else:
		var h := size.y * 0.27; var ix := cut + 12.0 + h; Ink.plate(self, PackedVector2Array([Vector2(cut, 0), Vector2(cut + 7.0, 0), Vector2(7.0, size.y), Vector2(0, size.y)]), Kit.ORANGE if k < 0.5 else Kit.MIST)
		Glyph.draw(self, pic, Vector2(ix, size.y / 2.0), h, Kit.GOLD if k < 0.5 else Kit.MIST, c); var x := ix + h + 16.0; var nw := Kit.width(note, 20, Kit.num) + 14.0 if note != "" else 0.0; var aw := arts.size() * size.y * 0.70; nw += aw; var w := size.x - x - cut - nw - 4.0
		for i in arts.size(): ArtGlyph.badge(self, arts[i], Vector2(size.x - cut - 2.0 - (arts.size() - i - 0.5) * size.y * 0.70, size.y * 0.5), size.y * 0.29, 1.0)
		Kit.text(self, label, Vector2(x, size.y * (0.36 if sub != "" else 0.5)), fsize, Kit.MIST, null, 0, 0, Kit.INK, w)
		if sub != "": Kit.text(self, sub, Vector2(x, size.y * 0.74), 16, Color(Kit.MIST, 0.8), Kit.body, 0, 0, Kit.INK, size.x - x - cut - 4.0 - aw)
		if note != "": Kit.text(self, note, Vector2(size.x - cut - 6.0, size.y * 0.36), 20, Kit.GOLD if k < 0.5 else Kit.MIST, Kit.num, 2)
	if hot: Kit.frame(self, r, Kit.MIST, 3.0)
