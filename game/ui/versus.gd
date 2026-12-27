class_name Versus
extends Control
## Who plays with me, who against me, and where (CR-091): two slabs close over the court, stay a moment and open again. The match waits meanwhile and has not lost a tick when it begins.
const LONG := 2.35
const SHORT := 1.3
const IN := 0.24
const OUT := 0.28
static var off := false                    # for tests that play a match by hand, tick by tick; tests/versus.gd, tests/flow.gd and tests/web.mjs have the card
static var last := ""                      # the sides that were shown last: the same ones again are shown for a shorter time
var t := 0.0
var length := LONG
var sides: Array[TeamView] = []
var names := [[], []]
var heads := ["", ""]
var place := ""
var rule := ""
var tint := Kit.ORANGE
var main: Main
var thump := 0
var front := Control.new()                 # the words, before the men
var rival := ""                            # who says something: the first of the others (CR-193); not when the same sides meet again: that card is gone too soon
var words := ""
var dare: Quip
var dare_at := Vector2.ZERO
const SAYS := 0.42                         # and when
## What he says: on the street road what belongs to that stage, before the final of a district what belongs to that pitch (CR-194), else a word of his own.
static func said(c: Dictionary) -> String:
	if c.get("kind", "") == "career" and c.has("stage"): return "road.%d" % int(c.stage)
	return "final." + str(c.pitch) if c.get("final", false) else str(c.away[0])
## The matches that begin with it: whole ones, against somebody.
static func wanted(c: Dictionary) -> bool: return not off and not c.away.is_empty() and c.get("kind", "") in ["quick", "career", "world", "htc", "football", "league", "crew", "duel"]
static func open(m: Main, c: Dictionary, heads_: Array, place_: String, rule_: String) -> Versus:
	var v := Versus.new(); v.main = m; var key := str([c.home, c.away, c.get("sport", "")]); v.length = SHORT if key == last else LONG; last = key; v.heads = heads_; v.place = place_; v.rule = rule_; var foot: bool = c.get("sport", "") == "football"
	v.tint = Kit.TEAL if foot else Kit.ORANGE; v.set_anchors_preset(PRESET_FULL_RECT); v.process_mode = PROCESS_MODE_ALWAYS; v.mouse_filter = MOUSE_FILTER_STOP
	for i in 2: var ids: Array = c.away if i else c.home; v.names[i] = ids.map(Roster.title); var s := TeamView.new(Vector2(640, 640)); s.show_team(ids, i == 1, foot, -1.0 if i else 1.0); v.add_child(s); v.sides.append(s)
	v.front.set_anchors_preset(PRESET_FULL_RECT); v.front.mouse_filter = MOUSE_FILTER_IGNORE; v.add_child(v.front); v.front.draw.connect(v._over); if v.length == LONG and Roster.LIST.any(func(q: Dictionary) -> bool: return q.id == c.away[0]): v.rival = c.away[0]; v.words = said(c)
	return v
var gone := false
func _leave() -> void: if not gone: gone = true; t = maxf(t, length - OUT); mouse_filter = MOUSE_FILTER_IGNORE; if main.versus == self: main.begin()
func skip() -> void: t = maxf(t, length - OUT)
func _gui_input(e: InputEvent) -> void:
	if (e is InputEventScreenTouch or e is InputEventMouseButton) and e.pressed: skip(); accept_event()
func _unhandled_input(e: InputEvent) -> void:
	if not gone and (e is InputEventKey or e is InputEventJoypadButton) and e.pressed and not e.is_echo(): skip(); get_viewport().set_input_as_handled()
## 0 when the slabs are away from each other, 1 when they are closed.
func shut() -> float:
	if t < IN: return 1.0 - pow(1.0 - t / IN, 3.0)
	return 1.0 - pow(clampf((t - (length - OUT)) / OUT, 0.0, 1.0), 2.0)
