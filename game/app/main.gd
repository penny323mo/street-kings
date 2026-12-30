class_name Main
extends Node
## Application root: owns the current match, the overlay and the screens.
var world: Node3D
var run: MatchRunner
var view: MatchView
var stage: Stage
var fb: FbMatch                          # the football match on the screen, null in basketball (ADR-017)
var map: WorldMap                        # the map of Macau while it is on the screen (CR-050)
var street: Explore                          # while he walks about in the street of a place (docs/27)
var on_foot := ""                            # the place he walks in: matches lead back there
var hud: Hud
var touch: TouchControls
var input := PlayerInput.new()
var sound := Sound.new()
var layer := CanvasLayer.new()
var screens: Screens
var coach: Coach
var drill: BbDrill = null                   # skill training: an exercise instead of a match (CR-239)
var cfg := {}
var demo := true
var over_t := -1.0
var over_at := -1                          # the tick in which it ended
var tips: BbTips = null                    # what the buttons do, one at a time (CR-102)
var slow_t := 0.0                         # real seconds of slow motion left after the winning basket (CR-029 B3)
var paused := false
var show_list: Array = []                 # highlights still to play
var show_i := 0
var show_ret := "results"
var tape: Tape
var show_rec: Replay
var show_back: Variant
static var inst: Main
var versus: Versus                         # who against whom, before a match (CR-091)
var cap_told := false                      # the tip about the device's frame limit is shown once
var hide_cb: JavaScriptObject               # must stay referenced, or the page calls into nothing

func _ready() -> void:
	inst = self; process_mode = PROCESS_MODE_ALWAYS; WorldMap.walk = true
	if not InputMap.action_get_events("ui_accept").any(func(e: InputEvent) -> bool: return e is InputEventJoypadButton): var a_ := InputEventJoypadButton.new(); a_.button_index = JOY_BUTTON_A; a_.device = -1; InputMap.action_add_event("ui_accept", a_)          # the engine binds no controller button to "choose" (CR-232)
	SaveGame.load_all()
	get_tree().auto_accept_quit = true; get_tree().quit_on_go_back = false
	add_child(sound); add_child(input); add_child(layer)
	hud = Hud.new(); hud.process_mode = PROCESS_MODE_PAUSABLE; layer.add_child(hud); hud.pause_pressed.connect(pause)
	touch = TouchControls.new(); touch.process_mode = PROCESS_MODE_PAUSABLE; layer.add_child(touch); touch.owner_input = input; input.touch = touch; hud.touch = touch
	screens = FbScreens.new() if SportFlags.football() else LobbyScreens.new(); screens.main = self; layer.add_child(screens)
	if OS.is_debug_build(): var ov := AIOverlay.new(); ov.main = self; layer.add_child(ov)
	get_tree().root.size_changed.connect(apply_settings); apply_settings(); _demo(); screens.go("title")
	if OS.has_feature("web"):
		hide_cb = JavaScriptBridge.create_callback(_page_hidden); var page := JavaScriptBridge.get_interface("window"); if page: page.__onhide = hide_cb      # called by web_shell.html
	if SaveGame.status == "BACKUP": screens.toast(Tx.s("save.backup"))
	elif SaveGame.status == "RESET": screens.toast(Tx.s("save.reset"))
	elif SaveGame.status == "FUTURE": screens.toast(Tx.s("save.future"))

func apply_settings() -> void:
	var s: Dictionary = SaveGame.data.settings
	if Tx.set_lang(s.lang): hud.pops.clear(); hud.tags.clear(); screens.toast("")       # words already on the screen would stay in the other language
	hud.names = team_names(cfg)
	Sound.level("Music", s.music); Sound.level("SFX", s.sfx)
	touch.size_k = s.touch_size; touch.alpha = s.touch_alpha; touch.flip = s.flip; input.offset_ms = s.offset_ms; PlayerInput.load_binds(s.binds); input.assist = s.assist
	hud.show_timing = s.timing; hud.fps_on = s.fps; hud.big_text = s.text
	if view: view.shake_scale = s.shake; view.fx.on = s.fx; stage.party = s.fx
	var q: int = s.quality; var vp := get_viewport()
	vp.scaling_3d_scale = AutoQuality.scale_for(q + 2, DisplayServer.window_get_size().y); vp.msaa_3d = AutoQuality.msaa(q + 2)
	RenderingServer.directional_shadow_atlas_set_size(AutoQuality.atlas(q + 2), true)

