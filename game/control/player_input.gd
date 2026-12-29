class_name PlayerInput
extends Node
## Keyboard, gamepad and touch merged into one Intent. Screen up is always toward the hoop.
const KEYS := {"up": [KEY_W], "down": [KEY_S], "left": [KEY_A], "right": [KEY_D], "shoot": [KEY_SPACE], "pass": [KEY_J], "lob": [KEY_U], "bounce": [KEY_M], "sprint": [KEY_SHIFT], "guard": [KEY_K], "call": [KEY_L], "pop": [KEY_H], "skill": [KEY_I], "ult": [KEY_O], "k_up": [KEY_UP], "k_down": [KEY_DOWN], "k_left": [KEY_LEFT], "k_right": [KEY_RIGHT]}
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
var ball_dir := Vector2.RIGHT               # from the body to the ball hand, on the floor; set by the match
var side_hint := 1.0                       # ball hand of the controlled player, set by the match
var pad_flick := Vector2.ZERO
var assist := false                        # one press shoots: the game lets go at a decent moment, never the perfect one
var me: PlayerSim                          # the controlled player, read only
var man: PlayerSim                         # the opponent the controlled player defends right now, null when he does not defend
var sim: MatchSim                          # read only
var chasing := false                       # he has been passed and runs back in front of his man (CR-234)
var land := Vector2.ZERO                   # where a ball off the ring will come down, as everybody on the court guesses it
var going := 0                             # ticks he still goes for the board by himself, after a press of BOARD (CR-237)
var hunt := ""; var hunt_t := 0; var spent := false; var shoot_raw := false; var pass_raw := false
var on_ball := false                       # that man has the ball
var sliding := false                       # the body follows him by itself at this moment
var seen: Array = []                       # his last positions and speeds, oldest first
const NEAR_MAN := 3.2; const HELP_ := 0.6
const SEE := 11                            # ticks from what he does to what the slide answers: no better than a good pair of eyes
var latch := 0
var pick := false                          # a team-mate is setting a screen for me: the call button says ROLL, a second one POP
var call_was := false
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
			if e.physical_keycode in binds.skill: _tap_skill()
		elif e.physical_keycode in binds.shoot: shoot_up_us = event_us()
	elif e is InputEventJoypadButton:
		device = "pad"
		if e.button_index == JOY_BUTTON_B and e.pressed: _tap_skill()
		if e.button_index == JOY_BUTTON_X and not e.pressed: shoot_up_us = now_us()          # the browser stamps no gamepad events
	elif e is InputEventJoypadMotion and absf(e.axis_value) > 0.4: device = "pad"
	elif e is InputEventScreenTouch or e is InputEventScreenDrag: device = "touch"

## A dribble move by direction, seen from the player to the basket (CR-020 §2): none = hand changes on the spot, forward = hop, back = step-back,
## toward the empty hand = crossover (behind the back at full speed), toward the ball hand = in and out (spin at full speed).
func _flick(v: Vector2) -> void:
	if v.length() < 0.3: skill_q = Intent.Skill.COMBO; return
	var u := (-me.pos).normalized() if me != null and me.pos.length() > 1.5 else Vector2(0, -1); var r := Vector2(-u.y, u.x); var f := v.dot(u); var s := v.dot(r)
	if absf(f) >= absf(s):
		skill_q = Intent.Skill.STEPBACK if f < 0.0 else (Intent.Skill.HESI if down("guard") else Intent.Skill.HOP); return
	var hand := signf(ball_dir.dot(r)) if absf(ball_dir.dot(r)) > 0.15 else side_hint; var fast := me != null and me.intent.sprint and me.vel.length() > 2.5 or down("guard") or Input.is_joy_button_pressed(0, JOY_BUTTON_LEFT_SHOULDER)
	if s * hand < 0.0: skill_q = Intent.Skill.BEHIND if fast else Intent.Skill.CROSS
	else: skill_q = Intent.Skill.SPIN if fast else Intent.Skill.INOUT
