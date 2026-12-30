class_name BbDrill
extends RefCounted
## Basketball skill training (CR-239): the board, the block, one man to stop. It puts the players in place, tells the others what to do, judges what happens and says why it went wrong. The rules of a match know nothing of it.
signal judged(good: bool, why: String)
const A := PlayerSim.Act
const LIST := [
	{"id": "board", "tries": 8, "mates": 1, "away": 2, "stars": [2, 4, 6], "teach": ["board"]},
	{"id": "block", "tries": 8, "mates": 0, "away": 1, "stars": [2, 4, 6], "teach": ["block"]},
	{"id": "stop", "tries": 6, "mates": 0, "away": 1, "stars": [2, 3, 5], "teach": ["guard", "fan", "steal"]}]
const LEVEL := 1                             # of everybody the computer plays, so that results can be compared
const GAP := 80                              # ticks from a judgement to the next try: long enough to read why
const LONG := 60 * 13                        # a try nobody has decided by then does not count
const SURE := 0.22                           # a miss with less of a hand in his face than this was luck
const RISE := 45                             # ticks from pressing until he is down again
## Where a shot has to go so that it never drops in and comes high off the iron: across, and beyond (+) or short of (-) the middle of the ring, m. Measured with the ball itself: up to 3.5-3.7 m and down 1.1-1.9 m from the ring, 0.8 s after the iron.
const OFF := [Vector2(0.10, 0.25), Vector2(0.0, -0.20), Vector2(0.15, -0.15), Vector2(0.05, -0.20), Vector2(0.20, -0.10), Vector2(0.05, 0.25), Vector2(0.0, 0.25), Vector2(0.25, 0.0), Vector2(0.25, 0.05)]
var sim: MatchSim
var ai: AIDirector
var k := {}
var marks: Array[bool] = []
var score := 0
var over := false
var endless := false                         # it goes on until he leaves it, at the level he plays at: to try out how it feels (CR-239)
var told := ""                                # what was measured in the last try: the moment and the distance
var wait := 0
var t := 0                                   # ticks of this try
var go := 0                                  # when he shoots
var rng := RandomNumberGenerator.new()
const GOOD := ["board", "blocked", "won", "stood"]                    # what can be said of a try: tr_w.<name>, and how to do better: tr_h.<name>
const BAD := ["none", "early", "late", "far", "fake", "beaten", "foul", "past", "open", "luck"]
var _why := ""
var _was: int = A.NONE
var _jump := -1                              # when I jumped, when he faked, when the ball left his hand; -1: not yet
var _faked := -1
var _shot := {}
var _far := 0.0
var _from := Vector2.ZERO                  # where I jumped
var _pressed := false                        # I did go for it: somebody was quicker

static func by_id(id: String) -> Dictionary:
	for d: Dictionary in LIST: if d.id == id: return d
	return {}
static func stars(id: String, n: int) -> int: return by_id(id).stars.filter(func(s: int) -> bool: return n >= s).size()
static func best(id: String) -> int: return int(SaveGame.data.drill.get(id, 0))
## The match that carries an exercise. Who shoots over me and who wants the ball are good at just that.
static func cfg(id: String, me: String, court: String, on_and_on := false) -> Dictionary:
	var lv := int(SaveGame.data.settings.level) if on_and_on else LEVEL
	var d := by_id(id); var twin := me if me != MyPlayer.ID else MyPlayer.look(); var rest: Array = (["mika", "teo", "imani", "lok"] if id == "board" else ["mika", "imani", "lok"]).filter(func(c: String) -> bool: return c != twin)
	return {"kind": "train", "drill": id, "home": [me] + rest.slice(2, 2 + d.mates), "away": rest.slice(0, d.away), "level": lv, "mate_level": lv, "rules": RuleSet.make("train"), "court": court, "endless": on_and_on}

