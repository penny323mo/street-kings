class_name PlayerSim
extends RefCounted
## State and motor of one player. No engine nodes; written only by MatchSim and the action helpers.
enum Act { NONE, SHOT, LAYUP, DUNK, PASS, PUMP, CROSS, HESI, BEHIND, SPIN, STEPBACK, STEAL, BLOCK, REBOUND, CATCH, STUMBLE, LAND, FALL, CELEBRATE, LEGS, INOUT, HOP, SIDE, BULL, POST }
const DRIBBLES := [Act.CROSS, Act.HESI, Act.BEHIND, Act.SPIN, Act.STEPBACK, Act.LEGS, Act.INOUT, Act.HOP, Act.SIDE, Act.BULL, Act.POST]
## A chain of four (CR-021): the first two moves are everybody's, the third and the fourth belong to the character.
const SIGNATURE := {"lok": [Act.BEHIND, Act.HOP], "mika": [Act.INOUT, Act.STEPBACK], "rocco": [Act.INOUT, Act.BULL], "imani": [Act.BEHIND, Act.SIDE], "chiu": [Act.HESI, Act.SPIN], "bao": [Act.HESI, Act.POST],
	"ning": [Act.LEGS, Act.SIDE], "nuno": [Act.HESI, Act.STEPBACK], "hoi": [Act.INOUT, Act.HOP], "teo": [Act.HESI, Act.BULL], "sena": [Act.BEHIND, Act.SPIN], "lou": [Act.INOUT, Act.SPIN]}
func signature() -> Array: return SIGNATURE.get(data.get("look", data.id), SIGNATURE.lok)

## [startup, active, recovery, stamina]
const TIMING := {
	Act.SHOT: [14, 30, 6, 4.0], Act.LAYUP: [18, 26, 8, 6.0], Act.DUNK: [16, 30, 14, 10.0], Act.PASS: [7, 2, 9, 1.0],
	Act.PUMP: [5, 8, 7, 3.0], Act.CROSS: [4, 9, 6, 6.0], Act.HESI: [5, 9, 5, 4.0], Act.BEHIND: [5, 10, 6, 7.0],
	Act.SPIN: [6, 16, 8, 10.0], Act.STEPBACK: [5, 12, 7, 10.0], Act.LEGS: [4, 8, 5, 4.0], Act.INOUT: [4, 10, 5, 4.0], Act.HOP: [6, 10, 6, 8.0], Act.SIDE: [5, 12, 6, 8.0], Act.BULL: [5, 14, 6, 9.0], Act.POST: [5, 16, 6, 8.0], Act.STEAL: [6, 4, 20, 8.0], Act.BLOCK: [7, 30, 12, 12.0],
	Act.REBOUND: [6, 30, 8, 8.0], Act.CATCH: [0, 5, 3, 0.0], Act.STUMBLE: [0, 18, 6, 0.0], Act.LAND: [0, 0, 6, 0.0],
	Act.FALL: [0, 40, 24, 0.0], Act.CELEBRATE: [0, 90, 0, 0.0]}

