extends SceneTree
## Acceptance criteria of docs/02 that can be measured without a phone or a person.  godot --headless --path game -s ../tests/accept.gd [-- part=grid|traj|rest n=.. seed=..]   exit 1 on failure
var fails := 0; var n_ok := 0; var gaps := 0
func ok(c: bool, name: String, info := "") -> void:
	if c: n_ok += 1
	else: fails += 1
	print("%s  %s  %s" % ["PASS" if c else "FAIL", name, info])
## A criterion that is known not to be met and is written down in state/known-issues.md. Never counted as passed; worse than recorded is a failure.
func gap(met: bool, worse: bool, name: String, info: String) -> void:
	if met: ok(true, name, info)
	elif worse: ok(false, name, info)
	else: gaps += 1; print("GAP   %s  %s" % [name, info])
func _initialize() -> void: _go.call_deferred()
func _go() -> void:
	var a := {"part": "rest", "n": "2000", "seed": "1"}
	for s in OS.get_cmdline_user_args(): a[s.get_slice("=", 0)] = s.get_slice("=", 1)
	if a.part == "grid": _grid(int(a.n), int(a.seed))
	elif a.part == "traj": _traj(int(a.n), int(a.seed))
	else: _plane(); _traj(40000, 42); _rates(); _save(); _colours(); _passes(); await _touch()
	print("accept %s: %d passed, %d not met and recorded, %d failed" % [a.part, n_ok, gaps, fails]); quit(1 if fails else 0)

func fly(f: Vector3, v: Vector3, hz: float) -> BallSolver:
	var b := BallSolver.new(); b.pos = f; b.vel = v; b.rot = Shooting.back(v); b.gate.reset(f)
	for _i in int(4.0 * hz):
		b.step(1.0 / hz)
		if b.gate.scored or b.hit_floor: break
	return b

## REQ-PHYS-006: one line per cell with the raw count; tests/accept.py adds the shards up and compares with the approved targets.
func _grid(n: int, sd: int) -> void:
	var r := RandomNumberGenerator.new(); r.seed = sd
	for c in 3:
		for k in 3:
			for d in 5:
				var f := Vector3(0, 2.3, Shooting.DIST[d]); var got := 0; var sg := Shooting.sigma(Shooting.DIST[d], k, Shooting.CONTEST[c])
				for _i in n:
					var ms := 0.0 if k < 2 else r.randf_range(66.0, 120.0) * (1.0 if r.randf() < 0.5 else -1.0)
					var t := Shooting.apply_error(f, Vector3(0, Court.HOOP_Y, 0), Shooting.bias(ms, Shooting.DIST[d], Shooting.CONTEST[c]) + sg * Shooting.trunc_gauss(r), Shooting.side(sg, k, Shooting.CONTEST[c]) * Shooting.trunc_gauss(r)); got += int(fly(f, Shooting.launch(f, t, 4.0), 60.0).gate.scored)
				print("cell %d %d %d %d %d" % [c, k, d, got, n])
	n_ok += 1

## REQ-PHYS-002: random balls around the hoop, up to 25 m/s
func _traj(n: int, sd: int) -> void:
	var r := RandomNumberGenerator.new(); r.seed = sd; var deep := 0.0; var bad := 0; var under := 0.0; var touched := 0; var through := 0
	for _i in n:
		var b := BallSolver.new(); var dir := Vector3(r.randfn(), r.randfn(), r.randfn()).normalized(); b.pos = Vector3(0, 3.1, 0) + dir * r.randf_range(0.8, 2.2); if b.pos.z < 0.1: b.pos.z = 0.2 - b.pos.z
		var aim := Vector3(r.randf_range(-0.7, 0.7), r.randf_range(2.7, 3.9), r.randf_range(-0.4, 0.4)); b.vel = (aim - b.pos).normalized() * r.randf_range(1.0, 25.0); b.gate.reset(b.pos)
		for _k in 30:
			var was := b.pos; b.step(1.0 / 60.0); deep = maxf(deep, -BallSolver.dist(b.pos)); under = maxf(under, Court.R - b.pos.y); bad += int(b.invalid or not b.pos.is_finite())
			# from the front of the board to its back within one tick, inside its outline: went through
			if was.z > Court.BOARD_Z and b.pos.z < Court.BOARD_Z - Court.BOARD_T:
				var u := (was.z - Court.BOARD_Z) / (was.z - b.pos.z); var q := was.lerp(b.pos, u); if absf(q.x) < Court.BOARD_HW - 0.12 and q.y > Court.BOARD_Y0 + 0.12 and q.y < Court.BOARD_Y1 - 0.12: through += 1
			if b.invalid: break
		touched += int(b.hit_rim or b.hit_board)
	ok(deep <= 1e-4 and under <= 1e-4 and bad == 0 and through == 0 and touched > n / 5, "PHYS-002 no tunnelling", "%d balls, %d touched the hoop, deepest %.4f mm, below floor %.4f mm, invalid %d, through the board %d" % [n, touched, deep * 1000.0, under * 1000.0, bad, through])

