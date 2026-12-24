class_name FbPitch
extends RefCounted
## Measures of the football cage, metres. x along the pitch, z across it, y up, origin in the middle. Team 0 attacks +x. Everybody reads them here, nobody writes a number of his own.
const TICK := 1.0 / 60.0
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
static func goal_x(team: int) -> float: return HALF_L if team == 0 else -HALF_L          # the goal this team shoots at
