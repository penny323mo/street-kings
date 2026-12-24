class_name FbSlide
extends Slide
## The sideways, slanting and backward steps of the shared Slide. When he changes his way in the middle of a step the place the foot is going to moves, and the foot was still flying there when the clock had already let it down: it scraped over the floor.
## A foot that still travels is held up, and it is put down only when it has slowed down.
const HIGH := 0.045
var up_s := [0.0, 0.0]                       # s each foot has been off the floor
var aloft := 0.0                             # s neither foot has been on the floor: then the leg that comes hurries, he does not float
var drawn: Array[float] = [INF, INF]         # the way each foot pointed in the last picture
func begin(l: Vector3, r: Vector3, dir: Vector3, rt: Vector3, sp: float, pos: Vector3, face: float, height: float, ah: float, low: float) -> void:
	super(l, r, dir, rt, sp, pos, face, height, ah, low)
	for k in 2: _as_drawn(k, face, pos.y); up_s[k] = 1.0 if at[k].y > pos.y + ah + 0.03 else 0.0
func _as_drawn(k: int, _face: float, floor_y: float) -> void:
	if drawn[k] == INF: return
	yaw[k] = drawn[k]; rot[k] = Quaternion(Vector3.UP, drawn[k]); lift[k] = rot[k]; ball[k] = Vector3(at[k].x, floor_y, at[k].z) + Vector3(sin(drawn[k]), 0, cos(drawn[k])) * Gait.BALL
func follow(pos: Vector3, v: Vector3, face: float, rt: Vector3, height: float, ah: float, push: Vector3, joint: Array, leg: float, pelvis: Quaternion, low: float, dt: float) -> void:
	var was := [at[0], at[1]]; var stood := [down[0], down[1]]
	for k in 2: if down[k]: yaw[k] = FbStepper.pivot(yaw[k], face, k, dt)
	aloft = 0.0 if down[0] or down[1] else aloft + dt; var sp := v.length(); var side := absf(v.dot(rt)) / maxf(sp, 0.01)
	if aloft > maxf(0.5 - Gait.of(DUTY, sp), 0.0) * 2.0 / rate(sp, side, height) + 0.025: phase = fposmod(phase + rate(sp, side, height) * 0.8 * dt, 1.0)
	super(pos, v, face, rt, height, ah, push, joint, leg, pelvis, low, dt)
	for k in 2:
		up_s[k] = 0.0 if down[k] else up_s[k] + dt; if down[k]: continue
		var w: Vector3 = was[k]; at[k] = FbGait.off_floor(w, at[k], up_s[k], sp, dt); var go := Vector2(at[k].x - w.x, at[k].z - w.z).length(); var up := HIGH * smoothstep(0.02, 0.07, go) * (0.5 if stood[k] else 1.0)
		at[k].y = maxf(at[k].y, pos.y + ah + up); seen[k] = at[k] - pos