var id := 0
var team := 0
var data: Dictionary
# derived from data
var vmax := 6.3
var acc := 9.3
var reach := 2.5
var jump_h := 0.6
var radius := 0.28
var mass := 85.0
var grab := 2.3                    # height of the middle of a ball his palms can hold, standing with the arms up; measured on the drawn bodies
var slip := 1.0                    # how easily a blocker finds the ball in this finisher's hands (agility)
var carry := 0.94                  # share of the top speed left while dribbling (handle)
var shuffle := 0.70                # share of the top speed in a defensive stance (agility)
var cut := 1.0                     # braking and change of direction (agility)
# motion
var pos := Vector2.ZERO
var was := Vector2.ZERO            # position at the start of the tick
var vel := Vector2.ZERO
var ran := Vector2.ZERO            # velocity before contact; in the air the one he took off with
var face := 0.0
var y := 0.0
var vy := 0.0
var air := false
var ground := 99                   # ticks since he came down
var lean := 0.0                    # -1..1 lateral weight relative to facing
var balance := 1.0
var stamina := 100.0
var slow := 0                      # ticks of reaction penalty
# action
var act: int = Act.NONE
var t := 0
var act_len := 0
var info := {}                     # action parameters
var hands_up := false              # contest stance
var stance := false
var rub := 1.0                     # share of his top speed with a body at his hip (HoopEase)
var screening := false
var screen_set := 0
var set_t := 0                      # ticks he has been standing in his stance (Guard)
var stopped := -999                # tick he last stopped a drive
var halted := -999                 # the tick he last ran into a man who was set (Guard.stop)
var calling := 0                   # ticks left of a visible call for the ball
var called := 0                    # the tick this call began: pressing again goes on with the same one (CR-146)
var refuses := 0                   # ticks left of shaking his head: "there is a man in the way" (CR-146)
# input state
var intent := Intent.new()
var prev_shoot := false
var prev_pass := false
var prev_skill := 0
var prev_ult := false
var buffer := {}                   # {kind, left, ...} body-window buffer or queued intent
var last_moves := {}               # habituation: act -> [tick, count]
var boost := 0                     # ticks of extra push after a hesitation
const READY_T := 24; const READY_PUSH := 2.4          # a defender who read the dribble move: 26 m/s2 against the 30 of the move, 0.40 s
var ready := 0
var seen_pass := -1
var ran_at := -9999                # tick of the last sprint input: a thumb that rolls from SPRINT to SHOOT still means "at full speed"
var chain := 0                     # dribble moves linked without a pause, 1..4
var chain_at := -9999
var chain_last := -1
var energy := 0.0                  # 0..100, fills the signature move (Ult)
var ult := 0                       # ticks left of it
var rush := 0                      # ticks left of a break the whole side runs (Ult comet)
var mark := 0                      # ticks left of a shot made easier by a master pass
var feed := 0.0                    # 0..1 how well the last pass set him up; worth something until feed_to
var feed_to := -1
var last_pass := ""                # the same for the way he passes (Passing)
var last_fin := ""                 # his last finish at the rim: the next one is another (Finish)
var rest := {}                      # skill -> tick from which it can be used again (Arts)
var lit := {}                       # skill -> last tick on which a press still is that skill
var used := {}                      # skill -> times in this match
var broke := -9999                 # tick of the last time he was shaken off
var stumbled := -9999              # possession id of the last stumble suffered
var trip := -1                     # he left the floor while this man took it from under him: he falls when he lands
var trip_at := -9999

func setup(i: int, team_: int, d: Dictionary) -> void:
	id = i; team = team_; data = d
	vmax = lerpf(5.5, 7.1, (d.speed - 25) / 74.0)
	acc = lerpf(8.4, 10.6, (d.accel - 25) / 74.0)
	reach = d.height * 0.88 + d.wingspan * 0.46
	grab = reach - 0.30
	jump_h = lerpf(0.42, 0.82, (d.vertical - 25) / 74.0)
	mass = d.mass
	carry = lerpf(0.83, 0.96, clampf((d.handle - 40) / 50.0, 0.0, 1.0)); shuffle = lerpf(0.60, 0.80, clampf((d.agility - 40) / 50.0, 0.0, 1.0)); slip = lerpf(1.12, 0.62, clampf((d.agility - 45) / 45.0, 0.0, 1.0)); cut = lerpf(0.86, 1.14, clampf((d.agility - 40) / 50.0, 0.0, 1.0))
	radius = clampf(0.24 + 0.0018 * (mass - 70.0), 0.24, 0.34)

func fwd() -> Vector2: return Court.dir(face)
func right() -> Vector2: var f := fwd(); return Vector2(-f.y, f.x)      # right hand side in (x, z) seen from above
## A pass from a real playmaker comes on time and into the shooting pocket: the shot after it is steadier (CR-021).
func fed(tick: int) -> float: return feed if tick <= feed_to else 0.0
func tired() -> float: return clampf((30.0 - stamina) / 30.0, 0.0, 1.0)
func busy() -> bool: return act != Act.NONE
func total(a: int) -> int: var q: Array = TIMING[a]; return q[0] + q[1] + q[2]

