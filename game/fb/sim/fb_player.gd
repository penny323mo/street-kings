class_name FbPlayer
extends RefCounted
## State of one football player. No engine nodes; written only by FbSim and its helpers. The fields below are the contract with the AI, the picture and the interface: add to them, do not rename them.
enum Act { NONE, PASS, SHOT, CHIP, VOLLEY, HEADER, BICYCLE, BACKHEEL, TRAP, SKILL, TACKLE, SLIDE, BLOCK, STUMBLE, FALL, GETUP, LAND, CELEBRATE }
var id := 0
var team := 0
var data: Dictionary                         # the character of Roster, with his football ratings under "fb"
var pos := Vector2.ZERO
var y := 0.0
var vy := 0.0
var air := false
var vel := Vector2.ZERO
var face := 0.0                              # 0 looks along +z, as in basketball: forward is (sin, cos)
var act: int = Act.NONE
var t := 0                                   # ticks in the act
var act_len := 0
## The contact, agreed with the picture. `at` is the middle of the BALL at the contact. In the step in which t == hit (or tick == next_touch.tick) the ball is still at `at` when the step ends and already has its new speed: it leaves in the next step.
var info := {}                               # kicks: foot (1 right, -1 left), hit (tick of the act), at (Vector3), power 0..1, kind, dir (Vector3, speed after the kick, once known); SKILL: skill, side, touches [[tick of the act, foot, at], ...] known at the start
var next_touch := {}                         # while he dribbles: foot, tick (of the match), at (Vector3), dir (Vector2, where the ball goes after it); known LEAD ticks before
var stance := false                          # jockeying
var energy := 0.0                            # 0..100, fills the signature move
var ult := 0                                 # ticks left of it
var rush := 0                                # ticks for which his side runs with a comet (FbUlt)
var quick := Vector3.ONE                     # what a signature move makes of vmax, acc and cut at the moment; they are multiplied with it
var stamina := 1.0
var stats := {}
var rest := {}                               # skill (FbArts) -> tick from which it can be used again
var used := {}                               # skill -> how often in this match
var looked := 0                              # who had the ball and what he did at the last look at his skills
var lit := {}                                # skill -> ticks for which a press still counts as it: full while the situation is there, then it runs out (FbArts.HOLD)
var mark := ""                               # the skill his bar fills for
var ask_art := ""                            # and the one a remembered press was meant for
var zip := 0                                 # ticks for which the ball at his foot does not slow him down, and he runs as hard as he can from the first step on
const LEAD := 12                             # ticks a dribble touch is known ahead
const HIT_MIN := {Act.PASS: 8, Act.SHOT: 12, Act.CHIP: 12, Act.BACKHEEL: 8, Act.VOLLEY: 10, Act.HEADER: 10, Act.BICYCLE: 18, Act.TRAP: 6}          # ticks from the start of an act to the contact, at least
## Where the ball is to the body when the foot meets it: along the run and to the side of that foot, metres [least, most].
const TOUCH_AHEAD := [0.35, 0.55]; const TOUCH_SIDE := [0.08, 0.18]
const KICK_AHEAD := [0.25, 0.45]; const KICK_SIDE := [0.08, 0.20]
const REACH := 0.65                          # no leg gets to a ball further off without a lunge
## Steps a second by speed, for a man of 1.80 m. The same numbers as Gait.RATE of the picture; the time between two touches is a whole number of steps: odd is the other foot, even the same.
const RATE := [[1.2, 1.9], [1.8, 2.3], [2.4, 2.5], [3.0, 2.68], [4.0, 2.90], [5.0, 3.15], [6.0, 3.50], [7.5, 4.10]]
func steps_per_s(v: float) -> float:
	var r: float = RATE[0][1]
	for i in RATE.size() - 1: r = lerpf(r, RATE[i + 1][1], clampf((v - RATE[i][0]) / (RATE[i + 1][0] - RATE[i][0]), 0.0, 1.0))
	return r * sqrt(1.80 / float(data.get("height", 1.80)))
func step_ticks(v: float) -> float: return 60.0 / steps_per_s(v)
func fwd() -> Vector2: return Vector2(sin(face), cos(face))
func right() -> Vector2: var f := fwd(); return Vector2(-f.y, f.x)
func busy() -> bool: return act != Act.NONE

