class_name Screens
extends Control
## Every menu outside play. go(name) rebuilds the screen; the match demo keeps running behind.
var way_out: SlantButton                    # "back" of this page
var main: Main
var current := "none"
var ctx: Variant = null
var box: Control
var first: Control
var char_view: CharView
var toast_l := {"t": 9.0, "s": "", "len": 3.2, "col": Kit.INK}
var title_t := 0.0
var top := Control.new()
const LEVELS := 5

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE; process_mode = PROCESS_MODE_ALWAYS
	top.mouse_filter = MOUSE_FILTER_IGNORE; top.z_index = 50; add_child(top); top.draw.connect(_draw_top); add_child(Faces.new())
	get_viewport().size_changed.connect(func() -> void: if current != "none": go(current, ctx))
func toast(s: String, len := 3.2, col := Kit.INK) -> void: toast_l = {"t": 0.0, "s": s, "len": len, "col": col}
func _draw_top() -> void:
	if toast_l.t >= toast_l.len or toast_l.s == "": return
	var w := clampf(Kit.width(toast_l.s, 20) + 60.0, 320.0, size.x - 40.0); var in_: float = smoothstep(0.0, 0.14, toast_l.t) * (1.0 - smoothstep(toast_l.len - 0.2, toast_l.len, toast_l.t))
	var r := Rect2(size.x / 2 - w / 2, size.y - 96 if current == "none" else lerpf(-60.0, Kit.safe(self).position.y + 8.0, in_), w, 48)          # over a page it comes in at the top, where nothing is chosen
	Kit.panel(top, r, Color(toast_l.col, 0.96)); Kit.text(top, toast_l.s, r.get_center(), 20, Kit.MIST, null, 1, 0, Kit.INK, w - 40.0); if current != "none": Kit.frame(top, r, Kit.GOLD, 2.0)
func _process(dt: float) -> void: toast_l.t += dt; title_t += dt; top.queue_redraw(); if current != "none": queue_redraw()

func go(n: String, c: Variant = null) -> void:
	if box: box.queue_free(); box = null
	if n != current and toast_l.t > 0.1 and toast_l.len <= 3.2: toast_l.t = toast_l.len          # said about the page before
	var seen := char_view.yaw if n == current and is_instance_valid(char_view) and not char_view is HeroView else NAN          # the same page again, after a choice: he still shows the side one was looking at
	current = n; ctx = c; first = null; char_view = null; visible = true; queue_redraw()
	if OS.has_feature("web"): JavaScriptBridge.eval("document.documentElement.dataset.page = %s" % JSON.stringify(n))          # which page is open: a whole match can be played by touch and checked from outside (UI-003)
	if n == "none": return
	size = get_viewport_rect().size; box = Control.new(); box.mouse_filter = MOUSE_FILTER_IGNORE; add_child(box); box.size = size
	call("_s_" + n); _spread()
	if char_view and not char_view is HeroView:          # he turns with the finger (CR-148)
		if not is_nan(seen): char_view.yaw = seen
		var pad := HeroPad.over(char_view, true, Rect2(char_view.position, char_view.size)); box.add_child(pad); box.move_child(pad, char_view.get_index() + 1)
	if first: first.call_deferred("grab_focus")
func _pitch() -> String: return "areia"          # where football is played (FbScreens knows)
func back() -> void:
	main.sound.play("ui_back", 0.6)
	match current:
		"title", "none": pass
		"results", "tutorial_done", "train_done": main.to_menu()
		"settings": go("pause" if main.paused else "menu")
		"mates": go(ctx)
		"menu": go("title")
		"keys", "wipe": go("settings")
		"finale": go("fb_league" if ctx.foot else "career")
		"pause": main.resume()
		_: go("menu")

# ---------------------------------------------------------------- building blocks
func area() -> Rect2: return Kit.safe(self)
## A tablet is a third higher than these pages were drawn for: what stands between the head line and what lies at the bottom is spread over the height, or the lower half would be empty (CR-210).
const TALL := ["records", "chars", "cheers", "wear", "mine", "htc", "fb_hold", "fb_chars", "fb_records", "fb_feats"]
const SPREAD := 1.45
func _spread() -> void:
	var a := area(); if a.size.y <= 800.0 or not current in TALL: return
	var y0 := a.position.y + 70.0; var end := a.end.y - 12.0; var low := y0; var l: Array[Control] = []
	for c: Control in box.get_children():
		if c == char_view or c.position.y < y0: continue
		if c.position.y > a.end.y - 160.0: end = minf(end, c.position.y - 24.0)
		else: l.append(c); low = maxf(low, c.position.y + (c.size.y if c.size.y > 0.0 else 150.0))          # a list that only draws has no size
	var f := clampf((end - y0) / maxf(low - y0, 1.0), 1.0, SPREAD)
	for c in l:
		var h := c.size.y; c.position.y = y0 + (c.position.y - y0) * f; var small: bool = c is SlantButton and c.face != "" and c.size.x < 160.0          # a face takes its share of the width by the height: the name beside it would have to shrink
		if not small and c is Button and not c is BallButton or c is SetRow or c is Badge or c is TraitTile or c is Swatch: c.size.y = h * f
		else: c.position.y += h * (f - 1.0) * 0.5
