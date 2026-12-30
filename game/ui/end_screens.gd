class_name EndScreens
extends LobbyScreens
## The end of a match (CR-087 FS-07), one page for both sports. Left: how it went and what it brought. Right: the best man, the next goal and how much nearer it is, and one big button that plays on.
const LINE := 33.0
## play: [picture, words, what it does, words below]. small: [[picture, word, what it does, width], ...], from the left; the last pages of a match have at most four.
func _ending(r: Dictionary, word: String, why: String, table: Callable, best: String, play: Array, small: Array) -> void:
	var a := area(); var rw := clampf(a.size.x * 0.278, 330.0, 400.0); var rx := a.end.x - rw; var won_: bool = r.won; var x := a.position.x + 16; var foot: bool = r.cfg.get("sport", "") == "football"
	var top := Control.new(); top.mouse_filter = MOUSE_FILTER_IGNORE; add(top, Vector2(x, a.position.y)); var w := Kit.width(word, 58) + 66.0
	top.draw.connect(func() -> void: Kit.panel(top, Rect2(6, 6, w, 78), Color(0, 0, 0, 0.35)); Kit.panel(top, Rect2(0, 0, w, 78), Kit.GOLD if won_ else Color("5b6478")); Kit.text(top, word, Vector2(w / 2.0, 39), 58, Kit.INK if won_ else Color.WHITE, null, 1); Kit.text(top, "%d – %d" % [r.score[0], r.score[1]], Vector2(w + 26.0, 38), 64, Color.WHITE, Kit.num, 0))
	lab(why, Vector2(x + w + 40.0 + Kit.width("%d – %d" % [r.score[0], r.score[1]], 64, Kit.num), a.position.y + (30 if r.get("tops", []).is_empty() else 20)), 20)
	if not r.get("tops", []).is_empty():          # he has never done so much in one match (CR-139)
		var sx_ := x + w + 40.0 + Kit.width("%d – %d" % [r.score[0], r.score[1]], 64, Kit.num); var tp := TopPlate.news(r.tops, rx - sx_ - 16.0); add(tp, Vector2(sx_, a.position.y + (56.0 if why != "" else 24.0)))
		if not r.has("told"): r["told"] = true; tp.pop(0.5); main.sound.play("perfect", 0.55)
	var t := Control.new(); t.mouse_filter = MOUSE_FILTER_IGNORE; add(t, Vector2(x, a.position.y + 96)); t.draw.connect(table.bind(t, r))
	var almost := func(l: Array) -> bool: return l.size() > 2          # a goal that was nearly reached has the last line and another colour (CR-176)
	var news: Array = r.lines.filter(func(l: Array) -> bool: return not almost.call(l)); var vs_ := Met.line(SaveGame.data.met, r.cfg); if news.size() < 3 and not vs_.is_empty(): news.append(vs_)          # how it stands against their captain, when there is room (CR-211)
	var L: Array = news.slice(0, 4) + r.lines.filter(almost).slice(0, 1); var tall := a.size.y > 800.0; var gw := _grown(); var line := 45.0 if tall else LINE; var lh := 38.0 if tall else 28.0; var fs := 23 if tall else 19; var y := minf(a.position.y + (166.0 + 60.0 * r.ids.size() + 28.0 if tall else 446.0 if r.ids.size() > 4 else 350.0), a.end.y - 78.0 - L.size() * line)          # what it brought, one after the other
	for i in L.size():
		var l := Control.new(); l.mouse_filter = MOUSE_FILTER_IGNORE; add(l, Vector2(x, y + i * line)); var h: String = L[i][0]; var d: String = L[i][1]; var open_: bool = almost.call(L[i]); var hw := maxf(Kit.width(h, fs) + 34.0, 132.0 * gw); var room_ := rx - x - hw - 30.0
		l.draw.connect(func() -> void: Kit.panel(l, Rect2(0, 0, hw, lh), Kit.TEAL if open_ else Kit.GOLD, 0.3); Kit.text(l, h, Vector2(hw / 2.0, lh * 0.5), fs, Color.WHITE if open_ else Kit.INK, null, 1); Kit.text(l, d, Vector2(hw + 14.0, lh * 0.5), fs, Kit.MIST, Kit.body, 0, 4, Color(Kit.INK, 0.8), room_))
		l.modulate.a = 0.0; var tw := l.create_tween(); tw.tween_interval(0.35 + i * 0.22); tw.tween_property(l, "modulate:a", 1.0, 0.16)
	var goal: Dictionary = r.get("goal", {}); var card := 164.0 if not goal.is_empty() else 0.0; var ph := 128.0
	if best != "":
		var ch := a.size.y - ph - card - 24.0; _the_best(r, Rect2(rx, a.position.y + 30, rw, ch - 20.0), foot); _says(Quip.words(r), Rect2(rx, a.position.y + 30, rw, ch - 20.0), x + 756.0 * gw)
		var bw := minf(Kit.width(best, 22) + 40.0, rw); var b := Control.new(); b.mouse_filter = MOUSE_FILTER_IGNORE; add(b, Vector2(rx + (rw - bw) / 2.0, a.position.y)); b.draw.connect(func() -> void: Kit.panel(b, Rect2(0, 0, bw, 34), Color(Kit.INK, 0.9)); Kit.text(b, best, Vector2(bw / 2.0, 17), 22, Kit.GOLD, null, 1, 0, Kit.INK, bw - 26.0))
	if card > 0.0:
		var g: Dictionary = goal.get("then", goal); var c := GoalCard.of(goal, func() -> void: main.sound.play("ui_ok", 0.6); main.to_menu(); _follow(g), Vector2(rw, card)); add(c, Vector2(rx, a.end.y - ph - card - 16.0)); c.size = Vector2(rw, card)
	var p := _icon(play[0], play[1], Vector2(rx, a.end.y - ph - 4.0), play[2], Vector2(rw, ph), play[3] if play.size() > 3 else "", "", SPORT["football" if foot else "basketball"]); p.big = true; p.fsize = 46; first = p
	var sx := x
	for s: Array in small: var sw: float = s[3] if s.size() > 3 else 128.0; var b := _icon(s[0], s[1], Vector2(sx, a.end.y - 64.0), s[2], Vector2(sw, 60)); b.fsize = 18; sx += sw + 6.0

