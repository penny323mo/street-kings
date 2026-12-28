class_name FbArts
## The skills of a footballer (CR-142), on the frame of Arts: each belongs to a button that is there already and to a situation. When both are right and it has rested, the same press does more than usual.
## The ball stays free, nobody is put anywhere and nobody is walked through: a body in the way stops every one of them. data.arts = {skill: stars 0..2}; without it nothing here ever happens, not even a draw of chance.
const A := FbPlayer.Act
const K := FbIntent.Skill
## The button it belongs to, as the screen calls it: in defence SHOOT tackles, PASS slides or blocks and SKILL is the jockey. Of two that fit at once the one that comes first here is meant: the rarer situation.
const ALL := {"onetouch": "shoot", "calm": "shoot", "swerve": "shoot", "cannon": "shoot", "boards": "pass", "thread": "pass", "givego": "pass", "chain": "skill", "nutmeg": "skill", "spin": "skill", "burst": "skill",
	"hook": "shoot", "recover": "shoot", "shutter": "pass", "sweep": "pass", "anchor": "skill"}
const DEFENCE := ["hook", "recover", "sweep", "shutter", "anchor"]
## Five for everybody; the first three are there from the first match.
const OF := {"lok": ["burst", "nutmeg", "chain", "spin", "givego"], "mika": ["swerve", "onetouch", "calm", "givego", "chain"], "rocco": ["hook", "anchor", "sweep", "shutter", "cannon"],
	"imani": ["recover", "onetouch", "burst", "sweep", "calm"], "chiu": ["thread", "boards", "hook", "spin", "swerve"], "bao": ["cannon", "shutter", "anchor", "hook", "calm"],
	"ning": ["hook", "burst", "recover", "givego", "anchor"], "nuno": ["swerve", "calm", "shutter", "boards", "thread"], "hoi": ["sweep", "thread", "recover", "onetouch", "boards"],
	"teo": ["anchor", "shutter", "cannon", "sweep", "givego"], "sena": ["burst", "givego", "recover", "nutmeg", "boards"], "lou": ["onetouch", "shutter", "givego", "calm", "spin"]}
const SLOTS := 3
const REST := [840, 720, 600]                # ticks until it can be used again, by stars
const PAY := 5.0                             # energy for the signature move
const SHOTS := ["onetouch", "calm", "swerve", "cannon"]
const PASSES := ["boards", "thread", "givego"]
const MOVES := ["chain", "nutmeg", "spin", "burst"]

static func pool(d: Dictionary) -> Array: return OF.get(d.get("look", d.get("id", "lok")), OF.lok)
static func plain(d: Dictionary) -> Dictionary:
	var r := {}; for a: String in pool(d).slice(0, SLOTS): r[a] = 0
	return r
static func has(p: FbPlayer, a: String) -> bool: return p.data.has("arts") and p.data.arts.has(a)
static func ready(m: FbSim, p: FbPlayer, a: String) -> bool: return p.data.has("arts") and p.data.arts.has(a) and m.tick >= p.rest.get(a, 0)
## 0..1: how far it has rested.
static func rested(m: FbSim, p: FbPlayer, a: String) -> float: return 1.0 - clampf((p.rest.get(a, 0) - m.tick) / float(REST[p.data.arts[a]]), 0.0, 1.0)
## A thumb comes later than the eye: a press up to a quarter of a second after the situation was last there still counts, as long as it can be done at all. This is worked out once, at the end of every tick (p.lit); the button and the press both read it there, so that the name is always what the press does.
const HOLD := 15                             # ticks
static func watch(m: FbSim, p: FbPlayer, n := 1, gold := false) -> void:          # n: ticks since the last look. gold: only what is gold already
	var one := {}          # what the skills of a pass ask in common: worked out once a look
	for a: String in p.data.arts:
		if gold and not p.lit.has(a): continue
		if not m.live() or m.tick < p.rest.get(a, 0): p.lit.erase(a)
		elif looks(m, p, a, p.lit.has(a), one) >= (1 if p.lit.has(a) else 2): p.lit[a] = HOLD          # it lights for what will last a moment: a flash is of no use to anybody
		elif p.lit.has(a):
			p.lit[a] -= n; if p.lit[a] <= 0 or not possible(m, p, a, one): p.lit.erase(a)
	if p.mark != "" and (p.charge <= 0.0 or not possible(m, p, p.mark)): p.mark = ""
static func use(m: FbSim, p: FbPlayer, a: String, on := -1) -> void:
	p.rest[a] = m.tick + REST[p.data.arts[a]]; p.used[a] = p.used.get(a, 0) + 1; FbUlt.gain(p, PAY); m.emit("ART", p.id, {"art": a, "on": on})
