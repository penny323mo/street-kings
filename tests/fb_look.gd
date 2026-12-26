extends SceneTree
## CR-086: football as a player sees it, as strips of pictures. A tool for the eye, it judges nothing.
## Find moments (no window, prints name, seed, tick, player):   godot --headless --path game -s ../tests/fb_look.gd -- find 11,12 [pitch]
## Film them (needs a window):   godot --fixed-fps 60 --path game --rendering-method gl_compatibility -s ../tests/fb_look.gd -- film folder jobs.txt
##   a line of jobs.txt: name seed tick player pictures step before [pitch] [near]: before: pictures of 1/60 s ahead of the tick at which it begins; near: m from the close camera to him
##   Writes name_match.jpg (the match camera with the match screen and the buttons of a phone, 844 x 390 each) and name_close.jpg (beside him, from the side where nobody is in the way).
## It is the real FbMatch, only that the computer also plays the player's man.
const W := 844; const H := 390; const C := 480
class Auto extends FbRunner:
	var still := false                       # fast forward: nobody hears of it
	func tick() -> void:
		_snap(); ai.think(sim, intents, []); sim.step(intents); ball_now = sim.ball.pos; var ev := sim.events.duplicate(); sim.events.clear()
		if still: return
		for e in ev: happened.emit(e)
static func cfg(sd: int, pitch: String) -> Dictionary:
	return {"sport": "football", "kind": "quick", "home": ["lok", "imani", "bao"], "away": ["mika", "rocco", "chiu"], "level": 3, "pitch": pitch, "time": 180.0, "target": 5, "seed": sd}

func _initialize() -> void: SaveGame.path = "user://test_fb_look.json"; _go.call_deferred()
func _go() -> void:
	var a := OS.get_cmdline_user_args()
	if a[0] == "find":
		for s in a[1].split(","): _find(int(s))
	else:
		for l in FileAccess.get_file_as_string(a[2]).split("\n", false):
			if not l.begins_with("#"): await _film(a[1], l.split(" ", false))
	quit()

func _find(sd: int) -> void:
	var c := cfg(sd, "tapseac"); var r := Auto.new(); r.start(c.home.map(FbCareer.rated), c.away.map(Roster.by_id), [3, 3, 3, 3, 3, 3], sd, {"human": 0, "time": 180.0, "target": 5}); var s := r.sim; var A := FbPlayer.Act; var act := [0, 0, 0, 0, 0, 0]; var was: Array[Vector2] = []; var run_ := [0, 0, 0, 0, 0, 0]
	for p in s.players: was.append(p.vel)
	var hist: Array = []
	while s.phase != FbSim.Phase.OVER and s.tick < 20000:
		r._snap(); r.ai.think(s, r.intents, []); s.step(r.intents)
		for e in s.events:
			var i: int = e.get("id", -1); var o := ""
			if e.type in ["SHOT", "PASS", "TRAP", "BLOCK", "SLIDE", "TACKLE", "GOAL", "BEAT", "NUTMEG", "POST", "BAR", "INTERCEPT", "SKILL", "ULT"]: var f := e.duplicate(); f.erase("type"); f.erase("id"); o = "%s %s" % [e.type, f]
			if o != "": print("%d %6d %d %-5s at %s sp %.1f %s" % [sd, s.tick, i, s.players[i].data.id if i >= 0 else "-", s.players[i].pos.snappedf(0.1) if i >= 0 else Vector2.ZERO, s.players[i].vel.length() if i >= 0 else 0.0, o.left(170)])
		s.events.clear()
		for p in s.players:
			if p.act != act[p.id]: act[p.id] = p.act; if p.act in [A.VOLLEY, A.HEADER, A.BICYCLE, A.CHIP, A.BACKHEEL, A.FALL, A.STUMBLE, A.SLIDE, A.TACKLE, A.BLOCK]: print("%d %6d %d %-5s at %s sp %.1f act %s" % [sd, s.tick, p.id, p.data.id, p.pos.snappedf(0.1), p.vel.length(), A.keys()[p.act]])
		hist.append(s.players.map(func(p: FbPlayer) -> Vector2: return p.vel)); if hist.size() > 24: hist.pop_front()
		for p in s.players:
			run_[p.id] = run_[p.id] + 1 if s.owner == p.id and p.vel.length() > 3.5 and p.act == A.NONE else 0
			if run_[p.id] == 70: print("%d %6d %d %-5s at %s sp %.1f RUNS with the ball" % [sd, s.tick, p.id, p.data.id, p.pos.snappedf(0.1), p.vel.length()])
			if s.owner == p.id and p.vel.length() > 2.8 and hist.size() == 24: var v: Vector2 = hist[0][p.id]; if v.length() > 2.8 and absf(v.angle_to(p.vel)) > 1.5 and was[p.id].dot(p.vel) >= 0.0 and s.tick % 12 == 0: print("%d %6d %d %-5s at %s sp %.1f TURNS %.0f degrees" % [sd, s.tick, p.id, p.data.id, p.pos.snappedf(0.1), p.vel.length(), rad_to_deg(absf(v.angle_to(p.vel)))])
	print("%d over at %d, %s" % [sd, s.tick, s.score]); r.free()

