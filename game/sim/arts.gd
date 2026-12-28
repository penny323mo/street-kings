class_name Arts
## The skills of a character (CR-141). Each belongs to a button that is there already and to a situation: when both are right and it has rested, the same press does more than usual.
## None of them makes a basket sure: size, ratings and timing count as before, and every one has an answer (art_x.* in text.gd). data.arts = {skill: stars 0..2}; without it nothing here ever happens.
const Act = PlayerSim.Act
const B = MatchSim.B
## The button it belongs to, as the screen calls it: in defence SHOOT blocks, PASS steals and SKILL guards.
const ALL := {"corner": "shoot", "catch": "shoot", "glass": "shoot", "space": "shoot", "teardrop": "shoot", "power": "shoot", "poster": "shoot", "needle": "pass", "kick": "pass", "first": "skill", "bully": "skill",
	"pick": "pass", "lane": "skill", "wall": "skill", "chase": "shoot", "roof": "shoot", "box": "shoot"}
const DEFENCE := ["pick", "lane", "wall", "chase", "roof", "box"]
## Five for everybody; the first three are there from the first match.
const OF := {"lok": ["first", "needle", "pick", "teardrop", "kick"], "mika": ["corner", "catch", "space", "pick", "teardrop"], "rocco": ["power", "wall", "lane", "bully", "pick"],
	"imani": ["poster", "first", "chase", "box", "catch"], "chiu": ["glass", "needle", "box", "wall", "kick"], "bao": ["roof", "box", "bully", "poster", "power"],
	"ning": ["wall", "pick", "first", "corner", "lane"], "nuno": ["space", "glass", "catch", "teardrop", "needle"], "hoi": ["lane", "chase", "corner", "catch", "pick"],
	"teo": ["box", "wall", "power", "roof", "bully"], "sena": ["chase", "first", "kick", "poster", "space"], "lou": ["roof", "teardrop", "glass", "box", "chase"]}
const SLOTS := 3
const REST := [840, 720, 600]                # ticks until it can be used again, by stars
const PAY := 5.0                             # energy for the signature move

static func pool(d: Dictionary) -> Array: return OF.get(d.get("look", d.id), OF.lok)
static func plain(d: Dictionary) -> Dictionary:
	var r := {}; for a: String in pool(d).slice(0, SLOTS): r[a] = 0
	return r
static func has(p: PlayerSim, a: String) -> bool: return p.data.has("arts") and p.data.arts.has(a)
static func ready(m: MatchSim, p: PlayerSim, a: String) -> bool: return p.data.has("arts") and p.data.arts.has(a) and m.tick >= p.rest.get(a, 0)
## 0..1: how far it has rested.
static func rested(m: MatchSim, p: PlayerSim, a: String) -> float: return 1.0 - clampf((p.rest.get(a, 0) - m.tick) / float(REST[p.data.arts[a]]), 0.0, 1.0)
## A thumb comes later than the eye: a press up to a third of a second after the situation was last there still counts, as long as it can be done at all. The button and the press ask the same question, so the name is what the press does.
const HOLD := 32                             # ticks
static func watch(m: MatchSim, p: PlayerSim) -> void: for a: String in p.data.arts: if ready(m, p, a) and fits(m, p, a): p.lit[a] = m.tick + HOLD
static func can(m: MatchSim, p: PlayerSim, a: String) -> bool: return ready(m, p, a) and (m.tick <= p.lit.get(a, -1) and possible(m, p, a) or fits(m, p, a))
static func use(m: MatchSim, p: PlayerSim, a: String, on := -1) -> void:
	p.lit.erase(a); p.rest[a] = m.tick + REST[p.data.arts[a]]; p.used[a] = p.used.get(a, 0) + 1; Ult.gain(m, p, PAY); m.emit("ART", p.id, {"art": a, "on": on})
