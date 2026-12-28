extends SceneTree
## CR-102: what the basketball buttons do, told one at a time; CR-104: the words over heads. godot --headless --path game -s ../tests/bb_tips.gd
var done := 0
var fails := 0
func ok(c: bool, what: String, more := "") -> void:
	done += 1
	if not c: fails += 1; print("FAIL ", what, "  ", more)
func _initialize() -> void: _go.call_deferred()
func frames(n: int) -> void: for i in n: await process_frame
func ticks(n: int) -> void: for i in n: await physics_frame
func run_(t: BbTips, role: String, best: String, sec: float, live := true) -> Array:          # the lessons that came up
	var got := []; var was: String = t.now.get("id", "")
	for i in int(sec * 60.0):
		t.step(1.0 / 60.0, role, best, live); var id: String = t.now.get("id", "")
		if id != "" and id != was: got.append(id)
		was = id
	return got
## CR-183: a shot flies and the advice lies over the basket: it steps back, and comes again.
func _aside(main: Main, cfg: Dictionary) -> void:
	SaveGame.data.told = {}; cfg.home = ["lok", "imani", "bao"]; cfg.away = ["mika", "rocco", "chiu"]; main.start_match(cfg); await frames(3); await ticks(20); var h: Hud = main.hud; var m := main.run.sim; main.run.set_physics_process(false); main.set_physics_process(false); main.view.set_process(false); h.set_process(false)
	main.tips.now = BbTips.ALL[3]; main.tips.t = 1.0; var cam := main.view.cam; var on := -1.0; var off := -1.0
	for i in 60:          # turn the head until the basket is under the plate, and until it is well clear of it
		cam.look_at_from_position(Vector3(0, 3.2, 9.0), Vector3(-1.0 + i * 0.2, 0.9, 0)); h.queue_redraw(); await process_frame; await process_frame
		if h.shade.grow(6.0).intersects(h.board_box()): on = i
		elif on < 0.0: off = i
	ok(on >= 0.0 and off >= 0.0 and h.shade == h.lesson, "A1 the basket can be under the plate, and beside it", "%s %s" % [on, off]); var got := []
	for l: Array in [[on, MatchSim.B.SHOT, 1.0], [on, MatchSim.B.DRIBBLE, 0.0], [on, MatchSim.B.REBOUND, 1.0], [off, MatchSim.B.SHOT, 0.0]]:
		cam.look_at_from_position(Vector3(0, 3.2, 9.0), Vector3(-1.0 + l[0] * 0.2, 0.9, 0)); m.owner = -1; m.bstate = l[1]; for i in 12: h._process(1.0 / 60.0)
		got.append(h.aside); ok(is_equal_approx(h.aside, l[2]), "A2 state %s, head %s" % [l[1], l[0]], str(h.aside))
	m.bstate = MatchSim.B.HELD; m.owner = 3; m.players[3].act = PlayerSim.Act.DUNK; cam.look_at_from_position(Vector3(0, 3.2, 9.0), Vector3(-1.0 + on * 0.2, 0.9, 0)); for i in 12: h._process(1.0 / 60.0)
	ok(h.aside == 1.0, "A3 a dunk too"); main.tips.now = {}; h.queue_redraw(); await process_frame; await process_frame; ok(not h.shade.has_area() and not h.in_the_way(), "A4 no plate, nothing in the way", str(h.shade))
	main.tips.now = BbTips.ALL[3]; h.queue_redraw(); await process_frame; await process_frame; var had := h.shade.has_area(); h.set_process(true); main.set_physics_process(true); main.to_menu(); await frames(4); ok(had and not h.in_the_way(), "A5 back in the menu with a plate still up: no match is asked")
