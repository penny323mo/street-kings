shader_type spatial;
render_mode ambient_light_disabled;
#include "res://shaders/hush.gdshaderinc"
// The playing floor: a picture of the paints and their wear, a picture of the standing shadows, and the lines, which are computed and therefore sharp at any distance (all measures come from FbPitch through FbStage).
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D sunny : filter_linear_mipmap, repeat_disable;      // 1 in the sun, 0 in the shade of boards, wire and trees
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform sampler2D pano : source_color, filter_linear_mipmap, repeat_enable;
uniform vec3 lit : source_color = vec3(1.0, 0.92, 0.80);
uniform vec3 shade : source_color = vec3(0.46, 0.42, 0.58);
uniform vec3 chalk : source_color = vec3(0.97, 0.95, 0.89);
uniform vec4 field = vec4(13.0, 7.5, 1.3, 0.05);                      // half length, half width, half of the goal mouth, half of the goal line's width (as thick as the posts)
uniform vec4 marks = vec4(3.0, 4.0, 6.5, 0.045);                      // circle, area, second mark from the goal line, half of a line's width
uniform float worn = 1.0;
uniform float gloss = 0.1;
uniform float wet = 0.0;
global uniform float fine;
varying vec3 wp;
varying float sun;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
float stripe(float d, float w) { float a = max(length(vec2(dFdx(d), dFdy(d))), 1e-5); return clamp((w + a * 0.5 - abs(d)) / a, 0.0, min(1.0, 2.0 * w / a)); }
float lines(vec2 p) {                                                 // the boards are the edge of the field: nothing is drawn along them but the goal line between the posts
	float w = marks.w; vec2 q = abs(p); float inside = step(q.x, field.x) * step(q.y, field.y), r = length(p);
	float o = inside * max(stripe(p.x, w), stripe(r - marks.x, w)); o = max(o, 1.0 - smoothstep(0.10, 0.10 + max(fwidth(r), 0.004), r));
	vec2 g = vec2(field.x - q.x, max(q.y - field.z, 0.0)); o = max(o, inside * stripe(length(g) - marks.y, w)); o = max(o, step(q.y, field.z) * stripe(q.x - field.x, field.w));
	float s = length(vec2(field.x - marks.z - q.x, p.y)); return max(o, 1.0 - smoothstep(0.08, 0.08 + max(fwidth(s), 0.004), s));
}
float ease_out(float x, float k) { return x > k ? x : k * exp(x / k - 1.0); }          // as in shaders/mirror.gdshaderinc: no upright edge on the ground where a line passes the ring of the houses by
vec3 mirror(vec3 r, float lod) {                                      // what stands round the pitch, 19 m from its middle (picture baked by tests/fb_stage_pano.gd)
	vec2 p = wp.xz; float k = max(dot(r.xz, r.xz), 1e-4), b = dot(p, r.xz), t = (-b + sqrt(k * ease_out(b * b / k + 361.0 - dot(p, p), 80.0))) / k; vec3 d = normalize(vec3(p.x + r.x * t, r.y * t - 1.0, p.y + r.z * t));
	return textureLod(pano, vec2(atan(d.x, -d.z) / TAU + 0.5, 1.0 - pow(clamp(asin(clamp(d.y, 0.0, 1.0)) / 1.5708, 0.002, 1.0), 0.588)), lod).rgb;
}
void fragment() {
	vec3 c = texture(tex, UV).rgb; vec2 g = vec2(0.0); float pool = 0.0; sun = texture(sunny, UV).r;
	float n = texture(grain, wp.xz * 0.31).b, chip = 0.0, rub = texture(sunny, UV).g;
	if (fine > 0.5) { vec3 t = texture(grain, wp.xz * 0.9).rgb; g = t.rg - 0.5; c *= 0.90 + 0.20 * t.r; chip = 0.35 * t.g; }
	c = mix(c, chalk * (0.94 + 0.10 * n), lines(wp.xz) * (0.96 - worn * (chip * 0.4 + 0.62 * rub + 0.06)));
	if (wet > 0.0) { float w = texture(grain, wp.xz * 0.045 + 0.3).b; pool = smoothstep(1.0 - wet, 1.0 - wet + 0.10, w) * smoothstep(-0.9, -0.1, max(abs(wp.x) - field.x, abs(wp.z) - field.y)); c *= mix(0.88, 0.62, pool); }
	ALBEDO = hushed(c); ROUGHNESS = 1.0; SPECULAR = 0.0;
	if (gloss > 0.0) {
		vec3 v = normalize(wp - CAMERA_POSITION_WORLD); float f = 0.05 + 0.95 * pow(1.0 - abs(v.y), 4.0); vec2 k = g * mix(0.16, 0.012, pool);
		vec3 m = mirror(normalize(vec3(v.x + k.x, -v.y + abs(k.y), v.z + k.y)), mix(4.6, 1.2, pool)); m += m * m * m * 2.0 * wet; EMISSION = hushed(m * f * mix(gloss, 1.0, pool));
	}
}
void light() {
	if (LIGHT_IS_DIRECTIONAL) DIFFUSE_LIGHT += mix(shade, lit, min(smoothstep(0.2, 0.8, ATTENUATION), sun));
	else DIFFUSE_LIGHT += max(dot(NORMAL, LIGHT), 0.0) * ATTENUATION * LIGHT_COLOR / PI;
}
