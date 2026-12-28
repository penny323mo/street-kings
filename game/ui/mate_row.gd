class_name MateRow
extends SlantButton
## Who plays along, chosen by their faces (CR-108). A press takes a man or lets him go; one too many, and the one who was taken first goes. Whoever is not chosen is found when the match starts.
var ids: Array = []
var taken: Array = []                       # in the order in which they were taken
var most := 2
var named := false                          # room for names and a line above
var cur := 0                                # keys and pads: the face they are at
var cb: Callable
var more: Callable                          # too many to stand in one row (CR-226): the places in the team are shown instead, and a press goes to the page with all of them
const ROW := 7
var at := Vector2.INF
const HEAD := 28.0
static func of(ids_: Array, taken_: Array, most_: int, named_: bool, cb_: Callable) -> MateRow:
	var r := MateRow.new(); r.ids = ids_; r.most = most_; r.named = named_; r.cb = cb_; r.taken = taken_.filter(func(q: String) -> bool: return q in ids_).slice(0, most_); r.label = r.said(); return r
## What is chosen, in words.
func said() -> String: return Tx.s("setup.auto") if taken.is_empty() else Tx.s("team_plus").join(taken.map(Roster.title) + ([Tx.s("setup.auto")] if taken.size() < most else []))
func _ready() -> void: super(); pressed.connect(_go); accessibility_name = Tx.s("setup.mates") + " " + label
func _process(dt: float) -> void: super(dt); if not seen: queue_redraw()
func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton: at = e.position
	elif e is InputEventKey or e is InputEventJoypadButton: at = Vector2.INF
	for q: Array in [["ui_left", -1], ["ui_right", 1]]:
		if e.is_action_pressed(q[0]) and cur + q[1] >= 0 and cur + q[1] < ids.size(): cur += q[1]; accept_event(); queue_redraw()
func top() -> float: return HEAD if named else 0.0
func step() -> float: return size.x / ids.size()
func _go() -> void:
	if ids.size() > ROW: more.call(); return
	if at != Vector2.INF: cur = clampi(int(at.x / step()), 0, ids.size() - 1); at = Vector2.INF
	take(ids[cur])
func take(id: String) -> void:
	if id in taken: taken.erase(id)
	else: taken.append(id); if taken.size() > most: taken.pop_front()
	label = said(); accessibility_name = Tx.s("setup.mates") + " " + label; queue_redraw(); cb.call(taken.duplicate())
func _places(h: float, hot: bool) -> void:
	var arrow := 40.0 if size.x > 320.0 else 24.0; var w := (size.x - arrow) / most; var face := minf(h * 0.95, (w - 6.0) * 0.42); var room := w - 6.0 - face - h * 0.4
	var names := taken.all(func(q: String) -> bool: return Kit.width(Roster.title(q), Kit.SMALL) <= room)          # no room for one of the names: faces alone, as in the row above
	for i in most:
		var r := Rect2(i * w, top(), w - 6.0, h); var id: String = taken[i] if i < taken.size() else ""; Kit.panel(self, Rect2(r.position + Vector2(4, 4), r.size), Color(0, 0, 0, 0.28)); Kit.panel(self, r, Kit.TEAL if id != "" else Color(Kit.INK, 0.94)); var pw := 0.0 if id == "" else (face if names else r.size.x - h * 0.22)
		if id != "" and not portrait(self, Rect2(r.position, Vector2(pw, h)), id, false): seen = false
		if id == "" or names: Kit.text(self, Roster.title(id) if id != "" else Tx.s("setup.auto"), Vector2(r.position.x + pw + (r.size.x - pw) * 0.5 + (h * 0.05 if id != "" else 0.0), r.get_center().y), 21, Kit.MIST if id != "" else Kit.GREY, null, 1, 0, Kit.INK, r.size.x - pw - h * 0.4)
	Kit.text(self, "▶", Vector2(size.x - arrow * 0.5, top() + h * 0.5), 22, Kit.GOLD, null, 1)
	if hot: Kit.frame(self, Rect2(0, top(), size.x, h), Kit.ORANGE, 3.0)
func _draw() -> void:
	seen = true; var h := size.y - top(); var w := step() - 6.0; var hot := has_focus()
	if named: var tw := Kit.text(self, Tx.s("setup.mates"), Vector2(4, 12), 20, Kit.MIST, Kit.body, 0); Kit.text(self, label, Vector2(tw + 18.0, 12), 19, Kit.GOLD, null, 0, 0, Kit.INK, size.x - tw - 24.0)
	if ids.size() > ROW: _places(h, hot); return
	for i in ids.size():
		var on_: bool = ids[i] in taken; var r := Rect2(i * step(), top(), w, h); var pw := w - h * 0.22; var names := named and step() >= 84.0          # a narrow face has no room for a name; the line above says who is taken
		Kit.panel(self, Rect2(r.position + Vector2(4, 4), r.size), Color(0, 0, 0, 0.28)); Kit.panel(self, r, Kit.TEAL if on_ else Color(Kit.INK, 0.94))
		if not portrait(self, Rect2(r.position, Vector2(pw, h)), ids[i], false, 1.0 if on_ or taken.is_empty() else 0.55): seen = false
		if names: var foot := Rect2(r.position + Vector2(0, h - 24.0), Vector2(w - h * 0.22 + 5.3, 24)); Kit.panel(self, foot, Kit.TEAL if on_ else Color(Kit.INK, 0.92)); Kit.text(self, Roster.title(ids[i]), foot.get_center(), 17, Color(Kit.MIST, 1.0 if on_ else 0.8), null, 1, 0, Kit.INK, foot.size.x - 14.0)
		if on_: Kit.frame(self, r.grow(-1.0), Kit.GOLD, 3.0)
		if hot and i == cur: Kit.frame(self, r, Kit.ORANGE, 3.0)
