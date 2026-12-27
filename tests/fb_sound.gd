extends SceneTree
## CR-180: football sounds like football, and the ball of either sport is heard on a telephone.
##   godot --headless --path game -s ../tests/fb_sound.gd
class Ear extends Sound:
	var heard: Array = []
	func play(n: String, vol := 1.0, pitch := 1.0) -> void: heard.append([n, vol, pitch])
const OWN := ["fb_kick", "fb_strike", "fb_bounce", "fb_wall", "fb_post", "fb_net", "fb_slide"]
const RATE := 32000.0
## What happens to the ball: the event, and the sound it has to make.
const SAID := [[{"type": "TOUCH", "id": 0}, "fb_kick"], [{"type": "PASS", "id": 0}, "fb_kick"], [{"type": "SHOT", "id": 0, "power": 0.8}, "fb_strike"], [{"type": "TRAP", "id": 0}, "fb_kick"], [{"type": "BOUNCE", "v": 5.0}, "fb_bounce"],
	[{"type": "WALL", "v": 9.0, "wire": false}, "fb_wall"], [{"type": "POST"}, "fb_post"], [{"type": "BAR"}, "fb_post"], [{"type": "NET", "v": 12.0}, "fb_net"], [{"type": "BLOCK", "id": 3}, "fb_kick"], [{"type": "STEAL", "id": 3}, "fb_kick"], [{"type": "INTERCEPT", "id": 3}, "fb_kick"], [{"type": "SLIDE", "id": 3}, "fb_slide"]]
const FOREIGN := ["bounce0", "bounce1", "bounce2", "rim0", "rim1", "board", "net", "swish", "layin", "dunk", "catch", "swat", "squeak0", "squeak1", "squeak2", "squeak3"]
var checks := 0
var bad := 0
func ok(yes: bool, what: String) -> void:
	checks += 1
	if not yes: bad += 1; print("FAIL ", what)
func _initialize() -> void: _go.call_deferred()
func samples(n: String) -> PackedFloat32Array:
	var b := FileAccess.get_file_as_bytes("res://assets/audio/%s.wav" % n); var o := PackedFloat32Array(); var at := 12
	if b.size() < 44 or b.decode_u16(22) != 1 or b.decode_u32(24) != int(RATE) or b.decode_u16(34) != 16: return o
	while at + 8 < b.size() and b.slice(at, at + 4).get_string_from_ascii() != "data": at += 8 + b.decode_u32(at + 4)
	for i in range(at + 8, mini(at + 8 + b.decode_u32(at + 4), b.size()) - 1, 2): o.append(b.decode_s16(i) / 32768.0)
	return o
## The loudest 30 ms that a small loudspeaker gives of it, in dB: 24 dB an octave are lost under 480 Hz (a model, no measured telephone).
func small(n: String, vol: float, pitch: float) -> float:
	var x := samples(n); var w := TAU * 480.0 / (RATE * pitch)
	for q: float in [0.5412, 1.3066]:
		var c := cos(w); var al := sin(w) / (2.0 * q); var a0 := 1.0 + al; var b0 := (1.0 + c) / 2.0 / a0; var b1 := -(1.0 + c) / a0; var a1 := -2.0 * c / a0; var a2 := (1.0 - al) / a0; var x1 := 0.0; var x2 := 0.0; var y1 := 0.0; var y2 := 0.0
		for i in x.size(): var v := x[i]; var y := b0 * (v + x2) + b1 * x1 - a1 * y1 - a2 * y2; x2 = x1; x1 = v; y2 = y1; y1 = y; x[i] = y
	var m := int(0.03 * RATE * pitch); var sum := 0.0; var top := 1e-12
	for i in x.size():
		sum += x[i] * x[i] - (x[i - m] * x[i - m] if i >= m else 0.0); top = maxf(top, sum / m)
	return 10.0 * log(top) / log(10.0) + 20.0 * log(vol) / log(10.0)
func _go() -> void:
	for n: String in OWN:
		var x := samples(n); ok(n in Sound.NAMES and x.size() > 3000, "F1 %s: there, mono, 32 kHz" % n); if x.is_empty(): continue
		var top := 0.0; var mean := 0.0; for v in x: top = maxf(top, absf(v)); mean += v / x.size()
		ok(top > 0.5 and top < 0.97 and absf(mean) < 0.01, "F2 %s: does not clip, lies in the middle: %.2f %.4f" % [n, top, mean]); ok(absf(x[0]) < 0.05 and absf(x[-1]) < 0.01, "F2 %s: no click at either end: %.3f %.3f" % [n, x[0], x[-1]]); ok(x.size() / RATE <= 1.2, "F2 %s: short" % n)
	var ear := Ear.new(); root.add_child(ear); await process_frame; var f := FbMatch.new(); f.sound = ear; f.run = FbRunner.new(); var L := Roster.LIST; root.add_child(f.run); f.run.set_physics_process(false); f.run.start([L[0], L[1], L[2]], [L[3], L[4], L[5]], [2, 2, 2, 2, 2, 2], 3, {"human": 0})
	var loud := {}
	for s: Array in SAID:
		ear.heard.clear(); f._hear(s[0]); var names := ear.heard.map(func(h: Array) -> String: return h[0]); ok(s[1] in names and not names.any(func(n: String) -> bool: return n in FOREIGN), "F3 %s sounds like football: %s" % [s[0].type, names])
		for h: Array in ear.heard: if h[0] == s[1]: ok(h[1] > 0.0 and h[1] <= 1.0 and h[2] > 0.6 and h[2] < 1.4, "F3 %s: %s" % [s[0].type, h]); loud[s[0].type] = small(h[0], h[1], h[2])
	print("on a small loudspeaker, dB: ", loud.keys().map(func(k: String) -> String: return "%s %.1f" % [k, loud[k]]))
	ok(loud.SHOT > loud.PASS + 2.0 and loud.PASS > loud.TOUCH + 6.0 and loud.TOUCH > -40.0, "F4 a shot is louder than a pass, a pass than a touch"); ok(loud.SHOT > small("squeak0", 0.4, 0.8) - 1.0 and loud.POST > loud.WALL, "F4 a shot is not lost beside a shoe, a post rings out")
	for i in 3: var b := small("bounce%d" % i, 0.5, 1.0); ok(b > -27.0, "F5 a dribble is heard: bounce%d %.1f dB" % [i, b])
	f.run.queue_free(); f.free(); print("fb_sound: %d checks, %d failed" % [checks, bad]); quit(1 if bad else 0)
