class_name ClipLib
## Baked motion clips (tools/pipeline/bake_anim.py): per frame a hips offset and 19 local rotations.
const NB := 19
static var clips := {}
class Clip:
	var name := ""
	var n := 0
	var loop := false
	var dur := 1.0
	var speed := 0.0
	var marks := {}
	var q: Array[Quaternion] = []
	var h: PackedVector3Array = []

static func ready() -> void:
	if not clips.is_empty(): return
	var meta: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/anim/clips.json"))
	var b := FileAccess.get_file_as_bytes("res://assets/anim/clips.bin")
	for k: String in meta.clips:
		var m: Dictionary = meta.clips[k]
		var c := Clip.new(); c.name = k; c.n = int(m.frames); c.loop = m.loop > 0; c.dur = m.dur; c.speed = m.get("speed", 0.0); c.marks = m.get("marks", {})
		var o := int(m.off) * 2
		for f in c.n:
			c.h.append(Vector3(b.decode_s16(o), b.decode_s16(o + 2), b.decode_s16(o + 4)) / 8192.0); o += 6
			for i in NB:
				c.q.append(Quaternion(b.decode_s16(o) / 32767.0, b.decode_s16(o + 2) / 32767.0, b.decode_s16(o + 4) / 32767.0, b.decode_s16(o + 6) / 32767.0).normalized()); o += 8
		clips[k] = c

## Adds clip c at normalised time u with weight w to an accumulating pose.
static func add(pose: Array[Quaternion], hips: Vector3, c: Clip, u: float, w: float, first: bool) -> Vector3:
	var x := fposmod(u, 1.0) * c.n if c.loop else clampf(u, 0.0, 1.0) * (c.n - 1)
	var a := int(x); var f := x - a
	if a >= c.n: a = 0
	var b := (a + 1) % c.n if c.loop else mini(a + 1, c.n - 1)
	var ia := a * NB; var ib := b * NB
	var q := c.q; var e := 1.0 - f
	if first:
		for i in NB: pose[i] = (q[ia + i] * e + q[ib + i] * f) * w
	else:
		for i in NB: var r := q[ia + i] * e + q[ib + i] * f; var p := pose[i]; pose[i] = p + r * (w if p.dot(r) >= 0.0 else -w)
	return hips + c.h[a].lerp(c.h[b], f) * w
