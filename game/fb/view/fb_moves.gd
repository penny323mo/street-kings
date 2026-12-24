class_name FbMoves
extends RefCounted
## Authored bodies of the football actions (FB-ANIM-01): written as numbers for a kick with the right foot, mirrored for the left one.
## A row of a body: [s from the contact, PELVIS turn (+ opened to the side of the kicking leg), pitch (+ forward), roll (+ over the standing leg), HIPS towards the kicking side m, lower (share of the hip height), forward m,
##   CHEST turn, pitch, roll, ARM of the kicking side: out from the body, forward, elbow, ARM of the other side: the same], rad. Chest and pelvis are given against the way he faces, not against each other.
## A foot place: [towards the kicking side, height over the floor, forward], shares of the length of a leg; its hold: [toes out, toes down, inner side up].
const KICK := {
	"shot": {"foot": "laces", "v": [11.0, 19.0], "lead": 0.10, "plant": [0.265, -0.07], "back": [0.06, 0.60, -0.66], "back_q": [0.15, 1.95, 0.0], "go": [-0.12, 0.62, 0.86], "go_q": [0.05, -0.40, 0.0], "tf": 0.14, "tl": 0.38, "land": [0.10, 0.20], "body": [
		[-0.24, 0.10, 0.12, 0.04, 0.0, 0.05, 0.0, 0.0, 0.22, 0.02, 0.35, 0.30, 1.1, 0.60, -0.30, 0.9],
		[-0.10, 0.55, 0.22, 0.12, 0.0, 0.10, -0.02, -0.28, 0.12, 0.14, 0.50, 0.75, 0.8, 1.40, -0.75, 0.35],
		[0.00, 0.12, 0.02, 0.26, 0.0, 0.12, -0.05, -0.06, 0.24, 0.26, 0.65, 0.05, 0.6, 1.30, 0.05, 0.40],
		[0.13, -0.38, -0.24, 0.20, 0.0, 0.05, 0.0, 0.26, 0.30, 0.16, 0.85, -0.60, 0.5, 0.95, 0.85, 0.7],
		[0.34, -0.10, 0.02, 0.05, 0.0, 0.05, 0.0, 0.05, 0.22, 0.04, 0.50, -0.20, 0.9, 0.60, 0.30, 0.9]]},
	"pass": {"foot": "inside", "v": [6.0, 10.5], "lead": 0.075, "plant": [0.255, -0.02], "back": [0.05, 0.27, -0.42], "back_q": [0.95, 0.75, 0.0], "go": [-0.02, 0.24, 0.55], "go_q": [1.15, -0.22, 0.0], "tf": 0.13, "tl": 0.32, "land": [0.10, 0.20], "body": [
		[-0.16, 0.10, 0.08, 0.03, 0.0, 0.05, 0.0, 0.0, 0.20, 0.02, 0.40, 0.10, 1.0, 0.55, 0.0, 0.9],
		[-0.08, 0.32, 0.12, 0.08, 0.0, 0.08, 0.0, -0.08, 0.20, 0.08, 0.55, 0.25, 0.9, 0.95, -0.30, 0.6],
		[0.00, 0.20, 0.0, 0.14, 0.0, 0.10, -0.03, 0.0, 0.26, 0.12, 0.60, -0.15, 0.8, 0.90, 0.10, 0.6],
		[0.12, -0.02, -0.08, 0.08, 0.0, 0.06, 0.0, 0.10, 0.24, 0.06, 0.60, -0.35, 0.8, 0.75, 0.40, 0.8],
		[0.30, 0.0, 0.04, 0.02, 0.0, 0.05, 0.0, 0.0, 0.20, 0.0, 0.40, 0.0, 1.0, 0.45, 0.10, 1.0]]},
	"tap": {"foot": "tap", "near": 0.34, "v": [2.2, 3.4], "lead": 0.14, "plant": [0.22, -0.16], "back": [0.02, 0.20, -0.06], "back_q": [0.45, 0.30, 0.0], "go": [0.05, 0.16, 0.34], "go_q": [0.30, -0.05, 0.0], "tf": 0.08, "tl": 0.20, "land": [0.10, 0.16], "body": [
		[-0.20, 0.0, 0.06, 0.02, 0.0, 0.07, 0.0, 0.0, 0.26, 0.02, 0.45, 0.15, 1.0, 0.45, 0.05, 1.0],
		[0.00, 0.08, 0.04, 0.07, 0.0, 0.09, 0.0, -0.03, 0.30, 0.06, 0.60, -0.05, 0.9, 0.70, 0.15, 0.9],
		[0.20, 0.0, 0.06, 0.02, 0.0, 0.07, 0.0, 0.0, 0.26, 0.02, 0.45, 0.10, 1.0, 0.45, 0.10, 1.0]]}}

static func turn(d: Vector3, s: float, e: Array) -> Quaternion:          # a foot held as [out, down, sup] against the way d
	return Quaternion(Vector3.UP, atan2(d.x, d.z)) * Quaternion(Vector3.UP, -s * (e[0] as float)) * Quaternion(Vector3.RIGHT, e[1]) * Quaternion(Vector3.BACK, s * (e[2] as float))
