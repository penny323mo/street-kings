extends SceneTree
## A pitch as it is played on: the real match, computer against computer, seen by the match camera (needs a window). Are the ball and the players easy to read in this light?
## godot --fixed-fps 60 --path game --rendering-method gl_compatibility -s ../tests/fb_stage_play.gd -- outprefix pitch [seconds, seconds ...] [w] [h]      Prints draw calls and triangles for each picture.
var n := 0; var at: Array[int] = []; var a: PackedStringArray; var vp := SubViewport.new(); var run: Node; var stage := FbStage.new(); var view := FbView.new()
func _initialize() -> void: _go.call_deferred()
func _go() -> void:
	a = OS.get_cmdline_user_args(); for t in (a[2] if a.size() > 2 else "2,5,9,14").split(","): at.append(int(float(t) * 60.0))
	root.size = Vector2i(320, 160); vp.size = Vector2i(int(a[3]) if a.size() > 3 else 1266, int(a[4]) if a.size() > 4 else 585); vp.msaa_3d = Viewport.MSAA_2X; vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS; root.add_child(vp)
	var L := Roster.LIST; run = load("res://fb/app/fb_runner.gd").new(); vp.add_child(run); run.start([L[0], L[3], L[5]], [L[1], L[2], L[4]], [4, 4, 4, 4, 4, 4], 11, {"human": -1, "time": 180.0}); vp.add_child(stage); stage.build(a[1]); vp.add_child(view); view.setup(run); run.happened.connect(stage.event)
func _process(_d: float) -> bool:
	if view.run == null: return false
	stage.ball_at(view.ball_at, run.sim.ball.vel); n += 1
	if n in at: vp.get_texture().get_image().save_png("%s_%s_%03d.png" % [a[0], a[1], n / 60]); print(a[1], " ", n / 60, " s  draw ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " tris ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
	return n > at[-1]