static func doing(p: FbPlayer, a: String) -> bool: return p.info.get("art", "") == a
## Which of these a press is: the one the button shows, or "".
static func pick(m: FbSim, p: FbPlayer, which: Array) -> String:
	if not p.data.has("arts") or p.data.arts.is_empty(): return ""
	var me := p.id == m.human_id; for a: String in which: if p.lit.has(a) and ready(m, p, a) and (me or not a in PASSES and possible(m, p, a)): return a          # the last look at one of the computer is a few ticks old
	if me: return ""          # a person gets what the button says and nothing else
	for a: String in which: if ready(m, p, a) and (fits(m, p, a) or a in PASSES and comes(m, p, a) > 0): return a          # nobody reads a button of the computer: it is looked at when he presses, for the friend he means
	return ""
## Has he a skill of a pass, and is it rested?
static func passer(m: FbSim, p: FbPlayer) -> bool: return p.data.has("arts") and PASSES.any(func(a: String) -> bool: return ready(m, p, a))
## Which skill a pass of the computer to that friend would be.
static func pass_for(m: FbSim, p: FbPlayer, mate: int, kind: int, to: Vector2) -> String:
	if not p.data.has("arts") or p.data.arts.is_empty() or not _mine(m, p): return ""
	var b := m.ball.flat(); var high := kind == FbIntent.PassKind.LOFTED
	for a: String in PASSES:
		if not ready(m, p, a) or high and a != "givego": continue
		if a == "boards":
			var via := FbKick.bank(m, p, b, to, Vector2.ZERO, true); if via.is_empty() or via.open <= FbKick.lane(m, p.team, b, to) + 0.15: continue
			return a
		if _pass_fits(m, p, a, {"mate": mate, "from": b, "to": to, "high": high}): return a
	return ""
## What the buttons would do now: {button: skill}.
static func now(m: FbSim, p: FbPlayer) -> Dictionary:
	var r := {}; if p.lit.is_empty() and p.mark == "" or not m.live() or p.out > 0 or p.act in [A.STUMBLE, A.FALL, A.GETUP]: return r
	for a: String in ALL: if p.lit.has(a) and not r.has(ALL[a]) and ready(m, p, a): r[ALL[a]] = a
	if p.charge > 0.0 and not r.has("shoot") and p.mark != "" and ready(m, p, p.mark): r["shoot"] = p.mark          # his bar fills for it
	return r

# ---------------------------------------------------------------- situations: what a player can see for himself
const FAR := [9.0, 16.0]                     # m to the goal for a cannon: nearer it is an ordinary shot, further off nobody shoots
const NEAR := 7.0                            # m to the goal: in front of it
const PRESSED := 2.1                         # m to a man beside him: from here on he counts (FbSim.pressure)
const STILL := 2.4                           # m/s: slower than this a man stands and waits, and his legs are open
const THIN := 0.35                           # m from the line of a pass: nearer than this he stands in it, and no pass goes through a man
static func _mine(m: FbSim, p: FbPlayer) -> bool: return m.owner == p.id and p.out <= 0
static func _theirs(m: FbSim, p: FbPlayer) -> FbPlayer: return m.players[m.owner] if m.owner >= 0 and m.players[m.owner].team != p.team else null
static func _stands(o: FbPlayer) -> bool: return o.out <= 0 and not o.act in [A.FALL, A.GETUP]
## Free for a new act: a first touch that is over does not count.
static func _free(p: FbPlayer) -> bool: return p.act == A.NONE or p.act == A.TRAP and p.t > p.info.hit
## How far a man stands from the line between two places, or 9 when he is not between them.
static func off_line(a: Vector2, b: Vector2, o: Vector2) -> float:
	var l := a.distance_to(b); var u := (b - a) / maxf(l, 0.01); var k := (o - a).dot(u)
	return absf((o - a).cross(u)) if k > 0.4 and k < l - 0.2 else 9.0
static func in_line(m: FbSim, p: FbPlayer, a: Vector2, b: Vector2, wide: float, s := 0.0) -> bool:          # s: in so many seconds
	for o in m.players: if o.team != p.team and _stands(o) and off_line(a, b, _then(o, s)) < wide: return true
	return false
## The man a pass would go to now, and the way it would take: {mate, to, via}.
static func _ball_to(m: FbSim, p: FbPlayer, from: Vector2, one := {}) -> Dictionary:          # from: where the ball will be when he kicks it. one: what is known already in this look
	if one.has("t") and one.from == from: return one.t
	var kind := p.it.pass_kind; var q := FbKick.choose(m, p, p.it.way(), p.it.pass_to, kind); one["from"] = from
	one["t"] = {"mate": q, "from": from, "to": FbKick.lead(m, p, m.players[q], kind, 0.3).p, "high": kind == FbIntent.PassKind.LOFTED} if q >= 0 else {}; return one.t
## The way off the boards, and how free the straight one is: {} if there is none.
static func _off_boards(m: FbSim, p: FbPlayer, t: Dictionary) -> Dictionary:
	if t.high: return {}
	if not t.has("via"): t["via"] = FbKick.bank(m, p, t.from, t.to, p.it.way(), true); t["straight"] = FbKick.lane(m, p.team, t.from, t.to) if not t.via.is_empty() else 0.0
	return t.via
