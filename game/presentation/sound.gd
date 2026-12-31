class_name Sound
extends Node
## Sound bank with a small voice pool. Buses: Music, SFX.
## The songs (CR-135, tools/pipeline/music.py) and how loud each is, in dB. That of the menu comes with the page, the two of the matches in a pack of their own.
const SONG := {"menu": -9.0, "game": -15.0, "football": -15.0}
const HUSH := 16.0                          # so much quieter is the song while the ending is played
const NAMES := ["bounce0", "bounce1", "bounce2", "rim0", "rim1", "board", "swish", "net", "layin", "ult", "full", "boom", "dunk", "squeak0", "squeak1", "squeak2", "squeak3", "step", "swat", "whoosh", "catch", "fence", "buzzer", "whistle", "tick", "perfect", "ui", "ui_ok", "ui_back", "cheer", "ooh", "shutter", "fb_kick", "fb_strike", "fb_bounce", "fb_wall", "fb_post", "fb_net", "fb_slide"]
## What a signature move sounds like when it opens, in both sports: samples that are there already, laid over each other (name, volume, pitch, wait in s), so that one hears which it is (CR-128).
const ULT := {
	"phantom": [["whoosh", 0.80, 1.00, 0.00], ["whoosh", 0.70, 1.35, 0.09], ["whoosh", 0.65, 1.80, 0.18], ["whoosh", 0.60, 2.30, 0.27], ["ult", 0.55, 1.25, 0.05]],
	"rain": [["ult", 0.45, 1.10, 0.00], ["perfect", 0.60, 0.80, 0.10], ["perfect", 0.55, 1.00, 0.24], ["perfect", 0.50, 1.20, 0.38], ["perfect", 0.45, 1.60, 0.52], ["swish", 0.50, 0.80, 0.30]],
	"bull": [["boom", 0.55, 1.00, 0.00], ["boom", 0.55, 1.25, 0.17], ["whoosh", 0.80, 0.70, 0.30], ["swat", 0.55, 0.70, 0.34], ["ult", 0.45, 0.90, 0.00]],
	"sky": [["whoosh", 0.80, 0.45, 0.00], ["ult", 0.45, 1.50, 0.10], ["full", 0.50, 1.40, 0.30], ["whoosh", 0.50, 0.70, 0.42]],
	"gift": [["full", 0.70, 0.85, 0.00], ["full", 0.60, 1.12, 0.16], ["catch", 0.60, 1.00, 0.32], ["ult", 0.40, 1.00, 0.00]],
	"quake": [["boom", 0.80, 0.55, 0.00], ["boom", 0.65, 0.70, 0.18], ["fence", 0.50, 0.70, 0.10], ["boom", 0.60, 0.60, 0.42], ["ult", 0.35, 0.60, 0.00]],
	"shadow": [["whoosh", 0.55, 0.50, 0.00], ["swat", 0.35, 0.60, 0.14], ["whoosh", 0.55, 0.75, 0.22], ["ult", 0.45, 0.70, 0.00]],
	"still": [["perfect", 0.55, 0.55, 0.00], ["rim0", 0.25, 1.90, 0.18], ["rim0", 0.22, 1.90, 0.40], ["rim0", 0.18, 1.90, 0.62], ["ult", 0.35, 0.85, 0.00]],
	"net": [["swish", 0.80, 0.55, 0.00], ["whoosh", 0.60, 0.80, 0.08], ["swish", 0.65, 0.80, 0.26], ["ult", 0.40, 1.15, 0.00]],
	"gate": [["fence", 0.70, 0.60, 0.00], ["rim1", 0.55, 0.50, 0.16], ["boom", 0.65, 0.80, 0.18], ["fence", 0.45, 0.50, 0.34], ["ult", 0.35, 0.75, 0.00]],
	"comet": [["whoosh", 0.60, 0.90, 0.00], ["whoosh", 0.65, 1.30, 0.12], ["full", 0.55, 1.60, 0.24], ["perfect", 0.45, 2.00, 0.36], ["ult", 0.45, 1.40, 0.00]],
	"glide": [["whoosh", 0.70, 0.40, 0.00], ["whoosh", 0.45, 1.10, 0.20], ["whoosh", 0.45, 1.20, 0.40], ["full", 0.40, 1.00, 0.30], ["ult", 0.35, 1.20, 0.00]],
	"bend": [["whoosh", 0.60, 0.60, 0.00], ["whoosh", 0.60, 0.95, 0.16], ["perfect", 0.50, 1.35, 0.26], ["perfect", 0.40, 1.90, 0.36], ["ult", 0.40, 1.30, 0.00]],
	"iron": [["rim0", 0.55, 0.55, 0.00], ["board", 0.60, 0.60, 0.02], ["rim1", 0.50, 0.70, 0.22], ["boom", 0.50, 0.90, 0.22], ["ult", 0.35, 0.80, 0.00]],
	"tide": [["whoosh", 0.70, 0.35, 0.00], ["whoosh", 0.60, 0.42, 0.30], ["full", 0.45, 0.70, 0.24], ["ult", 0.35, 1.00, 0.00]]}