func add(c: Control, at: Vector2) -> Control: c.position = at; box.add_child(c); return c
func btn(t: String, at: Vector2, cb: Callable, sz := Vector2(320, 60), sub := "", tint := Kit.INK) -> SlantButton:
	var b := SlantButton.make(t, func() -> void: main.sound.play("ui_ok", 0.6); cb.call(), sz, sub, tint); add(b, at); b.size = sz
	b.focus_entered.connect(func() -> void: main.sound.play("ui", 0.25))
	if first == null: first = b
	return b
func _icon(k: String, t: String, at: Vector2, cb: Callable, sz: Vector2, sub := "", note := "", tint := Kit.INK) -> ModeButton:
	var b := ModeButton.of(k, t, func() -> void: main.sound.play("ui_ok", 0.6); cb.call(), sz, sub, note, tint); add(b, at); b.size = sz; b.focus_entered.connect(func() -> void: main.sound.play("ui", 0.25)); return b
func lab(t: String, at: Vector2, sz := 22, col := Kit.MIST, f: Font = null, w := 0.0) -> Label:
	var l := Label.new(); l.text = t; l.add_theme_font_override("font", f if f else Kit.body); l.add_theme_font_size_override("font_size", sz); l.add_theme_color_override("font_color", col)
	if w > 0: l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if Tx.en() else TextServer.AUTOWRAP_ARBITRARY; l.custom_minimum_size.x = w
	add(l, at)
	if w > 0: l.size = Vector2(w, 0)
	return l
## A line, or several, centred on the screen.
func mid(t: String, y: float, w: float, sz := 22, col := Kit.MIST, f: Font = null, x := size.x / 2) -> void: lab(t, Vector2(x - w / 2, y), sz, col, f, w).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
func head(t: String) -> void:
	var a := area(); lab(t, a.position + Vector2(20, 2), 40, Kit.MIST, Kit.bold); var b := btn(Tx.s("back"), Vector2(a.end.x - 130, a.position.y + 4), back, Vector2(130, 48)); b.fsize = 20; first = null; way_out = b

func _draw() -> void:
	if current == "none": return
	var full := Rect2(Vector2.ZERO, size)
	match current:
		"title":
			draw_colored_polygon(PackedVector2Array([Vector2(0, 0), Vector2(size.x * 0.60, 0), Vector2(size.x * 0.40, size.y), Vector2(0, size.y)]), Color(Kit.INK, 0.90)); draw_colored_polygon(PackedVector2Array([Vector2(size.x * 0.60, 0), Vector2(size.x * 0.615, 0), Vector2(size.x * 0.415, size.y), Vector2(size.x * 0.40, size.y)]), Kit.ORANGE)
			var a := area(); var x := a.position.x + 36; var y := size.y * 0.26
			Kit.text(self, "STREET", Vector2(x + 26, y), 118, Kit.MIST, Kit.num, 0); Kit.text(self, "KINGS", Vector2(x, y + 104), 132, Kit.ORANGE, Kit.num, 0); Kit.text(self, Tx.s("title.sub"), Vector2(x, y + 196), 25, Kit.GOLD, null, 0)
			Kit.text(self, Tx.s("title.start"), Vector2(x, size.y * 0.80), 24, Color(Kit.MIST, 0.55 + 0.45 * sin(title_t * 3.0)), null, 0); Kit.text(self, version(), Vector2(x, a.end.y - 14), 17, Color(Kit.MIST, 0.6), null, 0)
		"photo": pass
		"clip", "fb_clip": draw_rect(Rect2(0, 0, size.x, 54), Kit.INK); var bar := size.y - Kit.safe(self).end.y + 46.0; draw_rect(Rect2(0, size.y - bar, size.x, bar), Kit.INK)
		_: draw_rect(full, Color(Kit.INK, 0.80 if current in ["menu", "pause", "results", "fb_results"] else 0.89))          # signs of the court behind it stood between the words

func _input(e: InputEvent) -> void:
	if current != "none" and is_instance_valid(way_out) and way_out.is_inside_tree() and get_viewport().gui_get_focus_owner() == null and ["ui_left", "ui_right", "ui_up", "ui_down"].any(func(d: String) -> bool: return e.is_action_pressed(d)):          # nothing is chosen on this page yet: the way out is (CR-232)
		way_out.grab_focus(); get_viewport().set_input_as_handled(); return
	if current == "title" and title_t > 0.4 and (e is InputEventKey and e.pressed or e is InputEventMouseButton and e.pressed or e is InputEventScreenTouch and e.pressed or e is InputEventJoypadButton and e.pressed):
		get_viewport().set_input_as_handled(); main.sound.play("ui_ok"); go("menu")