static func _pass_fits(m: FbSim, p: FbPlayer, a: String, t: Dictionary) -> bool:
	if a == "boards": return not _off_boards(m, p, t).is_empty() and t.via.score > t.straight + 0.45          # so much better that every pass would go there (FbKick.bank)
	if a == "thread": return not t.high and in_line(m, p, m.ball.flat(), t.to, 1.0) and not in_line(m, p, m.ball.flat(), t.to, THIN)
	var o := m.nearest(p, 1 - p.team); return o != null and o.pos.distance_to(p.pos) < 2.5
## The next move may begin: the press would not be lost, and the ball is not three metres ahead of him.
static func _may_move(m: FbSim, p: FbPlayer) -> bool: return _mine(m, p) and _free(p) and m.tick - p.skilled >= FbSkill.REST and p.stamina >= 0.08 and p.kick.is_empty() and p.charge <= 0.0 and m.ball.flat().distance_to(p.pos) < 1.4
## Or in a moment: the ball is nearly with him, he is taking it down, the last move is nearly over. The press waits for that (FbPlayer.ask).
static func _may_soon(m: FbSim, p: FbPlayer) -> bool:
	if p.out > 0 or not p.act in [A.NONE, A.TRAP] or m.tick + SOON[-1] - p.skilled < FbSkill.REST or p.stamina < 0.08 or not p.kick.is_empty() or p.charge > 0.0: return false
	return _nearly(m, p) or _mine(m, p) and m.ball.flat().distance_to(p.pos) < 2.2
## A second move at once: the last touch of the first one has been made, or it is over since a moment. A press before that is kept (FbPlayer.ask).
const LINK := 34
static func links(m: FbSim, p: FbPlayer) -> bool:
	if not _mine(m, p) or p.stamina < 0.08 or not p.kick.is_empty() or p.charge > 0.0 or p.info.get("art", "") == "chain" and p.act == A.SKILL: return false
	return p.info.n >= p.info.plan.size() if p.act == A.SKILL else _free(p) and p.skilled > 0 and m.tick - p.skilled < FbSkill.REST + LINK
## The ball of a man who runs with it leaves his foot; how far it gets, now and in the time a leg needs to get there.
static func away(m: FbSim, c: FbPlayer) -> float:
	var out := 0.0
	for k: int in [0, 7, 12]: var b := m.ball_at(m.tick + k); out = maxf(out, Vector2(b.x, b.z).distance_to(c.pos + c.vel * (k * FbPitch.TICK)))
	return out
## Where the ball will be when a tackle that starts now is there: within a step and a long leg?
static func _leg_gets(m: FbSim, p: FbPlayer, far: float) -> bool: var b := m.ball_at(m.tick + 7); return Vector2(b.x, b.z).distance_to(p.pos + p.vel * (7 * FbPitch.TICK)) < far
const LOOSE := 0.78                          # m: further from the man than this his ball is there for a hook
## Would the slide button be a block now? The same question as in FbDuel.buttons.
static func blocks(m: FbSim, p: FbPlayer) -> FbPlayer:
	var c := m.players[m.owner] if m.owner >= 0 else (m.players[m.shot.by] if not m.shot.is_empty() and m.tick - m.shot.tick < 20 else null)
	return c if c != null and c.team != p.team and (c.charge > 0.0 or c.act in [A.SHOT, A.CHIP, A.VOLLEY]) and c.pos.distance_to(p.pos) < 5.0 and p.fwd().angle_to(c.pos - p.pos) < 1.4 else null

# ---- before it is there ----
## A person needs a quarter of a second to see the gold, and then his thumb has to come. So the button lights when the situation is on its way: everybody goes on for up to 0.4 s as he goes now, and it would be there; or the ball is on its way to him.
## A press that comes this early counts, and it is the skill: a kick meets the ball later anyway, a move waits for the next touch (FbPlayer.ask), a leg goes to where the ball will be loose.
const SOON := [8, 16, 24]                    # ticks ahead
static func _then(o: FbPlayer, s: float) -> Vector2: return o.pos + o.vel * s
## A friend's foot is on its way to a ball that he means for him.
static func _given(m: FbSim, p: FbPlayer) -> bool:
	if m.owner < 0 or m.owner == p.id or m.players[m.owner].team != p.team: return false
	var q := m.players[m.owner]; return q.act == A.PASS and q.t < q.info.hit and q.info.mate == p.id
## A ball that is nearly with him: whatever he presses now he does with it. A pass from a friend; in front of the goal also a rebound that he is the first to get to (loose). Elsewhere a loose ball promises too much: somebody else has it in the end.
static func _nearly(m: FbSim, p: FbPlayer, loose := false) -> bool:
	if m.owner >= 0 or not p.act in [A.NONE, A.TRAP] or (m.passing.to != p.id or m.players[m.passing.by].team != p.team if not m.passing.is_empty() else not loose or not m.coming(p)): return false
	for k: int in SOON: var b := m.ball_at(m.tick + k); if b.y < FbControl.CHEST and Vector2(b.x, b.z).distance_to(_then(p, k * FbPitch.TICK)) < 1.0: return true
	return false
