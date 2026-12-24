class_name FbBall
extends RefCounted
## The football: its own position, speed and spin, always. Nobody carries it.
var pos := Vector3(0, FbPitch.R, 0)
var vel := Vector3.ZERO
var spin := Vector3.ZERO                     # rad/s, world axes