func _clear() -> void:
	Engine.time_scale = 1.0; slow_t = 0.0
	if versus: versus.queue_free(); versus = null; get_tree().paused = false
	if world: Keep.world(world); world.process_mode = PROCESS_MODE_DISABLED; world.queue_free(); world = null          # stopped at once: it lives until the end of this frame, and what still happened in it would be told to a HUD without a match (CR-193)
	run = null; view = null; coach = null; drill = null; hud.drill = null; map = null; street = null; fb = null; studio = null; sound.run = null; tips = null; hud.tips = null; hud.run = null; hud.pops.clear(); hud.tags.clear(); hud.timing = {}; hud.hint = ""; over_t = -1.0; over_at = -1

func _build(home: Array, away: Array, levels: Array, seed_: int, opts: Dictionary, court: String) -> void:
	_clear()
	world = Node3D.new(); world.process_mode = PROCESS_MODE_PAUSABLE; add_child(world); move_child(world, 0)
	run = MatchRunner.new(); world.add_child(run)
	if show_rec: run.start_replay(show_rec, opts.from, opts.to)
	else: run.start(home, away, levels, seed_, opts)
	stage = Stage.new().build(court); world.add_child(stage); view = MatchView.new(); view.parties = not demo; world.add_child(view); view.setup(run); view.ball_skin(SaveGame.data.settings.ball); view.shake_scale = SaveGame.data.settings.shake; view.fx.on = SaveGame.data.settings.fx; stage.party = SaveGame.data.settings.fx
	view.fives.clap = func(_at: Vector3, side: int) -> void: sound.play("catch", 0.45 if side == 0 else 0.22, 1.7)          # on a line of its own: whatever follows on the line of a function belongs to it
	run.human_input = input.fill; run.happened.connect(_on)

## The map of Macau: the character walks from court to court and starts his matches there.
func open_map(who: String) -> void:
	if on_foot != "": open_street(on_foot, who); return
	if _wait(Packs.of_people([who]), Roster.title(who), open_map.bind(who)): return
	paused = false; get_tree().paused = false; _clear(); demo = false; show_rec = null; cfg = {}; hud.visible = false; touch.visible = false
	var W: Dictionary = SaveGame.data.world; W.me = who; SaveGame.data.last.me = who
	world = Node3D.new(); add_child(world); move_child(world, 0); map = WorldMap.new(); world.add_child(map); map.setup(who, Journey.of(W, who))
	map.play.connect(func(c: Dictionary) -> void: SaveGame.store(); sound.play("ui_ok", 0.6); start_match(c)); map.closed.connect(func() -> void: SaveGame.store(); to_menu())
	map.explore.connect(open_street); sound.play_music("menu"); sound.ambience(false); screens.go("none")
## Free roam: he walks through the street, takes a ball, talks, and starts his matches with those who wait there. A match leads back to the same spot.
func open_street(place: String, who: String) -> void:
	if _wait(Journey.folk(Journey.mend(SaveGame.data.world.by.get(who, {}), who), place) + Packs.of_street(place), Places.title(place), open_street.bind(place, who)): return
	paused = false; get_tree().paused = false; _clear(); demo = false; show_rec = null; cfg = {}; hud.visible = false; touch.visible = false; on_foot = place
	var W: Dictionary = SaveGame.data.world; W.me = who; SaveGame.data.last.me = who; world = Node3D.new(); add_child(world); move_child(world, 0); street = Explore.new(); world.add_child(street); street.setup(who, place, "", Journey.of(W, who))
	street.play.connect(func(c: Dictionary) -> void: SaveGame.store(); start_match(c)); street.map.connect(func() -> void: SaveGame.store(); on_foot = ""; open_map(who))
	sound.play_music("menu"); sound.ambience(true); screens.go("none")

## Behind the menu a match plays itself, in the sport that is chosen there. Football only when its pack has come and the pitch was on the screen before: the page may not stand still when somebody looks at the other sport.
func demo_sport() -> String: return "football" if SportFlags.football() and SaveGame.data.last.sport == "football" and Keep.pitch() and Packs.here(Packs.of_match({"sport": "football", "pitch": screens._pitch()})) else "basketball"
func _fb_demo(ids: Array) -> void:
	_clear(); world = Node3D.new(); world.process_mode = PROCESS_MODE_PAUSABLE; add_child(world); move_child(world, 0); fb = FbMatch.new(); world.add_child(fb)
	fb.setup({"sport": "football", "kind": "demo", "human": -1, "home": ids.slice(0, 3), "away": ids.slice(3, 6), "level": 3, "mate_level": 3, "pitch": screens._pitch()}, null); fb.over.connect(func(_r: Dictionary) -> void: _demo())