## In how many of the looks it is there: now, and in 8, 16 and 24 ticks. on: the button is gold already; then the limits are a little wider, so that it does not flicker at the edge of one.
static func looks(m: FbSim, p: FbPlayer, a: String, on := false, one := {}) -> int:
	if m.direct == p.id and a in SHOTS: return 0          # straight from the kick-off no goal counts
	if not m.dead.is_empty() and (p.id != m.dead.by or m.dead.kicked >= 0 or not a in SHOTS and (not a in PASSES or m.dead.k == "pen")): return 0          # a dead ball: he may shoot or pass, the others wait (CR-223)
	if a in ["cannon", "swerve"] and absf(p.fwd().angle_to(FbPitch.goal(p.team) - p.pos)) > (1.9 if on else 1.6): return 0          # with his back to the goal there is only the heel (FbKick.TURN)
	if m.owner >= 0:          # who has the ball rules out most of them at once: this is asked in every tick
		var c := m.players[m.owner]; var ours := c.team == p.team; var mine := m.owner == p.id
		if ours or c.pos.distance_squared_to(p.pos) > 49.0 if a in DEFENCE else (mine or not ours if a == "onetouch" else not mine): return 0
	elif a in DEFENCE:
		if a != "sweep" and (a != "shutter" or m.shot.is_empty()): return 0
	elif a == "calm":
		if p.pos.distance_squared_to(FbPitch.goal(p.team)) > 110.0: return 0
	elif m.passing.is_empty() or m.passing.to != p.id: return 0
	var n := int(fits(m, p, a, one)); return (n * 2 if a in ["sweep", "recover", "shutter"] else n) + comes(m, p, a, on, one)
static func comes(m: FbSim, p: FbPlayer, a: String, on := false, one := {}) -> int:
	if p.out > 0 or a == "sweep": return 0
	var c: FbPlayer = null
	if a in DEFENCE: c = _theirs(m, p); if c == null or p.busy() or p.fooled > 0: return 0
	if a == "hook": return _lunge(m, p, c).y
	var w := 1.3 if on else 1.0; var goal := FbPitch.goal(p.team); var own := FbPitch.own(p.team); var t := {}; var u := FbSkill.way(p); var mine := _mine(m, p); var b := m.ball.flat()
	match a:
		"onetouch": return 3 * int((_given(m, p) or fits(m, p, a)) and not p.busy() and p.pos.distance_to(goal) < 13.0)
		"chain": return 3 * int(links(m, p) and FbSkill.marker(m, p, u, 3.0) != null or mine and p.act == A.SKILL and not doing(p, "chain") and p.stamina >= 0.08 and p.info.plan[-1].t - p.t <= SOON[-1] and FbSkill.marker(m, p, u, 3.0) != null)
		"recover": return 2 * int(c.pos.distance_to(p.pos) < 3.4 and _behind(p, c, own) and _catch(p, c, _side_of(m, p, c)) < 26)
		"cannon", "swerve", "calm", "boards", "thread", "givego", "nutmeg", "spin", "burst":
			if not mine and not _nearly(m, p, a == "calm"): return 0
			if not mine: b = p.pos          # where the ball will be then
		"shutter", "anchor": pass
		_: return 0
	if a in PASSES:
		if p.act in FbKick.FOLLOW or p.charge > 0.0: return 0
		t = _ball_to(m, p, b, one); if t.is_empty() or t.high and a != "givego" or a == "boards" and _off_boards(m, p, t).is_empty() or a == "thread" and in_line(m, p, b, t.to, THIN): return 0
		if a == "boards" and t.via.open > t.straight + (0.15 if not on else -0.1): return 2          # the straight way is getting narrow, that one is open
	if a in MOVES and not _may_soon(m, p): return 0
	var n := 0
	for k: int in SOON:
		var s := k * FbPitch.TICK; var me := _then(p, s); var it := b + p.vel * s; var d := it.distance_to(goal)
		match a:
			"cannon": if d >= FAR[0] and d < FAR[1]: n += 1
			"swerve": if d > 4.0 and d < 14.0 and absf(it.y) > 0.24 * absf(goal.x - it.x) and in_line(m, p, it, goal, 0.80 * w, s): n += 1
			"boards": if in_line(m, p, it, t.to, 0.60 * w, s): n += 1          # somebody steps into the straight way
			"thread": if in_line(m, p, it, t.to, 1.0 * w, s) and not in_line(m, p, it, t.to, THIN, s): n += 1
			"anchor": if _then(c, s).distance_to(me) < FbSkill.NEAR * w and me.distance_to(own) < _then(c, s).distance_to(own) and absf(p.fwd().angle_to(_then(c, s) - me)) < 1.3: n += 1
			"shutter":          # he is in front of the goal with it, turned to it, and one stands in between: what else does he want?
				var at := _then(c, s); if b.distance_to(c.pos) < 1.2 and at.distance_to(own) < 12.0 and absf(c.fwd().angle_to(own - at)) < 0.5 and at.distance_to(me) < 3.5 and absf(p.fwd().angle_to(at - me)) < 1.4 and off_line(at, own, me) < 0.8 * w: n += 1
			_:
				var yes := false
				for o in m.players:
					if o.team == p.team or not _stands(o): continue
					var e := _then(o, s); var l := e.distance_to(me)
					match a:
						"calm": yes = yes or d < NEAR + w - 1.0 and l < PRESSED * w
						"givego": yes = yes or l < 2.5 * w
						"spin": yes = yes or l < 1.3 * w and absf(u.angle_to(e - me)) > 1.0
						"burst": yes = yes or p.vel.length() > 2.0 / w and l < 3.2 * w and absf(u.angle_to(e - me)) < 1.25
						"nutmeg": var q := e.distance_to(it); yes = yes or FbDuel.open_legs(o) > 0.2 and o.vel.length() < STILL and q > 0.45 and q < 2.2 * w and absf(o.fwd().angle_to(it - e)) < 0.55 and absf(u.angle_to(o.pos - p.pos)) < 1.25
				n += int(yes)
	return n