func _plane() -> void:
	var worst := 0.0
	for d: float in [1.5, 3.0, 4.6, 6.0, 6.74, 6.9, 8.0]:
		for a: float in [-1.4, -0.6, 0.0, 0.9]:
			for tx: float in [-0.2, 0.0, 0.3]:
				var f := Vector3(sin(a) * d, 2.3, cos(a) * d); var t := Vector3(tx, Court.HOOP_Y, 0.1); var v := Shooting.launch(f, t, 4.0); var s := (v.y + sqrt(v.y * v.y - 2.0 * Court.G * (Court.HOOP_Y - f.y))) / Court.G
				worst = maxf(worst, Vector2(f.x + v.x * s - t.x, f.z + v.z * s - t.z).length())
	ok(worst <= 0.005, "PHYS-001 aim error in the plane of the rim", "%.3f mm" % (worst * 1000.0))

func _rates() -> void:                                   # REQ-PHYS-003: one basket is one basket whatever the step
	var r := RandomNumberGenerator.new(); r.seed = 101; var differ := 0; var made := 0; var clean := 0; var clean_n := 0
	for i in 3000:
		var f := Vector3(r.randf_range(-3, 3), 2.3, r.randf_range(3, 7)); var v := Shooting.launch(f, Vector3(r.randfn(0, .12), Court.HOOP_Y, r.randfn(0, .12)), 4.0); var g := []; var hit := false
		for hz: float in [60.0, 120.0, 240.0, 480.0]: var b := fly(f, v, hz); g.append(b.gate.scored); hit = hit or b.hit_rim or b.hit_board
		var d := int(g.count(g[0]) != 4); differ += d; made += int(g[2])
		if not hit: clean += d; clean_n += 1
		if d: print("      ball %d %s" % [i, g])
	ok(clean == 0 and made > 500, "PHYS-003 balls that do not touch the hoop agree at every rate", "%d of %d" % [clean, clean_n])
	gap(differ == 0, differ > 6, "PHYS-003 same result at 60, 120, 240 and 480 Hz (KI-16)", "%d of 3000 differ, of these %d of %d without touching the hoop, made %d" % [differ, clean, clean_n, made])

func _save() -> void:                                    # REQ-SAVE-001: the program may stop at any byte of a save
	var keep_p := SaveGame.path; var keep := SaveGame.data; var keep_s := SaveGame.status; SaveGame.path = "user://accept_save.json"; var P := SaveGame.path; var r := RandomNumberGenerator.new(); r.seed = 8; var lost := 0; var stages := [0, 0, 0, 0, 0]
	for p: String in [P, P + ".bak", P + ".bak2", P + ".tmp", P + ".damaged"]: if FileAccess.file_exists(p): DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	SaveGame.data = SaveGame.DEFAULTS.duplicate(true); SaveGame.status = "OK"; SaveGame.data.totals.games = 1; SaveGame.store(); SaveGame.data.totals.games = 2; SaveGame.store(); var last := 2
	for i in 1000:
		SaveGame.data.totals.games = last + 1; var s := SaveGame.encode(SaveGame.data); var k := r.randi() % 5; stages[k] += 1; var d := DirAccess.open("user://")
		match k:
			0: _put(P + ".tmp", s.left(r.randi() % s.length()))                          # stopped while writing
			1: _put(P + ".tmp", s)                                                       # written, not renamed
			2: _put(P + ".tmp", s); d.rename(P, P + ".bak")                              # stopped between the two renames
			3: SaveGame.store(); _put(P, s.left(r.randi() % s.length()))                 # the disk lost the end of the new file
			4: SaveGame.store(); var b := s.to_utf8_buffer(); b[r.randi() % b.size()] ^= 1 << (r.randi() % 8); var f := FileAccess.open(P, FileAccess.WRITE); f.store_buffer(b); f.close()
		SaveGame.load_all(); var g: int = SaveGame.data.totals.games
		if SaveGame.status not in ["OK", "BACKUP"] or g < last - (1 if k >= 3 else 0) or g > last + 1: lost += 1
		SaveGame.data.totals.games = maxi(g, last); SaveGame.store(); SaveGame.store(); last = SaveGame.data.totals.games
	ok(lost == 0, "SAVE-001 a thousand interrupted saves", "%d lost, by stage %s" % [lost, stages]); SaveGame.path = keep_p; SaveGame.data = keep; SaveGame.status = keep_s
func _put(p: String, s: String) -> void: var f := FileAccess.open(p, FileAccess.WRITE); f.store_string(s); f.close()

func lab(c: Vector3) -> Vector3:
	var x := Vector3(0.4124 * c.x + 0.3576 * c.y + 0.1805 * c.z, 0.2126 * c.x + 0.7152 * c.y + 0.0722 * c.z, 0.0193 * c.x + 0.1192 * c.y + 0.9505 * c.z) / Vector3(0.9505, 1.0, 1.089)
	for i in 3: x[i] = pow(maxf(x[i], 0.0), 1.0 / 3.0) if x[i] > 0.008856 else 7.787 * x[i] + 16.0 / 116.0
	return Vector3(116.0 * x.y - 16.0, 500.0 * (x.x - x.y), 200.0 * (x.y - x.z))