## Who has won does the cheer the player has chosen for him, an opponent his own (CR-189); anybody else just stands there.
func _figure(sz: Vector2, id: String, happy: bool, foot: bool, them := false) -> CharView:
	var v: CharView = WinView.new(sz) if happy else CharView.new(sz); v.football = foot
	if happy: (v as WinView).style = FbCheer.own(id) if them else Cheers.of(id)
	return v
## The best of the match, from the hips up, or all of him if his side has won and he cheers (CR-134, CR-189), and one of the others has no colour here either.
func _the_best(r: Dictionary, at: Rect2, foot: bool) -> void:
	var m := int(r.mvp); var them: bool = r.teams[m] != 0; var happy: bool = r.won != them; var sz := at.size if happy else Vector2(at.size.x, at.size.y * 1.45 + 29.0); char_view = _figure(sz, r.ids[m], happy, foot, them); char_view.bare = true
	var win := Control.new(); win.clip_contents = true; win.mouse_filter = MOUSE_FILTER_IGNORE; add(win, at.position); win.size = at.size; win.add_child(char_view); char_view.size = sz; char_view.show_char(r.ids[m])
	if them: char_view.model.dress(1); char_view.model.grey(true)
	if r.won: _icon("camera", Tx.s("photo.take"), at.end - Vector2(104.0, 68.0), main.open_photo.bind(r), Vector2(104, 64), "", "", Kit.TEAL.darkened(0.25)).fsize = 18
