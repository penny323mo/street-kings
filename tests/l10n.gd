extends SceneTree
## REQ-UI-005 words, REQ-CORE-012 scouting, REQ-CORE-003 rule sets.  godot --headless --path game -s ../tests/l10n.gd [-- shots=dir] [-- lang=zh]   exit 1 on failure
## lang=zh, lang=en: the screens in one language only, so that two runs side by side do what one does alone.
## Words: every key exists, is used and has the same places in each language; no Chinese or loose English in the code; every screen is opened in both languages, on three
## screen shapes and with enlarged text, and every text on it is measured: inside the screen, inside its button, on top of nothing else, never below Kit.SMALL.
var main: Main
var passed := 0
var fails := 0
var log := Errors.new()
var seen := 0
var langs: Array = Tx.LANGS
class Errors extends Logger:
	var n := 0
	var last := ""
	func _log_error(_f: String, file: String, line: int, code: String, why: String, _e: bool, type: int, _b: Array[ScriptBacktrace]) -> void: if type == ERROR_TYPE_SCRIPT: n += 1; last = "%s:%d %s %s" % [file, line, code, why]
func ok(c: bool, n: String, info := "") -> void:
	if c: passed += 1
	else: fails += 1; print("FAIL ", n, "  ", info)
func _initialize() -> void:
	Versus.off = true
	for a in OS.get_cmdline_user_args(): if a.begins_with("lang="): langs = [a.trim_prefix("lang=")]; if not langs[0] in Tx.LANGS: print("FAIL no such language"); quit(1); return
	OS.add_logger(log); SaveGame.path = "user://test_l10n%s.json" % ("" if langs.size() > 1 else "_" + langs[0])
	for x: String in ["", ".bak", ".bak2", ".tmp"]: if FileAccess.file_exists(SaveGame.path + x): DirAccess.remove_absolute(ProjectSettings.globalize_path(SaveGame.path + x))
	_go.call_deferred()
func frames(n := 2) -> void: for i in n: await process_frame
func _go() -> void:
	_table(); _source(); _rules(); _scout()
	main = Main.new(); root.add_child(main); await frames()
	await _switch(); await _scout_screen(); await _screens(); await _hud()
	ok(Tx.missing.is_empty(), "no unknown key was asked for", str(Tx.missing.keys())); ok(log.n == 0, "no script error", "%d, last %s" % [log.n, log.last]); OS.remove_logger(log)
	print("l10n: %d keys in %d languages, %d texts measured, %d passed, %d failed" % [Tx.TABLE.size(), langs.size(), seen, passed, fails]); quit(1 if fails else 0)

