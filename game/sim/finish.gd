class_name Finish
## The ways to finish at the rim (CR-026 R7). The style decides the path of the ball and of the body, so it is chosen in the simulation; the animator only follows it.
## Who does what: ratings and size open a style, the situation picks from them, and nobody does the same one twice running.
const Act := PlayerSim.Act
const LAYUPS := ["overhand", "finger", "scoop", "reverse", "power", "spin", "floater", "hook"]
const DUNKS := ["one", "two", "tomahawk", "windmill", "spin360", "reverse", "pump"]
## [how much harder to make, how much of the defender's hand still counts]
const FEEL := {"overhand": [1.0, 1.0], "finger": [1.0, 0.95], "scoop": [1.06, 0.82], "reverse": [1.10, 0.72], "power": [0.96, 0.92], "spin": [1.12, 0.80], "floater": [1.22, 0.55], "hook": [1.45, 0.62], "tip": [3.0, 0.40]}          # tip: a miss or a high pass touched on, never chosen from the floor

static var force := ""                # tests and films: this style whenever it is legal for the act
static func _pick(m: MatchSim, p: PlayerSim, pool: Dictionary) -> String:
	if force != "": p.last_fin = force; return force
	if pool.size() > 1: pool.erase(p.last_fin)
	var tot := 0.0
	for k: String in pool: tot += pool[k]
	var x := m.rng.randf() * tot; var got: String = pool.keys()[-1]
	for k: String in pool:
		x -= pool[k]
		if x <= 0.0: got = k; break
	p.last_fin = got; return got

## The tallest defender between him and the hoop, or null.
static func _wall(m: MatchSim, p: PlayerSim) -> PlayerSim:
	var best: PlayerSim = null; var u := -p.pos.normalized()
	for o in m.opp_team(p.team):
		var d := o.pos - p.pos; var along := d.dot(u)
		if along > 0.2 and along < p.pos.length() + 0.3 and (d - u * along).length() < 0.9 and (best == null or o.reach > best.reach): best = o
	return best

static func layup(m: MatchSim, p: PlayerSim) -> String:
	var wall := _wall(m, p); var d := p.pos.length(); var wide := absf(p.pos.x) / maxf(d, 0.1); var soft: bool = p.data.layup >= 80; var quick: bool = p.data.agility >= 72
	var pool := {"overhand": 1.0, "finger": 0.9 if soft else 0.5}
	if p.data.strength >= 78: pool["power"] = 1.4 if wall else 0.7
	if soft: pool["scoop"] = 1.1 if wall else 0.6
	if soft and wide > 0.55 and d > 1.4: pool["reverse"] = 1.8
	if quick and p.vel.length() > 3.0 and d > 1.8: pool["spin"] = 0.5 if wall else 0.7
	if quick and wall != null and wall.reach > p.reach + 0.12 and d > 2.3: pool["floater"] = 3.0
	if p.data.height >= 1.93 and p.data.strength >= 75 and wall != null and d > 1.1 and d < 3.4 and p.vel.length() < 3.6: pool["hook"] = 2.6          # a big man with somebody in front of him
	return _pick(m, p, pool)

static func dunk(m: MatchSim, p: PlayerSim) -> String:
	var lane := Moves._lane(m, p, p.pos); var great: bool = p.data.dunk >= 80 or Ult.on(p, "sky"); var free := lane > 1.25 or Ult.on(p, "sky") or Ult.on(p, "quake")
	var pool := {"one": 0.8, "two": 1.6 if p.data.strength > 78 else 0.4}
	if p.data.dunk >= 60: pool["tomahawk"] = 1.0
	if great and free:
		pool["pump"] = 0.8
		if p.data.vertical >= 85 or Ult.on(p, "sky"): pool["windmill"] = 1.4; pool["spin360"] = 1.2; pool["reverse"] = 1.0
	return _pick(m, p, pool)

## Is the ball in one hand? Tells the animator and nobody else.
static func one(p: PlayerSim) -> bool:
	var st: String = p.info.get("st", ""); return st != "power" if p.act == Act.LAYUP else st in ["one", "tomahawk", "windmill"]

