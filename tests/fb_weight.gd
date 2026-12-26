extends SceneTree
## CR-086: does a hard shot look harder than a soft one? The same shot at the goal from the same spot, held for a short time, for half of the bar and until it is full, by three characters; measured on the skeleton and the effects that are drawn.
## godot --headless --path game -s ../tests/fb_weight.gd [-- why]        about 15 s
##   W1 a full shot is played with the whole body: from the backswing to the follow-through the shoulders turn 45 degrees against the hips and the chest goes from leaning back to over the ball, 35 degrees
##   W2 the foot goes on, up to 45 % of his height
##   W3 power is seen: the chest does more and the foot goes higher from the soft shot to the half one and to the full one; a soft one takes less of the shoulders (from half on they turn as far as a trunk does)
##   W4 every shot of half power and more leaves a trail that can be seen from afar (0.10 m and more), the full one a broader one, and the full one stops the picture for 3 to 5 frames and moves the camera
const WHO := [0, 3, 5]
const POWER := [0.20, 0.55, 1.0]
var bad := 0
var why := false
func ok(c: bool, n: String, s: String) -> void: print("%s %s  %s" % ["PASS" if c else "FAIL", n, s]); bad += int(not c)
func _initialize() -> void: _go.call_deferred()
static func mid(l: Array) -> float:
	if l.is_empty(): return 0.0
	l.sort(); return l[l.size() / 2]
static func yaw_of(a: Vector3) -> float: return atan2(a.x, a.z)
## [turn in degrees, bend in degrees, foot in % of his height, width of the trail, frames the picture stood, shaking] or empty when there was no shot.
func _shoot(who: int, power: float) -> Array:
	var L := Roster.LIST; var o: Array = L.filter(func(d: Dictionary) -> bool: return d.id != L[who].id); var r := FbRunner.new(); root.add_child(r); r.set_physics_process(false); r.fixed_alpha = 1.0
	r.start([L[who], o[0], o[1]], [o[2], o[3], o[4]], [3, 3, 3, 3, 3, 3], 7, {"time": 60.0}); var v := FbView.new(); root.add_child(v); v.set_process(false); v.size_ = Vector2(844, 390); v.setup(r); v.halves = false; r.human = 0
	r.sim.arrange([Vector2(4.0, 1.0), Vector2(-9, 5), Vector2(-9, -5), Vector2(-11, 6), Vector2(-12, 0), Vector2(-11, -6)], Vector2(4.5, 1.0), 0); var hit := [-1, {}]; var n := [0]          # in a list: a lambda keeps the number it was made with
	r.human_input = func(it: FbIntent) -> void: it.move = Vector2(1, -0.05); it.shoot = n[0] > 12 and r.sim.players[0].charge < power and hit[0] < 0 and r.sim.players[0].act == FbPlayer.Act.NONE and r.sim.players[0].kick.is_empty()
	r.happened.connect(func(e: Dictionary) -> void: if e.type == "SHOT" and e.id == 0: hit[0] = n[0]; hit[1] = e)
	var a := v.anims[0]; var log_ := []; var out := []; var trail := 0.0; var stood := 0; var shook := 0.0
	while n[0] < 200 and (hit[0] < 0 or n[0] < int(hit[0]) + 18):
		n[0] += 1; r.tick(); v.draw(1.0 / 60.0); var hip: Vector3 = a.gp[16] - a.gp[13]; var sh: Vector3 = a.gp[10] - a.gp[6]; var up: Vector3 = (a.g[2] as Quaternion) * Vector3.UP; var fw := Vector3(sin(r.sim.players[0].face), 0, cos(r.sim.players[0].face))
		log_.append([rad_to_deg(wrapf(yaw_of(sh) - yaw_of(hip), -PI, PI)), rad_to_deg(asin(clampf(up.dot(fw), -1.0, 1.0))), maxf(a.gp[15].y, a.gp[18].y) - v.chars[0].position.y])
		if hit[0] == n[0]: stood = r.hold; shook = v.cam.shake; trail = float(v.fx.tr.get("w", 0.0)) if v.fx.tr_left > 0.0 else 0.0
		r.hold = 0
	if hit[0] > 0:
		var t: int = hit[0] - 1; var w := log_.slice(maxi(t - 9, 0), t + 13); var turn := w.map(func(x: Array) -> float: return x[0]); var bend := w.map(func(x: Array) -> float: return x[1]); var foot := log_.slice(t, t + 18).map(func(x: Array) -> float: return x[2])
		out = [turn.max() - turn.min(), bend.max() - bend.min(), 100.0 * foot.max() / v.chars[0].height, trail, stood, shook]; if why: print("     %s asked %.2f, power %.2f, %.1f m/s: shoulders %.0f degrees, bend %.0f, foot %.0f %%, trail %.3f m, stop %d, shaking %.2f" % [L[who].id, power, hit[1].power, hit[1].v, out[0], out[1], out[2], out[3], out[4], out[5]])
	v.free(); r.free(); return out
func _go() -> void:
	why = "why" in OS.get_cmdline_user_args(); var all := []; var missing := 0
	for p: float in POWER:
		var rows := WHO.map(func(w: int) -> Array: return _shoot(w, p)); missing += rows.count([]); rows = rows.filter(func(x: Array) -> bool: return x.size() > 0); all.append(range(6).map(func(k: int) -> float: return mid(rows.map(func(x: Array) -> float: return x[k]))))
	var s: Array = all[0]; var h: Array = all[1]; var f: Array = all[2]; ok(missing == 0, "W0 every shot was played", "%d missing" % missing)
	ok(f[0] >= 45.0 and f[1] >= 35.0, "W1 the whole body shoots", "shoulders %.0f degrees against the hips, chest %.0f degrees" % [f[0], f[1]]); ok(f[2] >= 45.0, "W2 the foot goes on", "up to %.0f %% of his height" % f[2])
	ok(s[0] < h[0] * 0.85 and s[1] < h[1] and h[1] < f[1] and s[2] < h[2] and h[2] < f[2], "W3 power is seen", "shoulders %.0f, %.0f, %.0f degrees; chest %.0f, %.0f, %.0f; foot %.0f, %.0f, %.0f %%" % [s[0], h[0], f[0], s[1], h[1], f[1], s[2], h[2], f[2]])
	ok(h[3] >= 0.10 and f[3] > h[3] and f[4] >= 3 and f[4] <= 5 and f[5] > 0.05, "W4 seen from afar", "trail %.3f, %.3f, %.3f m; stop %d frames; shaking %.2f" % [s[3], h[3], f[3], f[4], f[5]]); print("fb_weight: %d failed" % bad); quit(1 if bad else 0)