# ---------------------------------------------------------------- the table
func ids(n: int) -> Array: return range(n).map(func(i: int) -> String: return str(i))
func of(l: Array, k := "id") -> Array: return l.map(func(x: Variant) -> String: return x[k])
## Prefixes that code may complete with an id, and every id it can add.
func made() -> Dictionary:
	var ch := of(Roster.LIST); var steps := []
	for s in Coach.STEPS: for d: String in ["touch", "keys", "pad"]: steps.append(s.id + "_" + d)
	for d: String in ["touch", "keys", "pad"]: steps.append("ultd_" + d)          # the same step for a signature move of the defence (CR-230, coach.gd)
	var goals := []; for s in Career.STAGES: if not s.goal[0] in goals: goals.append(s.goal[0])
	var kinds := []; for k: String in Career.SKILL_KIND.values(): if not k in kinds: kinds.append(k)
	var btns := []; for m: String in TouchControls.LABEL: for b: String in TouchControls.LABEL[m]: if b != "" and not b in btns: btns.append(b)
	var skills := []; for t in MyPlayer.TRAITS: for b: String in [t.up, t.dn]: if not b in skills: skills.append(b)
	var moves := []; for c: Dictionary in Roster.LIST: for a: int in PlayerSim.SIGNATURE[c.id]: if not PlayerSim.Act.keys()[a] in moves: moves.append(PlayerSim.Act.keys()[a])
	var quips := []; for i: String in ch + [MyPlayer.ID]: for k: String in ["g0", "g1", "g2", "s0", "s1", "s2"]: quips.append(i + "." + k)
	var dares := ch.duplicate(); for i in Career.STAGES.size(): dares.append("road.%d" % i)
	for d: Dictionary in FbCareer.DISTRICTS: dares.append("final." + d.pitch)
	for c: String in ch: for k: String in ["l", "w", "s", "t"]: dares.append("%s.%s" % [c, k])          # what he remembers (CR-198)
	return {"dare.": dares, "end.": ch, "quip.": quips, "top.": Tops.BB.keys() + Tops.FB.keys(), "photo.lens_": ids(Studio.LENS.size()), "cheer.": FbCheer.ALL, "art.": Arts.ALL.keys() + FbArts.ALL.keys(), "art_w.": Arts.ALL.keys() + FbArts.ALL.keys(), "art_d.": Arts.ALL.keys() + FbArts.ALL.keys(), "art_x.": Arts.ALL.keys() + FbArts.ALL.keys(), "bt.": of(BbTips.ALL), "now.": UltNow.SAY.keys(), "foe.": UltNow.FOE.keys(), "move.": moves, "char.": ch, "tag.": ch, "court.": Career.COURT_NEED.keys(), "house.": Hype.HOUSE.map(Screens._house), "house_d.": Hype.HOUSE.map(Screens._house), "rule.": _rule_ids(), "rule_d.": _rule_ids(), "rules.": RuleSet.CHOICES.keys(), "agreed.": of(RuleSet.AGREED) + ["own"], "agreed_d.": of(RuleSet.AGREED), "level.": ids(Screens.LEVELS), "mode.": ["1", "2", "3"], "off.": ids(3), "def.": ids(3), "quality.": ids(3), "size.": ids(3), "alpha.": ids(3), "practice.tip.": ["keys", "pad", "touch"], "help.": ["keys", "pad", "touch"], "why.": ["TARGET", "TIME", "GOLDEN"],
		"stage.": ids(Career.STAGES.size()), "goal.": goals, "chal_t.": of(Career.CHALLENGES), "chal_d.": of(Career.CHALLENGES), "ball.": of(Career.BALLS), "wear.": Wear.SLOTS.keys() + Wear.SLOTS.head + Wear.SLOTS.arm.slice(1) + Wear.SLOTS.leg.slice(1), "dye.": Wear.COLOURS.map(func(c: Array) -> String: return c[0]), "card_t.": of(Career.CARDS), "card_d.": of(Career.CARDS), "scout.": kinds, "rate.": Career.GROW + ["strength"], "short.": skills,
		"style_t.": of(MyPlayer.STYLES), "style_d.": of(MyPlayer.STYLES), "trait.": of(MyPlayer.TRAITS), "kit.": MyPlayer.KITS.map(func(k: Array) -> String: return k[0]), "name.": ids(MyPlayer.NAME_N), "key.": MoreScreens.ACTIONS, "step.": steps, "touch.": btns + ["layup", "dunk", "clutch", "euro", "roll", "pop", "step", "oop", "put"], "ult.": Ult.TICKS.keys(), "ult_d.": Ult.TICKS.keys(), "col.": ["pts", "fg", "tp", "reb", "ast", "stl", "blk", "tov"],
		"no.": ["CLEAR", "NO_DRIBBLE", "TIRED", "NO_TARGET", "ENERGY", "THEIR_BALL", "other"], "mark.": ["oop", "dunk", "three", "assist", "basket", "block", "ankles", "and_one"], "tape_t.": ["late", "early", "contest", "lost", "against", "assist", "perfect"], "tape_d.": ["late", "early", "contest", "lost", "against", "assist", "perfect"],
		"tr.": of(BbDrill.LIST), "tr_d.": of(BbDrill.LIST), "tr_w.": BbDrill.GOOD + BbDrill.BAD, "tr_h.": BbDrill.BAD, "clu.": of(Clutch.SITS), "clu_t.": of(Clutch.SITS), "clu_g.": of(Clutch.SITS), "mom.": MomentWays.COL.keys().filter(func(k: String) -> bool: return k != "win")}
func _rule_ids() -> Array:
	var o := []; for k: String in RuleSet.CHOICES: for v: Variant in RuleSet.CHOICES[k]: o.append("%s.%s" % [k, v])
	return o
func places(t: String) -> Array:
	var r := RegEx.create_from_string("\\{\\d+\\}"); var o := {}
	for m in r.search_all(t): o[m.get_string()] = 1
	var k := o.keys(); k.sort(); return k
func cjk(t: String) -> String:
	for c in t: if c.unicode_at(0) >= 0x2E80: return c
	return ""
func _table() -> void:
	var bad := []
	for k: String in Tx.TABLE:
		var row: Array = Tx.TABLE[k]; if row.size() != Tx.LANGS.size() or row.any(func(t: Variant) -> bool: return not t is String or t == ""): bad.append(k + " empty"); continue
		for t: String in row: for v in t.split("|"): if places(v) != places(row[0]): bad.append(k + " places differ")
		if cjk(row[1]) != "" and k != "set.lang": bad.append(k + " Chinese in English")
		if "|" in row[0]: bad.append(k + " plural in Chinese")
	ok(bad.is_empty() and Tx.TABLE.size() > 300, "every key is complete, with the same places in each language", str(bad))
	ok(Tx.fill("{0} win|{0} wins", [1]) == "1 win" and Tx.fill("{0} win|{0} wins", [2.0]) == "2 wins" and Tx.fill("{1} {0}", ["a", "b"]) == "b a", "plurals and order"); ok(Tx.LANGS[0] == "zh" and SaveGame.DEFAULTS.settings.lang == "zh", "Traditional Chinese is the default")