# ---------------------------------------------------------------- screens
func _s_title() -> void: title_t = 0.0
## A row with everybody in it may be wider than the rest of its page: seven need more than six.
func row_w(x: float, w: float) -> float: return maxf(w, minf(area().end.x - x - 10.0, 137.0 * people().size()))
## Everybody one can play as, in one row (CR-226). Is there no room for all the names, whoever is chosen has his and the others show their faces.
func who_row(me: String, at: Vector2, w: float, high: float, cb: Callable) -> void:
	var ppl := people(); var n := maxi(ppl.size(), 6); var x := at.x; var wide := w / n >= 130.0; var mine := w / n if wide else clampf(w * 0.15, 136.0, 176.0); var rest := w / n if wide else (w - mine) / (n - 1)
	for c: Dictionary in ppl:
		var on_: bool = c.id == me; var cw := mine if on_ else rest; var b := btn(Roster.title(c.id), Vector2(x, at.y), cb.bind(c.id), Vector2(cw - 6.0, high)) if wide or on_ else tile(c.id, Vector2(x, at.y), Vector2(cw - 5.0, high), cb.bind(c.id)); x += cw
		b.face = c.id; b.fsize = 20; b.on = on_; if on_: first = b
## The same in several rows of per: faces only, unless there is room for the names.
func who_grid(ids: Array, me: String, at: Vector2, w: float, per: int, high: float, cb: Callable, named := false) -> float:
	var cw := w / per
	for i in ids.size(): var b := tile(ids[i], at + Vector2((i % per) * cw, (i / per) * (high + 7.0)), Vector2(cw - 7.0, high), cb.bind(ids[i])); b.named = named; b.on = ids[i] == me; if b.on: first = b
	return ceilf(float(ids.size()) / per) * (high + 7.0)
func tile(id: String, at: Vector2, sz: Vector2, cb: Callable) -> FaceTile:
	var b := FaceTile.new(); b.face = id; b.label = Roster.title(id); b.named = false; b.custom_minimum_size = sz; b.pressed.connect(func() -> void: main.sound.play("ui_ok", 0.6); cb.call()); add(b, at); b.size = sz; b.focus_entered.connect(func() -> void: main.sound.play("ui", 0.25)); return b
static func ids_of(l: Array) -> Array: return l.map(func(c: Dictionary) -> String: return c.id)
func people() -> Array: return Roster.LIST + ([MyPlayer.data()] if MyPlayer.made() else [])      # everyone the player can control
func mates_for(me: String, n: int) -> Dictionary:           # balanced default line-ups by size
	var who_ := me; if me == MyPlayer.ID: me = MyPlayer.look()
	var small := ["lok", "mika", "ning", "hoi"]; var wing := ["rocco", "imani", "nuno", "sena"]; var big := ["chiu", "bao", "teo", "lou"]; var home := [who_]; var away := []
	for g: Array in [small, wing, big]:
		var other: Array = g.duplicate(); other.erase(me); other.shuffle(); if not me in g: home.append(other.pop_back())
		away.append(other[0])
	if n < 3: home = home.slice(0, n)
	if n == 1: away = [away[[small, wing, big].find_custom(func(g: Array) -> bool: return me in g)]]
	elif n == 2: away = [away[0], away[2]] if home[1] in big or me in big else [away[0], away[1]]
	return {"home": home, "away": away}

