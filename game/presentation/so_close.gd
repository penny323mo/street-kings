class_name SoClose
extends RefCounted
## A shot that dances on the ring and comes out again: twice on the iron, and the ball is free. The people round the court groan (CR-181). It only listens; the match knows nothing of it.
const TWICE := 2
var up := false                             # a shot is on its way
var hits := 0
## Every event of a match, in order. True at the moment at which it is clear that the ball stays out.
func hear(e: Dictionary) -> bool:
	match e.type:
		"SHOT": up = true; hits = 0
		"RIM": hits += int(up)
		"GAIN", "BOUNCE", "OUT": var out := up and hits >= TWICE; up = false; return out
		"BASKET", "BLOCK", "GOALTEND", "CHECK", "GAME_OVER", "RACK": up = false
	return false
## It danced, and it is in.
func lucky(e: Dictionary) -> bool: return e.type == "BASKET" and up and hits >= TWICE
