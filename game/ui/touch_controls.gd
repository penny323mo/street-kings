class_name TouchControls
extends Control
## Floating stick on the left 27.5 %, action buttons on the right 27.5 %; the middle is never captured (docs/09 §1).
const NAMES := ["shoot", "pass", "skill", "sprint", "call", "ult", "pop"]
const NONE := -(1 << 40)                   # no finger. Not -1: Safari on an iPhone numbers fingers with any 32-bit value, negative ones too
var stick_id := NONE
var stick_o := Vector2.ZERO
var stick_v := Vector2.ZERO
var held := {}                             # finger -> {"b": name, "o": start, "ball": pressed with the ball and not lost since}
var size_k := 1.0
var alpha := 0.55
var flip := false
var mode := "off":                         # ball = attacking with the ball, coming = it is on its way to me, mate, def, loose: decides the labels
	set(v):
		if v == mode: return
		var on_time := mode == "coming" and v == "ball"; mode = v; pass_pulse = 0                  # a button means something else now: what was pressed before belongs to the old meaning
		if on_time: return          # SHOOT and SKILL meant the same already (CR-144); a held CALL was never a pass
		for f in held: held[f].ball = false
var flash := {}
var pass_kind := 0
var pass_pulse := 0
var court := false                         # the free practice court: PASS asks the partner for the ball, there are no screens
var pick := false                          # a team-mate sets a screen for me: two buttons say what he does next
var solo := false                          # nobody to pass to or to call: those buttons are not there
var fetch := false                         # he walks to a ball that lies there: only running makes sense (CR-099)
var bare := false                          # a shooting contest: only SHOOT and SPRINT (CR-066)
var lesson := false                        # the training (CR-215): the light is on what the step asks for, not on what would be best in a match
var ask := {}                              # see Coach.ask
func asked() -> String: var l: Array = ask.get("on", []).filter(func(k: String) -> bool: return k != "stick"); return "" if l.is_empty() else l[0]
## In the training the others step back while one is asked for. They still work.
func back(k: String) -> float: var l: Array = ask.get("on", []); return 1.0 if l.is_empty() or k in l or not lesson else 0.36
## Was this pressed as a man with the ball presses it? While it is on its way SHOOT and SKILL count, the third button still calls for it.
func _as_mine(b: String) -> bool: return mode == "ball" or mode == "coming" and b != "pass"
## The word on a button now, "" = the button is not there.
func label(k: String) -> String:
	if bare: return k if k in ["shoot", "sprint"] else ""
	if k == "pop": return "pop" if pick and mode == "ball" else ""
	if k == "call" and pick and mode == "ball": return "roll"
	if fetch and k != "sprint": return ""
	if solo and (k == "call" or k == "pass" and mode in ["ball", "mate"] or mode == "loose" and k in ["pass", "skill"]): return ""          # nor anybody to tip it away from or to hold off
	if court and k == "call": return ""
	if court and k == "pass" and mode == "loose": return "call"
	return LABEL[mode if LABEL.has(mode) else "ball"][NAMES.find(k)]
var fresh := {}                            # pressed since the last tick: a tap shorter than a frame still counts

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE; _fit(); get_viewport().size_changed.connect(_fit)
func _fit() -> void: size = get_viewport_rect().size

func unit() -> float:                      # canvas units per 1 % of the shorter side; on a squarer screen (folding phone, tablet) buttons keep the size a thumb needs instead of growing over the court
	var v := get_viewport_rect().size; return minf(v.y, v.x * 0.46) / 100.0 * size_k
func spots() -> Dictionary:
	var s := Kit.safe(self); var u := unit(); var e := s.end
	var d := {"shoot": [Vector2(e.x - 11.5 * u, e.y - 16 * u), 10.5 * u], "pass": [Vector2(e.x - 29.6 * u, e.y - 11 * u), 8.0 * u], "skill": [Vector2(e.x - 27 * u, e.y - 30 * u), 8.0 * u], "sprint": [Vector2(e.x - 9.5 * u, e.y - 37 * u), 7.6 * u], "call": [Vector2(e.x - 24 * u, e.y - 47 * u), 5.8 * u], "ult": [Vector2(e.x - 9.5 * u, e.y - 53 * u), 6.8 * u], "pop": [Vector2(e.x - 38.5 * u, e.y - 42 * u), 5.8 * u]}
	if label("pop") == "": d.erase("pop")
	if flip: for k in d: d[k][0].x = get_viewport_rect().size.x - d[k][0].x
	return d

