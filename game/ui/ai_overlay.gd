class_name AIOverlay
extends Control
## Development view of every AI decision (F3; F4 writes a bundle for tests/repro.gd; debug builds only): commitment, goal, last options with their values, reaction delay.
var main: Main
func _ready() -> void: mouse_filter = MOUSE_FILTER_IGNORE; visible = false; set_anchors_preset(PRESET_FULL_RECT)
func _unhandled_key_input(e: InputEvent) -> void:
	if OS.is_debug_build() and e is InputEventKey and e.pressed and e.physical_keycode == KEY_F3: visible = not visible
	elif OS.is_debug_build() and e is InputEventKey and e.pressed and e.physical_keycode == KEY_F4 and main.run and main.run.play_until < 0: print("bundle ", main.run.rec.save("user://bundle.skb", main.run.sim), " ", ProjectSettings.globalize_path("user://bundle.skb"))
func _process(_d: float) -> void: if visible: queue_redraw()
static func lines(run: MatchRunner, i: int) -> PackedStringArray:
	var q: AIDirector.Mind = run.ai.minds[i]; var p := run.sim.players[i]; var o := PackedStringArray(["%s L%d %s" % [p.data.en, q.level, str(q.plan.get("k", "?"))], "react %d ms  man %d  next %d" % [q.react * 1000 / 60, q.man, q.next - run.sim.tick]])
	for x: Dictionary in q.why: o.append("%s %.2f" % [x.k + (" >" + str(x.to) if x.has("to") else ("" if not x.has("side") else (" R" if x.side > 0 else " L"))), x.u])
	return o
func _draw() -> void:
	if main == null or main.run == null or main.view == null or main.run.play_until >= 0: return
	var cam := main.view.cam; var f := ThemeDB.fallback_font
	for p in main.run.sim.players:
		var at := Vector3(p.pos.x, p.y + 2.2, p.pos.y); if cam.is_position_behind(at): continue
		var c := cam.unproject_position(at); var g: Vector2 = main.run.ai.minds[p.id].goal; var q := cam.unproject_position(Vector3(g.x, 0.05, g.y)); draw_line(cam.unproject_position(Vector3(p.pos.x, 0.05, p.pos.y)), q, Color.YELLOW, 1.5); draw_circle(q, 4.0, Color.YELLOW)
		var l := lines(main.run, p.id); draw_rect(Rect2(c + Vector2(-70, -14 * l.size() - 6), Vector2(170, 14 * l.size() + 6)), Color(0, 0, 0, 0.6))
		for i in l.size(): draw_string(f, c + Vector2(-66, -14 * (l.size() - i) + 8), l[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color.WHITE)
