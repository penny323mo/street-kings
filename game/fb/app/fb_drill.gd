class_name FbDrill
extends RefCounted
## Football skill training (CR-062): short exercises. It puts the players in place, judges what happens and keeps the score. The rules of a match know nothing of it.
signal judged(good: bool, why: String)
const LIST := [
	{"id": "finish", "tries": 8, "time": 6.0, "home": 1, "away": 0, "stars": [2, 4, 6]},
	{"id": "attack", "tries": 6, "time": 10.0, "home": 1, "away": 1, "stars": [1, 2, 4]},
	{"id": "defend", "tries": 6, "time": 10.0, "home": 1, "away": 1, "stars": [3, 4, 6]},
	{"id": "keep", "tries": 0, "time": 45.0, "home": 3, "away": 2, "stars": [4, 8, 12]}]
const LEVEL := 2                             # of everybody the computer plays, so that results can be compared
const GAP := 66                              # ticks from a judgement to the next try
const CLOSE := 6.0                           # m: from there he shoots in the defending exercise. With an empty goal behind one man he did it from ten, after a second, and nobody had defended anything (CR-216)
const HELD := 10                             # ticks one has to have the ball before it counts as won
const FROM := [Vector2(4.6, 0.0), Vector2(5.0, 3.4), Vector2(5.0, -3.4), Vector2(2.4, 0.6), Vector2(5.6, 4.6), Vector2(5.6, -4.6), Vector2(1.6, 2.6), Vector2(1.6, -2.6)]
var sim: FbSim
var k := {}
var marks: Array[bool] = []                  # one for every try that is over
var score := 0
var left := 0                                # ticks of this try, or of the whole exercise when it goes by time
var wait := 0
var over := false
var rng := RandomNumberGenerator.new()
var _goal := -1
var _held := [0, 0]
var _shots := 0
var _done := 0                               # passes of mine that had arrived when this exercise began

## Exercises in which a signature move can do nothing (KI-100): alone before the goal there is nobody to tackle, who has the ball all the time cannot start a move of the defence (CR-226), who only defends does not shoot, and in keeping the ball nobody shoots.
const IDLE := {"finish": ["iron", "shadow", "net", "gate"], "attack": ["shadow", "net", "gate"], "defend": ["bend", "quake", "tide", "still", "comet"], "keep": ["bend", "quake", "still"]}
static func idle(id: String, ult: String) -> bool: return ult in IDLE[id]
## What a beginner is shown in an exercise while he does it (CR-216): lessons of FbTips. Whoever has a star there knows it.
const TEACH := {"finish": ["shoot"], "attack": ["skill", "shoot"], "defend": ["jockey", "tackle"], "keep": ["pass"]}
static func fresh(id: String) -> bool: return int(FbCareer.d().drill.get(id, 0)) == 0
## The button that is lit in an exercise: what it is about comes first, not when it is nearly too late.
static func best(id: String, s: FbSim, i: int, passes_ := false) -> String:
	var b := FbInput.best(s, i, passes_); if id == "keep" and b == "shoot" and FbInput.role(s, i) != "def": return "pass"          # nobody shoots there (CR-219)
	if b != "" and b != "sprint" or not s.live(): return b
	if id == "keep" and s.owner == i: return "pass"
	if id == "attack" and b == "" and s.owner == i:          # not at his feet yet and near enough: SHOOT finds the goal by itself (CR-228)
		var p := s.players[i]; var o := s.nearest(p, 1 - p.team); if p.pos.distance_to(FbPitch.goal(p.team)) < 9.0 and (o == null or o.pos.distance_to(p.pos) > 1.9): return "shoot"
	return "skill" if id == "defend" and s.owner >= 0 and s.players[s.owner].team != s.players[i].team else b
static func by_id(id: String) -> Dictionary:
	for d: Dictionary in LIST: if d.id == id: return d
	return {}
