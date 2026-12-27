class_name Party
extends FbRunner
## The winners of a match seen from the front, in basketball (CR-132) and in football (CR-133). When the deciding basket or goal has been seen the picture cuts to them: they come running, stand together, the hero in front, and each does his cheer.
## The figures, their clothes and the court are those of the match. How they run and what they do is football's (FbAnimator), on a pitch without ball and opponents; after a cut nobody sees that another system moves them. The match is over and knows nothing of it.
const COURT := 5.4                           # where the hero stands, z: under the basket he scored in
const PITCH := 0.2                           # and in football: in the circle in the middle
const SPOTS := [Vector2(0.0, 0.0), Vector2(-1.42, -0.70), Vector2(1.42, -0.70)]          # from there
const FROM := [Vector2(0.5, -3.3), Vector2(-3.4, -3.0), Vector2(3.5, -3.1)]
const LENS := Vector3(0.6, 1.5, 1.9)       # they look at the ball if they have nothing else to do; it is held up here, before the camera, and never drawn
const LAST := 166                            # ticks; then they only stand: FbSim would kick off again
const BACK := -3.0                           # who has not won and stands in front of this line is not in the picture
var mid := COURT
var words := true                            # the plate of the last basket stands on the right
var men: Array[int] = []                     # in the match, the hero first
var figures: Array[FbAnimator] = []
var n := 0
var left := 0.0
var t := 0.0
var gaze := LENS
var last := LAST
var aside := 0.0                             # m the picture is moved to the right of them
## Whoever scored the deciding basket (last, -1: none did), or else the most points of those who have won.
static func hero(m: MatchSim, last: int) -> int:
	if last >= 0 and m.players[last].team == m.winner: return last
	var b := -1
	for p in m.players: if p.team == m.winner and (b < 0 or m.stats[p.id].pts > m.stats[b].pts): b = p.id
	return b
func gather(who: Array) -> void:
	set_physics_process(false); var lv := []; for i in who.size(): lv.append(3)
	start(who, [], lv, 7, {"free": true, "time": 9999.0}); running = false
	for j in sim.players.size(): var p := sim.players[j]; var d: Vector2 = ((SPOTS[j] as Vector2) - FROM[j]).normalized(); p.pos = (FROM[j] as Vector2) + Vector2(0, mid); p.face = FbPitch.yaw(d); p.look = p.face; p.vel = d * 3.4; p.start(FbPlayer.Act.CELEBRATE, 150)
	sim.owner = -1; sim.phase = FbSim.Phase.GOAL; sim.phase_t = 0; _snap(); _snap()
func tick() -> void:
	_snap(); if n == last: sim.phase = FbSim.Phase.LIVE; for p in sim.players: p.finish()
	for j in sim.players.size():
		var it: FbIntent = intents[j]; it.clear(); var to: Vector2 = (SPOTS[(j + shift) % men.size()] as Vector2) + Vector2(0, mid) - sim.players[j].pos
		if n < 70 and to.length() > 0.22: it.move = to.limit_length(1.0)
	sim.ball.pos = gaze + Vector3(0, 0, mid); sim.ball.vel = Vector3.ZERO; sim.step(intents); ball_now = sim.ball.pos; sim.events.clear(); n += 1
# ---- before the camera of Studio (CR-136): they do not come running, they stand there and do it again and again ----
var who: Array = []                          # their ids
var shift := 0                               # who stands in the middle: the men move on by so many places
func stand(v: Node3D, ids: Array) -> void:
	who = ids; for j in ids.size(): men.append(j)
	gather(ids.map(Roster.by_id)); for j in ids.size(): var f := FbAnimator.new(v.chars[j]); figures.append(f); f.pup.setup(j, 0, sim.players[j].data); v.chars[j].expression(1)
	again()
func again() -> void:
	n = 0; left = 0.0; sim.phase = FbSim.Phase.LIVE
	for j in men.size():
		var p := sim.players[j]; var at: Vector2 = SPOTS[(j + shift) % men.size()]; p.finish(); p.pos = at + Vector2(0, mid); p.vel = Vector2.ZERO; p.face = FbPitch.yaw(Vector2(-at.x * 0.12, 1.0)); p.look = p.face; figures[j].style = get_parent().style if get_parent().style != "" else Cheers.of(who[j])
	for k in 2: _snap(); sim.step(intents); sim.events.clear()
	sim.phase = FbSim.Phase.GOAL; sim.phase_t = 0; for j in men.size(): var f := figures[j]; f.cheer = 1; f.cheered = false; f.stood = 0.0; f.plan.on = false; sim.players[j].start(FbPlayer.Act.CELEBRATE, 150)
	_snap(); _snap()
# ---- in the match: v is its MatchView or FbView ----
func begin(v: Node3D, first: int) -> void:
	var m: Variant = v.run.sim; men = [first]; for p: Variant in m.players: if p.team == m.winner and p.id != first: men.append(p.id)
	gather(men.map(func(i: int) -> Dictionary: return Roster.by_id(m.players[i].data.id)))
	for j in men.size():
		var c: CharModel = v.chars[men[j]]; var f := FbAnimator.new(c); figures.append(f); f.pup.setup(j, m.winner, m.players[men[j]].data); f.cheer = 1; if m.winner == 0 and v.run.human >= 0: f.style = Cheers.of(m.players[men[j]].data.id)
		c.expression(1)
	step(v, 1.0 / 60.0); for i: int in v.chars.size(): v.chars[i].visible = seen(v, i)          # in the picture of the cut they are there already
func step(v: Node3D, dt: float) -> void:
	t += dt; left = minf(left + dt * 60.0, 4.0); while left >= 1.0: left -= 1.0; tick()
	for j in men.size():
		var c: CharModel = v.chars[men[j]]; var at := pos_of(j, left); var f := face_of(j, left); c.position = at; c.rotation.y = f; figures[j].picture(sim, sim.players[j], at, f, ball_at(left), left, dt, false, true)
		if v is MatchView: v.rings[men[j]].position = Vector3(at.x, 0.012, at.z); v.rings[men[j]].scale = Vector3.ONE * clampf(1.0 - at.y * 0.45, 0.4, 1.0)
func seen(v: Node3D, i: int) -> bool: return i in men or behind(v.chars[i].position)
func behind(q: Vector3) -> bool: return q.z < mid + BACK
## Where the camera stands and what it looks at, with MatchView.FOV: from the front and a little from below, slowly round them; as near as the width and a raised arm allow. On a wide screen they stand a little to the left if there are words on the right.
func eye(asp: float) -> Array[Vector3]:
	var wide := 0.0; for j in men.size(): wide = maxf(wide, absf((SPOTS[j] as Vector2).x) + 0.95)
	var k := tan(deg_to_rad(MatchView.FOV * 0.5)) * asp; var far := maxf(4.15, wide / (k * 0.92) + 0.4); var a := 0.16 - 0.09 * t; aside = clampf((far - 0.2) * k * 0.94 - wide, 0.0, 0.62) if words else 0.0
	return [Vector3(aside + sin(a) * far, 1.05, mid - 0.2 + cos(a) * far), Vector3(aside, 1.33, mid - 0.3)]
