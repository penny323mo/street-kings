class_name PlayerInput
extends Node
## Keyboard, gamepad and touch merged into one Intent. Screen up is always toward the hoop.
const KEYS := {"up": [KEY_W], "down": [KEY_S], "left": [KEY_A], "right": [KEY_D], "shoot": [KEY_SPACE], "pass": [KEY_J], "lob": [KEY_U], "bounce": [KEY_M], "sprint": [KEY_SHIFT], "guard": [KEY_K], "call": [KEY_L], "k_up": [KEY_UP], "k_down": [KEY_DOWN], "k_left": [KEY_LEFT], "k_right": [KEY_RIGHT]}
static var binds: Dictionary = KEYS.duplicate(true)
const FIXED: Array[int] = [KEY_ESCAPE, KEY_ENTER, KEY_KP_ENTER]     # used by the menus
## Saved bindings are {action: keycode}; anything unknown or doubled falls back to the defaults.
static func load_binds(saved: Dictionary) -> void:
	binds = KEYS.duplicate(true); var seen := {}
	for a: String in saved:
		var v: Variant = saved[a]
		if binds.has(a) and (v is float or v is int) and int(v) > 0 and not int(v) in FIXED: binds[a] = [int(v)]
	for a: String in binds:
		if seen.has(binds[a][0]): binds = KEYS.duplicate(true); return
		seen[binds[a][0]] = a
## Gives the key to one action; the action that had it takes the old key, so nothing is ever left without a key.
static func rebind(a: String, code: int) -> bool:
	if not binds.has(a) or code <= 0 or code in FIXED: return false
	var old: int = binds[a][0]
	for o: String in binds: if binds[o][0] == code: binds[o] = [old]
	binds[a] = [code]; return true
static func saved_binds() -> Dictionary:
	var d := {}
	for a: String in binds: if binds[a] != KEYS[a]: d[a] = binds[a][0]
	return d
var touch: TouchControls
var enabled := true
var device := "keys"                       # keys, pad, touch
var shoot_up_us := 0
var shoot_was := false
var clock: Callable                        # tests: a clock in microseconds
var offs := PackedInt64Array()             # wall time minus tick time of the last ticks
var tick_n := 0
const TICK_US := 1000000.0 / 60.0
func now_us() -> int: return clock.call() if clock.is_valid() else Time.get_ticks_usec()
## When the input really happened: browsers stamp every event, elsewhere it is the moment it reached the game.
var release_age: Callable                  # milliseconds since the browser saw the last key or finger go up; only on the web, or set by a test
func _init() -> void:
	if OS.has_feature("web"): release_age = func() -> float: return float(JavaScriptBridge.eval("performance.now() - (window.__rel || performance.now())"))
func event_us() -> int: return now_us() - int(clampf(release_age.call(), 0.0, 80.0) * 1000.0) if release_age.is_valid() else now_us()
## Wall time at which the current tick belongs. A slow screen runs several ticks at once, so the time of the call is not the time of the tick.
## The engine catches up at most eight ticks (133 ms); after a longer gap the old times mean nothing.
const GAP_US := 150000
func reset_clock() -> void: offs.clear(); shoot_up_us = 0       # after a pause
func _tick_us() -> float:
	tick_n += 1; var off := now_us() - int(tick_n * TICK_US); var lo := off
	for x in offs: lo = mini(lo, x)
	if off - lo > GAP_US: offs.clear(); lo = off
	offs.append(off); if offs.size() > 40: offs.remove_at(0)
	return lo + tick_n * TICK_US
var skill_q := 0
var offset_ms := 0.0                       # calibration from the settings screen
var side_hint := 1.0                       # ball hand of the controlled player, set by the match
var pad_flick := Vector2.ZERO
var assist := false                        # one press shoots: the game lets go at a decent moment, never the perfect one
var me: PlayerSim                          # the controlled player, read only
var latch := 0
var raw_was := false

func down(a: String) -> bool:
	for k: int in binds[a]: if Input.is_physical_key_pressed(k): return true
	return false

