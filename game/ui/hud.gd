class_name Hud
extends Control
## Score, clocks, player markers, shot timing and short call-outs. Drawn by hand each frame; no interactive parts in the middle.
signal pause_pressed
var run: MatchRunner
var view: MatchView
var pops: Array = []                        # call-outs: {t, text, sub, col, big}
var tags: Array = []                        # world labels: {t, pos, text, col}
var timing := {}                            # last release: {t, tc, ms}
var names := ["我方", "對手"]
var bump := [0.0, 0.0]
var show_timing := true
var training := false
var hint := ""
var hint_done := 0.0
var fps_on := false
var big_text := 1.0

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE; _fit(); get_viewport().size_changed.connect(_fit)
func _fit() -> void: size = get_viewport_rect().size
func bind(r: MatchRunner, v: MatchView) -> void:
	run = r; view = v; r.happened.connect(_on)

func pop(text: String, sub := "", col := Kit.MIST, big := false, dur := 1.5) -> void:
	pops.append({"t": 0.0, "d": dur, "text": text, "sub": sub, "col": col, "big": big})
	while pops.size() > 2: pops.pop_front()

func _tag(id: int, text: String, col: Color) -> void: tags.append({"t": 0.0, "id": id, "text": text, "col": col})

func _on(e: Dictionary) -> void:
	var s := run.sim; var me := run.human
	match e.type:
		"BASKET":
			bump[e.team] = 1.0
			if e.has("loose"): pop("入球", "", Kit.TEAM[e.team]); return
			var nm: String = s.players[e.who].data.name; var sub := nm + "　＋%d" % e.pts
			if e.assist >= 0: sub += "　助攻 " + s.players[e.assist].data.name
			if e.kind == PlayerSim.Act.DUNK: pop("入樽！", sub, Kit.TEAM[e.team], true)
			elif e.pts >= 3: pop("三分中！", sub, Kit.TEAM[e.team], true)
			elif e.kind == PlayerSim.Act.LAYUP: pop("上籃得手", sub, Kit.TEAM[e.team])
			else: pop("穿針入網" if e.swish else "入球", sub, Kit.TEAM[e.team])
		"SHOT": if e.who == me: timing = {"t": 0.0, "tc": e.tc, "ms": e.ms, "c": e.c}
		"BLOCK": pop("封阻！", s.players[e.who].data.name, Kit.TEAM[s.players[e.who].team], true, 1.1)
		"STEAL": _tag(e.who, "抄截", Kit.GOLD)
		"ANKLES": pop("晃倒！", s.players[e.who].data.name, Kit.GOLD, true, 1.1)
		"AND_ONE": pop("入球兼犯規", "＋1", Kit.GOLD, true)
		"FOUL": pop("犯規", "%s　全隊第 %d 次" % [s.players[e.who].data.name, e.count], Kit.MIST)
		"BONUS": pop("罰分", "全隊犯規達 5 次，對方＋1", Kit.GOLD)
		"VIOLATION": pop("24 秒" if false else "進攻超時", "交換球權", Kit.RED)
		"OUT": pop("出界", "", Kit.MIST, false, 0.9)
		"HORN": pop("時間到", "", Kit.GOLD)
		"OVERTIME": pop("加時", "先入球者勝", Kit.GOLD, true, 2.0)
		"CLEARED": if e.who == me: _tag(me, "可以進攻", Kit.TEAL)
		"GAIN": if e.change and s.players[e.who].team == 0 and not s.cleared: _tag(e.who, "帶出三分線", Kit.GOLD)
		"REJECTED":
			if e.who == me: _tag(me, {"CLEAR": "先帶出三分線", "NO_DRIBBLE": "不能再運球", "TIRED": "體力不足", "NO_TARGET": "沒有隊友"}.get(e.why, "未能執行"), Kit.GREY)
		"CALL": if e.who != me: _tag(e.who, "傳球！", Kit.MIST)
		"SCREEN_CALL": _tag(e.who, "掩護", Kit.MIST)

func _process(dt: float) -> void:
	for p in pops: p.t += dt
	pops = pops.filter(func(p: Dictionary) -> bool: return p.t < p.d)
	for t in tags: t.t += dt
	tags = tags.filter(func(t: Dictionary) -> bool: return t.t < 0.9)
	for i in 2: bump[i] = maxf(0.0, bump[i] - dt * 2.0)
	if not timing.is_empty(): timing.t += dt; if timing.t > 1.1: timing = {}
	queue_redraw()

func _gui_or_touch(at: Vector2) -> bool: return pause_rect().grow(12).has_point(at)
func pause_rect() -> Rect2: var s := Kit.safe(self); return Rect2(s.position, Vector2(52, 44))
func _input(e: InputEvent) -> void:
	if not is_visible_in_tree(): return
	if (e is InputEventMouseButton or e is InputEventScreenTouch) and e.pressed and _gui_or_touch(e.position): pause_pressed.emit(); get_viewport().set_input_as_handled()

