class_name FbRunner
extends Node
## Owns one football match: steps the simulation on physics ticks, feeds intents and hands events to the listeners. The same public shape as MatchRunner, so that the shell can treat both alike (ADR-017).
signal happened(e: Dictionary)
var sim := FbSim.new()
var ai := FbAI.new()
var intents: Array = []
var human := -1
var human_input: Callable                   # fills the human player's FbIntent every tick
var running := false
var before: Array = []
var ball_before := Vector3.ZERO
var ball_now := Vector3.ZERO
var before_tick: Callable

func start(home: Array, away: Array, levels: Array, seed_: int, opts := {}) -> void:
	human = opts.get("human", -1); sim = FbSim.new(); ai = FbAI.new()
	sim.setup(home.map(FbRoster.of), away.map(FbRoster.of), seed_, opts); ai.setup(sim, levels, seed_ + 1); ai.human = human; intents.clear()
	for p in sim.players: intents.append(FbIntent.new())
	_snap(); _snap(); running = true

func _snap() -> void:
	before.clear()
	for p in sim.players: before.append([p.pos, p.y, p.face])
	ball_before = sim.ball.pos

var hold := 0                              # physics frames the picture stands still on a great moment; the simulation knows nothing of it
var held: Callable                         # called when it goes on: the clock of the input has to start afresh
func _physics_process(_d: float) -> void:
	if not running: return
	if hold > 0:
		hold -= 1; _snap()
		if hold == 0 and held.is_valid(): held.call()
		return
	tick()

var waiting := false                         # an exercise shown to a beginner: nothing moves and no clock runs before he does something (CR-220)
func _read() -> void:
	var it: FbIntent = intents[human]; it.clear()
	if human_input.is_valid(): human_input.call(it)
func tick() -> void:
	_snap(); var began := waiting and sim.owner >= 0          # first the ball is at somebody's foot
	if began:
		_read(); if intents[human].still(): return
		waiting = false          # what he pressed is the first thing that happens
	if before_tick.is_valid(): before_tick.call()
	ai.think(sim, intents, [human] if human >= 0 else [])
	if human >= 0 and not began: _read()
	sim.step(intents); ball_now = sim.ball.pos
	var ev := sim.events.duplicate(); sim.events.clear()
	for e in ev: happened.emit(e)

var fixed_alpha := -1.0                     # tests: the same picture on every run
func alpha() -> float: return fixed_alpha if fixed_alpha >= 0.0 else clampf(Engine.get_physics_interpolation_fraction(), 0.0, 1.0)
func pos_of(i: int, a: float) -> Vector3:
	var b: Array = before[i]; var p := sim.players[i]
	if b[0].distance_to(p.pos) > 1.0: return Vector3(p.pos.x, p.y, p.pos.y)          # put to a new place for a kick-off
	var q: Vector2 = b[0].lerp(p.pos, a); return Vector3(q.x, lerpf(b[1], p.y, a), q.y)
func face_of(i: int, a: float) -> float: return lerp_angle(before[i][2], sim.players[i].face, a)
func ball_at(a: float) -> Vector3: return sim.ball.pos if ball_before.distance_to(sim.ball.pos) > 1.2 else ball_before.lerp(sim.ball.pos, a)
