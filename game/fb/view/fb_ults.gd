class_name FbUlts
extends RefCounted
## What the signature moves look like while they run (FB-CAM-01). One picture for each, that says what it does, and the same person keeps his picture from the basketball side: Lok leaves images of himself, Imani has wings, the floor breaks under Bao.
## Reads only p.ult (ticks left), p.data.fb.ult and the event ULT; nothing here changes the match.
const COL := {"phantom": Color("7de3ff"), "bend": Color("ff7ad9"), "iron": Color("8fbcf0"), "sky": Color("b79bff"), "tide": Color("3fb8ff"), "quake": Color("ffa52e"),
	"shadow": Color("5b86ff"), "still": Color("e2ecff"), "net": Color("2fd3dc"), "gate": Color("c9d64a"), "comet": Color("ff74c4"), "glide": Color("f6e3b4")}          # the second line is CR-226, in the colours of basketball (Fx.ULT_COL)
const SECOND := {"phantom": Color("a06bff"), "bend": Color("ffd257"), "iron": Color("ffb040"), "sky": Color.WHITE, "tide": Color("bff4ff"), "quake": Color("d9541e"),
	"shadow": Color("2a3a9c"), "still": Color("8fb4ff"), "net": Color("d6fbff"), "gate": Color("7d8a2a"), "comet": Color("ffd257"), "glide": Color.WHITE}
const FLOOR := 0.03
const GHOST_GAP := 0.95                      # m between two images: apart enough to be seen as figures
const GHOST_LIFE := 0.50
var fx: FbFx
var ghosts := Ghosts.new()                   # the pool of the basketball side; it is told here when to leave one
var t := 0.0
var beat := 0.0
var last := {}                               # player -> place where he left the last image, crack or wave
var foot := {}                               # player -> which foot was down last
var shot := ""                               # the ult of the man who has just kicked the ball: it flies with his mark
var shot_t := 0.0
var turn := 0
var mine := -1                               # whom the player steers: the edge of the picture burns for his move only (CR-140)
var lit := {}                                # whose edges shine in the colour of his ult
var shine := {}                              # who has just used a skill: player -> [colour, s left] (CR-142)
var rim_ := Color.WHITE                      # the light of the place, for afterwards
var ours := true                             # whose it is that is being drawn: what a rival does is red (CR-197)
var shot_ours := true
func ink(c: Color) -> Color: return Fx.tint(c, ours)
static func kind(p: FbPlayer) -> String: return p.data.get("fb", {}).get("ult", "") if p.ult > 0 else ""