## He says something (CR-192): between the table and him when there is room, else over his head. left: where the table ends.
func _says(say: String, at: Rect2, left: float) -> void:
	if say == "": return
	var gap := at.position.x + 84.0 - left - 18.0; var over := gap < 250.0; var q := Quip.of(say, at.size.x - 20.0 if over else gap); var cx := at.get_center().x; var top_y := at.position.y + _seen(1.0)
	if over:
		q.position = Vector2(cx - q.size.x * 0.5, maxf(at.position.y + 10.0, top_y - q.size.y - 30.0)); if top_y - q.position.y - q.size.y < 13.0: q.free(); return          # no room over his head
		q.tip = Vector2(cx - 6.0, top_y - 7.0) - q.position
	else: q.position = Vector2(at.position.x + 84.0 - q.size.x, maxf(at.position.y + 62.0, top_y - q.size.y - 6.0)); q.tip = Vector2(cx - 74.0, minf(top_y + 14.0, at.position.y + _seen(0.93))) - q.position
	add(q, q.position); q.pop(0.9)
## Where that part of his height is in his window, from its upper edge.
func _seen(part: float) -> float: return char_view.cam.unproject_position(Vector3(0, float(Roster.by_id(char_view.id).height) * part + (0.05 if part == 1.0 else 0.0), 0)).y * char_view.size.y / float(char_view.vp.size.y)
# ---- the photo (CR-136) ----
var frame: PhotoFrame
var shooting := false
func _s_photo() -> void:
	var r: Dictionary = ctx; var c: Dictionary = r.cfg; var foot: bool = c.get("sport", "") == "football"; var a := area(); var st := main.studio; shooting = false
	var pad := Control.new(); pad.size = size; pad.gui_input.connect(func(e: InputEvent) -> void: if e is InputEventScreenDrag or e is InputEventMouseMotion and e.button_mask & MOUSE_BUTTON_MASK_LEFT: st.drag(e.relative / size.y)); add(pad, Vector2.ZERO)
	frame = PhotoFrame.of(st.party.who.map(Roster.title), FbStage.title(c.get("pitch", "areia"), "en" if Tx.en() else "zh") if foot else Tx.s("court." + c.get("court", "macau")), r.score); frame.size = size; add(frame, Vector2.ZERO)
	var x := a.position.x + 6.0; var y := size.y * 0.5 - 132.0; var said := func(b: ModeButton, k: String) -> void: b.sub = k; b.queue_redraw()
	var way := func() -> String: return Tx.s("photo.own") if st.style == "" else Tx.s("cheer." + st.style)
	var l := _icon("rings", Tx.s("photo.lens"), Vector2(x, y), func() -> void: pass, Vector2(214, 70), Tx.s("photo.lens_" + str(st.lens))); l.pressed.connect(func() -> void: st.next_lens(); said.call(l, Tx.s("photo.lens_" + str(st.lens))))
	var m := _icon("star", Tx.s("photo.style"), Vector2(x, y + 78.0), func() -> void: pass, Vector2(214, 70), way.call()); m.pressed.connect(func() -> void: st.next_style(); said.call(m, way.call()))
	if st.chars.size() > 1: _icon("versus", Tx.s("photo.place"), Vector2(x, y + 156.0), st.next_place, Vector2(214, 70), Tx.s("photo.place_sub"))
	btn(Tx.s("back"), Vector2(a.end.x - 156.0, a.position.y + 8.0), back, Vector2(150, 56)).fsize = 22
	var p := _icon("camera", Tx.s("photo.take"), Vector2(a.end.x - 236.0, size.y * 0.5 - 60.0), _shoot, Vector2(230, 112), "", "", Kit.ORANGE); p.big = true; p.fsize = 38; first = p
	var hint := lab(Tx.s("photo.hint"), Vector2(x + 8.0, a.position.y + 18.0), 20, Kit.MIST, Kit.bold); hint.add_theme_constant_override("outline_size", 8); hint.add_theme_color_override("font_outline_color", Color(Kit.INK, 0.9))
