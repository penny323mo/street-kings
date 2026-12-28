class_name FbTouch
extends Control
## Floating stick on one side, buttons on the other, the same places as in basketball so that the thumbs know them (docs/09). What a button does follows from who has the ball.
const NONE := -(1 << 40)                     # no finger; an iPhone numbers fingers with any 32-bit value
const NAMES := ["shoot", "pass", "skill", "sprint", "shield", "ult"]
const LABEL := {"ball": ["shoot", "pass", "skill", "sprint", "shield", "ult"], "mate": ["first", "call", "", "sprint", "", "ult"], "loose": ["first", "touch", "", "sprint", "", "ult"], "def": ["tackle", "slide", "jockey", "sprint", "", "ult"]}
var stick_id := NONE
var stick_o := Vector2.ZERO
var stick_v := Vector2.ZERO
var held := {}                               # finger -> {b, o start, d how far it has moved, mode it was pressed in}
var fresh := {}                              # pressed since the last tick: a tap shorter than a frame still counts
var gone := {}                               # let go since the last tick: b -> d
var flash := {}
var size_k := 1.0
var alpha := 0.55
var flip := false
var mode := "ball"
var energy := 0.0
var ult_left := 0.0
var ult_side := "any"                       # when it can be started: with the ball ("off"), without it ("def"), always (FbUlt.SIDE)
var charge := 0.0
var behind := {}
var passes := false                          # an exercise in which nobody shoots: there is no such button (CR-219)
var only: Array = []                         # while a dead ball waits: what can be done, in the words of LABEL (CR-223); empty: everything
var idle := false                            # an exercise in which his signature move can do nothing: the button is not offered (KI-100)
func _ready() -> void: mouse_filter = MOUSE_FILTER_IGNORE; _fit(); get_viewport().size_changed.connect(_fit)
func _fit() -> void: size = get_viewport_rect().size
func unit() -> float: var v := get_viewport_rect().size; return minf(v.y, v.x * 0.46) / 100.0 * size_k
func label(k: String) -> String: var w: String = LABEL[mode][NAMES.find(k)]; return "" if idle and k == "ult" or not only.is_empty() and not w in only or passes and w in ["shoot", "first"] else w
func spots() -> Dictionary:
	var u := unit(); var e := Kit.safe(self).end
	var d := {"shoot": [Vector2(e.x - 11.5 * u, e.y - 16 * u), 10.5 * u], "pass": [Vector2(e.x - 29.6 * u, e.y - 11 * u), 8.0 * u], "skill": [Vector2(e.x - 27 * u, e.y - 30 * u), 8.0 * u], "sprint": [Vector2(e.x - 9.5 * u, e.y - 37 * u), 7.6 * u], "shield": [Vector2(e.x - 24 * u, e.y - 47 * u), 5.8 * u], "ult": [Vector2(e.x - 9.5 * u, e.y - 54 * u), 6.6 * u]}
	if flip: for k: String in d: d[k][0].x = get_viewport_rect().size.x - d[k][0].x
	return d
func steering() -> bool: return stick_id != NONE
func base() -> Vector2: var u := unit(); var w := get_viewport_rect().size; return stick_o if steering() else Vector2((w.x - 20 * u) if flip else Kit.safe(self).position.x + 17 * u, w.y - 22 * u)
## Everything a finger needs, as [centre, radius].
func taken() -> Array: return spots().values() + [[base(), 10.5 * unit()]]
func on(b: String) -> bool:
	for f in held: if held[f].b == b: return true
	return false
func swipe(b: String) -> Vector2:            # how far the thumb on this button has moved, in units
	for f in held: if held[f].b == b: return held[f].d
	return Vector2.ZERO
func let_go() -> void: held.clear(); fresh.clear(); gone.clear(); stick_id = NONE; stick_v = Vector2.ZERO
func _notification(w: int) -> void: if w in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_WINDOW_FOCUS_OUT, NOTIFICATION_VISIBILITY_CHANGED]: let_go()