## Where the ball is held on the way up. [right, up over the floor he stands on, forward], u = 0 at the gather, 1 at the release.
static func lay_hold(p: PlayerSim, u: float) -> Vector3:
	var s: float = p.info.side; var h: float = p.data.height; var top := p.reach - 0.29; var e := u * u * (3.0 - 2.0 * u)
	match p.info.get("st", "overhand"):
		"finger": var r := smoothstep(0.10, 1.0, u); return Vector3(lerpf(0.28, 0.12, e) * s, lerpf(h * 0.50, top, r), lerpf(0.30, 0.34, e))
		"scoop": var r := smoothstep(0.42, 1.0, u); return Vector3(lerpf(0.24, 0.16, e) * s + 0.20 * s * sin(PI * u), lerpf(h * 0.52, top - 0.10, r) - 0.10 * sin(PI * minf(u * 1.6, 1.0)), lerpf(0.30, 0.36, e) + 0.06 * sin(PI * u))
		"power": return Vector3(0.0, lerpf(h * 0.58, top, e), lerpf(0.32, 0.28, e))
		"spin": var r := smoothstep(0.45, 1.0, u); return Vector3(lerpf(0.10, 0.13, r) * s, lerpf(h * 0.62, top, r), lerpf(0.27, 0.28, r))
		"reverse": var r := smoothstep(0.30, 1.0, u); return Vector3(lerpf(0.26, 0.18, r) * s, lerpf(h * 0.56, top, r), lerpf(0.30, 0.10, r))
		"hook": var r := smoothstep(0.15, 1.0, u); return Vector3(lerpf(0.30, 0.20, r) * s + 0.22 * s * sin(PI * r), lerpf(h * 0.62, p.reach - 0.24, r), lerpf(0.28, 0.02, r))          # a wide arc on the far side
		"tip": return Vector3(0.05 * s, top + 0.04, 0.29)
		"floater": return Vector3(lerpf(0.18, 0.12, e) * s, lerpf(h * 0.60, p.reach - 0.27, smoothstep(0.0, 0.85, u)), lerpf(0.32, 0.26, e))
	return Vector3(lerpf(0.22, 0.12, e) * s, lerpf(h * 0.55, top, e), lerpf(0.30, 0.27, e))

## The same for a dunk, up to the slam itself, which is common to all: down through the ring in the last 0.15 s.
static func dunk_hold(p: PlayerSim, u: float) -> Vector3:
	var s: float = p.info.side; var h: float = p.data.height; var top := p.reach + 0.04; var out := lerpf(0.26, 0.42, smoothstep(0.55, 1.0, u))
	match p.info.get("st", "one"):
		"tomahawk":                                    # up early, behind the head, then over the top
			var up := smoothstep(0.0, 0.60, u); var back := smoothstep(0.25, 0.62, u) * smoothstep(0.98, 0.66, u)
			return Vector3(lerpf(0.26, 0.10, up) * s, lerpf(h * 0.55, top - 0.02, up) - 0.16 * back, lerpf(0.26, 0.42, smoothstep(0.55, 1.0, u)) - 0.50 * back)
		"windmill":                                    # one full circle round the shoulder: down, back, over, through
			var sh := h * 0.83; var a := lerpf(-0.55, -TAU + 0.95, smoothstep(0.02, 0.90, u)); var r := lerpf(0.42, 0.56, smoothstep(0.0, 0.4, u))
			var c := Vector3(0.27 * s, sh + sin(a) * r, cos(a) * r); return c.lerp(Vector3(0.05 * s, top, 0.42), smoothstep(0.78, 1.0, u))
		"pump":                                        # up, down to the belt, up again
			var y := lerpf(h * 0.62, h * 0.96, smoothstep(0.0, 0.32, u)); y = lerpf(y, h * 0.74, smoothstep(0.26, 0.56, u)); y = lerpf(y, top, smoothstep(0.46, 1.0, u)); return Vector3(0.0, y, lerpf(0.30, 0.42, smoothstep(0.6, 1.0, u)) + 0.09 * smoothstep(0.20, 0.42, u) * smoothstep(0.80, 0.58, u))
		"spin360": var r := smoothstep(0.48, 0.96, u); return Vector3(0.0, lerpf(h * 0.60, top, r), lerpf(0.29, 0.42, r))
		"reverse": var r := smoothstep(0.10, 0.80, u); return Vector3(0.0, lerpf(h * 0.58, top, r), lerpf(0.30, 0.12, r) - 0.40 * smoothstep(0.62, 0.95, u))
		"two": var r := smoothstep(0.0, 0.70, u); return Vector3(0.0, lerpf(h * 0.55, top - 0.02, r), out - 0.22 * smoothstep(0.35, 0.62, u) * smoothstep(1.0, 0.70, u))
	var rise := smoothstep(0.0, 0.80, u); return Vector3(lerpf(0.26, 0.0, rise) * s, lerpf(h * 0.55, top, rise), out)

## The way he faces in the air. go: tick of the take-off, end: tick of the release. Everybody ends facing the ring except on a reverse.
static func turn(p: PlayerSim, go: int, end: int) -> float:
	var hoop := Court.yaw(-p.pos) if p.pos.length() > 0.12 else p.face; var q := p.info
	match q.get("st", ""):
		"spin", "spin360":
			if not q.has("yaw"): q["yaw"] = p.face
			var u := smoothstep(0.0, 1.0, clampf((p.t - go + 3.0) / maxf(end - go - 3.0, 1.0), 0.0, 1.0)); return q.yaw + q.side * TAU * u + wrapf(hoop - q.yaw, -PI, PI) * u
		"hook": return hoop - q.side * 1.20 * smoothstep(-8.0, 2.0, p.t - go) * (1.0 - 0.75 * smoothstep(0.0, 14.0, p.t - end))          # the shoulder without the ball points at the ring
		"reverse":
			if p.act == Act.DUNK:
				if not q.has("yaw"): q["yaw"] = p.face
				return q.yaw + q.side * PI * smoothstep(0.0, 0.85, clampf(float(p.t - go) / maxf(end - go, 1.0), 0.0, 1.0))
			return Court.yaw(p.vel) if p.vel.length() > 0.5 else p.face
	return hoop
