extends SceneTree
## CR-128: one hears which signature move opens, in both sports; the layers do not clip; the late ones wait while the game is paused.
##   godot --headless --path game -s ../tests/ult_sound.gd
class Ear extends Sound:
	var heard: Array = []
	func play(n: String, vol := 1.0, pitch := 1.0) -> void: heard.append([n, vol, pitch])
const BB := ["shadow", "still", "net", "gate", "comet", "glide", "phantom", "rain", "bull", "sky", "gift", "quake"]
const FB := ["shadow", "still", "net", "gate", "comet", "glide", "phantom", "bend", "iron", "sky", "tide", "quake"]
var checks := 0
var bad := 0
func ok(yes: bool, what: String) -> void:
	checks += 1
	if not yes: bad += 1; print("FAIL ", what)
func _initialize() -> void: _go.call_deferred()

## The file itself: what the engine imports from it is packed. All of ours are mono, 16 bits, 32,000 a second (tools/pipeline/audio.py).
const RATE := 32000
func samples(n: String) -> PackedFloat32Array:
	var b := FileAccess.get_file_as_bytes("res://assets/audio/%s.wav" % n); var o := PackedFloat32Array(); var at := 12
	if b.size() < 44 or b.decode_u16(22) != 1 or b.decode_u32(24) != RATE or b.decode_u16(34) != 16: return o
	while at + 8 < b.size() and b.slice(at, at + 4).get_string_from_ascii() != "data": at += 8 + b.decode_u32(at + 4)
	for i in range(at + 8, mini(at + 8 + b.decode_u32(at + 4), b.size()) - 1, 2): o.append(b.decode_s16(i) / 32768.0)
	return o
## The loudest moment of all the layers together, each at its own pitch.
func peak(layers: Array) -> float:
	var sum := PackedFloat32Array(); sum.resize(3 * RATE); var top := 0.0
	for s: Array in layers:
		var x := samples(s[0]); var at := int(float(s[3]) * RATE); var i := 0
		if x.is_empty(): return 99.0
		while int(i * float(s[2])) < x.size() and at + i < sum.size():
			sum[at + i] += x[int(i * float(s[2]))] * float(s[1]); i += 1
	for v in sum: top = maxf(top, absf(v))
	return top

func _go() -> void:
	var own := {}
	for c: Dictionary in Roster.LIST: own[c.ult] = true; ok(Sound.ULT.has(c.ult), "S1 basketball: %s has no sound of its own" % c.ult); var f_ult := String(FbRoster.of(c).fb.ult); ok(f_ult in FB and Sound.ULT.has(f_ult), "S1 football: %s has no sound of its own" % f_ult)
	for k: String in own: ok(k in BB, "the test does not know the move " + k)
	for set_: Array in [BB, FB]:
		var seen := {}
		for k: String in set_: var key := str(Sound.ULT.get(k, [])); ok(not seen.has(key), "S1 %s sounds like %s" % [k, seen.get(key, "")]); seen[key] = k
	for k: String in Sound.ULT:
		for s: Array in Sound.ULT[k]: ok(s[0] in Sound.NAMES and s[1] > 0.0 and s[1] <= 1.0 and s[2] > 0.2 and s[3] >= 0.0 and s[3] < 0.8, "S2 %s: %s" % [k, s])
		var top := peak(Sound.ULT[k]); ok(top > 0.4 and top < 1.0, "S3 %s: loudest %.2f" % [k, top])
	var ear := Ear.new(); root.add_child(ear); await process_frame
	for k: String in BB:
		ear.heard.clear(); ear.later.clear(); ear._on({"type": "ULT", "who": 0, "kind": k}); var at_once := ear.heard.size()
		ok(at_once >= 2, "S1 %s: silent when it opens" % k); paused = true
		for i in 5: await process_frame
		ok(ear.heard.size() == at_once, "S5 %s: goes on while the game is paused" % k); paused = false; ear._late(1.0)
		ok(ear.heard.size() == Sound.ULT[k].size() + 1 and ear.later.is_empty(), "S1 %s: %d of %d layers" % [k, ear.heard.size() - 1, Sound.ULT[k].size()])
	ear.ult("rain"); ok(not ear.later.is_empty(), "S5 nothing waits"); var r := MatchRunner.new(); ear.bind(r); ok(ear.later.is_empty(), "S5 the last match is still heard in the next"); ear.run = null; r.free()
	var f := FbMatch.new(); f.sound = ear
	for k: String in FB: ear.heard.clear(); ear.later.clear(); f._hear({"type": "ULT", "who": 0, "kind": k}); ok(ear.heard.size() >= 2, "S4 football %s: silent" % k)
	ear.heard.clear()
	for e: float in [0.0, 60.0, 99.9, 100.0, 100.0, 100.0]: f._bar(e)
	ok(ear.heard.size() == 1 and ear.heard[0][0] == "full", "S4 a full bar: %s" % [ear.heard])
	for e: float in [0.0, 40.0, 100.0]: f._bar(e)
	ok(ear.heard.size() == 2, "S4 the second full bar: %s" % [ear.heard]); f.free()
	print("ult_sound: %d checks, %d failed" % [checks, bad]); quit(1 if bad else 0)
