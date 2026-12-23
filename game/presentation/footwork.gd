class_name Footwork
extends RefCounted
## Authored footwork and body carriage of the dribble moves (CR-021). Written as numbers, not taken from a motion clip: where each foot lands, how low the hips go, how the trunk turns.
## A foot on the floor keeps its place in the world; it only travels in a step. Everything is mirrored with the side of the move.
const Act := PlayerSim.Act
## trunk: [time 0..1, turn, bend forward, lean, hips down (share of hip height), hips sideways m]    steps: [foot (1 = on the side the move goes to, -1 = the other), from, to, sideways m, forward m, lift m]
const M := {
	Act.CROSS: {"trunk": [[0.0, -0.10, 0.20, -0.10, 0.10, 0.0], [0.28, -0.42, 0.42, -0.30, 0.26, -0.16], [0.62, 0.40, 0.44, 0.24, 0.24, 0.14], [1.0, 0.10, 0.25, 0.05, 0.10, 0.0]],
		"steps": [[-1, 0.0, 0.32, -0.42, 0.12, 0.07], [1, 0.32, 0.74, 0.42, 0.20, 0.09]]},
	Act.LEGS: {"trunk": [[0.0, 0.0, 0.25, 0.0, 0.12, 0.0], [0.35, -0.44, 0.54, -0.06, 0.24, 0.0], [0.70, 0.40, 0.50, 0.06, 0.22, 0.0], [1.0, 0.0, 0.28, 0.0, 0.10, 0.0]],
		"steps": [[1, 0.0, 0.30, 0.20, 0.44, 0.10], [-1, 0.05, 0.36, -0.22, -0.30, 0.05], [1, 0.76, 1.0, 0.22, 0.08, 0.06]]},
	Act.BEHIND: {"trunk": [[0.0, 0.0, 0.14, 0.0, 0.08, 0.0], [0.35, -0.62, 0.10, -0.20, 0.14, -0.10], [0.70, 0.55, 0.20, 0.26, 0.16, 0.12], [1.0, 0.12, 0.24, 0.04, 0.10, 0.0]],
		"steps": [[-1, 0.0, 0.30, -0.20, 0.36, 0.09], [1, 0.40, 0.74, 0.35, 0.30, 0.09]]},
	Act.INOUT: {"trunk": [[0.0, 0.0, 0.25, 0.0, 0.12, 0.0], [0.30, -0.45, 0.40, -0.34, 0.22, -0.14], [0.60, 0.42, 0.42, 0.34, 0.24, 0.16], [1.0, 0.10, 0.28, 0.06, 0.10, 0.0]],
		"steps": [[-1, 0.0, 0.32, -0.38, 0.14, 0.08], [1, 0.30, 0.68, 0.44, 0.22, 0.09], [-1, 0.64, 0.96, -0.12, 0.34, 0.08]]},
	Act.HESI: {"trunk": [[0.0, 0.0, 0.20, 0.0, 0.08, 0.0], [0.22, 0.20, -0.12, 0.05, -0.02, 0.0], [0.52, -0.16, -0.16, -0.05, -0.02, 0.0], [0.80, 0.10, 0.52, 0.0, 0.24, 0.0], [1.0, 0.0, 0.42, 0.0, 0.16, 0.0]],
		"steps": [[1, 0.0, 0.16, 0.16, 0.12, 0.05], [-1, 0.16, 0.32, -0.18, 0.10, 0.05], [1, 0.32, 0.50, 0.18, 0.22, 0.05], [-1, 0.62, 0.94, -0.16, 0.50, 0.10]]},
	Act.HOP: {"trunk": [[0.0, 0.0, 0.25, 0.0, 0.14, 0.0], [0.26, -0.25, 0.60, 0.0, 0.30, 0.0], [0.60, 0.30, 0.78, 0.0, 0.26, 0.0], [1.0, 0.0, 0.50, 0.0, 0.14, 0.0]],
		"steps": [[-1, 0.0, 0.22, -0.16, -0.20, 0.05], [1, 0.14, 0.52, 0.12, 0.34, 0.12], [-1, 0.44, 0.84, -0.12, 0.34, 0.12], [1, 0.76, 1.0, 0.12, 0.26, 0.10]]},
	Act.STEPBACK: {"trunk": [[0.0, 0.0, 0.30, 0.0, 0.16, 0.0], [0.24, 0.30, 0.50, 0.10, 0.28, 0.0], [0.55, 0.0, -0.10, 0.0, 0.06, 0.0], [0.80, 0.0, 0.16, 0.0, 0.20, 0.0], [1.0, 0.0, 0.14, 0.0, 0.12, 0.0]],
		"steps": [[1, 0.0, 0.24, 0.18, 0.46, 0.08], [-1, 0.26, 0.58, -0.20, -0.34, 0.14], [1, 0.40, 0.72, 0.20, 0.02, 0.16], [-1, 0.76, 0.98, -0.18, -0.04, 0.04]]},
	Act.SIDE: {"trunk": [[0.0, -0.10, 0.25, -0.10, 0.16, 0.0], [0.24, -0.30, 0.42, -0.36, 0.30, -0.20], [0.56, 0.15, 0.18, 0.34, 0.12, 0.10], [0.80, 0.10, 0.34, -0.14, 0.26, 0.10], [1.0, 0.0, 0.24, 0.0, 0.12, 0.0]],
		"steps": [[-1, 0.0, 0.20, -0.38, 0.04, 0.05], [1, 0.12, 0.62, 0.46, 0.06, 0.16], [-1, 0.42, 0.90, -0.16, 0.06, 0.16]]},
	Act.BULL: {"trunk": [[0.0, 0.0, 0.30, 0.0, 0.18, 0.0], [0.22, 0.55, 0.52, 0.18, 0.32, 0.0], [0.62, 0.80, 0.62, 0.26, 0.28, 0.0], [1.0, 0.10, 0.36, 0.04, 0.14, 0.0]],
		"steps": [[-1, 0.0, 0.22, -0.26, -0.20, 0.04], [1, 0.20, 0.48, 0.22, 0.60, 0.10], [-1, 0.48, 0.76, -0.24, 0.52, 0.10], [1, 0.76, 1.0, 0.20, 0.42, 0.08]]},
	Act.POST: {"trunk": [[0.0, 0.0, 0.25, 0.0, 0.14, 0.0], [0.25, 0.10, 0.34, 0.10, 0.28, 0.0], [0.45, -0.10, 0.02, -0.10, 0.20, 0.0], [0.62, 0.10, 0.34, 0.10, 0.30, 0.0], [0.85, -0.10, 0.02, -0.10, 0.20, 0.0], [1.0, 0.0, 0.22, 0.0, 0.12, 0.0]],
		"steps": [[1, 0.0, 0.24, 0.42, -0.06, 0.07], [-1, 0.20, 0.44, -0.42, -0.10, 0.07], [1, 0.46, 0.66, 0.42, -0.16, 0.06], [-1, 0.64, 0.86, -0.40, -0.16, 0.06]]}}
