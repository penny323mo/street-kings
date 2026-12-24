class_name Street
extends RefCounted
## What stands in the way in a street, seen from above, in metres: walls that also stop the camera, and small things that only stop the feet. Pure data and geometry; Explore asks it every tick.
## The list is baked together with the houses (tools/pipeline/world_street.py -> assets/world/street_<place>.json): box [x0, z0, x1, z1, from, up to, stops the camera], round [x, z, radius, height]
const PLAN := {"tapseac": {
	"area": [-19.6, -7.2, 20.2, 58.5], "road": [-46.0, -13.0, 46.0, -7.6],          # where one can walk; where the cars of the avenue drive
	"air": [-19.7, -11.5, 27.4, 58.6],                                                                                            # where the camera may be: also over the avenue and the road
	"spawn": {"": [2.2, 21.6, PI], "court": [2.2, 13.4, PI], "bus": [14.6, 29.6, -PI / 2], "cage": [0.0, 37.0, 0.0]},
	"crew": {"basketball": [[8.9, 10.9, 0.3], [9.9, 10.5, -0.4], [10.6, 11.4, -1.3]], "football": [[2.3, 41.5, -2.3], [3.3, 40.9, -2.0], [3.7, 42.1, -2.2]]},          # the three who wait for a game: x, z, which way they look
	"bus": [16.6, 29.9],
	"cage": [-13.0, 39.0, 13.0, 54.0],                                                                                             # inside the boards of the football ground
	"birds": [[2.6, 28.4], [-5.4, 24.2], [11.4, 33.6], [-2.4, 33.6]],
	"ball": [3.4, 5.6]}}
const CELL := 3.0
var box: Array = []
var rnd: Array = []
var thick: Array = []                       # [x, z, r]: trunks, piers, the kiosk: they do not stop the camera, it goes round them
var grid := {}                             # cell -> [boxes, rounds] that touch it: only the neighbours are asked
var plan := {}
func _init(place: String) -> void:
	plan = PLAN[place]; var d := data(place); box = d.box; rnd = d.round
	for i in box.size(): if box[i][4] < 1.8: _note(i, 0, box[i][0], box[i][1], box[i][2], box[i][3])
	for q: Array in box: if not q[6] and q[5] > 2.2 and q[2] - q[0] < 1.6 and q[3] - q[1] < 1.6: thick.append([(q[0] + q[2]) * 0.5, (q[1] + q[3]) * 0.5, maxf(q[2] - q[0], q[3] - q[1]) * 0.5])
	for q: Array in rnd: if q[2] > 0.4 and q[3] > 2.2: thick.append([q[0], q[1], q[2]])
	for i in rnd.size(): var c: Array = rnd[i]; _note(i, 1, c[0] - c[2], c[1] - c[2], c[0] + c[2], c[1] + c[2])
func _note(i: int, k: int, x0: float, z0: float, x1: float, z1: float) -> void:
	for a in range(floori((x0 - 0.6) / CELL), floori((x1 + 0.6) / CELL) + 1): for b in range(floori((z0 - 0.6) / CELL), floori((z1 + 0.6) / CELL) + 1):
		var q := Vector2i(a, b); if not grid.has(q): grid[q] = [[], []]
		grid[q][k].append(i)
