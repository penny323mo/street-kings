class_name AwayTags
extends RefCounted
## Team-mates outside the picture (CR-055): while my team attacks, their name stands at the edge with an arrow towards them, bright when a pass would go to them.
const SIZE := 17
const TALL := 15.0                          # half of the height of a tag
const FAR := 90.0                           # further than this it does not slide
const TIP := 15.0                           # room round it for the arrow
var shown := PackedFloat32Array()           # how clearly, 0 to 1
var at := PackedVector2Array()              # where it stands
var out := PackedByteArray()                # outside the picture at this moment
var aim_ := PackedVector2Array()            # the way to him

## Where somebody is on the canvas, also when he is behind the camera.
static func spot(cam: Camera3D, p: Vector3, full: Rect2) -> Vector2:
	if not cam.is_position_behind(p): return cam.unproject_position(p)
	var l := cam.global_transform.affine_inverse() * p; return full.get_center() + Vector2(l.x, -l.y).normalized() * 3000.0
## The place of a tag of width w for somebody at q: always on the rim of the zone, slid along it past the buttons. Further in, it would read as the name of whoever stands there.
## keep: [centre, radius] of what has to stay free. near: where the tag stands now, so that it does not change sides for a trifle
static func place(q: Vector2, w: float, zone: Rect2, keep: Array, near := Vector2.INF) -> Vector2:
	var h := Vector2(w / 2.0 + TIP, TALL + TIP); var z := zone.grow_individual(-h.x, -h.y, -h.x, -h.y); var p := q.clamp(z.position, z.end); var best := p; var least := INF
	for e in 4:
		var ax := int(e > 1); var lie := 1 - ax                  # top and bottom: it slides sideways; left and right: up and down
		var line: float = z.position[lie] if e % 2 == 0 else z.end[lie]; var stops := PackedFloat32Array([p[ax]]); var shut := PackedVector2Array()
		for c: Array in keep:
			var o: Vector2 = c[0]; var r: float = c[1]; var away := maxf(absf(o[lie] - line) - h[lie], 0.0)
			if away >= r: continue
			var l := h[ax] + sqrt(r * r - away * away) + 0.5; shut.append(Vector2(o[ax] - l, o[ax] + l)); stops.append(o[ax] - l); stops.append(o[ax] + l)
		for s in stops:
			var free := s >= z.position[ax] and s <= z.end[ax]
			for c in shut: free = free and (s <= c.x + 0.01 or s >= c.y - 0.01)
			if not free: continue
			var t := Vector2.ZERO; t[ax] = s; t[lie] = line; var cost := t.distance_to(p) + (0.3 * t.distance_to(near) if near != Vector2.INF else 0.0)
			if cost < least: least = cost; best = t
	return best
func step(run: MatchRunner, view: MatchView, full: Rect2, zone: Rect2, keep: Array, dt: float) -> void:
	var m := run.sim; var n := m.players.size(); if shown.size() != n: shown.resize(n); shown.fill(0.0); at.resize(n); aim_.resize(n); out.resize(n); out.fill(0)
	if view.focus >= 0: shown.fill(0.0); return             # the camera is at a face for a signature move
	var play := run.human >= 0 and m.phase == MatchSim.Phase.LIVE and m.offense == m.players[maxi(run.human, 0)].team
	for i in n:
		if i == run.human or m.players[i].team != m.players[maxi(run.human, 0)].team: shown[i] = 0.0; continue
		var q := spot(view.cam, view.chars[i].position + Vector3(0, view.chars[i].height * 0.55, 0), full); var head := spot(view.cam, view.chars[i].position + Vector3(0, view.chars[i].height, 0), full); var room := full.grow(-8.0 if out[i] else 0.0); out[i] = int(not room.has_point(q) and not room.has_point(head));          # head and body: one who is half seen has his mark over the head
		var on := play and out[i] == 1
		if out[i]:
			var to := place(q, Kit.width(_name(m, i), SIZE), zone, keep, at[i] if shown[i] > 0.0 else Vector2.INF); var far := at[i].distance_to(to) > FAR
			if shown[i] <= dt * 6.0: at[i] = to
			elif far: on = false                        # to another side of the buttons: it goes out and comes back there, it does not fly across them
			else: at[i] = at[i].lerp(to, 1.0 - exp(-dt * 12.0))
		aim_[i] = (q - at[i]).normalized()          # also while it fades and he runs back into the picture
		shown[i] = move_toward(shown[i], float(on), dt * 6.0)
static func _name(m: MatchSim, i: int) -> String: return Roster.title(m.players[i].data.id)
func draw(c: CanvasItem, m: MatchSim, aimed: PackedFloat32Array) -> void:
	for i in shown.size():
		var k := shown[i]; if k <= 0.01: continue
		var t := _name(m, i); var h := Vector2(Kit.width(t, SIZE) / 2.0 + 10.0, TALL); var hot: float = aimed[i] if i < aimed.size() else 0.0; var d := aim_[i]; var r := Rect2(at[i] - h, h * 2.0)
		Kit.panel(c, r.grow(2.0), Color(Kit.INK, 0.85 * k)); Kit.panel(c, r, Color(Kit.INK.lerp(Kit.TEAL, hot), (0.55 + 0.45 * hot) * k)); Kit.text(c, t, at[i], SIZE, Color(Kit.MIST, k))
		var far := minf(h.x / maxf(absf(d.x), 0.01), h.y / maxf(absf(d.y), 0.01)); var tip := at[i] + d * (far + 13.0); var s := d.orthogonal(); var b := at[i] + d * (far + 1.0)
		Ink.tri(c, b + s * 10.0, b - s * 10.0, tip + d * 2.0, Color(Kit.INK, k)); Ink.tri(c, b + s * 7.0, b - s * 7.0, tip - d, Color(Kit.TEAL.lightened(0.25 * hot), k))
		if m.players[i].calling > 0: Kit.text(c, "!", at[i] - Vector2(0, TALL + 12.0), 24, Color(Kit.GOLD, k), null, 1, 5)