func _s_setup() -> void:
	var L: Dictionary = SaveGame.data.last; var a := area(); head(Tx.s("menu.quick")); var d := Roster.by_id(L.me)
	char_view = CharView.new(Vector2(360, 560)); add(char_view, Vector2(a.position.x + 6, size.y - 580)); char_view.size = Vector2(360, 560); char_view.show_char(L.me)
	var x := a.position.x + 370
	var rw := clampf(a.end.x - x - 540.0, 290.0, 620.0); var rx := a.end.x - rw          # the choices at the right; the faces have what is left
	who_grid(ids_of(people()), L.me, Vector2(x, a.position.y + 72), minf(rx - x - 8.0, 760.0), 7 if MyPlayer.made() else 6, 64.0, func(id: String) -> void: L.me = id; go("setup"))
	var y := a.position.y + 220; lab(Roster.title(d.id) + Tx.s("gap") + "#%d" % d.num, Vector2(x, y), 30, Kit.GOLD, Kit.bold); lab(Roster.tag(d.id), Vector2(x, y + 42), 19)
	_bars(["speed", "handle", "passing", "mid", "three", "layup", "dunk", "defense", "block", "rebound"].map(func(k: String) -> Array: return [Tx.s("rate." + k), d[k]]), Vector2(x, y + 82))
	var ry := a.position.y + 74; var three := rw > 460.0          # a telephone is wide enough to show every choice (CR-103)
	for m: int in [3, 2, 1]:
		var b := btn(Tx.s("versus", [m]), Vector2(rx + ((3 - m) * rw / 3.0 if three else 0.0), ry), func() -> void: L.mode = m; go("setup"), Vector2(rw / 3.0 - 6.0 if three else rw, 58), "" if three else Tx.s("mode." + str(m))); b.on = L.mode == m; b.fsize = 24 if three else 22; if not three: ry += 66
	if three: ry += 62; lab(Tx.s("mode." + str(int(L.mode))), Vector2(rx + 4, ry), 18, Color(Kit.MIST, 0.8), Kit.body, rw); ry += 34
	ry += 8; choose(Tx.s("level"), rx, ry, Tx.row("level.", range(LEVELS)), SaveGame.data.settings.level, func(i: int) -> void: SaveGame.data.settings.level = i, rw); ry += 60
	ry -= 6; var tm := RuleSet.TIMES; choose(Tx.s("setup.time"), rx, ry, tm.map(func(t: int) -> String: return Tx.s("minutes", [t / 60])), maxi(tm.find(int(L.time)), 0), func(i: int) -> void: L.time = tm[i], rw); ry += 60
	var tg := RuleSet.TARGETS; choose(Tx.s("setup.target"), rx, ry, tg.map(func(t: int) -> String: return Tx.s("setup.target_n", [t])), maxi(tg.find(int(L.target)), 0), func(i: int) -> void: L.target = tg[i], rw); ry += 60
	choose(Tx.s("setup.ratings"), rx, ry, [Tx.s("setup.trained"), Tx.s("setup.standard")], int(L.std), func(i: int) -> void: L.std = i == 1, rw); ry += 60
	var tall := a.size.y > 800.0; var lx := rx - x - 14.0          # a tablet: a large picture, the team-mates with their names, the tactics at the right (CR-178)
	var odd := RuleSet.odd(RuleSet.agreed(L)); var nm := RuleSet.name_of(L); lab(Tx.s("house_d.std") if odd.is_empty() else (Tx.s("house_d." + L.house) if odd == ["house." + L.house] else RuleSet.words(odd)), Vector2(x, a.position.y + (850.0 if tall else 638.0)), 18, Kit.GOLD)
	var lw := 108.0 if Tx.en() else 86.0; lab(Tx.s("setup.house"), Vector2(rx + 4, ry + 10), 20); var rb := btn((Tx.s("agreed." + nm) if nm != "" else (RuleSet.words(odd) if odd.size() == 1 else Tx.s("agreed.own"))) + Tx.s("gap") + "▶", Vector2(rx + lw, ry), func() -> void: go("rules"), Vector2(rw - lw, 50)); rb.fsize = 20
	var fy := a.position.y + 474; var shut := Stage.COURTS.keys().filter(func(c: String) -> bool: return not Career.court_open(c))
	place_card(Stage.COURTS.keys(), L.court, Vector2(x, fy), Vector2(lx, 244) if tall else Vector2(262, 158), func(c: String) -> void: L.court = c, func(c: String) -> String: return Tx.s("court." + c), "" if shut.is_empty() else Tx.s("court.next", [Career.COURT_NEED[shut[0]], Tx.s("court." + shut[0])]), shut)
	var nw := 88.0 if Tx.en() else 62.0; if tall: nw = lw
	var tx := rx if tall else x + 270.0; var ty := ry + 60.0 if tall else fy; var tw := rw if tall else 250.0; choose(Tx.s("tactic.off"), tx, ty, Tx.row("off.", range(3)), int(L.off), func(k: int) -> void: L.off = k, tw, nw)
	if L.mode > 1:
		var row := MateRow.of(others(L.me), L.mates, L.mode - 1, three or tall, func(k: Array) -> void: main.sound.play("ui_ok", 0.6); L.mates = k); row.more = func() -> void: main.sound.play("ui_ok", 0.6); go("mates", "setup")
		add(row, Vector2(x, fy + 258) if tall else (Vector2(rx, ry + 62) if three else Vector2(x + 270, fy + 108))); row.size = Vector2(lx, 106) if tall else (Vector2(rw, 106) if three else Vector2(250, 50))
	choose(Tx.s("tactic.def"), tx, ty + (60.0 if tall else 54.0), Tx.row("def.", range(3)), int(L.def), func(k: int) -> void: L.def = k, tw, nw)
	btn(Tx.s("setup.start"), Vector2(a.end.x - 300, a.end.y - 78), quick, Vector2(300, 76), "", Kit.TEAL).fsize = 32

## All who may play along, with their names (CR-226). ctx: the page it was opened from.
func _s_mates() -> void:
	var foot: bool = ctx == "fb_setup"; var L: Dictionary = SaveGame.data.last; var a := area(); head(Tx.s("setup.mates")); var most := 2 if foot else maxi(int(L.mode) - 1, 1); var ids := others(L.me); var got: Array = (FbCareer.d().mates if foot else L.mates).filter(func(m: String) -> bool: return m in ids).slice(0, most)
	var x := a.position.x + 20.0; var w := a.size.x - 40.0; var y := a.position.y + 84.0; lab(Tx.s("mates.pick", [most]), Vector2(x, y), 22, Kit.MIST, null, w - 320.0); y += 48.0; var from := box.get_child_count(); var h := minf((a.end.y - 100.0 - y) / 2.0 - 7.0, 230.0)
	who_grid(ids, "", Vector2(x, y), w, 6, h, func(id: String) -> void:
		if id in got: got.erase(id)
		else:
			got.append(id); if got.size() > most: got.pop_front()
		if foot: FbCareer.d().mates = got.duplicate()
		else: L.mates = got.duplicate()
		for b: Node in box.get_children(): if b is FaceTile: b.on = b.face in got; b.queue_redraw(), true)
	for b: Node in box.get_children().slice(from):
		if b is FaceTile:
			b.on = b.face in got
			if first == null or b.on and not first.on: first = b
	btn(Tx.s("mates.done"), Vector2(a.end.x - 300, a.end.y - 78), back, Vector2(300, 76), "", Kit.TEAL).fsize = 32