func start(a: int, i := {}) -> void:
	act = a; t = 0; info = i; act_len = i.get("len", total(a))
	if a != Act.SHOT and not i.get("wait", false): pay(a)          # a queued action costs nothing until it starts, a shot until the jump
	hands_up = false; screening = false; screen_set = 0

func pay(a: int) -> void: if not (ult > 0 and data.get("ult", "") == "phantom" and a in DRIBBLES): stamina = maxf(0.0, stamina - TIMING[a][3])

func finish() -> void:
	act = Act.NONE; t = 0; info = {}

## A jump for the ball (block, rebound): the knees load for LOAD ticks, then he leaves the floor. Less than the best jump he has in him: that one needs a run-up (CR-025).
const LOAD := 9
func shoulder() -> float: return data.height * 0.83
func hop_h() -> float: return jump_h * 0.85
func jump(h: float) -> void:
	h *= 1.0 - 0.15 * tired()
	vy = sqrt(2.0 * Court.G * h); air = true

## Head-high hand position used for contests, blocks and rebounds.
func hand(up := true) -> Vector3:
	var p := pos + fwd() * (0.28 if up else 0.42)
	return Vector3(p.x, y + (reach if up else data.height * 0.62), p.y)

## The same hand in the air: his body does not turn after the ball up there, his arm does, as fast and as far as a shoulder lets it (CR-044).
const ARM_ROUND := 1.9                      # rad from the way he faces
const ARM_RATE := 9.0                       # rad/s
var arm := 0.0
func swing(look: float) -> void: arm = move_toward(arm, clampf(wrapf(look - face, -PI, PI), -ARM_ROUND, ARM_ROUND), ARM_RATE * Court.TICK) if air else 0.0
## How far the ball is from the hand or the forearm of a man who reaches up (CR-222). A ball that comes in under the hand hits the arm; until then it went through it.
const FOREARM := 0.34                       # m, from the middle of the hand down
func off_arm(at: Vector3) -> float: var h := hand_up(); var s := pos.lerp(Vector2(h.x, h.z), 0.45); return at.distance_to(Geometry3D.get_closest_point_to_segment(at, h, h + (Vector3(s.x, y + shoulder(), s.y) - h).normalized() * FOREARM))
func hand_up() -> Vector3: var d := Court.dir(face + (arm if air else 0.0)); return Vector3(pos.x + d.x * 0.28, y + reach, pos.y + d.y * 0.28)

func top_speed(has_ball: bool) -> float:
	var v := vmax * (carry if has_ball else 1.0) * (1.0 - 0.06 * tired())
	if not intent.sprint: v *= 0.72
	var k: String = data.get("ult", "") if ult > 0 else ""
	if stance: v = minf(v, vmax * (maxf(shuffle, 0.90) if k in ["shadow", "glide"] else shuffle))
	if slow > 0: v *= 0.45
	v *= rub
	v *= {"phantom": 1.20, "bull": 1.12, "sky": 1.06, "shadow": 1.12, "glide": 1.11}.get(k, 1.0) * (1.12 if rush > 0 else 1.0)
	return v

