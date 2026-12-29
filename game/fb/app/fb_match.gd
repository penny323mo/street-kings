class_name FbMatch
extends Node3D
## One football match on the screen: simulation, pitch, picture, overlay, buttons and sounds. The shell (Main) builds it, pauses it with the tree and gets the result.
signal over(res: Dictionary)
signal pause_pressed
var cfg := {}
var run := FbRunner.new()
var stage := FbStage.new()
var view := FbView.new()
var hud := FbHud.new()
var touch := FbTouch.new()
var input := FbInput.new()
var sound: Sound
var over_t := -1.0
var slow := 0.0
var bare := false                           # the replay of a goal and the cheer have the screen to themselves (CR-060)
var demo := false                           # behind the menu: a match that plays itself, without overlay, buttons and sound
var drill: FbDrill = null                   # skill training: an exercise instead of a match (CR-062)
var tips: FbTips = null                     # what the buttons do, one at a time (CR-097)

## c: sport football, home and away [ids] with the player first, level, mate_level, pitch, time (s), target, seed
func setup(c: Dictionary, snd: Sound) -> void:
	cfg = c; sound = snd; var lv := []; var S: Dictionary = SaveGame.data.settings
	for i: String in c.home: lv.append(int(c.get("mate_level", c.level)))
	for i: String in c.away: lv.append(int(c.level))
	var o := {"human": int(c.get("human", 0)), "time": float(c.get("time", 180.0)), "target": int(c.get("target", 5)), "free": c.get("kind", "") == "drill"}; o.merge(c.get("start", {}))          # a match taken over half way (CR-083)
	if o.human >= 0 and c.get("kind", "") != "demo": o["ease"] = FbEase.of(int(c.level))          # a hand for the person at the easy levels (CR-228)
	add_child(run); run.start(_with(c, 0), _with(c, 1), lv, int(c.get("seed", randi())), o)
	stage.build(c.get("pitch", "areia")); add_child(stage); stage.party = S.fx; add_child(view); view.parties = not c.get("kind", "") in ["demo", "drill"]; view.setup(run); _cheers(); view.shake_scale = S.shake; view.fx.on = S.fx; view.moments.heard = _hear
	var layer := CanvasLayer.new(); layer.layer = 0; add_child(layer); layer.add_child(hud); layer.add_child(touch); add_child(input)
	hud.touch = touch; hud.bind(run, view); hud.names = [FbText.s("us"), FbText.s("them")]; hud.target = int(c.get("target", 5)); hud.pause_pressed.connect(func() -> void: pause_pressed.emit())
	for p in run.sim.players: Faces.of(p.data.id, p.team == 1)          # taken before the kick-off, not when somebody scores (CR-130)
	touch.size_k = S.touch_size; touch.alpha = S.touch_alpha; touch.flip = S.flip; hud.fps_on = S.fps; touch.visible = DisplayServer.is_touchscreen_available() or OS.has_feature("mobile")
	input.touch = touch; input.sim = run.sim; input.me = maxi(run.human, 0); run.human_input = input.fill; run.happened.connect(_on)
	run.held = func() -> void: input.q.clear()
	if c.get("kind", "") == "demo": demo = true; hud.visible = false; touch.visible = false; input.set_process_input(false); input.set_process_unhandled_input(false)
	var last := Skip.new(); last.m = self; add_child(last); view.wants_slow.connect(func(s: float) -> void: slow = maxf(slow, s))
	if c.has("called"): hud.names = [FbText.s("us"), FbText.s("ca." + c.called)] if c.kind == "crew" else hud.names
	if c.get("kind", "") == "duel": hud.names = [Roster.title(c.home[0]), Roster.title(c.away[0])]
	if c.get("kind", "") == "hold": hud.names = [Tx.s("hold.champ"), Tx.s("hold.team", [int(c.run.streak) + 1])]
	if c.has("called"): hud.tip = FbText.s("ca_t." + c.called)          # what is to be done stands there when it begins
	if not demo and run.human >= 0 and c.get("kind", "") != "drill":
		tips = FbTips.new(FbCareer.d().get_or_add("told", {})); hud.tips = tips
		run.human_input = func(it: FbIntent) -> void: input.fill(it); tips.held(it, FbInput.role(run.sim, run.human), run.sim.players[run.human].charge)
		if c.has("called"): tips.rest = 8.0
	if c.get("kind", "") == "drill":
		input.drill = c.drill; drill = FbDrill.new(); drill.begin(run, c.drill, int(c.get("seed", randi()))); hud.follow(drill); hud.tip = FbText.s("dr_d." + c.drill)
		if run.human >= 0 and FbDrill.fresh(c.drill):          # a book of its own: what he was told in a match counts for nothing here
			tips = FbTips.new({}); tips.list = tips.list.filter(func(x: Dictionary) -> bool: return x.id in FbDrill.TEACH[c.drill]); tips.gap = 0.5; tips.rest = 0.4; hud.tips = tips; run.waiting = true
			run.human_input = func(it: FbIntent) -> void: input.fill(it); tips.held(it, FbInput.role(run.sim, run.human), run.sim.players[run.human].charge)

