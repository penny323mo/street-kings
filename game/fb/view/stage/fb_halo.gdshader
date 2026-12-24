shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
// The lamps of a pitch at night, one mesh and one draw call, instead of a glow over the whole picture. UV2.y 0: the shine round a lamp, a square that turns to the eye; VERTEX is the middle of the lamp, UV the corner, UV2.x half the width in metres.
// UV2.y 1: the light of a lamp on the water, a strip that lies on the sea; UV.x goes across it, UV.y along it in metres, UV2.x is its length.
varying vec2 q;
varying flat vec2 what;
void vertex() {
	what = UV2; vec4 v = VIEW_MATRIX * MODEL_MATRIX * vec4(VERTEX, 1.0);
	if (UV2.y > 0.5) q = vec2(UV.x * 2.0 - 1.0, UV.y);
	else { q = UV * 2.0 - 1.0; float l = length(v.xyz); v.xyz *= 1.0 - min(0.3 * UV2.x / l, 0.5); v.xy += q * UV2.x * smoothstep(0.6, 3.0, l); }          // a little before the lamp, so that its own head does not cut it; and nothing right before the eye
	POSITION = PROJECTION_MATRIX * v; }
void fragment() {
	if (what.y > 0.5) {
		float s = q.y, w = fwidth(s) * 0.55, calm = 1.0 - smoothstep(0.12, 0.40, w); float a = sin(s * 3.4 + TIME * 1.7 + sin(s * 1.3 - TIME * 0.9) * 1.6), b = sin(s * 1.9 - TIME * 1.1);          // waves cut the strip into pieces; where they are finer than a pixel it is whole
		float x = abs(q.x + 0.22 * b * calm), g = max(1.0 - x * (1.25 - 0.35 * a * calm), 0.0); ALBEDO = COLOR.rgb * g * g * mix(0.5, smoothstep(-0.35, 0.55, a), calm) * smoothstep(0.0, 0.30, s / what.x) * smoothstep(1.0, 0.55, s / what.x);
	} else { float r = min(length(q), 1.0), a = (1.0 - r) * (1.0 - r); ALBEDO = COLOR.rgb * (a * 0.55 + a * a * a * 0.9); }
}
