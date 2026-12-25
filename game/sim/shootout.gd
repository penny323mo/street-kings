class_name Shootout
extends RefCounted
## The shooting contest (CR-066): five racks round the arc, five balls on each, forty-five seconds. A ball is worth one point, the last of every rack is gold and worth two: thirty at most.
## It lives inside MatchSim on a free court and changes nothing there but three things: balls come from the racks, a basket counts by these rules, and a ball still in the air flies on by itself while the next one is in the hands.
enum { READY, GO, LAST, OVER }
const SECONDS := 45.0
const PER := 5
const WAIT := 180                          # ticks from three to one
const NEAR := 1.10                         # m from the mark: he can reach the rack
const CLEAR := 0.08                        # m behind the line
const PULL := 2.0                          # m from the mark: a thumb that lets go of the stick here is taken the last step
const PAUSE := 8                           # ticks between his landing and the next ball
const REST := 260                          # ticks a ball that has been shot is still looked after
const SPOTS: Array[Vector2] = [Vector2(-7.02, 0.35), Vector2(-5.06, 5.06), Vector2(0.0, 7.15), Vector2(5.06, 5.06), Vector2(7.02, 0.35)]
const RACKS: Array[Vector2] = [Vector2(-7.05, -0.72), Vector2(-6.02, 4.86), Vector2(-0.98, 7.62), Vector2(4.92, 6.12), Vector2(7.05, -0.72)]          # the middle of each rack: beside him and clear of the way from mark to mark
const ALONG: Array[Vector2] = [Vector2(1, 0), Vector2(0.384, 0.923), Vector2(0.924, 0.382), Vector2(0.924, -0.382), Vector2(1, 0)]
const LONG := 1.10                         # m
const HIGH := 0.98
var stage := READY
var t := 0
var hold := false                          # the count waits: the others have not finished
var left := [PER, PER, PER, PER, PER]
var got := [[], [], [], [], []]            # what became of each ball: 1 or 2 points, 0 a miss, in the order they were shot; -1 in the air
var flying: Array = []                     # {ball, shot, age}
var pts := 0
var shots := 0
var cur := {}                              # the shot made with the ball of the match, until it is known what became of it
var idle := true                           # no ball has been taken yet
var cool := 0

func seconds() -> float: return clampf(SECONDS - t * Court.TICK, 0.0, SECONDS) if stage == GO else SECONDS if stage == READY else 0.0
func gold(rack: int) -> bool: return left[rack] == 1
## The rack he should go to: the one he stands at as long as it has balls, else the next in order.
func rack(p: PlayerSim) -> int:
	for i in 5: if left[i] > 0 and p.pos.distance_to(SPOTS[i]) < NEAR: return i
	for i in 5: if left[i] > 0: return i
	return -1
static func place(rack_: int, k: int) -> Vector3: return Court.up(RACKS[rack_] + ALONG[rack_] * (LONG * (k - 2) / 5.0), HIGH + Court.R)          # ball k on its rack
## Nothing but running and shooting. A button held before the ball comes starts the shot when it is there; it is never a jump for a rebound.
func allow(m: MatchSim, it: Intent) -> void:
	it.pass_ball = false; it.skill = Intent.Skill.NONE; it.ult = false; it.call_screen = false; it.guard = false; it.screen_go = 0
	if stage != GO: it.shoot = false; it.move = Vector2.ZERO
	elif m.owner != 0:
		it.shoot = false; var p := m.players[0]; var r := rack(p); if r < 0 or it.move.length() > 0.12: return
		var d := SPOTS[r] - p.pos; if d.length() < PULL and d.length() > 0.15: it.move = d.normalized() * clampf(d.length(), 0.45, 0.9)

func begin(m: MatchSim) -> void:
	var p := m.players[0]; p.pos = SPOTS[0]; p.vel = Vector2.ZERO; p.face = Court.yaw(-p.pos); m.phase = MatchSim.Phase.LIVE; m.phase_t = 0; m.cleared = true; m.offense = 0; m.owner = -1; m.bstate = MatchSim.B.LOOSE; m.ball.pos = Vector3(0, Court.R, -1.2); m.ball.vel = Vector3.ZERO