# ---------------------------------------------------------------- the code
func files(d: String) -> Array:
	var o := []
	for x in DirAccess.get_directories_at(d): if not x.begins_with("."): o += files(d.path_join(x))
	for x in DirAccess.get_files_at(d): if x.ends_with(".gd"): o.append(d.path_join(x))
	return o
func uncomment(t: String) -> String:                     # code without comments; strings stay
	var o := PackedStringArray()
	for l in t.split("\n"):
		var q := ""; var cut := l.length()
		for i in l.length():
			var c := l[i]
			if q != "":
				if c == q and l[i - 1] != "\\": q = ""
			elif c in ["\"", "'"]: q = c
			elif c == "#": cut = i; break
		o.append(l.left(cut))
	return "\n".join(o)
func _source() -> void:
	var calls := RegEx.create_from_string("Tx\\.(s|row)\\("); var good := RegEx.create_from_string("Tx\\.(s|row)\\(\"([A-Za-z0-9_.]+)\"\\s*([+,)])"); var direct := RegEx.create_from_string("Tx\\.TABLE\\[\"([a-z0-9_.]+)\"\\]")
	var loose := RegEx.create_from_string("\\b(btn|lab|mid|head|toast|pick|pop)\\(\"[^\"%\\n]*[A-Za-z]{2}|\\b(hint|label) = \"[A-Za-z]{2}|Kit\\.text\\(\\w+, \"[^\"]*[A-Za-z]{2}[^\"]*\"|_tag\\([^,]+, \"[A-Za-z]")
	var known := made(); var used := {}; var odd := []; var han := []; var english := []; var outside := []; var seen_prefix := {}
	for f: String in files("res://"):
		if f.ends_with("/data/text.gd"): continue
		var t := uncomment(FileAccess.get_file_as_string(f)); var mine: bool = f.begins_with("res://ui/") or f.begins_with("res://app/") or f.begins_with("res://data/")
		if cjk(t) != "": (han if mine else outside).append("%s %s" % [f.get_file(), cjk(t)])
		for m in loose.search_all(t): if mine and not m.get_string().contains("\"STREET\"") and not m.get_string().contains("\"KINGS\"") and not m.get_string().contains("%d FPS"): english.append("%s %s" % [f.get_file(), m.get_string()])
		var g := good.search_all(t); if g.size() != calls.search_all(t).size(): odd.append("%s %d of %d" % [f, g.size(), calls.search_all(t).size()])
		for m in direct.search_all(t): used[m.get_string(1)] = 1
		for m in g:
			var k := m.get_string(2)
			if m.get_string(3) == "+" or m.get_string(1) == "row":
				if not known.has(k): odd.append("prefix %s in %s" % [k, f]); continue
				seen_prefix[k] = 1; for i: String in known[k]: used[k + i] = 1
			else: used[k] = 1
	ok(odd.is_empty(), "every key in the code is a literal or a known prefix", str(odd)); ok(known.keys().all(func(p: String) -> bool: return seen_prefix.has(p)), "every listed prefix is in use", str(known.keys().filter(func(p: String) -> bool: return not seen_prefix.has(p))))
	var miss := used.keys().filter(func(k: String) -> bool: return not Tx.TABLE.has(k)); ok(miss.is_empty(), "no key is missing", str(miss)); var idle := Tx.TABLE.keys().filter(func(k: String) -> bool: return not used.has(k)); ok(idle.is_empty(), "no key is unused", str(idle))
	var marks := RegEx.create_from_string("%[0-9.]*[dsf]"); var raw := Tx.TABLE.keys().filter(func(k: String) -> bool: return Tx.TABLE[k].any(func(x: String) -> bool: return marks.search(x) != null)); ok(raw.is_empty(), "the table is filled with {0}, never %d", str(raw))
	ok(han.is_empty(), "no Chinese outside the table", str(han)); ok(english.is_empty(), "no loose English either", str(english)); print("      Chinese in other folders: ", outside)