const BIG := [1.35, 1.15, 1.35, 1.12, 1.45]           # street style: turn, bend, lean, how low, how far the hips swing (CR-026 R10)
const WIDE := 1.22                            # the same for the steps to the side
var act := -1                                 # the move shown now
var w := 0.0                                  # how far it has taken over from the running clips
var side := 1.0
var trunk := [0.0, 0.0, 0.0, 0.0, 0.0]
var at: Array[Vector3] = [Vector3.INF, Vector3.INF]         # ankles in the world, left and right
var swing := [{}, {}]
var on := false                               # a move is running: the feet are this script's
var hip := 0.0                                # smoothed hip height, 0 = not started
var u := 0.0
var t0 := 0
var span := 20.0                              # ticks of the running move

## Call once a frame before the pose is built. sole: where the ankles are now.
func follow(p: PlayerSim, alpha: float, dt: float) -> void:
	var next: bool = on and act >= 0 and p.info.get("wait", false) and not p.air          # the next move, a shot or a pass is asked for but has not begun: this one goes on to its end, he does not stand up in between (CR-029 D3)
	if next and not M.has(p.act) and u >= 1.0 and p.info.get("fin", "shot") != "shot" and p.pos.length() > 4.3: next = false          # still a long way to the rim: he runs
	on = next or M.has(p.act) and not p.info.get("wait", false) and not p.air
	if next: u = minf(1.0, u + dt * 60.0 / span)
	elif on:
		if act != p.act or p.t < t0: act = p.act; swing = [{}, {}]; side = signf(p.info.get("side", 1.0)); if side == 0.0: side = 1.0
		t0 = p.t; span = float(p.act_len); u = clampf((p.t + alpha) / span, 0.0, 1.0)
	w = move_toward(w, 1.0 if on else 0.0, dt * (11.0 if on else 7.0))
	if not on: at = [Vector3.INF, Vector3.INF]
	if w <= 0.0: act = -1; t0 = 0; hip = 0.0; return
	if act < 0 or not on: return
	var k: Array = M[act].trunk; var i := 0
	while i < k.size() - 2 and u > k[i + 1][0]: i += 1
	var f := smoothstep(0.0, 1.0, clampf((u - k[i][0]) / maxf(k[i + 1][0] - k[i][0], 0.01), 0.0, 1.0))
	for j in 5: var want: float = lerpf(k[i][j + 1], k[i + 1][j + 1], f) * (side if j in [0, 2, 4] else 1.0) * (BIG[j] as float); trunk[j] = lerpf(trunk[j], want, 1.0 - exp(-dt * 24.0))          # one move flows into the next