## The buttons go, the picture is drawn as finely as it can be, and comes back as it was.
func _shoot() -> void:
	if shooting: return
	shooting = true; main.sound.play("shutter", 0.9); toast_l.t = toast_l.len; var vp := get_viewport(); var was := [vp.scaling_3d_scale, vp.msaa_3d]; var away := box.get_children().filter(func(n: Node) -> bool: return n != frame and n is CanvasItem and n.visible)
	for n: CanvasItem in away: n.visible = false
	vp.scaling_3d_scale = maxf(was[0], 1.0); vp.msaa_3d = Viewport.MSAA_4X; for i in 2: await RenderingServer.frame_post_draw
	var c: Dictionary = ctx.cfg if current == "photo" else {}; var name_ := Photos.name_of(c.get("pitch", "areia") if c.get("sport", "") == "football" else c.get("court", "macau")); var web := OS.has_feature("web"); var im: Image = null
	if not web: im = vp.get_texture().get_image()
	elif not c.is_empty(): Photos.page(name_)
	vp.scaling_3d_scale = was[0]; vp.msaa_3d = was[1]; shooting = false
	if current != "photo" or main.studio == null: return
	for n: CanvasItem in away: n.visible = true
	frame.shot(); if im == null: return
	var at := Photos.give(im, name_)
	if at == "-": toast(Tx.s("photo.not"))
	elif at != "": toast(Tx.s("photo.kept", [at.get_file()]))

func _s_results() -> void:
	var r: Dictionary = ctx; var c: Dictionary = r.cfg; var home := ["home", Tx.s("main_menu"), main.to_menu]; var small := [home]
	var play := ["ball", Tx.s("res.again"), func() -> void: var n: Dictionary = c.duplicate(); n.erase("seed"); main.start_match(n)]
	match c.kind:
		"world": play = ["map", Tx.s("res.map"), main.open_map.bind(c.home[0])]
		"career":
			if r.won:
				var i := Goals.stage(); small.append(["road", Tx.s("menu.road"), func() -> void: main.to_menu(); go("career")])
				if i >= 0: play = ["road", Tx.s("res.next"), func() -> void: main.to_menu(); go("stage", i), Tx.s("stage." + str(i))]
		"htc": play = ["crown", Tx.s("res.card"), func() -> void: won = r; go("card", c.run)] if r.won else ["crown", Tx.s("res.hold"), func() -> void: main.to_menu(); go("htc")]
		"duel": small.append(["versus", FbText.s("duel.back"), func() -> void: main.to_menu(); go("duel"), 150.0])
		"clutch":
			var id: String = c.clutch; var step: int = c.step; var up: bool = r.won and step < 2; play = ["clock", Tx.s("clutch.next") if up else Tx.s("clutch.again"), _clutch.bind(id, step + int(up))]
			small.append(["clock", Tx.s("clutch.others"), func() -> void: main.to_menu(); clu = id; go("clutch"), 150.0])
	if r.get("finale", false): play = _to_end(false, c.home[0])
	if not r.get("tape", []).is_empty(): small.append(["bars", Tx.s("tape.title"), func() -> void: go("tape", r)])
	if r.rec and not r.rec.marks.is_empty(): small.append(["film", Tx.s("clips.title"), func() -> void: main.play_highlights(r.rec, r, c.get("court", "macau"))])
	var to := Records.advice(c)          # a harder or an easier one, when it is time for it
	if to != int(c.get("level", 0)): var more := to > int(c.level); small.append(["up" if more else "down", Tx.s("res.harder", [Tx.s("level." + str(to))]) if more else Tx.s("res.easier", [Tx.s("level." + str(to))]), func() -> void: SaveGame.data.settings.level = to; SaveGame.store(); var n: Dictionary = c.duplicate(); n.erase("seed"); n.level = to; n["mate_level"] = AIDirector.mate(to); main.start_match(n), 236.0])
	_ending(r, Tx.s("res.win") if r.won else Tx.s("res.loss"), Tx.s("why." + r.why), _table, Tx.s("res.mvp", [Roster.title(r.ids[r.mvp])]) if int(r.mvp) >= 0 else "", play, small)