func _demo() -> void:
	demo = true; show_rec = null; cfg = {}
	var ids: Array = Roster.LIST.map(func(d: Dictionary) -> String: return d.id); ids.shuffle(); var foot := demo_sport() == "football"; ids = ids.filter(func(i: String) -> bool: return Packs.here(Packs.of_people([i], foot)))          # nobody waits for somebody behind the menu
	if foot: _fb_demo(ids)
	else: ids = ids.map(Roster.by_id); _build(ids.slice(0, 3), ids.slice(3, 6), [3, 3, 3, 3, 3, 3], randi(), RuleSet.opts(RuleSet.make("demo")), Packs.or_home(SaveGame.data.last.court))
	hud.visible = false; touch.visible = false; sound.play_music("menu"); sound.ambience(false)

## What a match or a street needs may still be on its way (CR-064): then it begins by itself when it has come.
func _wait(need: Array, title: String, then: Callable) -> bool:
	if Packs.here(need): return false
	screens.go("wait", {"need": need, "title": title, "then": then, "from": screens.current, "ctx": screens.ctx}); return true

## What is waited for: the place, or when that is here those who are still on their way (CR-225).
func _missing(c: Dictionary) -> String:
	if Packs.here(Packs.of_ground(c)): return Tx.s("gap").join((c.home + c.away).filter(Packs.later_one).map(Roster.title))
	return FbStage.title(c.get("pitch", "areia"), "en" if Tx.en() else "zh") if c.get("sport", "") == "football" else Tx.s("court." + c.get("court", "macau"))
## cfg: kind, home[ids] with the player first, away[ids], level, mate_level, rules (see RuleSet), court
func start_match(c: Dictionary) -> void:
	if _wait(Packs.of_match(c), _missing(c), start_match.bind(c)): return
	cfg = c; demo = false; show_rec = null; resume()          # a replay on the screen ends here
	if c.get("sport", "") == "football": _football(c); return
	var levels := []
	for i in c.home.size(): levels.append(c.get("mate_level", c.level))
	for i in c.away.size(): levels.append(c.level)
	var opts := RuleSet.opts(RuleSet.of(c)); opts.human = 0; if c.kind != "practice": opts.ease = HoopEase.of(int(c.level))          # a hand in defence at the easy levels (CR-234)
	if c.has("first"): opts.first = c.first
	opts.merge(c.get("start", {}), true)          # the score, and who has the ball, of a match that is taken over near its end (CR-084)
	var L: Dictionary = SaveGame.data.last; opts.tactic = [int(L.off), int(L.def)]; opts.chem = Career.team_chem(c.home)
	var cards: Array = c.get("run", {}).get("cards", []); var add: int = c.get("boost", 0)
	var home: Array = c.home.map(func(i: String) -> Dictionary: return Roster.by_id(i) if c.kind == "quick" and L.std else Career.rated(i, cards)); var away: Array = c.away.map(Roster.by_id)
	if add > 0: away = away.map(Career.boosted.bind(add))
	if c.has("style"): away = away.map(Career.styled.bind(c.style)); opts.foe = Career.STYLES[c.style].tactic.duplicate()          # CR-207
	if not c.kind in ["tutorial", "shootout", "train"]:          # skills (CR-141): one's own as they are chosen, the others with their first three, the easiest opponents with none
		home = home.map(func(x: Dictionary) -> Dictionary: var y := x.duplicate(); y["arts"] = SkillBook.give(x.id, c.kind == "quick" and L.std); return y)
		if c.level > 0: away = away.map(func(x: Dictionary) -> Dictionary: var y := x.duplicate(); y["arts"] = Arts.plain(x); return y)
	_build(home, away, levels, int(c.get("seed", randi())), opts, c.get("court", "macau"))
	if AutoQuality.capped() and not cap_told: cap_told = true; screens.toast(Tx.s("fps.tip", [roundi(AutoQuality.cap())]), 6.0)
	tape = Tape.new(); run.happened.connect(func(e: Dictionary) -> void: tape.note(e, run.sim)); input.me = run.sim.players[0]; input.sim = run.sim; input.drop(); input.reset_clock()
	for p in run.sim.players: Faces.of(p.data.id, p.team == 1)          # taken before the tip-off, not when somebody scores (CR-130)
	sound.bind(run); sound.play_music("game"); sound.ambience(true)
	hud.bind(run, view, c.kind == "train"); hud.visible = true; hud.training = c.kind in ["practice", "tutorial", "shootout"]; hud.names = team_names(c)
	touch.visible = DisplayServer.is_touchscreen_available() or OS.has_feature("mobile"); touch.solo = run.sim.n < 2; touch.court = run.sim.free; touch.bare = run.sim.contest != null; touch.lesson = c.kind == "tutorial"; touch.ask = {}
	if run.sim.contest: run.sim.contest.hold = not c.field.done(); hud.field = c.field
	hud.tip = Tx.s("practice.tip." + input.device) if run.sim.free else Tx.s("clu_g." + c.clutch) if c.kind == "clutch" else ""; hud.tip_t = 0.0
	if not hud.training and not run.sim.free:
		tips = BbTips.new(SaveGame.data.told); hud.tips = tips; if run.sim.n < 2: tips.skip = BbTips.ALONE
		if SaveGame.data.flags.guard: tips.did("guard")          # he found it before there was a book
		if hud.tip != "": tips.rest = 8.0
	if c.kind == "train":
		drill = BbDrill.new(); drill.endless = c.get("endless", false); drill.begin(run, c.drill, int(c.get("seed", randi()))); hud.follow(drill); hud.tip = Tx.s("tr_d." + c.drill); tips = BbTips.new({}); tips.list = tips.list.filter(func(x: Dictionary) -> bool: return x.id in drill.k.teach); hud.tips = tips; tips.rest = 5.0
	if c.kind == "tutorial": coach = Coach.new(); coach.setup(self); world.add_child(coach)
	screens.go("none"); _face(c, hud.names, Tx.s("court." + c.get("court", "macau")), Tx.s("first_to", [run.sim.target]) if run.sim.target > 0 else Tx.s("hud.timed"))

