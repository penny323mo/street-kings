extends RefCounted
## Scenes for tests/fb_anim.gd: a goal by each of the six in the real simulation, from 3, 6 and 10 m, and what he does after it (FB-ANIM-02).
## godot --headless --path game -s ../tests/fb_anim.gd -- scenes=res://../tests/fb_anim_goals.gd [only=d6h] [why]
## h: the scorer is made to stand from tick 50 to 140 after the goal, so that the whole celebration is seen; without it he does what the simulation has him do.
const WHO := ["lok", "chiu", "bao", "imani", "mika", "rocco"]
static var NAMES := {"d3": 185, "d6": 185, "d10": 185, "d3h": 185, "d6h": 185, "d10h": 185}
static func make(n: String, who: int) -> Node: var r := Goal.new(); r.stay = n.ends_with("h"); r.begin(WHO[who], float(n.trim_prefix("d").trim_suffix("h"))); return r

class Goal extends FbRunner:
	var stay := false
	func begin(id: String, d: float) -> void:
		var L := Roster.LIST.filter(func(x: Dictionary) -> bool: return x.id != id); start([Roster.by_id(id), L[0], L[1]], [L[2], L[3], L[4]], [3, 3, 3, 3, 3, 3], 5 + int(d), {})
		while not sim.live(): sim.step(intents)
		for i in 30: ai.think(sim, intents, []); sim.step(intents)
		var p := sim.players[0]; p.finish(); p.kick = {}; p.pos = Vector2(FbPitch.goal_x(0) - d, 1.5); p.face = FbPitch.yaw(Vector2.RIGHT); p.look = p.face; p.vel = Vector2.RIGHT * 2.5
		for i in range(1, 6): var q := sim.players[i]; q.finish(); q.pos = Vector2(-4.0 + i, -5.0 + 2.0 * i); q.vel = Vector2.ZERO
		sim.ball.place(Vector2(FbPitch.goal_x(0) - 1.2, 0.3)); sim.ball.vel = Vector3(13, 1.0, 0); sim.owner = -1; sim.last_touch = 0; sim.passing = {}; sim.circle = -1; sim.direct = -1; sim.began = -999; sim.fresh(); sim.events.clear(); _snap(); _snap()
	func tick() -> void:
		_snap(); ai.think(sim, intents, []); if stay and sim.phase == FbSim.Phase.GOAL and sim.phase_t >= 50 and sim.phase_t < 140: intents[0].clear()
		sim.step(intents); ball_now = sim.ball.pos; var ev := sim.events.duplicate(); sim.events.clear()
		for e in ev: happened.emit(e)