## The way to the end (CR-195), as the big button of the results.
func _to_end(foot: bool, me: String) -> Array: return ["crown", Tx.s("res.finale"), func() -> void: main.to_menu(); go("finale", {"foot": foot, "me": me})]
## The end of the road, or of the four leagues: everybody one has played against stands round the player's man, one after the other in his own colours. A touch calls the next one.
func _s_finale() -> void:
	var foot: bool = ctx.foot; var a := area(); var tint: Color = SPORT["football" if foot else "basketball"]; var v := FinaleView.new(size); v.football = foot; var ground := Control.new(); ground.mouse_filter = MOUSE_FILTER_IGNORE; add(ground, Vector2.ZERO); ground.size = size; add(v, Vector2.ZERO); v.size = size; v.show_all(ctx.me)
	var wide := [0.0]; ground.draw.connect(func() -> void:          # what was red becomes his colour, a step with everybody who joins
		var c := Vector2(v.heads()[0].get_center().x, size.y * 0.52); var full := size.length() * 0.62; wide[0] = lerpf(wide[0], full * (0.30 + 0.70 * v.joined / (v.lot.size() - 1.0)), 0.10); Ink.plate(ground, PackedVector2Array([Vector2.ZERO, Vector2(size.x, 0), size, Vector2(0, size.y)]), Color("a3302c")); Ink.disc(ground, c, wide[0], tint)
		for i in 12: var an := TAU * i / 12.0 + v.t * 0.05; Ink.tri(ground, c, c + Vector2.from_angle(an) * wide[0], c + Vector2.from_angle(an + 0.24) * wide[0], Color(1, 1, 1, 0.10)))
	var over := Control.new(); over.mouse_filter = MOUSE_FILTER_IGNORE; add(over, Vector2.ZERO); over.size = size; var flash := [0.0]; var talk: Array = [null]
	var word := Tx.s("end.title_fb") if foot else Tx.s("end.title"); var why := Tx.s("end.sub_fb") if foot else Tx.s("end.sub"); var t: Dictionary = FbCareer.d().totals if foot else SaveGame.data.totals; var many := Tx.s("end.count", [int(t.games), FbCareer.stars() if foot else Career.stars()])
	over.draw.connect(func() -> void:
		var h: Rect2 = v.heads()[0]; var up := clampf((v.t - 0.35) / 0.30, 0.0, 1.0); var big := 1.0 + 0.5 * sin(up * PI); if up > 0.0: Glyph.draw(over, "crown", Vector2(h.get_center().x, h.position.y - 20.0 - (1.0 - up) * 60.0), 26.0 * big, Kit.GOLD, Kit.INK)
		var w := Kit.width(word, 58) + 66.0; var y := a.end.y - 84.0; Kit.panel(over, Rect2(a.position.x + 16.0, y, maxf(w, Kit.width(why, 24) + w + 60.0) if v.shot else w, 78), Color(Kit.INK, 0.92)); Kit.panel(over, Rect2(a.position.x + 16.0, y, w, 78), Kit.GOLD); Kit.text(over, word, Vector2(a.position.x + 16.0 + w / 2.0, y + 39.0), 58, Kit.INK, null, 1)
		if v.shot: Kit.text(over, why, Vector2(a.position.x + w + 36.0, y + 26.0), 24, Kit.MIST, null, 0); Kit.text(over, many, Vector2(a.position.x + w + 28.0, y + 56.0), 20, Kit.GOLD, Kit.body, 0)
		if flash[0] > 0.0: Ink.box(over, Rect2(Vector2.ZERO, size), Color(1, 1, 1, flash[0])))
	var beat := func(dt: float) -> void: flash[0] = maxf(flash[0] - dt * 1.6, 0.0); ground.queue_redraw(); over.queue_redraw()
	var tick := Timer.new(); tick.wait_time = 1.0 / 60.0; tick.autostart = true; tick.timeout.connect(func() -> void: beat.call(1.0 / 60.0)); over.add_child(tick)
	v.said.connect(func(i: int) -> void:
		if is_instance_valid(talk[0]): talk[0].queue_free()
		main.sound.play("ui_ok", 0.7); var q := Quip.beside(Tx.s("end." + str(v.lot[i])), v.heads(), i, Rect2(a.position, Vector2(a.size.x, a.size.y - 96.0))); talk[0] = q
		if q: add(q, q.position); q.pop(0.12))
	v.snapped.connect(func() -> void:
		if is_instance_valid(talk[0]): talk[0].queue_free()
		flash[0] = 1.0; main.sound.play("shutter", 0.9))
	var pad := Control.new(); pad.mouse_filter = MOUSE_FILTER_STOP; add(pad, Vector2.ZERO); pad.size = size; pad.gui_input.connect(func(e: InputEvent) -> void: if e is InputEventMouseButton and e.pressed and v.t > 0.4 and not v.shot: v.step())
	var p := btn(Tx.s("end.on"), Vector2(a.end.x - 216.0, a.end.y - 78.0), back, Vector2(210, 72), "", Kit.INK); p.fsize = 30; p.lit = Kit.INK; first = p