## The side of him from which nobody stands in the way during the strip: the same match is played once more, ahead of the picture.
static func _side(c: Dictionary, from: int, to: int, who: int, near_: float) -> float:
	var r := Auto.new(); r.still = true; r.start(c.home.map(FbCareer.rated), c.away.map(Roster.by_id), [3, 3, 3, 3, 3, 3], c.seed, {"human": 0, "time": 180.0, "target": 5}); var bad: Array[float] = []; bad.resize(16); bad.fill(0.0); var f0 := 0.0
	while r.sim.tick < to and r.sim.phase != FbSim.Phase.OVER:
		r.tick(); if r.sim.tick < from: continue
		if r.sim.tick == from: f0 = r.sim.players[who].face
		for k in 16:
			var d := Vector2(sin(f0 + k * TAU / 16.0), cos(f0 + k * TAU / 16.0)); if absf(d.dot(Vector2(sin(f0), cos(f0)))) > 0.75: bad[k] += 0.25          # from in front or behind little is seen of a leg
			for o in r.sim.players:
				if o.id == who: continue
				var q := o.pos - r.sim.players[who].pos; var l := q.dot(d); if l > 0.15 and absf(q.cross(d)) < 0.35 + 0.12 * l and l < near_ + 0.6: bad[k] += 1.0
	r.free(); var best := 0; for k in 16: if bad[k] < bad[best]: best = k
	return f0 + best * TAU / 16.0

func _film(out: String, j: PackedStringArray) -> void:
	var name_ := j[0]; var sd := int(j[1]); var at := int(j[2]); var who := int(j[3]); var n := int(j[4]); var st := int(j[5]); var before := int(j[6]); var pitch := j[7] if j.size() > 7 else "tapseac"; var near_ := float(j[8]) if j.size() > 8 else 3.4
	var c := cfg(sd, pitch); var side := _side(c, at - before, at - before + n * st, who, near_)
	root.size = Vector2i(W, H) * 2; root.msaa_3d = Viewport.MSAA_4X; SaveGame.data.settings.fps = false; var m := FbMatch.new(); var run := Auto.new(); m.run = run; root.add_child(m); m.setup(c, null); run.running = false; run.still = true; m.view.auto.set_process(false)
	m.input.device = "touch"; m.touch.visible = true; m.hud.tip = ""          # as on a phone, some seconds into the match
	while run.sim.tick < at - before - 90: run.tick()
	run.still = false; run.running = true
	var vp := SubViewport.new(); vp.size = Vector2i(C, C); vp.msaa_3d = Viewport.MSAA_4X; vp.world_3d = root.world_3d; root.add_child(vp); var cam := Camera3D.new(); cam.fov = 34; cam.far = 200; vp.add_child(cam); cam.current = true
	while run.sim.tick < at - before: await process_frame
	var wide: Array[Image] = []; var close: Array[Image] = []; var d := Vector3(sin(side), 0.16, cos(side)).normalized(); var k := 0
	while wide.size() < n:
		var q: Vector3 = m.view.anims[who].seen(0); var mid := Vector3(q.x, 0.85 + maxf(q.y - 1.1, 0.0), q.z); cam.look_at_from_position(mid + d * near_, mid); vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		await RenderingServer.frame_post_draw
		if k % st == 0:
			var im := root.get_texture().get_image(); im.convert(Image.FORMAT_RGB8); if im.get_width() != W: im.resize(W, H, Image.INTERPOLATE_LANCZOS)
			wide.append(im); var ic := vp.get_texture().get_image(); ic.convert(Image.FORMAT_RGB8); close.append(ic)
		k += 1; await process_frame
	_sheet(wide, 3, out + "/" + name_ + "_match.jpg"); _sheet(close, 4, out + "/" + name_ + "_close.jpg"); print(name_, " ticks ", at - before, " to ", run.sim.tick, "  ", run.sim.players[who].data.id); m.free(); vp.free(); Engine.time_scale = 1.0; await process_frame
static func _sheet(l: Array[Image], cols: int, f: String) -> void:
	var w := l[0].get_width(); var h := l[0].get_height(); var s := Image.create(w * cols + (cols - 1) * 4, (h + 4) * ceili(l.size() / float(cols)), false, Image.FORMAT_RGB8)
	for i in l.size(): s.blit_rect(l[i], Rect2i(0, 0, w, h), Vector2i(i % cols * (w + 4), i / cols * (h + 4)))
	s.save_jpg(f, 0.88)