func event(e: Dictionary, sim: FbSim, b: Vector3, chars: Array) -> void:
	if not fx.on: return
	var id: int = e.get("id", -1); if id < 0 or id >= sim.players.size():
		if e.type in ["GOAL", "KICKOFF", "OUT", "NET"]: shot = ""
		return
	var p := sim.players[id]; ours = p.team == 0; var k := kind(p) if e.type != "ULT" else String(e.get("kind", p.data.get("fb", {}).get("ult", ""))); var at: Vector3 = (chars[id] as Node3D).position
	match e.type as String:
		"ULT": if COL.has(k): start(at, k)
		"ART": shine[id] = [Kit.GOLD if p.team == 0 else Kit.RED, 0.55]
		"SHOT", "PASS":
			shot = k; shot_t = 0.0; shot_ours = ours; if k == "": return
			var v := sim.ball.vel; var to := v.normalized() if v.length() > 0.5 else Vector3.RIGHT; var c: Color = ink(COL[k])
			match k:
				"quake": if e.type == "SHOT": _cracks(b, 9, 1.9, to); fx.ring(Vector3(b.x, FLOOR, b.z), c, 1.8); fx.dust(b, 12, 3.4, 0.30); fx.ribbon(Color(c, 0.78), 0.15, 20, 1.6); fx.lines_to(b, 0.7, 0.30, c.lerp(Color.WHITE, 0.4))
				"bend": fx.ribbon(Color(c, 0.80), 0.10, 34, 2.4); fx.slash(b, 0.55, c)
				"tide": fx.ribbon(Color(c, 0.75), 0.12, 26, 2.0); for i in 3: fx.ring(Vector3(b.x, FLOOR, b.z), c if i % 2 == 0 else ink(SECOND[k]), 0.6 + 0.45 * i)
				"still": if e.type == "SHOT": fx.ribbon(Color(c, 0.85), 0.07, 30, 2.2); _clock(Vector3(b.x, FLOOR, b.z), 0.9, c, 0.45); fx.slash(b, 0.5, Color.WHITE)
				_: fx.ribbon(Color(c, 0.65), 0.085, 18, 1.4)
		"STOPPED":
			var o: Vector3 = (chars[int(e.on)] as Node3D).position; var q := (at + o) * 0.5 + Vector3(0, 0.9, 0); fx.bang(q, 0.62, ink(COL.gate)); fx.ring(Vector3(q.x, FLOOR, q.z), ink(COL.gate), 1.4); fx.dust(Vector3(q.x, FLOOR, q.z), 7, 2.2, 0.24)
		"TACKLE", "SLIDE", "BLOCK", "STEAL", "INTERCEPT":
			shot = ""; if k in ["shadow", "net", "gate"] and e.get("ok", true): fx.bang(b, 0.55, ink(COL[k])); fx.ring(Vector3(at.x, FLOOR, at.z), ink(COL[k]), 1.4)
			if k == "iron" and e.get("ok", true): _sparks(b, 18, Vector3.UP); fx.bang(b, 0.62, ink(COL.iron)); fx.ring(Vector3(at.x, FLOOR, at.z), ink(COL.iron), 1.5)
		"TOUCH", "TRAP", "GOAL", "NET": shot = ""

## The moment it begins: the same shape for all (a column of light and two rings), and then its own sign.
func start(at: Vector3, k: String) -> void:
	var c: Color = ink(COL[k]); var d: Color = ink(SECOND[k]); var f := Vector3(at.x, FLOOR, at.z)
	fx.quiet(c.lerp(Color(0.10, 0.10, 0.30), 0.72), 0.82, 0.65, 0.60); fx.beam(f, Color(c, 0.95), 1.0, 7.0, 0.9); fx.floor_light(f, Color(c, 0.95), 4.2, 1.2); fx.paint(f, c, 1.8, false, 2.0); fx.rays(f + Vector3(0, 1.0, 0), 26, 0.8, 0.9, 10.0, 0.046, [c, Color.WHITE], 0.5)
	for i in 12: var a := TAU * i / 12.0; fx.fire(f + Vector3(cos(a) * 0.70, 0.35, sin(a) * 0.70), c if i % 3 else d, 0.60, 0.75, Vector3(cos(a) * 0.4, 1.8, sin(a) * 0.4), 0.0, 0.03 * (i % 5))
	for i in 30: var a := TAU * i / 30.0; var r := randf_range(0.40, 0.95); fx.line(f + Vector3(cos(a) * r, 0.2, sin(a) * r), Vector3(0, randf_range(0.35, 0.9), 0), Vector3(0, randf_range(4.5, 9.5), 0), 0.028, c if i % 3 else Color.WHITE, randf_range(0.35, 0.6), randf() * 0.12)
	fx.ring(f, c, 3.4); fx.ring(f, d, 2.0); fx.glow(f + Vector3(0, 1.0, 0), 2.4, Color(c, 0.85), 0.5); fx.dust(f, 12, 4.0, 0.36)
	match k:
		"quake": _cracks(f, 11, 2.5); fx.dust(f, 14, 4.6, 0.40)
		"iron": _sparks(f + Vector3(0, 0.2, 0), 26, Vector3.UP)
		"tide": for i in 4: fx.ring(f, c if i % 2 else d, 1.2 + 0.7 * i)
		"still": _clock(f, 3.2, c, 0.60)          # as far as they lag
		"net": _mesh(f, 1.5, c, 0.60)
		"gate": _sparks(f + Vector3(0, 0.2, 0), 18, Vector3.UP); fx.ring(f, c, 1.2)
		"comet": for i in 5: var a := TAU * i / 5.0; fx.line(f + Vector3(cos(a) * 0.6, 0.6, sin(a) * 0.6), Vector3(cos(a), 0.3, sin(a)) * 0.45, Vector3(cos(a), 0.2, sin(a)) * 5.0, 0.07, c if i % 2 else d, 0.45)
		"bend": for i in 3: fx.slash(f + Vector3(0, 0.45 + 0.40 * i, 0), 0.62, c if i % 2 == 0 else d, false, 0.34 + 0.06 * i)

