class_name UltShow
extends RefCounted
## What the signature moves look like while they run (CR-026 R9). Each has a picture of its own that shows what it does; the after-images are in ghosts.gd.
var close := -1                          # whose face fills the picture: nothing is drawn in front of it
var fx: Fx
var t := 0.0
var beat := 0.0
var rain := false                             # the shot in the air is a rain shot
var ours := true                              # and who took it: what a rival does is red (CR-197)
func lit(c: Color) -> Color: return Fx.tint(c, ours)
var cracks: Array = []                        # {p, a, len, t}

func event(e: Dictionary, sim: MatchSim) -> void:
	if fx == null or not fx.on: return
	if e.get("who", -1) >= 0 and e.type in ["ULT", "SHOT", "DUNK"]: ours = sim.players[e.who].team == 0
	match e.type:
		"ULT":
			if e.kind == "quake": _crack(sim.players[e.who].pos, 11, 2.7)
		"SHOT": rain = e.get("ult", "") == "rain" and e.kind == PlayerSim.Act.SHOT
		"DUNK":
			if e.get("ult", "") == "quake": _crack(Vector2(0, 0.5), 13, 3.4)
		"BASKET":
			if rain: _shower()
			rain = false
		"GAIN", "CHECK": rain = false

## Jagged cracks run out over the floor and stay for a moment.
func _crack(at: Vector2, n: int, len_: float) -> void:
	for i in n:
		var a := TAU * (i + randf() * 0.6) / n; var p := at + Court.dir(a) * 0.3; var l := len_ * randf_range(0.6, 1.0); var part := l / 5.0
		for j in 5:
			a += randf_range(-0.55, 0.55); var q := p + Court.dir(a) * part; var c := (p + q) * 0.5; var d := (q - p) * 0.95
			fx.line(Vector3(c.x, 0.03, c.y), Vector3(d.x, 0, d.y), Vector3.ZERO, 0.062 - 0.008 * j, lit(Color("d9541e") if j % 2 else Color("ff9a2e")), 2.4, 0.03 * j); p = q
	fx.burst(Vector3(at.x, 0.1, at.y), Color(0.62, 0.52, 0.42, 0.95), 26, 5.0, 0.13, 1.6, 0.9)

## The rain itself: golden streaks over the whole paint.
func _shower() -> void:
	for i in 60: fx.line(Vector3(randf_range(-3.4, 3.4), randf_range(3.8, 6.2), randf_range(-0.6, 4.6)), Vector3(0, 0.55, 0), Vector3(0, -11.0, 0), 0.036, lit(Color("ffd257")) if i % 3 else Color.WHITE, 0.5, randf() * 0.55)
	for i in 8: fx.ring(Vector3(randf_range(-3.0, 3.0), 0.03, randf_range(0.0, 4.0)), lit(Color("ffd257")), randf_range(0.4, 0.9))