## x: the tick, from now, in which a leg that goes for the ball of a man who runs with it finds it away from his foot; 0: none. y: in how many such ticks it does. z: 1 if it gets to the ball at all. As far as his next touch it is known where the ball goes; after that, at a run, it is a stride ahead of him again.
static func _lunge(m: FbSim, p: FbPlayer, c: FbPlayer) -> Vector3i:
	var next: int = c.next_touch.get("tick", m.tick + 99); var out := Vector3i.ZERO
	for k in range(7, 23, 3):
		var s := k * FbPitch.TICK; var at := _then(c, s); var it := at + c.vel.limit_length(0.8); var loose := c.vel.length() > 3.5
		if m.tick + k <= next:
			var b := m.ball_at(m.tick + k); if b.y > 0.5: continue
			it = Vector2(b.x, b.z); loose = it.distance_to(at) > LOOSE
		if it.distance_to(p.pos + p.vel * s) > FbDuel.T_REACH * 1.2 + 0.35 * p.acc * s * s: continue
		out.z = 1; if loose: out.y += 1; out.x = k if out.x == 0 else out.x
	return out
## Behind a man who runs with it.
static func _behind(p: FbPlayer, c: FbPlayer, own: Vector2) -> bool: var to := c.pos - p.pos; return to.length() > 0.5 and c.vel.length() > 1.5 and to.normalized().dot(c.vel.normalized()) > 0.45 and p.pos.distance_to(own) > c.pos.distance_to(own) + 0.2

## The situation has gone a moment ago: can it still be done?
static func possible(m: FbSim, p: FbPlayer, a: String, one := {}) -> bool:
	match a:
		"onetouch": return fits(m, p, a) or comes(m, p, a) > 0
		"swerve", "calm", "cannon": return _mine(m, p) or _nearly(m, p, a == "calm")
		"boards", "thread", "givego":
			if not (_mine(m, p) or _nearly(m, p)) or p.act in FbKick.FOLLOW or p.charge > 0.0: return false
			var from := m.ball.flat() if _mine(m, p) else p.pos; var t := _ball_to(m, p, from, one)          # from where he will kick it, as in comes
			return not t.is_empty() and (a == "givego" or not t.high and (not _off_boards(m, p, t).is_empty() if a == "boards" else not in_line(m, p, from, t.to, THIN)))
		"chain": return links(m, p)
		"nutmeg": return _may_soon(m, p) and FbSkill.marker(m, p, FbSkill.way(p), 3.0) != null
		"spin": var o := m.nearest(p, 1 - p.team); return _may_soon(m, p) and o != null and o.pos.distance_to(p.pos) < 1.8
		"burst": return _may_soon(m, p)
		"hook": var c := _theirs(m, p); return c != null and not p.busy() and p.fooled <= 0 and (_leg_gets(m, p, 1.52) or _lunge(m, p, c).z > 0)          # between two strides the ball is at his foot again: the leg still gets there
		"recover": var c := _theirs(m, p); return c != null and not p.busy() and p.fooled <= 0 and c.pos.distance_to(p.pos) < 2.8
		"shutter":
			var c := m.players[m.owner] if m.owner >= 0 else (m.players[m.shot.by] if not m.shot.is_empty() and m.tick - m.shot.tick < 20 else null)
			return c != null and c.team != p.team and not p.busy() and p.fooled <= 0 and c.pos.distance_to(p.pos) < 5.5 and absf(p.fwd().angle_to(c.pos - p.pos)) < 2.0          # he turns to the ball while he throws his leg out
		"sweep": return not p.busy() and p.fooled <= 0 and m.tick - p.slid > 150 and p.stamina > 0.12 and blocks(m, p) == null and (m.owner < 0 or _theirs(m, p) != null) and m.ball.flat().distance_to(p.pos) < 3.0
		"anchor": var c := _theirs(m, p); return c != null and not p.busy() and p.fooled <= 0 and c.pos.distance_to(p.pos) < 3.6          # he holds the button: what counts is that he holds it when the move comes
	return false