## The face of a clock on the floor whose hand has all but stopped.
func _clock(at: Vector3, r: float, c: Color, life: float) -> void:
	for i in 12: var a := TAU * i / 12.0; var o := Vector3(cos(a), 0, sin(a)); fx.line(Vector3(at.x, FLOOR + 0.01, at.z) + o * r, o * r * (0.18 if i % 3 == 0 else 0.10), Vector3.ZERO, 0.07, c if i % 3 else ink(Color.WHITE), life)
	var h := t * 0.5; fx.line(Vector3(at.x, FLOOR + 0.02, at.z) + Vector3(cos(h), 0, sin(h)) * r * 0.42, Vector3(cos(h), 0, sin(h)) * r * 0.42, Vector3.ZERO, 0.06, ink(Color.WHITE), life)
## The meshes of a net on the floor.
func _mesh(at: Vector3, r: float, c: Color, life: float) -> void:
	for i in 8: var a := TAU * i / 8.0 + 0.2; var o := Vector3(cos(a), 0, sin(a)); fx.line(Vector3(at.x, FLOOR + 0.01, at.z) + o * r * 0.66, o * r * 0.30, Vector3.ZERO, 0.05, c, life)
	for q: float in [0.50, 0.76, 1.0]: for i in 8: var a := TAU * (i + 0.5) / 8.0 + 0.2; var o := Vector3(cos(a), 0, sin(a)); fx.line(Vector3(at.x, FLOOR + 0.01, at.z) + o * r * q * 0.93, Vector3(-o.z, 0, o.x) * r * q * 0.37, Vector3.ZERO, 0.045, c if q < 1.0 else ink(Color.WHITE), life)

## Jagged cracks run out over the floor and stay for a moment; towards: they go mostly that way.
func _cracks(at: Vector3, n: int, len_: float, towards := Vector3.ZERO) -> void:
	for i in n:
		var a := TAU * (i + randf() * 0.6) / n if towards == Vector3.ZERO else atan2(towards.z, towards.x) + randf_range(-0.9, 0.9); var p := Vector2(at.x, at.z) + Vector2.from_angle(a) * 0.18; var l := len_ * randf_range(0.6, 1.0) / 4.0
		for j in 4:
			a += randf_range(-0.55, 0.55); var q := p + Vector2.from_angle(a) * l; var c := (p + q) * 0.5; var d := (q - p) * 0.55; fx.line(Vector3(c.x, FLOOR, c.y), Vector3(d.x, 0, d.y), Vector3.ZERO, 0.052 - 0.009 * j, ink(COL.quake) if j % 2 == 0 else ink(SECOND.quake), 1.5, 0.03 * j); p = q
func _sparks(at: Vector3, n: int, up: Vector3) -> void:
	for i in n: var a := randf() * TAU; var o := (Vector3(cos(a), 0, sin(a)) * randf_range(0.5, 1.0) + up * randf_range(0.2, 0.9)).normalized(); fx.line(at + o * 0.10, o * 0.12, o * randf_range(2.5, 5.0) + Vector3(0, 0.6, 0), 0.022, ink(SECOND.iron) if i % 3 else Color.WHITE, randf_range(0.18, 0.34))

