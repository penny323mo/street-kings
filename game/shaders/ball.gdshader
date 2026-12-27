shader_type spatial;
render_mode ambient_light_disabled;
// The basketball, lit in two tones like the people who play with it (CR-087 FS-04). It always has its true size (CR-145).
uniform vec3 base : source_color = vec3(0.86, 0.30, 0.07);
uniform vec3 line : source_color = vec3(0.10, 0.05, 0.05);
uniform vec3 lit : source_color = vec3(1.14, 1.10, 1.02);
uniform vec3 shade : source_color = vec3(0.72, 0.66, 0.76);
varying vec3 p;
void vertex() {
	p = normalize(VERTEX);
}
float seam(vec3 q) {
	float a = min(abs(q.x), abs(q.y));
	float r = length(vec2(abs(q.z) - 1.02, q.y * 0.0 + q.x)) - 0.72;
	return min(a, abs(r) * 0.9);
}
void fragment() {
	float s = seam(p);
	float w = max(fwidth(s), 0.004);
	ALBEDO = mix(base, mix(line, base, smoothstep(0.030, 0.030 + w, s)), clamp(0.10 / w, 0.45, 1.0));          // from far away the seams give way to the colour
	ROUGHNESS = 1.0; SPECULAR = 0.0;
}
void light() {
	if (LIGHT_IS_DIRECTIONAL) DIFFUSE_LIGHT += mix(shade, lit, smoothstep(-0.10, 0.30, dot(NORMAL, LIGHT)) * smoothstep(0.2, 0.8, ATTENUATION));
	else DIFFUSE_LIGHT += max(dot(NORMAL, LIGHT), 0.0) * ATTENUATION * LIGHT_COLOR / PI;
}