func tick(m: MatchSim) -> void:
	var p := m.players[0]; m.cleared = true; m.offense = 0
	for i in 5:          # a rack stands where it stands
		var a := RACKS[i] - ALONG[i] * LONG * 0.5; var q := a + ALONG[i] * clampf((p.pos - a).dot(ALONG[i]), 0.0, LONG); var d := p.pos - q
		if d.length() < 0.50: p.pos = q + (d.normalized() if d.length() > 0.01 else -p.pos.normalized()) * 0.50
	_fly(m)
	if m.owner == 0: idle = false
	elif m.bstate == MatchSim.B.SHOT and not m.shot.is_empty() and not m.shot.has("rack"): _left_hand(m, p)
	if not cur.is_empty():
		if m.shot.is_empty() or m.bstate == MatchSim.B.LOOSE or m.free_age > 200: settle(cur, 0, m)          # on the floor (a ball that touched nothing is forgotten by the match at once)
		if got[cur.rack][cur.slot] != -1: cur = {}
	m.clock = seconds()
	match stage:
		READY:
			if not hold or t < WAIT - 60: t += 1
			if t == WAIT - 60 * 3 + 1 or t == WAIT - 60 * 2 + 1 or t == WAIT - 59: m.emit("COUNT", -1, {"n": 3 - (t - 1) / 60})
			if t >= WAIT: stage = GO; t = 0; cool = 0; m.emit("GO")
		GO:
			t += 1; cool = maxi(cool - 1, 0)
			if t >= int(SECONDS * 60.0) or shots >= 5 * PER and m.owner < 0: _time(m, p); return
			if m.owner < 0 and p.act == PlayerSim.Act.NONE and not p.air and cool == 0: _hand_over(m, p)
		LAST:
			t += 1
			if waiting() == 0 and t > 50 or t > 420: stage = OVER; m.phase = MatchSim.Phase.OVER; m.over_reason = "SHOOTOUT"; m.winner = 0; m.emit("SHOOTOUT", 0, {"pts": pts})

func waiting() -> int:
	var n := int(not cur.is_empty()); for f: Dictionary in flying: n += int(not f.shot.is_empty())
	return n

func _hand_over(m: MatchSim, p: PlayerSim) -> void:
	var r := rack(p); if r < 0 or p.pos.distance_to(SPOTS[r]) > NEAR or Court.beyond_arc(p.pos) < CLEAR: return          # inside the line there is no ball: it would be worth nothing
	if not idle:          # the last one is still in the air or rolls away: from now on it goes by itself
		flying.append({"ball": m.ball, "shot": cur, "age": m.free_age, "gold": now[1]}); m.ball = BallSolver.new(); cur = {}
	m.ball.pos = place(r, PER - left[r]); m.ball.vel = Vector3.ZERO; var g := gold(r); left[r] -= 1; idle = false
	BallPlay.give(m, p); p.start(PlayerSim.Act.CATCH); p.info["rack"] = r; p.info["gold"] = g; now = [r, g]; m.emit("RACK", 0, {"rack": r, "gold": g})
var now := [0, false]                      # the ball in his hands: from which rack, gold

func _left_hand(m: MatchSim, p: PlayerSim) -> void:
	var good: bool = m.shot.pts == 3 and m.shot.kind == PlayerSim.Act.SHOT; m.shot["rack"] = now[0]; m.shot["worth"] = (2 if now[1] else 1) if good else 0; m.shot["slot"] = got[now[0]].size(); got[now[0]].append(-1); shots += 1; cool = PAUSE; cur = m.shot
	if not good: m.emit("INSIDE", p.id)

## A ball that has been shot has gone in or has come down.
func settle(s: Dictionary, worth: int, m: MatchSim) -> void:
	if not s.has("rack") or got[s.rack][s.slot] != -1: return
	got[s.rack][s.slot] = worth; if worth > 0: pts += worth
	else: m.emit("RACK_MISS", 0, {"rack": s.rack})