static func stars(id: String, n: int) -> int: return by_id(id).stars.filter(func(s: int) -> bool: return n >= s).size()
## The match that carries an exercise. The others are drawn from the six, never the twin of the player.
static func cfg(id: String, me: String, pitch: String) -> Dictionary:
	var d := by_id(id); var twin := me if me != MyPlayer.ID else MyPlayer.look()
	var rest: Array = Roster.LIST.map(func(c: Dictionary) -> String: return c.id).filter(func(c: String) -> bool: return c != twin); rest.shuffle()
	return {"sport": "football", "kind": "drill", "drill": id, "home": [me] + rest.slice(0, d.home - 1), "away": rest.slice(d.home - 1, d.home - 1 + d.away), "level": LEVEL, "mate_level": LEVEL, "pitch": pitch, "time": 0, "target": 0}

## Takes over a runner that has been started with the players of cfg().
func begin(r: FbRunner, id: String, seed_: int) -> void:
	sim = r.sim; r.before_tick = step; r.happened.connect(hear); r.ai.only_passes = id == "keep"; r.ai.within = CLOSE if id == "defend" else INF; k = by_id(id); rng.seed = seed_; left = roundi(k.time * 60.0); _done = sim.players[0].stats.completed; _arrange()
func hear(e: Dictionary) -> void: if e.type == "GOAL": _goal = e.team
## Once a tick, before the next one is played.
func step() -> void:
	if over: return
	if wait > 0:
		wait -= 1
		if wait > 0: return
		if k.tries > 0 and marks.size() >= k.tries or k.tries == 0 and left <= 0: over = true; return
		if k.tries > 0: left = roundi(k.time * 60.0)
		_arrange(); return
	left -= 1
	for t in 2: _held[t] = _held[t] + 1 if sim.owner >= 0 and sim.players[sim.owner].team == t else 0
	match k.id as String:
		"finish":
			if _goal == 0: _judge(true, "goal")
			elif sim.owner == 0 and FbPitch.in_area(sim.ball.flat(), 0): _judge(false, "near")
			elif sim.players[0].stats.shots > _shots and (sim.shot.is_empty() or sim.tick - sim.shot.tick > 80): _judge(false, "miss")
			elif left <= 0: _judge(false, "late")
		"attack":
			if _goal >= 0: _judge(_goal == 0, "goal")
			elif _held[1] >= HELD: _judge(false, "lost")
			elif left <= 0 and not _flying(): _judge(false, "late")
		"defend":
			if _goal >= 0: _judge(_goal == 0, "goal")
			elif _held[0] >= HELD: _judge(true, "won")
			elif left <= 0 and not _flying(): _judge(true, "stood")
		"keep":
			score = sim.players[0].stats.completed - _done
			if left <= 0: judged.emit(true, "time"); wait = GAP
			elif _goal >= 0 or _held[1] >= HELD: judged.emit(false, "lost"); wait = GAP
func _flying() -> bool: return not sim.shot.is_empty() and sim.tick - sim.shot.tick < 60 and sim.owner < 0
func _judge(good: bool, why: String) -> void: marks.append(good); score += int(good); wait = GAP; judged.emit(good, why)

func _arrange() -> void:
	_goal = -1; _held = [0, 0]; _shots = sim.players[0].stats.shots; var z := rng.randf_range(-2.8, 2.8); var up := FbPitch.ahead(0)
	match k.id as String:
		"finish": var p: Vector2 = FROM[marks.size() % FROM.size()]; sim.arrange([p], p + Vector2(0.62, 0.0) * up, 0)
		"attack": sim.arrange([Vector2(2.6, z), Vector2(7.6, z * 0.6)], Vector2(3.2, z), 0)
		"defend": sim.arrange([Vector2(-7.4, z * 0.6), Vector2(-1.6, z)], Vector2(-2.2, z), 1)
		"keep": sim.arrange([Vector2(0.0, 2.4), Vector2(4.2, -2.4), Vector2(-4.2, -2.4), Vector2(1.9, -0.6), Vector2(-1.9, -0.8)], Vector2(0.0, 1.8), 0)

## What it brings: every new star of an exercise is a growth point for the one who did it, as long as he may still earn some.
static func settle(id: String, n: int, me: String) -> Dictionary:
	var D := FbCareer.d(); var got := stars(id, n); var had := int(D.drill.get(id, 0)); var best := int(D.best.get(id, 0)); var r := {"stars": got, "had": had, "best": maxi(best, n), "record": n > best, "points": 0}
	if n > best: D.best[id] = n
	if got > had: D.drill[id] = got; r.points = FbCareer.earn(me, got - had)
	return r
