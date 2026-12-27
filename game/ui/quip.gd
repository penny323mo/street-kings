class_name Quip
extends Control
## What the best man of the match has to say, in a bubble beside him (CR-192), and the first of the others before it (CR-193). Everybody talks out of his own life (docs/01A §3): the delivery boy, the photographer, the boxing gym, the long jump, the fishing boat, the building site.
const CLOSE := {"basketball": 3, "football": 1}          # that few points between the two sides: a near thing
const FAR := {"basketball": 8, "football": 3}            # and that many: no question
const FONT := 26
const EVER := 0.34                           # how often he says what always fits, also when there would be something about the score
var ls: Array = []
var tip := Vector2.ZERO                      # his mouth, seen from the corner of the bubble
var fs := FONT
## g: his side has won, s: it has lost; 0 fits always, 1 a near thing, 2 no question.
static func key(id: String, won: bool, by: int, foot: bool, luck: float) -> String:
	var k := "football" if foot else "basketball"; var n := 0 if luck < EVER else 1 if by <= CLOSE[k] else 2 if by >= FAR[k] else 0
	return "%s.%s%d" % [id, "g" if won else "s", n]
## The same words as long as this page is there. "" without a best man.
static func words(r: Dictionary) -> String:
	var m := int(r.mvp); if m < 0: return ""
	if not r.has("quip"): r["quip"] = key(r.ids[m], r.won == (r.teams[m] == 0), absi(int(r.score[0]) - int(r.score[1])), r.cfg.get("sport", "") == "football", randf())
	return Tx.s("quip." + r.quip)
## room: how wide it may be at most. It takes only what it needs.
static func of(say: String, room: float, f := FONT) -> Quip:
	var q := Quip.new(); q.mouse_filter = MOUSE_FILTER_IGNORE; q.fs = f; q.ls = split(say, room - 56.0, f); var w := 0.0; for l: String in q.ls: w = maxf(w, Kit.width(l, f))
	if w > room - 56.0: q.fs = int(f * (room - 56.0) / w); w = room - 56.0
	q.size = Vector2(w + 56.0, 26.0 + q.ls.size() * (q.fs + 8.0)); return q
## Where there is room for it: behind the head of him who talks or over it, else in front of it, and on nobody's head; smaller, until it fits. In place already; null when there is no room. heads: of everybody, his is heads[me].
static func beside(say: String, heads: Array[Rect2], me: int, room: Rect2) -> Quip:
	var his := heads[me]; var q: Quip
	for f: int in [FONT, 23, 21]: for side: int in [1, -1]: for gap: float in [26.0, 14.0]: for wide: float in [330.0, 200.0, 160.0]:
		q = of(say, wide, f); if q.fs < f: q.free(); continue          # it would have to be written smaller
		var b := Rect2(Vector2(minf(his.end.x + gap, room.end.x - q.size.x) if side > 0 else his.position.x - gap - q.size.x, his.get_center().y - q.size.y * 0.75), q.size)
		for h0 in heads: var h := h0.grow(3.0); if b.position.x < h.end.x and b.end.x > h.position.x: b.position.y = minf(b.position.y, h.position.y - b.size.y)
		b.position.y = maxf(b.position.y, room.position.y); if not room.grow(0.5).encloses(b) or heads.any(func(h: Rect2) -> bool: return h.grow(3.0).intersects(b)): q.free(); continue
		var mouth := Vector2(his.end.x - 2.0, his.position.y + his.size.y * 0.72) if b.position.x > his.end.x else Vector2(his.position.x + 2.0, his.position.y + his.size.y * 0.72) if b.end.x < his.position.x else Vector2(his.get_center().x + 8.0, his.position.y)
		var near := mouth.clamp(b.position, b.end); q.position = b.position; q.tip = near + (mouth - near).limit_length(58.0) - b.position; return q
	return null
## In two lines if it is long: after a stop when there is one near the middle, else at a space.
static func split(say: String, room: float, f: int) -> Array:
	var all := Kit.width(say, f); if all <= minf(room, 210.0): return [say]
	var best := [say]; var least := all if all > room else all * 0.94
	for i in range(2, say.length() - 1):
		var stop := say[i - 1] in Tx.s("tip.stops") + Tx.s("tip.ends") and (say[i] == " " or not say[i - 1] in ".!?"); if not stop and say[i] != " ": continue
		var two := [say.left(i).strip_edges(), say.substr(i).strip_edges()]; var w := maxf(Kit.width(two[0], f), Kit.width(two[1], f)) * (1.0 if stop else 1.35); w *= maxf(1.0, w / maxf(room, 1.0)); if two[1].length() < 2 or two[0].strip_edges() in ["...", Tx.s("tip.ends").right(1).repeat(2)]: continue
		if w < least: least = w; best = two
	return best
func pop(wait: float) -> void:
	pivot_offset = tip.clamp(Vector2.ZERO, size); scale = Vector2(0.3, 0.3); modulate.a = 0.0; var tw := create_tween(); tw.tween_interval(wait); tw.tween_property(self, "modulate:a", 1.0, 0.06); tw.parallel().tween_property(self, "scale", Vector2.ONE, 0.26).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
static func _slab(r: Rect2, cut: float) -> PackedVector2Array: return PackedVector2Array([r.position + Vector2(cut, 0), Vector2(r.end.x + cut * 0.4, r.position.y), r.end - Vector2(cut * 0.4, 0), Vector2(r.position.x - cut * 0.2, r.end.y)])
func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size); var side := tip.x > size.x * 0.8 and tip.y < size.y + 60.0; var back := tip.x < 0.0 and tip.y < size.y + 60.0; var a := Vector2(size.x - 34.0, size.y * 0.42) if side else Vector2(34.0, size.y * 0.42) if back else Vector2(clampf(tip.x, 40.0, size.x - 60.0), size.y - 6.0); var b := Vector2(size.x - 40.0, size.y - 8.0) if side else Vector2(40.0, size.y - 8.0) if back else a + Vector2(34.0, 0.0); var o := (tip - (a + b) * 0.5).normalized()
	Ink.plate(self, _slab(Rect2(5, 7, size.x, size.y), 14.0), Color(0, 0, 0, 0.35)); Ink.plate(self, _slab(r.grow(4.0), 14.0), Kit.INK); var n := (b - a).normalized() * 6.0; Ink.tri(self, a - n, b + n, tip + o * 7.0, Kit.INK)
	Ink.plate(self, _slab(r, 14.0), Color.WHITE); Ink.tri(self, a, b, tip, Color.WHITE)
	for i in ls.size(): Kit.text(self, ls[i], Vector2(size.x * 0.5, size.y * 0.5 + (i - (ls.size() - 1) * 0.5) * (fs + 8.0)), fs, Kit.INK, null, 1, 0, Kit.INK, size.x - 40.0)
