class_name FbArts
## The skills of a footballer (CR-142), on the frame of Arts: each belongs to a button that is there already and to a situation. When both are right and it has rested, the same press does more than usual.
## The ball stays free, nobody is put anywhere and nobody is walked through: a body in the way stops every one of them. data.arts = {skill: stars 0..2}; without it nothing here ever happens, not even a draw of chance.
const A := FbPlayer.Act
const K := FbIntent.Skill
## The button it belongs to, as the screen calls it: in defence SHOOT tackles, PASS slides or blocks and SKILL is the jockey. Of two that fit at once the one that comes first here is meant: the rarer situation.
const ALL := {"onetouch": "shoot", "swerve": "shoot", "calm": "shoot", "cannon": "shoot", "boards": "pass", "thread": "pass", "givego": "pass", "chain": "skill", "nutmeg": "skill", "spin": "skill", "burst": "skill",
	"hook": "shoot", "recover": "shoot", "shutter": "pass", "sweep": "pass", "anchor": "skill"}
const DEFENCE := ["hook", "recover", "sweep", "shutter", "anchor"]
## Five for everybody; the first three are there from the first match.
const OF := {"lok": ["burst", "nutmeg", "chain", "spin", "givego"], "mika": ["swerve", "onetouch", "calm", "givego", "chain"], "rocco": ["hook", "anchor", "sweep", "shutter", "cannon"],
	"imani": ["recover", "onetouch", "burst", "sweep", "calm"], "chiu": ["thread", "boards", "hook", "spin", "swerve"], "bao": ["cannon", "shutter", "anchor", "hook", "calm"]}
const SLOTS := 3
const REST := [840, 720, 600]                # ticks until it can be used again, by stars
const PAY := 5.0                             # energy for the signature move
const SHOTS := ["onetouch", "swerve", "calm", "cannon"]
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
static func can(m: FbSim, p: FbPlayer, a: String) -> bool: return ready(m, p, a) and fits(m, p, a)
static func use(m: FbSim, p: FbPlayer, a: String, on := -1) -> void:
	p.rest[a] = m.tick + REST[p.data.arts[a]]; p.used[a] = p.used.get(a, 0) + 1; FbUlt.gain(p, PAY); m.emit("ART", p.id, {"art": a, "on": on})
static func doing(p: FbPlayer, a: String) -> bool: return p.info.get("art", "") == a
## The first of these that is ready and fits, or "".
static func pick(m: FbSim, p: FbPlayer, which: Array) -> String:
	if p.data.has("arts"): for a: String in which: if can(m, p, a): return a
	return ""
## What the buttons would do now: {button: skill}.
static func now(m: FbSim, p: FbPlayer) -> Dictionary:
	var r := {}
	if p.data.has("arts") and not p.data.arts.is_empty() and m.live() and p.out <= 0 and not p.act in [A.STUMBLE, A.FALL, A.GETUP]:
		for a: String in ALL: if not r.has(ALL[a]) and can(m, p, a): r[ALL[a]] = a
	return r

# ---------------------------------------------------------------- situations: what a player can see for himself
const FAR := [9.0, 16.0]                     # m to the goal for a cannon: nearer it is an ordinary shot, further off nobody shoots
const NEAR := 5.0
static func _mine(m: FbSim, p: FbPlayer) -> bool: return m.owner == p.id and p.out <= 0
static func _theirs(m: FbSim, p: FbPlayer) -> FbPlayer: return m.players[m.owner] if m.owner >= 0 and m.players[m.owner].team != p.team else null
static func _stands(o: FbPlayer) -> bool: return o.out <= 0 and not o.act in [A.FALL, A.GETUP]
## Free for a new act: a first touch that is over does not count.
static func _free(p: FbPlayer) -> bool: return p.act == A.NONE or p.act == A.TRAP and p.t > p.info.hit
## How far a man stands from the line between two places, or 9 when he is not between them.
static func off_line(a: Vector2, b: Vector2, o: Vector2) -> float:
	var l := a.distance_to(b); var u := (b - a) / maxf(l, 0.01); var k := (o - a).dot(u)
	return absf((o - a).cross(u)) if k > 0.4 and k < l - 0.2 else 9.0
static func in_line(m: FbSim, p: FbPlayer, a: Vector2, b: Vector2, wide: float) -> bool:
	for o in m.players: if o.team != p.team and _stands(o) and off_line(a, b, o.pos) < wide: return true
	return false
## The man a pass would go to now, and the way it would take: {mate, to, via}.
static func _ball_to(m: FbSim, p: FbPlayer) -> Dictionary:
	var kind := p.it.pass_kind; var q := FbKick.choose(m, p, p.it.way(), p.it.pass_to, kind); if q < 0: return {}
	var from := m.ball.flat(); var to: Vector2 = FbKick.lead(m, p, m.players[q], kind, 0.3).p
	return {"mate": q, "to": to, "via": FbKick.bank(m, p, from, to, p.it.way()) if kind != FbIntent.PassKind.LOFTED else {}, "high": kind == FbIntent.PassKind.LOFTED}