static func fits(m: FbSim, p: FbPlayer, a: String, one := {}) -> bool:
	var b := m.ball.flat(); var goal := FbPitch.goal(p.team); var own := FbPitch.own(p.team); var d := b.distance_to(goal)
	match a:
		"onetouch": return m.owner < 0 and not p.busy() and not m.passing.is_empty() and m.passing.to == p.id and m.players[m.passing.by].team == p.team and p.pos.distance_to(goal) < 13.0
		"swerve": return _mine(m, p) and d > 4.0 and d < 14.0 and absf(b.y) > 0.24 * absf(goal.x - b.x) and in_line(m, p, b, goal, 0.80)
		"calm": var o := m.nearest(p, 1 - p.team); return _mine(m, p) and d < NEAR and o != null and o.pos.distance_to(p.pos) < PRESSED
		"cannon": return _mine(m, p) and d >= FAR[0] and d < FAR[1]
		"boards", "thread", "givego":
			if not _mine(m, p) or p.act in FbKick.FOLLOW or p.charge > 0.0: return false
			var t := _ball_to(m, p, b, one); return not t.is_empty() and _pass_fits(m, p, a, t)
		"chain": return links(m, p) and FbSkill.marker(m, p, FbSkill.way(p), 3.0) != null
		"nutmeg":
			if not _may_move(m, p): return false
			var o := FbSkill.marker(m, p, FbSkill.way(p), 2.4); if o == null: return false
			var l := o.pos.distance_to(b); return FbDuel.open_legs(o) > 0.2 and o.act == A.NONE and o.vel.length() < STILL and l > 0.45 and l < 2.2 and absf(o.fwd().angle_to(b - o.pos)) < 0.55
		"spin": var o := m.nearest(p, 1 - p.team); return _may_move(m, p) and o != null and o.pos.distance_to(p.pos) < 1.3 and absf(FbSkill.way(p).angle_to(o.pos - p.pos)) > 1.0
		"burst": return _may_move(m, p) and p.vel.length() > 2.0 and FbSkill.marker(m, p, FbSkill.way(p), 3.2) != null
		"hook": var c := _theirs(m, p); return c != null and not p.busy() and p.fooled <= 0 and _leg_gets(m, p, 1.45) and away(m, c) > LOOSE
		"recover":
			var c := _theirs(m, p); if c == null or p.busy() or p.fooled > 0: return false
			return _behind(p, c, own) and c.pos.distance_to(p.pos) < 2.4
		"shutter": var c := blocks(m, p); return c != null and not p.busy() and p.fooled <= 0 and off_line(c.pos, own, p.pos) < 1.2
		"sweep":
			if p.busy() or p.fooled > 0 or m.last_touch < 0 or m.players[m.last_touch].team == p.team or m.owner >= 0 and _theirs(m, p) == null or m.tick - p.slid <= 150 or p.stamina <= 0.12 or m.ball.pos.y > 0.6 or blocks(m, p) != null: return false
			var l := b.distance_to(p.pos); return l > 0.6 and l < 2.5 and absf(p.fwd().angle_to(b - p.pos)) < 1.0
		"anchor": var c := _theirs(m, p); return c != null and not p.busy() and p.fooled <= 0 and c.pos.distance_to(p.pos) < FbSkill.NEAR and p.pos.distance_to(own) < c.pos.distance_to(own) and absf(p.fwd().angle_to(c.pos - p.pos)) < 1.3
	return false

# ---------------------------------------------------------------- what they do
## A kick is asked for, swings, and meets the ball up to half a second later. What counts is what the button said when he asked; it goes off, and begins to rest, when the ball leaves his foot.
## While the bar fills the button keeps the name it had at the press, unless something better turns up.
static func aims(m: FbSim, p: FbPlayer) -> void:
	if not p.data.has("arts"): return
	if p.charge < 1.5 / FbKick.FULL: p.mark = ""
	var a := pick(m, p, SHOTS); if a != "": p.mark = a
## The name goes with the kick from the moment the button is let go: his foot may need another stride to get to the ball.
static func meant(_m: FbSim, p: FbPlayer, _pass: bool) -> String: p.mark = ""; return p.kick.get("art", "")
const KEEP := 50                             # ticks a press with a name is remembered: at a sprint the ball is with his foot only every second or third step
## The press of a skill move: kept with the press while the ball is not at his foot yet.
static func press(m: FbSim, p: FbPlayer, fresh: bool, k: int) -> String:
	if not p.data.has("arts"): return ""
	if not fresh and p.ask_art != "" and ready(m, p, p.ask_art) and (p.lit.has(p.ask_art) or possible(m, p, p.ask_art)): return p.ask_art
	var a := pick(m, p, MOVES if not k in [K.FAKE_SHOT, K.FAKE_PASS] else ["chain", "burst"]); if fresh: p.ask_art = a
	return a