func step(sim: MatchSim, chars: Array[CharModel], ball: Vector3, dt: float) -> void:
	if fx == null or not fx.on: return
	t += dt; beat += dt; var tick := beat > 0.045; if tick: beat = 0.0
	if rain and sim.owner < 0:                       # a comet: gold round the ball, drops falling out of its path
		fx.hot = 1.0; fx.hot_ours = ours; if fx.tr_left <= 0.0: fx.ribbon(lit(Color(1.0, 0.84, 0.34, 0.8)), 0.15, 26, 3.0)
		if tick:
			for i in 3: var a := t * 14.0 + TAU * i / 3.0; fx.line(ball + Vector3(cos(a), sin(a), 0) * 0.30, Vector3(-sin(a), cos(a), 0) * 0.24, Vector3.ZERO, 0.055, lit(Color("fff0b0")), 0.22)
			for i in 2: fx.line(ball + Vector3(randf_range(-0.3, 0.3), -0.2, randf_range(-0.3, 0.3)), Vector3(0, 0.38, 0), Vector3(0, -5.5, 0), 0.035, lit(Color("ffd257")), 0.65)
	if sim.passing.get("sure", false) and sim.bstate == MatchSim.B.PASS and tick: for i in 3: fx.line(ball + Vector3(randf_range(-0.12, 0.12), randf_range(-0.12, 0.12), 0), sim.ball.vel.normalized() * 0.60, Vector3.ZERO, 0.06, Fx.tint(Color("6ff0b4"), sim.players[sim.passing.to].team == 0) if i else Color.WHITE, 0.45)
	for p in sim.players:
		if p.ult <= 0: continue
		var c := chars[p.id]; var at := c.global_position; var f := Vector3(sin(c.rotation.y), 0, cos(c.rotation.y)); var r := Vector3(-f.z, 0, f.x); var own: bool = p.team == 0; var col := Fx.tint(Fx.ULT_COL[Ult.kind(p)], own)
		match Ult.kind(p):
			"rain":                                     # it rains gold round him and the ball shines in his hands: the next one drops (CR-121)
				if tick and close != p.id:
					for i in 4: var a := randf() * TAU; var r0 := randf_range(0.45, 1.15); fx.line(Vector3(at.x + cos(a) * r0, randf_range(1.5, 2.7), at.z + sin(a) * r0), Vector3(0, 0.26, 0), Vector3(0, -5.5, 0), 0.062, col if i else Color.WHITE, 0.34)
					var b := randf() * TAU; var r1 := randf_range(0.5, 1.2); fx.ring(Vector3(at.x + cos(b) * r1, 0.03, at.z + sin(b) * r1), col, randf_range(0.26, 0.46))          # where a drop lands
					if sim.owner == p.id:
						if fx.tr_left <= 0.05: fx.ribbon(Fx.tint(Color(1.0, 0.84, 0.34, 0.85), own), 0.12, 16, 0.5)
						fx.glow(ball, 0.42, Color(col, 0.9), 0.12); var a := t * 9.0; for i in 2: a += PI * i; fx.line(ball + Vector3(cos(a) * 0.30, 0.05, sin(a) * 0.30), Vector3(-sin(a), 0.4, cos(a)) * 0.20, Vector3(0, 0.6, 0), 0.045, col if i else Color.WHITE, 0.32)
			"bull":                                     # a wedge of air in front of the shoulders
				if tick and p.vel.length() > 2.5 and close != p.id:
					for i in 6: var s := 1.0 if i % 2 else -1.0; var y := 0.45 + 0.5 * (i / 2); fx.line(at + f * 0.55 + r * s * 0.30 + Vector3(0, y, 0), (r * s * 0.8 - f).normalized() * 0.62, -f * 2.6 + r * s * 1.6, 0.085, col if i % 3 else Color.WHITE, 0.32)
					fx.burst(Vector3(at.x, 0.06, at.z), Color(0.9, 0.55, 0.35, 0.6), 2, 1.4, 0.12, 0.2, 0.35)
			"sky":                                      # wings: folded while he runs, spread in the air
				var open := 1.0 if p.air else 0.35; var flap := sin(t * (7.0 if p.air else 11.0)) * 0.22
				for s: float in [-1.0, 1.0]:
					for i in 6:
						var a := lerpf(1.15, -0.35, i / 5.0) + flap; var d := (r * s * cos(a) * open + Vector3.UP * sin(a) - f * 0.35 * (1.6 - open)).normalized(); var l := lerpf(0.95, 0.50, i / 5.0) * lerpf(0.55, 1.0, open)
						fx.still(at + Vector3(0, c.height * 0.76, 0) - f * 0.14 + r * s * 0.10 + d * l, d * l, 0.13, Color(col, 0.85) if i % 2 else Color(1, 1, 1, 0.8), maxf(dt * 1.5, 0.02))
			"gift":                                     # lines run from him to everybody who can receive the pass
				if tick and sim.n < 2 and sim.owner == p.id: fx.glow(ball, 0.40, Color(col, 0.9), 0.12); fx.ring(Vector3(at.x, 0.04, at.z), col, randf_range(0.7, 1.1))          # alone: the gift is in his own hands
				if tick:
					for m in sim.mates(p):
						var o := chars[m.id].global_position; var u := fposmod(t * 1.6 + m.id * 0.3, 1.0); var way := o - at; var q := at.lerp(o, u); fx.line(Vector3(q.x, 0.05, q.z), way.normalized() * minf(0.7, way.length() * 0.25), way * 0.6, 0.11, col, 0.5)
						if fposmod(t, 0.45) < 0.05: fx.ring(Vector3(o.x, 0.04, o.z), col, 0.85)
			"quake":
				if tick and p.vel.length() > 1.5 and not p.air: fx.line(Vector3(at.x + randf_range(-0.4, 0.4), 0.03, at.z + randf_range(-0.4, 0.4)), Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)).normalized() * 0.45, Vector3.ZERO, 0.07, col, 1.1); fx.burst(Vector3(at.x, 0.05, at.z), Color(0.62, 0.52, 0.42, 0.8), 2, 1.8, 0.09, 1.2, 0.5)
