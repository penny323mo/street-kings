class_name SetRow
extends SlantButton
## One setting with everything it can be on it (CR-098). A finger chooses the part it presses; a key or a pad goes to the next one, as before.
enum Kind { PICK, STEPS, SWITCH }
const END := 44.0                           # width of - and +
const WORD := 92.0                          # and of the value beside the +
var kind := Kind.PICK
var opts: Array = []
var subs: Array = []                        # a second line for each part
var dots: Array = []                        # a colour in front of each part
var i := 0
var from := 0                               # STEPS: 1 when the first of them is nothing at all
var single := false                         # STEPS: a place on a line instead of an amount
var cb: Callable
var at := Vector2.INF                       # where the finger was
var slid := 0.0                             # SWITCH: where the knob is, 0..1
static func of(kind_: Kind, opts_: Array, i_: int, cb_: Callable) -> SetRow:
	var r := SetRow.new(); r.kind = kind_; r.opts = opts_; r.i = clampi(i_, 0, opts_.size() - 1); r.cb = cb_; r.slid = float(r.i); r.fsize = 18; r.label = opts_[r.i]; return r
func _ready() -> void: super(); pressed.connect(_go)
func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton: at = e.position
	elif e is InputEventKey or e is InputEventJoypadButton: at = Vector2.INF
func _process(dt: float) -> void:
	super(dt)
	if kind == Kind.SWITCH and absf(slid - i) > 0.001: slid = move_toward(slid, float(i), dt * 8.0); queue_redraw()
func bar() -> Rect2: return Rect2(END + 8.0, 0.0, size.x - END * 2.0 - WORD - 16.0, size.y)
## What a press at this place chooses.
func part(p: Vector2) -> int:
	var n := opts.size()
	match kind:
		Kind.PICK: return clampi(int(p.x / size.x * n), 0, n - 1)
		Kind.STEPS:
			if p.x < END + 4.0: return maxi(i - 1, 0)
			var b := bar(); if p.x > b.end.x + 4.0: return mini(i + 1, n - 1)
			return clampi(from + int((p.x - b.position.x) / b.size.x * (n - from)), from, n - 1)
	return 1 - i
func _go() -> void:
	var to := part(at) if at != Vector2.INF else (i + 1) % opts.size(); at = Vector2.INF
	if to == i: return
	i = to; label = opts[i]; accessibility_name = label; queue_redraw(); cb.call(i)
func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size); var hot := has_focus(); var n := opts.size(); var mid := size.y * 0.5; var d := size.y * 0.22
	Kit.panel(self, Rect2(r.position + Vector2(4, 4), r.size), Color(0, 0, 0, 0.28)); Kit.panel(self, r, Color(Kit.INK, 0.94))
	match kind:
		Kind.PICK:
			var w := (size.x - d) / n
			for q in n:
				var c := Rect2(q * w, 0.0, w + d, size.y); if q == i: Kit.panel(self, c.grow(-3.0), Kit.TEAL)
				var col := Kit.MIST if q == i else Color(Kit.MIST, 0.62); var two: bool = q < subs.size()
				var dx := 12.0 if q < dots.size() else 0.0; Kit.text(self, opts[q], Vector2(c.get_center().x + dx, mid - (8.0 if two else 0.0)), fsize, col, null, 1, 0, Kit.INK, w - 8.0 - dx * 2.0)
				if dx > 0.0: var o := Vector2(c.get_center().x - minf(Kit.width(opts[q], fsize), w - 32.0) * 0.5 - 4.0, mid); Ink.disc(self, o, 9.0, Kit.MIST); Ink.disc(self, o, 7.5, dots[q])
				if two: Kit.text(self, subs[q], Vector2(c.get_center().x, mid + 12.0), 15, col, Kit.body, 1, 0, Kit.INK, w - 8.0)
		Kind.STEPS:
			var b := bar(); var m := n - from; var w := b.size.x / m
			for q in m:
				var on_ := q + from == i if single else q + from <= i; var h := size.y * (0.30 + 0.32 * float(q + 1) / m) if not single else size.y * (0.62 if on_ else 0.34)
				Kit.panel(self, Rect2(b.position.x + q * w + 1.5, mid - h * 0.5, w - 3.0, h), Kit.TEAL if on_ else Color(Kit.MIST, 0.20))
			for e: Array in [[END * 0.5 + 4.0, false, i > 0], [size.x - END * 0.5 - 4.0, true, i < n - 1]]:
				var o := Vector2(e[0], mid); var c := Color(Kit.MIST, 1.0 if e[2] else 0.25); Ink.box(self, Rect2(o - Vector2(9, 2), Vector2(18, 4)), c); if e[1]: Ink.box(self, Rect2(o - Vector2(2, 9), Vector2(4, 18)), c)
			Kit.text(self, label, Vector2(b.end.x + WORD * 0.5 + 4.0, mid), fsize, Kit.MIST, null, 1, 0, Kit.INK, WORD - 4.0)
		Kind.SWITCH:
			Kit.text(self, label, Vector2(d + 18.0, mid), fsize, Color(Kit.MIST, 0.62 + 0.38 * slid), null, 0, 0, Kit.INK, size.x - 130.0)
			var t := Rect2(size.x - 96.0, mid - 13.0, 74.0, 26.0); Kit.panel(self, t, Kit.GREY.darkened(0.45).lerp(Kit.TEAL, slid)); Kit.panel(self, Rect2(t.position + Vector2(3.0 + 38.0 * slid, 3.0), Vector2(30.0, 20.0)), Kit.MIST)
	if hot: Kit.frame(self, r, Kit.ORANGE, 3.0)