func _colours() -> void:                                 # REQ-UI-004, full colour blindness (Machado 2009, severity 1), linear RGB
	var S := {"protan": [[.152286, 1.052583, -.204868], [.114503, .786281, .099216], [-.003882, -.048116, 1.051998]], "deutan": [[.367322, .860646, -.227968], [.280085, .672501, .047413], [-.011820, .042940, .968881]], "tritan": [[1.255528, -.076749, -.178779], [-.078411, .930809, .147602], [.004733, .691367, .303900]]}; var low := 1e9; var who := ""
	for s: String in S:
		var l := []
		for c: Color in Kit.TEAM:
			var q := c.srgb_to_linear(); var v := Vector3.ZERO
			for i in 3: v[i] = clampf(S[s][i][0] * q.r + S[s][i][1] * q.g + S[s][i][2] * q.b, 0.0, 1.0)
			l.append(lab(v))
		var e: float = (l[0] as Vector3).distance_to(l[1]); print("      %s difference %.0f" % [s, e]); if e < low: low = e; who = s
	ok(low >= 20.0, "UI-004 team colours in three kinds of colour blindness", "smallest difference %.0f (%s); 20 is plainly different" % [low, who])

func _passes() -> void:                                  # REQ-PHYS-007 and -004: open passes arrive, one owner at a time
	var good := 0; var all := 0; var gap := 0.0
	for id in 6:
		for i in 60:
			var m := MatchSim.new(); m.setup([Roster.LIST[id], Roster.LIST[(id + 1) % 6]], [Roster.LIST[(id + 2) % 6], Roster.LIST[(id + 3) % 6]], i, {"first": 0}); var its := [Intent.new(), Intent.new(), Intent.new(), Intent.new()]
			while m.phase != MatchSim.Phase.LIVE: m.step(its)
			var a := m.players[m.owner]; var b := m.players[1 - a.id]; var an := i * 0.7; a.pos = Vector2(0, 5.0); b.pos = a.pos + Vector2(cos(an), sin(an) * 0.6) * (2.0 + (i % 10) * 0.5); m.players[2].pos = Vector2(8, -2); m.players[3].pos = Vector2(-8, -2); a.vel = Vector2.ZERO; b.vel = Vector2.ZERO; m.ball.pos = BallPlay.hold_point(a); all += 1
			for t in 110:
				its[a.id].pass_ball = t == 2; its[a.id].pass_to = b.id; its[a.id].pass_kind = 0; var was := m.ball.pos; var own := m.owner; m.step(its)
				if own == a.id and m.owner < 0: gap = maxf(gap, was.distance_to(m.ball.pos))
				if m.owner == b.id: good += 1; break
	ok(good >= all * 0.97, "PHYS-007 open passes arrive", "%d of %d" % [good, all]); print("      largest ball step at a release %.0f mm in one tick, its flight included" % (gap * 1000.0))

func _touch() -> void:                                   # REQ-INPUT-006: every size, both hands: buttons on the screen, apart, and each does its job
	root.size = Vector2i(1280, 720); var bad := []; var n := 0
	for v2 in 12:          # the second six with a screen set: one more button (CR-026 R6)
		var flip: bool = v2 % 2 == 1
		for size: float in [[0.8, 1.0, 1.3][v2 / 2 % 3]]:
			var t := TouchControls.new(); var pi := PlayerInput.new(); root.add_child(pi); root.add_child(t); t.flip = flip; t.size_k = size; t.owner_input = pi; t.mode = "ball"; t.pick = v2 >= 6; await process_frame
			var s := t.spots(); var v := t.get_viewport_rect(); var ks: Array = s.keys()
			for k: String in ks:
				n += 1; var c: Vector2 = s[k][0]; var rad: float = s[k][1]
				if not v.encloses(Rect2(c - Vector2.ONE * rad, Vector2.ONE * rad * 2.0)): bad.append("%s off screen %s %.1f" % [k, flip, size])
				for o: String in ks: if o > k and c.distance_to(s[o][0]) < rad + s[o][1]: bad.append("%s over %s %s %.1f" % [k, o, flip, size])
				var e := InputEventScreenTouch.new(); e.index = 3; e.position = c; e.pressed = true; t._input(e); if not t.on(k) or t.stick_id >= 0: bad.append("%s dead %s %.1f" % [k, flip, size])
				e = InputEventScreenTouch.new(); e.index = 3; e.position = c; e.pressed = false; t._input(e); if t.on(k): bad.append("%s stuck" % k)
			var e2 := InputEventScreenTouch.new(); e2.index = 1; e2.position = Vector2(v.size.x * (0.85 if flip else 0.15), v.size.y * 0.75); e2.pressed = true; t._input(e2); if t.stick_id != 1: bad.append("no stick %s %.1f" % [flip, size])
			t.queue_free(); pi.queue_free()
	ok(bad.is_empty() and n == 36 + 42, "INPUT-006 touch layout, mirrored and 80 to 130 %", str(bad))