func _input(e: InputEvent) -> void:
	if e is InputEventKey:
		if e.echo: return
		device = "keys"
		if e.pressed:
			for a: String in ["k_up", "k_down", "k_left", "k_right"]: if e.physical_keycode in binds[a]: _flick({"k_up": Vector2(0, -1), "k_down": Vector2(0, 1), "k_left": Vector2(-1, 0), "k_right": Vector2(1, 0)}[a])
		elif e.physical_keycode in binds.shoot: shoot_up_us = event_us()
	elif e is InputEventJoypadButton:
		device = "pad"
		if e.button_index == JOY_BUTTON_X and not e.pressed: shoot_up_us = now_us()          # the browser stamps no gamepad events
	elif e is InputEventJoypadMotion and absf(e.axis_value) > 0.4: device = "pad"
	elif e is InputEventScreenTouch or e is InputEventScreenDrag: device = "touch"

## up = hesitation, down = step-back, toward the empty hand = crossover, toward the ball hand = spin; held behind the back with GUARD
func _flick(v: Vector2) -> void:
	if absf(v.y) > absf(v.x): skill_q = Intent.Skill.HESI if v.y < 0 else Intent.Skill.STEPBACK
	elif v.x * side_hint < 0.0: skill_q = Intent.Skill.BEHIND if down("guard") or Input.is_joy_button_pressed(0, JOY_BUTTON_LEFT_SHOULDER) else Intent.Skill.CROSS
	else: skill_q = Intent.Skill.SPIN

func fill(it: Intent) -> void:
	var here := _tick_us()
	if not enabled: return
	var m := Vector2(float(down("right")) - float(down("left")), float(down("down")) - float(down("up")))
	var j := Vector2(Input.get_joy_axis(0, JOY_AXIS_LEFT_X), Input.get_joy_axis(0, JOY_AXIS_LEFT_Y))
	if j.length() > 0.18: m = j * clampf((j.length() - 0.18) / 0.72, 0.0, 1.0) / j.length()
	var r := Vector2(Input.get_joy_axis(0, JOY_AXIS_RIGHT_X), Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y))
	if r.length() > 0.7 and pad_flick.length() < 0.4: _flick(r)
	pad_flick = r
	it.sprint = down("sprint") or Input.get_joy_axis(0, JOY_AXIS_TRIGGER_RIGHT) > 0.4
	it.guard = down("guard") or Input.get_joy_axis(0, JOY_AXIS_TRIGGER_LEFT) > 0.4
	it.shoot = down("shoot") or Input.is_joy_button_pressed(0, JOY_BUTTON_X)
	it.call_screen = down("call") or Input.is_joy_button_pressed(0, JOY_BUTTON_Y)
	var a := Input.is_joy_button_pressed(0, JOY_BUTTON_A)
	if down("lob") or a and Input.is_joy_button_pressed(0, JOY_BUTTON_LEFT_SHOULDER): it.pass_ball = true; it.pass_kind = 1
	elif down("bounce") or a and Input.is_joy_button_pressed(0, JOY_BUTTON_RIGHT_SHOULDER): it.pass_ball = true; it.pass_kind = 2
	elif down("pass") or a: it.pass_ball = true
	if touch != null and touch.visible: m = touch.fill(it, m, self)
	it.move = m.limit_length(1.0)
	if skill_q: it.skill = skill_q; skill_q = 0
	if assist and me != null:
		if it.shoot and not raw_was: latch = 1
		raw_was = it.shoot
		if latch > 0:
			latch += 1; it.shoot = true; var waiting: bool = me.info.get("wait", false)
			if me.act == PlayerSim.Act.SHOT and not waiting:
				if me.t + 1 >= Moves.ideal(me) + 3: latch = 0; it.shoot = false; shoot_was = false; it.sub_ms = 0.0
			elif latch > (45 if waiting else 14): latch = 0; it.shoot = raw_was
	elif shoot_was and not it.shoot and shoot_up_us > 0:
		it.sub_ms = clampf((shoot_up_us - here) / 1000.0, -70.0, 20.0) - offset_ms
	shoot_was = it.shoot
