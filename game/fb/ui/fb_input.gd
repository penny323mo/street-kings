class_name FbInput
extends Node
## Keys, pad and touch merged into one FbIntent. Screen up is the far side of the pitch, right is the goal my team shoots at. The keys are those of basketball (PlayerInput.binds), so what a player has changed there holds here too.
var touch: FbTouch
var device := "keys"
var sim: FbSim
var me := 0
var passes := false                          # an exercise in which nobody shoots
var drill := ""                              # the exercise, if it is one (CR-216)
var q := {}                                  # pressed since the last tick, keys and pad
func _input(e: InputEvent) -> void:
	if e is InputEventKey:
		device = "keys"
		if e.pressed and not e.echo: for a: String in ["shoot", "call", "skill", "pass", "lob", "bounce"]: if e.physical_keycode in PlayerInput.binds[a]: q[a] = true
	elif e is InputEventJoypadButton:
		device = "pad"
		if e.pressed: var a: String = {JOY_BUTTON_X: "shoot", JOY_BUTTON_Y: "call", JOY_BUTTON_B: "skill"}.get(e.button_index, ""); if a != "": q[a] = true
	elif e is InputEventJoypadMotion and absf(e.axis_value) > 0.4: device = "pad"
	elif e is InputEventScreenTouch or e is InputEventScreenDrag: device = "touch"
static func down(a: String) -> bool:
	for k: int in PlayerInput.binds[a]: if Input.is_physical_key_pressed(k): return true
	return false
static func pad(b: JoyButton) -> bool: return Input.is_joy_button_pressed(0, b)
func drop() -> void: q.clear(); if touch: touch.let_go()

## Who has the ball, seen from my man: ball, mate, def, loose. A pass on its way is still my side's.
static func role(s: FbSim, i: int) -> String:
	var t := s.players[i].team
	if not s.dead.is_empty(): return "ball" if s.dead.by == i else "mate" if s.dead.team == t else "def"          # a free kick or a penalty (CR-223)
	if s.phase in [FbSim.Phase.GOAL, FbSim.Phase.KICKOFF] and not s.free: return "def" if s.starts != t else ("ball" if (s._kicker().id if s.phase == FbSim.Phase.KICKOFF else s.first_of(t)) == i else "mate")          # what comes next, not who scored (CR-111)
	if s.owner == i: return "ball"
	if s.owner >= 0: return "mate" if s.players[s.owner].team == t else "def"
	return "loose" if s.players[i].pos.distance_to(FbPitch.flat(s.ball.pos)) < 3.0 else ("mate" if s.last_touch >= 0 and s.players[s.last_touch].team == t else "def")

## Which button is worth pressing now (CR-087 FS-05): lit, that is all. My side shoots at the goal at +x.
static func best(s: FbSim, i: int, passes_ := false) -> String:
	var p := s.players[i]; if not s.live() or p.out > 0 or p.act in [FbPlayer.Act.FALL, FbPlayer.Act.GETUP, FbPlayer.Act.STUMBLE]: return ""
	if not s.dead.is_empty(): return "" if s.dead.by != i or s.dead.kicked >= 0 else "shoot" if s.dead.k != "goal" and p.pos.distance_to(FbPitch.goal(p.team)) < 11.0 or s.dead.k == "pen" else "pass"
	var now := FbNow.best(s, p, passes_); if now != "": return now.trim_prefix("-")          # a signature move runs: the button that uses it or answers it (CR-127)
	now = _usual(s, i); return now if FbNow.agrees(s, p, now, passes_) else ""
static func _usual(s: FbSim, i: int) -> String:
	var p := s.players[i]; var goal := Vector2(FbPitch.HALF_L, 0.0) * (1.0 if p.team == 0 else -1.0); var far := p.pos.distance_to(goal); var o := s.nearest(p, 1 - p.team); var near := o.pos.distance_to(p.pos) if o != null else 99.0; var b := FbPitch.flat(s.ball.pos)
	match role(s, i):
		"ball":
			if p.charge > 0.0: return "shoot"
			var open := true          # nobody stands in the way of the shot
			for q in s.players: if q.team != p.team and q.out <= 0 and Geometry2D.get_closest_point_to_segment(q.pos, p.pos, goal).distance_to(q.pos) < 0.75: open = false; break
			if far < 9.0 and open or far < 4.5: return "shoot"
			if near < 1.6:
				for q in s.players:
					if q.team == p.team and q.id != i and q.out <= 0: var w := s.nearest(q, 1 - p.team); if w == null or w.pos.distance_to(q.pos) > 2.4: return "pass"
				return "skill"
			return ""
		"mate": return "pass" if near > 2.2 else ""
		"loose": return "shoot" if s.last_touch >= 0 and s.players[s.last_touch].team == p.team and far < 8.0 else "pass" if s.last_touch >= 0 and s.players[s.last_touch].team == p.team else "sprint"
		"def":
			if s.owner < 0: return "sprint"
			var d := p.pos.distance_to(b); return "shoot" if d < 1.3 else "skill" if d < 3.5 else ""
	return ""