## One tap of the button: the stick says which move.
func _tap_skill() -> void:
	var m := Vector2(float(down("right")) - float(down("left")), float(down("down")) - float(down("up"))); var j := Vector2(Input.get_joy_axis(0, JOY_AXIS_LEFT_X), Input.get_joy_axis(0, JOY_AXIS_LEFT_Y))
	if j.length() > 0.3: m = j
	if touch != null and touch.visible and touch.steering(): m = touch.stick_v
	_flick(m)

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
	it.ult = down("ult") or Input.is_joy_button_pressed(0, JOY_BUTTON_DPAD_UP)
	var call := down("call") or Input.is_joy_button_pressed(0, JOY_BUTTON_Y)
	if pick: it.screen_go = 1 if call and not call_was else (2 if down("pop") or Input.is_joy_button_pressed(0, JOY_BUTTON_DPAD_DOWN) else 0)
	else: it.call_screen = call
	call_was = call
	var a := Input.is_joy_button_pressed(0, JOY_BUTTON_A)
	if down("lob") or a and Input.is_joy_button_pressed(0, JOY_BUTTON_LEFT_SHOULDER): it.pass_ball = true; it.pass_kind = 1
	elif down("bounce") or a and Input.is_joy_button_pressed(0, JOY_BUTTON_RIGHT_SHOULDER): it.pass_ball = true; it.pass_kind = 2
	elif down("pass") or a: it.pass_ball = true
	if touch != null and touch.visible: m = touch.fill(it, m, self)
	_watch()
	sliding = it.guard and m.length() < 0.15 and man != null; var go := _slide() if it.guard and man != null and me != null else Vector2.ZERO
	if sliding: m = go
	elif go != Vector2.ZERO and not it.sprint and me.pos.distance_to(man.pos) < NEAR_MAN: m = m.lerp(go, (HELP_ + 0.25 * _ease()) * (0.5 + 0.5 * m.normalized().dot(go.normalized())))          # with him the slide helps, against him the thumb decides (CR-222)
	if hunt == "shoot" and man != null and me != null and not it.guard:          # BLOCK is waiting for its moment: meanwhile he closes in on the man, unless the thumb pulls him away (CR-237)
		var close := _slide(); if m.length() < 0.15 or m.dot(close) > 0.0: m = close
	if chasing and go != Vector2.ZERO and m.dot(go) > 0.0 and me.act == PlayerSim.Act.NONE: it.guard = false; it.sprint = me.stamina > 10.0          # nobody catches a man with short side steps (CR-234)
	m = _board(it, m)
	it.move = m.limit_length(1.0)
	if skill_q: it.skill = skill_q; skill_q = 0
	_keep(it)
	_auto(it, here)
	_hunt(it)

# ---------------------------------------------------------------- GUARD held with the stick left alone (CR-029 A6)
func _watch() -> void:
	if man == null or me == null: seen.clear(); chasing = false; return
	if not seen.is_empty() and seen[-1][2] != man.id: seen.clear()
	seen.append([man.pos, man.vel, man.id])
	while seen.size() > SEE: seen.pop_front()
## He slides with his man by himself, between him and the basket: at his own speed, without a sprint, and late by what a man needs to see. Any push of the stick takes over at once.
func _slide() -> Vector2:
	if seen.is_empty(): return Vector2.ZERO
	var late: Array = seen[mini(roundi(5.0 * _ease()), seen.size() - 1)]          # and a little sooner with help
	var at: Vector2 = late[0] + (late[1] as Vector2) * 0.14; var far := at.length(); var gap := clampf(far * 0.20, 0.9, 1.9)
	if on_ball: gap = HoopEase.TIGHT if HoopEase.shoots(man) else HoopEase.gap(man, far)
	var spot := at * (1.0 - minf(gap / maxf(far, 0.1), 0.55)); if on_ball: spot = HoopEase.wait_in(sim, at, spot)
	chasing = HoopEase.run(at, late[1], me, spot, chasing)
	if chasing and (not on_ball or sim == null or sim.cleared): spot = HoopEase.cut(at, late[1], me.pos, spot)
	return HoopEase.push(me, spot, chasing and HoopEase.passed(at, me.pos))