# ---------------------------------------------------------------- REQ-CORE-003
func _rules() -> void:
	var bad := []
	for id: String in RuleSet.SETS:
		var r := RuleSet.make(id); var m := MatchSim.new(); m.setup([Roster.LIST[0]], [Roster.LIST[5]], 4, RuleSet.opts(r)); if m.clock != r.time or m.target != r.target or m.use_shot_clock != (r.shot_clock and not r.practice) or m.practice != r.practice: bad.append(id)
		if r.keys() != RuleSet.SETS.street.keys() or not r.overtime in RuleSet.OVERTIME: bad.append(id + " fields")
	ok(bad.is_empty(), "the simulation plays every rule set as written", str(bad)); var o := RuleSet.make("street", {"time": 60, "target": 5, "shot_clock": false, "zzz": 1}); ok(o.time == 60.0 and o.target == 5 and not o.shot_clock and not o.has("zzz") and o.size() == RuleSet.SETS.street.size(), "single rules can be changed as data", str(o))
	o = RuleSet.make("street", {"time": -4, "target": "x", "shot_clock": 3, "overtime": "penalties", "practice": null}); ok(o == RuleSet.SETS.street, "nonsense is dropped", str(o)); ok(RuleSet.make("hold", {}) != RuleSet.SETS.street and RuleSet.make("zzz") == RuleSet.SETS.street, "sets are separate")
	# what the definition says about the shot clock and overtime is what is played
	var s := MatchSim.new(); s.setup([Roster.LIST[0]], [Roster.LIST[5]], 4, RuleSet.opts(RuleSet.make("street", {"time": 1.0, "target": 0}))); var its := [Intent.new(), Intent.new()]; while s.phase != MatchSim.Phase.LIVE: s.step(its)
	ok(s.shot_clock == RuleSet.SHOT_SECONDS, "shot clock length", str(s.shot_clock)); while not s.overtime and s.tick < 9000: s.step(its)
	ok(s.overtime, "a level score goes to overtime"); s.scored(2, 0); ok(s.phase == MatchSim.Phase.OVER and s.over_reason == "GOLDEN", "and the next basket wins", s.over_reason)
	var loose := []
	for f: String in files("res://app") + files("res://ui"):
		for l in uncomment(FileAccess.get_file_as_string(f)).split("\n"): if ("\"target\": " in l or "\"time\": " in l) and not "\"goal\"" in l and not "RuleSet" in l and not "const DEFAULTS" in l and not "\"court\": \"macau\", \"time\": 180" in l and not "span := " in l: loose.append("%s: %s" % [f.get_file(), l.strip_edges().left(80)])
	ok(loose.is_empty(), "no match rules outside the rule set", str(loose))

# ---------------------------------------------------------------- REQ-CORE-012
func _scout() -> void:
	SaveGame.data = SaveGame.DEFAULTS.duplicate(true); SaveGame.data.mine = {"made": true, "body": "chiu"}; var bad := []; var fewest := 9; var tops := {}; var scr := MoreScreens.new()
	for me: String in of(Roster.LIST) + ["me"]:
		for sd in 24:
			seed(sd); var r := Career.new_run(me, scr.mates_for(me, 3).home.slice(1)); r.seed = sd * 7919; var kinds := []
			for st in 12:
				r.streak = st; var s := Career.scout(r); var m := Career.run_match(r); kinds.append(s.kind); tops[s.id + " " + s.key] = 1
				if not s.id in m.away or s.away != m.away or s.level != m.level or s.value != Career.boosted(Roster.by_id(s.id), m.boost)[s.key] or Roster.by_id(s.id)[s.key] <= Roster.average(s.key): bad.append([me, sd, st, s])
				if st >= 4:
					var u := {}
					for k: String in kinds.slice(st - 4): u[k] = 1
					fewest = mini(fewest, u.size())
	var run := Career.new_run("lok", scr.mates_for("lok", 3).home.slice(1)); var wrong := []
	for st in 14: run.streak = st; var m := Career.run_match(run); if HoldLadder.grade(st) != (5 if m.boost > 0 else m.level): wrong.append(st)
	ok(wrong.is_empty(), "the ladder of Hold the Court shows the level each team really has (CR-106)", str(wrong))
	scr.free(); ok(bad.is_empty(), "the scouting note is true: opponent, rating and level of the real match, above the average", str(bad.slice(0, 2))); ok(fewest >= 3, "at least three different answers in any five matches", str(fewest)); print("      topics: ", tops.keys())
	SaveGame.data = SaveGame.DEFAULTS.duplicate(true)
func words(n: Node = main.screens.box) -> Array:
	var o := []
	for l in n.get_children(): if l is Label: o.append(l.text)
	return o
func _scout_screen() -> void:
	for lang: String in Tx.LANGS:
		SaveGame.data.settings.lang = lang; main.apply_settings(); main.screens.go("htc"); await frames(); var s := Career.scout(main.screens.next_run); var w := "\n".join(words())
		ok(Roster.title(s.id) in w and str(s.value) in w and Tx.s("scout." + s.kind) in w, "the note is on the screen before the match, " + lang, w); var b := find(Tx.s("hold.start")); b.pressed.emit(); await frames(); var d := main.run.sim.players.filter(func(p: PlayerSim) -> bool: return p.team == 1 and p.data.id == s.id)
		ok(d.size() == 1 and d[0].data[s.key] == s.value, "and the match has that opponent"); var r: Dictionary = main.cfg.run; r.streak = 1; main.screens.go("card", r); await frames(); s = Career.scout(r); ok(Tx.s("scout." + s.kind) in "\n".join(words()), "the card screen shows the next one"); main.to_menu(); await frames()

# ---------------------------------------------------------------- switching
func find(l: String, n: Node = main.screens) -> SlantButton:
	if n is SlantButton and n.label.begins_with(l) and not n.is_queued_for_deletion(): return n
	for c in n.get_children(): var r := find(l, c); if r: return r
	return null