static func data(place: String) -> Dictionary: return JSON.parse_string(FileAccess.get_file_as_string("res://assets/world/street_%s.json" % place))
## Somebody who stands about is in the way as well.
func add_round(x: float, z: float, r: float) -> void: rnd.append([x, z, r, 1.8]); _note(rnd.size() - 1, 1, x - r, z - r, x + r, z + r)
static func has(place: String) -> bool: return PLAN.has(place)
## The nearest place to p where a body of radius r touches nothing. Three rounds settle a corner; what is left over is a hair's breadth.
func push(p: Vector2, r: float) -> Vector2:
	for _i in 3:
		var was := p; var near: Array = grid.get(Vector2i(floori(p.x / CELL), floori(p.y / CELL)), [[], []])
		for i: int in near[0]:
			var b: Array = box[i]; var q := Vector2(clampf(p.x, b[0], b[2]), clampf(p.y, b[1], b[3])); var v := p - q; var l := v.length()
			if l >= r: continue
			if l > 0.0001: p = q + v / l * r; continue
			var o := [p.x - b[0], b[2] - p.x, p.y - b[1], b[3] - p.y]; var m := o.find(o.min())          # inside: out by the shortest way
			p = [Vector2(b[0] - r, p.y), Vector2(b[2] + r, p.y), Vector2(p.x, b[1] - r), Vector2(p.x, b[3] + r)][m]
		for i: int in near[1]: var c: Array = rnd[i]; var v := p - Vector2(c[0], c[1]); var l := v.length(); if l < c[2] + r: p = Vector2(c[0], c[1]) + (v / l if l > 0.0001 else Vector2(1, 0)) * (c[2] + r)
		if p.distance_squared_to(was) < 1e-8: break
	return p
func free_at(p: Vector2, r: float) -> bool: return push(p, r).distance_to(p) < 0.001
## So that no trunk stands between the camera and him, or round it: x how far it goes round him, in radians, y how far behind him it may stand. Close behind him it goes round the thing, further off it stays in front of it.
## back: from him to the camera. was: the way it goes round now; it keeps to that side as long as it can.
func dodge(o: Vector2, back: Vector2, far: float, was: float) -> Vector2:
	var best := Vector2(0.0, far); var rt := Vector2(-back.y, back.x)
	for q: Array in thick:
		var v := Vector2(q[0], q[1]) - o; var along := v.dot(back); var side := v.dot(rt); var need: float = q[2] + 0.36
		if along < 0.4 or along > far + need or absf(side) > need * 2.5: continue
		if along - need > 2.4: best.y = minf(best.y, lerpf(along - need, far, smoothstep(need * 0.8, need * 1.25, absf(side)))); continue
		var s := -signf(side) if absf(side) > 0.25 or was == 0.0 else signf(was); var a := atan2(need, along) * smoothstep(0.4, 1.3, along) + atan2(side, along) * s          # so far that the edge of it lies beside the line
		if a > absf(best.x): best.x = a * s
	best.x = clampf(best.x, -1.0, 1.0); return best
## Does something stand in the line from a to b? Boards, walls, the kiosk; not a post one looks past, nor what b itself stands or lies on.
func between(a: Vector3, b: Vector3) -> bool:
	for q: Array in box:
		if maxf(q[2] - q[0], q[3] - q[1]) < 0.7 or b.x > q[0] and b.x < q[2] and b.z > q[1] and b.z < q[3]: continue
		var lo := 0.0; var hi := 1.0; var d := b - a; var from := [q[0], q[4], q[1]]; var to := [q[2], q[5], q[3]]
		for k in 3:
			if absf(d[k]) < 1e-6:
				if a[k] < from[k] or a[k] > to[k]: hi = -1.0
				continue
			var u: float = (from[k] - a[k]) / d[k]; var v: float = (to[k] - a[k]) / d[k]; lo = maxf(lo, minf(u, v)); hi = minf(hi, maxf(u, v))
		if lo < hi: return true
	return false
## How far one can see from a towards b, 0..1, before a wall is nearer than r. Only walls count: a post between him and the camera passes by, a camera that jumps for it is worse.
func sight(a: Vector3, b: Vector3, r: float) -> float:
	var best := 1.0; var d := b - a
	for q: Array in box:
		if not q[6]: continue
		var t0 := 0.0; var t1 := best; var hit := true
		for k in 3:
			var lo: float = [q[0] - r, q[4] - r, q[1] - r][k]; var hi: float = [q[2] + r, q[5] + r, q[3] + r][k]
			if absf(d[k]) < 1e-6:
				if a[k] < lo or a[k] > hi: hit = false; break
				continue
			var u := (lo - a[k]) / d[k]; var v := (hi - a[k]) / d[k]; t0 = maxf(t0, minf(u, v)); t1 = minf(t1, maxf(u, v))
			if t0 > t1: hit = false; break
		if hit: best = minf(best, t0)
	return best
