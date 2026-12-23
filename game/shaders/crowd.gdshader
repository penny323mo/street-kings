shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled;
// People round the court. VERTEX is the way they stand or sit, CUSTOM0 the way to their second pose. UV.x who (one more when he sits), UV.y height over his own floor in 64ths of a metre and how lively he is.
uniform float beat = 0.0;          // 0..1 how good the last thing was
uniform float idle = 0.0;          // seconds, comes from the stage so that a pause stops them too
varying vec3 col;
void vertex() {
	float sits = step(1.0, UV.x), p = fract(UV.x), e = fract(UV.y), t = idle, y = floor(UV.y) / 64.0; vec3 v = VERTEX; float late = 0.22 * fract(p * 7.3);
	float up = smoothstep(late, late + 0.35, beat * (0.75 + 0.5 * e)); float wave = 0.5 + 0.5 * sin(t * (7.0 + 3.0 * fract(p * 3.7)) + p * TAU);
	float lone = smoothstep(0.93, 1.0, sin(t * 0.31 + p * 41.0)) * step(0.55, e) * (0.6 + 0.4 * sin(t * 6.0));          // now and then somebody shouts by himself
	v += CUSTOM0.xyz * clamp(up * (0.62 + 0.38 * wave) + lone * 0.8, 0.0, 1.0);
	v.y += abs(sin(t * (4.6 + 1.6 * fract(p * 5.1)) + p * TAU)) * 0.24 * up * e * (1.0 - sits);          // jump: the feet too
	y *= mix(1.0, 0.6, sits); v.x += sin(t * (1.1 + 0.5 * p) + p * TAU) * 0.022 * y; v.z += sin(t * 0.8 + p * 17.0) * 0.012 * y; v.y -= (0.5 + 0.5 * sin(t * 1.9 + p * TAU)) * 0.012 * y;          // weight from foot to foot, breath
	VERTEX = v; col = COLOR.rgb;
}
void fragment() { ALBEDO = col; }
