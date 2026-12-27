shader_type spatial;
render_mode unshaded, shadows_disabled;
#include "res://shaders/hush.gdshaderinc"
// The sea beside a pitch in the evening: the sky turned over in slow waves, and the water's own blue where one looks down into it. It needs no picture and no pass, because the sky is a function (fb_air.gdshaderinc).
// The waves lie down with the distance: far off they would be finer than a pixel and glitter when the camera moves.
#include "fb_air.gdshaderinc"
uniform vec3 deep : source_color = vec3(0.06, 0.13, 0.27);
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 ray = wp - CAMERA_POSITION_WORLD; float l = length(ray); vec3 v = ray / l; vec2 p = wp.xz; float t = TIME;
	float a = cos(p.x * 0.55 + t * 0.7 + 1.3 * sin(p.y * 0.31 - t * 0.4)), b = cos(p.y * 0.90 - t * 1.1 + 0.9 * sin(p.x * 0.42 + t * 0.5)), c = cos(p.x * 1.7 + p.y * 2.1 + t * 1.9); b *= 0.55 + 0.45 * sin(p.x * 0.17 + p.y * 0.23 - t * 0.21); a *= 0.6 + 0.4 * sin(p.x * 0.11 - p.y * 0.19 + t * 0.16);          // gusts: the waves are not everywhere the same
	float calm = 1.0 / (1.0 + l * l * 0.0006); vec3 n = normalize(vec3((0.05 * a + 0.03 * c) * calm, 1.0, (0.07 * b + 0.03 * c) * calm)); vec3 r = reflect(v, n); r.y = abs(r.y);
	float f = pow(1.0 - clamp(dot(-v, n), 0.0, 1.0), 3.0); ALBEDO = aired(mix(deep, sky_at(normalize(r + vec3(0.0, 0.03, 0.0))), 0.12 + 0.70 * f), ray); ALBEDO = hushed(ALBEDO);
}