func _football(c: Dictionary) -> void:
	_clear(); hud.visible = false; touch.visible = false; world = Node3D.new(); world.process_mode = PROCESS_MODE_PAUSABLE; add_child(world); move_child(world, 0)
	fb = FbMatch.new(); world.add_child(fb); fb.setup(c, sound); fb.pause_pressed.connect(pause); fb.over.connect(func(res: Dictionary) -> void: screens.go("fb_results", res)); sound.play_music("football"); sound.ambience(true); screens.go("none")
	_face(c, fb.hud.names, FbStage.title(c.get("pitch", "areia"), "en" if Tx.en() else "zh"), FbText.s("first", [fb.hud.target]))

## Who against whom, for two seconds (CR-091). The match stands still behind it.
func _face(c: Dictionary, heads: Array, place: String, rule: String) -> void:
	if not Versus.wanted(c): return
	versus = Versus.open(self, c, heads, place, rule + Tx.s("gap") + Tx.s("level." + str(int(c.get("level", 0))))); layer.add_child(versus); get_tree().paused = true; world.visible = false          # drawn for the first time when the card is shut: that may take a while, and then it is the card that stands still
## The card opens: the match begins with its first tick.
func begin() -> void: versus = null; world.visible = true; get_tree().paused = paused; input.drop(); input.reset_clock(); touch.let_go(); if fb: fb.let_go()

static func team_names(c: Dictionary) -> Array:
	match c.get("kind", ""):
		"career": return [Tx.s("hud.us"), Tx.s("stage." + str(c.stage))]
		"world": return [Tx.s("hud.us"), Places.area(c.place)]
		"duel": return [Roster.title(c.home[0]), Roster.title(c.away[0])]
		"htc": return [Tx.s("hold.champ"), Tx.s("hold.team", [c.run.streak + 1])]
	return [Tx.s("hud.us"), Tx.s("hud.them")]

func _on(e: Dictionary) -> void:
	if tips != null: tips.heard(e)
	var side := Stage.whose(e, run.sim, run.human >= 0); stage.event(e, side); if side == 0 and stage.beat > 0.75 and e.type in ["BASKET", "BLOCK", "ANKLES", "GAME_OVER"]: view.fx.flashes(stage.spots, 12)
	if e.type == "GAME_OVER" and not demo: over_t = 0.0; over_at = run.sim.tick; sound.ending(run.sim.winner == 0)
	elif e.type == "SHOOTOUT" and not demo: over_t = 1.0          # nothing to look at but the number
	if not demo and Replay.decisive(e, run.sim): slow_t = 0.9; Engine.time_scale = 0.35; view.orbit_in = 0.4

