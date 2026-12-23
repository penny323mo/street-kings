extends SceneTree
## Finds the aim error (m) that gives each cell of the make-percentage table of docs/07. Prints rows for Shooting.SIGMA.
## godot --headless --path game -s ../tools/calibrate_shots.gd -- c=0 k=0 n=6000    seeds differ from those of tests/accept.py
const WANT := [
	[[99, 98, 98, 97, 88], [86, 62, 56, 48, 38], [45, 16, 12, 10, 7]],
	[[90, 78, 74, 70, 55], [68, 46, 40, 34, 25], [42, 10, 8, 7, 7]],
	[[72, 50, 45, 40, 29], [50, 32, 27, 23, 16], [40, 8, 8, 8, 8]]]
var contest := 0.0
func rate(d: float, k: int, sg: float, n: int, sd: int, off := 0.0) -> float:
	var r := RandomNumberGenerator.new(); r.seed = sd; var got := 0; var f := Vector3(0, 2.3, d)
	for _i in n:
		var ms := 0.0 if k < 2 else r.randf_range(66.0, 120.0) * (1.0 if r.randf() < 0.5 else -1.0)
		var t := Shooting.apply_error(f, Vector3(0, Court.HOOP_Y, 0), (0.0 if k < 2 else Shooting.miss(ms, off)) + sg * Shooting.trunc_gauss(r), Shooting.side(sg, k, contest) * Shooting.trunc_gauss(r)); var b := BallSolver.new(); b.pos = f; b.vel = Shooting.launch(f, t, 4.0); b.rot = Shooting.back(b.vel); b.gate.reset(f)
		for _t in 240:
			b.step(1.0 / 60.0)
			if b.gate.scored or b.hit_floor: break
		got += int(b.gate.scored)
	return 100.0 * got / n
func _init() -> void:
	var a := {"c": "0", "k": "0", "n": "6000"}
	for s in OS.get_cmdline_user_args(): a[s.get_slice("=", 0)] = s.get_slice("=", 1)
	var c := int(a.c); var k := int(a.k); contest = Shooting.CONTEST[c]; var out := PackedStringArray(); var got := PackedStringArray()
	for i in (range(5) if not a.has("i") else [int(a.i)]):          # i: one distance only, so that cells can run side by side
		var d: float = Shooting.DIST[i]; var lo := 0.02; var hi := 0.6 if i == 0 else 1.0; var w: float = WANT[c][k][i]
		if k == 2:                                          # bad timing: the scatter is fixed, the offset is found
			var sg: float = [0.09, 0.10, 0.11][c]; var best := 0.0; var err := 99.0
			for q in range(12, 40): var z := rate(d, 2, sg, int(a.n), 311, q / 100.0); if absf(z - w) < err: err = absf(z - w); best = q / 100.0
			out.append("%.2f" % best); got.append("%.1f/%d" % [rate(d, 2, sg, int(a.n), 312, best), int(w)]); continue
		for j in 11:
			var mid := (lo + hi) / 2.0
			if rate(d, k, mid, int(a.n) / 3 if j < 6 else int(a.n), 311) > w: lo = mid
			else: hi = mid
		out.append("%.4f" % lo); got.append("%.1f/%d" % [rate(d, k, lo, int(a.n), 312), int(w)])
	print("row %d %d [%s]   %s" % [c, k, ", ".join(out), " ".join(got)]); quit()
