shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, depth_test_inverted, shadows_disabled, fog_disabled;
// Where the ball is while somebody stands before it (CR-086): a pale disc with a dark and a bright edge, drawn only where something hides it. Not in close pictures, there the eye finds it by itself.
uniform vec3 fill : source_color = vec3(1.0, 0.98, 0.90);
uniform vec3 edge : source_color = vec3(0.06, 0.06, 0.12);
uniform float grow = 1.0;
uniform vec2 from_to = vec2(7.0, 12.0);
uniform float radius = 0.11;
uniform float inside = 0.74;                              // how far the fill goes, the rest is the edge
uniform float gap = 0.02;                                  // m before the ball: what is nearer to it than this does not hide it (the hands of the man who holds it)
varying vec2 q; varying float a0;
void vertex() {
	vec3 c = (MODELVIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz; float d = length(c), k = mix(1.0, grow, smoothstep(from_to.x, from_to.y, d)), r = radius * k + clamp(d * 0.0012, 0.004, 0.022) * 1.6;
	c += (VIEW_MATRIX * vec4(0.0, radius * (k - 1.0), 0.0, 0.0)).xyz; c -= normalize(c) * (radius * k + gap);          // before the ball itself, or the ball would count as what hides it
	q = UV * 2.0 - 1.0; a0 = smoothstep(from_to.x - 1.0, from_to.x + 1.0, d); POSITION = PROJECTION_MATRIX * vec4(c + vec3(q.x, -q.y, 0.0) * r, 1.0);
}
void fragment() {
	float r = length(q), f = fwidth(r) + 1e-4; float disc = smoothstep(1.0, 1.0 - f, r), inner = smoothstep(inside, inside - f, r);
	ALBEDO = mix(edge, fill, inner); ALPHA = disc * a0 * mix(0.95, 0.78, inner); if (ALPHA < 0.004) discard;
}