func _process(dt: float) -> void:
	t += minf(dt, 0.05); if thump == 0 and t >= IN: thump = 1; main.sound.play("ui_ok", 1.0); main.world.visible = true
	if t >= length - OUT or main.screens.current != "none": _leave()
	if t >= length: queue_free(); return
	var w := size.x; var h := size.y; var k := shut(); var vw := w * 0.5
	for i in 2: var s := sides[i]; var sg := -1.0 if i == 0 else 1.0; s.size = Vector2(vw, h); s.position = Vector2((0.0 if i == 0 else w - vw) + sg * ((1.0 - k) * w * 0.62 + (1.0 - clampf(t / 0.7, 0.0, 1.0)) * 40.0) - sg * w * 0.012, 0)
	if rival != "" and t >= SAYS: _says(w * 0.62 * (1.0 - k))
	queue_redraw(); front.queue_redraw()
## Behind the head of the first of the others or over it, else in front of it, and on nobody's head: smaller, until it fits. It leaves with their slab.
func _says(go: float) -> void:
	if dare == null:          # the men are still gliding in: rest is where they stand when they have come
		var s := sides[1]; var a := Kit.safe(self); var heads_: Array[Rect2] = []; var rest := Vector2(size.x * 0.488, 0.0); var k := s.size.y / float(s.vp.size.y)
		for i in s.models.size(): var hi := s.cam.unproject_position(s.models[i].position + Vector3(0, s.tops[i].x, 0)) * k + rest; var lo := s.cam.unproject_position(s.models[i].position + Vector3(0, s.tops[i].x * 0.83, 0)) * k + rest; heads_.append(Rect2(hi.x - (lo.y - hi.y) * 0.33, hi.y, (lo.y - hi.y) * 0.66, lo.y - hi.y))
		var his := heads_[0]; var free_ := false; var ways := []
		for f: int in [Quip.FONT, 23, 21]: for side: int in [1, -1]: for gap: float in [26.0, 14.0]: for room: float in [330.0, 200.0, 160.0]: ways.append([f, side, gap, room])
		for q: Array in ways:
			if dare: dare.free()
			dare = Quip.of(Tx.s("dare." + words), q[3], q[0]); if dare.fs < q[0]: continue          # it would have to be written smaller
			var b := Rect2(Vector2(minf(his.end.x + q[2], a.end.x - 6.0 - dare.size.x) if q[1] > 0 else his.position.x - q[2] - dare.size.x, his.get_center().y - dare.size.y * 0.75), dare.size)
			for i in heads_.size(): var h := heads_[i].grow(3.0); if b.position.x < h.end.x and b.end.x > h.position.x: b.position.y = minf(b.position.y, h.position.y - b.size.y)
			b.position.y = maxf(b.position.y, a.position.y); dare_at = b.position; free_ = heads_.all(func(h: Rect2) -> bool: return not h.intersects(b)) and b.position.x > size.x * 0.5 + size.y * 0.12 + 10.0; if free_: break
		if not free_: dare.free(); dare = null; rival = ""; return
		var mouth := Vector2(his.end.x - 2.0, his.position.y + his.size.y * 0.72) if dare_at.x > his.end.x else Vector2(his.position.x + 2.0, his.position.y + his.size.y * 0.72) if dare_at.x + dare.size.x < his.position.x else Vector2(his.get_center().x + 8.0, his.position.y); var near := mouth.clamp(dare_at, dare_at + dare.size); dare.tip = near + (mouth - near).limit_length(58.0) - dare_at; add_child(dare); dare.pop(0.0)
	dare.position = dare_at + Vector2(go, 0.0)
