shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
// Water that drips from a hem (tale_props.gd). UV.x: when, a share of a round; UV.y: 0 a drop, 1 its splash, 2 the wet floor. NORMAL: where the drop hangs; for the splash its y is how high that was.
uniform float now = 0.0;
const float ROUND = 1.9;      // s from one drop to the next
const float HANGS = 0.75;     // s it grows before it lets go
varying vec4 col;
void vertex() {
	col = COLOR; vec3 o = NORMAL; float a = fract(now / ROUND + UV.x) * ROUND - HANGS, land = sqrt(o.y / 4.9);
	if (UV.y < 0.5) { float f = max(a, 0.0); VERTEX = o + (VERTEX - o) * (a < 0.0 ? smoothstep(-HANGS, 0.0, a) : 1.0) * step(a, land); VERTEX.y -= 4.9 * f * f * step(a, land); }
	else if (UV.y < 1.5) { float g = (a - land) / 0.28; vec3 m = vec3(o.x, VERTEX.y, o.z); VERTEX = m + (VERTEX - m) * clamp(g, 0.0, 1.0) * step(g, 1.0); col.a *= 1.0 - clamp(g, 0.0, 1.0); }
}
void fragment() { ALBEDO = col.rgb; ALPHA = col.a; }