## The place to play at, as a picture (CR-096). ids: all of them; shut: those that are not open yet; note: what opens the next one.
func place_card(ids: Array, now: String, at: Vector2, sz: Vector2, cb: Callable, name_: Callable, note := "", shut: Array = [], pre := "") -> PlaceCard:
	var open := ids.filter(func(c: String) -> bool: return not c in shut); var c := PlaceCard.new(); c.n = open.size(); c.all = ids.size(); c.note = note; c.fsize = 24; c.i = maxi(open.find(now), 0)
	var show := func() -> void: c.id = pre + open[c.i]; c.label = name_.call(open[c.i]); c.accessibility_name = c.label; c.queue_redraw()
	c.pressed.connect(func() -> void:
		main.sound.play("ui_ok", 0.6)
		if open.size() < 2: toast(note); return
		c.i = (c.i + 1) % open.size(); show.call(); cb.call(open[c.i]))
	show.call(); add(c, at); c.size = sz; return c
## The bars of what he can do: [name, 0..100], in columns.
func _bars(rt: Array, at: Vector2, cols := 2, step := 258.0, line := 32.0) -> void:
	var bx := 48.0
	for r: Array in rt: bx = maxf(bx, Kit.width(r[0], 18, Kit.body) + 8.0)
	var bw := step - 60.0 - bx; var c := Control.new(); c.mouse_filter = MOUSE_FILTER_IGNORE; add(c, at)
	c.draw.connect(func() -> void:
		for i in rt.size():
			var p := Vector2((i % cols) * step, (i / cols) * line); Kit.text(c, rt[i][0], p + Vector2(0, 12), 18, Kit.MIST, Kit.body, 0); Kit.panel(c, Rect2(p + Vector2(bx, 5), Vector2(bw, 13)), Color(1, 1, 1, 0.14), 0.5); Kit.panel(c, Rect2(p + Vector2(bx, 5), Vector2(bw * rt[i][1] / 100.0, 13)), Kit.TEAL if rt[i][1] < 80 else Kit.ORANGE, 0.5); Kit.text(c, str(int(rt[i][1])), p + Vector2(step - 52.0, 12), 21, Color.WHITE, Kit.num, 0))
## A name, then every choice side by side when all of them can be read there; else one after the other.
func choose(name_: String, x: float, y: float, opts: Array, i: int, cb: Callable, w := 290.0, lw := 0.0, dots: Array = []) -> SlantButton:
	if lw <= 0.0: lw = 108.0 if Tx.en() else 86.0
	if opts.any(func(o: String) -> bool: return Kit.width(o, 19) + (14.0 if dots.is_empty() else 38.0) > (w - lw - 11.0) / opts.size()): return pick(name_, x, y, opts, i, cb, w, lw)
	lab(name_, Vector2(x + 4, y + 11), 20); var r := SetRow.of(SetRow.Kind.PICK, opts, i, func(k: int) -> void: main.sound.play("ui_ok", 0.6); cb.call(k)); r.fsize = 19; r.dots = dots; add(r, Vector2(x + lw, y)); r.size = Vector2(w - lw, 50.0); r.focus_entered.connect(func() -> void: main.sound.play("ui", 0.25)); return r
## A one-line chooser: name, then a button that cycles through the options.
func pick(name_: String, x: float, y: float, opts: Array, i: int, cb: Callable, w := 290.0, lw := 0.0) -> SlantButton:
	if lw <= 0.0: lw = 108.0 if Tx.en() else 86.0      # room for the name
	lab(name_, Vector2(x + 4, y + 10), 20); var st := {"i": clampi(i, 0, opts.size() - 1)}; var b: SlantButton
	b = btn(opts[st.i] + Tx.s("gap") + "▶", Vector2(x + lw, y), func() -> void: st.i = (st.i + 1) % opts.size(); b_set(st, opts); cb.call(st.i), Vector2(w - lw, 50)); b.fsize = 20; st.b = b; return b
func b_set(st: Dictionary, opts: Array) -> void: st.b.label = opts[st.i] + Tx.s("gap") + "▶"; st.b.queue_redraw()

static func _house(h: String) -> String: return h if h != "" else "std"
## Who plays in the quick match: the team-mates that were chosen, whoever is missing from the balanced line-up, and against them those who are left.
func lineup() -> Dictionary:
	var L: Dictionary = SaveGame.data.last; var t := mates_for(L.me, L.mode); var n := int(L.mode); var all := others(L.me); var got: Array = L.mates.filter(func(m: String) -> bool: return m in all).slice(0, n - 1)
	if got.is_empty(): return t
	all.shuffle(); var home: Array = [L.me] + got
	for m: String in t.home.slice(1) + all: if home.size() < n and not m in home: home.append(m)
	return {"home": home, "away": all.filter(func(i: String) -> bool: return not i in home).slice(0, n)}
