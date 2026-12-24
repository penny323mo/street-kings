class_name FbJoints
extends Joints
## The joints of a footballer: a leg that strikes a ball opens faster than one that runs, 30 rad/s and more at the knee.
var strike := [false, false]                   # this leg strikes: the limits on speed do not hold it back
func leg(an: Animator, k: int, dt: float) -> void:
	if strike[k]: knee_l[k] = Vector3.INF; shin_l[k] = Vector3.INF
	super(an, k, dt)
