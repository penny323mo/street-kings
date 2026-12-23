shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
// All short effects of the game in one draw call. An instance is written once, when it is born; this moves, turns, shapes and fades it.
// Its matrix is no matrix but data: column 0 speed, 1 direction (half length) or (size at birth, size at death, turn), 2 (birth, life, width), 3 place. INSTANCE_CUSTOM: kind, seed, weight, lies flat.
uniform float now = 0.0;
varying flat float kind; varying flat float age; varying flat float seed; varying vec4 col; varying vec2 q;
float h1(float n) { return fract(sin(n * 91.345) * 47453.5453); }
void vertex() {
	vec3 vel = MODEL_MATRIX[0].xyz, b = MODEL_MATRIX[1].xyz, c = MODEL_MATRIX[2].xyz, at = MODEL_MATRIX[3].xyz; float t = now - c.x; age = t / max(c.y, 1e-3); kind = INSTANCE_CUSTOM.x; seed = INSTANCE_CUSTOM.y; col = COLOR; q = UV * 2.0 - 1.0; vec3 p = vec3(0.0, -99.0, 0.0);
	if (age >= 0.0 && age < 1.0) {
		vec3 right = INV_VIEW_MATRIX[0].xyz, up = INV_VIEW_MATRIX[1].xyz; float k = 1.0 - age;
		if (kind < 0.5) {                                              // streak: a thin diamond along its own direction that closes as it fades
			at += vel * t; vec3 d = b * (0.35 + 0.65 * k); vec3 s = cross(d, INV_VIEW_MATRIX[3].xyz - at); float l = length(s); s = l > 1e-5 ? s / l : right; p = at + d * q.y + s * q.x * c.z * (0.4 + 0.6 * k); col.a *= min(1.0, k * 2.0);
		} else {
			float drag = INSTANCE_CUSTOM.z < 0.0 ? 5.0 : 1.2; at += vel * (1.0 - exp(-drag * t)) / drag; at.y -= max(INSTANCE_CUSTOM.z, 0.0) * 0.5 * t * t; at.y = max(at.y, 0.015);
			float e = 1.0 - pow(1.0 - age, kind > 2.5 && kind < 3.5 || kind > 7.5 ? 3.0 : 4.0); float r = mix(b.x, b.y, e); float a = b.z + (kind > 5.5 && kind < 6.5 ? t * (h1(seed) - 0.5) * 22.0 : 0.0);
			vec2 u = vec2(q.x * cos(a) - q.y * sin(a), q.x * sin(a) + q.y * cos(a)) * r; if (kind > 5.5 && kind < 6.5) u.x *= abs(cos(t * (6.0 + 8.0 * h1(seed + 3.0))));
			p = INSTANCE_CUSTOM.w > 0.5 ? at + vec3(u.x, 0.0, u.y) : at + right * u.x + up * u.y;
		}
	}
	VERTEX = p; POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(p, 1.0);
}
float star(vec2 p, float n, float deep, float s) { float a = atan(p.y, p.x); float w = h1(floor((a / TAU + 0.5) * n) + s) * 0.35; float z = abs(fract((a / TAU + 0.5) * n) - 0.5) * 2.0; return length(p) - mix(deep, 1.0 - w, pow(z, 1.4)); }
void fragment() {
	float r = length(q), d = 1.0, w = fwidth(r) * 1.2 + 1e-4; vec3 c = col.rgb; float a = col.a;
	if (kind < 0.5) { d = abs(q.x) + abs(q.y) - 1.0; w = fwidth(d); a *= smoothstep(w, -w, d); }
	else if (kind < 1.5) {                                             // puff of dust: cut into from one side as it dies
		float ang = atan(q.y, q.x); d = r - 0.80 - 0.12 * sin(ang * 5.0 + seed * 6.0); float bite = 0.95 - length(q - vec2(cos(seed * 6.28), sin(seed * 6.28)) * (1.5 - 1.55 * age)); a *= smoothstep(w, -w, d) * smoothstep(-w, w, -bite + 0.0 + (1.0 - age) * 2.0 - 1.0 + 0.35 * r); c *= mix(0.80, 1.06, smoothstep(-0.2, 0.0, q.y + q.x * 0.5)); }
	else if (kind < 2.5) { float n = pow(abs(q.x), 0.55) + pow(abs(q.y), 0.55); d = n - 1.0; w = fwidth(d); a *= smoothstep(w, -w, d) * min(1.0, (1.0 - age) * 3.0); c = mix(c, vec3(1.0), smoothstep(0.75, 0.35, n)); }      // four-pointed glint
	else if (kind < 3.5) { float th = 0.20 * (1.0 - age) * (1.0 - age) + 0.015; d = abs(r - 0.92 + th) - th; a *= smoothstep(w, -w, d) * min(1.0, (1.0 - age) * 2.0); }                                                             // ring
	else if (kind < 4.5) {                                             // comic impact: two spiky stars, stepped like drawn frames
		float f = floor(age * 5.0); vec2 p = q * (1.0 + 0.08 * f); float o = star(p, 13.0, 0.46, seed + f), i = star(p * 1.45, 11.0, 0.42, seed + 7.0 + f); w = fwidth(o) * 1.2; float hole = smoothstep(0.55, 1.0, age) * 0.75; a *= smoothstep(w, -w, o) * step(hole, r); c = mix(c, vec3(1.0, 0.99, 0.93), smoothstep(w, -w, i)); }
	else if (kind < 5.5) {                                             // slash: a crescent that runs round
		float ang = atan(q.y, q.x) / TAU + 0.5; float run = clamp(ang * 1.7 - age * 1.7 + 0.55, 0.0, 1.0); float th = 0.24 * sin(ang * PI) * smoothstep(0.0, 0.3, run) * smoothstep(1.0, 0.6, run); d = abs(r - 0.76) - th; a *= smoothstep(w, -w, d); c = mix(c, vec3(1.0), smoothstep(0.02, -0.08, d)); }
	else if (kind < 6.5) { if (abs(q.x) > 0.95 || abs(q.y) > 0.55) discard; a *= min(1.0, (1.0 - age) * 4.0); }                                                                                                                     // paper
	else if (kind < 7.5) { float g = max(0.0, 1.0 - r); a *= g * g * (1.0 - age); }                                                                                                                                                 // soft light
	else {                                                             // shock over the floor: ring with teeth and a faint second one
		float ang = atan(q.y, q.x); float tooth = 0.05 * abs(sin(ang * 9.0 + seed * 6.0)); float th = 0.13 * (1.0 - age) + 0.01; d = min(abs(r - 0.90 + th) - th + tooth * (1.0 - age), abs(r - 0.62) - 0.025 * (1.0 - age)); a *= smoothstep(w, -w, d) * min(1.0, (1.0 - age) * 1.8); }
	if (a < 0.01) discard;
	ALBEDO = c; ALPHA = a;
}