## Everybody who can play with or against him: not himself, nor the one the own player is made from.
static func others(me: String) -> Array: var twin := twin_of(me); return Roster.LIST.map(func(c: Dictionary) -> String: return c.id).filter(func(c: String) -> bool: return c != twin)
static func twin_of(me: String) -> String: return MyPlayer.look() if me == MyPlayer.ID else me
func quick() -> void:
	var L: Dictionary = SaveGame.data.last; var t := lineup(); var home: Array = t.home; var away: Array = t.away
	if not Career.court_open(L.court): L.court = "macau"
	SaveGame.store()
	main.start_match({"kind": "quick", "home": home, "away": away, "level": SaveGame.data.settings.level, "mate_level": AIDirector.mate(SaveGame.data.settings.level), "rules": RuleSet.agreed(L), "court": L.court})
func practice() -> void: main.start_match({"kind": "practice", "home": [SaveGame.data.last.me, "mika" if SaveGame.data.last.me != "mika" else "lok"], "away": [], "level": 1, "rules": RuleSet.make("court"), "court": SaveGame.data.last.court})
func tutorial() -> void: main.start_match({"kind": "tutorial", "home": [SaveGame.data.last.me, "imani" if SaveGame.data.last.me != "imani" else "rocco"], "away": [], "level": 1, "rules": RuleSet.make("practice"), "court": SaveGame.data.last.court})

func _s_pause() -> void:
	var c := size / 2 + Vector2(-170, -190); mid(Tx.s("pause.title"), c.y - 20, 340, 44, Kit.MIST, Kit.bold); var y := c.y + 56
	var lose := Tx.s("pause.loses", [main.cfg.run.streak]) if main.cfg.get("kind", "") in ["htc", "hold"] else ""
	btn(Tx.s("pause.resume"), Vector2(c.x, y), main.resume, Vector2(340, 62), "", Kit.TEAL)
	btn(Tx.s("pause.restart"), Vector2(c.x, y + 74), main.restart, Vector2(340, 62), lose); btn(Tx.s("menu.settings"), Vector2(c.x, y + 148), func() -> void: go("settings"), Vector2(340, 62)); btn(Tx.s("pause.leave"), Vector2(c.x, y + 222), main.leave, Vector2(340, 62), lose, Kit.RED)
	lab(FbText.s("tip." + main.input.device) if main.fb else Tx.s("help." + main.input.device), Vector2(size.x / 2 - 580, size.y - 86), 19, Kit.MIST, null, 1160).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

## The table of a match on a tablet: so much larger are its words, and so high its rows, or the lower half of the page would be empty (CR-214). On a phone 1 and 48.
func _grown() -> float: var a := area(); return 1.0 if a.size.y <= 800.0 else clampf((a.size.x - clampf(a.size.x * 0.278, 330.0, 400.0) - 50.0) / 756.0, 1.0, 1.16)
func _row_step() -> float: return 48.0 if area().size.y <= 800.0 else 60.0
func _table(c: Control, r: Dictionary) -> void:
	var cols := Tx.row("col.", ["pts", "fg", "tp", "reb", "ast", "stl", "blk", "tov"]); var g := _grown(); var st := _row_step(); var up := 20.0 if st == 48.0 else st * 0.5 - 3.0; var y := 12.0; var w := 74.0 * g; var x0 := 190.0 * g
	for i in cols.size(): Kit.text(c, cols[i], Vector2(x0 + i * w, y), int(18.0 * g), Kit.GREY)
	y += st - 14.0
	for tm in 2:
		for i in r.ids.size():
			if r.teams[i] != tm: continue
			var s: Dictionary = r.stats[i]; Kit.panel(c, Rect2(0, y - up, x0 + 7 * w + 44, st - 6.0), Color(Kit.GOLD if i == 0 else Kit.TEAM[tm], 0.24)); Kit.panel(c, Rect2(0, y - up, 14, st - 6.0), Kit.TEAM[tm])
			Kit.text(c, Tx.s("you", [Roster.title(r.ids[i])]) if i == 0 else Roster.title(r.ids[i]), Vector2(24, y), int(20.0 * g), Kit.MIST, null, 0, 0, Kit.INK, x0 - 62.0); var v := [s.pts, "%d/%d" % [s.fgm, s.fga], "%d/%d" % [s.tpm, s.tpa], s.reb, s.ast, s.stl, s.blk, s.tov]
			for k in v.size(): _cell(c, str(v[k]), Vector2(x0 + k * w, y), w, i == 0 and _is_top(r, ["pts", "", "tpm", "reb", "ast", "stl", "blk", ""][k]))
			y += st
		y += 14

## One number of the table; on gold when he has never done so much in one match before (CR-139).
func _is_top(r: Dictionary, k: String) -> bool: return r.get("tops", []).any(func(q: Array) -> bool: return q[0] == k)
func _cell(c: Control, s: String, at: Vector2, w: float, top: bool) -> void:
	if top: Kit.panel(c, Rect2(at.x - w * 0.5 + 8.0, at.y - 18.0, w - 16.0, 37.0), Kit.GOLD, 0.25)
	Kit.text(c, s, at, int(25.0 * _grown()), Kit.INK if top else Color.WHITE, Kit.num)
