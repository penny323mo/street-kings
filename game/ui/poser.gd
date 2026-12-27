class_name Poser
extends StreetView.Walker
## Somebody who stands in a menu (CR-188): at ease, everybody in his own way as in the street, not ready to catch a pass. In basketball he may have the ball between his arm and his hip, in football under the sole of his right foot (CR-196).
const GRIP := 0.014                          # m between the palm and the skin of the ball
var carries := false
var ball_at := Vector3.ZERO                  # the middle of that ball
var big := Court.R                          # its radius: a football is a little smaller
var treads := false                          # that football
const FAR := Vector2(0.31, 0.10)             # m before him and to his right, for a man of 1.85 m: where it lies; nearer than that his ankle would have to bend further than it does
const TOES := -0.12                          # rad: how far they point up
## The arm that has the ball: the right one, unless that hand always lies on his hip.
func arm() -> int: var h: Array = super._habit().hands; return 0 if h[1] == 1 and h[0] == 0 else 1
func _habit() -> Dictionary:
	var h := super(); if treads: h = h.duplicate(true); h.leg = 1; h.ahead = 0.0; h["stays"] = true; return h          # the left leg carries him, as long as he stands there
	if not carries: return h
	h = h.duplicate(true); h.hands[arm()] = 0; return h
## He has been standing there before anybody opens the page: his weight is on his leg already and his hand on his hip.
var began := false
func _loco(p: PlayerSim, v2: Vector2, dt: float, has: bool) -> String:
	if not began:
		began = true; p_look = p.data.get("look", p.data.id); var leg: float = _habit().leg; rests = 3.0; hip_w = float(1 in _habit().hands); over_ = leg
		for i in 2: free_[i] = 1.0 if leg == 0.0 else float((1.0 if i == 0 else -1.0) * leg < -0.4)
	return super(p, v2, dt, has)
var stood := Vector3.ZERO
func update(m: MatchSim, p: PlayerSim, pos: Vector3, face: float, ball: Vector3, alpha: float, dt: float) -> void: stood = pos; super(m, p, pos, face, ball, alpha, dt)
## The sole lies on the ball, not in it; it carries nobody.
func _apart(p: PlayerSim, dt: float) -> void:
	super(p, dt); if not treads: return
	var hs := model.height / 1.85; var f := Vector3(sin(face_now), 0, cos(face_now)); var rt := Vector3(-f.z, 0, f.x); var a := R_LEG; ball_at = stood + (f * FAR.x + rt * FAR.y) * hs + Vector3.UP * FbPitch.R
	var q := FbMoves.turn(f, 1.0, [0.12, TOES, 0.0]); var on_ := FbFoot.ankle(model, "sole", 1, q, ball_at, Vector3.ZERO, stood.y); var pts: PackedVector3Array = FbFoot.shape(model)[1]
	for i in 40:
		if Array(pts).all(func(v: Vector3) -> bool: return (on_ + q * v - ball_at).length() >= FbPitch.R): break
		on_.y += 0.004
	var la := gp[a].distance_to(gp[a + 1]); var lb := gp[a + 1].distance_to(gp[a + 2]); gp[a + 1] = gp[a] + (Vector3.DOWN * 0.6 + f * 0.8 + rt * 0.12).normalized() * la; gp[a + 2] = gp[a + 1] + Vector3.DOWN * lb          # the knee over the toes, as in FbAnimator
	_ik(a, on_, 1.0, Vector3.DOWN); g[a + 2] = q
func _arms(m: MatchSim, p: PlayerSim, pos: Vector3, face: float, ball: Vector3, dt: float, has: bool) -> void:
	super(m, p, pos, face, ball, dt, has); if not carries: return
	var hs := model.height / 1.85; var k := arm(); var side := 1.0 if k == 0 else -1.0; var a := (L_ARM if k == 0 else R_ARM) + 1
	ball_at = gp[0] + g[0] * Vector3(side * (0.165 * hs * wide() + big), 0.10 * hs, 0.02)
	var n := (g[0] * Vector3(-side * 0.80, 0.55, -0.10)).normalized(); var f := (g[0] * Vector3(-side * 0.10, -0.25, 0.95)).normalized(); f = (f - n * f.dot(n)).normalized()          # the palm under it from outside, the fingers to the front
	pole[k] = Vector3(0.80, -0.1, -0.60); _ik(a, ball_at - n * (big + GRIP) - f * 0.075 * hs, 1.0, Vector3.UP)
	var x := f * side; var y := -n; g[a + 2] = Basis(x, y, x.cross(y)).orthonormalized().get_rotation_quaternion(); curl[k] = 0.35