func beside(name: String) -> SlantButton:                # the chooser right of a label
	for l in main.screens.box.get_children(): if l is Label and l.text == name:
		for b in main.screens.box.get_children(): if b is SlantButton and absf(b.position.y + 10 - l.position.y) < 2.0 and b.position.x > l.position.x and b.position.x - l.position.x < 200.0: return b
	return null
func _switch() -> void:
	ok(Tx.lang == "zh", "starts in Chinese"); main.screens.go("settings"); await frames(); ok("設定" in words(), "settings in Chinese"); find("繁體中文").pressed.emit(); await frames()
	ok(Tx.lang == "en" and "Settings" in words() and not words().any(func(t: String) -> bool: return cjk(t) != "" and not "Language" in t), "one press and the screen is in English", str(words())); ok(main.screens.get_viewport().gui_get_focus_owner() == find("English"), "the choice keeps the focus")
	SaveGame.load_all(); ok(SaveGame.data.settings.lang == "en", "the language is saved")
	main.screens.quick(); await frames(); ok(main.hud.names == ["Us", "Them"], "match in English", str(main.hud.names)); main.hud.pop("x"); main.pause(); main.screens.go("settings"); await frames(); find("English").pressed.emit(); await frames(); ok(main.hud.names == ["我方", "對手"] and main.hud.pops.is_empty(), "switching in a pause reaches the match", str(main.hud.names)); main.screens.back(); await frames(); ok(find("繼續") != null, "and the pause menu"); main.to_menu()
	for on: bool in [false, true]:                        # automatic quality: on at first, and the choice survives a restart
		main.screens.go("settings"); await frames(); beside(Tx.s("set.auto_quality")).pressed.emit(); await frames(); ok(SaveGame.data.settings.auto_quality == on, "the auto quality switch works", str(on)); SaveGame.data = SaveGame.DEFAULTS.duplicate(true); SaveGame.load_all(); ok(SaveGame.data.settings.auto_quality == on, "auto quality survives a restart", str(on))
		main.screens.go("settings"); await frames(); ok(beside(Tx.s("set.auto_quality")).label.begins_with(Tx.s("on") if on else Tx.s("off")), "and the settings show it", str(on))
	var wrong := SaveGame.DEFAULTS.duplicate(true); wrong.settings.auto_quality = "x"; ok(SaveGame.decode(SaveGame.encode(wrong)).data.settings.auto_quality == true, "anything but on or off means on")
	for v: Variant in ["fr", 5, null, ""]: Tx.set_lang("en"); Tx.set_lang(v); ok(Tx.lang == "zh", "an odd language means the default", str(v))
	var old := SaveGame.DEFAULTS.duplicate(true); old.settings.erase("lang"); old.totals.games = 7; var got := SaveGame.decode(SaveGame.encode(old)); ok(got.ok and got.data.settings.lang == "zh" and got.data.totals.games == 7, "a save from before the languages still loads"); old.settings.lang = "xx"; ok(SaveGame.decode(SaveGame.encode(old)).data.settings.lang == "zh", "an unknown language in a save means the default")

# ---------------------------------------------------------------- measuring
func tight(r: Rect2, size: int) -> Rect2: return Rect2(r.position + Vector2(0, size * 0.26), r.size - Vector2(0, size * 0.40))
func label_rect(l: Label) -> Rect2:                      # where the letters are, not the whole box
	var r := l.get_global_rect(); var f := l.get_theme_font("font"); var z := l.get_theme_font_size("font_size"); var lines := maxi(l.get_line_count(), 1); r.size.y = lines * l.get_line_height()
	if lines == 1:
		var w := Kit.width(l.text, z, f)
		if l.horizontal_alignment == HORIZONTAL_ALIGNMENT_CENTER: r.position.x += (r.size.x - w) / 2
		r.size.x = w
	return tight(r, z)
func gather(n: Node, o: Array) -> void:
	for c in n.get_children():
		if c is Label and c.text != "": o.append({"r": label_rect(c), "s": c.text, "in": null})
		elif c is SlantButton: o.append({"r": c.get_global_rect(), "s": "[%s]" % c.label, "in": c})
		elif not c is SubViewport: gather(c, o)