## A ball off the ring (CR-237). BOARD pressed once: he runs to where it will fall and jumps when he can reach it, not at once. GUARD held: he goes there too and seals the nearest man off. The stick pushed more or less that way bends towards it; pushed away from it, it is the thumb that decides.
const GO := 100; const BEND := 0.75
func _board(it: Intent, m: Vector2) -> Vector2:
	if sim == null or me == null or me.act == PlayerSim.Act.REBOUND or not HoopEase.missed(sim): going = 0; return m
	var press := it.shoot and not shoot_raw; going = GO if press else maxi(going - 1, 0)
	var at := HoopEase.board_at(sim, land); if it.guard and not press and going == 0: at = HoopEase.seal(sim, me, at)
	var way := at - me.pos; var dir := way.normalized(); var along := m.normalized().dot(dir)
	if m.length() > 0.5 and along < -0.35: going = 0; return m
	if going > 0 or it.guard and m.length() < 0.15:
		it.sprint = it.sprint or way.length() > 1.2 and me.stamina > 8.0; it.guard = it.guard and way.length() < 0.8 and not HoopEase.low(sim); return HoopEase.push(me, at, way.length() > 1.4)
	return m if m.length() < 0.15 or along < 0.2 or way.length() < 0.15 else m.lerp(dir * minf(m.length(), HoopEase.push(me, at, way.length() > 1.0).length()), BEND)
func _ease() -> float: return sim.ease if sim != null else 0.0
## BLOCK and STEAL pressed a little early wait for the moment: a jump when he shoots, a hand when the ball is on its way to the floor. A press that finds no moment is not wasted on a jump at nothing (CR-234).
func _hunt(it: Intent) -> void:
	var shoot := it.shoot and not shoot_raw; var grab := it.pass_ball and not pass_raw; shoot_raw = it.shoot; pass_raw = it.pass_ball
	if spent:
		if shoot_raw or pass_raw: it.shoot = false; it.pass_ball = false; return          # the finger that is still down has done its work
		spent = false
	if going > 0:          # the jump waits for the ball; the finger may stay down, that is a tip-in
		it.shoot = HoopEase.leap(sim, me); going = 0 if it.shoot else going; hunt = ""; return
	if _ease() <= 0.0 or man == null or me == null or not on_ball: hunt = ""; return
	if (shoot or grab) and me.act == PlayerSim.Act.NONE and me.pos.distance_to(man.pos) < HoopEase.NEAR: hunt = "shoot" if shoot else "pass"; hunt_t = HoopEase.patience(_ease())
	if hunt == "": return
	it.shoot = false; it.pass_ball = false; hunt_t -= 1
	if HoopEase.shoots(man) if hunt == "shoot" else HoopEase.loose(sim, me):
		if hunt == "shoot": it.shoot = true
		else: it.pass_ball = true
		hunt = ""; spent = true
	elif hunt_t <= 0: hunt = ""; spent = true