func _draw() -> void:
	var w := size.x; var h := size.y; var d := h * 0.12; var go := (1.0 - shut()) * w * 0.62
	if t < IN: Ink.box(self, Rect2(-w, 0, w * 3.0, h), Kit.INK)          # the court has not been looked at yet
	Ink.plate(self, PackedVector2Array([Vector2(-w - go, 0), Vector2(w / 2.0 + d - go, 0), Vector2(w / 2.0 - d - go, h), Vector2(-w - go, h)]), tint)
	Ink.plate(self, PackedVector2Array([Vector2(w / 2.0 + d + go, 0), Vector2(w * 2.0 + go, 0), Vector2(w * 2.0 + go, h), Vector2(w / 2.0 - d + go, h)]), Color("a3302c"))
	for i in 2: var s := -1.0 if i == 0 else 1.0; for j in 3: var x := w / 2.0 + s * (w * 0.30 + j * 34.0 + go); var b := 16.0 - j * 4.0; Ink.plate(self, PackedVector2Array([Vector2(x + d, 0), Vector2(x + d + b, 0), Vector2(x - d + b, h), Vector2(x - d, h)]), Color(Kit.INK, 0.16))
## Names, the place and what it is played to. They come and go with their slab.
func _over() -> void:
	var w := size.x; var h := size.y; var d := h * 0.09; var go := (1.0 - shut()) * w * 0.62; var a := Kit.safe(self); var up := 1.0 - pow(1.0 - clampf((t - IN) / 0.18, 0.0, 1.0), 2.0)
	for i in 2:
		var N: Array = names[i]; var y := a.end.y - 10.0; var s := -1.0 if i == 0 else 1.0
		for j in range(N.size() - 1, -1, -1):
			var fs := 34 if j == 0 else 24; var ph := 54.0 if j == 0 else 40.0; var pw := minf(Kit.width(N[j], fs) + 56.0, w * 0.30); y -= ph + 6.0; var x := (a.position.x + 6.0 if i == 0 else a.end.x - pw - 6.0) + s * (go + (1.0 - clampf((t - 0.10 - j * 0.07) / 0.2, 0.0, 1.0)) * 260.0) - s * (N.size() - 1 - j) * 10.0
			Kit.panel(front, Rect2(x, y, pw, ph), Color(Kit.INK, 0.92)); Kit.text(front, N[j], Vector2(x + pw / 2.0, y + ph / 2.0), fs, (Kit.GOLD if i == 0 else Color.WHITE) if j == 0 else Kit.MIST, null, 1, 0, Kit.INK, pw - 34.0)
		if heads[i] == N[0]: continue          # one against one: the name is said once
		var hs := 24; var hw := minf(Kit.width(heads[i], hs) + 48.0, w * 0.32); y -= 46.0; var hx := (a.position.x + 6.0 if i == 0 else a.end.x - hw - 6.0) + s * go - s * N.size() * 10.0
		Kit.panel(front, Rect2(hx, y, hw, 38), Color.WHITE); Kit.text(front, heads[i], Vector2(hx + hw / 2.0, y + 19), hs, tint.darkened(0.35) if i == 0 else Color("a3302c"), null, 1, 0, Kit.INK, hw - 30.0)
	var tw := maxf(Kit.width(place, 32), Kit.width(rule, 19)) + 76.0; var ty := a.end.y - 88.0 + (1.0 - clampf(t / 0.2, 0.0, 1.0) + 1.0 - shut()) * 120.0
	Kit.panel(front, Rect2(w / 2.0 - tw / 2.0 - d, ty, tw, 78), Color(Kit.INK, 0.92)); Kit.text(front, place, Vector2(w / 2.0 - d + 3.0, ty + 27), 32, Color.WHITE); Kit.text(front, rule, Vector2(w / 2.0 - d - 3.0, ty + 59), 19, Kit.GOLD, Kit.body)
	if up > 0.0 and shut() > 0.0: var k := (1.0 + 1.6 * (1.0 - up)) * minf(1.0, shut() * 1.4); front.draw_set_transform(Vector2(w / 2.0, h * 0.47), -0.06, Vector2(k, k)); Kit.text(front, Tx.s("vs"), Vector2.ZERO, 170, Color.WHITE, Kit.num, 1, 26, Kit.INK); front.draw_set_transform(Vector2.ZERO)
