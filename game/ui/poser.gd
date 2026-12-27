class_name Poser
extends StreetView.Walker
## Somebody who stands in a menu (CR-188): at ease, everybody in his own way as in the street, not ready to catch a pass. In basketball he may have the ball between his arm and his hip.
const GRIP := 0.014                          # m between the palm and the skin of the ball
var carries := false
var ball_at := Vector3.ZERO                  # the middle of that ball
## The arm that has the ball: the right one, unless that hand always lies on his hip.
func arm() -> int: var h: Array = super._habit().hands; return 0 if h[1] == 1 and h[0] == 0 else 1
func _habit() -> Dictionary:
	var h := super(); if not carries: return h
	h = h.duplicate(true); h.hands[arm()] = 0; return h
## He has been standing there before anybody opens the page: his weight is on his leg already and his hand on his hip.
var began := false
func _loco(p: PlayerSim, v2: Vector2, dt: float, has: bool) -> String:
	if not began:
		began = true; p_look = p.data.get("look", p.data.id); var leg: float = _habit().leg; rests = 3.0; hip_w = float(1 in _habit().hands); over_ = leg
		for i in 2: free_[i] = 1.0 if leg == 0.0 else float((1.0 if i == 0 else -1.0) * leg < -0.4)
	return super(p, v2, dt, has)
func _arms(m: MatchSim, p: PlayerSim, pos: Vector3, face: float, ball: Vector3, dt: float, has: bool) -> void:
	super(m, p, pos, face, ball, dt, has); if not carries: return
	var hs := model.height / 1.85; var k := arm(); var side := 1.0 if k == 0 else -1.0; var a := (L_ARM if k == 0 else R_ARM) + 1
	ball_at = gp[0] + g[0] * Vector3(side * (0.165 * hs * wide() + Court.R), 0.10 * hs, 0.02)
	var n := (g[0] * Vector3(-side * 0.80, 0.55, -0.10)).normalized(); var f := (g[0] * Vector3(-side * 0.10, -0.25, 0.95)).normalized(); f = (f - n * f.dot(n)).normalized()          # the palm under it from outside, the fingers to the front
	pole[k] = Vector3(0.80, -0.1, -0.60); _ik(a, ball_at - n * (Court.R + GRIP) - f * 0.075 * hs, 1.0, Vector3.UP)
	var x := f * side; var y := -n; g[a + 2] = Basis(x, y, x.cross(y)).orthonormalized().get_rotation_quaternion(); curl[k] = 0.35