static func clock_text(t: float) -> String: return "%d:%02d" % [int(ceilf(t)) / 60, int(ceilf(t)) % 60] if t >= 10.0 else "%.1f" % t

func _draw() -> void:
	if run == null or run.before.is_empty(): return
	_markers(); _score(); _pops()
	var s := Kit.safe(self); var r := pause_rect()
	Kit.panel(self, r, Color(Kit.INK, 0.75)); for k in 2: draw_rect(Rect2(r.get_center() + Vector2(-9 + k * 11, -9), Vector2(6, 18)), Kit.MIST)
	if hint != "":
		var w := 640.0; var b := Rect2(size.x / 2 - w / 2, s.position.y + 78, w, 62); Kit.panel(self, b, Color(Kit.INK, 0.86), 0.18); Kit.panel(self, Rect2(b.position, Vector2(16, b.size.y)), Kit.GOLD if hint_done <= 0.0 else Kit.TEAL, 0.18)
		Kit.text(self, hint, b.get_center() + Vector2(6, 0), 22, Kit.MIST)
	if fps_on: Kit.text(self, "%d FPS" % Engine.get_frames_per_second(), Vector2(s.position.x + 64, s.position.y + 22), 18, Kit.MIST, Kit.num, 0, 4)

func _score() -> void:
	var m := run.sim; var c := size.x / 2; var y := Kit.safe(self).position.y
	if training: return
	for t in 2:
		var sg := -1.0 if t == 0 else 1.0; var r := Rect2(c + (-268.0 if t == 0 else 62.0), y, 206, 50)
		Kit.panel(self, r, Color(Kit.INK, 0.95), 0.25 * -sg if false else 0.25); Kit.panel(self, Rect2(r.position + Vector2(0 if t == 0 else 196, 0), Vector2(22 if t == 0 else 10, 50)), Kit.TEAM[t], 0.25)
		Kit.text(self, names[t], Vector2(r.get_center().x + sg * 30, r.get_center().y), 20, Kit.MIST)
		var big := int(38 + 14 * bump[t]); Kit.text(self, str(m.score[t]), Vector2(r.get_center().x - sg * 60, r.get_center().y + 1), big, Kit.GOLD if bump[t] > 0.0 else Color.WHITE, Kit.num)
		for f in mini(m.fouls[t], 5): draw_circle(Vector2(r.position.x + 40 + f * 11, r.end.y + 9), 3.6, Kit.RED if m.fouls[t] >= 5 else Kit.GOLD)
	var k := Rect2(c - 62, y - 4, 124, 58); Kit.panel(self, k, Kit.MIST, 0.25)
	Kit.text(self, "加時" if m.overtime else clock_text(m.clock), k.get_center() + Vector2(0, -7), 32 if not m.overtime else 24, Kit.INK, Kit.num if not m.overtime else Kit.bold)
	Kit.text(self, "先到 %d 分" % m.target if m.target > 0 else "計時賽", k.get_center() + Vector2(0, 18), 12, Color(Kit.INK, 0.7))
	if m.use_shot_clock and m.phase == MatchSim.Phase.LIVE:
		var sc := m.shot_clock; var hot := sc <= 4.0; var q := Rect2(c - 28, y + 60, 56, 34); Kit.panel(self, q, Kit.RED if hot else Color(Kit.INK, 0.85), 0.25)
		Kit.text(self, str(ceili(sc)), q.get_center(), 27 if not hot else 30, Color.WHITE, Kit.num)

