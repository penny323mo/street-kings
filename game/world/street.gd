class_name Street
extends RefCounted
## What stands in the way in a street, seen from above, in metres: walls that also stop the camera, and small things that only stop the feet. Pure data and geometry; Explore asks it every tick.
## For Tap Seac the list is baked together with the houses (tools/pipeline/world_street.py -> assets/world/street_<place>.json): box [x0, z0, x1, z1, from, up to, stops the camera], round [x, z, radius, height]
const PLAN := {"tapseac": {
	"area": [-19.6, -7.2, 20.2, 58.5], "road": [-46.0, -13.0, 46.0, -7.6],          # where one can walk; where the cars of the avenue drive
	"air": [-19.7, -11.5, 27.4, 58.6],                                                                                            # where the camera may be: also over the avenue and the road
	"spawn": {"": [2.2, 21.6, PI], "court": [2.2, 13.4, PI], "bus": [13.9, 29.4, -2.75], "cage": [0.0, 37.0, 0.0]},
	"crew": {"basketball": [[8.9, 10.9, 0.3], [9.9, 10.5, -0.4], [10.6, 11.4, -1.3]], "football": [[2.3, 41.5, -2.3], [3.3, 40.9, -2.0], [3.7, 42.1, -2.2]]},          # the three who wait for a game: x, z, which way they look
	"bus": [16.6, 29.9], "solid": [[18.1, 26.4, 20.5, 36.0, 0.0, 3.1, 1]],          # where one asks for the bus, and the bus itself: nobody can walk to it, but the camera did stand in it
	"cage": [-13.0, 39.0, 13.0, 54.0],                                                                                             # inside the boards of the football ground
	"birds": [[2.6, 28.4], [-5.4, 24.2], [11.4, 33.6], [-2.4, 33.6]],
	"ball": [3.4, 5.6]}}
const CELL := 3.0
var box: Array = []
var rnd: Array = []
var thick: Array = []                       # [x, z, r]: trunks, piers, the kiosk: they do not stop the camera, it goes round them
var grid := {}                             # cell -> [boxes, rounds] that touch it: only the neighbours are asked
var walls: Array = []                       # those of the boxes that stop the camera
var plan := {}
func _init(place: String) -> void:
	plan = plan_of(place)
	if PLAN.has(place): var d := data(place); box = d.box + plan.get("solid", []); rnd = d.round
	else: box = plan.box.duplicate(); rnd = plan.round.duplicate(); _made(); _cage()
	for i in box.size(): if box[i][4] < 1.8: _note(i, 0, box[i][0], box[i][1], box[i][2], box[i][3])
	for q: Array in box: if not q[6] and q[5] > 2.2 and q[2] - q[0] < 1.6 and q[3] - q[1] < 1.6: thick.append([(q[0] + q[2]) * 0.5, (q[1] + q[3]) * 0.5, maxf(q[2] - q[0], q[3] - q[1]) * 0.5])
	for q: Array in rnd: if q[2] > 0.4 and q[3] > 2.2: thick.append([q[0], q[1], q[2]])
	walls = box.filter(func(q: Array) -> bool: return q[6])
	for i in rnd.size(): var c: Array = rnd[i]; _note(i, 1, c[0] - c[2], c[1] - c[2], c[0] + c[2], c[1] + c[2])
func _note(i: int, k: int, x0: float, z0: float, x1: float, z1: float) -> void:
	for a in range(floori((x0 - 0.6) / CELL), floori((x1 + 0.6) / CELL) + 1): for b in range(floori((z0 - 0.6) / CELL), floori((z1 + 0.6) / CELL) + 1):
		var q := Vector2i(a, b); if not grid.has(q): grid[q] = [[], []]
		grid[q][k].append(i)
## Every other ground: one table each in assets/world/grounds.json, written by hand, read by world_ground.py as well.
static var _grounds := {}
static func grounds() -> Dictionary:
	if _grounds.is_empty(): _grounds = JSON.parse_string(FileAccess.get_file_as_string("res://assets/world/grounds.json")); _grounds.erase("about")
	return _grounds
