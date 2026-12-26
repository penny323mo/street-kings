extends SceneTree
## CR-087 FS-03: how big the own player is in a basketball match and what stays in the picture. Matches of the real simulation, AI against AI, with the camera told that somebody plays man 0.
## godot --headless --path game -s ../tests/bb_seen.gd [-- matches=2 seed=100 time=70 info]     info: only the numbers, no judgement
##   V1 in attack the own player is, in the median, at least a quarter of the height of the picture, on a phone
##   V2 in the picture: the own player from his shoes to his head always (99.9 %), the rim and the ball 99.5 %, the man with the ball from his shoes to his head 99.2 %, a team-mate 92 % of the time
##   V4 the ball is not under the stick on a phone: at most 1 % of the time, and 3 % while the own player only stands in the far corner (CR-107; before: 0.1 and 6.9 %)
##   V3 the camera is calm: P95 of its speed under 7 m/s
##   1.1.0-alpha.21, measured the same way: 20.9 % of the height on a phone, 16.0 % on a tablet; holder 99.2 / 100 %, team-mates 95.4 / 92.6 %, 4.5 / 5.0 m/s
const STICK := Rect2(0.055, 0.655, 0.115, 0.235)          # what the left thumb and its ring cover on a phone, shares of the picture
const BUTTONS := [Vector3(0.831, 0.868, 0.085), Vector3(0.912, 0.823, 0.105), Vector3(0.840, 0.682, 0.085), Vector3(0.921, 0.611, 0.075)]          # pass, shoot, move, sprint: middle, and radius as a share of the height
const SIZES := [Vector2i(844, 390), Vector2i(1024, 768)]
var bad := 0
func ok(c: bool, n: String, s: String) -> void: print("%s %s  %s" % ["PASS" if c else "FAIL", n, s]); bad += int(not c)
func _initialize() -> void: _go.call_deferred()
func pc_stick(hid: Dictionary, n: int) -> float: return 100.0 * hid.stick / maxi(n, 1)
func _go() -> void:
	var o := {"matches": 2, "seed": 100, "time": 70}
	for x in OS.get_cmdline_user_args(): o[x.get_slice("=", 0)] = int(x.get_slice("=", 1)) if "=" in x else 1
	for case: Array in [[SIZES[0], false], [SIZES[1], false], [SIZES[0], true]]:
		var size: Vector2i = case[0]; var corner: bool = case[1]
		var sv := SubViewport.new(); sv.size = size; root.add_child(sv); var n := 0; var seen := {"me": 0, "ball": 0, "holder": 0, "rim": 0, "mates": 0}; var att := []; var def_ := []; var pace := []; var above := []; var jolt := []; var hid := {"stick": 0, "buttons": 0}
		for s: int in o.matches:
			var run := MatchRunner.new(); sv.add_child(run); run.set_physics_process(false); var l := Roster.LIST.duplicate(); l.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return hash([x.id, s]) < hash([y.id, s])); run.start(l.slice(0, 3), l.slice(3, 6), [3, 3, 3, 3, 3, 3], o.seed + s); run.fixed_alpha = 1.0
			var view := MatchView.new(); sv.add_child(view); view.setup(run); view.set_process(false); view.thumb = 1.0; view.cam.current = true; var m := run.sim; var c0 := Vector3.INF; var v0 := Vector3.ZERO; var live := 0
			for t in 60 * int(o.time):
				run.tick(); if t % 2: continue
				for i in 6: view.chars[i].position = Vector3(m.players[i].pos.x, m.players[i].y, m.players[i].pos.y)
				if corner: view.chars[0].position = Vector3(6.3, 0, 1.2)          # he waits in the far corner, as people do who do not know where to go
				run.hold = 0; view.focus = -1; view.cine = {}; view.punch = 0.0; view.shake = 0.0; run.human = 0; view._camera(m.ball.pos, 1.0 / 30.0); run.human = -1
				live = live + 1 if m.phase == MatchSim.Phase.LIVE else 0
				var v := (view.cam_pos - c0) * 30.0 if c0 != Vector3.INF else Vector3.ZERO
				if live > 3: pace.append(v.length()); jolt.append((v - v0).length() * 30.0)
				c0 = view.cam_pos; v0 = v; if live == 0: continue
				var in_ := func(p: Vector3) -> bool: var q := view.cam.unproject_position(p) / Vector2(size); return not view.cam.is_position_behind(p) and q.x > 0.02 and q.x < 0.98 and q.y > 0.0 and q.y < 0.99
				var me := view.chars[0].position; n += 1; seen.me += int(in_.call(me) and in_.call(me + Vector3.UP * 1.8)); seen.ball += int(in_.call(m.ball.pos)); seen.rim += int(in_.call(Vector3(0, Court.HOOP_Y, 0)))
				var bq := view.cam.unproject_position(m.ball.pos) / Vector2(size); hid.stick += int(STICK.has_point(bq)); hid.buttons += int(BUTTONS.any(func(b: Vector3) -> bool: return Vector2((bq.x - b.x) * size.x, (bq.y - b.y) * size.y).length() < b.z * size.y))          # CR-107
				seen.holder += int(m.owner < 0 or in_.call(view.chars[m.owner].position + Vector3.UP * 0.2) and in_.call(view.chars[m.owner].position + Vector3.UP * 1.8)); for i in [1, 2]: seen.mates += 0.5 * float(in_.call(view.chars[i].position + Vector3.UP))
				var tall := absf(view.cam.unproject_position(me).y - view.cam.unproject_position(me + Vector3(0, 1.85, 0)).y) / size.y; if m.owner >= 0: (att if m.players[m.owner].team == 0 else def_).append(tall)
				above.append(view.cam.unproject_position(Vector3(0, Court.BOARD_Y1, 0)).y / size.y)
			run.free(); view.free()
		for a: Array in [att, def_, pace, above, jolt]: a.sort()
		var pc := func(k: String) -> float: return 100.0 * seen[k] / maxi(n, 1)
		var mid := func(a: Array, at := 0.5) -> float: return a[int((a.size() - 1) * at)]
		var phone := size.x == 844
		var line := "in attack I am %.1f %% of the height (P5 %.1f), in defence %.1f; in the picture: me %.1f, ball %.1f, holder %.1f, rim %.1f, team-mates %.1f %%; camera P95 %.1f m/s, %.0f m/s2; above the board %.0f %% of the picture; the ball under the stick %.1f %%, under the buttons %.1f %%" % [100 * mid.call(att), 100 * mid.call(att, 0.05), 100 * mid.call(def_), pc.call("me"), pc.call("ball"), pc.call("holder"), pc.call("rim"), pc.call("mates"), mid.call(pace, 0.95), mid.call(jolt, 0.95), 100 * mid.call(above), 100.0 * hid.stick / maxi(n, 1), 100.0 * hid.buttons / maxi(n, 1)]
		if o.has("info"): print("%d x %d%s: %s" % [size.x, size.y, " corner" if corner else "", line]); sv.free(); continue
		if phone: ok(pc_stick(hid, n) <= (3.0 if corner else 1.0), "V4 the ball is not under the stick" + (", he stands in the far corner" if corner else ""), "%.1f %%" % pc_stick(hid, n))
		if corner: sv.free(); continue
		ok(not phone or mid.call(att) >= 0.25, "V1 %d x %d" % [size.x, size.y], line)
		ok(pc.call("me") >= 99.9 and pc.call("rim") >= 99.5 and pc.call("ball") >= 99.5 and pc.call("holder") >= 99.2 and pc.call("mates") >= 92.0, "V2 what he needs stays in the picture", "")
		ok(mid.call(pace, 0.95) < 7.0, "V3 the camera is calm", ""); sv.free()
	print("bb_seen: %d failed" % bad); quit(int(bad > 0))
