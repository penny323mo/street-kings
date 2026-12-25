class_name FbStepper
extends Stepper
## The short steps of standing and walking, with feet that are lifted for as long as they travel and slow down before they stand. The shared Stepper takes place and height of a step from the time that has passed: a foot that is held back by
## the speed limit has done its arc long before it arrives, scrapes the rest of the way over the floor at full speed and stops dead. Here the way that is left decides both.
const HIGH := 0.062                          # m, for a step of 16 cm and more
const UP := 0.055                            # s in which it gets there
const SLOW := 4.0                            # m/s past the body for the foot of a man who stands; a walker's is quicker
const PIVOT := 13.0                          # rad/s a standing foot goes round on its ball at most
var going := [0.0, 0.0]                      # s each foot has been on its way
var drawn: Array[float] = [INF, INF]         # the way each foot pointed in the last picture; INF: straight down
## His body turns over a foot that stands: as far as hip and ankle allow the foot stays, then it goes round with him on its ball. Before, it stayed until the ankle was at its end and then flew round in one picture.
static func pivot(yaw_: float, face: float, k: int, dt: float) -> float:
	var s_ := 1.0 if k == 0 else -1.0; var lag := wrapf(yaw_ - face, -PI, PI); return yaw_ + clampf(clampf(lag * s_, -0.60, 0.95) * s_ - lag, -PIVOT * dt, PIVOT * dt)
func begin(l: Vector3, r: Vector3, yl: float, yr: float) -> void: super(l, r, yl if drawn[0] == INF else drawn[0], yr if drawn[1] == INF else drawn[1]); going = [0.0, 0.0]          # a foot goes on from where it points, not from where the clip points
func follow(sole: Array, toes: Array[float], c: Vector2, pos: Vector2, fw: Vector2, rt: Vector2, v: Vector2, floor_y: float, dt: float) -> void:
	var face := atan2(fw.x, fw.y)
	for k in 2:
		if swing[k].is_empty(): var y := pivot(yaw[k], face, k, dt); at[k] += Vector3(sin(yaw[k]) - sin(y), 0, cos(yaw[k]) - cos(y)) * Gait.BALL; yaw[k] = y
	var was := [at[0], at[1]]; var had := [swing[0], swing[1]]
	super(sole, toes, c, pos, fw, rt, v, floor_y, dt)
	var by := Vector3(v.x, 0, v.y) * dt
	for k in 2:
		var s: Dictionary = swing[k] if not swing[k].is_empty() else had[k]          # one that has just arrived may still be held back
		if s.is_empty() or not s.has("to"): going[k] = 0.0; continue
		if s.has("down") and going[k] == 0.0: going[k] = UP * clampf((was[k].y - floor_y) / HIGH, 0.0, 1.0)          # it was in the air already, high or low
		going[k] += dt; var to: Vector3 = s.to; var w: Vector3 = was[k]; var far := Vector2(to.x - w.x, to.z - w.z).length(); var go := at[k] - w - by; go.y = 0.0
		var most := minf((SLOW + 3.2 * v.length()) * dt, maxf(far * (1.0 - pow(0.58, dt * 60.0)), 1.32 * dt)) * lerpf(0.25, 1.0, smoothstep(0.0, UP, going[k]))          # up first, then on; the last part of the way slower and slower
		if go.length() > most: go *= most / go.length(); at[k].x = w.x + by.x + go.x; at[k].z = w.z + by.z + go.z
		var left := Vector2(to.x - at[k].x, to.z - at[k].z).length()
		if swing[k].is_empty() and left > 0.012: swing[k] = s
		if not swing[k].is_empty():          # its clock goes no further than the foot has come: the other one waits until this one is nearly there, or he would hang in the air
			var all := Vector2(to.x - s.from.x, to.z - s.from.z).length(); var part := clampf(1.0 - left / maxf(all, 0.03), 0.0, 1.0); s.t = minf(s.t, s.d * (0.92 * (0.5 - sin(asin(1.0 - 2.0 * part) / 3.0)) + 0.06))
		at[k].y = maxf(at[k].y, floor_y + HIGH * smoothstep(0.015, 0.16, left) * smoothstep(0.0, UP, going[k]))