func begin(r: MatchRunner, id: String, seed_: int) -> void:
	sim = r.sim; ai = r.ai; k = by_id(id); rng.seed = seed_; r.before_tick = step; r.after_think = lead; r.happened.connect(hear); _arrange()

# ---- what happens ----
func hear(e: Dictionary) -> void:
	if wait > 0 or over: return
	match e.type as String:
		"PUMP": if e.who == _foe(): _faked = sim.tick
		"SHOT", "DUNK": if e.who == _foe(): _shot = {"tick": sim.tick, "c": float(e.get("c", 0.0)), "rim": e.type == "DUNK" or e.get("kind", 0) != A.SHOT}; _far = sim.players[0].pos.distance_to(sim.players[_foe()].pos)
		"BLOCK": if e.who == 0 and k.id != "board": _judge(true, "blocked")
		"BASKET":
			if k.id == "board": _again()
			else: _judge(false, _missed_him())
		"VIOLATION":
			if k.id == "stop": _judge(true, "stood")
			else: _again()
		"FOUL": _judge(false, "foul") if e.who == 0 else _again()
		"GAIN":
			if k.id == "board" and _shot.is_empty(): return
			if k.id == "board": _far = _from.distance_to(Court.flat(sim.ball.pos))          # from there to where the ball was taken
			if e.who == 0: _judge(true, "board" if k.id == "board" else "won")
			elif k.id == "board" and sim.players[e.who].team == 1: _judge(false, _missed_board())
			elif k.id != "stop": _again()
		"OUT": _again()
## Why the block did not come: the moment and the place, as somebody beside the court would say it.
func _missed_him() -> String:
	if k.id == "stop": return "past" if _shot.get("rim", false) else "open"
	if _jump < 0: return "none"
	var at: int = _shot.get("tick", sim.tick)
	if _faked >= 0 and _jump >= _faked - 25 and _jump + RISE < at: return "fake"
	if _jump + RISE < at: return "early"
	if _jump + PlayerSim.LOAD > at: return "late"
	return "far"
func _missed_board() -> String:
	if _jump < 0: return "beaten" if _pressed else "none"
	return "early" if _jump + RISE < sim.tick else "far" if _far > 1.7 else "beaten"
## The numbers behind it: how long before or after his hand let go I pressed, and how far away I was.
func _measured() -> String:
	var s := PackedStringArray()
	if _jump >= 0 and k.id == "block" and not _shot.is_empty(): var d := (_jump - int(_shot.tick)) / 60.0; s.append(Tx.s("tr.early", ["%.2f" % -d]) if d <= 0.0 else Tx.s("tr.late", ["%.2f" % d]))
	if not _shot.is_empty() and (k.id != "board" or _jump >= 0 and sim.tick - _jump < 60): s.append(Tx.s("tr.far", ["%.1f" % _far]))
	return Tx.s("gap").join(s)
func _judge(good: bool, why: String) -> void:
	told = _measured(); marks.append(good); score += int(good); wait = GAP; _why = why; judged.emit(good, why)
func _again() -> void: wait = GAP / 2          # nobody's fault: the same one once more

## Once a tick, before the next one is played.
func step() -> void:
	if over: return
	sim.clock = 180.0; sim.hype = [0.0, 0.0]; sim.fouls = [0, 0]; sim.players[0].energy = 0.0
	if wait > 0:
		wait -= 1; if wait > 0: return
		if not endless and marks.size() >= k.tries: over = true
		else: _arrange()
		return
	t += 1; var me := sim.players[0]; if not _shot.is_empty() and sim.owner < 0 and (me.intent.shoot or me.intent.guard or me.intent.move.length() > 0.5): _pressed = true
	if me.act != _was:
		if me.act in [A.BLOCK, A.REBOUND]:
			_jump = sim.tick; _from = me.pos
		_was = me.act
	if t > LONG: _again(); return
	if k.id == "board" or _shot.is_empty(): return
	if sim.owner < 0 and sim.bstate in [MatchSim.B.REBOUND, MatchSim.B.LOOSE] and sim.tick - int(_shot.tick) > 20:          # it did not go in
		if k.id == "block": _judge(false, _missed_him())
		else: var held: bool = _shot.c >= SURE; _judge(held, "stood" if held else "luck")