## Everything a finger needs, as [centre, radius]: nothing may be written there.
func taken() -> Array: var u := unit(); return spots().values() + [[stick_o if steering() else rest(), 10.5 * u]]
func rest() -> Vector2: var u := unit(); var w := get_viewport_rect().size; return Vector2((w.x - 20 * u) if flip else Kit.safe(self).position.x + 17 * u, w.y - 22 * u)
func _input(e: InputEvent) -> void:
	if not is_visible_in_tree(): return
	if e is InputEventScreenTouch:
		var p: Vector2 = e.position; var w := get_viewport_rect().size
		if e.pressed:
			var x := w.x - p.x if flip else p.x
			if x < w.x * 0.32 and p.y > w.y * 0.28 and not steering(): stick_id = e.index; stick_o = p; stick_v = Vector2.ZERO; return
			var best := ""; var bd := 1e9
			var s := spots()
			for k: String in s:
				if (solo or court or bare or k == "pop") and label(k) == "": continue
				var d: float = p.distance_to(s[k][0]) / s[k][1]
				if d < 1.35 and d < bd: bd = d; best = k
			if best != "":
				held[e.index] = {"b": best, "o": p, "used": false, "ball": _as_mine(best), "age": 0}; flash[best] = 1.0; fresh[best] = true
				if best == "pass": pass_pulse = 0
		else:
			if e.index == stick_id: stick_id = NONE; stick_v = Vector2.ZERO
			if held.has(e.index):
				var h: Dictionary = held[e.index]; var d: Vector2 = p - h.o
				if h.b == "pass" and h.ball: pass_kind = 1 if d.y < -5.0 * unit() else (2 if d.y > 5.0 * unit() else 0); pass_pulse = 2
				if h.b == "shoot": owner_input.shoot_up_us = owner_input.event_us(); owner_input.fake = h.ball and d.y > 5.0 * unit()
				if h.b == "skill" and not h.used and h.ball: owner_input._tap_skill()
				held.erase(e.index)
	elif e is InputEventScreenDrag:
		if e.index == stick_id:
			var r := 9.0 * unit(); var d: Vector2 = e.position - stick_o
			if d.length() > r * 1.25: stick_o += d - d.normalized() * r * 1.25; d = e.position - stick_o      # the base follows the thumb
			stick_v = d / r
		elif held.has(e.index) and held[e.index].b == "skill" and not held[e.index].used and held[e.index].ball:
			var d: Vector2 = e.position - held[e.index].o
			if d.length() > 4.2 * unit(): held[e.index].used = true; owner_input._flick(d)
		elif held.has(e.index) and held[e.index].b == "sprint":              # the thumb rolls from SPRINT onto another button without leaving the glass
			var s := spots()
			for k: String in ["shoot", "pass", "skill"]:
				if not ((solo or court or bare) and label(k) == "") and e.position.distance_to(s[k][0]) < s[k][1] * 0.9: held[e.index] = {"b": k, "o": e.position, "used": k == "skill", "ball": _as_mine(k), "age": 0}; if k == "skill" and _as_mine(k): owner_input._flick(stick_v)
				if held[e.index].b == k: flash[k] = 1.0; fresh[k] = true; break
var owner_input: PlayerInput

func steering() -> bool: return stick_id != NONE
func on(b: String) -> bool:
	for k in held: if held[k].b == b: return true
	return false

func fill(it: Intent, m: Vector2, inp: PlayerInput) -> Vector2:
	owner_input = inp
	if steering() and stick_v.length() > 0.10: m = stick_v * minf(1.0, stick_v.length() / 0.80) / stick_v.length()
	it.shoot = it.shoot or on("shoot") or fresh.has("shoot"); it.sprint = it.sprint or on("sprint"); it.call_screen = it.call_screen or on("call") and not pick
	if pick: it.screen_go = 1 if fresh.has("call") else (2 if fresh.has("pop") else it.screen_go)
	if not _as_mine("skill"): it.guard = it.guard or on("skill")
	it.ult = it.ult or on("ult") or fresh.has("ult")
	for f in held:                                        # a held SKILL does not wait for the finger to leave: after 5 ticks without a swipe it is a tap
		var h: Dictionary = held[f]; h.age = h.get("age", 0) + 1
		if h.b == "skill" and h.ball and not h.used and h.age >= 5: h.used = true; inp._tap_skill()
	if mode == "ball":
		if pass_pulse > 0: it.pass_ball = true; it.pass_kind = pass_kind; pass_pulse -= 1
	elif on("pass") or fresh.has("pass"): it.pass_ball = true
	fresh.clear()
	return m

func _notification(w: int) -> void:
	if w in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_WINDOW_FOCUS_OUT, NOTIFICATION_VISIBILITY_CHANGED]: let_go()
func let_go() -> void: held.clear(); fresh.clear(); stick_id = NONE; stick_v = Vector2.ZERO; pass_pulse = 0
func _process(dt: float) -> void:
	for k in flash: flash[k] = maxf(0.0, flash[k] - dt * 4.0)
	look.step(dt, NAMES, mode); look.turn(dt, arts)
	queue_redraw()