static func plan_of(place: String) -> Dictionary: return PLAN[place] if PLAN.has(place) else grounds()[place]
static func places() -> Array: return PLAN.keys() + grounds().keys()
## What world_ground.py has built there is in the way as well.
const RAIL := 0.07
func _made() -> void:
	for q: Array in plan.make:
		match q[0]:
			"rail", "posts": box.append([minf(q[1], q[3]) - RAIL, minf(q[2], q[4]) - RAIL, maxf(q[1], q[3]) + RAIL, maxf(q[2], q[4]) + RAIL, 0.0, 1.05 if q[0] == "rail" else 0.9, 0])
			"plant": box.append([q[1], q[2], q[3], q[4], 0.0, 1.1, 0])
			"tree": rnd.append([q[1], q[2], 0.105 * float(q[3]), 4.0])
			"kerb":          # a line at a slant, low: a row of rounds
				var a := Vector2(q[1], q[2]); var b := Vector2(q[3], q[4]); var n := ceili(a.distance_to(b) / 0.45)
				for i in n + 1: var p := a.lerp(b, float(i) / n); rnd.append([p.x, p.y, 0.3, 0.42])
			"stop":
				if q[3] == "e": box.append([q[1] - 0.95, q[2] - 2.2, q[1] - 0.15, q[2] + 2.2, 0.0, 2.5, 0]); rnd.append([q[1] + 0.5, q[2] + 3.0, 0.12, 3.0]); continue
				var s := 1.0 if q[3] == "s" else -1.0; var a: float = q[2] - 0.95 * s; var b: float = q[2] - 0.15 * s; box.append([q[1] - 2.2, minf(a, b), q[1] + 2.2, maxf(a, b), 0.0, 2.5, 0]); rnd.append([q[1] - 3.0 * s, q[2] + 0.5 * s, 0.12, 3.0])          # the shelter with its bench, and the sign on its pole
## The cage of a football ground: boards all round, the goals, and one bay of the near side open.
func _cage() -> void:
	if not plan.has("cage"): return
	var c: Array = plan.cage; var g := gate(plan); var t := 0.1; var m: float = (c[1] + c[3]) * 0.5
	box.append([c[0] - t, c[1] - t, c[2] + t, c[1] + t, 0.0, 4.5, 0]); box.append([c[0] - t, c[3] - t, g.x, c[3] + t, 0.0, 4.5, 0]); box.append([g.y, c[3] - t, c[2] + t, c[3] + t, 0.0, 4.5, 0])
	for x: float in [c[0], c[2]]: var out := -1.0 if x < 0.0 else 1.0; box.append([x - t, c[1], x + t, m - 1.36, 0.0, 4.5, 0]); box.append([x - t, m + 1.36, x + t, c[3], 0.0, 4.5, 0]); box.append([minf(x, x + out), m - 1.45, maxf(x, x + out), m + 1.45, 0.0, 1.8, 0])
## From where to where the open bay reaches, x and y: along the near boards.
static func gate(plan_: Dictionary) -> Vector2: var c: Array = plan_.cage; var w: float = (c[2] - c[0]) / 12.0; var x: float = c[2] - w * float(plan_.gate); return Vector2(x - w + 0.06, x - 0.06)
static func data(place: String) -> Dictionary: return JSON.parse_string(FileAccess.get_file_as_string("res://assets/world/street_%s.json" % place))
## Somebody who stands about is in the way as well.
func add_round(x: float, z: float, r: float) -> void: rnd.append([x, z, r, 1.8]); _note(rnd.size() - 1, 1, x - r, z - r, x + r, z + r)
static func has(place: String) -> bool: return PLAN.has(place) or grounds().has(place)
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
		var s := -signf(side) if absf(was) < 0.08 and (absf(side) > 0.25 or was == 0.0) or absf(side) > need else signf(was); var a := atan2(need, along) * smoothstep(0.4, 1.3, along) + atan2(side, along) * s          # so far that the edge of it lies beside the line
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
## The same, and the round things as well: trunks, piers, a round kiosk.
func hides(a: Vector3, b: Vector3) -> bool:
	if between(a, b): return true
	var p := Vector2(a.x, a.z); var q := Vector2(b.x, b.z); return thick.any(func(t: Array) -> bool: var c := Vector2(t[0], t[1]); return c.distance_to(q) > t[2] and Geometry2D.get_closest_point_to_segment(c, p, q).distance_to(c) < t[2])