## The training is over (CR-114): what one can do now, what is new in defence, and straight into the first match.
const LEARNT := ["sprint", "fake", "shoot", "skill", "layup", "dunk", "pass", "ult"]
const NEW := ["guard", "block", "steal"]
func _s_tutorial_done() -> void:
	var me: String = SaveGame.data.last.me; var dev: String = main.input.device; var q := _done(Tx.s("tut.done"), true, me, true, ["ball", Tx.s("tut.play"), quick], [["home", Tx.s("main_menu"), main.to_menu], ["cone", Tx.s("tr.more"), func() -> void: main.to_menu(); go("train"), 150.0]]); var w := q.size.x; var sheet := Control.new(); sheet.mouse_filter = MOUSE_FILTER_IGNORE; add(sheet, q.position); sheet.size = q.size
	sheet.draw.connect(func() -> void:
		Kit.text(sheet, Tx.s("tut.learnt"), Vector2(4, 112), 24, Kit.GOLD, null, 0); var cw := w / 4.0
		for i in LEARNT.size():
			var r := Rect2((i % 4) * cw, 134.0 + (i / 4) * 70.0, cw - 10.0, 60.0); var k: String = LEARNT[i]; Kit.panel(sheet, r, Color(Kit.INK, 0.94)); Kit.panel(sheet, Rect2(r.position, Vector2(76, 60)), Kit.TEAL.darkened(0.18))
			Badge.mark(sheet, "star" if k == "ult" else k, r.position + Vector2(38, 30), 18.0, Color.WHITE, Kit.TEAL.darkened(0.18)); Kit.text(sheet, Tx.s("tag_.fake") if k == "fake" else Tx.s("touch." + k), r.position + Vector2(86, 30), 23, Kit.MIST, null, 0, 0, Kit.INK, r.size.x - 104.0)
		Kit.text(sheet, Tx.s("tut.guard"), Vector2(4, 304), 24, Kit.GOLD, null, 0)
		for i in NEW.size() + 1:
			var y := 326.0 + i * 54.0; var last := i == NEW.size(); var say := Tx.s("tut.clear") if last else BbTips.words(NEW[i], dev); var r := Rect2(0, y, w - 10.0, 46.0); Kit.panel(sheet, r, Color(Kit.INK, 0.9)); Kit.panel(sheet, Rect2(0, y, 64, 46), Color("35508f"))
			Badge.mark(sheet, "ball" if last else NEW[i], Vector2(32, y + 23.0), 14.0, Color.WHITE, Color("35508f")); Kit.text(sheet, say, Vector2(78, y + 23.0), 21, Kit.MIST, Kit.body, 0, 0, Kit.INK, r.size.x - 96.0))
