shader_type spatial;
render_mode unshaded, shadows_disabled;
#include "mirror.gdshaderinc"
uniform vec3 deep : source_color = vec3(0.045, 0.095, 0.20);
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
float bump(vec2 p, float t) { return sin(p.x * 1.1 + t * 0.9 + sin(p.y * 0.7 + t * 0.6) * 1.3) + 0.6 * sin(p.y * 2.3 - t * 1.4 + p.x * 0.6) + 0.35 * sin(p.x * 3.9 + p.y * 3.1 + t * 2.3); }
void fragment() {
	float far = length(wp - CAMERA_POSITION_WORLD); float fade = 1.0 / (1.0 + far * 0.03); float b = bump(wp.xz, TIME); vec3 v = normalize(wp - CAMERA_POSITION_WORLD);
	vec3 r = normalize(vec3(v.x + b * 0.035 * fade, -v.y + 0.05 + 0.03 * b, v.z)); vec3 m = mirror(vec3(0.0, 0.0, 0.0), r, 1.5); m += m * m * m * 2.0;
	float glint = smoothstep(1.35, 1.75, b) * fade; ALBEDO = mix(deep, m, 0.55) * (0.86 + 0.10 * b) + vec3(0.45, 0.62, 0.80) * glint * 0.35;
}