var behind := {}                           # button -> 0..1: somebody stands behind it, so one looks through it (CR-042)
func see(cam: Camera3D, chars: Array, dt: float) -> void:
	var s := spots(); var hit := {}
	for c: Node3D in chars:
		if not c.visible or cam.is_position_behind(c.position): continue
		for h: float in [0.15, 0.5, 0.9]:
			var q := cam.unproject_position(c.position + Vector3.UP * c.get("height") * h)
			for k: String in s: if q.distance_squared_to(s[k][0]) < s[k][1] * s[k][1] * 1.2: hit[k] = true
	for k: String in s: behind[k] = move_toward(behind.get(k, 0.0), 1.0 if hit.has(k) else 0.0, dt * (6.0 if hit.has(k) else 3.0))
func _veil(k: String) -> float: return 1.0 - 0.72 * smoothstep(0.0, 1.0, behind.get(k, 0.0))
var quiet := false                         # nothing drawn while the picture holds for a signature move; fingers still count
var finish := "shot"                       # what SHOOT does right now (Moves.finish_kind), or "clutch" in the air
var oop := false                          # PASS is a high one to a man on his way up to the ring
var put := false                          # the jump would end in a tip-in: press again
var euro := false                          # SKILL is a euro step right now
var energy := 0.0                          # 0..1
var ult_side := "off"                      # when it can be used: with the ball, in defence, or both
var ult_left := 0.0                        # 0..1 of the running signature move
var arts := {}                             # button -> skill that this press would be (Arts.now)
var carry: Array = []                      # [skill, how far it has rested] of everything he has with him
const LOW := Color("2b3550")                # the buttons that are neither shot nor pass
var look := TouchLook.new()
const FINISH := {"shot": "shoot", "layup": "layup", "dunk": "dunk", "clutch": "clutch", "step": "step"}
const LABEL := {"ball": ["shoot", "pass", "skill", "sprint", "screen", "ult"], "coming": ["shoot", "call", "skill", "sprint", "", "ult"], "mate": ["", "call", "set", "sprint", "", "ult"], "def": ["block", "steal", "guard", "sprint", "", "ult"], "loose": ["board", "tip", "box", "sprint", "", "ult"]}      # touch.* in text.gd
func _draw() -> void:
	if quiet: return
	var u := unit(); var s := spots(); var w := get_viewport_rect().size
	var o := stick_o if steering() else rest()
	var a := alpha * (1.0 if steering() else 0.6) * back("stick"); var now := Time.get_ticks_msec() * 0.001
	Kit.hold()
	Ink.disc(self, o, 9.5 * u, Color(Kit.INK, a * 0.5)); Ink.ring(self, o, 9.5 * u, 0.4 * u, Color(Kit.MIST, a))
	Ink.disc(self, o + stick_v.limit_length(1.0) * 6.0 * u, 4.6 * u, Color(Kit.MIST, a * 1.1))
	if "stick" in ask.get("on", []) and not steering(): TouchLook.show_stick(self, u, o, ask.get("to", Vector2.ZERO), now)
	for k: String in NAMES:
		var t := label(k)
		if t == "": continue
		if t == "shoot": t = FINISH[finish]
		elif t == "skill" and euro: t = "euro"
		elif t == "pass" and oop: t = "oop"
		elif t == "board" and put: t = "put"
		if k == "ult": TouchLook.ult(self, u, s[k][0], s[k][1], Tx.s("touch.ult"), energy, ult_left, on("ult"), mode in ["ball", "coming"] and ult_side != "def" or mode == "def" and ult_side != "off", alpha * back(k), _veil("ult")); if k == asked() and not on(k): TouchLook.show_press(self, u, s[k][0], s[k][1], ask.how, now, ask.get("sec", 0.5))
		if k == "ult": continue
		var c: Vector2 = s[k][0]; var r: float = s[k][1]; var p := on(k) or owner_input != null and owner_input.waits(k); var col := (Kit.RED if t in ["dunk", "clutch"] else Kit.ORANGE) if k == "shoot" else (Kit.GOLD.darkened(0.2) if t == "oop" else Kit.TEAL if k == "pass" else LOW)
		var q := look.gold(k)
		if q[1] > 0.35: TouchLook.art(self, u, c, r, q[0], Tx.s("art." + q[0]), q[1], p, alpha, _veil(k))
		else: TouchLook.button(self, u, c, r, t, Tx.s("touch." + t), col, look.lit(k), p, alpha * back(k), _veil(k))
		if k == asked() and not on(k): TouchLook.show_press(self, u, c, r, ask.how, now, ask.get("sec", 0.5))
		if flash.get(k, 0.0) > 0.0: Ink.ring(self, c, r + (1.0 - flash[k]) * 4.0 * u, 0.5 * u, Color(Kit.GOLD, flash[k]))
	look.carried(self, u, s, carry, Arts.ALL, Arts.DEFENCE, mode in ["def", "loose"], flip, alpha); Kit.flush(self)
