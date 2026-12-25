class_name FbPitch
extends RefCounted
## Measures of the football cage, metres. x along the pitch, z across it, y up, origin in the middle. Team 0 attacks +x. Everybody reads them here, nobody writes a number of his own.
## The front of the end boards and the middle of the posts stand at x = HALF_L; the goal is a box of net behind that opening. The cage is closed by a slack net at CAGE_H.
const TICK := 1.0 / 60.0
const G := 9.81
const HALF_L := 13.0
const HALF_W := 7.5
const GOAL_W := 2.6                          # between the posts
const GOAL_H := 1.7                          # floor to the lower edge of the bar
const GOAL_D := 0.9
const POST := 0.05                           # radius of posts and bar
const BOARD_H := 1.1                         # solid boards all round; above them wire up to CAGE_H
const CAGE_H := 4.5
const R := 0.11                              # ball
const MASS := 0.43
const LINE := HALF_L + POST                  # back edge of the goal line, as wide as the posts are thick: the whole ball has to be over this
const POST_Z := GOAL_W * 0.5 + POST          # middle of a post
const BAR_Y := GOAL_H + POST                 # middle of the bar
const CIRCLE := 3.0                          # nobody but the man at the ball comes closer at a kick-off or a free ball
const AREA := 4.0                            # the painted area before a goal: this far from its mouth (fb_floor.py, dee)
static func in_area(p: Vector2, team: int) -> bool: return Vector2(goal_x(team) - p.x, maxf(absf(p.y) - GOAL_W * 0.5, 0.0)).length() < AREA          # the one this team shoots at
static func goal_x(team: int) -> float: return HALF_L if team == 0 else -HALF_L          # the goal this team shoots at
static func goal(team: int) -> Vector2: return Vector2(goal_x(team), 0.0)
static func own(team: int) -> Vector2: return Vector2(-goal_x(team), 0.0)
static func ahead(team: int) -> float: return 1.0 if team == 0 else -1.0
static func clamp_in(p: Vector2, m := 0.35) -> Vector2: return Vector2(clampf(p.x, -HALF_L + m, HALF_L - m), clampf(p.y, -HALF_W + m, HALF_W - m))
static func flat(v: Vector3) -> Vector2: return Vector2(v.x, v.z)
static func up(p: Vector2, y := 0.0) -> Vector3: return Vector3(p.x, y, p.y)
static func dir(a: float) -> Vector2: return Vector2(sin(a), cos(a))
static func yaw(d: Vector2) -> float: return atan2(d.x, d.y)
