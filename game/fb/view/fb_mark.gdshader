shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
// Everything drawn on the floor under players and ball, in one call: soft shadows, the ring of a team, the ring and arrow of the player's own man, the dashed ring of the man a pass would go to, the spot where a high ball comes down; and the arrow over a head.
// CR-223: the ring round a dead ball and the mark a penalty is aimed with.
// INSTANCE_CUSTOM: kind, time or angle, share, unused.
varying vec2 q; varying flat float kind; varying flat float t; varying flat float s; varying vec4 col;
void vertex() {
	kind = INSTANCE_CUSTOM.x; t = INSTANCE_CUSTOM.y; s = INSTANCE_CUSTOM.z; q = UV * 2.0 - 1.0; col = COLOR; POSITION = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0);          // written for all: a shader that sets it once sets it always
	if (abs(kind - 5.0) < 0.5 || kind > 8.5) { vec3 at = MODEL_MATRIX[3].xyz; float z = length(MODEL_MATRIX[0].xyz); POSITION = PROJECTION_MATRIX * (VIEW_MATRIX * vec4(at, 1.0) + vec4(q.x * z, -q.y * z, 0.0, 0.0)); }
}
float band(float r, float at, float w, float f) { return smoothstep(w + f, w - f * 0.2, abs(r - at)); }
void fragment() {
	float r = length(q), f = fwidth(r) + 1e-4, a = 0.0; vec3 c = col.rgb; float g = atan(q.y, q.x);
	if (kind < 0.5) { a = pow(max(1.0 - r, 0.0), 1.3); }
	else if (kind < 1.5) { float o = band(r, 0.90, 0.045, f), i = band(r, 0.795, 0.060, f); a = max(o, i); c = mix(c, s > 0.0 ? vec3(1.0) : vec3(0.16, 0.02, 0.03), abs(s) * step(i, o)); }          // s 1: white with the colour inside, as the kit of that team; s -1: a dark edge, so that red also shows on a red floor
	else if (kind < 2.5) {                                    // mine: a full ring and a pointer the way he faces (+y of the quad)
		float ring = band(r, 0.70, 0.055, f); vec2 z = vec2(abs(q.x), q.y - 0.80); float w = fwidth(q.y) + 1e-4; float tip = smoothstep(w, -w, max(z.x * 0.75 + z.y - 0.19, -z.y + z.x * 0.25)); a = max(ring, tip); c = mix(c, vec3(1.0), 0.35 * tip); }
	else if (kind < 3.5) { float d = abs(fract((g + t) / TAU * 8.0) - 0.5) * 2.0; a = band(r, 0.86, 0.07, f) * smoothstep(0.30, 0.42, d); }
	else if (kind < 4.5) { float z = band(r, 0.25 + 0.65 * s, 0.05, f); float cr = max(smoothstep(0.045 + f, 0.045, abs(q.x)), smoothstep(0.045 + f, 0.045, abs(q.y))) * smoothstep(0.22, 0.18, r); a = max(z, cr); }
	else if (kind > 8.5) { float w = fwidth(q.x) + fwidth(q.y) + 1e-4; float x = min(abs(q.x), abs(q.y)); a = max(band(r, 0.74, 0.10, f), max(smoothstep(0.07 + w, 0.07, x) * step(0.60, r) * step(r, 0.98), smoothstep(0.17 + f, 0.17, r))); c = mix(vec3(0.06, 0.06, 0.12), c, max(band(r, 0.74, 0.06, f), max(smoothstep(0.03 + w, 0.03, x) * step(0.60, r), smoothstep(0.11 + f, 0.11, r)))); }          // AIM: a ring with a point in it, edged dark, so that it shows on the net and on the wall
	else if (kind > 7.5) { float on = step(fract(g / TAU + 0.75), t); a = max(band(r, 0.985, mix(0.006, 0.013, on), f) * mix(0.45, 1.0, on), 0.07 * smoothstep(0.55, 0.98, r) * step(r, 0.985)); c = mix(c, vec3(1.0), 0.25 * on); }          // ZONE: a thin ring, bright where there is time left
	else if (kind > 6.5) {                                    // the way to the ring, t rad to either side; s: how well somebody stands in it
		float w = fwidth(r) + 1e-4; float an = abs(atan(q.x, q.y)); float side_ = (t - an) * r; float in_ = smoothstep(-w, w, side_) * smoothstep(1.0, 1.0 - w * 2.0, r) * smoothstep(0.20, 0.26, r);
		float edge = max(smoothstep(0.030 + w, 0.030, abs(side_)), smoothstep(0.035 + w, 0.035, abs(r - 0.965))); float bars = 0.75 + 0.25 * step(0.5, fract(r * 5.0));
		a = in_ * max(edge * mix(0.80, 1.0, s), mix(0.16, 0.62, s) * bars * smoothstep(0.1, 0.9, r)); c = mix(c, vec3(1.0), mix(0.45, 0.65, s) * edge * in_); }
	else if (kind > 5.5) { float w = fwidth(q.y) + fwidth(q.x) + 1e-4; float head = max(abs(q.x) * 1.5 + q.y - 0.95, 0.30 - q.y), shaft = max(abs(q.x) - 0.09, max(q.y - 0.32, -0.90 - q.y)); float d = min(head, shaft); a = smoothstep(w, -w, d) * smoothstep(-0.95, 0.1, q.y); c = mix(c, vec3(1.0), 0.45 * step(0.25, q.y)); }          // lies on the floor and points along +y of the quad
	else { float w = fwidth(q.y) + 1e-4; float d = max(abs(q.x) * 0.80 + q.y - 0.62, -q.y - 0.45 + abs(q.x) * 0.22); a = smoothstep(w, -w, d); c = mix(vec3(0.06, 0.06, 0.12), c, smoothstep(-0.10 + w, -0.10 - w, d)); }
	a *= col.a; if (a < 0.004) discard;
	ALBEDO = c; ALPHA = a;
}