func check(name: String, node: Node) -> void:
	Kit.spy = []; for c in all_items(node): c.queue_redraw()
	await frames(2); var spy: Array = Kit.spy; Kit.spy = null; var o := []; var bad := []; gather(node, o); var see := Kit.safe(main.screens).grow(1.5); var drawn := {}
	for t: Dictionary in spy:
		if t.s == "" or not is_instance_valid(t.c) or t.c.is_queued_for_deletion(): continue
		var r: Rect2 = t.c.get_global_transform() * t.r; drawn["%s %s" % [t.c.get_instance_id(), t.s]] = [t, r]
	for k: String in drawn:
		var t: Dictionary = drawn[k][0]; var r: Rect2 = drawn[k][1]; seen += 1
		if t.max > 0.0 and t.r.size.x > t.max + 0.5: bad.append("'%s' is %d wide in %d" % [t.s, t.r.size.x, t.max])
		if t.c is SlantButton:
			if not t.c.get_global_rect().grow(1.0).encloses(r): bad.append("'%s' leaves its button" % t.s)
		else: o.append({"r": r, "s": t.s, "in": null})
	for i in o.size():
		var a: Dictionary = o[i]; seen += int(a.in == null); if "{" in a.s: bad.append("open place in '%s'" % a.s)
		if Tx.lang == "en" and cjk(a.s) != "" and not "Language" in a.s and not "繁體中文" in a.s: bad.append("Chinese in '%s'" % a.s)
		if not see.encloses(a.r): bad.append("'%s' leaves the screen %s of %s" % [a.s.left(40), a.r, see])
		for j in range(i + 1, o.size()): var b: Dictionary = o[j]; var x: Rect2 = a.r.intersection(b.r); if x.size.x > 2.0 and x.size.y > 2.0 and not (a.s == "STREET" and b.s == "KINGS"): bad.append("'%s' and '%s' overlap by %d x %d" % [a.s.left(40), b.s.left(40), x.size.x, x.size.y])
	ok(bad.is_empty() and o.size() > 0, "%s %s" % [name, Tx.lang], "%d: %s" % [bad.size(), "\n        ".join(bad.slice(0, 6))])
func all_items(n: Node) -> Array:
	var o := []
	if n is CanvasItem: o.append(n)
	for c in n.get_children(): if not c is SubViewport: o += all_items(c)
	return o
const SHAPES := [[Vector2i(844, 390), 54.0], [Vector2i(1280, 720), -1.0], [Vector2i(1024, 768), -1.0]]
func rich() -> void:                                     # a long career: large numbers, everything open
	for i in 12: SaveGame.data.career[str(i)] = i % 3 + 1
	for c in Career.CHALLENGES: SaveGame.data.challenges[c.id] = 1
	for k: String in SaveGame.data.totals: SaveGame.data.totals[k] = 88888
	for c: String in FbCheer.ALL.slice(0, 5): SaveGame.data.cheers.got[c] = 1
	SaveGame.data.htc.best = 88; SaveGame.data.mine = {"made": true, "body": "bao", "style": 1, "traits": ["glue", "eyes", "lock", "deep"], "kit": 6, "name": 11}
	for id: String in of(Roster.LIST) + ["me"]: SaveGame.data.chars[id] = {"points": 14, "earned": 30, "up": {"defense": 8, "rebound": 8}}
func result(kind: String, n: int, win: bool) -> Dictionary:
	var home: Array = [["me", "mika", "rocco"], ["lok", "bao", "chiu"]][n % 2].slice(0, n); var away := ["imani", "bao", "chiu", "lok"].filter(func(x: String) -> bool: return not x in home).slice(0, n); var st := []
	for i in n * 2: st.append({"pts": 21, "fgm": 10, "fga": 24, "tpm": 11, "tpa": 15, "reb": 18, "ast": 14, "stl": 10, "blk": 11, "tov": 12, "dunk": 5, "perfect": 6, "touch": 0})
	var cfg := {"kind": kind, "home": home, "away": away, "level": 4, "stage": 6, "court": "macau"}; if kind == "htc": cfg.run = {"streak": 12, "me": home[0], "mates": home.slice(1), "cards": of(Career.CARDS).slice(0, 4), "seed": 3}
	var rec := Replay.new(); rec.marks = [{"tick": 5, "v": 1.0, "k": "dunk", "win": true, "who": 0}]
	var lines := [[Tx.s("line.points", [2]), Tx.s("line.points_d", [Roster.title("me")])], [Tx.s("line.chem"), Tx.s("line.chem_d", [Roster.title("me"), Roster.title("rocco"), 3])], ["★★☆", Tx.s("line.stage", [Career.goal_text(6), Tx.s("line.unmet"), 4])], [Tx.s("line.challenge"), Tx.s("line.challenge_d", [Career.challenge_title(Career.CHALLENGES[11]), Career.challenge_text(Career.CHALLENGES[11])])]]
	if kind == "world": cfg.merge({"sport": "basketball", "place": "kuniam"}); lines = Career.world_lines(cfg, {"crown": win, "gain": 30 if win else 0, "rep": 100, "opened": ["kuniam", "saivan", "hacsa"] if win else []}) + lines.slice(0, 1)
	return {"cfg": cfg, "won": win, "score": [21, 19] if win else [19, 21], "stats": st, "ids": home + away, "teams": range(n * 2).map(func(i: int) -> int: return int(i >= n)), "mvp": 0, "why": ["TARGET", "TIME", "GOLDEN"][n - 1], "rec": rec, "lines": lines, "tops": [["pts", 48, 36], ["reb", 21, 18], ["ast", 14, 12]] if win else [["tpm", 12, 11]], "tape": findings().slice(0, 3), "goal": Goals.moved({"icon": "map", "title": Tx.s("aim.court", [Tx.s("court.macau")]), "text": Tx.s("aim.by_road", [Tx.s("stage.6")]), "have": 7, "need": 12, "go": "stage", "ctx": 6}, Goals.next()) if win else Goals.moved(Goals.next(), Goals.next())}
