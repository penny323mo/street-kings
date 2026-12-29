extends SceneTree
## CR-202: a ball that is headed touches the skull and never goes through it, wherever it is sent. Three heights of men, twelve directions, passes and shots; measured on the head as it is drawn.
##   godot --headless --path game -s ../tests/fb_heads.gd [-- show]
##   H1 he heads it     H2 at the contact the ball lies on his head     H3 before and after it is never inside it     H4 one that goes on behind him goes over the top     H5 the head does not jump
const DT := 1.0 / 60.0
const IN := -0.045          # m: hair and the seams of a ball give that much
const OUT := 0.06
var bad := 0; var n := 0
func ok(c: bool, t: String, s := "") -> void: n += 1; bad += int(not c); if not c: print("FAIL %s  %s" % [t, s])
func _initialize() -> void: _go.call_deferred()
func _go() -> void:
	SaveGame.path = "user://test_fb_heads.json"; SaveGame.data = SaveGame.DEFAULTS.duplicate(true); SaveGame.data.flags.tutorial = true; Versus.off = true; var show := "show" in OS.get_cmdline_user_args(); var main := Main.new(); root.add_child(main); for i in 4: await process_frame
	var heads := 0; var over := 0; var worst := 0.0; var deep := INF; var far := -INF; var quick := 0.0
	for who: String in ["lok", "imani", "bao"]:
		main.start_match({"sport": "football", "kind": "football", "human": 0, "home": [who, "rocco", "mika"], "away": ["lok" if who != "lok" else "imani", "chiu", "bao" if who != "bao" else "imani"], "level": 1, "pitch": "areia", "seed": 5, "first": 0}); for i in 4: await process_frame
		var fb := main.fb; var run := fb.run; var s := run.sim; var v := fb.view; v.moments.on = false; run.fixed_alpha = 1.0; run.running = false; v.set_process(false); run.ai.human = 0; run.human = 0
		while not s.live(): run.hold = 0; run.tick(); v._process(DT)
		for pass_: bool in [true, false]:
			for deg: int in range(0, 360, 30) + ([140, 160, 170, 190, 200, 220] if pass_ else []):          # a shot goes to the goal by itself since CR-228: what goes on behind him is a pass (CR-231)
				if not s.live(): break
				var p := s.players[0]; p.start(FbPlayer.Act.NONE, 0); p.pos = Vector2(0, 0); p.y = 0.0; p.vy = 0.0; p.air = false; p.face = FbPitch.yaw(Vector2.RIGHT); p.look = p.face; p.vel = Vector2.ZERO; p.kick = {}; p.stamina = 1.0
				var aim := Vector2.RIGHT.rotated(deg_to_rad(deg)); var js := [0]
				run.human_input = func(it: FbIntent) -> void:
					it.move = aim * 0.4; js[0] += 1
					if pass_: it.pass_ball = js[0] > 1 and js[0] < 13
					else: it.shoot = js[0] > 1 and js[0] < 13
				s.circle = -1; s.direct = -1; s.players[1].pos = aim * 5.0; s.players[2].pos = Vector2(-6, 5); for i in range(3, 6): s.players[i].pos = Vector2(-9, -5 + i)
				s.ball.place(p.pos + p.fwd() * 5.0, 1.9); s.ball.vel = FbPitch.up(-p.fwd() * 7.0, 3.7); s.owner = -1; s.last_touch = 0; s.fresh(); s.passing = {"by": 1, "to": 0, "tick": s.tick, "at": p.pos, "bank": false}
				var at := INF; var least := INF; var top := 0.0; var was := Vector3.INF; var tag := "%s %s %d" % [who, "pass" if pass_ else "shot", deg]; var turned := 0.0
				for t in 75:
					for i in range(1, 6): run.intents[i].clear()
					run.hold = 0; run.tick(); v._process(DT); if not s.live(): break
					var an: FbAnimator = v.anims[0]; var head := an.head_mid() - v.chars[0].position
					if p.act == FbPlayer.Act.HEADER:
						var left: int = p.info.hit - p.t; var hs := an.model.height / 1.85; var gap: float = s.ball.pos.distance_to(an.head_mid()) - 0.112 * hs - FbPitch.R
						if left <= 10 and left >= -10: least = minf(least, gap)
						if left == 0 and not p.info.get("miss", false): at = gap; top = (s.ball.pos - an.head_mid()).normalized().y; turned = absf(p.fwd().angle_to(Vector2(s.ball.vel.x, s.ball.vel.z)))
						if was != Vector3.INF and absi(left) < 14: quick = maxf(quick, (head - was).length() / DT)
					was = head
				if at == INF: continue
				heads += 1; far = maxf(far, at); deep = minf(deep, least); worst = maxf(worst, absf(at)); over += int(turned > 1.8); if show: print("  %s: at the contact %.3f, least %.3f, turned %.0f, up %.2f" % [tag, at, least, rad_to_deg(turned), top])
				ok(at > IN and at < OUT, "H2 the ball lies on his head: " + tag, "%.3f m" % at); ok(least > IN, "H3 never inside it: " + tag, "%.3f m" % least)
				if turned > 1.8: ok(top > 0.6, "H4 over the top: " + tag, "%.2f" % top)
	print("fb_heads: %d headers, %d sent on behind him; at the contact at most %.3f m off, at the worst %.3f m deep; the head moves %.1f m/s at most" % [heads, over, worst, deep, quick])
	ok(heads >= 36, "H1 he heads it", str(heads)); ok(over >= 3, "H4 some go on behind him", str(over)); ok(quick < 6.0, "H5 no jump", "%.1f m/s" % quick)
	print("fb_heads: %d checks, %d failed" % [n, bad]); quit(int(bad > 0))
