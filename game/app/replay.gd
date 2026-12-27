class_name Replay
extends RefCounted
## A match is reproduced from its set-up and the intents of every tick; highlights are windows into it.
const W := 7                               # numbers per player and tick
var setup := {}                            # home, away, seed, opts
var log := PackedFloat64Array()
var n := 0
var ticks := 0
var path := PackedFloat32Array()           # every sixth tick: the ball, then x, height and z of everybody; tells the camera of a replay who stands in its way
var marks: Array = []                      # {tick, v: weight, k: key of its name in text.gd (mark.*), win, who}

func begin(home: Array, away: Array, seed_: int, opts: Dictionary) -> void:
	setup = {"home": home.duplicate(true), "away": away.duplicate(true), "seed": seed_, "opts": opts.duplicate()}; n = home.size() + away.size(); log.clear(); path.clear(); marks.clear(); ticks = 0
func record(its: Array) -> void:
	for it: Intent in its:
		var b := int(it.sprint) | int(it.shoot) << 1 | int(it.pass_ball) << 2 | int(it.guard) << 3 | int(it.call_screen) << 4 | int(it.alert) << 5 | int(it.ult) << 6 | int(it.no) << 7 | it.hand << 8
		log.append_array([it.move.x, it.move.y, b, it.pass_kind, it.pass_to, it.skill, it.sub_ms])
	ticks += 1
func intents(t: int, its: Array) -> void:                       # t counts from 0
	for i in n:
		var o := (t * n + i) * W; var it: Intent = its[i]; var b := int(log[o + 2]); it.move = Vector2(log[o], log[o + 1]); it.sprint = b & 1; it.shoot = b & 2; it.pass_ball = b & 4; it.guard = b & 8; it.call_screen = b & 16; it.alert = b & 32; it.ult = b & 64; it.no = b & 128; it.hand = b >> 8
		it.pass_kind = int(log[o + 3]); it.pass_to = int(log[o + 4]); it.skill = int(log[o + 5]); it.sub_ms = log[o + 6]
const STEP := 6
func trace(s: MatchSim) -> void:
	if s.tick % STEP: return
	var row := PackedFloat32Array([s.ball.pos.x, s.ball.pos.y, s.ball.pos.z]); for p in s.players: row.append_array([p.pos.x, p.y, p.pos.y])
	while path.size() <= s.tick / STEP * row.size(): path.append_array(row)
func _at(tick: int, i: int) -> Vector3: var o := (clampi(tick / STEP, 0, path.size() / (3 + 3 * n) - 1) * (1 + n) + i) * 3; return Vector3(path[o], path[o + 1], path[o + 2])          # 0 the ball, then the players
const SIDES := [0.95, -0.95, 0.60, -0.60, 1.25, -1.25, 0.28, -0.28]
## Where the camera of a replay stands and looks, seconds after the clip began; `side`: the angle it starts from, `rise`: how much higher than usual, to look over somebody. match_view.gd follows the same line.
static func camera(who: Vector3, ball: Vector3, side: float, sec: float, rise := 0.0) -> Array:
	var c := Vector3(lerpf(who.x, ball.x, 0.4), 0, lerpf(who.z, ball.z, 0.4)); var an := side * (1.0 - 0.10 * sec); var at := c + Vector3(sin(an) * 5.4, 1.35 + rise, cos(an) * 5.4); at.z = maxf(at.z, -1.0); return [at, Vector3(c.x, lerpf(1.3, clampf(ball.y, 0.8, 3.2), 0.5), c.z)]
## How much of the man of a highlight is hidden from that side: 0 nothing. The moment itself counts most, somebody close to the camera hides everything.
func hidden(m: Dictionary, side: float, rise := 0.0) -> float:
	var sum := 0.0; var all := 0.0
	for t in range(-110, 50, STEP):
		var tick: int = m.tick + t; var who := _at(tick, 1 + m.who); var cam: Vector3 = camera(who, _at(tick, 0), side, (t + 135) / 60.0, rise)[0]; var w := 5.0 if absi(t) <= 24 else 1.0; all += w
		var way := who + Vector3(0, 1.0, 0) - cam; var l := way.length(); var worst := 0.0
		for i in n:
			if i == int(m.who): continue
			var d := _at(tick, 1 + i) + Vector3(0, 1.0, 0) - cam; var along := d.dot(way) / l; var off := Vector2(d.x, d.z).distance_to(Vector2(way.x, way.z) * along / l)
			if cam.y + way.y * along / l > cam.y + d.y + 0.95: continue          # over his head
			if along > 0.2 and along < l - 0.45: worst = maxf(worst, clampf((0.62 - off) / 0.30, 0.0, 1.0)); if along < 2.4: worst = maxf(worst, clampf((1.5 - off) / 0.5, 0.0, 1.0))
		sum += w * worst
	return sum / all
