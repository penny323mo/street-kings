extends SceneTree
## CR-190: the people round the court are on the side of whoever plays. A basket, a goal, a fire or a match won by the others: only their own few are glad, the rest sinks and groans, no fireworks. A block or a man on the floor is cheered whoever does it, and without a player nobody takes sides.
var fails := 0; var done := 0
func ok(c: bool, m: String, d := "") -> void:
	done += 1
	if not c: fails += 1; print("FAIL %s  %s" % [m, d])
func _initialize() -> void: _go.call_deferred()
class Ear extends Sound:
	var heard := []
	func play(n: String, vol := 1.0, pitch := 1.0) -> void: heard.append([n, vol, pitch])
func _go() -> void:
	SaveGame.path = "user://crowd_side.json"; Versus.off = true; var main: Node = load("res://main.tscn").instantiate(); root.add_child(main); for i in 4: await process_frame
	var w := func(e: Dictionary, me := true) -> int: return Stage.whose(e, main.run.sim, me)
	for t: int in [0, 1]:
		for k: String in ["BASKET", "GOAL", "FIRE"]: ok(w.call({"type": k, "team": t}) == t, "%s of side %d" % [k, t]); ok(w.call({"type": k, "team": t}, false) == 0, "%s, nobody plays" % k)
		ok(w.call({"type": "DUNK", "who": t * 3}) == t, "dunk of side %d" % t); ok(w.call({"type": "GAME_OVER", "winner": t}) == t, "won by side %d" % t); ok(w.call({"type": "MATCH_POINT", "team": t, "both": false}) == t and w.call({"type": "MATCH_POINT", "team": t, "both": true}) == 0, "match point of side %d" % t)
	for k: String in ["BLOCK", "ANKLES", "STEAL", "NUTMEG", "BEAT", "ULT", "TIME_UP", "SHOT"]: ok(w.call({"type": k, "who": 4, "id": 4}) == 0, "%s is good to see, whoever does it" % k)
	var pitch := FbStage.new(); pitch.goals.append(FbGoal.new()); pitch.goals.append(FbGoal.new())
	for S: Stage in [main.stage, pitch]:
		var fb := S is FbStage; S.beat = 0.0; S.foe = 0.0; S.want = 0.0; S.party = true; S.burning = {}; S.set_process(false); var hit := {"type": "GOAL" if fb else "BASKET", "team": 1, "gold": true, "kind": PlayerSim.Act.DUNK, "at": Vector3.ZERO}
		S.show = 50.0; S.event(hit, 1); ok(S.foe == 1.0 and S.beat >= 0.9 and S.show == 50.0, "%s: theirs: the rest is sad from the first moment, no fireworks" % fb, "%s %s %s" % [S.foe, S.beat, S.show])
		S.beat = 0.5; S.event({"type": "STEAL"}, 0); S._people(0.1); ok(S.foe == 1.0, "%s: something small does not turn them round" % fb, str(S.foe)); S.event(hit, 0); ok(S.want == 0.0 and S.foe > 0.9 and S.show == 0.0, "%s: ours: fireworks, and they turn round" % fb, "%s %s" % [S.want, S.foe]); for i in 12: S._people(1.0 / 60.0)
		ok(S.foe == 0.0, "%s: in a fifth of a second" % fb, str(S.foe))
	pitch.beat = 0.0; pitch.event({"type": "GOAL", "team": 1, "at": Vector3.ZERO}, 1); pitch.beat = 0.3; pitch.cheer(0.7, -1); ok(pitch.want == 1.0 and pitch.beat == 0.7, "a goal shown once more changes nobody's mind", "%s %s" % [pitch.want, pitch.beat])
	var st: Stage = main.stage; st.beat = 0.0; st.event({"type": "FIRE", "team": 1}, 1); st.beat = 0.55; for i in 30: st._people(1.0 / 60.0)
	ok(st.foe == 1.0, "their fire keeps only their own people on their feet"); st.event({"type": "FIRE", "team": 0}, 0); st.beat = 0.55; for i in 30: st._people(1.0 / 60.0)
	ok(st.foe == 0.0, "both on fire: everybody is on his feet"); st.event({"type": "FIRE_END", "team": 1}); st.event({"type": "FIRE_END", "team": 0}); ok(st.burning.is_empty(), "the fires are out")
	var uv: PackedVector2Array = st.fine.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV]; var who := {}; for q in uv: who[snappedf(fposmod(q.x, 1.0), 0.0001)] = true
	var few := who.keys().filter(func(p: float) -> bool: return fposmod(p * 17.9, 1.0) > 0.72).size(); ok(few >= who.size() * 0.12 and few <= who.size() * 0.35, "some, but not many, are for the others", "%d of %d" % [few, who.size()])
	var a := FileAccess.get_file_as_string("res://shaders/crowd.gdshader"); var b := FileAccess.get_file_as_string("res://fb/view/stage/fb_crowd.gdshader"); var n := 0
	for l: String in a.split("\n"): if "sad" in l or "foe" in l: n += 1; ok(l in b, "both crowds do the same", l.left(80))
	ok(n == 3 and "17.9), 0.72)" in a, "the shader knows the few", str(n))
	var ear := Ear.new(); ear.joy(1.0, false); ok(ear.heard.size() == 1 and ear.heard[0][1] == 1.0, "ours: the cheer, whole"); ear.heard = []; ear.joy(1.0, true); ok(ear.heard.size() == 2 and ear.heard[0][1] < 0.5 and ear.heard[1][0] == "ooh" and ear.heard[1][2] < 0.9, "theirs: a few shout, the rest groans", str(ear.heard)); ear.free()
	print("crowd_side: %d checks, %d failed" % [done, fails]); quit(1 if fails else 0)