## m from the eye p to the nearest thing with an inside (wall, trunk, pier, bench, floor), at most `most`. A fence and a post are not counted: right before the lens they are only a bar over the picture, and what is nearer than cam.near is not drawn.
const FENCE := 0.42                        # m: a tall box no thicker than this is wire and pipes
func room(p: Vector3, most: float) -> float:
	var d := clampf(p.y, 0.0, most)
	for q: Array in box:
		var x := maxf(maxf(q[0] - p.x, p.x - q[2]), 0.0); var z := maxf(maxf(q[1] - p.z, p.z - q[3]), 0.0)
		if x >= d or z >= d or not q[6] and q[5] > 2.0 and q[4] <= 0.0 and minf(q[2] - q[0], q[3] - q[1]) <= FENCE: continue
		d = minf(d, Vector3(x, maxf(maxf(q[4] - p.y, p.y - q[5]), 0.0), z).length())
	for q: Array in rnd: if q[2] > 0.14: var l := maxf(Vector2(p.x - q[0], p.z - q[1]).length() - q[2], 0.0); if l < d: d = minf(d, Vector2(l, maxf(p.y - q[3], 0.0)).length())
	return d
## How far one can see from a towards b, 0..1, before a wall is nearer than r. Only walls count: a post between him and the camera passes by, a camera that jumps for it is worse.
func sight(a: Vector3, b: Vector3, r: float, among: Array = walls) -> float:
	var best := 1.0; var d := b - a; var x0 := minf(a.x, b.x) - r; var x1 := maxf(a.x, b.x) + r; var z0 := minf(a.z, b.z) - r; var z1 := maxf(a.z, b.z) + r
	for q: Array in among:
		if q[0] > x1 or q[2] < x0 or q[1] > z1 or q[3] < z0: continue
		var t0 := 0.0; var t1 := best; var hit := true; var gap := maxf(Vector2(maxf(maxf(q[0] - a.x, a.x - q[2]), 0.0), maxf(maxf(q[1] - a.z, a.z - q[3]), 0.0)).length(), maxf(q[4] - a.y, a.y - q[5])); var w := r if gap <= 0.0 else minf(r, gap - 0.004)          # an eye that push() keeps off a corner by r is nearer than r to both walls: it still stands outside
		for k in 3:
			var lo: float = [q[0] - w, q[4] - w, q[1] - w][k]; var hi: float = [q[2] + w, q[5] + w, q[3] + w][k]
			if absf(d[k]) < 1e-6:
				if a[k] < lo or a[k] > hi: hit = false; break
				continue
			var u := (lo - a[k]) / d[k]; var v := (hi - a[k]) / d[k]; t0 = maxf(t0, minf(u, v)); t1 = minf(t1, maxf(u, v))
			if t0 > t1: hit = false; break
		if hit and w > 0.001:                    # its corners are round, as they are for push(): with square ones somebody who has just passed a corner would see nothing behind him
			var e := Vector2(a.x + d.x * t0, a.z + d.z * t0); var m := Vector2(clampf(e.x, q[0], q[2]), clampf(e.y, q[1], q[3]))
			if absf(e.x - m.x) > 1e-5 and absf(e.y - m.y) > 1e-5:
				var u := Vector2(a.x, a.z) - m; var g := Vector2(d.x, d.z); var aa := g.length_squared(); var bb := u.dot(g); var cc := bb * bb - aa * (u.length_squared() - w * w)
				if cc < 0.0 or aa < 1e-9: continue
				var s0 := (-bb - sqrt(cc)) / aa; if s0 > t1 or (-bb + sqrt(cc)) / aa < t0: continue
				t0 = maxf(t0, s0)
		if hit: best = minf(best, t0)
	return best
