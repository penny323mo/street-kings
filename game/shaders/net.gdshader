shader_type spatial;
render_mode unshaded;
// Ropes: every vertex knows the two knots its rope runs between (CUSTOM0: from, to, along, around) and is put there each frame.
uniform vec3 knot[84];
uniform vec3 top : source_color = vec3(0.85, 0.24, 0.20);
uniform vec3 low : source_color = vec3(0.98, 0.96, 0.92);
uniform vec3 shade : source_color = vec3(0.62, 0.58, 0.72);
uniform vec3 sun = vec3(0.585, 0.616, 0.527);
varying vec3 col; varying vec2 lay;
void vertex() {
	vec3 a = knot[int(CUSTOM0.x + 0.5)], b = knot[int(CUSTOM0.y + 0.5)]; vec3 d = normalize(b - a + vec3(0.0, 1e-5, 0.0)); vec3 o = normalize(cross(d, vec3(a.x + b.x, 0.02, a.z + b.z) + vec3(1e-4, 0.0, 0.0))); vec3 q = cross(o, d);
	float w = CUSTOM0.w; vec3 n = o * cos(w) + q * sin(w); float r = UV.x; VERTEX = mix(a, b, CUSTOM0.z) + n * r + d * UV.y;
	col = mix(shade, vec3(1.0), smoothstep(-0.3, 0.5, dot(normalize((MODEL_MATRIX * vec4(n, 0.0)).xyz), sun))) * mix(low, top, COLOR.r); lay = vec2(w * 0.32, CUSTOM0.z * 5.0);
}
void fragment() { ALBEDO = col * (0.86 + 0.14 * smoothstep(0.2, 0.5, abs(fract(lay.x + lay.y) - 0.5))); }