func _go() -> void:
	SaveGame.path = "user://bb_tips.json"; for f: String in ["", ".bak"]: DirAccess.remove_absolute(ProjectSettings.globalize_path(SaveGame.path + f))
	SaveGame.data = SaveGame.DEFAULTS.duplicate(true); Versus.off = true
	# the book
	var t := BbTips.new({}); ok(run_(t, "ball", "shoot", 4.0) == ["shoot"], "the button that is lit is the one that is told"); t.heard({"type": "SHOT", "who": 3}); ok(not t.knows("shoot"), "somebody else's shot does not count"); t.heard({"type": "SHOT", "who": 0}); ok(t.knows("shoot") and t.good > 0.0, "his own does")
	ok(run_(t, "ball", "shoot", 14.0) == ["fake"], "then the fake, which builds on it"); t.heard({"type": "PUMP", "who": 0}); ok(t.knows("fake"), "a fake is known when it was made")
	t = BbTips.new({}); ok(run_(t, "ball", "free", 36.0) == ["dunk", "dunk", "dunk"], "room to run: to the rim, three times at the most"); ok(run_(t, "ball", "free", 12.0) == ["screen"], "then the pick"); t = BbTips.new({}); t.skip = BbTips.ALONE; t.did("dunk"); ok(run_(t, "ball", "free", 20.0).is_empty(), "nobody to ask for one when he is alone")
	t = BbTips.new({}); var it := Intent.new(); it.guard = true; t.held(it, "def", false); ok(not t.knows("guard"), "held while he steers it is not that"); t.held(it, "def", true); ok(t.knows("guard"), "followed by itself: known"); ok(run_(t, "def", "skill", 8.0) == ["fan"], "then where to stand (CR-227)"); t.heard({"type": "STOPPED", "who": 0}); ok(t.knows("fan") and run_(t, "def", "skill", 14.0) == ["block"], "known when he has stopped somebody; then the block"); it = Intent.new(); it.shoot = true; t.held(it, "ball", false); ok(not t.knows("block"), "a shot is no block"); t.held(it, "def", false); ok(t.knows("block"), "a jump on defence is")
	# what it says of the moment has to be so (CR-155)
	t = BbTips.new({}); t.rest = 0.0; run_(t, "mate", "pass", 0.6); ok(t.now.get("id", "") == "call", "he is open: told to call"); run_(t, "mate", "", 1.2); ok(t.now.get("id", "") == "call", "a man comes: it stays long enough to be read"); run_(t, "mate", "", 0.8); ok(t.now.is_empty() and t.told.get("call", 0) == 1, "then it goes, for he is not open any more", str(t.now))
	t = BbTips.new({}); t.rest = 0.0; run_(t, "mate", "pass", 2.5); run_(t, "mate", "", 0.25); run_(t, "mate", "pass", 1.0); ok(t.now.get("id", "") == "call", "covered for a moment only: it stays")
	t = BbTips.new({}); t.rest = 0.0; run_(t, "def", "skill", 2.5); run_(t, "def", "shoot", 1.5); ok(t.now.get("id", "") == "guard", "what is always true stays to its end")
	# the save
	var d: Dictionary = SaveGame.DEFAULTS.duplicate(true); d.told = {"shoot": 2, "pass": 99, "nothing": 1, "call": "x"}; var m := SaveGame.legal(d); ok(m.told == {"shoot": 2}, "a broken book is mended", str(m.told)); var old := SaveGame.DEFAULTS.duplicate(true); old.erase("told"); ok(SaveGame.decode(SaveGame.encode(old)).data.told == {}, "a save from before has an empty one")
	# in a match
	var main := Main.new(); root.add_child(main); await frames(3); var cfg := {"kind": "quick", "home": ["lok", "imani", "bao"], "away": ["mika", "rocco", "chiu"], "level": 1, "court": "macau", "seed": 9, "first": 0, "rules": RuleSet.make("street")}
	main.start_match(cfg); await frames(5); ok(main.tips != null and main.hud.tip == "", "a match has lessons, and no long line at the start"); var seen := {}
	for i in 1500: await physics_frame; if not main.tips.now.is_empty(): seen[main.tips.now.id] = true
	ok(not seen.is_empty() and seen.size() <= 5, "who only stands there is told something, and not everything at once", str(seen.keys())); ok(not SaveGame.data.told.is_empty(), "and the book remembers it", str(SaveGame.data.told))
	# the words over heads (CR-104)
	main.hud.tags.clear(); main.hud._on({"type": "REJECTED", "who": 0, "why": "CLEAR"}); main.hud._tag(1, Tx.s("tag_.call"), Kit.MIST, 1.7); main.hud._tag(2, Tx.s("tag_.screen"), Kit.MIST, 1.7); for i in 3: main.view.chars[i].position = main.view.chars[0].position; await process_frame; await process_frame
	var r_: Array = main.hud.said.duplicate(); ok(r_.size() == 3 and not r_[0].intersects(r_[1]) and not r_[0].intersects(r_[2]) and not r_[1].intersects(r_[2]), "three men in one place: no word covers another", str(r_))
	main.hud.tags.clear(); main.hud._on({"type": "REJECTED", "who": 0, "why": "CLEAR"}); ok(main.hud.tags[0].d >= 1.6 and main.hud.tags[0].col != Kit.GREY, "what to do now stays long enough to be read"); main.hud._process(0.5); main.hud._on({"type": "REJECTED", "who": 0, "why": "CLEAR"}); ok(main.hud.tags.size() == 1 and main.hud.tags[0].t > 0.0, "said again it does not jump up once more"); main.hud.tags.clear()
	# call-outs (CR-126): the same thing twice is one plate that counts, in the colour of the side that did it
	var h := main.hud; h.pops.clear(); for who: int in [0, 0, 4]: h._on({"type": "ANKLES", "who": who, "on": 3 - who if who < 3 else 0, "down": true})
	ok(h.pops.size() == 2 and h.pops[0].n == 2 and h.pops[1].n == 1 and h.pops[0].col == Kit.TEAM[0] and h.pops[1].col == Kit.TEAM[1], "two men on the floor by the same hand: one plate, ×2", str(h.pops)); Kit.spy = []; h.queue_redraw(); await process_frame; await process_frame
	ok((Kit.spy as Array).any(func(q: Variant) -> bool: return "×2" in str(q)), "and it is written there"); Kit.spy = null; h._process(1.05); h._on({"type": "ANKLES", "who": 0, "on": 3, "down": true}); ok(h.pops[-1].n == 1, "long after the first it is news again", str(h.pops)); h.pops.clear()
	var over := ""; main.set_physics_process(false); main.run.process_mode = Node.PROCESS_MODE_DISABLED; main.input.set_process(false)
	# "ball picked up: shoot or pass" only while that is so (KI-103): not when he carries it back after a basket, and gone as soon as he has left it
	var m_ := main.run.sim; var me := m_.players[0]; var was := [m_.phase, m_.owner, m_.bstate, m_.dribble_used, me.act]; var push := func() -> Array:
		for i in 40: h._stuck(1.0 / 60.0)
		return h.tags.filter(func(q: Dictionary) -> bool: return q.text == Tx.s("no.NO_DRIBBLE"))
	h.tags.clear(); m_.owner = 0; m_.bstate = MatchSim.B.HELD; m_.dribble_used = true; me.act = PlayerSim.Act.NONE; me.intent.move = Vector2(1, 0)
	for ph: int in [MatchSim.Phase.DEAD, MatchSim.Phase.CHECK]: m_.phase = ph; ok(push.call().is_empty(), "between two attacks he may walk with it: nobody tells him to shoot")
	m_.phase = MatchSim.Phase.LIVE; ok(push.call().size() == 1, "in play he is told why his feet stand still"); me.intent.move = Vector2.ZERO; h._stuck(1.0 / 60.0); ok(h.tags.size() == 1, "it can be read to the end"); m_.owner = 1; h._stuck(1.0 / 60.0); ok(h.tags.is_empty(), "he has passed: it is gone")
	m_.phase = was[0]; m_.owner = was[1]; m_.bstate = was[2]; m_.dribble_used = was[3]; me.act = was[4]
	for sz: Vector2i in [Vector2i(844, 390), Vector2i(1280, 720), Vector2i(1024, 768)]:
		root.size = sz; await frames(2)
		for lang: String in Tx.LANGS:
			Tx.set_lang(lang)
			for dev: String in ["touch", "keys", "pad"]:
				for x: Dictionary in BbTips.ALL:
					main.hud.device = dev; main.tips.now = x; main.tips.t = 1.0; main.tips.good = 0.0; main.hud.pops.clear(); Kit.spy = []; main.hud.queue_redraw(); await process_frame; await process_frame
					var say := BbTips.words(x.id, dev); var r: Rect2 = main.hud.lesson; var s := Kit.safe(main.hud); var small: Array = (Kit.spy as Array).filter(func(q: Variant) -> bool: return say in str(q)); Kit.spy = null
					if r.size.x <= 0.0 or not s.grow(1.0).encloses(r) or r.intersects(main.hud.pause_rect()) or say.contains("{") or say.contains("bt.") or say.contains("touch.") or small.is_empty() or Kit.width(say, 22) > r.size.x - 92.0 or r.end.x > main.hud.size.x / 2.0: over += "%s %s %s %s %s\n" % [sz, lang, dev, x.id, r]
	main.hud.tips.now = BbTips.ALL[3]; main.hud.tips.t = 1.0; main.view.close_k = "swish"; main.view.close_t = 0.3; main.hud.queue_redraw(); await process_frame; await process_frame; ok(main.view.close_t < main.view.CLOSE_LEN and main.hud.lesson.size.x == 0.0, "no lesson over the small picture of a basket", str(main.hud.lesson)); main.view.close_t = 9.0; main.hud.queue_redraw(); await process_frame; await process_frame; ok(main.hud.lesson.size.x > 0.0, "and it is back when the picture has gone")
	ok(over == "", "every lesson fits beside the hoop on every screen, in both languages, for touch, keys and pad", over); Tx.set_lang("zh"); main.set_physics_process(true); main.to_menu(); await frames(3); ok(main.tips == null and main.hud.tips == null, "none in the menu")
	SaveGame.data.flags.guard = true; SaveGame.data.told = {}; cfg.home = ["lok"]; cfg.away = ["mika"]; main.start_match(cfg); await frames(3); ok(main.tips.knows("guard") and "pass" in main.tips.skip, "who had found the guard button before is not told; alone there is nobody to pass to"); main.to_menu(); await frames(2)
	main.start_match({"kind": "practice", "home": ["lok", "mika"], "away": [], "level": 1, "rules": RuleSet.make("court"), "court": "macau"}); await frames(3); ok(main.tips == null, "the free court has its own words"); main.to_menu(); await frames(2)
	await _aside(main, cfg)
	main.queue_free(); await frames(3); print("bb_tips: %d checks, %d failed" % [done, fails]); quit(1 if fails else 0)
