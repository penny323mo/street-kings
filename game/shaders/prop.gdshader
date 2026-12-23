shader_type spatial;
render_mode ambient_light_disabled;
// Painted things of the court. COLOR: paint. UV.x: how much it mirrors, UV.y: how much it glows by itself.
#include "mirror.gdshaderinc"
uniform vec3 lit : source_color = vec3(1.0, 0.92, 0.80);
uniform vec3 shade : source_color = vec3(0.46, 0.42, 0.58);
uniform float power = 1.0;                                            // of what glows
varying vec3 wp; varying vec3 wn;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz; }
void fragment() {
	vec3 v = normalize(wp - CAMERA_POSITION_WORLD); vec3 n = normalize(wn); vec3 r = reflect(v, n); r.y = abs(r.y); float f = 0.25 + 0.75 * pow(1.0 - abs(dot(v, n)), 3.0);
	ALBEDO = COLOR.rgb * (1.0 - UV.y) * (1.0 - 0.4 * UV.x); ROUGHNESS = 1.0; SPECULAR = 0.0;
	EMISSION = COLOR.rgb * UV.y * power; if (UV.x > 0.01) EMISSION += mirror(wp, r, 3.0) * UV.x * f;
}
void light() {
	float d = dot(NORMAL, LIGHT);
	if (LIGHT_IS_DIRECTIONAL) DIFFUSE_LIGHT += mix(shade, lit, smoothstep(-0.05, 0.35, d) * smoothstep(0.2, 0.8, ATTENUATION));
	else DIFFUSE_LIGHT += max(d, 0.0) * ATTENUATION * LIGHT_COLOR / PI;
}