static func _off(m: FbSim, p: FbPlayer, a: String, on: int) -> String: p.info["art"] = a; use(m, p, a, on); return a
static func shot(m: FbSim, p: FbPlayer, d: Vector2) -> String:
	var a: String = p.info.get("wish", ""); if a == "" or not ready(m, p, a) or a == "onetouch" and not p.info.first or a in ["cannon", "swerve"] and not p.act in [A.SHOT, A.VOLLEY]: return ""
	var o := _in_way(m, p, m.ball.flat(), d) if a != "calm" else m.nearest(p, 1 - p.team); return _off(m, p, a, o.id if o != null else -1)
static func passing(m: FbSim, p: FbPlayer, banked: bool) -> String:
	var a: String = p.info.get("wish", ""); return "" if a == "" or not ready(m, p, a) or a == "boards" and not banked or a == "thread" and banked else _off(m, p, a, p.info.mate)
static func stray(p: FbPlayer) -> float: return {"cannon": 0.75, "onetouch": 0.55, "thread": 0.40, "boards": 0.40}.get(p.info.get("art", ""), 1.0)
static func force(p: FbPlayer) -> float: return {"cannon": 1.10, "thread": 1.12}.get(p.info.get("art", ""), 1.0)
## How much of the man beside him still counts.
static func nerve(p: FbPlayer) -> float: return 0.4 if doing(p, "calm") else 1.0
const ZIP := 60                              # ticks after a burst for which he runs with the ball as fast as without it
const AWAY := 44                             # ticks of extra push after a pass with givego

static func _in_way(m: FbSim, p: FbPlayer, from: Vector2, d: Vector2) -> FbPlayer:
	var far := 14.0; var out: FbPlayer = null
	for o in m.players:
		if o.team == p.team or not _stands(o): continue
		var e := o.pos - from; var k := e.dot(d); if k > 0.4 and k < far and absf(d.cross(e)) < 0.9: far = k; out = o
	return out
## A bent shot: which side it goes round and where between the posts it ends, so that it passes the men in the way with most room. How far a ball bends is what its spin can do in the air (FbBall): over 8 m about the width of a leg. Two men leave no room.
static func around(m: FbSim, p: FbPlayer, d: Vector2) -> Vector2:
	var from := m.ball.flat(); var g := FbPitch.goal_x(p.team); var most := -INF; var out := d
	for z: float in [-0.85, 0.0, 0.85]:
		var to := Vector2(g, z); var u := (to - from).normalized(); var l := from.distance_to(to); var up := 0.0034 * l * l; if absf(d.angle_to(u)) > 0.40: continue
		for s: float in [-1.0, 1.0]:
			var room := 1.2
			for o in m.players:
				if o.team == p.team or not _stands(o): continue
				var e := o.pos - from; var k := e.dot(u) / l; if k < 0.05 or k > 0.98: continue
				room = minf(room, absf(u.cross(e) + s * up * 4.0 * k * (1.0 - k)))
			room -= 0.05 * absf(z) + 0.02 * absf(d.angle_to(u))
			if room > most: most = room; out = u; p.info.curl = s
	return out
static func bend(p: FbPlayer) -> float: return 1.45 * maxf(1.0, 120.0 / lerpf(30.0, 160.0, p.r.curve)) if doing(p, "swerve") else 1.0

## The place on the boards from which the ball really comes to the man, with the pace it will have: tried out with a ball of its own, as somebody does who knows his wall.
static func off_boards(m: FbSim, p: FbPlayer, at: Vector2, v: float) -> Vector2:
	var q := m.players[p.info.mate]; var from := m.ball.flat(); var w := clampf(v * 1.25 + 0.8, 7.0, 16.0); var g := FbBall.new(); var x := at.x; var best := INF; var out := at
	for i in 5:
		var u := (Vector2(x, at.y) - from).normalized(); g.copy_from(m.ball); g.vel = FbPitch.up(u * w); g.spin = FbBall.rolling(u * w) * 0.35; g.area = -1; var turned := false; var miss := INF; var off := 0.0
		for k in 130:
			g.step(); turned = turned or not g.hits.is_empty() and absf(g.pos.z) > FbPitch.HALF_W - 0.6
			if not turned: continue
			var e := g.flat() - FbPitch.clamp_in(q.pos + q.vel * minf(k * FbPitch.TICK, 0.9), 0.7); if e.length() < miss: miss = e.length(); off = e.x
			elif e.length() > miss + 0.8: break
		if miss < best: best = miss; out = Vector2(x, at.y)
		if miss < 0.15 or miss == INF: break
		x = clampf(x - off * 0.6, -FbPitch.HALF_L + 0.4, FbPitch.HALF_L - 0.4)
	return out

# ---- moves ----
## [move, side] for the press that is a skill; c is what the press would have been.
static func move(m: FbSim, p: FbPlayer, a: String, c: Array) -> Array:
	match a:
		"nutmeg": return [K.CUT, c[1]]          # a short push of the inside of the foot
		"spin": var u := FbSkill.way(p); var o := m.nearest(p, 1 - p.team); return [K.ROULETTE, -1 if (o.pos - p.pos).dot(Vector2(-u.y, u.x)) > 0.0 else 1]          # away from him
		"chain": return [c[0] if c[0] != p.trick else (K.CROQUETA if p.trick != K.CROQUETA else K.ELASTICO), c[1]]
	return c