func _input(e: InputEvent) -> void:
	if not is_visible_in_tree(): return
	if e is InputEventScreenTouch and e.pressed:
		var p: Vector2 = e.position; var w := get_viewport_rect().size; var x := w.x - p.x if flip else p.x
		if x < w.x * 0.32 and p.y > w.y * 0.28 and not steering(): stick_id = e.index; stick_o = p; stick_v = Vector2.ZERO; return
		var best := ""; var bd := 1.35; var s := spots()
		for k: String in s: if label(k) != "": var d: float = p.distance_to(s[k][0]) / s[k][1]; if d < bd: bd = d; best = k
		if best != "": held[e.index] = {"b": best, "o": p, "d": Vector2.ZERO, "mode": mode}; fresh[best] = true; flash[best] = 1.0
	elif e is InputEventScreenTouch:
		if e.index == stick_id: stick_id = NONE; stick_v = Vector2.ZERO
		if held.has(e.index): var h: Dictionary = held[e.index]; gone[h.b] = (e.position - h.o) / unit(); held.erase(e.index)
	elif e is InputEventScreenDrag:
		if e.index == stick_id:
			var r := 9.0 * unit(); var d: Vector2 = e.position - stick_o
			if d.length() > r * 1.25: stick_o += d - d.normalized() * r * 1.25; d = e.position - stick_o          # the base follows the thumb
			stick_v = d / r
		elif held.has(e.index):
			var h: Dictionary = held[e.index]; h.d = (e.position - h.o) / unit()
			if h.b == "sprint":                          # the thumb rolls from SPRINT onto another button
				var s := spots()
				for k: String in ["shoot", "pass", "skill"]: if label(k) != "" and e.position.distance_to(s[k][0]) < s[k][1] * 0.9: held[e.index] = {"b": k, "o": e.position, "d": Vector2.ZERO, "mode": mode}; fresh[k] = true; flash[k] = 1.0; break

var look := TouchLook.new()
var ask := {}                                # in an exercise (CR-216): {b: the button, how: tap, hold, keep, sec, to: where the stick should point}
var arts := {}                               # button -> skill that this press would be (FbArts.now)
var carry: Array = []                        # [skill, how far it has rested] of everything he has with him (CR-142)
func _veil(k: String) -> float: return 1.0 - 0.72 * smoothstep(0.0, 1.0, float(behind.get(k, 0.0)))
func _process(dt: float) -> void:
	for k: String in flash: flash[k] = maxf(0.0, flash[k] - dt * 4.0)
	look.step(dt, NAMES, mode); look.turn(dt, arts)
## A button somebody stands behind is looked through.
func see(cam: Camera3D, chars: Array, ball: Vector3, dt: float) -> void:
	var s := spots(); var hit := {}; var at := [ball]
	for c: Node3D in chars: for h: float in [0.2, 0.9, 1.6]: at.append(c.position + Vector3.UP * h)
	for q: Vector3 in at:
		if cam.is_position_behind(q): continue
		var p := cam.unproject_position(q)
		for k: String in s: if p.distance_squared_to(s[k][0]) < s[k][1] * s[k][1] * 1.2: hit[k] = true
	for k: String in s: behind[k] = move_toward(behind.get(k, 0.0), 1.0 if hit.has(k) else 0.0, dt * (6.0 if hit.has(k) else 3.0))
	queue_redraw()

func _draw() -> void:
	var u := unit(); var s := spots(); var w := get_viewport_rect().size; var o := base(); var a := alpha * (1.0 if steering() else 0.6)
	Kit.hold()
	Ink.disc(self, o, 9.5 * u, Color(Kit.INK, a * 0.5)); Ink.ring(self, o, 9.5 * u, 0.4 * u, Color(Kit.MIST, a)); Ink.disc(self, o + stick_v.limit_length(1.0) * 6.0 * u, 4.6 * u, Color(Kit.MIST, a * 1.1))
	var now := Time.get_ticks_msec() * 0.001; if ask.has("to") and not steering(): TouchLook.show_stick(self, u, o, ask.to, now)
	for k: String in NAMES:
		var t := label(k)
		if t == "": continue
		var c: Vector2 = s[k][0]; var r: float = s[k][1]; var p := on(k); var veil := _veil(k)
		if k == "ult": TouchLook.ult(self, u, c, r, FbText.s("b.ult"), energy, ult_left, p, mode == "ball" and ult_side != "def" or mode == "def" and ult_side == "def", alpha, veil); continue
		var col := Kit.ORANGE if k == "shoot" else (Kit.TEAL if k == "pass" else TouchControls.LOW)
		var q := look.gold(k)
		if q[1] > 0.35: TouchLook.art(self, u, c, r, q[0], Tx.s("art." + q[0]), q[1], p, alpha, veil)
		else: TouchLook.button(self, u, c, r, t, FbText.s("b." + t), col, look.lit(k), p, alpha, veil, true)
		if k == "shoot" and charge > 0.0: Ink.ring(self, c, r + 1.6 * u, 1.3 * u, Kit.RED if charge > 1.0 else Kit.GOLD, -PI / 2, -PI / 2 + TAU * minf(charge, 1.0))
		if k == ask.get("b", "") and not p: TouchLook.show_press(self, u, c, r, ask.how, now, ask.get("sec", 0.5))
		if flash.get(k, 0.0) > 0.0: Ink.ring(self, c, r + (1.0 - flash[k]) * 4.0 * u, 0.5 * u, Color(Kit.GOLD, flash[k]))
	look.carried(self, u, s, carry, FbArts.ALL, FbArts.DEFENCE, mode == "def", flip, alpha); Kit.flush(self)