static func doing(p: PlayerSim, a: String) -> bool: return p.info.get("art", "") == a
## The first of these that is ready and fits, or "".
static func pick(m: MatchSim, p: PlayerSim, which: Array) -> String:
	if p.data.has("arts"): for a: String in which: if can(m, p, a): return a
	return ""
## What the button named when it was pressed goes with the press, if it can still be done when the body is ready for it; else one that has become right since.
static func asked(m: MatchSim, p: PlayerSim, which: Array, wish: String) -> String: return wish if wish in which and ready(m, p, wish) and possible(m, p, wish) else pick(m, p, which)
static func wish(m: MatchSim, p: PlayerSim, k: String) -> String: return now(m, p).get({"shoot": "shoot", "jump": "shoot", "pass": "pass", "steal": "pass", "skill": "skill"}[k], "")
## What the buttons would do now: {button: skill}.
static func now(m: MatchSim, p: PlayerSim) -> Dictionary:
	var r := {}
	if m.coming(p.id): return soon(m, p)
	if p.data.has("arts") and m.phase == MatchSim.Phase.LIVE and not p.act in [Act.STUMBLE, Act.FALL, Act.LAYUP, Act.DUNK, Act.PASS]:
		for a: String in p.data.arts: if not r.has(ALL[a]) and can(m, p, a): r[ALL[a]] = a
	return r

## A pass is on its way to him: what SHOOT will be where he gets it (CR-144).
static func soon(m: MatchSim, p: PlayerSim) -> Dictionary:
	var at: Vector2 = m.passing.aim; var d := at.length(); var u := -at / maxf(d, 0.1)
	if p.data.has("arts") and (d > 4.8 or d > 1.5 and p.vel.dot(u) < 1.6 and p.intent.move.dot(u) < 0.35): for a: String in p.data.arts: if a in ["corner", "catch", "glass"] and ready(m, p, a) and _spot(a, at): return {"shoot": a}
	return {}
## The part of a situation that is only where he stands.
static func _spot(a: String, at: Vector2) -> bool:
	var d := at.length()
	match a:
		"corner": return Court.is_three(at) and absf(at.x) > 5.4 and at.y < 2.7
		"catch": return d > 3.4 and d < 8.4
		"glass": return d > 2.4 and d < 5.6 and at.y > 0.7 and absf(at.x) / d > 0.42 and absf(at.x) / d < 0.93
	return false

# ---------------------------------------------------------------- situations: what a player can see for himself
static func _holder(m: MatchSim, p: PlayerSim) -> PlayerSim: return m.players[m.owner] if m.owner >= 0 and m.players[m.owner].team != p.team else null
static func _mine(m: MatchSim, p: PlayerSim) -> bool: return m.owner == p.id and m.cleared and not p.air
static func _near(m: MatchSim, p: PlayerSim, far: float) -> PlayerSim:
	var best: PlayerSim = null
	for o in m.opp_team(p.team):
		var d := o.pos.distance_to(p.pos)
		if d < far: far = d; best = o
	return best
## Still to shoot, or already on his way up with it.
static func _shooting(m: MatchSim, p: PlayerSim) -> bool: return p.act == Act.SHOT and not p.info.get("wait", false) or p.act in [Act.NONE, Act.CATCH] and Moves.finish_kind(m, p, 0.12) == "shot"
static func _caught(m: MatchSim, p: PlayerSim, late := 110) -> bool:
	return m.passing.get("to_", -1) == p.id and m.tick - m.passing.get("at", -999) < late and (p.info.get("fresh", false) if p.act == Act.SHOT and not p.info.get("wait", false) else m.bstate == B.HELD and not m.dribble_used)
## How far a man stands from the line between two others, or 9 when he is not between them.
static func _off_line(a: Vector2, b: Vector2, o: Vector2) -> float:
	var l := a.distance_to(b); var u := (b - a) / maxf(l, 0.01); var k := (o - a).dot(u)
	return (o - a - u * k).length() if k > 0.6 and k < l - 0.25 else 9.0