## CR-035: the legs push hardest from a standstill and have little left near the top speed (0-2-5-10 m take as long as with an even push); a body that turns has to start and stop turning;
## and the first steps after a landing go into the knees. thud: how fast he hit the floor, for the picture.
const PUSH_0 := 1.35; const PUSH_1 := 0.35
const SPIN_UP := 185.0                      # rad/s2
var wv := 0.0                               # how fast he turns, rad/s
const AIR_TURN := [1.4, 5.2]                # rad/s he can leave the floor with: a jump for the ball, a hop or a finish that is planned
const FREE_TURN := [Act.CATCH, Act.LAYUP, Act.DUNK]
const AIR_ANGLE := 0.70                     # rad: and no more than this in one jump for the ball, however long he is up (CR-045)
var turn_cap := 1.4
const AIR_TRIM := 5.0                       # rad/s2: arms and legs swung the other way
var aloft := false                          # was in the air a tick ago
var chin := 0.0                             # 1: a rebound is held at the chin, elbows out, until he is back on his feet
const CHIN_DOWN := 1.0 / 18.0
var thud := 0.0
var settle := 0
## Ground motion. want: desired velocity. Acceleration and braking are capped as a vector.
const EASE_IN := 0.24                      # share of the missing speed he makes up in a tick, once little is missing
func motor(want: Vector2, look: float, turn := 14.0, brake := 11.2) -> void:
	ground = 0 if air else mini(ground + 1, 99)
	var dt := Court.TICK
	if air:
		y += vy * dt - 0.5 * Court.G * dt * dt; vy -= Court.G * dt
		pos += vel * dt
		if y <= 0.0: thud = -vy; settle = clampi(roundi(-vy * 4.0), 0, 14); y = 0.0; vy = 0.0; air = false
	else:
		var dv := want - vel
		var braking := want.length_squared() < vel.length_squared() * 0.8 and dv.dot(vel) < 0.0
		if boost > 0: boost -= 1
		if ready > 0: ready -= 1
		if settle > 0: settle -= 1
		var a: float = (brake * cut if braking else acc) * (READY_PUSH if ready > 0 else 1.35 if boost > 0 else 1.0) * (0.35 if slow > 0 else 1.0) * (1.0 - 0.15 * tired()) * ({"phantom": 1.45, "shadow": 1.45, "glide": 1.35}.get(data.get("ult", ""), 1.0) if ult > 0 else 1.0) * (1.20 if rush > 0 else 1.0)
		if not braking and acc < 12.0:                      # a man who cuts has to stop what he was doing first: no fresh start for him (open looks, CR-023)
			var on := dv.normalized(); var along := maxf(vel.dot(on), 0.0); var other := clampf((vel - on * along).length() / 2.0, 0.0, 1.0)
			a *= (1.0 if ready > 0 else lerpf(lerpf(PUSH_0, 1.0, other), PUSH_1, clampf(along / vmax, 0.0, 1.0))) * (0.6 if settle > 0 else 1.0)
		var step := dv.limit_length(minf(a * dt, dv.length() * EASE_IN + 0.004) if act == Act.NONE else a * dt)          # a small correction is a small push, not a full one: his legs do not shake (CR-046)
		vel += step
		pos += vel * dt
		var lat := step.dot(right()) / (a * dt)
		lean = lerpf(lean, lat if dv.length() > 0.4 else 0.0, 0.16)
		if absf(lat) > 0.7 and vel.length() > 2.0: balance = maxf(0.0, balance - 0.011)
		else: balance = minf(1.0, balance + 0.014)
	var da := wrapf(look - face, -PI, PI)
	if turn > 20.0: wv = 0.0; face = wrapf(face + clampf(da, -turn * dt, turn * dt), -PI, PI)                         # a spin move is thrown, not steered, and ends on the planted foot
	elif air:                                             # the feet have given him the turn he leaves with; up there he can only trim it (CR-044)
		var left := (vy + sqrt(maxf(vy * vy + 2.0 * Court.G * y, 0.0))) / Court.G
		if not aloft or act in FREE_TURN: turn_cap = AIR_TURN[1] if act in FREE_TURN else minf(AIR_TURN[0], AIR_ANGLE / maxf(left, 0.1))
		var goal := clampf(da / maxf(left * 0.9, 0.08), -turn_cap, turn_cap)
		wv = move_toward(wv, goal, AIR_TRIM * dt) if aloft else goal; face = wrapf(face + wv * dt, -PI, PI)
	else: wv = move_toward(wv, signf(da) * minf(turn, absf(da) * 16.0), SPIN_UP * dt); face = wrapf(face + wv * dt, -PI, PI)
	aloft = air; chin = 1.0 if act == Act.REBOUND else maxf(chin - CHIN_DOWN * (0.5 if act == Act.LAND else 1.0), 0.0)
	if slow > 0: slow -= 1
	var s := vel.length()
	if rush > 0: pass          # nobody tires on the break
	elif intent.sprint and s > vmax * 0.6: stamina = maxf(0.0, stamina - 8.0 * dt)
	elif hands_up: stamina = maxf(0.0, stamina - 2.0 * dt)
	else: stamina = minf(100.0, stamina + (10.0 if s < 0.5 else 6.0) * dt)