func _physics_process(_d: float) -> void:
	if run == null or demo: return
	var s := run.sim; if drill == null and not s.practice and (maxi(s.score[0], s.score[1]) * 2 >= s.target or s.clock < 60.0): run.rec.follow(3, (s.tick if over_at < 0 else over_at) - 140)          # ready for the replay of the last basket. When the match is over the copy waits there: past the place where the replay begins it would be of no use, and the whole match would be worked out again while the picture stands still (CR-160)
	var rx := s.players[0].right().x; input.has_ball = s.owner == 0; input.coming = s.coming(0); input.side_hint = float(s.db.get("hand", 1)) * (1.0 if rx >= 0.0 else -1.0)
	var me := s.players[0]; input.ball_dir = me.right() * float(s.db.get("hand", 1)); touch.energy = me.energy / Ult.FULL; touch.ult_left = me.ult / float(Ult.TICKS[Ult.kind(me)]); touch.ult_side = "any" if s.practice else Ult.side(me)
	touch.euro = s.owner == 0 and me.act in [PlayerSim.Act.LAYUP, PlayerSim.Act.DUNK] and not me.air and not me.info.has("euro")
	view.thumb = 0.0 if not touch.visible else (-1.0 if touch.flip else 1.0); view.fx.thumbs = touch.taken if touch.visible else Callable()
	hud.ult_key = "" if touch.visible else (OS.get_keycode_string(PlayerInput.binds.ult[0]) if input.device != "pad" else "↑"); run.held = input.reset_clock
	touch.finish = "shot"; touch.quiet = not hud.cut.is_empty()
	if s.owner == 0: touch.finish = ("clutch" if me.air and not me.info.has("ct") else ("dunk" if me.act == PlayerSim.Act.DUNK else "layup")) if me.act in [PlayerSim.Act.LAYUP, PlayerSim.Act.DUNK] else ("shot" if me.act == PlayerSim.Act.SHOT and not me.info.get("wait", false) or not s.cleared else Moves.finish_kind(s, me, 0.12))
	if s.owner == 0 and touch.finish == "shot" and Moves.step_shot(s, me): touch.finish = "step"
	var up := Moves.oop_man(s, me) if s.owner == 0 and s.cleared and not me.busy() else -1; var aim := me.intent.move; touch.oop = up >= 0 and (aim.length() < 0.3 or Moves.pick_receiver(s, me, aim) == up)
	touch.put = me.act == PlayerSim.Act.REBOUND and me.air and s.owner < 0 and s.offense == me.team and s.cleared and me.pos.length() < 1.6
	input.pick = run.picking(); touch.pick = input.pick
	touch.arts = Arts.now(s, me); touch.carry = me.data.arts.keys().map(func(a: String) -> Array: return [a, Arts.rested(s, me, a)]) if me.data.has("arts") else []; hud.arts = touch.arts; hud.carry = touch.carry
	touch.mode = role(s); touch.look.best = Advice.best(s, me, touch)
	if touch.lesson and coach != null: touch.ask = coach.ask() if coach.is_processing() else {}; touch.look.best = touch.asked()
	input.man = s.players[run.ai.minds[0].man] if touch.mode == "def" and s.phase == MatchSim.Phase.LIVE and not run.ai.minds.is_empty() else null; input.on_ball = input.man != null and s.owner == input.man.id
	input.land = run.ai.land
	if tips != null: _teach(_d / maxf(Engine.time_scale, 0.05))
func _teach(dt: float) -> void:
	var s := run.sim; var me := s.players[0]; var b: String = touch.look.best; hud.device = "touch" if touch.visible else input.device; tips.held(me.intent, touch.mode, input.sliding)
	if touch.mode == "ball" and s.cleared:
		if Ult.ready(s, me) and not tips.knows("ult"): b = "ult"
		elif b == "": b = "free"
	if touch.mode == "def" and Ult.ready(s, me) and not tips.knows("ult_def"): b = "ult"
	if not touch.arts.is_empty() and not tips.knows("art"): b = "art"
	tips.step(dt, touch.mode, b, s.phase == MatchSim.Phase.LIVE and not touch.quiet and not UltNow.on(s, me) and UltNow.foe(s, me) == null)
	touch.ask = tips.point(touch.mode, touch.look.best, touch.finish, Moves.ideal(me) / 60.0) if s.phase == MatchSim.Phase.LIVE and not touch.quiet and me.act == PlayerSim.Act.NONE else {}          # and on the button how it is done (CR-217)