static func fits(m: MatchSim, p: PlayerSim, a: String) -> bool:
	var d := p.pos.length()
	match a:
		"corner": return _mine(m, p) and _spot(a, p.pos) and _shooting(m, p)
		"catch": return _mine(m, p) and _spot(a, p.pos) and _caught(m, p) and _shooting(m, p)
		"glass": return _mine(m, p) and _spot(a, p.pos) and _shooting(m, p)
		"space": return Moves.step_shot(m, p) and _near(m, p, 2.4) != null
		"teardrop":
			if not _mine(m, p) or d < 2.3 or d > 5.0 or Moves.finish_kind(m, p, 0.12) != "layup": return false
			var w := Finish._wall(m, p); return w != null and w.reach > p.reach + 0.04
		"power":
			if not _mine(m, p) or d < 0.9 or d > NEAR or Moves.finish_kind(m, p, 0.12) != "layup": return false
			var w := Finish._wall(m, p); return w != null and w.pos.distance_to(p.pos) < 1.8
		"poster": return _mine(m, p) and over(m, p, p.pos)
		"needle", "kick":
			if m.owner != p.id or p.air or p.busy() or m.n < 2: return false
			var to: int = Moves.pick_receiver(m, p, p.intent.move); if to < 0: return false
			var q := m.players[to]
			if a == "kick": return m.cleared and d < 4.4 and q.pos.length() > 5.0 and _near(m, p, 1.8) != null
			for o in m.opp_team(p.team): if _off_line(p.pos, q.pos, o.pos) < 0.80: return true
			return false
		"first": return _mine(m, p) and d > 2.6 and p.act in [Act.NONE, Act.CATCH] and _dribbles(m) and m.tick - p.chain_at > Moves.CHAIN_GAP and p.intent.move.length() > 0.35 and _ahead(m, p, 2.6) != null
		"bully":
			if not _mine(m, p) or d < 1.4 or d > 5.8 or not _dribbles(m) or p.act != Act.NONE: return false
			var o := _ahead(m, p, 1.6); return o != null and o.mass <= p.mass + 4.0
		"pick": var h := _holder(m, p); return h != null and (not p.busy() or p.act == Act.STEAL) and m.bstate == B.DRIBBLE and h.pos.distance_to(p.pos) < 1.5 and (Court.flat(m.ball.pos) - h.pos).dot((p.pos - h.pos).normalized()) > 0.05
		"lane":
			var h := _holder(m, p); if h == null or h.pos.distance_to(p.pos) < 1.4: return false
			for q in m.mates(h): if _off_line(h.pos, q.pos, p.pos) < 1.0: return true
			return false
		"wall": var h := _holder(m, p); return h != null and h.pos.length() < 8.4 and h.pos.distance_to(p.pos) < 2.4 and p.pos.length() < h.pos.length()
		"chase":
			var h := _holder(m, p); if h == null or p.air: return false
			var l := h.pos.distance_to(p.pos); return l > 0.6 and l < 2.5 and p.pos.length() > h.pos.length() + 0.2 and h.pos.length() < 4.6 and (h.act in [Act.LAYUP, Act.DUNK] or h.vel.dot(-h.pos.normalized()) > 2.6)
		"roof":
			var h := _holder(m, p); if h == null or p.air or d > 2.6: return false
			return h.pos.length() < 3.8 and h.pos.length() > d - 0.2 and h.pos.distance_to(p.pos) < 2.5 and (h.act in [Act.LAYUP, Act.DUNK, Act.SHOT] or h.vel.dot(-h.pos.normalized()) > 2.0)
		"box": return m.owner < 0 and not p.air and (m.bstate == B.REBOUND or m.bstate == B.SHOT and m.free_age > 20) and d < 3.6 and _near(m, p, 1.7) != null
	return false