## The end of a shooting contest, with the widest numbers.
func contest(rank: int, best: bool, mine: bool) -> Dictionary:
	var f := ShootField.new("me" if mine else "lok", 4, 7); var got := [[1, 1, 1, 1, 2], [1, 0, 1, 1, 2], [1, 1, 1, 1, 2], [0, 1, 1, 1, 2], [1, 1, 1, 1, 0]]; for u: Shootout.Turn in f.turns: u.sim.contest.pts = 24; u.sim.contest.got = got
	f.mine = {"pts": 28 if rank == 1 else 1, "got": got}; return {"cfg": {"kind": "shootout", "home": [f.me], "field": f, "court": "macau"}, "pts": f.mine.pts, "rank": rank, "new": best, "table": f.table()}
func findings() -> Array:
	var o := []
	for k: String in made()["tape_t."]: o.append({"k": k, "t": Tx.s("tape_t." + k, [12]), "d": Tx.s("tape_d." + k, [128]), "tick": 1})
	return o
func open(n: String, c: Variant, title: String) -> void:
	main.screens.go(n, c); await frames(2); await check(title, main.screens)
func _screens() -> void:
	var cards := of(Career.CARDS)
	for full in [false, true]:
		for shape: Array in SHAPES:
			root.size = shape[0]; Kit.side = shape[1]
			for lang: String in langs:
				SaveGame.data = SaveGame.DEFAULTS.duplicate(true); if full: rich()
				SaveGame.data.settings.lang = lang; SaveGame.data.settings.text = 1.4; main.apply_settings(); main.screens.next_run = {}; main.screens.who = "me" if full else "lok"; main.screens.sel = 0; var at := " %s %s" % [shape[0], "full" if full else "new"]
				main.screens.title_t = 1.0
				for s: String in ["title", "menu", "career", "htc", "duel", "setup", "rules", "chars", "challenges", "records", "settings", "keys", "mine", "wear", "cheers", "wipe", "tutorial_done", "world", "shoot", "clutch"]: await open(s, null, s + at)
				for id: String in Arts.OF: main.screens.who = id; await open("arts", null, "arts " + id + at)
				main.screens.who = "me" if full else "lok"
				for x: Array in [[1, true], [4, false]]: await open("shoot_end", contest(x[0], x[1], full), "contest %s%s" % [x, at])
				for i in Career.STAGES.size(): main.screens.who = ""; await open("stage", i, "stage %d%s" % [i, at])
				for m in [1, 2, 3]: SaveGame.data.last.mode = m; SaveGame.data.last.me = "imani" if m < 3 else "lok"; SaveGame.data.last.mates = [[], ["mika"], ["mika", "rocco"]][m - 1]; SaveGame.data.last.court = "harbor" if full else "macau"; SaveGame.data.last.def = 2; SaveGame.data.settings.level = 2; SaveGame.data.last.std = true; await open("setup", null, "setup %d%s" % [m, at])
				for k in 12: SaveGame.data.mine = {"made": true, "body": Roster.LIST[k % 6].id, "style": k % 5, "traits": [["deep", "mid", "rim", "glue"], ["eyes", "lock", "thief", "tower"], ["glass", "bolt"]][k % 3], "kit": k % 7, "name": k}; await open("mine", null, "mine %d%s" % [k, at])
				for x: Array in [["quick", 1, true], ["quick", 2, false], ["career", 3, true], ["htc", 3, true], ["htc", 3, false], ["world", 3, true], ["world", 3, false]]: await open("results", result(x[0], x[1], x[2]), "results %s%s" % [x, at])
				for k in [1, 3]: main.open_photo(result("quick", k, true)); await frames(2); await check("photo %d%s" % [k, at], main.screens); main.screens.back(); await frames(2)
				for i in 7: var fr := findings(); await open("tape", {"tape": [fr[i], fr[(i + 1) % 7], fr[(i + 2) % 7]], "cfg": {}, "rec": null}, "breakdown %d%s" % [i, at])
				for k in 7: await open("card", {"streak": k + 1, "me": "me", "mates": ["mika", "rocco"], "cards": cards.slice(0, k), "seed": k}, "card %d%s" % [k, at])
				await open("card", {"streak": 88, "me": "lok", "mates": ["mika", "rocco"], "cards": cards, "seed": 1}, "last card" + at)
				for kind: String in ["dunk", "and_one", "ankles", "assist"]: await open("clip", {"i": 1, "n": 3, "t": Replay.title({"k": kind, "win": true}), "id": "mika", "name": Roster.title("mika"), "team": 0, "score": [88, 88], "win": true}, "clip " + kind + at)
				for d: String in ["keys", "pad", "touch"]: main.input.device = d; main.cfg = Career.run_match({"streak": 88, "me": "lok", "mates": ["mika", "rocco"], "cards": [], "seed": 1}); await open("pause", null, "pause " + d + at)
				main.input.device = "keys"; main.cfg = {}
				for t: String in ["save.failed", "save.reset", "save.future", "save.backup", "code.unwritten", "code.asked", "wipe.kept", "chars.none"]: main.screens.go("none"); main.screens.toast(Tx.s(t)); await check("notice " + t + at, main.screens.top)
				main.screens.toast("")
	main.screens.toast(""); Kit.side = -1.0