const FLICK := 4.0                           # units of the screen
const FAKE := 7.0                            # further, so that a thumb that only slips a little still shoots (CR-075)
var faked := false                           # once for each time SHOOT is pressed
var last_pass := FbIntent.PassKind.GROUND
var swept := false                           # the press on PASS that became a sweep, until the thumb is up
func fill(it: FbIntent) -> void:
	var m := Vector2(float(down("right")) - float(down("left")), float(down("down")) - float(down("up"))); var j := Vector2(Input.get_joy_axis(0, JOY_AXIS_LEFT_X), Input.get_joy_axis(0, JOY_AXIS_LEFT_Y))
	if j.length() > 0.18: m = j * clampf((j.length() - 0.18) / 0.72, 0.0, 1.0) / j.length()
	var mode := role(sim, me); var def := mode == "def"; var T := touch != null and touch.visible; var A := pad(JOY_BUTTON_A)
	if T: touch.look.best = best(sim, me, passes) if drill == "" else FbDrill.best(drill, sim, me, passes)
	if T: touch.mode = mode; if touch.steering() and touch.stick_v.length() > 0.10: m = touch.stick_v * minf(1.0, touch.stick_v.length() / 0.80) / touch.stick_v.length()
	it.move = m.limit_length(1.0); if FbDead.pen(sim, sim.players[me]): var up := FbPitch.ahead(sim.players[me].team); it.move = Vector2(-it.move.y, it.move.x) * up          # the picture is from behind him: to the right is to the right (CR-223)
	it.sprint = down("sprint") or Input.get_joy_axis(0, JOY_AXIS_TRIGGER_RIGHT) > 0.4 or T and touch.on("sprint")
	it.shield = down("guard") or Input.get_joy_axis(0, JOY_AXIS_TRIGGER_LEFT) > 0.4 or T and (touch.on("shield") or def and touch.on("skill"))
	it.ult = (down("ult") or pad(JOY_BUTTON_DPAD_UP) or T and (touch.on("ult") or touch.fresh.has("ult"))) and not (touch != null and touch.idle)
	var shoot := down("shoot") or pad(JOY_BUTTON_X) or q.has("shoot") or T and (touch.on("shoot") or touch.fresh.has("shoot"))
	if def: it.tackle = q.has("shoot") or T and touch.fresh.has("shoot"); it.slide = q.has("call") or T and touch.fresh.has("pass")
	else:
		var sweep: bool = mode != "ball" and T and touch.fresh.has("pass") and FbArts.now(sim, sim.players[me]).get("pass", "") == "sweep"          # a loose ball: the golden button says sweep, so it sweeps and does not call for the ball (CR-142)
		it.shoot = shoot and not passes; it.slide = q.has("call") and mode != "ball" or sweep
		var pass_ := down("pass") or down("lob") or down("bounce") or A or q.has("pass") or q.has("lob") or q.has("bounce") or T and (touch.on("pass") or touch.fresh.has("pass")); if sweep: swept = true
		if not (T and touch.on("pass")) and not sweep: swept = false
		if swept: pass_ = false          # the same press is not a call as well
		it.pass_ball = pass_
		if pass_:
			var sw := touch.swipe("pass").y if T else 0.0
			last_pass = FbIntent.PassKind.LOFTED if down("lob") or A and pad(JOY_BUTTON_LEFT_SHOULDER) or sw < -FLICK else (FbIntent.PassKind.THROUGH if down("bounce") or A and pad(JOY_BUTTON_RIGHT_SHOULDER) or sw > FLICK else FbIntent.PassKind.GROUND)
		elif T and touch.gone.has("pass"): var y: float = touch.gone.pass.y; last_pass = FbIntent.PassKind.LOFTED if y < -FLICK else (FbIntent.PassKind.THROUGH if y > FLICK else FbIntent.PassKind.GROUND)
		it.pass_kind = last_pass
		var d := touch.swipe("shoot") if T else Vector2.ZERO          # a swipe on SHOOT while it is held: up lifts the ball, sideways bends it
		if T and touch.gone.has("shoot"): d = touch.gone.shoot
		var r := Vector2(Input.get_joy_axis(0, JOY_AXIS_RIGHT_X), Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y)); if r.length() > 0.4: d = r * 8.0
		it.chip = d.y < -FLICK and absf(d.x) < absf(d.y) or down("lob"); it.curl = clampf(d.x / 10.0, -1.0, 1.0) if absf(d.x) > FLICK else 0.0
		if T and (touch.on("shoot") or touch.gone.has("shoot")):          # down while the bar fills: he only shows the shot. The same thumb cannot press SKILL as well
			if not faked and sim.players[me].charge > 0.0 and d.y > FAKE and absf(d.x) < d.y * 0.6: faked = true; it.skill = FbIntent.Skill.AUTO
		if not (T and touch.on("shoot")): faked = false
		if q.has("skill") or T and touch.fresh.has("skill") and mode == "ball": it.skill = FbIntent.Skill.AUTO
	q.clear(); if T: touch.fresh.clear(); touch.gone.clear()