# ---- what the ratings make of him ----
var r := {}                                  # ratings 0..1
var foot := 1                                # the better one
var height := 1.8
var mass := 75.0
var radius := 0.28
var vmax := 6.3
var acc := 9.3
var cut := 1.0
func setup(i: int, team_: int, d: Dictionary) -> void:
	id = i; team = team_; data = d; var fb: Dictionary = d.fb; r = {}
	for k: String in fb: if fb[k] is int and k != "foot": r[k] = clampf((float(fb[k]) - 25.0) / 74.0, 0.0, 1.0)
	foot = fb.foot; height = d.height; mass = d.mass; radius = clampf(0.24 + 0.0018 * (mass - 70.0), 0.24, 0.34)
	vmax = lerpf(5.5, 7.2, r.pace); acc = lerpf(8.2, 10.8, r.accel); cut = lerpf(0.84, 1.16, r.agility)
	stats = {"goals": 0, "assists": 0, "own": 0, "shots": 0, "on_target": 0, "passes": 0, "completed": 0, "dribbles": 0, "nutmegs": 0, "tackles": 0, "interceptions": 0, "blocks": 0, "clears": 0, "fouls": 0, "touches": 0, "lost": 0, "possession": 0, "run": 0.0}

# ---- state of his legs and his input ----
var it := FbIntent.new()
var prev_shoot := false
var prev_pass := false
var prev_ult := false
var charge := 0.0                            # 0..1.2 while he holds SHOOT: the bar of the interface
var off := false                             # the shot was called off with SKILL: SHOOT has to be let go before the bar fills again
var calling := 0                             # ticks left of a call for the ball
var called := -999                           # the tick this call began: pressing again goes on with the same one (CR-153)
var refuses := 0                             # ticks left of shaking his head at refuse_to: "there is a man in the way" (CR-153)
var refuse_to := -1
var kick := {}                               # a kick asked for that waits for the ball: kind, left (ticks)
var lock := 0                                # tick until which he cannot play the ball
var gone := false                            # out for the rest of the match (FbStreet, CR-238)
var out := 0                                 # tick until which he sits out after a foul
var foot_last := -1                          # foot and tick of his last touch
var touched := -999
var aware := 0                               # tick from which he can answer to the ball on its present way
var beat := -999                             # tick at which he was last left behind
var slid := -999                             # tick of his last slide
var guard := false                           # he holds his body between the ball and a man: to be seen by everybody
var ask := {}                                # presses of one tick that came while he was busy: button -> ticks it is still remembered
var ask_skill := 0
var skilled := -999                          # tick of his last skill move
var trick := 0                               # and which it was
var shown := {}                              # man * 100 + move -> how often that man has seen it: the third time it hardly works
var fooled := 0                              # ticks for which his weight is on the wrong leg
var fool := Vector2.ZERO                     # and where it takes him
var tilt := 0                                # ticks for which a person has pushed the stick all the way, and ticks his press on TACKLE still waits (FbEase)
var hunt := 0
var planted := 0                             # of the ticks he is fooled, the last ones: he has caught himself and stands on the wrong leg
var burst := 0                               # ticks in which he gets away after a skill move, and where to
var burst_to := Vector2.ZERO
var burst_on := -1                           # the man he goes by, and on which side
var burst_side := 1
var burst_push := 1.9                        # how much harder his legs push meanwhile
var slow := 0                                # ticks of heavy legs
var boost := 0                               # ticks of extra push (out of a skill move)
var want := Vector2.ZERO                     # the run his legs work for in this tick
var look := 0.0                              # and where he turns to
var pull := Vector2.ZERO                     # an exact push (m/s2) in place of want: to be somewhere at a given tick
var pulled := false
var spot := {}                               # the place he has to be: p (Vector2), u (way he faces there), tick
var wv := 0.0                                # how fast he turns, rad/s
var lean := 0.0                              # -1..1, for the picture

const EASE_IN := 0.24; const PUSH_0 := 1.35; const PUSH_1 := 0.35; const BRAKE := 11.2
func tired() -> float: return clampf((0.3 - stamina) / 0.3, 0.0, 1.0)
## Top speed in this state: walking pace of a man who does not sprint, less with the ball, less sideways and backwards.
func top(with_ball := false) -> float:
	var v := vmax * (1.0 - 0.08 * tired())
	if with_ball: v *= lerpf(0.86, 0.95, r.dribbling) if zip <= 0 else 1.0
	if not it.sprint: v *= 0.70
	if burst > 0 and burst_push > 2.0: v *= 1.06          # the skill, not every move
	if it.shield: v *= 0.55 if with_ball else 0.80
	if slow > 0: v *= 0.45
	return v * FbUlt.pace(self)