func _s_records() -> void:
	head(Tx.s("menu.records")); var a := area(); var t: Dictionary = SaveGame.data.totals; var pc := func(m: int, n: int) -> String: return "—" if n == 0 else "%d%%" % roundi(100.0 * m / n)
	var v := [[Tx.s("rec.games"), t.games], [Tx.s("rec.wins"), t.wins], [Tx.s("rec.rate"), pc.call(t.wins, t.games)], [Tx.s("rec.streak"), t.best_streak], [Tx.s("rec.pts"), t.pts], [Tx.s("rec.best"), t.best_pts], [Tx.s("rec.fg"), pc.call(t.fgm, t.fga)], [Tx.s("rec.tp"), pc.call(t.tpm, t.tpa)], [Tx.s("rec.reb"), t.reb], [Tx.s("rec.ast"), t.ast], [Tx.s("rec.stl"), t.stl], [Tx.s("rec.blk"), t.blk], [Tx.s("rec.dunk"), t.dunk], [Tx.s("rec.perfect"), t.perfect], [Tx.s("rec.tov"), t.tov]]
	const ICON := ["ball", "cup", "star", "bolt", "hoop", "crown", "layup", "shoot", "board", "pass", "steal", "block", "dunk", "rings", "versus"]; var part := {2: [t.wins, t.games], 6: [t.fgm, t.fga], 7: [t.tpm, t.tpa]}
	char_view = CharView.new(Vector2(360, 560)); add(char_view, Vector2(a.position.x + 6, size.y - 580)); char_view.size = Vector2(360, 560); char_view.show_char(SaveGame.data.last.me)
	var x := a.position.x + minf(372.0, a.size.x * 0.25); var w := (a.end.x - x) / 5.0; var step := clampf((a.size.y - 200.0) / 3.0, 96.0, maxf(96.0, w * 0.62))
	for i in v.size():
		var b := Badge.stat(ICON[i], str(v[i][1]), v[i][0], -1.0 if not part.has(i) else float(part[i][0]) / maxf(part[i][1], 1.0)); b.main_one = i < 5; add(b, Vector2(x + (i % 5) * w, a.position.y + 84.0 + (i / 5) * step)); b.size = Vector2(w - 10.0, step - 14.0)

