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
## A thumb comes later than the eye: a press up to a quarter of a second after the situation was last there still counts, as long as it can be done at all. This is worked out once, at the end of every tick (p.lit); the button and the press both read it there, so that the name is always what the press does.
const HOLD := 15                             # ticks
static func watch(m: FbSim, p: FbPlayer, n := 1) -> void:          # n: ticks since the last look
	for a: String in p.data.arts:
		if not m.live() or m.tick < p.rest.get(a, 0): p.lit.erase(a)
		elif fits(m, p, a): p.lit[a] = HOLD
		elif p.lit.has(a):
			p.lit[a] -= n; if p.lit[a] <= 0 or not possible(m, p, a): p.lit.erase(a)
	if p.mark != "" and (p.charge <= 0.0 or not possible(m, p, p.mark)): p.mark = ""
static func use(m: FbSim, p: FbPlayer, a: String, on := -1) -> void:
	p.rest[a] = m.tick + REST[p.data.arts[a]]; p.used[a] = p.used.get(a, 0) + 1; FbUlt.gain(p, PAY); m.emit("ART", p.id, {"art": a, "on": on})
static func doing(p: FbPlayer, a: String) -> bool: return p.info.get("art", "") == a
## Which of these a press is: the one the button shows, else one that has become right in this very tick, else "".
static func pick(m: FbSim, p: FbPlayer, which: Array) -> String:
	if not p.data.has("arts") or p.data.arts.is_empty(): return ""
	for a: String in which: if p.lit.has(a) and ready(m, p, a): return a
	for a: String in which: if ready(m, p, a) and fits(m, p, a): return a
	return ""
## What the buttons would do now: {button: skill}.
static func now(m: FbSim, p: FbPlayer) -> Dictionary:
	var r := {}; if p.lit.is_empty() and p.mark == "" or not m.live() or p.out > 0 or p.act in [A.STUMBLE, A.FALL, A.GETUP]: return r
	for a: String in ALL: if p.lit.has(a) and not r.has(ALL[a]) and ready(m, p, a): r[ALL[a]] = a
	if p.charge > 0.0 and not r.has("shoot") and p.mark != "" and ready(m, p, p.mark): r["shoot"] = p.mark          # his bar fills for it
	return r

# ---------------------------------------------------------------- situations: what a player can see for himself
const FAR := [9.0, 16.0]                     # m to the goal for a cannon: nearer it is an ordinary shot, further off nobody shoots
const NEAR := 5.0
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
static func in_line(m: FbSim, p: FbPlayer, a: Vector2, b: Vector2, wide: float) -> bool:
	for o in m.players: if o.team != p.team and _stands(o) and off_line(a, b, o.pos) < wide: return true
	return false
## The man a pass would go to now, and the way it would take: {mate, to, via}.
static func _ball_to(m: FbSim, p: FbPlayer, sure := false) -> Dictionary:
	var kind := p.it.pass_kind; var q := FbKick.choose(m, p, p.it.way(), p.it.pass_to, kind); if q < 0: return {}
	var from := m.ball.flat(); var to: Vector2 = FbKick.lead(m, p, m.players[q], kind, 0.3).p
	return {"mate": q, "to": to, "via": FbKick.bank(m, p, from, to, p.it.way(), sure) if kind != FbIntent.PassKind.LOFTED else {}, "high": kind == FbIntent.PassKind.LOFTED}
static func _pass_fits(m: FbSim, p: FbPlayer, a: String, t: Dictionary) -> bool:
	if a == "boards": return not t.via.is_empty()
	if a == "thread": return not t.high and in_line(m, p, m.ball.flat(), t.to, 1.0) and not in_line(m, p, m.ball.flat(), t.to, THIN)
	var o := m.nearest(p, 1 - p.team); return o != null and o.pos.distance_to(p.pos) < 2.5
