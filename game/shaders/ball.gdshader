shader_type spatial;
uniform vec3 base : source_color = vec3(0.86, 0.30, 0.07);
uniform vec3 line : source_color = vec3(0.10, 0.05, 0.05);
varying vec3 p;
void vertex() { p = normalize(VERTEX); }
float seam(vec3 q) {
	float a = min(abs(q.x), abs(q.y));
	float r = length(vec2(abs(q.z) - 1.02, q.y * 0.0 + q.x)) - 0.72;
	return min(a, abs(r) * 0.9);
}
void fragment() {
	float s = seam(p);
	float w = max(fwidth(s), 0.004);
	ALBEDO = mix(line, base, smoothstep(0.030, 0.030 + w, s));
	ROUGHNESS = 0.75; SPECULAR = 0.25;
	EMISSION = ALBEDO * 0.22;
}