func _on(e: Dictionary) -> void:
	var side := Stage.whose(e, run.sim, run.human >= 0); stage.event(e, side); _hear(e, side == 1); if tips != null: tips.heard(e, run.human)
	if e.type == "GAME_OVER": over_t = 0.0; if not demo and cfg.get("kind", "") != "drill" and sound != null: sound.ending(run.sim.winner == 0, 0.9 if run.sim.over_reason != "goals" and run.sim.over_reason != "golden" else 0.5)
	if e.type == "GOAL": slow = 0.55
## A tap, a key or a button ends the replay; it is not a kick as well. This node is the last one, so it hears of it before the buttons do. Pause works all the time.
class Skip extends Node:
	var m: FbMatch
	func _input(e: InputEvent) -> void: m.tap(e)
func tap(e: InputEvent) -> void:
	if demo or not bare or get_tree().paused or e.is_action("ui_cancel") or e is InputEventJoypadButton and e.button_index == JOY_BUTTON_START or e.is_echo() or not e.is_pressed(): return
	if (e is InputEventScreenTouch or e is InputEventMouseButton or e is InputEventKey or e is InputEventJoypadButton) and view.skip(): get_viewport().set_input_as_handled()
func let_go() -> void: input.drop()

func _process(dt: float) -> void:
	stage.ball_at(view.ball_at, run.sim.ball.vel)
	if demo: pass
	elif input.device == "touch" and not touch.visible: touch.visible = true
	elif input.device != "touch" and touch.visible and not DisplayServer.is_touchscreen_available(): touch.visible = false
	if bare != (view.moments.away() or view.party != null):
		bare = not bare; hud.bare = bare; if view.party: hud.pops.clear()          # with the cut "time" has been said
		touch.modulate.a = 0.0 if bare else 1.0; input.q.clear()          # a thumb that rests on the stick stays there
	view.thumb = 0.0 if not touch.visible else (-1.0 if touch.flip else 1.0); view.fx.thumbs = touch.taken if touch.visible else Callable()
	view.cam.strip = Vector2(hud.lesson.position.x, hud.lesson.end.x) / maxf(hud.size.x, 1.0) * 2.0 - Vector2.ONE if hud.lesson.size.x > 0.0 and (not hud.said.is_empty() or tips != null and not tips.now.is_empty()) else Vector2.ZERO
	if run.human >= 0:
		var p := run.sim.players[run.human]; touch.idle = drill != null and FbDrill.idle(drill.k.id, p.data.fb.ult); touch.passes = run.ai.only_passes; touch.only = FbDead.offers(run.sim, p); if not touch.idle: _bar(p.energy)
		touch.ult_side = FbUlt.side(p); touch.energy = p.energy / 100.0; touch.ult_left = 1.0 if p.ult > 0 else 0.0; touch.charge = p.charge; touch.arts = FbArts.now(run.sim, p); touch.carry = p.data.arts.keys().map(func(a: String) -> Array: return [a, FbArts.rested(run.sim, p, a)]) if p.data.has("arts") else []; hud.arts = touch.arts; hud.carry = touch.carry; touch.see(view.cam, view.chars, view.ball_at, dt)
	input.passes = run.ai.only_passes; if tips != null: _teach(dt)
	if sound != null and not demo: sound.tense = run.sim.golden or run.sim.clock < 20.0 and absi(run.sim.score[0] - run.sim.score[1]) <= 1 or run.sim.score.max() == run.sim.target - 1
	if slow > 0.0: slow -= dt / maxf(Engine.time_scale, 0.05); Engine.time_scale = 0.35 if slow > 0.0 else 1.0
	if drill != null and drill.over and over_t < 0.0 and hud.visible: over_t = 3.2
	if over_t >= 0.0: over_t += dt; if over_t > 4.0: over_t = -1.0; hud.visible = false; touch.visible = false; over.emit({} if demo else result())