# ---------------------------------------------------------------- the match display
func _hud() -> void:
	SaveGame.data = SaveGame.DEFAULTS.duplicate(true); main.set_process(false)
	for shape: Array in SHAPES:
		root.size = shape[0]; Kit.side = shape[1]
		for lang: String in langs:
			for big: float in [1.0, 1.4]:
				SaveGame.data.settings.lang = lang; SaveGame.data.settings.text = big; main.apply_settings(); var at := " %s %.1f" % [shape[0], big]; var h := main.hud
				for st in Career.STAGES.size(): main.screens.who = "lok" if not "lok" in Career.STAGES[st].away else "mika"; main.screens.play_stage(st); main.run.set_physics_process(false); await frames(1); await check("score of stage %d%s" % [st, at], h)
				var r := Career.new_run("rocco", ["mika", "bao"]); r.streak = 87; main.start_match(Career.run_match(r)); main.run.set_physics_process(false); h.set_process(false); main.view.set_process(false); var s := main.run.sim; await check("score of a run" + at, h); s.overtime = true; await check("overtime" + at, h); s.overtime = false
				for d: String in Hype.HOUSE: s.house = d; s.hype = [60.0, 30.0]; await check("rule %s%s" % [d, at], h)
				s.house = ""
				for e: Dictionary in [{"type": "BASKET", "loose": true}, {"type": "BASKET", "assist": 2, "kind": PlayerSim.Act.DUNK, "pts": 2, "swish": false}, {"type": "BASKET", "assist": 1, "kind": PlayerSim.Act.SHOT, "pts": 3, "swish": false}, {"type": "BASKET", "assist": -1, "kind": PlayerSim.Act.LAYUP, "pts": 2, "swish": false}, {"type": "BASKET", "assist": 1, "kind": PlayerSim.Act.SHOT, "pts": 2, "swish": true}, {"type": "BASKET", "assist": -1, "kind": PlayerSim.Act.LAYUP, "pts": 3, "swish": false, "three": false, "style": true}, {"type": "FIRE"}, {"type": "STOP_POINT"}, {"type": "BLOCK"}, {"type": "ANKLES"}, {"type": "FOOLED", "on": 1}, {"type": "AND_ONE"}, {"type": "FOUL", "count": 5}, {"type": "BONUS"}, {"type": "VIOLATION"}, {"type": "OUT"}, {"type": "HORN"}, {"type": "OVERTIME"}]:
					h.pops.clear(); h.tags.clear(); e.who = 0; e.team = 0; h._on(e); h._on({"type": "BONUS", "who": 0}); for p in h.pops: p.t = 0.3
					await check("call-out %s%s" % [e.type, at], h)
				h.pops.clear()
				for w: String in ["CLEAR", "NO_DRIBBLE", "TIRED", "NO_TARGET", "x"]: h.tags.clear(); h._on({"type": "REJECTED", "who": 0, "why": w}); await check("refused %s%s" % [w, at], h)
				h.tags.clear()
				for t: Array in [[0, 0.0, 0.0], [1, -20.0, 0.9], [1, 20.0, 0.0], [2, -80.0, 0.9], [2, 80.0, 0.9]]: h.timing = {"t": 0.0, "tc": t[0], "ms": t[1], "c": t[2]}; await check("timing %s%s" % [t, at], h)
				h.timing = {}; main.to_menu(); await frames()
			var tc := main.touch; tc.visible = true
			for k: float in [0.8, 1.0, 1.3]: for m: String in TouchControls.LABEL: tc.size_k = k; tc.mode = m; await check("buttons %s %.1f %s" % [m, k, shape[0]], tc)
			tc.visible = false; main.screens.tutorial(); await frames(); main.run.set_physics_process(false); main.hud.set_process(false); var co := main.coach; co.set_process(false)
			for i in Coach.STEPS.size(): for d: String in ["touch", "keys", "pad"]: main.input.device = d; co.i = i; co._show(); await check("lesson %d %s %s" % [i, d, shape[0]], main.hud)
			main.input.device = "keys"; main.to_menu(); await frames()
	Kit.side = -1.0; main.set_process(true)
