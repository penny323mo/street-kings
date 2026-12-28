class_name WalkPad
extends Control
## The thumbs in the street: a stick on the left (pushed past its rim he sprints), one button on the right that does what is possible here, and everywhere else a drag turns the camera. The mouse drags as well.
signal pressed
signal turned(by: Vector2)                 # radians
const NONE := TouchControls.NONE
const MOUSE := -7777
var stick_id := NONE
var stick_o := Vector2.ZERO
var stick_v := Vector2.ZERO                # 1 at the rim, up to 1.6
var look_id := NONE
var look_p := Vector2.ZERO
var hold_id := NONE                        # the finger on the button
var word := "":                            # what the button does, "" = no button
	set(v): if v != word: word = v; pop = 1.0
var icon := ""
var key := ""                              # the key that does it, only once keys are used
var thumbs := false                        # draw stick and round button
var small := false                         # with the ball: the match buttons are there, this one steps aside
var ask := false                           # a thumb of gold on the stick: he has never walked here (CR-218)
var pop := 0.0
var flash := 0.0
var alpha := 0.55
var size_k := 1.0
var flip := false
func _ready() -> void: mouse_filter = MOUSE_FILTER_IGNORE; _fit(); get_viewport().size_changed.connect(_fit)
func _fit() -> void: size = get_viewport_rect().size
func unit() -> float: var v := get_viewport_rect().size; return minf(v.y, v.x * 0.46) / 100.0 * size_k          # as large as the buttons of a match, whatever has been chosen (CR-099)
func _side(x: float) -> float: return get_viewport_rect().size.x - x if flip else x
## Middle and radius of the button.
func spot() -> Array:
	var s := Kit.safe(self); var u := unit(); return [Vector2(_side(s.end.x - 24 * u), s.end.y - 47 * u), 6.4 * u] if small else [Vector2(_side(s.end.x - 13.5 * u), s.end.y - 18 * u), 11.0 * u]
## The plate for keys and pad, in the middle at the bottom.
func plate() -> Rect2: var a := Kit.safe(self); var w := Kit.width(word, 24) + 96.0 + (Kit.width(key, 18) + 30.0 if key != "" else 0.0); return Rect2(size.x / 2 - w / 2, a.end.y - 78, w, 58)
func on_button(p: Vector2) -> bool:
	if word == "": return false
	if thumbs: var s := spot(); return p.distance_to(s[0]) < float(s[1]) * 1.3
	return plate().grow(6).has_point(p)
func steering() -> bool: return stick_id != NONE
func let_go() -> void: stick_id = NONE; stick_v = Vector2.ZERO; look_id = NONE; hold_id = NONE
func _notification(w: int) -> void: if w in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_WINDOW_FOCUS_OUT]: let_go()
func _down(i: int, p: Vector2) -> void:
	if on_button(p): hold_id = i; flash = 1.0; pressed.emit(); return
	var w := size
	if i != MOUSE and not small and _side(p.x) < w.x * 0.36 and p.y > w.y * 0.28 and stick_id == NONE: stick_id = i; stick_o = p; stick_v = Vector2.ZERO; return
	if small and i != MOUSE and (_side(p.x) < w.x * 0.32 or _side(p.x) > w.x * 0.66 and p.y > w.y * 0.30): return          # these belong to the buttons of the match
	if look_id == NONE: look_id = i; look_p = p
func _up(i: int) -> void:
	if i == stick_id: stick_id = NONE; stick_v = Vector2.ZERO
	if i == look_id: look_id = NONE
	if i == hold_id: hold_id = NONE
func _move(i: int, p: Vector2) -> void:
	if i == stick_id:
		var r := 9.0 * unit(); var d := p - stick_o; if d.length() > r * 1.6: stick_o += d - d.normalized() * r * 1.6; d = p - stick_o
		stick_v = d / r
	elif i == look_id: var k := 2.7 / size.y; turned.emit((p - look_p) * Vector2(k, k * 0.7)); look_p = p
## Buttons drawn by the engine (the map, the card) have had their turn by now.
func _unhandled_input(e: InputEvent) -> void:
	if not is_visible_in_tree(): return
	if e is InputEventScreenTouch:
		if e.pressed: _down(e.index, e.position)
		else: _up(e.index)
	elif e is InputEventScreenDrag: _move(e.index, e.position)
	elif e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and e.device != InputEvent.DEVICE_ID_EMULATION:
		if e.pressed: _down(MOUSE, e.position)
		else: _up(MOUSE)
	elif e is InputEventMouseMotion and e.device != InputEvent.DEVICE_ID_EMULATION: _move(MOUSE, e.position)
func _input(e: InputEvent) -> void: if e is InputEventScreenTouch and not e.pressed: _up(e.index)          # a finger that leaves over a button still leaves
func _process(dt: float) -> void: pop = maxf(pop - dt * 4.0, 0.0); flash = maxf(flash - dt * 4.0, 0.0); queue_redraw()
func _draw() -> void:
	var u := unit(); Kit.hold()
	if thumbs and not small:
		var o := stick_o if steering() else Vector2(_side(Kit.safe(self).position.x + 17 * u), size.y - 22 * u); var a := alpha * (1.0 if steering() else 0.6); var fast := stick_v.length() > 1.3
		Ink.disc(self, o, 9.5 * u, Color(Kit.INK, a * 0.5)); Ink.ring(self, o, 9.5 * u, (0.8 if fast else 0.4) * u, Color(Kit.GOLD if fast else Kit.MIST, a)); Ink.disc(self, o + stick_v.limit_length(1.3) * 6.0 * u, 4.6 * u, Color(Kit.MIST, a * 1.1)); if ask and not steering(): TouchLook.show_stick(self, u, o, Vector2.UP, Time.get_ticks_msec() * 0.001)
	if word != "" and thumbs:
		var s := spot(); var c: Vector2 = s[0]; var r: float = float(s[1]) * (1.0 + 0.18 * sin(pop * PI)); var ink := Color(Kit.MIST, 1.0)          # it is there only while there is something to do, so it is always lit
		TouchLook.shell(self, u, c, r, Kit.TEAL if small else Kit.ORANGE, 0.0 if small else 1.0, hold_id != NONE, maxf(alpha, 0.55))
		if flash > 0.0: Ink.ring(self, c, r + (1.0 - flash) * 4.0 * u, 0.5 * u, Color(Kit.GOLD, flash))
		if icon != "" and not small: Wx.icon(self, icon, c - Vector2(0, r * 0.22), r * 0.44); TouchLook.name_(self, word, c, r, ink)
		else: Kit.text(self, word, c, int(r * 0.46), ink, null, 1, 5, Color(Kit.INK, 0.85), r * 1.7)
	elif word != "":
		var r := plate(); r = r.grow(3.0 * sin(pop * PI)); Kit.panel(self, Rect2(r.position + Vector2(4, 5), r.size), Color(0, 0, 0, 0.28)); Kit.panel(self, r, Color(Kit.ORANGE.darkened(0.12), 0.95)); var x := r.position.x + 40.0
		if icon != "": Wx.icon(self, icon, Vector2(x, r.get_center().y), 17.0)
		Kit.text(self, word, Vector2(x + 28.0, r.get_center().y), 24, Kit.MIST, null, 0)
		if key != "": var kw := Kit.width(key, 18) + 18.0; var kr := Rect2(r.end.x - kw - 20.0, r.get_center().y - 15, kw, 30); Ink.box(self, kr, Color(Kit.INK, 0.75)); Kit.text(self, key, kr.get_center(), 18, Kit.MIST)
	Kit.flush(self)