# ---------------------------------------------------------------- presses that would otherwise be lost
const KEEP := PlayerSim.DRIBBLES + [PlayerSim.Act.CATCH, PlayerSim.Act.PUMP]
var has_ball := false                      # set by the match
var coming := false                        # a pass is on its way to him: SHOOT and SKILL wait for it (CR-144)
var later := {}                            # the last press made while a dribble move, a catch or a fake was still going on
var btn_was := false
var pass_was := false
var skill_was := 0
var mute := false                          # the button is still down from a press that has done its work
var fake := false                          # a tap on SHOOT, or a swipe down on it: let go at once, a pump fake
const TAP := Moves.JUMP_T - 1              # ticks: a thumb that leaves SHOOT by then has tapped, the same line as in the simulation. The length of the press decides between a fake and a shot (CR-068)
var press_t := 0                           # ticks the button was held, of the last press
## Is the body busy for longer than the simulation remembers a press?
func _occupied() -> bool: return me.act in KEEP and not Moves.move_done(me, 1.0 if later.get("k", "shoot") == "skill" else 0.6) and (me.info.get("wait", false) or me.act_len - me.t > Moves.BUFFER - 2)
func waits(b: String) -> bool: return later.get("k", "") == b or b == "shoot" and latch > 0
func drop() -> void: later = {}; latch = 0; mute = false; fake = false; skill_q = 0; shoot_was = false; btn_was = false; pass_was = false; skill_was = 0
func _keep(it: Intent) -> void:
	var press := it.shoot and not btn_was; btn_was = it.shoot; press_t = (1 if press else press_t + 1) if it.shoot else press_t
	var pass_press := it.pass_ball and not pass_was; pass_was = it.pass_ball; var skill := it.skill if it.skill != skill_was else 0; skill_was = it.skill
	if me != null and coming and not has_ball:
		if press: later = {"k": "shoot", "ahead": true}
		elif skill: later = {"k": "skill", "skill": skill, "ahead": true}
		elif later.get("k", "") == "shoot" and not it.shoot and not assist and device != "touch": later = {}
		it.shoot = false; it.skill = 0; return
	if me == null or not has_ball:
		if later.has("ahead") and it.shoot: mute = true          # it was taken from him: the finger that is still down does not make him jump
		later = {}; return
	if _occupied():
		if press: later = {"k": "shoot"}
		elif pass_press: later = {"k": "pass", "kind": it.pass_kind}
		elif skill: later = {"k": "skill", "skill": skill}
		if later.is_empty(): return
		if later.k == "shoot" and not it.shoot and not assist and device != "touch": later = {}      # with keys, letting go takes the shot back
		it.shoot = false; it.pass_ball = false; it.skill = 0
	elif press or pass_press or skill: later = {}                          # a new press beats the one that waited
	elif not later.is_empty():
		match later.k:
			"shoot":
				if not it.shoot: latch = 1; fake = press_t <= TAP and not assist and not later.has("ahead")          # without the ball there was nothing to fake with
				it.shoot = true; raw_was = true
				if assist: latch = 1
			"pass": it.pass_ball = true; it.pass_kind = later.kind
			"skill": it.skill = later.skill
		later = {}
## The shot has been asked for but could still be taken back or turn into a fake.
func _winding() -> bool: return me.act == PlayerSim.Act.STEPBACK and me.info.get("then", false) or me.act == PlayerSim.Act.SHOT and (me.info.get("wait", false) or me.t < Moves.JUMP_T) or me.buffer.get("k", "") == "shoot"
## Shot assist: the button is held for the player and let go at a decent moment, never the perfect one. On the screen this also completes a press that was held but ended while he was still picking the ball up; a tap becomes a fake (CR-068).
func _auto(it: Intent, here: float) -> void:
	var raw := it.shoot; var done := false
	if mute:
		if raw: it.shoot = false
		else: mute = false
	elif me != null and (assist or device == "touch"):
		if assist and raw and not raw_was: latch = 1
		elif not assist and latch == 0 and has_ball and shoot_was and not raw and _winding(): latch = 1; fake = fake or press_t <= TAP
		raw_was = raw
		if latch > 0 and me.act in [PlayerSim.Act.LAYUP, PlayerSim.Act.DUNK]: latch = 0          # a finish needs no help, and the next press means something new
		if latch > 0:
			latch += 1; it.shoot = true; var waiting: bool = me.info.get("wait", false)
			if me.act == PlayerSim.Act.SHOT and not waiting:
				if fake and me.t >= 1 or me.t + 1 >= Moves.ideal(me) + 3: latch = 0; it.shoot = false; done = true; mute = raw; it.sub_ms = 0.0
			elif latch > (60 if waiting or me.info.get("then", false) else 14): latch = 0; it.shoot = raw
	if latch == 0: fake = false
	if not done and not assist and latch == 0 and shoot_was and not it.shoot and shoot_up_us > 0: it.sub_ms = clampf((shoot_up_us - here) / 1000.0, -70.0, 20.0) - offset_ms
	shoot_was = it.shoot