var later: Array = []                       # [seconds left, name, volume, pitch]
var bank := {}
var voices: Array[AudioStreamPlayer] = []
var music := AudioStreamPlayer.new()
var amb := AudioStreamPlayer.new()
var song := ""                              # the one that is wanted
var file := ""                              # the one that is heard: as long as the pack has not come, that of the menu
var tense := false                          # the match can be over any moment
var ending_ := AudioStreamPlayer.new()
var ending_in := -1.0
var hush := 0.0
var run: MatchRunner
var close_ := SoClose.new()                 # a shot that comes out of the ring again
var last_tick := 13
var last_sec := 99
var squeak_t := 0.0
var vel_was := {}

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	for b: String in ["Music", "SFX"]:
		if AudioServer.get_bus_index(b) < 0: AudioServer.add_bus(); AudioServer.set_bus_name(AudioServer.bus_count - 1, b)
	for n: String in NAMES: bank[n] = load("res://assets/audio/%s.wav" % n)
	bank["amb"] = load("res://assets/audio/amb.ogg")          # twelve seconds of people: as a wave it was the largest file of all
	for i in 12: var v := AudioStreamPlayer.new(); v.bus = "SFX"; add_child(v); voices.append(v)
	music.bus = "Music"; ending_.bus = "Music"; amb.bus = "SFX"; add_child(music); add_child(ending_); add_child(amb)
static func level(bus: String, v: float) -> void: var i := AudioServer.get_bus_index(bus); AudioServer.set_bus_volume_db(i, linear_to_db(maxf(v, 0.0001))); AudioServer.set_bus_mute(i, v <= 0.001)

func play(n: String, vol := 1.0, pitch := 1.0) -> void:
	if vol < 0.02: return
	for v in voices:
		if not v.playing: v.stream = bank[n]; v.volume_db = linear_to_db(vol); v.pitch_scale = pitch; v.play(); return
## The people round the court. foe: the others are glad, so it is a few who shout, and the rest groans (CR-190).
const FEW := 0.42                            # how loud those few are,
const GROAN := 0.62                          # and the groan, both as parts of the cheer there would be for one's own side
func joy(vol: float, foe: bool, pitch := 1.0) -> void:
	play("cheer", vol * (FEW if foe else 1.0), pitch); if foe: play("ooh", vol * GROAN, 0.80)
func ult(kind: String) -> void:
	for s: Array in ULT.get(kind, [["ult", 1.0, 1.0, 0.0]]):
		if s[3] <= 0.0: play(s[0], s[1], s[2])
		else: later.append([s[3], s[0], s[1], s[2]])
func _late(dt: float) -> void:
	for q: Array in later: q[0] -= dt; if q[0] <= 0.0: play(q[1], q[2], q[3])
	later = later.filter(func(q: Array) -> bool: return q[0] > 0.0)