## The next move may begin: the press would not be lost, and the ball is not three metres ahead of him.
static func _may_move(m: FbSim, p: FbPlayer, far := 1.4) -> bool: return _mine(m, p) and _free(p) and m.tick - p.skilled >= FbSkill.REST and p.stamina >= 0.08 and p.kick.is_empty() and p.charge <= 0.0 and m.ball.flat().distance_to(p.pos) < far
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

## The situation has gone a moment ago: can it still be done?
static func possible(m: FbSim, p: FbPlayer, a: String) -> bool:
	match a:
		"onetouch": return fits(m, p, a)
		"swerve", "calm", "cannon": return _mine(m, p)
		"boards", "thread", "givego":
			if not _mine(m, p) or p.act in FbKick.FOLLOW or p.charge > 0.0: return false
			var t := _ball_to(m, p, a == "boards"); return not t.is_empty() and (a == "givego" or not t.high and (not t.via.is_empty() if a == "boards" else not in_line(m, p, m.ball.flat(), t.to, THIN)))
		"chain": return links(m, p)
		"nutmeg": return _may_move(m, p, 2.2) and FbSkill.marker(m, p, FbSkill.way(p), 2.4) != null
		"spin": var o := m.nearest(p, 1 - p.team); return _may_move(m, p, 2.2) and o != null and o.pos.distance_to(p.pos) < 1.8
		"burst": return _may_move(m, p, 2.2) and p.vel.length() > 1.5
		"hook": return _theirs(m, p) != null and not p.busy() and p.fooled <= 0 and _leg_gets(m, p, 1.52)
		"recover": var c := _theirs(m, p); return c != null and not p.busy() and p.fooled <= 0 and c.pos.distance_to(p.pos) < 2.8
		"shutter":
			var c := m.players[m.owner] if m.owner >= 0 else (m.players[m.shot.by] if not m.shot.is_empty() and m.tick - m.shot.tick < 20 else null)
			return c != null and c.team != p.team and not p.busy() and p.fooled <= 0 and c.pos.distance_to(p.pos) < 5.5 and absf(p.fwd().angle_to(c.pos - p.pos)) < 1.6
		"sweep": return not p.busy() and p.fooled <= 0 and m.tick - p.slid > 150 and p.stamina > 0.12 and blocks(m, p) == null and (m.owner < 0 or _theirs(m, p) != null) and m.ball.flat().distance_to(p.pos) < 3.0
		"anchor": return fits(m, p, a)
	return false