## The training (CR-239): the nine steps, and three exercises for the defence. For the stars, or on and on at the level he plays at.
var on_and_on := true
func _s_train() -> void:
	var L: Dictionary = SaveGame.data.last; var a := area(); head(Tx.s("menu.tutorial")); char_view = CharView.new(); add(char_view, Vector2(a.position.x, a.position.y + 70.0)); char_view.size = Vector2(370.0, a.size.y - 80.0); char_view.show_char(L.me); char_view.yaw = 0.45; var x := a.position.x + 390.0; var y := a.position.y + 78.0; var w := a.end.x - x
	var court: String = L.court if Career.court_open(L.court) else "macau"; var h := minf((a.end.y - y - 58.0) / 2.0, 300.0)
	for i in BbDrill.LIST.size() + 1:
		var b: DrillTile
		if i == 0: b = DrillTile.of("basic", Tx.s("tr.basic"), Tx.s("menu.tutorial_sub"), 0, [], Tx.s("tr.did") if SaveGame.data.flags.tutorial else "", tutorial)
		else: var k: Dictionary = BbDrill.LIST[i - 1]; var n := BbDrill.best(k.id); b = DrillTile.of(k.id, Tx.s("tr." + k.id), Tx.s("tr_d." + k.id), BbDrill.stars(k.id, n), k.stars, Tx.s("tr.best", [n]), func() -> void: main.sound.play("ui_ok", 0.6); main.start_match(BbDrill.cfg(k.id, L.me, court, on_and_on)))
		add(b, Vector2(x + (i % 2) * w / 2.0, y + (i / 2) * h)); b.size = Vector2(w / 2.0 - 8.0, h - 10.0); if i == int(SaveGame.data.flags.tutorial): first = b
	var by := a.end.y - 46.0; for j in 2: var t := btn([Tx.s("tr.endless"), Tx.s("tr.stars")][j], Vector2(x + j * 190.0, by), func() -> void: on_and_on = j == 0; go("train"), Vector2(182.0, 44)); t.on = on_and_on == (j == 0); t.fsize = 21
	lab(Tx.s("tr.free", [Tx.s("level." + str(int(SaveGame.data.settings.level)))]) if on_and_on else Tx.s("tr.about"), Vector2(x + 392.0, by), 17, Kit.MIST, null, w - 392.0)
func _s_train_done() -> void:
	var r: Dictionary = ctx; var d: Dictionary = r.drill; var id: String = r.cfg.drill; var me: String = r.cfg.home[0]; var word := Tx.s("tr." + id)
	var q := _done(word, d.stars > 0, me, d.stars > 0, ["cone", Tx.s("tr.again"), func() -> void: main.start_match(BbDrill.cfg(id, me, r.cfg.court))], [["home", Tx.s("main_menu"), main.to_menu], ["cone", Tx.s("tr.back"), func() -> void: main.to_menu(); go("train"), 150.0]])
	_beside(word, Tx.s("tr.times", [r.n]), Tx.s("tr.record") if d.record else "", q); add(DrillSheet.after(id, r.n, BbDrill.by_id(id).stars, Tx.s("tr.best", [d.best]), Tx.s("tr.point", [Roster.title(me), d.points]) if d.points > 0 else "", Vector2(q.size.x, 330.0)), q.position + Vector2(0, 108.0))
