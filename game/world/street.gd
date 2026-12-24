class_name Street
extends RefCounted
## What stands in the way in a street, seen from above, in metres: walls that also stop the camera, and small things that only stop the feet. Pure data and geometry; Explore asks it every tick.
## box: [x0, z0, x1, z1, height, stops the camera]   round: [x, z, radius, height]
const PLAN := {"tapseac": {
	"box": [
		[-13.3, -7.4, 13.3, -7.0, 4.3, true], [13.0, -7.4, 13.4, 12.35, 4.3, true], [-10.2, -7.4, -9.8, 12.85, 4.3, true],          # the three walls of the ground, open towards the street
		[-8.45, -6.9, 8.45, -4.2, 1.3, false], [10.35, -2.1, 13.2, 9.3, 1.3, false],                                               # the benches
		[-32.0, -9.0, -19.3, 10.2, 9.0, true], [20.2, -8.0, 34.0, 16.0, 10.0, true], [-34.0, 19.4, 34.0, 22.0, 4.3, true],         # hall, school, the wall towards the hill
		[-10.2, 12.8, -9.8, 19.5, 4.3, true], [13.0, 12.3, 13.4, 19.5, 4.3, true]],                                              # railings; the camera stays inside as well, the outside of the walls is not built
	"round": [[-14.5, -5.6, 0.62, 4.0], [16.3, -5.4, 0.62, 4.0], [-14.1, 6.5, 0.62, 4.0], [17.1, 10.5, 0.62, 4.0], [0.0, -2.2, 0.24, 3.4], [-11.6, -6.1, 0.72, 11.0], [11.9, -6.1, 0.72, 11.0]],
	"area": [-9.8, -7.0, 13.0, 19.4],
	"spawn": {"": [3.6, 13.2, PI], "court": [3.6, 13.2, PI], "back": [2.0, 17.4, PI]},
	"crew": [[8.9, 10.9, 0.3], [9.9, 10.5, -0.4], [10.6, 11.4, -1.3]],                                                             # the three who wait for a game: x, z, which way they look
	"ball": [3.4, 5.6]}}
const CELL := 3.0
var box: Array = []
var rnd: Array = []
var grid := {}                             # cell -> [boxes, rounds] that touch it: only the neighbours are asked
var plan := {}
func _init(place: String) -> void:
	plan = PLAN[place]; box = plan.box.duplicate(true); rnd = plan.round.duplicate(true)
	for i in box.size(): _note(i, 0, box[i][0], box[i][1], box[i][2], box[i][3])
	for i in rnd.size(): var c: Array = rnd[i]; _note(i, 1, c[0] - c[2], c[1] - c[2], c[0] + c[2], c[1] + c[2])
func _note(i: int, k: int, x0: float, z0: float, x1: float, z1: float) -> void:
	for a in range(floori((x0 - 0.6) / CELL), floori((x1 + 0.6) / CELL) + 1): for b in range(floori((z0 - 0.6) / CELL), floori((z1 + 0.6) / CELL) + 1):
		var q := Vector2i(a, b); if not grid.has(q): grid[q] = [[], []]
		grid[q][k].append(i)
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
## How far one can see from a towards b, 0..1, before a wall is nearer than r. Only walls count: a post between him and the camera passes by, a camera that jumps for it is worse.
func sight(a: Vector3, b: Vector3, r: float) -> float:
	var best := 1.0; var d := b - a
	for q: Array in box:
		if not q[5]: continue
		var t0 := 0.0; var t1 := best; var hit := true
		for k in 3:
			var lo: float = [q[0] - r, -1.0, q[1] - r][k]; var hi: float = [q[2] + r, q[4] + r, q[3] + r][k]
			if absf(d[k]) < 1e-6:
				if a[k] < lo or a[k] > hi: hit = false; break
				continue
			var u := (lo - a[k]) / d[k]; var v := (hi - a[k]) / d[k]; t0 = maxf(t0, minf(u, v)); t1 = minf(t1, maxf(u, v))
			if t0 > t1: hit = false; break
		if hit: best = minf(best, t0)
	return best
