class_name BallPath
extends RefCounted
## A free ball is drawn round the bodies it brushes, never through them (CR-046). The simulation knows where a man stands, not where his knees are, and lets a pass slip past the man who guards the passer:
## the picture shows how. The nearest point between the path of the ball and a limb gives the side and how far it has to give way; it bends out before the limb and back after it, without a corner.
const PART := [[13, 14, 0.080], [16, 17, 0.080], [14, 15, 0.055], [17, 18, 0.055], [0, 3, 0.125], [3, 4, 0.10]]          # bones and radius at 1.85 m: thighs, shins, trunk, head; the head goes on above its bone
const CROWN := 0.10
const SPAN := 0.75                          # m before and after the limb over which the path bends
const RATE := 9.0                           # m/s, the most it moves aside; a fast pass bends as fast as it flies
const HELD := 2.5                           # in the hands, which go with it
var off := Vector3.ZERO
var coming := {}                            # players the ball has been on its way to: it does not swerve from the man who has just let it go

## mine: who holds it (his own chest is seen to by Joints.beside), or -1. to: who gets it: it comes to his chest, not into it.
func step(b: Vector3, v: Vector3, anims: Array[Animator], players: Array[PlayerSim], mine: int, to: int, dt: float) -> Vector3:
	var want := Vector3.ZERO
	if mine >= 0: coming.clear()
	for i in anims.size():
		var gp := anims[i].gp; var p := players[i]
		if i == mine or b.distance_squared_to(gp[2]) > 4.0: coming.erase(i); continue
		var rel := v - Vector3(p.vel.x, p.vy if p.air else 0.0, p.vel.y); var hs: float = p.data.height / 1.85; var most := 0.0; var push := Vector3.ZERO; var ahead := -9.0; var deep := 0.0; var out := Vector3.ZERO
		var d := rel.normalized() if rel.length() > 0.3 else Vector3.DOWN
		for q: Array in PART:
			var a: Vector3 = gp[q[0]]; var e: Vector3 = gp[q[1]]; if q[1] == 4: e += anims[i].g[4] * Vector3(0, CROWN * hs, 0)
			var r: float = q[2] * hs + Court.R + 0.015
			var gap := b - Geometry3D.get_closest_point_to_segment(b, a, e); var g_ := gap.length()          # it is in him now: straight out
			if r - g_ > deep and g_ > 0.01: deep = r - g_; out = gap / g_ * deep
			if mine >= 0 or i == to: continue
			var c := Geometry3D.get_closest_points_between_segments(b - d * SPAN, b + d * SPAN, a, e); var miss: Vector3 = c[0] - c[1]; var l := miss.length()
			if l >= r: continue
			var along := (c[0] - b).dot(d); ahead = maxf(ahead, along); var k := cos(PI * 0.5 * clampf(along / SPAN, -1.0, 1.0)); k *= k * (r - l)
			if k > most: most = k; push = (miss / l if l > 0.01 else d.cross(Vector3.UP).normalized()) * k
		if ahead > 0.02: coming[i] = true
		want += push if coming.has(i) and most > deep else out
	want = want.limit_length(0.32) * (1.0 if b.y < 2.55 else smoothstep(0.30, 0.60, Vector2(b.x, b.z).length()))          # in the net it hangs where the cords hold it
	off = off.move_toward(want, (HELD if mine >= 0 else maxf(RATE, v.length() * 1.3)) * dt); return off
