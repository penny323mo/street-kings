class_name Main
extends Node
## Application root: owns the current match, the overlay and the screens.
var world: Node3D
var run: MatchRunner
var view: MatchView
var stage: Stage
var hud: Hud
var touch: TouchControls
var input := PlayerInput.new()
var sound := Sound.new()
var layer := CanvasLayer.new()
var screens: Screens
var coach: Coach
var cfg := {}
var demo := true
var over_t := -1.0
var paused := false
static var inst: Main

func _ready() -> void:
	inst = self; process_mode = PROCESS_MODE_ALWAYS
	SaveGame.load_all()
	get_tree().auto_accept_quit = true; get_tree().quit_on_go_back = false
	add_child(sound); add_child(input); add_child(layer)
	hud = Hud.new(); hud.process_mode = PROCESS_MODE_PAUSABLE; layer.add_child(hud); hud.pause_pressed.connect(pause)
	touch = TouchControls.new(); touch.process_mode = PROCESS_MODE_PAUSABLE; layer.add_child(touch); touch.owner_input = input; input.touch = touch
	screens = Screens.new(); screens.main = self; layer.add_child(screens)
	apply_settings(); _demo(); screens.go("title")
	if SaveGame.status == "BACKUP": screens.toast("存檔有損壞，已由備份還原")
	elif SaveGame.status == "RESET": screens.toast("存檔無法讀取，已重新開始；原檔已保留")
	elif SaveGame.status == "FUTURE": screens.toast("存檔來自較新版本，今次不會儲存")

func apply_settings() -> void:
	var s: Dictionary = SaveGame.data.settings
	Sound.level("Music", s.music); Sound.level("SFX", s.sfx)
	touch.size_k = s.touch_size; touch.alpha = s.touch_alpha; touch.flip = s.flip; input.offset_ms = s.offset_ms
	hud.show_timing = s.timing; hud.fps_on = s.fps; hud.big_text = s.text
	if view: view.shake_scale = s.shake
	var q: int = s.quality; var vp := get_viewport()
	vp.scaling_3d_scale = [0.7, 0.85 if OS.has_feature("web") else 1.0, 1.0][q]; vp.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X][q]
	RenderingServer.directional_shadow_atlas_set_size([1024, 2048, 4096][q], true)

func _clear() -> void:
	if world: world.queue_free(); world = null
	run = null; view = null; coach = null; sound.run = null; hud.run = null; hud.pops.clear(); hud.tags.clear(); hud.timing = {}; hud.hint = ""; over_t = -1.0

func _build(home: Array, away: Array, levels: Array, seed_: int, opts: Dictionary, court: String) -> void:
	_clear()
	world = Node3D.new(); world.process_mode = PROCESS_MODE_PAUSABLE; add_child(world); move_child(world, 0)
	run = MatchRunner.new(); world.add_child(run); run.start(home.map(Roster.by_id), away.map(Roster.by_id), levels, seed_, opts)
	stage = Stage.new().build(court); world.add_child(stage); view = MatchView.new(); world.add_child(view); view.setup(run); view.shake_scale = SaveGame.data.settings.shake
	run.human_input = input.fill; run.happened.connect(_on)

func _demo() -> void:
	demo = true; cfg = {}
	var ids: Array = Roster.LIST.map(func(d: Dictionary) -> String: return d.id); ids.shuffle()
	_build(ids.slice(0, 3), ids.slice(3, 6), [3, 3, 3, 3, 3, 3], randi(), {"time": 600.0, "target": 0}, SaveGame.data.last.court)
	hud.visible = false; touch.visible = false; sound.play_music("menu"); sound.ambience(false)

## cfg: kind, home[ids] with the player first, away[ids], level, mate_level, time, target, court
func start_match(c: Dictionary) -> void:
	cfg = c; demo = false; resume()
	var levels := []
	for i in c.home.size(): levels.append(c.get("mate_level", c.level))
	for i in c.away.size(): levels.append(c.level)
	var opts := {"time": float(c.get("time", 180)), "target": c.get("target", 11), "human": 0, "practice": c.kind in ["practice", "tutorial"]}
	if c.has("first"): opts.first = c.first
	_build(c.home, c.away, levels, int(c.get("seed", randi())), opts, c.get("court", "macau"))
	sound.bind(run); sound.play_music("game"); sound.ambience(true)
	hud.bind(run, view); hud.visible = true; hud.training = c.kind in ["practice", "tutorial"]; hud.names = c.get("names", ["我方", "對手"])
	touch.visible = DisplayServer.is_touchscreen_available() or OS.has_feature("mobile")
	if c.kind == "tutorial": coach = Coach.new(); coach.setup(self); world.add_child(coach)
	screens.go("none")

func _on(e: Dictionary) -> void:
	match e.type:
		"GAME_OVER": stage.cheer(1.0); if not demo: over_t = 0.0
		"BASKET": stage.cheer(0.9 if e.get("kind", 0) == PlayerSim.Act.DUNK or e.pts >= 3 else 0.45)
		"BLOCK", "ANKLES": stage.cheer(0.6)

func _physics_process(_d: float) -> void:
	if run == null or demo: return
	var s := run.sim; var rx := s.players[0].right().x; input.side_hint = float(s.db.get("hand", 1)) * (1.0 if rx >= 0.0 else -1.0)
	touch.mode = "ball" if s.owner == 0 else ("loose" if s.owner < 0 and s.passing.is_empty() else ("mate" if s.owner >= 0 and s.players[s.owner].team == 0 or s.owner < 0 and s.offense == 0 else "def"))

func _process(dt: float) -> void:
	if demo and run and run.sim.phase == MatchSim.Phase.OVER: _demo()
	if not demo and input.device == "touch" and not touch.visible: touch.visible = true
	elif not demo and input.device != "touch" and touch.visible and not DisplayServer.is_touchscreen_available(): touch.visible = false
	if over_t >= 0.0 and not paused:
		over_t += dt
		if over_t > 3.2: over_t = -1.0; hud.visible = false; touch.visible = false; screens.go("results", Records.finish(cfg, run.sim))

func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("ui_cancel") or e is InputEventJoypadButton and e.pressed and e.button_index == JOY_BUTTON_START:
		if not demo and screens.current == "none": pause()
		elif screens.current == "pause": resume()
		else: screens.back()
		get_viewport().set_input_as_handled()
func _notification(w: int) -> void:
	if w == NOTIFICATION_APPLICATION_FOCUS_OUT or w == NOTIFICATION_APPLICATION_PAUSED or w == NOTIFICATION_WM_GO_BACK_REQUEST:
		if inst == self and not demo and screens.current == "none" and not OS.has_feature("no_autopause"): pause()

func pause() -> void:
	if demo or over_t >= 0.0 or paused: return
	paused = true; get_tree().paused = true; screens.go("pause")
func resume() -> void:
	paused = false; get_tree().paused = false; input.skill_q = 0; input.shoot_was = false; touch.held.clear(); touch.stick_id = -1; touch.stick_v = Vector2.ZERO
	if screens.current != "none": screens.go("none")
func to_menu() -> void:
	paused = false; get_tree().paused = false; _demo(); screens.go("menu")