func _exit_tree() -> void: Engine.time_scale = 1.0
func _teach(dt: float) -> void:
	var s := run.sim; var p := s.players[run.human]; var role := FbInput.role(s, p.id); hud.device = "touch" if touch.visible else input.device;
	tips.step(dt / maxf(Engine.time_scale, 0.05), role, "art" if not touch.arts.is_empty() and not tips.knows("art" if role != "def" else "art_def") else FbInput.best(s, p.id, input.passes) if drill == null else FbDrill.best(drill.k.id, s, p.id, input.passes), s.live() and not bare and hud.said.is_empty() and FbNow.mine(s, p, input.passes) == "" and FbNow.foe(s, p) == null)          # while a signature move runs that is what is said (CR-127)

	touch.ask = _ask(p) if not tips.now.is_empty() and tips.good <= 0.0 and tips.now.role == role and tips.now.id in SHOWN and s.live() and s.dead.is_empty() and not bare else {}          # in a match as well, for as long as the lesson is there (CR-217)
	if drill != null:
		if touch.ask.is_empty() and drill.k.id == "attack" and not tips.knows("shoot") and s.live() and s.owner == p.id and FbInput.best(s, p.id) == "": touch.ask = {"to": (FbPitch.goal(p.team) - p.pos).normalized()}          # nobody near and too far to shoot: on with the ball
		elif touch.ask.is_empty() and drill.k.id == "defend" and not tips.knows("tackle") and s.live() and role == "def" and s.owner >= 0: touch.ask = {"to": (_spot(p, 0.8) - p.pos).normalized()}          # he can stay in front of him: now closer
## What the thumbs do for the lesson on the screen (CR-216). The others are sweeps of the thumb, which a ring cannot show.
const SHOWN := ["shoot", "pass", "skill", "tackle", "jockey", "call"]
func _ask(p: FbPlayer) -> Dictionary:
	var id: String = tips.now.id; var r := {"b": tips.now.b, "how": {"shoot": "hold", "jockey": "keep"}.get(id, "tap"), "sec": 0.75 * FbKick.FULL / 60.0}
	if id == "pass":
		var far := -INF          # to the mate with the most room
		for q in run.sim.players: if q.team == p.team and q.id != p.id and q.out <= 0: var o := run.sim.nearest(q, 1 - p.team); var room := o.pos.distance_to(q.pos) if o != null else 99.0; if room > far: far = room; r["to"] = (q.pos - p.pos).normalized()
	if id == "jockey":
		var spot := _spot(p, 1.5); if p.pos.distance_to(spot) > 0.5: r["to"] = (spot - p.pos).normalized()
	return r
## Between the ball and the goal, that far from the ball.
func _spot(p: FbPlayer, off: float) -> Vector2: var b := run.sim.ball.flat(); return b + (FbPitch.goal(1 - p.team) - b).normalized() * off

## My side cheers as I have chosen for them, the others as they always do (CR-131).
## Who plays, and the skills he takes along (CR-142): one's own as they are chosen, the others with their first three, the easiest opponents with none. An exercise asks for something else.
static func _with(c: Dictionary, side: int) -> Array:
	return (c.home if side == 0 else c.away).map(func(id: String) -> Dictionary:
		var x: Dictionary = (FbCareer.rated(id) if side == 0 else FbHold.foe(id, c) if c.get("kind", "") == "hold" else Roster.by_id(id)).duplicate(); if side == 0 and c.has("run"): FbHold.helped(x, c.run.cards)
		if c.get("kind", "") != "drill" and (side == 0 or int(c.level) > 0): x["arts"] = SkillBook.give(id, false, true) if side == 0 else FbArts.plain(x)
		return x)
func _cheers() -> void:
	if run.human < 0: return
	for p in run.sim.players: if p.team == 0: view.anims[p.id].style = Cheers.of(p.data.id)