static func moved(m: FbSim, p: FbPlayer, a: String) -> void:
	var i := p.info; var o := FbSkill.marker(m, p, FbSkill.way(p), 3.2) if a != "spin" else m.nearest(p, 1 - p.team); if o != null: i.on = o.id
	if a == "nutmeg" and o != null: i["aside"] = i.exit; i.exit = (o.pos - m.ball.flat()).normalized(); i.tell = 999          # no feint: he plays it through
	var _a := _off(m, p, a, i.on)
## The push between the legs. The gap is a hand wider than the ball: from an angle, or at a man who steps aside meanwhile, it hits a leg. If the legs have closed he takes it past him as with any other move.
static func through(m: FbSim, p: FbPlayer) -> bool:
	var i := p.info; if i.on < 0: return false
	var o := m.players[i.on]; var from := m.ball.flat(); var v := 7.0; var to := o.pos + o.vel * (from.distance_to(o.pos) / v); var d := (to - from).normalized()
	if FbDuel.open_legs(o) < 0.2 or absf(o.fwd().angle_to(-d)) > 0.55: i.exit = i.get("aside", i.exit); return false
	d = d.rotated(deg_to_rad(m.rng.randfn() * lerpf(2.6, 1.2, p.r.technique))); m.ball.vel = FbPitch.up(d * v); m.ball.spin = FbBall.rolling(d * v) * 0.7; m.fresh(); p.next_touch = {}; p.boost = 36; return true

# ---- against the ball ----
## His legs do not believe this move.
static func holds(m: FbSim, p: FbPlayer, o: FbPlayer) -> bool:
	if not ready(m, o, "anchor") or not (o.it.shield or o.stance) or o.act != A.NONE: return false
	use(m, o, "anchor", p.id); return true
## A tackle, a slide or a block that has just begun.
static func goes(m: FbSim, p: FbPlayer, a: String, c: FbPlayer = null) -> void:
	if a == "" or a == "recover" and (c == null or c.team == p.team): return          # nobody to chase any more: an ordinary tackle
	var _a := _off(m, p, a, c.id if c != null else -1)
	if a == "sweep": p.info.v += 1.0
	if a == "shutter": p.act_len = STAYS + 6
	if a == "recover": _chase(m, p, c)
	if a == "hook" and c != null: var k := _lunge(m, p, c).x; if k > 7: p.info.hit = k; p.act_len = k + 18; p.info.at = m.ball_at(m.tick + k)          # he goes in now, and his leg is there when the ball is away from the foot
static func leg(p: FbPlayer) -> float: return {"hook": 1.25, "recover": 1.15}.get(p.info.get("art", ""), 1.0)
static func tackle(p: FbPlayer) -> float: return {"hook": 0.22, "recover": 0.15}.get(p.info.get("art", ""), 0.0)
const WIDE := [0.72, -0.36, -0.55]                  # m to the side: where a shutter has a leg that an ordinary block has not
const STAYS := 40                            # ticks: until the shot has left, not only until he thinks it will
## The last stride of a man who runs after him, a tenth faster than he can run on.
static func stride(p: FbPlayer) -> float: return 1.10 if doing(p, "recover") and p.t <= p.info.hit + 1 else 1.0
## Beside the man, level with his ball: never through him from behind.
static func _beside(c: FbPlayer, s: float, side: float) -> Vector2:
	var u := c.vel.normalized() if c.vel.length() > 0.8 else c.fwd(); return c.pos + c.vel * s + u * 0.35 + Vector2(-u.y, u.x) * (side * 0.62)
static func _side_of(m: FbSim, p: FbPlayer, c: FbPlayer) -> float:
	var u := c.vel.normalized() if c.vel.length() > 0.8 else c.fwd(); var r := Vector2(-u.y, u.x); var x := (p.pos - c.pos).dot(r); if absf(x) < 0.12: x = (m.ball.flat() - c.pos).dot(r)
	return 1.0 if x > 0.0 else -1.0
## Ticks until he is there; 26: he does not get there.
static func _catch(p: FbPlayer, c: FbPlayer, side: float) -> int:
	var k := 8
	while k < 26 and _beside(c, k * FbPitch.TICK, side).distance_to(p.pos) > (p.vel.length() + p.vmax * 1.1) * 0.5 * k * FbPitch.TICK + 0.15: k += 1
	return k
static func _chase(m: FbSim, p: FbPlayer, c: FbPlayer) -> void:
	p.info["side"] = _side_of(m, p, c); p.info["man"] = c.id; p.info.hit = _catch(p, c, p.info.side); p.act_len = p.info.hit + 18
static func after(m: FbSim, p: FbPlayer, b: Vector2) -> void:
	var c := m.players[p.info.man]; var s := maxi(p.info.hit - p.t, 1) * FbPitch.TICK
	p.look = FbPitch.yaw(b - p.pos); p.want = ((_beside(c, s, p.info.side) - p.pos) / s).limit_length(p.vmax * 1.1); p.boost = maxi(p.boost, 2)
