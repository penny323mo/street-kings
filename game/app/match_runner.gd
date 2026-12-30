class_name MatchRunner
extends Node
## Owns one match: steps the simulation on physics ticks, feeds intents and hands events to the listeners.
signal happened(e: Dictionary)
var sim := MatchSim.new()
var ai := AIDirector.new()
var intents: Array = []
var human := -1
var helper := Rebounder.new()              # only on the free court
var human_input: Callable                   # fills the human player's Intent every tick
var running := false
var rec := Replay.new()
var play_until := -1                       # >= 0: this runner plays back rec up to this tick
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
	for q in ai.minds: if human >= 0 and sim.players[q.id].team == sim.players[human].team: q.chem = opts.get("chem", 0)
	if opts.has("tactic"): ai.tactic[0] = opts.tactic.duplicate()
	if opts.has("foe"): ai.tactic[1] = opts.foe.duplicate()          # how the others play (CR-207)
	rec.begin(home, away, seed_, opts); rec.setup["levels"] = levels.duplicate(); rec.setup["tactics"] = []
	_snap(); _snap(); running = true
func start_replay(r: Replay, from: int, to: int) -> void:
	rec = r; human = -1; sim = r.sim_at(from); play_until = mini(to, r.ticks); intents.clear()
	for p in sim.players: intents.append(Intent.new())
	_snap(); _snap(); running = true

## The match of a bundle with its AI thinking again: the same decisions, open to inspection.
func start_bundle(r: Replay) -> void:
	var o: Dictionary = r.setup.opts; start(r.setup.home, r.setup.away, r.setup.levels, r.setup.seed, o); var src: Array = []; var ch: Array = r.setup.tactics
	for p in sim.players: src.append(Intent.new())
	human_input = func(it: Intent) -> void: r.intents(sim.tick, src); it.copy_from(src[human])
	before_tick = func() -> void: for c: Array in ch: if c[0] == sim.tick: ai.tactic[0] = c[1].duplicate()
var before_tick: Callable
var after_think: Callable                   # an exercise tells the others what to do (BbDrill, CR-239)
func set_tactic(t: Array) -> void: ai.tactic[0] = t; rec.setup.tactics.append([sim.tick, t.duplicate()])

func _snap() -> void:
	before.clear()
	for p in sim.players: before.append([p.pos, p.y, p.face])
	ball_before = sim.ball.pos

var hold := 0                              # physics frames the picture stands still on a dunk or a signature move; the simulation knows nothing of it
var held: Callable                         # called when it goes on: the clock of the input has to start afresh
func _physics_process(_d: float) -> void:
	if not running: return
	if hold > 0:
		hold -= 1; _snap()
		if hold == 0 and held.is_valid(): held.call()
		return
	tick()

func tick() -> void:
	_snap()
	if play_until >= 0:
		if sim.tick >= play_until: running = false; return
		rec.intents(sim.tick, intents); _step(); return
	if before_tick.is_valid(): before_tick.call()
	var skip := []
	if human >= 0: skip = [human]
	if sim.free: for p in sim.players: if p.id != human: skip.append(p.id)
	ai.think(sim, intents, skip)
	if after_think.is_valid(): after_think.call(intents)
	if sim.free: for p in sim.players: if p.id != human: helper.fill(ai, sim, p, sim.players[maxi(human, 0)], intents[p.id])
	if human >= 0:
		var it: Intent = intents[human]
		it.clear()
		if human_input.is_valid(): human_input.call(it)
		if it.call_screen and not sim.free and sim.owner == human and sim.n > 1 and ai.play[sim.players[human].team].is_empty(): AIOffense.call_screen(ai, sim, sim.players[human]); ai.play[sim.players[human].team]["asked"] = true
		elif it.screen_go > 0 and picking(): ai.play[sim.players[human].team]["go"] = it.screen_go; sim.emit("SCREEN_GO", ai.play[sim.players[human].team].by, {"go": it.screen_go})
	rec.record(intents); _step(); rec.trace(sim)

## A team-mate is setting a screen for the player: he may be told where to go afterwards.
func picking() -> bool:
	if human < 0 or sim.owner != human: return false
	var pl: Dictionary = ai.play[sim.players[human].team]; return not pl.is_empty() and pl.get("k", "") == "screen" and pl["for"] == human
func _step() -> void:
	sim.step(intents)
	ball_now = sim.ball.pos
	var ev := sim.events.duplicate(); sim.events.clear()
	for e in ev:
		if play_until < 0: rec.note(e, sim)
		happened.emit(e)

var fixed_alpha := -1.0                     # tests: the same picture on every run
func alpha() -> float: return fixed_alpha if fixed_alpha >= 0.0 else clampf(Engine.get_physics_interpolation_fraction(), 0.0, 1.0)
func pos_of(i: int, a: float) -> Vector3:
	var b: Array = before[i]; var p := sim.players[i]
	if b[0].distance_to(p.pos) > 1.0: return Vector3(p.pos.x, p.y, p.pos.y)
	var q: Vector2 = b[0].lerp(p.pos, a); return Vector3(q.x, lerpf(b[1], p.y, a), q.y)
func face_of(i: int, a: float) -> float: return lerp_angle(before[i][2], sim.players[i].face, a)
func ball_at(a: float) -> Vector3: return sim.ball.pos if ball_before.distance_to(sim.ball.pos) > 1.2 else ball_before.lerp(sim.ball.pos, a)