func result() -> Dictionary:
	var aim := FbGoals.next(); var s := run.sim; var r := {"cfg": cfg, "lines": [], "score": s.score.duplicate(), "won": s.winner == 0, "mvp": s.mvp, "kept": s.kept.duplicate(), "gold": s.over_reason == "golden", "ids": [], "teams": [], "stats": []}
	for p in s.players: r.ids.append(p.data.id); r.teams.append(p.team); r.stats.append(p.stats.duplicate())
	if drill != null: r.won = true; r["drill"] = FbDrill.settle(cfg.drill, drill.score, cfg.home[0]); r["n"] = drill.score; SaveGame.store(); return r
	if cfg.get("kind", "") == "world": r["world"] = Journey.settle(Journey.of(SaveGame.data.world, cfg.home[0]), cfg, r.won, absi(s.score[0] - s.score[1]) * 2); r.lines = Career.world_lines(cfg, r.world); SaveGame.store()
	if run.human == 0: var had := int(FbCareer.sheet(cfg.home[0]).earned); var end_ := FinaleView.open(true); r.lines += FbCareer.settle(cfg, r); r["finale"] = not end_ and FinaleView.open(true); r.lines += SkillBook.note(cfg.home[0], s.players[0].used, had, true); SaveGame.store()          # a match that plays itself brings nothing
	r["goal"] = Goals.moved(aim, FbGoals.next()); return r

## The bar of his signature move is full: said once (CR-128).
var _full := false
func _bar(e: float) -> void:
	if e >= 100.0 and not _full and sound != null: sound.play("full", 0.7)
	_full = e >= 100.0
## The ball, the boards, the posts and the net have sounds of their own (CR-180, tools/pipeline/fb_audio.py); crowd, whistle and wire are those of basketball.
func _hear(e: Dictionary, foe := false) -> void:
	if sound == null: return
	var v := float(e.get("v", 3.0))
	match e.type as String:
		"TOUCH": sound.play("fb_kick", 0.20, randf_range(0.86, 0.98))
		"PASS": sound.play("fb_kick", 0.80, randf_range(0.95, 1.05)); sound.play("whoosh", 0.12, 1.2)
		"SHOT": var k := float(e.get("power", 0.6)); sound.play("fb_strike", 0.55 + 0.45 * k, 1.12 - 0.14 * k); sound.play("whoosh", 0.12 + 0.25 * k, 0.9)
		"TRAP": sound.play("fb_kick", 0.34, randf_range(0.76, 0.84))
		"ULT": sound.ult(String(e.kind)); sound.play("ooh", 0.45)
		"ART": sound.play("boom", 0.40, 1.55); sound.play("whoosh", 0.6, 0.85); if run.sim.players[e.id].team == 0: sound.play("perfect", 0.34, 1.25)          # a skill goes off (CR-142)
		"BOUNCE": sound.play("fb_bounce", clampf(v / 9.0, 0.0, 0.65), randf_range(0.95, 1.05))
		"WALL": if v > 1.5: sound.play("fence" if e.get("wire", false) else "fb_wall", clampf(v / 16.0, 0.08, 0.8) if e.get("wire", false) else clampf(v / 13.0, 0.10, 0.95), randf_range(0.90, 1.0))
		"POST", "BAR": sound.play("fb_post", 0.85, 1.0 if e.type == "POST" else 0.86); sound.play("ooh", 0.8)
		"NET": sound.play("fb_net", clampf(v / 10.0, 0.3, 1.0), randf_range(0.95, 1.05))
		"GOAL": sound.play("boom", 0.7, 0.8); sound.joy(1.0, foe); if not foe: sound.play("ooh", 0.5)
		"NUTMEG", "BEAT": sound.play("ooh", 0.7)
		"FOOLED": sound.play("fb_slide", 0.42, randf_range(1.20, 1.32)); if e.by == run.human: sound.play("ooh", 0.45)          # his shoes slip (CR-229)
		"BLOCK": sound.play("fb_kick", 0.75, 0.76); sound.play("ooh", 0.35)
		"STEAL", "INTERCEPT": sound.play("fb_kick", 0.50, 1.12)
		"SLIDE": sound.play("fb_slide", 0.55, randf_range(0.92, 1.08))
		"MISS_KICK": sound.play("whoosh", 0.40, 1.1)
		"FOUL", "KICKOFF", "TIME_UP", "NO_GOAL": sound.play("whistle", 0.45)
		"SET": if e.k == "pen": sound.play("whistle", 0.35, 1.12)          # now he may (CR-223)
		"PEN_MISS": sound.play("ooh", 0.7)
		"GAME_OVER": sound.play("buzzer", 0.4); sound.joy(1.0, foe, 0.92)
