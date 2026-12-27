class_name HeroPad
extends Control
## The finger on the big character (CR-148). First page: a swipe to the side brings the next one, a tap makes him show something. Where he stands to be looked at: he turns with the finger.
## The mouse is enough: the engine makes one out of the first finger, for every button too.
signal swiped(side: int)                    # +1: the next one (the finger went to the left)
signal tapped
const FAR := 70.0                           # units: that is a swipe
const FLICK := 24.0                         # a short one is enough when it is quick
const QUICK := 260                          # ms
const TURN := 0.011                         # rad a unit
const COMES := 190.0                        # from how far the next one slides in
var view: CharView
var turns := false                          # he turns instead of changing
var home := 0.0
var from := Vector2.INF
var since := 0
var gone := 0.0                             # how far he is from his place
var yaw0 := 0.0

static func over(v: CharView, turns_: bool, r: Rect2, side := 0) -> HeroPad:
	var p := HeroPad.new(); p.view = v; p.turns = turns_; p.position = r.position; p.size = r.size; p.home = v.position.x; p.gone = COMES * side; p.mouse_filter = MOUSE_FILTER_STOP; p.focus_mode = FOCUS_NONE; p._place(); return p
func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed: from = e.position; since = Time.get_ticks_msec(); yaw0 = view.yaw
		elif from != Vector2.INF: _let_go(e.position - from)
	elif e is InputEventMouseMotion and from != Vector2.INF:
		if turns: view.yaw = yaw0 + (e.position.x - from.x) * TURN
		else: gone = (e.position.x - from.x) * 0.7; _place()
func _let_go(d: Vector2) -> void:
	from = Vector2.INF; var ms := Time.get_ticks_msec() - since
	if turns: return
	if absf(d.x) > absf(d.y) and (absf(d.x) > FAR or absf(d.x) > FLICK and ms < QUICK): swiped.emit(-int(signf(d.x)))
	elif d.length() < 14.0 and ms < 400: tapped.emit()
func _process(dt: float) -> void:
	if from != Vector2.INF or turns or gone == 0.0: return
	gone = lerpf(gone, 0.0, 1.0 - exp(-dt * 13.0)); if absf(gone) < 0.5: gone = 0.0
	_place()
func _place() -> void:
	if turns or not is_instance_valid(view): return
	view.position.x = home + gone; view.modulate.a = 1.0 - 0.75 * clampf(absf(gone) / COMES, 0.0, 1.0)
