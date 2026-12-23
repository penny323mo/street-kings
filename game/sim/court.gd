class_name Court
## Court geometry and physical constants (docs/07 §2). Origin: hoop centre on the floor. +Z to the top of the arc, +X right, +Y up.
## 2D positions are Vector2(x, z).
const G := 9.81
const R := 0.1155                 # ball radius
const HOOP_Y := 3.05
const RIM_INNER := 0.225
const TUBE := 0.009
const RIM_C := 0.234              # torus centre line = inner radius + tube
const BOARD_Z := -0.375           # front plane
const BOARD_HW := 0.90
const BOARD_Y0 := 2.90
const BOARD_Y1 := 3.95
const BOARD_T := 0.03
const E_FLOOR := 0.83                   # FIBA: dropped from 1.8 m it has to come back to 1.2-1.4 m
const E_RIM := 0.55
const E_BOARD := 0.65
const ARM_H := 0.12
const HALF_W := 7.5
const Z_BASE := -1.575
const Z_TOP := 9.425
const ARC := 6.75
const CORNER_X := 6.60
const TICK := 1.0 / 60.0
const HOOP := Vector2.ZERO

static func is_three(p: Vector2) -> bool:
	if p.y < 1.417: return absf(p.x) > CORNER_X
	return p.length() > ARC

static func in_bounds(p: Vector2, margin := 0.0) -> bool:
	return absf(p.x) <= HALF_W - margin and p.y >= Z_BASE + margin and p.y <= Z_TOP - margin

static func clamp_in(p: Vector2, margin := 0.3) -> Vector2:
	return Vector2(clampf(p.x, -HALF_W + margin, HALF_W - margin), clampf(p.y, Z_BASE + margin, Z_TOP - margin))

## Distance outside the arc (positive) or inside (negative), for clearing the ball.
static func beyond_arc(p: Vector2) -> float:
	if p.y < 1.417: return absf(p.x) - CORNER_X
	return p.length() - ARC

static func flat(v: Vector3) -> Vector2: return Vector2(v.x, v.z)
static func up(p: Vector2, y := 0.0) -> Vector3: return Vector3(p.x, y, p.y)
static func dir(a: float) -> Vector2: return Vector2(sin(a), cos(a))
static func yaw(d: Vector2) -> float: return atan2(d.x, d.y)