## What the buttons are for. A ball in the air is a pass only while it is one: the memory of the last pass (MatchSim.passing) outlives the catch and took the JUMP button away after a catch and shoot (CR-025).
## Between two plays they say what comes next, whoever picks the ball up (CR-111).
static func role(s: MatchSim) -> String:
	if s.phase in [MatchSim.Phase.DEAD, MatchSim.Phase.CHECK] and not s.practice and s.contest == null:
		var next := s.next_offense if s.phase == MatchSim.Phase.DEAD else s.offense; return "def" if next != 0 else ("ball" if s.handler(0).id == 0 else "mate")
	if s.coming(0): return "coming"
	return "ball" if s.owner == 0 else ("loose" if s.owner < 0 and s.bstate != MatchSim.B.PASS else ("mate" if s.owner >= 0 and s.players[s.owner].team == 0 or s.owner < 0 and s.offense == 0 else "def"))

func _process(dt: float) -> void:
	if SaveGame.failed: SaveGame.failed = false; screens.toast(Tx.s("save.failed"), 7.0, Kit.RED)
	if show_rec: _show_tick(); return
	if slow_t > 0.0: slow_t -= dt / Engine.time_scale; if slow_t <= 0.0: Engine.time_scale = 1.0
	if fb or map or street: return                                 # football has its own overlay, buttons and end
	if demo and run and run.sim.phase == MatchSim.Phase.OVER: _demo()
	if not demo and input.device == "touch" and not touch.visible and screens.current == "none": touch.visible = true          # not behind the table of results
	elif not demo and input.device != "touch" and touch.visible and not DisplayServer.is_touchscreen_available(): touch.visible = false
	if run and not demo and touch.visible and not paused: touch.see(view.cam, view.chars, dt)
	if run and view: touch.modulate.a = 0.0 if view.party else 1.0          # nothing to press while the winners are in the picture (CR-132)
	if run and run.sim.contest and run.sim.contest.hold and cfg.has("field"): cfg.field.work(5.0 if run.sim.contest.t < Shootout.WAIT - 60 else 9.0); run.sim.contest.hold = not cfg.field.done()          # the others are not ready yet
	if drill != null and drill.over and not paused and screens.current == "none":
		var n := drill.score; var id: String = drill.k.id; hud.visible = false; touch.visible = false; run.running = false; screens.go("train_done", {"cfg": cfg, "n": n, "drill": BbDrill.settle(id, n, cfg.home[0])}); return
	if over_t >= 0.0 and not paused:
		over_t += dt
		if over_t > 3.2 and run.sim.contest: over_t = -1.0; hud.visible = false; touch.visible = false; screens.go("shoot_end", Records.shootout(cfg, run.sim))
		elif over_t > 3.2: over_t = -1.0; hud.visible = false; touch.visible = false; var res := Records.finish(cfg, run.sim, run.rec); res["tape"] = tape.findings(); _after(res)

## The result is saved by now. A match my side won with its last basket shows that basket once more (CR-029 B3).
func _after(res: Dictionary) -> void:
	var last: Array = run.rec.marks.filter(func(m: Dictionary) -> bool: return m.win)
	if res.won and not last.is_empty(): play_highlights(run.rec, res, cfg.get("court", "macau"), [last[-1]])
	else: screens.go("results", res)
func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("ui_cancel") or e is InputEventJoypadButton and e.pressed and (e.button_index == JOY_BUTTON_START or e.button_index == JOY_BUTTON_B and screens.current != "none"):          # B leads back from a page; in a match it is the skill button
		if not demo and screens.current == "none": pause()
		elif screens.current == "pause": resume()
		else: screens.back()
		get_viewport().set_input_as_handled()
func _notification(w: int) -> void:
	if w in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_WINDOW_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_GO_BACK_REQUEST]: _page_hidden([])
## Phone calls, another window, another browser tab: the match waits. The argument is what a page callback passes.
func _page_hidden(_a: Array) -> void:
	if inst == self and screens and not demo and map == null and street == null and screens.current == "none" and not OS.has_feature("no_autopause"): pause()