## Running backwards or sideways costs speed.
func aside(d: Vector2) -> float: return lerpf(0.62, 1.0, clampf(d.dot(fwd()) * 0.8 + 0.45, 0.0, 1.0))
## Most push of his legs from speed v towards a change dv, m/s2: strongest from a standstill, little left near the top.
func legs(v: Vector2, dv: Vector2, braking: bool) -> float:
	var a := BRAKE * cut
	if not braking:
		var on := dv.normalized(); var along := maxf(v.dot(on), 0.0); var other := clampf((v - on * along).length() / 2.0, 0.0, 1.0)
		a = acc * lerpf(lerpf(PUSH_0, 1.0, other), PUSH_1, clampf(along / vmax, 0.0, 1.0))
	return a * (1.0 - 0.15 * tired()) * (0.4 if slow > 0 and fooled <= 0 else 1.0) * (burst_push if burst > 0 else (1.35 if boost > 0 else 1.0))
func push(v: Vector2, to: Vector2) -> Vector2:
	var dv := to - v; var l := dv.length()
	if l < 0.0001: return Vector2.ZERO
	return dv.limit_length(minf(legs(v, dv, to.length_squared() < v.length_squared() * 0.8 and dv.dot(v) < 0.0) * FbPitch.TICK, l * EASE_IN + 0.004))
## Where he will be, and how fast, after n ticks of running for a speed.
func foresee(to: Vector2, n: int) -> Array:
	var p := pos; var v := vel
	for i in n: v += push(v, to); p += v * FbPitch.TICK
	return [FbPitch.clamp_in(p, radius), v]

func start(a: int, len_: int, i := {}) -> void: act = a; t = 0; act_len = len_; info = i; next_touch = {} if a != Act.NONE else next_touch
func finish() -> void:
	act = Act.NONE; t = 0; act_len = 0; info = {}
	if next_touch.is_empty(): spot = {}          # after a first touch he is on his way to the next one already

const SPIN_UP := 185.0
func motor() -> void:
	var dt := FbPitch.TICK
	if air:
		y += vy * dt - 0.5 * FbPitch.G * dt * dt; vy -= FbPitch.G * dt
		if y <= 0.0: y = 0.0; vy = 0.0; air = false
	else:
		var was := vel
		if pulled: vel += pull.limit_length(legs(vel, pull, pull.dot(vel) < 0.0)) * dt; vel = vel.limit_length(maxf(was.length(), vmax * 1.02))
		else: vel += push(vel, want)
		lean = lerpf(lean, clampf((vel - was).dot(right()) / (acc * dt), -1.0, 1.0), 0.16)
	if not air: vel = vel.limit_length(vmax * 1.03 * FbArts.stride(self))          # whatever pushes him: he is no faster than his legs
	pulled = false; pos += vel * dt; stats.run += vel.length() * dt
	var da := wrapf(look - face, -PI, PI); var turn := lerpf(9.0, 14.0, r.agility) * (0.3 if air else (1.4 if act == Act.SKILL else 1.0))
	wv = move_toward(wv, signf(da) * minf(turn, absf(da) * 16.0), SPIN_UP * dt); face = wrapf(face + wv * dt, -PI, PI)
	if slow > 0: slow -= 1
	if boost > 0: boost -= 1
	if zip > 0: zip -= 1
	var s := vel.length()
	if rush > 0: stamina = minf(1.0, stamina + 0.055 * dt)          # a comet costs nobody breath
	elif it.sprint and s > vmax * 0.6: stamina = maxf(0.0, stamina - lerpf(0.080, 0.045, r.stamina) * dt)
	else: stamina = minf(1.0, stamina + (0.10 if s < 0.6 else 0.055) * dt)
## The steady push that brings him to a place in so many ticks.
func pull_to(p: Vector2, ticks: int) -> Vector2:
	var s := maxi(ticks, 1) * FbPitch.TICK; return (p - pos - vel * s) * 2.0 / (s * s)