## The situation has just gone, or the press waits for the body: can it still be done?
static func possible(m: MatchSim, p: PlayerSim, a: String) -> bool:
	var d := p.pos.length(); var h := _holder(m, p); var l := h.pos.distance_to(p.pos) if h != null else 9.0
	match a:
		"corner": return _mine(m, p) and Court.is_three(p.pos) and absf(p.pos.x) > 5.0 and p.pos.y < 3.2 and _shooting(m, p)
		"catch": return _mine(m, p) and d > 3.0 and d < 8.8 and _caught(m, p, 135) and _shooting(m, p)
		"glass": return _mine(m, p) and d > 2.0 and d < 6.0 and p.pos.y > 0.5 and absf(p.pos.x) / d > 0.36 and absf(p.pos.x) / d < 0.96 and _shooting(m, p)
		"space": return Moves.step_shot(m, p)
		"teardrop": return _mine(m, p) and d > 2.0 and d < 5.4 and _goes_in(m, p)
		"power": return _mine(m, p) and d > 0.8 and _goes_in(m, p)
		"poster": return _mine(m, p) and over(m, p, p.pos, 1.2)
		"needle", "kick":
			if m.owner != p.id or p.air or p.busy() or m.n < 2: return false
			var to: int = Moves.pick_receiver(m, p, p.intent.move); if to < 0: return false
			var q := m.players[to]
			if a == "kick": return m.cleared and d < 4.8 and q.pos.length() > 4.7 and _near(m, p, 2.3) != null
			for o in m.opp_team(p.team): if _off_line(p.pos, q.pos, o.pos) < 1.4: return true
			return false
		"first": return _mine(m, p) and d > 2.4 and p.act in [Act.NONE, Act.CATCH] and _dribbles(m) and m.tick - p.chain_at > Moves.CHAIN_GAP and _ahead(m, p, 3.1) != null          # without the stick he goes for the ring (CR-150)
		"bully":
			if not _mine(m, p) or d < 1.2 or d > 6.0 or not _dribbles(m) or p.act != Act.NONE: return false
			var o := _ahead(m, p, 2.0); return o != null and o.mass <= p.mass + 4.0
		"pick": return h != null and (not p.busy() or p.act == Act.STEAL) and m.bstate == B.DRIBBLE and l < 1.8
		"lane":
			if h == null or l < 1.2: return false
			for q in m.mates(h): if _off_line(h.pos, q.pos, p.pos) < 1.4: return true
			return false
		"wall": return h != null and h.pos.length() < 8.8 and l < 2.7 and d < h.pos.length() + 0.2
		"chase": return h != null and not p.air and l > 0.5 and l < 2.9 and d > h.pos.length() and h.pos.length() < 5.0
		"roof": return h != null and not p.air and d < 2.9 and h.pos.length() < 4.2 and l < 2.8
		"box": return m.owner < 0 and not p.air and (m.bstate == B.REBOUND or m.bstate == B.SHOT and m.free_age > 20) and d < 4.0
	return false
## The button has just said that SHOOT is a skill of a lay-up: as long as he still goes in, it does not turn back into a jumper (CR-150).
const NEAR := 4.8
static func goes(m: MatchSim, p: PlayerSim) -> bool:
	if not p.data.has("arts") or p.pos.length() > NEAR + 0.3 or p.pos.y < -0.25 or p.stamina <= 12.0: return false
	var u := -p.pos.normalized(); if p.vel.dot(u) < 0.8 and p.intent.move.dot(u) < 0.35: return false
	for a: String in ["teardrop", "power"]: if ready(m, p, a) and (m.tick <= p.lit.get(a, -1) or p.info.get("wish", "") == a): return true
	return false