func pause() -> void:
	if demo or map or street or over_t >= 0.0 or paused: return
	if versus:
		versus.queue_free(); versus = null; world.visible = true          # nothing of the match has been drawn yet: once now, or there is an empty floor behind the pause
		if fb: fb.view.first_picture()
		elif view: view.first_picture()
	paused = true; get_tree().paused = true; screens.go("pause")
func resume() -> void:
	paused = false; get_tree().paused = false; input.drop(); input.reset_clock(); touch.let_go(); if fb: fb.let_go()
	if screens.current != "none": screens.go("none")
## From the pause menu. A hold-the-court run does not survive either way out.
func restart() -> void:
	var c := cfg
	if Records.forfeit(c): c = Career.run_match(Career.again(c.run))
	start_match(c)
func leave() -> void:
	if cfg.get("kind", "") == "world": open_map(cfg.home[0]); return
	Records.forfeit(cfg); to_menu()
func set_tactic() -> void:
	if run and not demo and not show_rec: var L: Dictionary = SaveGame.data.last; run.set_tactic([int(L.off), int(L.def)])

# ---------------------------------------------------------------- highlights
func play_highlights(rec: Replay, back_to: Variant, court: String, list := [], ret := "results") -> void:
	show_ret = ret; show_list = rec.best() if list.is_empty() else list; show_i = -1; show_back = back_to; show_rec = rec; cfg = {"court": court}
	if show_list.is_empty(): show_rec = null; return
	sound.play_music("game"); _next_clip()
func _next_clip() -> void:
	show_i += 1
	if show_i >= show_list.size(): end_highlights(); return
	var m: Dictionary = show_list[show_i]; demo = true; hud.visible = false; touch.visible = false
	_build(show_rec.setup.home, show_rec.setup.away, [], 0, {"from": maxi(0, m.tick - 135), "to": m.tick + 62}, cfg.court); view.cine = m.merged({"side": show_rec.best_side(m)}); sound.bind(run); var ids: Array = show_rec.setup.home + show_rec.setup.away; CharModel.dress_teams(view.chars, run.sim.players, 0)          # who was grey in the match is grey here
	screens.go("clip", {"i": show_i, "n": show_list.size(), "t": Replay.title(m), "id": ids[m.who].id, "name": Roster.title(ids[m.who].id), "team": int(m.who >= show_rec.setup.home.size()), "score": m.get("score", []), "win": m.get("win", false)})
func _show_tick() -> void:
	var m: Dictionary = show_list[show_i]; Engine.time_scale = 0.4 if absi(run.sim.tick - m.tick + 6) < 13 else 1.0
	if not run.running: _next_clip()
func end_highlights() -> void:
	Engine.time_scale = 1.0; show_rec = null; _demo(); screens.go(show_ret, show_back)
# ---------------------------------------------------------------- the photo of one's own side (CR-136)
var studio: Studio
var aside: Array = []                       # what of the match is hidden while the picture is taken
## r: what the page of the results has shown. The court of the match serves if it still stands; behind a replay stands another one, then it is built again.
func open_photo(r: Dictionary) -> void:
	var c: Dictionary = r.cfg; var foot: bool = c.get("sport", "") == "football"; var v: Node3D = fb.view if fb else view; var stands := not demo and v != null; aside = []
	if stands:
		v.set_process(false); aside = v.get_children().filter(func(n: Node) -> bool: return n is Node3D and n.visible and not n is Hoop)
		for n: Node3D in aside: n.visible = false
	else: _clear(); world = Node3D.new(); add_child(world); move_child(world, 0)
	demo = false; hud.visible = false; touch.visible = false; studio = Studio.new(); world.add_child(studio); studio.setup(Studio.crew(r), foot, c.get("pitch", "areia") if foot else c.get("court", "macau"), SaveGame.data.settings.ball, stands); screens.go("photo", r)
func close_photo(r: Dictionary) -> void:
	var v: Node3D = fb.view if fb else view
	if v != null:
		studio.queue_free(); studio = null; v.set_process(true); v.cam.current = true
		for n: Variant in aside: if is_instance_valid(n): n.visible = true          # a spark may be gone by now
	else: _demo()
	aside = []; screens.go("fb_results" if r.cfg.get("sport", "") == "football" else "results", r)
func to_menu() -> void:
	on_foot = ""; paused = false; get_tree().paused = false; _demo(); screens.go("menu")
