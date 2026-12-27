shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled;
// All short effects of the game in one draw call. An instance is written once, when it is born; this moves, turns, shapes and fades it.
// Its matrix is no matrix but data: column 0 speed, 1 direction (half length) or (size at birth, size at death, turn), 2 (birth, life, width), 3 place. INSTANCE_CUSTOM: kind, seed, weight, lies flat.
uniform float now = 0.0;
varying flat float kind; varying flat float age; varying flat float seed; varying vec4 col; varying vec2 q;
float h1(float n) { return fract(sin(n * 91.345) * 47453.5453); }
void vertex() {
	vec3 vel = MODEL_MATRIX[0].xyz, b = MODEL_MATRIX[1].xyz, c = MODEL_MATRIX[2].xyz, at = MODEL_MATRIX[3].xyz; float t = now - c.x; age = t / max(c.y, 1e-3); kind = INSTANCE_CUSTOM.x; seed = INSTANCE_CUSTOM.y; col = COLOR; q = UV * 2.0 - 1.0; vec3 p = vec3(0.0, -99.0, 0.0);
	if (age >= 0.0 && age < 1.0 && (kind < 8.5 || (CAMERA_VISIBLE_LAYERS & 1u) == 1u)) {          // the small picture of the ring shows the ball in the net: flames, lightning and the crown stay out of it
		vec3 right = INV_VIEW_MATRIX[0].xyz, up = INV_VIEW_MATRIX[1].xyz; float k = 1.0 - age;
		if (kind > 8.5 && kind < 9.5) {                                 // beam: stands on its place and turns to the camera
			vec3 s = cross(vec3(0.0, 1.0, 0.0), INV_VIEW_MATRIX[3].xyz - at); s = normalize(s + vec3(1e-5, 0.0, 0.0)); float g = 1.0 - pow(1.0 - min(age * 5.0, 1.0), 3.0); q.y = UV.y; p = at + s * q.x * b.x * (0.35 + 0.65 * k) + vec3(0.0, b.y * g * (1.0 - UV.y), 0.0);
		} else if (kind > 10.5 && kind < 11.5) {                         // bolt: from end to end, it does not travel
			vec3 s = cross(b, INV_VIEW_MATRIX[3].xyz - at); float l = length(s); s = l > 1e-5 ? s / l : right; p = at + b * q.y + s * q.x * c.z;
		} else if (kind < 0.5) {                                              // streak: a thin diamond along its own direction that closes as it fades
			at += vel * t; vec3 d = b * (0.35 + 0.65 * k); vec3 s = cross(d, INV_VIEW_MATRIX[3].xyz - at); float l = length(s); s = l > 1e-5 ? s / l : right; p = at + d * q.y + s * q.x * c.z * (0.4 + 0.6 * k); col.a *= min(1.0, k * 2.0);
		} else {
			float drag = INSTANCE_CUSTOM.z < 0.0 ? 5.0 : 1.2; at += vel * (1.0 - exp(-drag * t)) / drag; at.y -= max(INSTANCE_CUSTOM.z, 0.0) * 0.5 * t * t; at.y = max(at.y, 0.015);
			float e = 1.0 - pow(1.0 - age, kind > 2.5 && kind < 3.5 || kind > 7.5 ? 3.0 : 4.0); if (kind > 11.5) e = 1.0 - pow(1.0 - min(age * 9.0, 1.0), 3.0); float r = mix(b.x, b.y, e); float a = b.z + (kind > 5.5 && kind < 6.5 ? t * (h1(seed) - 0.5) * 22.0 : 0.0);
			vec2 u = vec2(q.x * cos(a) - q.y * sin(a), q.x * sin(a) + q.y * cos(a)) * r; if (kind > 5.5 && kind < 6.5) u.x *= abs(cos(t * (6.0 + 8.0 * h1(seed + 3.0))));
			p = INSTANCE_CUSTOM.w > 0.5 ? at + vec3(u.x, 0.0, u.y) : at + right * u.x + up * u.y;
		}
	}
	VERTEX = p; POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(p, 1.0);
}
float star(vec2 p, float n, float deep, float s) { float a = atan(p.y, p.x); float w = h1(floor((a / TAU + 0.5) * n) + s) * 0.35; float z = abs(fract((a / TAU + 0.5) * n) - 0.5) * 2.0; return length(p) - mix(deep, 1.0 - w, pow(z, 1.4)); }
float zig(float y, float s) { float f = floor(y), u = y - f; return mix(h1(f + s), h1(f + 1.0 + s), u) - 0.5; }
// The page is made of light and paint: `lum` says how much of a piece is added to what lies behind it instead of covering it.
vec3 to_page(vec3 c) { return mix(1.055 * pow(max(c, vec3(0.0)), vec3(1.0 / 2.4)) - 0.055, 12.92 * c, lessThan(c, vec3(0.0031308))); }
vec3 of_page(vec3 c) { return mix(pow((c + 0.055) / 1.055, vec3(2.4)), c / 12.92, lessThan(c, vec3(0.04045))); }
void fragment() {
	float r = length(q), d = 1.0, w = fwidth(r) * 1.2 + 1e-4, lum = 0.0; vec3 c = col.rgb; float a = col.a;
	if (kind < 0.5) { d = abs(q.x) + abs(q.y) - 1.0; w = fwidth(d); a *= smoothstep(w, -w, d); }
	else if (kind < 1.5) {                                             // puff of dust: cut into from one side as it dies
		float ang = atan(q.y, q.x); d = r - 0.80 - 0.12 * sin(ang * 5.0 + seed * 6.0); float bite = 0.95 - length(q - vec2(cos(seed * 6.28), sin(seed * 6.28)) * (1.5 - 1.55 * age)); a *= smoothstep(w, -w, d) * smoothstep(-w, w, -bite + 0.0 + (1.0 - age) * 2.0 - 1.0 + 0.35 * r); c *= mix(0.80, 1.06, smoothstep(-0.2, 0.0, q.y + q.x * 0.5)); }
	else if (kind < 2.5) { float n = pow(abs(q.x), 0.55) + pow(abs(q.y), 0.55); d = n - 1.0; w = fwidth(d); a *= smoothstep(w, -w, d) * min(1.0, (1.0 - age) * 3.0); c = mix(c, vec3(1.0), smoothstep(0.75, 0.35, n)); }      // four-pointed glint
	else if (kind < 3.5) {                                             // ring: one round stroke of a dry brush, thick and thin, that breaks up as it dies
		float ang = atan(q.y, q.x) / TAU + 0.5, th = (0.17 * (1.0 - age) * (1.0 - age) + 0.012) * (0.62 + 0.38 * sin(ang * TAU * 2.0 + seed * 40.0) + 0.16 * sin(ang * TAU * 7.0 + seed * 11.0)); d = abs(r - 0.86 + 0.025 * sin(ang * TAU * 3.0 + seed * 23.0)) - th;
		float hair = h1(floor(ang * 46.0) + seed * 60.0), cut_ = smoothstep(0.0, 0.25, hair + 0.95 - age * 1.7); a *= smoothstep(w, -w, d) * cut_ * min(1.0, (1.0 - age) * 2.5); }                                                             // ring
	else if (kind < 4.5) {                                             // comic impact: two spiky stars, stepped like drawn frames
		float f = floor(age * 5.0); vec2 p = q * (1.0 + 0.08 * f); float o = star(p, 13.0, 0.46, seed + f), i = star(p * 1.45, 11.0, 0.42, seed + 7.0 + f); w = fwidth(o) * 1.2; float hole = smoothstep(0.55, 1.0, age) * 0.75; a *= smoothstep(w, -w, o) * step(hole, r); c = mix(c, vec3(1.0, 0.99, 0.93), smoothstep(w, -w, i)); }
	else if (kind < 5.5) {                                             // slash: a crescent that runs round
		float ang = atan(q.y, q.x) / TAU + 0.5; float run = clamp(ang * 1.7 - age * 1.7 + 0.55, 0.0, 1.0); float th = 0.24 * sin(ang * PI) * smoothstep(0.0, 0.3, run) * smoothstep(1.0, 0.6, run); d = abs(r - 0.76) - th; a *= smoothstep(w, -w, d); c = mix(c, vec3(1.0), smoothstep(-0.04, -0.12, d) * 0.8); lum = 0.35; }
	else if (kind < 6.5) { if (abs(q.x) > 0.95 || abs(q.y) > 0.55) discard; a *= min(1.0, (1.0 - age) * 4.0); }                                                                                                                     // paper
	else if (kind < 7.5) { float g = max(0.0, 1.0 - r); a *= g * g * (1.0 - age); lum = 0.6; }                                                                                                                                                 // soft light
	else if (kind > 8.5 && kind < 9.5) {                               // beam of light: a white heart, streaks that climb, nothing at the top
		float x = abs(q.x), up = 1.0 - q.y, st = 0.65 + 0.35 * sin(q.x * 23.0 + seed * 40.0) * sin(q.x * 9.0 - seed * 17.0 + now * 9.0); float core = smoothstep(0.34, 0.05, x) * (1.0 - age); float g = (1.0 - x) * (1.0 - x) * st;
		a *= clamp(g + core, 0.0, 1.0) * pow(1.0 - up, 1.2) * min(1.0, (1.0 - age) * 1.8); c = mix(c, vec3(1.0), core * 0.85); lum = 0.75; }
	else if (kind > 9.5 && kind < 10.5) {                              // a tongue of drawn flame: dark edge, bright heart
		float y = 0.5 + q.y * 0.5, sway = 0.30 * sin(y * 5.5 - now * 15.0 + seed * 6.28) * y, h = 0.74 * pow(max(y, 0.0), 0.42) * pow(max(1.0 - y, 0.0), 0.80) * 1.55 * (1.0 - 0.35 * age); float x = abs(q.x + sway); d = x - h; w = fwidth(d) + 1e-4;
		float heart = smoothstep(w, -w, x - h * 0.50 + 0.10 * y) * step(y, 0.72); a *= smoothstep(w, -w, d) * min(1.0, (1.0 - age) * 2.5); c = mix(c, mix(c, vec3(1.0, 1.0, 0.86), 0.58), heart); lum = 0.25; }
	else if (kind > 10.5 && kind < 11.5) {                             // lightning: a white line that jumps, light round it
		float s = seed * 37.0 + floor(now * 26.0) * 5.0, ends = 1.0 - q.y * q.y; float x = q.x - (zig(q.y * 4.0 + 9.0, s) * 1.15 + zig(q.y * 11.0 + 20.0, s + 3.0) * 0.35) * min(ends * 2.0, 1.0); d = abs(x); float t = 0.085 * (1.0 - 0.6 * age); w = fwidth(x) + 1e-4;
		float heart = smoothstep(t + w, t - w, d), g = max(0.0, 1.0 - d * 1.9); a *= clamp(heart + g * g * 0.55, 0.0, 1.0) * min(1.0, (1.0 - age) * 3.0) * smoothstep(0.0, 0.08, ends); c = mix(c, vec3(1.0), heart); lum = 0.6; }
	else if (kind > 11.5 && kind < 12.5) {                             // paint thrown on the ground: a blot with fingers, and drops round it
		float n = 11.0, ang = atan(q.y, q.x) / TAU + 0.5, z = ang * n, i = floor(z), u = abs(fract(z) - 0.5) * 2.0, long_ = h1(mod(i, n) + seed * 90.0); float f = 0.46 + 0.05 * sin(ang * TAU * 3.0 + seed * 20.0) + 0.03 * sin(ang * TAU * 5.0 + seed * 7.0) + (0.05 + 0.36 * long_ * long_) * smoothstep(0.80, 0.30 - 0.15 * long_, u);
		d = r - f; for (int k = 0; k < 7; k++) { float e = h1(float(k) * 3.7 + seed * 50.0), g = h1(float(k) * 9.1 + seed * 31.0); vec2 o = vec2(cos(e * TAU), sin(e * TAU)) * (0.66 + 0.26 * g); d = min(d, length(q - o) - 0.030 - 0.055 * h1(g * 77.0)); }
		w = fwidth(r) * 1.3 + 1e-4; a *= smoothstep(w, -w, d) * min(1.0, (1.0 - age) * 3.2); c *= mix(0.62, 1.12, smoothstep(-0.02, -0.07, d)); }
	else if (kind > 12.5) {                                            // the crown of the street, sprayed through a stencil
		vec2 p = vec2(abs(q.x), q.y) * 1.08; float peak = -0.02 + 0.56 * (1.0 - abs(fract(p.x / 0.74 + 0.5) - 0.5) * 2.0);
		d = max(max(p.x - 0.74, p.y - peak), -0.42 - p.y); d = min(d, max(max(p.x - 0.74, p.y + 0.52), -0.70 - p.y)); d = min(d, min(length(p - vec2(0.0, 0.66)), length(p - vec2(0.74, 0.66))) - 0.10);
		w = fwidth(d) + 1e-4; c = mix(vec3(0.012, 0.016, 0.045), c * (0.86 + 0.22 * smoothstep(-0.5, 0.5, q.y)), smoothstep(w, -w, d)); a *= smoothstep(w, -w, d - 0.075) * min(1.0, (1.0 - age) * 3.2); }          // a dark edge, like a sticker
	else {                                                             // shock over the floor: ring with teeth and a faint second one
		float ang = atan(q.y, q.x); float tooth = 0.05 * abs(sin(ang * 9.0 + seed * 6.0)); float th = 0.13 * (1.0 - age) + 0.01; d = min(abs(r - 0.90 + th) - th + tooth * (1.0 - age), abs(r - 0.62) - 0.025 * (1.0 - age)); a *= smoothstep(w, -w, d) * min(1.0, (1.0 - age) * 1.8); }
	if (kind > 8.5 && kind < 10.5 && abs(PROJECTION_MATRIX[1][1]) > 5.0) discard;          // flames and pillars of light are for the wide picture: in the small one of the ring (21 degrees) they would hide the ball
	if (a < 0.01) discard;
	// What is written here goes to the page as it is. Paint covers in proportion (CR-158: it was squeezed as light is, and went to a dark stain); light keeps its softer foot.
	ALBEDO = lum > 0.0 ? of_page(to_page(c) * a) : c * a; ALPHA = a * (1.0 - lum);
}
