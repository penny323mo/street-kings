class_name AutoQuality
extends Node
## Steps the picture down when frames keep arriving late and back up only with great care (REQ-PERF-004, docs/12 §5).
## Changes nothing but the picture: 3D resolution, anti-aliasing, shadow map, outlines, sun shadow. The simulation is never read or written.
## Player switch: SaveGame.data.settings.auto_quality (missing = on). settings.quality is the ceiling that is never exceeded.
const LINES := [420.0, 480.0, 560.0, 1080.0, 4000.0]      # rendered lines per rung; 2, 3 and 4 are the player's 省電, 標準 and 精細 and must equal Main.apply_settings
const WEB_LINES := 800.0                                  # 標準 in a browser
const MSAA := [Viewport.MSAA_DISABLED, Viewport.MSAA_DISABLED, Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X]
const ATLAS := [1024, 1024, 1024, 2048, 4096]
const WINDOW := 5.0                                       # seconds of frames behind every decision
const LATE := 1.25                                        # over budget: the slowest twentieth of the frames takes this much longer than the target
const SETTLE := 1.5                                       # seconds ignored after a change or a fresh match, while shaders and buffers are made
const WAIT := 60.0                                        # good seconds before one step up is tried; doubled each time that fails
const WAIT_MAX := 960.0

static var rung := 4                                      # what is shown now; kept from match to match
static var top := 4                                       # the player's choice as a rung
static var wait := WAIT
static var given_up := false                              # lowering the picture did not help, so it was put back
static var good := 0.0
static var trial := 0.0                                   # > 0: seconds left in which a step up is on probation
static var first_p95 := 0.0                               # frame time before the first step down
var budget := 1.0 / 60.0
var span := 0.0
var settle := SETTLE
var frames: PackedFloat32Array = []
var held := false                                         # the previous frame was a long gap as well
var last_us := 0
var chars: Array[CharModel] = []

## Is the player letting the game adjust the picture?
static func enabled() -> bool: return SaveGame.data.get("settings", {}).get("auto_quality", true)
static func enable(on: bool) -> void: SaveGame.data.settings["auto_quality"] = on
## For a settings or debug line: shown and chosen rung (0..4), and whether the game has lowered the picture.
static func state() -> Dictionary: return {"on": enabled(), "rung": rung, "top": top, "lowered": rung < top, "given_up": given_up}
static func reset(ceiling: int) -> void: top = ceiling; rung = ceiling; wait = WAIT; good = 0.0; trial = 0.0; first_p95 = 0.0; given_up = false
static func lines(r: int) -> float: return WEB_LINES if r == 3 and OS.has_feature("web") else LINES[r]
## A phone shows three pixels for every point; more than two samples of each, or a shadow map of 16 million texels, only heats it. The page also limits the canvas itself (MAX_PIXELS in web_shell.html).
static func msaa(r: int) -> Viewport.MSAA: return Viewport.MSAA_2X if r == 4 and OS.has_feature("web") else MSAA[r]
static func atlas(r: int) -> int: return 2048 if r == 4 and OS.has_feature("web") else ATLAS[r]
static func scale_for(r: int, height: float) -> float: return clampf(lines(r) / maxf(height, 1.0), 0.35, 1.0)

## What the page measured before the game started: the browser's own limit of frames a second (0 = unknown or not a page) and the work in one frame in ms.
static var page_hz := -1.0
static func cap() -> float:
	if page_hz < 0.0: page_hz = _page("__hz") if OS.has_feature("web") else 0.0
	return page_hz
static func capped() -> bool: return cap() > 10.0 and cap() < 45.0
static func busy() -> float: return _page("__busy") if OS.has_feature("web") else Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
static func _page(n: String) -> float: var v: Variant = JavaScriptBridge.eval("Number(window.%s || 0)" % n); return float(v) if v is float or v is int else 0.0

func _ready() -> void:
	var hz := DisplayServer.screen_get_refresh_rate(); budget = maxf(1.0 / 60.0, 1.0 / hz if hz > 1.0 else 0.0)
	if capped(): budget = maxf(budget, 1.0 / cap())            # the device's own limit is not the picture's fault
	if Engine.max_fps > 0: budget = maxf(budget, 1.0 / Engine.max_fps)

## Tools that pose single frames run without a main scene; only the real application is adjusted.
func _process(_dt: float) -> void:
	if get_tree().current_scene == null: return
	var now := Time.get_ticks_usec(); var took := (now - last_us) / 1e6 if last_us > 0 else 0.0; last_us = now      # the engine's own delta is smoothed
	tick(took)

func tick(took: float) -> void:
	var ceiling: int = clampi(int(SaveGame.data.get("settings", {}).get("quality", 1)), 0, 2) + 2; var was := rung
	if ceiling != top: reset(ceiling)
	if not enabled(): reset(ceiling)
	else: _judge(took)
	if rung != was: span = 0.0; frames.clear(); settle = SETTLE; show_rung()
	elif rung < top and not _shown(): show_rung()            # a resized window or another setting has put the player's level back

func _judge(took: float) -> void:
	if took <= 0.0 or given_up: return
	if took > 0.25 and not held: held = true; return        # one long gap is a pause, a hidden tab or loading, not a slow picture
	held = took > 0.25
	if settle > 0.0: settle -= took; return
	frames.append(took); span += took
	if span < WINDOW or frames.size() < 20: return
	frames.sort(); var p95 := frames[int(frames.size() * 0.95)]; var secs := span; frames.clear(); span = 0.0
	if p95 > budget * LATE: _late(p95)
	else: _fine(secs)

func _late(p95: float) -> void:
	good = 0.0
	if trial > 0.0: trial = 0.0; wait = minf(wait * 2.0, WAIT_MAX); rung = maxi(rung - 1, 0); return      # that step up was a mistake: think longer about the next one
	if rung == top: first_p95 = p95
	if rung > 0: rung -= 1
	elif first_p95 > 0.0 and p95 > first_p95 * 0.95: reset(top); given_up = true      # the picture was not the cause (battery saver, busy processor)

func _fine(secs: float) -> void:
	if trial > 0.0: trial -= secs
	if rung >= top: good = 0.0; return
	good += secs
	if good >= wait: good = 0.0; rung += 1; trial = WINDOW * 3.0

func _shown() -> bool:
	var vp := get_viewport(); return is_equal_approx(vp.scaling_3d_scale, scale_for(rung, DisplayServer.window_get_size().y)) and vp.msaa_3d == msaa(rung)

func show_rung() -> void:
	var vp := get_viewport(); vp.scaling_3d_scale = scale_for(rung, DisplayServer.window_get_size().y); vp.msaa_3d = msaa(rung)
	RenderingServer.directional_shadow_atlas_set_size(atlas(rung), true)
	extras()

## The two things below the player's lowest level: no outlines, then no sun shadow (the round shadow under each player stays).
func extras() -> void:
	for c in chars: c.outline(rung > 1)
	for s in get_tree().get_nodes_in_group("sun"): (s as DirectionalLight3D).shadow_enabled = rung > 0
	for t in get_tree().get_nodes_in_group("stage"): (t as Stage).simple(rung < 3)
	for w in get_tree().get_nodes_in_group("air"): (w as WorldEnvironment).environment.glow_enabled = rung > 3          # lamps, signs and sparks shine only on the highest level
	RenderingServer.global_shader_parameter_set("fine", 1.0 if rung >= 3 else 0.0)          # grit and puddles of the floor (CR-028)