func play_music(n: String) -> void:
	song = n; tense = false; var f := n if n == "" or n == "menu" or Packs.has("music") else "menu"
	if f == file: return
	file = f; music.stop(); if f == "": return
	var s: AudioStreamOggVorbis = load("res://assets/audio/music_%s.ogg" % f); s.loop = true; music.stream = s; music.volume_db = SONG[n]; music.play()
## The match is over: a few bars for those who have won or lost, when the winners come before the camera (CR-132, CR-133).
func ending(won: bool, wait := 0.45) -> void: ending_.stream = load("res://assets/audio/music_%s.ogg" % ("win" if won else "lose")); ending_.volume_db = -7.0 if won else -10.0; ending_in = wait
func _mix(dt: float) -> void:
	if ending_in >= 0.0: ending_in -= dt; if ending_in < 0.0: ending_.play(); hush = 3.0
	if run == null and song == "football": amb.volume_db = move_toward(amb.volume_db, -14.0 if tense else -20.0, dt * 14.0)          # as in basketball, where the match itself says how loud they are
	hush = maxf(hush - dt, 0.0); if song == "": return
	music.volume_db = move_toward(music.volume_db, float(SONG[song]) + (5.0 if tense and song != "menu" else 0.0) - (HUSH if hush > 0.0 else 0.0), dt * (60.0 if hush > 0.0 else 6.0))
func ambience(on: bool) -> void:
	if on: var w: AudioStreamOggVorbis = bank.amb; w.loop = true; amb.stream = w; amb.volume_db = -20.0; amb.play()
	else: amb.stop()

func bind(r: MatchRunner) -> void: run = r; later.clear(); last_tick = 13; last_sec = 99; vel_was = {}; close_ = SoClose.new(); r.happened.connect(_on)
func _on(e: Dictionary) -> void:
	var foe := run != null and Stage.whose(e, run.sim, run.human >= 0) == 1; var v: float = e.get("v", 1.0); if close_.lucky(e): play("ooh", 0.45, 1.15)
	if close_.hear(e): play("ooh", 0.60, 0.84)          # a groan: lower and slower than the ooh of a great play
	match e.type:
		"BOUNCE": play("bounce%d" % (randi() % 3), clampf(v / 6.0, 0.05, 0.75), randf_range(0.95, 1.05))
		"RIM": play("rim%d" % (randi() % 2), clampf(v / 5.0, 0.1, 0.8), randf_range(0.96, 1.04))
		"BOARD": play("board", clampf(v / 6.0, 0.1, 0.8))
		"FENCE": play("fence", 0.35)
		"DRIBBLE_CATCH": play("catch", 0.10, 1.3)
		"CATCH", "GAIN": play("catch", 0.5); if e.get("st", "") == "oop": play("ooh", 0.8); play("whoosh", 0.6, 0.8)
		"PASS": play("whoosh", 0.5 if e.get("st", "") in ["behind", "nolook", "oop"] else 0.35, {"over": 1.0, "oop": 0.85, "behind": 1.45, "nolook": 1.4}.get(e.get("st", ""), 1.2))
		"PUTBACK": play("swat", 0.35, 1.5)
		"SHOT": play("whoosh", 0.22); if e.tc == 0 and e.who == run.human: play("perfect", 0.5)
		"DUNK": play("dunk", 1.0); play("boom", 0.9); joy(0.7, foe)
		"NET": play("net", 1.0)
		"BASKET":
			if e.get("tend", false): pass
			elif e.get("kind", 0) == PlayerSim.Act.LAYUP: play("layin", 0.95, randf_range(0.97, 1.04))
			elif e.get("kind", 0) != PlayerSim.Act.DUNK: play("swish" if e.swish else "net", 1.0, randf_range(0.98, 1.03)); if e.swish and Hype.is_three(e): play("perfect", 0.35)
			if not foe or e.get("kind", 0) != PlayerSim.Act.DUNK: joy(0.55 if Hype.is_three(e) and e.get("gold", true) else 0.32 if not e.has("contest") else 0.16, foe, randf_range(0.95, 1.05))
		"BLOCK": play("catch" if e.get("st", "") == "grab" else "swat", 0.9); play("ooh", 0.5); if e.get("st", "") == "pin": play("board", 1.0, 0.85); play("boom", 0.6)
		"STEAL", "DEFLECT": play("swat", 0.5, 1.3)
		"SHOVE": play("boom", 0.22 + 0.2 * e.k, 1.7)
		"ANKLES": play("ooh", 0.8)
		"ART": play("boom", 0.40, 1.55); play("whoosh", 0.6, 0.85); if run.sim.players[e.who].team == 0: play("perfect", 0.34, 1.25)          # a skill goes off (CR-141)
		"FOOLED": play("ooh", 0.45, 1.12)
		"FIRE": joy(1.0, foe, 0.95); play("ooh", 0.8); play("boom", 0.8, 1.2)
		"STOP_POINT": play("tick", 0.5, 1.6)
		"BANK": play("tick", 0.45, 1.2 + 0.12 * e.n)          # higher the more there is
		"BODY": play("catch", clampf(v / 12.0, 0.08, 0.4), 0.7)          # a loose ball against a body: dull
		"BUMP": if v > 3.0: play("step", clampf(v / 9.0, 0.1, 0.6), 0.7)
		"MOVE": play("squeak%d" % (randi() % 4), 0.34, randf_range(0.9, 1.1)); if e.get("chain", 1) >= 2: play("tick", 0.30, 1.0 + 0.18 * e.chain)
		"CLUTCH", "EURO": play("whoosh", 0.5, 1.35)
		"ULT": ult(e.kind); play("ooh", 0.45)
		"ENERGY_FULL": if e.who == run.human: play("full", 0.7)
		"FOUL", "CHARGE", "OUT", "VIOLATION": play("whistle", 0.60)
		"STOPPED": play("step", 0.6, 0.62)
		"HORN", "GAME_OVER": play("buzzer", 0.5); if e.type == "GAME_OVER": joy(1.0, foe, 0.92)
		"COUNT": play("tick", 0.7, 0.9)
		"GO": play("whistle", 0.45)
		"RACK": play("catch", 0.35, 1.1)
		"RACK_MISS": play("ooh", 0.12, 0.9)
		"SHOOTOUT": play("cheer", 0.9, 0.95)
		"MATCH_POINT", "DEUCE": play("ooh", 0.9, 0.9); play("boom", 0.7, 0.7)