## In groups, every setting with what it can be on it (CR-098).
func _s_settings() -> void:
	head(Tx.s("menu.settings")); var S: Dictionary = SaveGame.data.settings; var a := area(); const LW := 160.0; const ROW := 53.0
	var x := a.position.x + 20.0; var wide := size.x > 1400.0; var x2 := x + 510.0 if wide else maxf(size.x / 2 + 20, x + 560); var xs := [x, x2]; var ys := [a.position.y + 70.0, a.position.y + 70.0]; var view := TouchView.new()
	var put := func(k: String, v: Variant) -> void: S[k] = v; main.apply_settings(); SaveGame.store(); view.queue_redraw()
	var group := func(c: int, t: String) -> void: lab(t, Vector2(xs[c], ys[c] + 4.0), 20, Kit.GOLD, Kit.bold); ys[c] += 35.0
	var row := func(c: int, name_: String, kind: SetRow.Kind, opts: Array, i: int, cb: Callable) -> SetRow:
		lab(name_, Vector2(xs[c] + 4, ys[c] + 8.5), 20); var r := SetRow.of(kind, opts, i, func(k: int) -> void: main.sound.play("ui_ok", 0.6); cb.call(k)); add(r, Vector2(xs[c] + LW, ys[c])); r.size = Vector2(480.0 - LW, 46.0); ys[c] += ROW; return r
	var pick_ := SetRow.Kind.PICK; var steps := SetRow.Kind.STEPS; var switch := SetRow.Kind.SWITCH; var yn := [Tx.s("off"), Tx.s("on")]; var vol := [Tx.s("off"), "20%", "40%", "60%", "80%", "100%"]
	group.call(0, Tx.s("set.g_sound")); var b: SetRow = row.call(0, Tx.s("set.music"), steps, vol, roundi(S.music * 5), func(i: int) -> void: put.call("music", i / 5.0)); b.from = 1; first = b
	b = row.call(0, Tx.s("set.sfx"), steps, vol, roundi(S.sfx * 5), func(i: int) -> void: put.call("sfx", i / 5.0)); b.from = 1
	group.call(0, Tx.s("set.g_picture")); var px := DisplayServer.window_get_size().y
	var qb: SetRow = row.call(0, Tx.s("set.quality"), pick_, Tx.row("quality.", range(3)), S.quality, func(i: int) -> void: S.auto_quality = false; put.call("quality", i); go("settings", "quality")); qb.subs = range(3).map(func(q: int) -> String: return Tx.s("set.lines", [roundi(px * AutoQuality.scale_for(q + 2, px))]))
	row.call(0, Tx.s("set.auto_quality"), switch, yn, int(S.auto_quality), func(i: int) -> void: put.call("auto_quality", i == 1)); row.call(0, Tx.s("set.shake"), pick_, [Tx.s("off"), Tx.s("shake.1"), Tx.s("shake.2")], roundi(S.shake * 2), func(i: int) -> void: put.call("shake", i / 2.0))
	row.call(0, Tx.s("set.fx"), switch, yn, int(S.fx), func(i: int) -> void: put.call("fx", i == 1)); row.call(0, Tx.s("set.text"), pick_, Tx.row("size.", range(3)), roundi((S.text - 1.0) / 0.2), func(i: int) -> void: put.call("text", 1.0 + i * 0.2)); row.call(0, Tx.s("set.fps"), switch, yn, int(S.fps), func(i: int) -> void: put.call("fps", i == 1))
	group.call(1, Tx.s("set.g_touch")); var top_: float = ys[1]; var sz := [0.8, 0.9, 1.0, 1.15, 1.3]; row.call(1, Tx.s("set.touch_size"), steps, sz.map(func(v: float) -> String: return "%d%%" % roundi(v * 100)), maxi(sz.find(S.touch_size), 0), func(i: int) -> void: put.call("touch_size", sz[i]))
	var al := [0.3, 0.55, 0.8]; row.call(1, Tx.s("set.touch_alpha"), pick_, Tx.row("alpha.", range(3)), maxi(al.find(S.touch_alpha), 0), func(i: int) -> void: put.call("touch_alpha", al[i])); row.call(1, Tx.s("set.flip"), switch, yn, int(S.flip), func(i: int) -> void: put.call("flip", i == 1))
	group.call(1, Tx.s("set.g_shot")); row.call(1, Tx.s("set.timing"), switch, yn, int(S.timing), func(i: int) -> void: put.call("timing", i == 1)); row.call(1, Tx.s("set.assist"), pick_, [Tx.s("off"), Tx.s("set.assist_on")], int(S.assist), func(i: int) -> void: put.call("assist", i == 1))
	var of := [-50, -25, 0, 25, 50, 75, 100]; b = row.call(1, Tx.s("set.offset"), steps, of.map(func(v: int) -> String: return Tx.s("set.ms", [v])), maxi(of.find(int(S.offset_ms)), 0), func(i: int) -> void: put.call("offset_ms", float(of[i]))); b.single = true
	group.call(1, Tx.s("set.g_more")); var lg: SetRow = row.call(1, Tx.s("set.lang"), pick_, Tx.LANGS.map(func(l: String) -> String: return Tx.TABLE["lang.name"][Tx.LANGS.find(l)]), Tx.col, func(i: int) -> void: put.call("lang", Tx.LANGS[i]); go("settings", "lang"))      # each language under its own name
	var room := a.end.x - x2 - 510.0; var low: float = maxf(ys[0], ys[1] + 60.0) + 14.0
	if room > 220.0: var w := minf(room, 480.0); add(view, Vector2(x2 + 510.0, top_)); view.size = Vector2(w, w * TouchView.BIG.y / TouchView.BIG.x)
	elif a.end.y - 40.0 - low > 150.0: var h := minf(a.end.y - 40.0 - low, 222.0); add(view, Vector2(x2, low)); view.size = Vector2(h * TouchView.BIG.x / TouchView.BIG.y, h)
	else: view.visible = false; add(view, Vector2.ZERO)
	lab(build_text(), Vector2(x, a.end.y - 30), 16, Kit.GREY); btn(Tx.s("set.wipe"), Vector2(x2, ys[1] + 4.0), func() -> void: go("wipe"), Vector2(300, 46), "", Kit.RED).fsize = 20
	if str(ctx) == "lang": first = lg
	if str(ctx) == "quality": first = qb
	if main.input.device != "touch": btn(Tx.s("set.keys"), Vector2(x2 + 320, ys[1] + 4.0), func() -> void: go("keys"), Vector2(160, 46)).fsize = 20
## On the title and in the main menu, so that every picture somebody sends says which version it is (CR-054).
static func version() -> String: return Tx.s("set.version", [ProjectSettings.get_setting("application/config/version")])
func build_text() -> String:
	var t := FileAccess.get_file_as_string("res://build_info.json") if FileAccess.file_exists("res://build_info.json") else ""; var i: Variant = JSON.parse_string(t) if t != "" else null; var dg := ""
	if OS.has_feature("web"): dg = str(JavaScriptBridge.eval("window.__digest || ''")).left(12)
	return Tx.s("set.dev") if not i is Dictionary else Tx.s("gap").join([Tx.s("set.version", [i.version]), str(i.sha).left(10), dg])
func _s_wipe() -> void:
	var c := size / 2; mid(Tx.s("wipe.ask"), c.y - 90, 900, 26); btn(Tx.s("wipe.keep"), c + Vector2(-310, 0), func() -> void: go("settings"), Vector2(300, 64), "", Kit.TEAL)
	btn(Tx.s("wipe.do"), c + Vector2(10, 0), func() -> void: var s: Dictionary = SaveGame.data.settings; SaveGame.data = SaveGame.DEFAULTS.duplicate(true); SaveGame.data.settings = s; var kept := SaveGame.store(); main.to_menu(); toast(Tx.s("wipe.done")) if kept else toast(Tx.s("wipe.kept"), 7.0, Kit.RED); SaveGame.failed = false, Vector2(300, 64), "", Kit.RED)