func _foe() -> int: return sim.n
## After the computer has thought: who only plays a part does what the exercise needs.
func lead(intents: Array) -> void:
	if over or sim.phase != MatchSim.Phase.LIVE: return
	if k.id == "board": intents[1].clear()
	if wait > 0:          # it is decided: nobody plays on
		for i in range(sim.n, intents.size()): intents[i].clear()
	elif k.id == "stop": pass          # he plays as he likes
	else:
		var f := _foe(); var p := sim.players[f]; var it: Intent = intents[f]; var q := ai.minds[f]
		if not _shot.is_empty() or sim.owner != f: it.clear(); return
		if t < go: it.clear(); return
		var way := _way()
		if t == go and way == "fake":
			q.plan = {"k": "pump", "t0": sim.tick + 1}; it.clear(); it.shoot = true; return
		if way == "fake" and t < go + 50:
			if t > go + 5: it.clear()
		elif way == "drive" and p.act == A.NONE and p.pos.length() > 2.5: it.clear(); it.move = -p.pos.normalized()
		elif p.act == A.NONE and q.plan.get("k", "") != "shoot": q.plan = {"k": "shoot", "ms": 0.0, "t0": sim.tick + 1}; it.clear(); it.shoot = true; it.move = -p.pos.normalized() if way == "drive" else Vector2.ZERO
## The block gets harder: three plain shots, three after a fake, two on the way to the ring.
func _way() -> String: var i: int = marks.size() % int(k.tries); return "shot" if k.id != "block" or i < 3 else "fake" if i < 6 else "drive"

func _arrange() -> void:
	_was = A.NONE; _jump = -1; _faked = -1; _shot = {}; _pressed = false; t = 0; go = rng.randi_range(55, 100); var a := rng.randf_range(-0.55, 0.55); var out := func(ang: float, d: float) -> Vector2: return Vector2(sin(ang), cos(ang)) * d
	match k.id as String:
		"board":          # the first ones are free to run to, for the last three he already stands between me and the ring
			var s := -1.0 if marks.size() % 2 else 1.0; var tight: bool = marks.size() % int(k.tries) >= 5
			sim.arrange([out.call(-0.5 * s, 4.0 if tight else 3.2), out.call(-1.15 * s, 7.4), out.call(a * 0.5 + 0.5 * s, 5.6), out.call(-0.45 * s, 2.6) if tight else out.call(1.0 * s, 4.4)], 2)
			var o: Vector2 = OFF[rng.randi() % OFF.size()]; sim.brick = Vector2(o.x * (1.0 if rng.randf() < 0.5 else -1.0), -o.y)
		"block":
			var d := 5.0 if _way() != "drive" else 5.8; sim.arrange([out.call(a, d - 1.6), out.call(a, d)], 1)
		"stop": sim.arrange([out.call(a, 6.4), out.call(a, 8.3)], 1)
	for q in ai.minds: q.plan = {"k": "hold"}; q.next = sim.tick + 1

## What it brings: every new star is a training point for the one who did it, as long as he may still earn some.
static func settle(id: String, n: int, me: String) -> Dictionary:
	var had := stars(id, best(id)); var got := stars(id, n); var r := {"stars": got, "best": maxi(best(id), n), "record": n > best(id), "points": 0}
	if n > best(id): SaveGame.data.drill[id] = n
	if got > had: var s := Career.sheet(me); r.points = mini(got - had, Career.GROW_TOTAL - s.earned); s.points += r.points; s.earned += r.points; Career.put(me, s)
	SaveGame.store(); return r