func _process(dt: float) -> void:
	_mix(dt)
	if not later.is_empty() and not get_tree().paused: _late(dt)
	if run == null or not is_instance_valid(run) or not run.running or get_tree().paused: return
	var c := ceili(run.sim.shot_clock)
	if run.sim.use_shot_clock and run.sim.phase == MatchSim.Phase.LIVE and c <= 4 and c > 0 and c != last_tick: play("tick", 0.35)
	var s := run.sim; var sec := ceili(s.clock); tense = s.overtime or s.match_point(0) or s.match_point(1)
	if s.phase == MatchSim.Phase.LIVE and (not s.practice or s.contest != null) and not s.overtime and sec <= 10 and sec > 0 and sec != last_sec: play("tick", 0.5, 0.75 if sec > 3 else 1.1)          # the last ten seconds
	last_sec = sec
	last_tick = c; squeak_t -= dt; amb.volume_db = move_toward(amb.volume_db, -11.0 if s.fire[0] > 0 or s.fire[1] > 0 else -14.0 if tense else -20.0, dt * 14.0)          # the crowd does not sit down while a team burns or can win
	for p in run.sim.players:                              # shoes bite on hard changes of direction
		var w: Vector2 = vel_was.get(p.id, p.vel); vel_was[p.id] = w.lerp(p.vel, 0.25)
		if squeak_t <= 0.0 and not p.air and (p.vel - w).length() > 1.5 and p.vel.length() > 1.0: play("squeak%d" % (randi() % 4), 0.16, randf_range(0.85, 1.2)); squeak_t = 0.14