## -> [side, rise] with the clearest view; the usual one when there is little to win.
func best_side(m: Dictionary) -> Array:
	var out := [SIDES[0] if int(m.tick) % 2 else SIDES[1], 0.0]
	if path.is_empty() or not m.has("who"): return out
	var low := hidden(m, out[0]) - 0.04
	for up: float in [0.0, 1.5, 2.6]:
		for s: float in SIDES: var h := hidden(m, s, up) + 0.03 * up; if h < low - 0.005: low = h; out = [s, up]
	return out
func note(e: Dictionary, s: MatchSim) -> void:
	var v := 0.0; var k := ""; var win := false
	match e.type:
		"BASKET":
			if e.has("loose") or e.who < 0: return
			if e.get("oop", false): v = 6.0; k = "oop"
			elif e.get("kind", 0) == PlayerSim.Act.DUNK: v = 5.0; k = "dunk"
			elif Hype.is_three(e): v = 3.0; k = "three"
			elif e.get("assist", -1) >= 0: v = 1.6; k = "assist"
			else: v = 1.0; k = "basket"
			if decisive(e, s): v += 4.0; win = true
		"BLOCK": v = 3.0; k = "block"
		"ANKLES": v = 3.6; k = "ankles"
		"AND_ONE": v = 3.5; k = "and_one"
		_: return
	if e.who == 0: v += 1.5
	marks.append({"tick": s.tick, "v": v, "k": k, "win": win, "who": e.who, "score": s.score.duplicate()})
## The basket that settled the match: by the winners, and without it they had not won yet (CR-029 B3).
static func decisive(e: Dictionary, s: MatchSim) -> bool: return e.type == "BASKET" and e.who >= 0 and s.phase == MatchSim.Phase.OVER and e.team == s.winner and (s.over_reason != "TIME" or s.score[e.team] - e.pts <= s.score[1 - e.team])
## Name of a highlight now, in the language of now. Clips of the breakdown and bundles of earlier versions bring their own words in "t".
static func title(m: Dictionary) -> String:
	if not m.has("k"): return m.get("t", "")
	var t := Tx.s("mark." + m.k); return Tx.s("mark.win", [t]) if m.win else t
func best(k := 3) -> Array:
	var l := marks.duplicate(); l.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.v > b.v); var out: Array = []
	for m in l:
		if out.size() >= k: break
		if out.all(func(o: Dictionary) -> bool: return absi(o.tick - m.tick) > 200): out.append(m)
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.tick < b.tick); return out
## Everything needed to run the match again on another computer: set-up, AI levels, all intents and the final state hash.
func save(path: String, s: MatchSim) -> bool:
	var f := FileAccess.open(path, FileAccess.WRITE); if f == null: return false
	var info: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://build_info.json")) if FileAccess.file_exists("res://build_info.json") else {}
	return f.store_buffer(var_to_bytes({"v": 1, "setup": setup, "log": log, "ticks": ticks, "marks": marks, "hash": s.state_hash(), "at": s.tick, "build": info}).compress(FileAccess.COMPRESSION_GZIP))
static func read(path: String) -> Dictionary:             # {} when the file is not a bundle
	var raw := FileAccess.get_file_as_bytes(path); if raw.size() < 20 or raw[0] != 0x1f or raw[1] != 0x8b: return {}
	var b := raw.decompress_dynamic(1 << 27, FileAccess.COMPRESSION_GZIP); if b.size() < 8: return {}
	var d: Variant = bytes_to_var(b); return d if d is Dictionary and d.get("v", 0) == 1 else {}
static func from_bundle(d: Dictionary) -> Replay:
	var r := Replay.new(); r.setup = d.setup; r.log = d.log; r.ticks = d.ticks; r.marks = d.marks; r.n = r.setup.home.size() + r.setup.away.size(); return r
var early: MatchSim                        # the same match some seconds behind, so that the last basket is shown again without a wait (CR-029 B3)
func _new_sim() -> MatchSim: var m := MatchSim.new(); m.setup(setup.home, setup.away, setup.seed, setup.opts); return m
func _run(m: MatchSim, to: int) -> void:
	var its := []; for i in n: its.append(Intent.new())
	for k in range(m.tick, mini(to, ticks)): intents(k, its); m.step(its); m.events.clear()
## Takes the copy a few ticks further, never beyond tick `to`.
func follow(steps: int, to: int) -> void:
	if early == null: early = _new_sim()
	_run(early, mini(early.tick + steps, to))
## A simulation advanced to just before tick t: the copy when it is not past it yet, otherwise a fresh one.
func sim_at(t: int) -> MatchSim:
	var m := early if early != null and early.tick <= t else _new_sim(); early = null; _run(m, t); return m