## The shooting contest is over: the place, the points, everybody's balls, and once more (CR-114).
func _s_shoot_end() -> void:
	var r: Dictionary = ctx; field = r.cfg.field; var won_: bool = r.rank == 1; var word := Tx.s("shoot.first") if won_ else Tx.s("shoot.place", [r.rank]); var q := _done(word, won_, r.cfg.home[0], won_, ["rings", Tx.s("shoot.again"), _begin], [["home", Tx.s("main_menu"), main.to_menu], ["man", Tx.s("shoot.others"), func() -> void: main.to_menu(); go("shoot"), 150.0]])
	_beside(word, Tx.s("shoot.pts", [r.pts]), Tx.s("shoot.new") if r.new else "", q)
	var h := minf((q.size.y - 100.0 - 88.0) / 4.0 - 12.0, 96.0); board = Control.new(); board.mouse_filter = MOUSE_FILTER_IGNORE; add(board, q.position + Vector2(0, 100.0)); board.draw.connect(_rows.bind(board, q.size.x, h, 12.0))
## What the pages at the end of something small have in common (CR-114, CR-116): the word on its plate, he himself, one big button and a few small ones. play: [picture, words, what it does]; small: [[picture, word, what it does, width], ...]. Returns the room at the left of him, plate included.
func _done(word: String, good: bool, me: String, happy: bool, play: Array, small: Array, foot := false) -> Rect2:
	var a := area(); var rw := clampf(a.size.x * 0.278, 330.0, 400.0); var rx := a.end.x - rw; var ph := 128.0; var x := a.position.x + 16.0; var bw := Kit.width(word, 58) + 66.0
	var top := Control.new(); top.mouse_filter = MOUSE_FILTER_IGNORE; add(top, Vector2(x, a.position.y)); top.draw.connect(func() -> void: Kit.panel(top, Rect2(6, 6, bw, 78), Color(0, 0, 0, 0.35)); Kit.panel(top, Rect2(0, 0, bw, 78), Kit.GOLD if good else Color("5b6478")); Kit.text(top, word, Vector2(bw / 2.0, 39), 58, Kit.INK if good else Color.WHITE, null, 1))
	var ch := a.size.y - ph - 24.0; var sz := Vector2(rw, ch if happy else ch * 1.2); char_view = _figure(sz, me, happy, foot); var win := Control.new(); win.clip_contents = true; win.mouse_filter = MOUSE_FILTER_IGNORE; add(win, Vector2(rx, a.position.y)); win.size = Vector2(rw, ch); win.add_child(char_view); char_view.size = sz; char_view.show_char(me)
	var p := _icon(play[0], play[1], Vector2(rx, a.end.y - ph - 4.0), play[2], Vector2(rw, ph), "", "", SPORT["football" if foot else "basketball"]); p.big = true; p.fsize = 42; first = p; var sx := x
	for s: Array in small: var sw: float = s[3] if s.size() > 3 else 128.0; _icon(s[0], s[1], Vector2(sx, a.end.y - 64.0), s[2], Vector2(sw, 60)).fsize = 18; sx += sw + 6.0
	return Rect2(x, a.position.y, rx - x - 34.0, a.size.y)
## How many, to the right of the plate, and whether that is his best.
func _beside(word: String, many: String, best: String, q: Rect2) -> void:
	var c := Control.new(); c.mouse_filter = MOUSE_FILTER_IGNORE; add(c, q.position); var x := Kit.width(word, 58) + 92.0
	c.draw.connect(func() -> void:
		Kit.text(c, many, Vector2(x, 39), 50, Color.WHITE, null, 0)
		if best != "": var nw := Kit.width(best, 20) + 34.0; var nx := minf(x + 18.0 + Kit.width(many, 50), q.size.x - nw); Kit.panel(c, Rect2(nx, 24, nw, 32), Kit.ORANGE, 0.3); Kit.text(c, best, Vector2(nx + nw / 2.0, 40), 20, Color.WHITE, null, 1))
