class_name MatchRunner
extends Node
## Owns one match: steps the simulation on physics ticks, feeds intents and hands events to the listeners.
signal happened(e: Dictionary)
var sim := MatchSim.new()
var ai := AIDirector.new()
var intents: Array = []
var human := -1
var human_input: Callable                   # fills the human player's Intent every tick
var running := false
var recorder: Array = []                    # snapshots for replays (see Snapshot.gd)
var before: Array = []
var ball_before := Vector3.ZERO
var ball_now := Vector3.ZERO
var time_scale_ticks := 0.0

func start(home: Array, away: Array, levels: Array, seed_: int, opts := {}) -> void:
	human = opts.get("human", -1)
	sim = MatchSim.new(); ai = AIDirector.new()
	sim.setup(home, away, seed_, opts); ai.setup(sim, levels, seed_ + 1)
	intents.clear()
	for p in sim.players: intents.append(Intent.new())
	_snap(); _snap(); running = true

func _snap() -> void:
	before.clear()
	for p in sim.players: before.append([p.pos, p.y, p.face])
	ball_before = sim.ball.pos

func _physics_process(_d: float) -> void:
	if running: tick()

func tick() -> void:
	_snap()
	var skip := []
	if human >= 0: skip = [human]
	ai.think(sim, intents, skip)
	if human >= 0:
		var it: Intent = intents[human]
		it.clear()
		if human_input.is_valid(): human_input.call(it)
		if it.call_screen and sim.owner == human and sim.n > 1 and ai.play[sim.players[human].team].is_empty(): AIOffense.call_screen(ai, sim, sim.players[human])
	sim.step(intents)
	ball_now = sim.ball.pos
	var ev := sim.events.duplicate(); sim.events.clear()
	for e in ev: happened.emit(e)

func alpha() -> float: return clampf(Engine.get_physics_interpolation_fraction(), 0.0, 1.0)
func pos_of(i: int, a: float) -> Vector3:
	var b: Array = before[i]; var p := sim.players[i]
	if b[0].distance_to(p.pos) > 1.0: return Vector3(p.pos.x, p.y, p.pos.y)
	var q: Vector2 = b[0].lerp(p.pos, a); return Vector3(q.x, lerpf(b[1], p.y, a), q.y)
func face_of(i: int, a: float) -> float: return lerp_angle(before[i][2], sim.players[i].face, a)
func ball_at(a: float) -> Vector3: return sim.ball.pos if ball_before.distance_to(sim.ball.pos) > 1.2 else ball_before.lerp(sim.ball.pos, a)