## Called by BallPlay when the ball of the match goes in, and from here for one that flies by itself.
func basket(m: MatchSim, s: Dictionary) -> void:
	var worth: int = s.get("worth", 0) if s.has("rack") and got[s.rack][s.slot] == -1 else 0; settle(s, worth, m)
	if worth == 0: return
	m.score[0] += worth; m.stats[0].fgm += 1; m.stats[0].tpm += 1; m.stats[0].pts += worth
	m.emit("BASKET", 0, {"pts": worth, "team": 0, "three": true, "style": false, "swish": not s.rim, "kind": s.kind, "and1": 0, "assist": -1, "d": s.d, "tc": s.tc, "c": s.c, "contest": true, "gold": worth == 2})

func _fly(m: MatchSim) -> void:
	var stay := []
	for f: Dictionary in flying:
		var b: BallSolver = f.ball; f.age += 1
		for _i in 4:
			b.step(Court.TICK / 4)
			if b.gate.scored: b.gate.scored = false; b.vel.x *= 0.5; b.vel.z *= 0.5; b.vel.y *= 0.55; b.netted = true; basket(m, f.shot); f.shot = {}
			if b.hit_rim and not f.shot.is_empty(): f.shot["rim"] = true
		if b.hit_board: m.emit("BOARD", -1, {"v": b.hit_speed})
		if b.hit_rim: m.emit("RIM", -1, {"v": b.hit_speed})
		if b.hit_floor:
			m.emit("BOUNCE", -1, {"v": b.hit_speed})
			if not f.shot.is_empty(): settle(f.shot, 0, m); f.shot = {}
		b.hit_rim = false; b.hit_board = false; b.hit_floor = false; b.hit_speed = 0.0
		if f.age < REST and not b.invalid: stay.append(f)
		elif not f.shot.is_empty(): settle(f.shot, 0, m)
	flying = stay

func _time(m: MatchSim, p: PlayerSim) -> void:
	stage = LAST; t = 0; m.emit("HORN")
	if m.owner == 0:          # what is still in his hands does not count any more
		Moves.lost_ball(m, p); if not p.air: p.finish()
		BallPlay.set_free(m, MatchSim.B.LOOSE, Vector3(0, -0.5, 0)); m.shot = {}

# ---------------------------------------------------------------- somebody else shoots
## A rival's turn, by the same rules and the same physics: only his timing comes from his level (docs/08). Call step() until it says true.
class Turn:
	var sim := MatchSim.new()
	var it := Intent.new()
	var rng := RandomNumberGenerator.new()
	var ms := 40.0                         # standard deviation of his release, ms
	var plan := 0.0
	var set_ := 0
	var rest := 0                          # ticks he takes to look before he shoots
	func _init(who: Dictionary, ms_: float, seed_: int) -> void:
		ms = ms_; rng.seed = seed_ + 77; sim.setup([who], [], seed_, RuleSet.opts(RuleSet.make("shootout")))
	func step() -> bool:
		if sim.phase == MatchSim.Phase.OVER: return true
		think(); sim.step([it]); sim.events.clear(); return sim.phase == MatchSim.Phase.OVER
	func think() -> void:
		var c := sim.contest; var p := sim.players[0]; it.clear(); if c.stage != GO: return
		if sim.owner != 0:
			var r := c.rack(p); if r < 0: return
			var d := SPOTS[r] - p.pos; set_ = 0
			if d.length() > 0.12: it.move = d.normalized() * clampf(d.length() / 0.5, 0.35, 1.0); it.sprint = d.length() > 1.5
			return
		if p.act == PlayerSim.Act.SHOT:
			if p.info.get("wait", false): it.shoot = true; return
			var best := Moves.ideal(p); var rel := maxi(best + roundi(plan * 0.06), 15); it.shoot = p.t + 1 < rel
			if not it.shoot: it.sub_ms = plan - (rel - best) / 0.06
		elif p.act == PlayerSim.Act.NONE:
			set_ += 1; if set_ == 1: plan = clampf(rng.randfn(), -2.6, 2.6) * ms; rest = rng.randi_range(4, 22)
			it.shoot = set_ > rest and p.vel.length() < 0.8