## A lay-up: he is asked for one already, or SHOOT would be one.
static func _goes_in(m: MatchSim, p: PlayerSim) -> bool: return p.info.get("fin", "") == "layup" or Moves.finish_kind(m, p, 0.12) == "layup"
static func _dribbles(m: MatchSim) -> bool: return m.bstate == B.DRIBBLE or m.bstate == B.HELD and not m.dribble_used
## The nearest man between him and the ring.
static func _ahead(m: MatchSim, p: PlayerSim, far: float) -> PlayerSim: var o := _near(m, p, far); return o if o != null and (o.pos - p.pos).normalized().dot(-p.pos.normalized()) > 0.15 else null
## One man, not two, in the way of somebody who can get up there and comes at full speed.
static func over(m: MatchSim, p: PlayerSim, at: Vector2, fast := 1.8) -> bool:
	var d := at.length()
	if not Moves.can_dunk(p) or p.stamina < 20.0 or not Moves.sprinting(m, p) or d < 1.2 or d > 4.4 or at.y < -0.1 or p.vel.dot(-at / d) < fast: return false
	var lane := Moves._lane(m, p, at); var n := 0
	for o in m.opp_team(p.team): if _off_line(at, -at / d * 0.4, o.pos) < 0.95: n += 1
	return lane <= Moves.dunk_lane(p) and n == 1

# ---------------------------------------------------------------- what they do
## A jumper that leaves the floor now: which skill goes with it.
static func shot(m: MatchSim, p: PlayerSim) -> void:
	if p.info.has("art") or not p.data.has("arts"): return
	var a := asked(m, p, ["corner", "catch", "glass"], p.info.get("wish", "")); if a != "": p.info["art"] = a; use(m, p, a)
## [how much of the hand in his face counts, how much longer PERFECT lasts, how much of the error is left]
const AIM := {"corner": [0.55, 1.35, 0.92], "catch": [0.85, 1.35, 0.85], "glass": [0.80, 1.20, 0.80], "space": [0.70, 1.25, 0.92], "teardrop": [0.60, 1.0, 0.66], "power": [0.60, 1.0, 0.90], "poster": [0.80, 1.0, 1.0]}
static func aim(p: PlayerSim, i: int) -> float: return AIM[p.info.art][i] if AIM.has(p.info.get("art", "")) else 1.0
## The hand of a man who blocks with a skill finds the ball further out.
static func arm(o: PlayerSim) -> float: return {"chase": 2.8, "roof": 1.35}.get(o.info.get("art", ""), 1.0)          # from behind the whole arm is stretched forward, not up
## The body of somebody he goes through: aside and a step late.
static func shove(m: MatchSim, p: PlayerSim, much: float) -> void:
	var o := Finish._wall(m, p); if o == null or o.air or o.pos.distance_to(p.pos) > 1.9: return
	if o.pos.distance_to(p.pos) < 1.0 and Guard.charged(m, p, o): Guard.charge(m, p, o); return
	var k := clampf((p.data.strength - o.data.strength + 55) / 80.0, 0.15, 1.0) * much; o.vel += (o.pos - p.pos).normalized() * 2.6 * k; o.slow = maxi(o.slow, int(16.0 * k)); o.balance = maxf(0.0, o.balance - 0.35 * k); m.emit("SHOVE", p.id, {"on": o.id, "k": k})
## He gets in front of the men beside him before he goes up for the ball.
static func hold_off(m: MatchSim, p: PlayerSim) -> void:
	for o in m.opp_team(p.team):
		var v := o.pos - p.pos
		if v.length() < 1.3 and not o.air and not o.busy(): var k := clampf((p.data.strength - o.data.strength + 60) / 80.0, 0.2, 1.0); o.vel += v.normalized() * 1.5 * k; o.slow = maxi(o.slow, int(14.0 * k))
## The pass that leaves his hands now.
static func passing(m: MatchSim, p: PlayerSim, to: PlayerSim) -> String:
	if not p.data.has("arts"): return ""
	var w: String = p.info.get("wish", ""); if w in ["needle", "kick"] and ready(m, p, w): return w
	if ready(m, p, "kick") and m.cleared and p.pos.length() < 4.4 and to.pos.length() > 5.0 and _near(m, p, 1.8) != null: return "kick"
	if ready(m, p, "needle"): for o in m.opp_team(p.team): if _off_line(p.pos, to.pos, o.pos) < 0.80: return "needle"
	return ""
