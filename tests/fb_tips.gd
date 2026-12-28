extends SceneTree
## CR-097: what the football buttons do, told one at a time. godot --headless --path game -s ../tests/fb_tips.gd
var done := 0
var fails := 0
func ok(c: bool, what: String, more := "") -> void:
	done += 1
	if not c: fails += 1; print("FAIL ", what, "  ", more)
func _initialize() -> void: _go.call_deferred()
func frames(n: int) -> void: for i in n: await process_frame
func run_(t: FbTips, role: String, best: String, sec: float, live := true) -> Array:          # the lessons that came up
	var got := []; var was: String = t.now.get("id", "")
	for i in int(sec * 60.0):
		t.step(1.0 / 60.0, role, best, live); var id: String = t.now.get("id", "")
		if id != "" and id != was: got.append(id)
		was = id
	return got
func _go() -> void:
	SaveGame.path = "user://fb_tips.json"; SaveGame.data = SaveGame.DEFAULTS.duplicate(true); Versus.off = true
	# the book
	var t := FbTips.new({}); ok(run_(t, "ball", "", 20.0).is_empty(), "no button is worth it: no word"); ok(run_(t, "ball", "shoot", 20.0, false).is_empty(), "nothing while the ball is dead")
	ok(run_(t, "ball", "shoot", 4.0) == ["shoot"], "the button that is lit is the one that is told"); var gap := run_(t, "ball", "shoot", 6.0); ok(gap.is_empty(), "then it is quiet for a while", str(gap))
	var all := run_(t, "ball", "shoot", 60.0); ok(all == ["shoot", "shoot"] and t.knows("shoot") or all == ["shoot", "shoot", "fake", "fake", "fake"], "three times at the most, and what builds on it comes after", str(all))
	t = FbTips.new({}); run_(t, "ball", "pass", 3.0); t.heard({"type": "PASS", "id": 3, "kind": 0}, 0); ok(t.good == 0.0 and not t.knows("pass"), "somebody else's pass does not count"); t.heard({"type": "PASS", "id": 0, "kind": FbIntent.PassKind.GROUND}, 0)
	ok(t.good > 0.0 and t.knows("pass") and not t.knows("loft"), "done once: it is known, and he is told so"); run_(t, "ball", "pass", 1.2); ok(t.now.is_empty(), "and it goes")
	ok(run_(t, "ball", "pass", 30.0).front() == "loft", "the next one of the same button"); t.heard({"type": "PASS", "id": 0, "kind": FbIntent.PassKind.LOFTED}, 0); ok(run_(t, "ball", "pass", 20.0).has("through"), "and the last one")
	t = FbTips.new({}); run_(t, "def", "shoot", 3.0); ok(t.now.get("id", "") == "tackle", "a word for who defends"); run_(t, "loose", "sprint", 0.4); ok(t.now.is_empty(), "the ball is away, the button has another name: the word goes at once"); t = FbTips.new({}); run_(t, "def", "shoot", 2.6); run_(t, "loose", "", 0.4); ok(not t.told.has("tackle"), "gone before anybody could read it: it was not told", str(t.told))
	var it := FbIntent.new(); it.shield = true; t.held(it, "ball", 0.0); ok(not t.knows("jockey"), "covering the ball is not following a man"); t.held(it, "def", 0.0); ok(t.knows("jockey"), "following a man is")
	it = FbIntent.new(); it.skill = FbIntent.Skill.AUTO; t.held(it, "ball", 0.0); ok(not t.knows("fake"), "a move by itself is no fake"); t.held(it, "ball", 0.4); ok(t.knows("fake"), "in the middle of a shot it is")
	# what it says of the moment has to be so (CR-155)
	t = FbTips.new({}); t.rest = 0.0; run_(t, "def", "shoot", 2.5); ok(t.now.get("id", "") == "tackle", "close enough: told to tackle"); run_(t, "def", "skill", 0.6); ok(t.now.is_empty() and t.told.get("tackle", 0) == 1, "he is away again: it goes", str(t.now))
	t = FbTips.new({}); t.rest = 0.0; run_(t, "ball", "shoot", 2.5); run_(t, "ball", "", 1.5); ok(t.now.get("id", "") == "shoot", "how one shoots is true all the time")
	# the save
	var who := Roster.LIST.map(func(c: Dictionary) -> String: return c.id); var m := FbCareer.mend({"told": {"shoot": 2, "pass": 99, "nothing": 1, "call": "x"}}, who); ok(int(m.told.get("shoot", 0)) == 2 and not m.told.has("nothing") and not m.told.has("call"), "a broken book is mended", str(m.told)); ok(FbCareer.mend({}, who).told == {}, "a save from before has an empty one")
	# in a match
	var main := Main.new(); root.add_child(main); await frames(3); SaveGame.data.fb = {}; var over := ""
	var cfg := {"sport": "football", "kind": "football", "home": ["lok", "rocco", "chiu"], "away": ["mika", "imani", "bao"], "level": 1, "mate_level": 1, "pitch": "tapseac", "seed": 7}
	main.start_match(cfg); await frames(5); var f: FbMatch = main.fb; ok(f.tips != null and f.hud.tip == "", "a match has lessons, and no long line at the start")
	for sz: Vector2i in [Vector2i(844, 390), Vector2i(1280, 720), Vector2i(1024, 768)]:
		root.size = sz; await frames(2)
		for lang: String in Tx.LANGS:
			Tx.set_lang(lang)
			for dev: String in ["touch", "keys", "pad"]:
				for x: Dictionary in FbTips.ALL:
					f.set_process(false); f.touch.visible = dev == "touch"; f.hud.device = dev; f.tips.now = x; f.tips.t = 1.0; f.hud.pops.clear(); Kit.spy = []; f.hud.queue_redraw(); await process_frame; await process_frame
					var say := FbTips.words(x.id, dev); var r: Rect2 = f.hud.lesson; var s := Kit.safe(f.hud); var ls := Tips.lines(say, r.size.x - 92.0); var big := 22 if ls.size() == 1 else 17; var drawn := str(Kit.spy); Kit.spy = null; var board := Rect2(f.hud.size.x / 2 - 268.0, s.position.y, 536.0, 50.0)
					if r.size.x <= 0.0 or not s.grow(1.0).encloses(r) or r.intersects(f.hud.pause_rect()) or say.contains("{0}") or say.contains("tc") and lang == "zh" or ls.size() > 2 or "".join(ls).replace(" ", "") != say.replace(" ", "") or ls.any(func(l: String) -> bool: return not l in drawn or Kit.width(l, big) > r.size.x - 92.0) or r.intersects(board) or r.end.y > board.end.y: over = "%s %s %s %s %s" % [sz, lang, dev, x.id, r]
	ok(over == "", "every lesson fits beside the scoreboard and no lower (CR-109), on every screen, in both languages, for touch, keys and pad", over); Tx.set_lang("zh"); f.tips.now = {}; f.set_process(true); main.leave(); await frames(3)
	var ex: String = FbDrill.LIST[0].id; var had: Dictionary = FbCareer.d().drill.duplicate(); FbCareer.d().drill[ex] = 1          # who has a star there is told nothing more
	main.start_match(FbDrill.cfg(ex, "lok", "tapseac")); await frames(3); ok(main.fb != null and main.fb.drill != null and main.fb.tips == null and main.fb.hud.tip != "", "an exercise has its own words"); main.leave(); await frames(3)
	FbCareer.d().drill.erase(ex); var book := str(FbCareer.d().get("told", {})); main.start_match(FbDrill.cfg(ex, "lok", "tapseac")); await frames(90)          # a beginner: how it is done (CR-216), and only that
	ok(main.fb.tips != null and main.fb.hud.tip != "" and not main.fb.tips.list.is_empty() and main.fb.tips.list.all(func(x: Dictionary) -> bool: return x.id in FbDrill.TEACH[ex]), "a beginner is shown what the exercise is about, nothing else"); ok(str(FbCareer.d().get("told", {})) == book, "and what he was told in matches stays as it was"); main.leave(); await frames(3); FbCareer.d().drill = had
	main.queue_free(); await frames(3); print("fb_tips: %d checks, %d failed" % [done, fails]); quit(1 if fails else 0)