## Once a frame. anims: where feet and head are drawn.
## shown: how long this picture is seen, also when the match stands still for a hit (dt 0). To be called after fx.step: a piece that is held for one picture is new in it, a frame later it had lost a third of its light and almost half its length.
func step(sim: FbSim, chars: Array, anims: Array, b: Vector3, dt: float, shown: float, close := false) -> void:
	ghosts.on = fx.on; ghosts.step(dt); if not fx.on or shown <= 0.0: return
	t += dt; beat += dt; shot_t += dt; var tick := dt > 0.0 and beat > 0.045; if tick: beat = 0.0
	ours = shot_ours
	if shot != "": _ball(sim, b, tick)
	for p: FbPlayer in sim.players:
		ours = p.team == 0; var k := kind(p); var mark := k; var edge: Color = ink(COL[k]) if COL.has(k) else rim_
		if shine.has(p.id):
			if k == "": mark = "art"; edge = shine[p.id][0]
			shine[p.id][1] -= shown; if shine[p.id][1] <= 0.0: shine.erase(p.id)
		if lit.get(p.id, "") != mark: lit[p.id] = mark; (chars[p.id] as CharModel).rim(edge, 1.9 if COL.has(k) or mark == "art" else 0.75)
		if not COL.has(k): last.erase(p.id); foot.erase(p.id); continue
		var c: CharModel = chars[p.id]; var an: FbAnimator = anims[p.id]; var at := c.position; var f := Vector3(sin(c.rotation.y), 0, cos(c.rotation.y)); var r := Vector3(-f.z, 0, f.x); var col: Color = ink(COL[k]); var two: Color = ink(SECOND[k]); var sp := p.vel.length(); var way := Vector3(p.vel.x, 0, p.vel.y) / maxf(sp, 0.01); var hs := c.height / 1.85
		var was: Vector3 = last.get(p.id, at + Vector3(9, 0, 0)); var far := at.distance_to(was); var down := -1          # a foot that has just come down
		if dt > 0.0: for q in 2: var y: float = an.gp[15 if q == 0 else 18].y - at.y; if y < c.ankle + 0.035 and foot.get(p.id, -1) != q and an.gp[18 if q == 0 else 15].y - at.y > y + 0.02: down = q
		if down >= 0: foot[p.id] = down
		var sole := an.gp[15 if down <= 0 else 18]; sole.y = FLOOR; var v := Vector3(p.vel.x, 0, p.vel.y); var frame := shown * 0.9
		if tick: var a := randf() * TAU; fx.line(at + Vector3(cos(a) * 0.48, 0.15, sin(a) * 0.48), Vector3(0, 0.17, 0), v * 0.9 + Vector3(0, randf_range(1.6, 3.2), 0), 0.030, col if randf() < 0.7 else two, 0.50); var a2 := randf() * TAU; fx.fire(at + Vector3(cos(a2) * 0.32, randf_range(0.20, 0.55), sin(a2) * 0.32), Color(col, 0.80), randf_range(0.30, 0.46), 0.40, v * 0.5 + Vector3(0, 1.6, 0)); if p.id == mine: fx.edge.burn(col)          # it rises from him as long as it lasts
		if close: continue          # his own picture after a goal: what is made to be seen from the stand would lie before him like boards (CR-204)
		match k:
			"phantom":                             # he is already gone from where you see him
				if far > GHOST_GAP: turn += 1; ghosts.leave(c, col.lerp(two, 0.65 * float(turn % 2)), GHOST_LIFE, 0.85); last[p.id] = at
				if tick and sp > 3.0: fx.line(at + Vector3(0, randf_range(0.3, 1.5) * hs, 0) - way * 0.35, -way * 0.32, -way * 0.8, 0.014, col, 0.24)
			"bend":                                # everything about him goes in curves: two half moons run round him on leaning paths, one against the other, thick in front and thin behind
				for i in 2:
					var lean := 0.26 if i == 0 else -0.26; var run_ := t * 8.0 + PI * i; var old := Vector3.INF
					for j in 9:
						var a := run_ - 0.25 * j; var q := at + Vector3(cos(a) * 0.66, 0.62 + lean * cos(a + 0.6), sin(a) * 0.66) * hs; var thin := 1.0 - (j - 1) / 8.5
						if j > 0: fx.still((q + old) * 0.5, (old - q) * 1.7, 0.105 * thin + 0.015, Color(col if i else two, 0.45 + 0.55 * thin), frame)          # long enough to lie over each other: one crescent, not a chain
						old = q
			"iron":                                # a bent shield in front of his chest and sparks where his feet strike the ground
				for i in 5: var a := lerpf(-1.05, 1.05, i / 4.0); var o := (f * cos(a) + r * sin(a)) * 0.68 * hs; fx.still(at + o + Vector3(0, (0.95 - 0.06 * absf(a)) * hs, 0), Vector3(0, 0.50 * hs * (1.0 - 0.30 * absf(a)), 0), 0.17, Color(col if i % 2 == 0 else Color.WHITE, 0.80 + 0.15 * sin(t * 6.0 + i)), frame)
				if down >= 0 and sp > 1.2: _sparks(sole, 7, Vector3.UP * 0.5)
			"sky":                                 # wings: folded while he runs, spread in the air
				var open := 1.0 if p.air else 0.62; var flap := sin(t * (7.0 if p.air else 11.0)) * 0.20; var back := at + Vector3(0, c.height * 0.76 + (an.gp[0].y - at.y - model_hip(c)), 0) - f * 0.14
				for s: float in [-1.0, 1.0]:
					for i in 5: var a := lerpf(1.10, -0.30, i / 4.0) + flap; var d := (r * s * cos(a) * open + Vector3.UP * sin(a) - f * 0.35 * (1.6 - open)).normalized(); var l := lerpf(0.88, 0.46, i / 4.0) * lerpf(0.55, 1.0, open) * hs; fx.still(back + r * s * 0.10 + d * l, d * l, 0.125, Color(col, 0.88) if i % 2 else Color(1, 1, 1, 0.80), frame)
				if down >= 0 and sp > 3.0: fx.ring(sole, Color(col, 0.7), 0.42)
			"tide":                                # rings go out from every step as on water, and a wave runs over the floor to each of his own
				if down >= 0: fx.ring(sole, col, 0.75); fx.ring(sole, Color(two, 0.7), 0.42)
				if tick: for m: FbPlayer in sim.players: if m.team == p.team and m.id != p.id: var o: Vector3 = (chars[m.id] as Node3D).position; var go := o - at; go.y = 0.0; var u := fposmod(t * 1.1 + m.id * 0.37, 1.0); var q := at + go * u; var ac := Vector3(-go.z, 0, go.x).normalized(); fx.line(Vector3(q.x, FLOOR, q.z) + ac * 0.10 * sin(t * 16.0), go.normalized() * minf(0.45, go.length() * 0.2), go * 0.35, 0.060, Color(col if m.id % 2 else two, 0.8), 0.42)
			"quake":                               # the floor gives way under every step
				if down >= 0 and sp > 1.0: _cracks(sole, 3, 0.75); fx.dust(sole, 3, 1.7, 0.20)
			"shadow":                              # she runs in his steps: light runs over the floor from her to the man with the ball
				if tick and sim.owner >= 0 and sim.players[sim.owner].team != p.team:
					var go: Vector3 = (chars[sim.owner] as Node3D).position - at; go.y = 0.0
					if go.length() < 6.0: for i in 3: var q := at + go * fposmod(t * 2.2 + i / 3.0, 1.0); fx.line(Vector3(q.x, FLOOR + 0.01, q.z), go.normalized() * 0.30, Vector3.ZERO, 0.10, col if i else ink(Color.WHITE), 0.30)
				if far > GHOST_GAP * 0.8: ghosts.leave(c, two, 0.34, 0.7); last[p.id] = at          # and her own shadow is close behind her
			"still":                               # the clock goes with him until the shot is off, and dust hangs in the air
				if tick: _clock(at, 1.05, col, 0.09); var a := randf() * TAU; fx.line(at + Vector3(cos(a) * 1.1, randf_range(0.4, 2.0), sin(a) * 1.1), Vector3(0, 0.05, 0), Vector3(0, 0.04, 0), 0.05, col, 0.9)
			"net":                                 # as wide as she reaches
				if tick: _mesh(at, 1.15, col, 0.09)
			"gate":                                # bars beside and before him where the ball stops, and a beam over them
				for i in 5: fx.still(at + f * 0.30 + r * (i - 2) * 0.24 + Vector3(0, 0.52, 0), Vector3(0, 0.48, 0), 0.07, Color(col, 0.75) if i % 2 else Color(1, 1, 1, 0.65), frame)
				for y: float in [0.12, 0.92]: fx.still(at + f * 0.30 + Vector3(0, y, 0), r * 0.56, 0.08, Color(col, 0.85), frame)
				if down >= 0 and sp > 1.0: fx.dust(sole, 3, 1.4, 0.18)
			"comet":                               # a tail behind everybody of his side who runs
				if tick:
					for q: FbPlayer in sim.players:
						if q.team != p.team or q.vel.length() < 2.5: continue
						var o: Vector3 = (chars[q.id] as Node3D).position; var u := Vector3(q.vel.x, 0, q.vel.y).normalized(); var s := Vector3(-u.z, 0, u.x)
						for i in 4 if q == p else 2: fx.line(o - u * 0.35 + s * randf_range(-0.22, 0.22) + Vector3(0, randf_range(0.3, 1.5), 0), -u * randf_range(0.35, 0.75), -u * 0.8, 0.060, col if i % 2 else two, 0.34)
			"glide":                               # feathers come off him and sink, each long step leaves a ring as on water
				if tick: var a := randf() * TAU; fx.line(at + Vector3(cos(a) * 0.35, randf_range(0.9, 1.9), sin(a) * 0.35), Vector3(cos(a + 1.2) * 0.16, 0.05, sin(a + 1.2) * 0.16), Vector3(cos(a) * 0.5, -0.7, sin(a) * 0.5), 0.085, col if randf() < 0.6 else two, 0.95)
				if down >= 0 and sp > 2.0: fx.ring(sole, col, 0.75)