func _markers() -> void:
	var m := run.sim; var cam := view.cam
	if view.orbit >= 0.0 or cam.global_position.length() < 0.5: return
	for i in m.players.size():
		var p := m.players[i]; var ch := view.chars[i].position
		var foot := cam.unproject_position(ch + Vector3(0, 0.02, 0)); var top := cam.unproject_position(ch + Vector3(0, view.chars[i].height + 0.12, 0)); var me := i == run.human
		var col := Kit.TEAM[p.team]; var k := (foot.y - top.y) / 200.0
		if me:
			var a := cam.unproject_position(ch + Vector3(0.46, 0.02, 0)).x - foot.x; draw_set_transform(foot, 0, Vector2(1, 0.36)); draw_arc(Vector2.ZERO, a, 0, TAU, 40, Color(Kit.INK, 0.6), 7.0, true); draw_arc(Vector2.ZERO, a, 0, TAU, 40, Kit.GOLD, 4.0, true)
			var st := p.stamina / 100.0; draw_arc(Vector2.ZERO, a * 1.22, PI * 0.15, PI * 0.15 + PI * 0.7 * st, 24, Kit.TEAL if st > 0.3 else Kit.RED, 5.0, true); draw_set_transform(Vector2.ZERO)
			draw_colored_polygon(PackedVector2Array([top + Vector2(-11, -13), top + Vector2(11, -13), top + Vector2(0, 2)]), Kit.GOLD)
			_meter(p, ch, k)
		elif p.team == 0 or run.human < 0:
			draw_circle(top + Vector2(0, -5), 4.5, Kit.INK); draw_circle(top + Vector2(0, -5), 3.2, col)
			if p.calling > 0 and m.offense == p.team: Kit.text(self, "！", top + Vector2(0, -20), 24, Kit.GOLD, null, 1, 5)
		else: var tr := PackedVector2Array([top + Vector2(-6, -9), top + Vector2(6, -9), top + Vector2(0, -1)]); draw_colored_polygon(tr, Kit.INK); draw_colored_polygon(PackedVector2Array([top + Vector2(-4, -8), top + Vector2(4, -8), top + Vector2(0, -3)]), col)
	if run.human >= 0:                                    # own player outside the picture
		var f := cam.unproject_position(view.chars[run.human].position + Vector3(0, 1, 0)); var v := get_viewport_rect().grow(-30)
		if not v.has_point(f): var q := f.clamp(v.position, v.end); draw_circle(q, 15, Kit.INK); draw_circle(q, 11, Kit.GOLD)
	for t in tags: var at := cam.unproject_position(view.chars[t.id].position + Vector3(0, view.chars[t.id].height + 0.42 + t.t * 0.3, 0)); Kit.text(self, t.text, at, int(20 * big_text), Color(t.col, minf(1.0, (0.9 - t.t) * 4.0)), null, 1, 6)
	if not timing.is_empty() and show_timing:
		var at := cam.unproject_position(view.chars[run.human].position + Vector3(0, view.chars[run.human].height * 0.6, 0)) + Vector2(92, -30 - 26 * timing.t); var tc: int = timing.tc
		var s: String = ["完美出手", "不錯", "太急" if timing.ms < 0 else "太遲"][tc]; var c: Color = [Kit.GOLD, Kit.MIST, Color("ff8a78")][tc]; Kit.text(self, s, at, int((26 if tc == 0 else 21) * big_text), Color(c, minf(1.0, (1.1 - timing.t) * 4.0)), null, 0, 7)
		if tc == 1: Kit.text(self, "略早" if timing.ms < -2 else ("略遲" if timing.ms > 2 else ""), at + Vector2(0, 24), 15, Color(Kit.MIST, minf(1.0, (1.1 - timing.t) * 4.0)), null, 0, 5)
		if timing.c > 0.45: Kit.text(self, "受干擾", at + Vector2(0, 24 if tc != 1 else 44), 15, Color(Kit.MIST, minf(1.0, (1.1 - timing.t) * 4.0)), null, 0, 5)

func _meter(p: PlayerSim, ch: Vector3, k: float) -> void:
	if not show_timing or p.act != PlayerSim.Act.SHOT or p.info.get("wait", false) or p.info.has("rel"): return
	var c := view.cam.unproject_position(ch + Vector3(0, 1.1, 0)) + Vector2(62 * k + 30, 0); var r := 46.0 * maxf(k, 0.8); var id := float(Moves.ideal(p)); var tot := id + 11.0; var a0 := PI * 0.42; var a1 := -PI * 0.42; var f := func(t: float) -> float: return lerpf(a0, a1, clampf(t / tot, 0.0, 1.0))
	draw_arc(c - Vector2(r, 0), r, a1, a0, 28, Color(Kit.INK, 0.75), 11.0, true)
	draw_arc(c - Vector2(r, 0), r, f.call(id + 4.0), f.call(id - 4.0), 10, Color(Kit.TEAL, 0.9), 7.0); draw_arc(c - Vector2(r, 0), r, f.call(id + 1.5), f.call(id - 1.5), 6, Kit.GOLD, 11.0)
	var t := p.t + run.alpha(); var a: float = f.call(t); var u := Vector2(cos(a), sin(a)); draw_line(c - Vector2(r, 0) + u * (r - 10), c - Vector2(r, 0) + u * (r + 10), Color.WHITE, 4.0, true)

func _pops() -> void:
	var y := size.y * 0.235
	if hint != "": y += 40
	for p in pops:
		var a := clampf(p.t * 9.0, 0.0, 1.0) * clampf((p.d - p.t) * 5.0, 0.0, 1.0); var z: int = int((50 if p.big else 32) * big_text * (1.0 + 0.35 * maxf(0.0, 1.0 - p.t * 8.0)))
		var w := Kit.bold.get_string_size(p.text, HORIZONTAL_ALIGNMENT_LEFT, -1, z).x + 70; var c := Vector2(size.x * 0.765 + (1.0 - a) * 40, y)
		if p.big: Kit.panel(self, Rect2(c.x - w / 2, c.y - z * 0.62, w, z * 1.24), Color(Kit.INK, 0.72 * a), 0.3); Kit.panel(self, Rect2(c.x - w / 2, c.y + z * 0.62, w * 0.9, 5), Color(p.col, a), 0.3)
		Kit.text(self, p.text, c, z, Color(p.col if p.big else Color.WHITE, a), null, 1, 0 if p.big else 8, Color(Kit.INK, a))
		if p.sub != "": Kit.text(self, p.sub, c + Vector2(0, z * 0.62 + 22), 18, Color(Kit.MIST, a), null, 1, 6, Color(Kit.INK, a))
		y += z * 1.3 + 40