## The next move may begin: the press would not be lost.
static func _may_move(m: FbSim, p: FbPlayer) -> bool: return _mine(m, p) and _free(p) and m.tick - p.skilled >= FbSkill.REST and p.stamina >= 0.08 and p.kick.is_empty() and p.charge <= 0.0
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
const LOOSE := 0.78                          # m: further from the man than this his ball is there for a hook
## Would the slide button be a block now? The same question as in FbDuel.buttons.
static func blocks(m: FbSim, p: FbPlayer) -> FbPlayer:
	var c := m.players[m.owner] if m.owner >= 0 else (m.players[m.shot.by] if not m.shot.is_empty() and m.tick - m.shot.tick < 20 else null)
	return c if c != null and c.team != p.team and (c.charge > 0.0 or c.act in [A.SHOT, A.CHIP, A.VOLLEY]) and c.pos.distance_to(p.pos) < 5.0 and p.fwd().angle_to(c.pos - p.pos) < 1.4 else null

static func fits(m: FbSim, p: FbPlayer, a: String) -> bool:
	var b := m.ball.flat(); var goal := FbPitch.goal(p.team); var own := FbPitch.own(p.team); var d := b.distance_to(goal)
	match a:
		"onetouch": return m.owner < 0 and not m.passing.is_empty() and m.passing.to == p.id and m.players[m.passing.by].team == p.team and p.pos.distance_to(goal) < 13.0
		"swerve": return _mine(m, p) and d > 4.0 and d < 14.0 and absf(b.y) > 0.24 * absf(goal.x - b.x) and in_line(m, p, b, goal, 0.80)
		"calm": var o := m.nearest(p, 1 - p.team); return _mine(m, p) and d < NEAR and o != null and o.pos.distance_to(p.pos) < 1.8
		"cannon": return _mine(m, p) and d >= FAR[0] and d < FAR[1]
		"boards", "thread", "givego":
			if not _mine(m, p) or p.act in FbKick.FOLLOW or p.charge > 0.0: return false
			var t := _ball_to(m, p); if t.is_empty(): return false
			if a == "boards": return not t.via.is_empty()
			if a == "thread": return t.via.is_empty() and not t.high and in_line(m, p, b, t.to, 1.0)
			var o := m.nearest(p, 1 - p.team); return o != null and o.pos.distance_to(p.pos) < 2.5
		"chain": return links(m, p) and FbSkill.marker(m, p, FbSkill.way(p), 3.0) != null
		"nutmeg":
			if not _may_move(m, p): return false
			var o := FbSkill.marker(m, p, FbSkill.way(p), 2.4); if o == null: return false
			var l := o.pos.distance_to(b); return FbDuel.open_legs(o) > 0.2 and o.act == A.NONE and o.vel.length() < 1.8 and l > 0.45 and l < 2.0 and absf(o.fwd().angle_to(b - o.pos)) < 0.40
		"spin": var o := m.nearest(p, 1 - p.team); return _may_move(m, p) and o != null and o.pos.distance_to(p.pos) < 1.3 and absf(FbSkill.way(p).angle_to(o.pos - p.pos)) > 1.0
		"burst": return _may_move(m, p) and p.vel.length() > 2.0 and FbSkill.marker(m, p, FbSkill.way(p), 3.2) != null
		"hook": var c := _theirs(m, p); return c != null and not p.busy() and p.fooled <= 0 and b.distance_to(p.pos) < 2.0 and away(m, c) > LOOSE
		"recover":
			var c := _theirs(m, p); if c == null or p.busy() or p.fooled > 0: return false
			var to := c.pos - p.pos; return to.length() > 0.5 and to.length() < 2.4 and c.vel.length() > 1.5 and to.normalized().dot(c.vel.normalized()) > 0.45 and p.pos.distance_to(own) > c.pos.distance_to(own) + 0.2
		"shutter": var c := blocks(m, p); return c != null and not p.busy() and p.fooled <= 0 and off_line(c.pos, own, p.pos) < 1.2
		"sweep":
			if p.busy() or p.fooled > 0 or m.last_touch < 0 or m.players[m.last_touch].team == p.team or m.owner >= 0 and _theirs(m, p) == null or m.tick - p.slid <= 150 or p.stamina <= 0.12 or m.ball.pos.y > 0.6 or blocks(m, p) != null: return false
			var l := b.distance_to(p.pos); return l > 0.6 and l < 2.5 and absf(p.fwd().angle_to(b - p.pos)) < 1.0
		"anchor": var c := _theirs(m, p); return c != null and not p.busy() and p.fooled <= 0 and c.pos.distance_to(p.pos) < FbSkill.NEAR and p.pos.distance_to(own) < c.pos.distance_to(own) and absf(p.fwd().angle_to(c.pos - p.pos)) < 1.3
	return false
