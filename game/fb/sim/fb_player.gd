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
var info := {}                               # kicks: foot (1 right, -1 left), hit (tick of the act at which the foot meets the ball), at (Vector3, where); SKILL: skill, side
var next_touch := {}                         # while he dribbles: foot, tick (of the match), at (Vector3): where the foot has to be, known before it happens
var stance := false                          # jockeying
var energy := 0.0                            # 0..100, fills the signature move
var ult := 0                                 # ticks left of it
var stamina := 1.0
var stats := {}
func fwd() -> Vector2: return Vector2(sin(face), cos(face))
func right() -> Vector2: var f := fwd(); return Vector2(-f.y, f.x)
func busy() -> bool: return act != Act.NONE
