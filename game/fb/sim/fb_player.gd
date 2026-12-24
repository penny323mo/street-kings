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
var stamina := 1.0
var stats := {}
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
