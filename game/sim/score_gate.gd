class_name ScoreGate
extends RefCounted
## Only owner of armed / latch (docs/07 §4). Every piece of free ball path passes through seg() in time order.
## Side changes are found at the analytic roots of r = centre line and y = rim height, never at step ends.
var armed := false
var latch := false
var below := false
var inside := false
var above := false
var scored := false        # set for the caller, who clears it
var from_below := false
var bad_radius := false

func reset(p: Vector3) -> void:
	armed = false; latch = false; below = false; scored = false; from_below = false; bad_radius = false
	resync(p)

func resync(p: Vector3) -> void:
	inside = Vector2(p.x, p.z).length() < Court.RIM_C
	above = p.y >= Court.HOOP_Y

func arm_dunk(p: Vector3) -> void:      # legal dunk release event
	resync(p); armed = true

func seg(p: Vector3, v: Vector3, g: float, h: float) -> void:
	if absf(p.x) > 1.0 and absf(p.x + v.x * h) > 1.0: return
	var a := v.x * v.x + v.z * v.z
	var b := p.x * v.x + p.z * v.z
	var c := p.x * p.x + p.z * p.z - Court.RIM_C * Court.RIM_C
	var cut: Array[float] = [0.0]
	var disc := b * b - a * c
	if a > 1e-12 and disc > 0.0:
		var q := sqrt(disc)
		for u: float in [(-b - q) / a, (-b + q) / a]:
			if u > 0.0 and u < h: cut.append(u)
	if g > 0.0:
		var k := v.y * v.y + 2.0 * g * (p.y - Court.HOOP_Y)
		if k > 0.0:
			var q2 := sqrt(k)
			for u: float in [(v.y - q2) / g, (v.y + q2) / g]:
				if u > 0.0 and u < h: cut.append(u)
	elif absf(v.y) > 1e-12:
		var u3 := (Court.HOOP_Y - p.y) / v.y
		if u3 > 0.0 and u3 < h: cut.append(u3)
	cut.append(h)
	cut.sort()
	for i in cut.size() - 1:
		var u := cut[i]; var w := cut[i + 1]
		if w <= u: continue
		var m := (u + w) * 0.5
		var ins := Vector2(p.x + v.x * m, p.z + v.z * m).length() < Court.RIM_C
		var ab := p.y + v.y * m - 0.5 * g * m * m >= Court.HOOP_Y
		if ins != inside:
			inside = ins
			armed = ins and not below and p.y + v.y * u - 0.5 * g * u * u >= Court.HOOP_Y + Court.ARM_H
		if ab != above:
			above = ab
			if ins:
				if ab:
					below = true; armed = false; from_below = true
				else:
					var rr := Vector2(p.x + v.x * u, p.z + v.z * u).length()
					if rr > Court.RIM_INNER - Court.R + 0.004: bad_radius = true
					if armed and not latch: latch = true; scored = true
					armed = false
