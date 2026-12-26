class_name Party
extends FbRunner
## The winners of a basketball match seen from the front (CR-132). When the deciding basket has been seen the picture cuts to them: they come running, stand together, the hero in front, and each does his cheer.
## The figures, their clothes and the court are those of the match. How they run and what they do is football's (FbAnimator), on a pitch without ball and opponents; after a cut nobody sees that another system moves them. The match is over and knows nothing of it.
const AT := 5.4                              # m from the board line, where the hero stands
const SPOTS := [Vector2(0.0, AT), Vector2(-1.42, AT - 0.70), Vector2(1.42, AT - 0.70)]
const FROM := [Vector2(0.5, AT - 3.3), Vector2(-3.4, AT - 3.0), Vector2(3.5, AT - 3.1)]
const LENS := Vector3(0.6, 1.5, 7.3)       # they look at the ball if they have nothing else to do; it is held up here, before the camera, and never drawn
const LAST := 166                            # ticks; then they only stand: FbSim would kick off again
const BACK := 2.4                            # who has not won and stands in front of this line is not in the picture
var men: Array[int] = []                     # in the match, the hero first
var figures: Array[FbAnimator] = []
var n := 0
var left := 0.0
var t := 0.0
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
	for j in sim.players.size(): var p := sim.players[j]; var d: Vector2 = ((SPOTS[j] as Vector2) - FROM[j]).normalized(); p.pos = FROM[j]; p.face = FbPitch.yaw(d); p.look = p.face; p.vel = d * 3.4; p.start(FbPlayer.Act.CELEBRATE, 150)
	sim.owner = -1; sim.phase = FbSim.Phase.GOAL; sim.phase_t = 0; _snap(); _snap()
func tick() -> void:
	_snap(); if n == LAST: sim.phase = FbSim.Phase.LIVE; for p in sim.players: p.finish()
	for j in sim.players.size():
		var it: FbIntent = intents[j]; it.clear(); var to: Vector2 = (SPOTS[j] as Vector2) - sim.players[j].pos
		if n < 70 and to.length() > 0.22: it.move = to.limit_length(1.0)
	sim.ball.pos = LENS; sim.ball.vel = Vector3.ZERO; sim.step(intents); ball_now = sim.ball.pos; sim.events.clear(); n += 1
# ---- in the match ----
func begin(v: MatchView, first: int) -> void:
	var m := v.run.sim; men = [first]; for p in m.players: if p.team == m.winner and p.id != first: men.append(p.id)
	gather(men.map(func(i: int) -> Dictionary: return Roster.by_id(m.players[i].data.id)))
	for j in men.size():
		var c := v.chars[men[j]]; var f := FbAnimator.new(c); figures.append(f); f.pup.setup(j, m.winner, m.players[men[j]].data); f.cheer = 1; if m.winner == 0 and v.run.human >= 0: f.style = Cheers.of(m.players[men[j]].data.id)
		c.expression(1)
	step(v, 1.0 / 60.0); for i in v.chars.size(): v.chars[i].visible = seen(v, i)          # in the picture of the cut they are there already
func step(v: MatchView, dt: float) -> void:
	t += dt; left = minf(left + dt * 60.0, 4.0); while left >= 1.0: left -= 1.0; tick()
	for j in men.size():
		var c := v.chars[men[j]]; var at := pos_of(j, left); var f := face_of(j, left); c.position = at; c.rotation.y = f; figures[j].picture(sim, sim.players[j], at, f, ball_at(left), left, dt, false, true)
		v.rings[men[j]].position = Vector3(at.x, 0.012, at.z); v.rings[men[j]].scale = Vector3.ONE * clampf(1.0 - at.y * 0.45, 0.4, 1.0)
func seen(v: MatchView, i: int) -> bool: return i in men or v.chars[i].position.z < BACK
## From the front and a little from below, slowly round them; as near as the width and a raised arm allow. On a wide screen they stand a little to the left: the words stand on the right.
func camera(v: MatchView, asp: float) -> void:
	var wide := 0.0; for j in men.size(): wide = maxf(wide, absf((SPOTS[j] as Vector2).x) + 0.95)
	var k := tan(deg_to_rad(MatchView.FOV * 0.5)) * asp; var far := maxf(4.15, wide / (k * 0.92) + 0.4); var a := 0.16 - 0.09 * t; aside = clampf((far - 0.2) * k * 0.94 - wide, 0.0, 0.62)
	v.cam_pos = Vector3(aside + sin(a) * far, 1.05, AT - 0.2 + cos(a) * far); v.cam_look = Vector3(aside, 1.33, AT - 0.3); v.cam.fov = MatchView.FOV