## Where ankle k (0 left, 1 right) belongs. now: where the clip has it.
func ankle(k: int, now: Vector3, pos: Vector3, fw: Vector3, rt: Vector3, vel: Vector3, floor_y: float, dt: float, ticks: float) -> Vector3:
	if at[k] == Vector3.INF: at[k] = now
	if act < 0: return now
	var me := 1 if (k == 1) == (side > 0.0) else -1; var steps: Array = M[act].steps; var s: Dictionary = swing[k]
	if s.is_empty():
		for st: Array in steps: if st[0] == me and u >= st[1] and u < st[2]: s = {"from": at[k], "a": st[1], "b": st[2], "x": st[3] * side * WIDE, "z": st[4], "l": st[5] * 1.25}
		var stand := pos + rt * (0.17 if k == 1 else -0.17)                 # left behind by the body: one more step
		if s.is_empty() and Vector2(at[k].x - stand.x, at[k].z - stand.z).length() > 0.47 and (swing[1 - k] as Dictionary).is_empty(): s = {"from": at[k], "a": u, "b": u + 0.20, "x": 0.17 if k == 1 else -0.17, "z": 0.12, "l": 0.08}
	if not s.is_empty():
		var q := clampf((u - s.a) / maxf(s.b - s.a, 0.01), 0.0, 1.0); if w < 1.0 and u >= 1.0: q = 1.0
		var to: Vector3 = pos + rt * s.x + fw * s.z + vel * (s.b - u) * ticks / 60.0; to.y = floor_y
		if s.has("to"): to = s.to
		elif q > 0.55: s["to"] = to                     # the last part of a step no longer changes its mind
		var e := lerpf(minf(q / 0.88, 1.0), smoothstep(0.0, 0.88, q), 0.45)            # over its place a little before it is down: no slide on landing
		var was := at[k]; var next: Vector3 = (s.from as Vector3).lerp(to, e); var go := Vector2(next.x - was.x - vel.x * dt, next.z - was.z - vel.z * dt); var most := 7.0 * dt; var late := go.length() > most       # no leg swings faster than this past the body
		if late: go = go.normalized() * most; next.x = was.x + vel.x * dt + go.x; next.z = was.z + vel.z * dt + go.y
		at[k] = next; at[k].y = lerpf(s.from.y, floor_y, minf(q * 3.0, 1.0)) + maxf(s.l, 0.06) * minf(1.0, minf(q * 7.0, (1.0 - q) * 6.0)) * (0.55 + 0.45 * sin(PI * q))
		if late: at[k].y = maxf(at[k].y, floor_y + 0.03)
		elif q >= 1.0: s = {}
		swing[k] = s
	else: at[k].y = lerpf(at[k].y, floor_y, 1.0 - exp(-dt * 30.0))
	return at[k]
