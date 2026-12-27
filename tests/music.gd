extends SceneTree
## CR-135: the songs. godot --headless --path game -s ../tests/music.gd
##   R1 each is longer than a minute and goes on without a gap or a click     R2 every match has that of its sport, the menu its own     R3 it changes on the way: no two halves are the same
##   R4 won and lost sound different, the song makes room for it and comes back; nothing of it in demos, drills and replays     R5 when the match can be over any moment it is louder, in both sports
##   R6 as long as the pack is not here one hears the song of the menu, without a break     R7 equally loud, never too loud
const LEN := {"menu": 65.45, "game": 78.37, "football": 68.57}
var bad := 0; var n := 0
func ok(c: bool, t: String, s := "") -> void: n += 1; bad += int(not c); if not c: print("FAIL %s  %s" % [t, s])
func _initialize() -> void: _go.call_deferred()
func frames(k := 3) -> void: for i in k: await process_frame
## What the engine makes of a file: one value for every frame, both sides added.
func pcm(name_: String) -> PackedFloat32Array:
	var s: AudioStreamOggVorbis = load("res://assets/audio/music_%s.ogg" % name_); s.loop = true; var p := s.instantiate_playback(); p.start(0.0); var o := PackedFloat32Array(); var rate := AudioServer.get_mix_rate(); var want := int((s.get_length() + 1.0) * rate)
	while o.size() < want: for v: Vector2 in p.mix_audio(1.0, 4096): o.append(v.x + v.y)
	return o
static func rms(x: PackedFloat32Array, a: int, b: int) -> float:
	var q := 0.0; var k := 0
	for i in range(a, b, 7): q += x[i] * x[i]; k += 1
	return sqrt(q / maxf(k, 1))
func _go() -> void:
	var loud := {}; var rate := AudioServer.get_mix_rate()
	for name_: String in LEN:
		var s: AudioStreamOggVorbis = load("res://assets/audio/music_%s.ogg" % name_); var l := s.get_length(); ok(absf(l - LEN[name_]) < 0.02 and l > 60.0, "R1 length " + name_, "%.2f s" % l)
		var x := pcm(name_); var seam := int(l * rate); var steps: Array[float] = []; for i in range(seam - int(rate), seam - 200, 3): steps.append(absf(x[i + 1] - x[i]))
		steps.sort(); var most: float = steps[-1]; var at := 0.0; for i in range(seam - 100, seam + 100): at = maxf(at, absf(x[i + 1] - x[i]))
		ok(at <= most * 1.3, "R1 no click where it begins again " + name_, "%.3f, elsewhere %.3f" % [at, most]); ok(rms(x, seam - int(rate * 0.05), seam) > 0.005 and rms(x, seam, seam + int(rate * 0.05)) > 0.005, "R1 no gap " + name_)
		var top := 0.0; for i in range(0, seam, 3): top = maxf(top, absf(x[i]) * 0.5)
		ok(top < 0.98, "R7 not cut off " + name_, "%.2f" % top); loud[name_] = linear_to_db(rms(x, 0, seam))
		var half := seam / 2; var same := 0.0; var all := 0.0; for i in range(0, half - 1, 11): same += absf(x[i] - x[i + half]); all += absf(x[i]) + absf(x[i + half])
		ok(same / all > 0.25, "R3 the second half is another " + name_, "%.2f" % (same / all))
	ok(loud.values().max() - loud.values().min() < 3.0, "R7 equally loud", str(loud))
	SaveGame.path = "user://test_music.json"; SaveGame.data = SaveGame.DEFAULTS.duplicate(true); SaveGame.data.flags.tutorial = true; Versus.off = true; var main := Main.new(); root.add_child(main); await frames(6); var S := main.sound
	ok(S.file == "menu" and S.music.playing, "R2 the menu", S.file)
	var ids := Roster.LIST.map(func(c: Dictionary) -> String: return c.id); var bb := {"kind": "quick", "home": ids.slice(0, 3), "away": ids.slice(3, 6), "level": 1, "court": "macau", "seed": 3, "first": 0, "rules": RuleSet.make("street")}; var ft := {"sport": "football", "kind": "football", "home": ids.slice(0, 3), "away": ids.slice(3, 6), "level": 1, "pitch": "areia", "time": 120.0, "target": 5, "seed": 3}
	for won: bool in [true, false]:
		main.start_match(bb.duplicate()); await frames(); ok(S.file == "game" and is_equal_approx(S.music.volume_db, S.SONG.game), "R2 basketball", "%s %.1f" % [S.file, S.music.volume_db]); await _end(main, won, "basketball"); main.to_menu(); await frames(); ok(S.file == "menu", "R2 back in the menu")
		main.start_match(ft.duplicate()); await frames(); ok(S.file == "football", "R2 football", S.file); await _end(main, won, "football"); main.to_menu(); await frames()
	main.start_match(FbDrill.cfg(FbDrill.LIST[0].id, "lok", "areia")); await frames(); S.ending_in = -1.0; S.ending_.stream = null; main.fb._on({"type": "GAME_OVER"}); ok(S.ending_.stream == null, "R4 not after a drill"); main.to_menu(); await frames()
	Packs.gone = {"music": 0.4}; main.start_match(bb.duplicate()); var from := S.music.get_playback_position(); await frames(); ok(S.file == "menu" and S.song == "game" and S.music.playing and S.music.get_playback_position() >= from, "R6 not here yet: that of the menu goes on", "%s %s" % [S.file, S.song])
	for i in 200: S._mix(0.1)
	ok(is_equal_approx(S.music.volume_db, S.SONG.game), "R6 and as quiet as in a match", "%.1f" % S.music.volume_db); main.to_menu(); await frames(); Packs.gone = {}; main.start_match(bb.duplicate()); await frames(); ok(S.file == "game", "R6 the next match has its own"); main.queue_free(); await frames()
	print("music: %d checks, %d failed" % [n, bad]); quit(int(bad > 0))
func _end(main: Main, won: bool, what: String) -> void:
	var S := main.sound; var foot := main.fb != null
	if foot: main.fb.run.sim.score = [4, 1]; await frames(2)
	else: main.run.sim.score = [20, 3]; main.run.running = true; main.run.sim.phase = MatchSim.Phase.LIVE; await frames(2)
	ok(S.tense, "R5 it can be over any moment " + what); var calm := S.music.volume_db; for i in 20: S._mix(0.1)
	ok(S.music.volume_db > calm + 3.0, "R5 louder then " + what, "%.1f -> %.1f" % [calm, S.music.volume_db]); ok(not foot or S.amb.volume_db > -14.5, "R5 and so are the people " + what, "%.1f" % S.amb.volume_db); S.ending_in = -1.0; S.ending_.stream = null
	if foot: main.fb.run.sim.score = [5, 1] if won else [1, 5]; main.fb.run.sim._over("goals"); main.fb.run.tick()
	else: main.run.sim.score = [21, 3] if won else [3, 21]; main.run.sim.finish("TARGET"); main.run.tick()
	await frames(2); ok(S.ending_.stream != null and S.ending_.stream.resource_path.ends_with("music_%s.ogg" % ("win" if won else "lose")), "R4 the ending " + what, str(S.ending_.stream))
	for i in 12: S._mix(0.1)
	ok(S.music.volume_db < S.SONG[S.song] - S.HUSH + 6.0, "R4 the song makes room " + what, "%.1f" % S.music.volume_db); for i in 80: S._mix(0.1)
	ok(S.music.volume_db >= S.SONG[S.song] - 0.1, "R4 and comes back " + what, "%.1f" % S.music.volume_db)