static func fits(m: FbSim, p: FbPlayer, a: String) -> bool:
	var b := m.ball.flat(); var goal := FbPitch.goal(p.team); var own := FbPitch.own(p.team); var d := b.distance_to(goal)
	match a:
		"onetouch": return m.owner < 0 and not p.busy() and not m.passing.is_empty() and m.passing.to == p.id and m.players[m.passing.by].team == p.team and p.pos.distance_to(goal) < 13.0
		"swerve": return _mine(m, p) and d > 4.0 and d < 14.0 and absf(b.y) > 0.24 * absf(goal.x - b.x) and in_line(m, p, b, goal, 0.80)
		"calm": var o := m.nearest(p, 1 - p.team); return _mine(m, p) and d < NEAR and o != null and o.pos.distance_to(p.pos) < 1.8
		"cannon": return _mine(m, p) and d >= FAR[0] and d < FAR[1]
		"boards", "thread", "givego":
			if not _mine(m, p) or p.act in FbKick.FOLLOW or p.charge > 0.0: return false
			var t := _ball_to(m, p); return not t.is_empty() and _pass_fits(m, p, a, t)
		"chain": return links(m, p) and FbSkill.marker(m, p, FbSkill.way(p), 3.0) != null
		"nutmeg":
			if not _may_move(m, p): return false
			var o := FbSkill.marker(m, p, FbSkill.way(p), 2.4); if o == null: return false
			var l := o.pos.distance_to(b); return FbDuel.open_legs(o) > 0.2 and o.act == A.NONE and o.vel.length() < 1.8 and l > 0.45 and l < 2.0 and absf(o.fwd().angle_to(b - o.pos)) < 0.40
		"spin": var o := m.nearest(p, 1 - p.team); return _may_move(m, p) and o != null and o.pos.distance_to(p.pos) < 1.3 and absf(FbSkill.way(p).angle_to(o.pos - p.pos)) > 1.0
		"burst": return _may_move(m, p) and p.vel.length() > 2.0 and FbSkill.marker(m, p, FbSkill.way(p), 3.2) != null
		"hook": var c := _theirs(m, p); return c != null and not p.busy() and p.fooled <= 0 and _leg_gets(m, p, 1.45) and away(m, c) > LOOSE
		"recover":
			var c := _theirs(m, p); if c == null or p.busy() or p.fooled > 0: return false
			var to := c.pos - p.pos; return to.length() > 0.5 and to.length() < 2.4 and c.vel.length() > 1.5 and to.normalized().dot(c.vel.normalized()) > 0.45 and p.pos.distance_to(own) > c.pos.distance_to(own) + 0.2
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
	var a := pick(m, p, MOVES if not k in [K.FAKE_SHOT, K.FAKE_PASS] else ["chain", "burst"])
	if fresh: p.ask_art = a
	elif a == "" and p.ask_art != "" and ready(m, p, p.ask_art) and possible(m, p, p.ask_art): a = p.ask_art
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
	if a == "": return
	var _a := _off(m, p, a, c.id if c != null else -1)
	if a == "sweep": p.info.v += 1.0
	if a == "shutter": p.act_len = STAYS + 6
	if a == "recover": _chase(m, p, c)
static func leg(p: FbPlayer) -> float: return {"hook": 1.25, "recover": 1.15}.get(p.info.get("art", ""), 1.0)
static func tackle(p: FbPlayer) -> float: return {"hook": 0.22, "recover": 0.15}.get(p.info.get("art", ""), 0.0)
const WIDE := [0.72, -0.36, -0.55]                  # m to the side: where a shutter has a leg that an ordinary block has not
const STAYS := 40                            # ticks: until the shot has left, not only until he thinks it will
## The last stride of a man who runs after him, a tenth faster than he can run on.
static func stride(p: FbPlayer) -> float: return 1.10 if doing(p, "recover") and p.t <= p.info.hit + 1 else 1.0
## Beside the man, level with his ball: never through him from behind.
static func _beside(p: FbPlayer, c: FbPlayer, s: float) -> Vector2:
	var u := c.vel.normalized() if c.vel.length() > 0.8 else c.fwd(); return c.pos + c.vel * s + u * 0.35 + Vector2(-u.y, u.x) * (float(p.info.side) * 0.62)
static func _chase(m: FbSim, p: FbPlayer, c: FbPlayer) -> void:
	var u := c.vel.normalized() if c.vel.length() > 0.8 else c.fwd(); var r := Vector2(-u.y, u.x); var x := (p.pos - c.pos).dot(r); if absf(x) < 0.12: x = (m.ball.flat() - c.pos).dot(r)
	p.info["side"] = 1.0 if x > 0.0 else -1.0; p.info["man"] = c.id; var k := 8
	while k < 26 and _beside(p, c, k * FbPitch.TICK).distance_to(p.pos) > (p.vel.length() + p.vmax * 1.1) * 0.5 * k * FbPitch.TICK + 0.15: k += 1
	p.info.hit = k; p.act_len = k + 18
static func after(m: FbSim, p: FbPlayer, b: Vector2) -> void:
	var c := m.players[p.info.man]; var s := maxi(p.info.hit - p.t, 1) * FbPitch.TICK
	p.look = FbPitch.yaw(b - p.pos); p.want = ((_beside(p, c, s) - p.pos) / s).limit_length(p.vmax * 1.1); p.boost = maxi(p.boost, 2)