## The ball while it flies with a mark.
func _ball(sim: FbSim, b: Vector3, tick: bool) -> void:
	var v := sim.ball.vel; if shot_t > 2.6 or sim.owner >= 0 and shot_t > 0.2 or v.length() < 2.0 and shot_t > 0.2: shot = ""; return
	if not tick or shot == "": return
	var to := v.normalized(); var a1 := to.cross(Vector3.UP).normalized() if absf(to.y) < 0.95 else Vector3.RIGHT; var a2 := a1.cross(to); var c := ink(COL[shot]); var d := ink(SECOND[shot])
	match shot:
		"bend": for i in 2: var a := t * 20.0 + PI * i; var o := a1 * cos(a) + a2 * sin(a); fx.line(b + o * 0.24, (-a1 * sin(a) + a2 * cos(a)) * 0.15 - to * 0.10, Vector3.ZERO, 0.032, c if i else d, 0.42)          # a screw round its path
		"quake": for i in 3: var a := randf() * TAU; var o := a1 * cos(a) + a2 * sin(a); fx.line(b + o * 0.13, -to * 0.24, -to * 1.5 + o * 0.8, 0.045, c if i else d, 0.28)
		"tide": if b.y < 0.6: fx.ring(Vector3(b.x, FLOOR, b.z), Color(c, 0.7), 0.45)
		_: fx.line(b - to * 0.2, -to * 0.22, Vector3.ZERO, 0.022, c, 0.26)
static func model_hip(c: CharModel) -> float: return c.hip
