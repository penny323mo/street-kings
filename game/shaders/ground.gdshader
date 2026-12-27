shader_type spatial;
render_mode ambient_light_disabled;
#include "res://shaders/hush.gdshaderinc"
#include "mirror.gdshaderinc"
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;        // rg slope of the grit, b puddles and rubbed paint
uniform vec3 lit : source_color = vec3(1.0, 0.92, 0.80);
uniform vec3 shade : source_color = vec3(0.46, 0.42, 0.58);
uniform float gloss = 0.0;                                            // 0 dull stone, 1 sealed paint
uniform float calm = 0.0;                                             // paving: its stripes fade with distance, behind the fence they only flickered (KI-47)
uniform float wet = 0.0;                                              // share of the floor under water
uniform float flare = 1.0;                                             // 1 lamps burn on a wet floor, 0 a grey day: a puddle is a soft picture of the houses, no brighter than they are
global uniform float fine;                                            // 0 on the two lower picture levels: no grit, no second look-up
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 c = texture(tex, UV).rgb; if (calm > 0.0) c = mix(c, textureLod(tex, UV, 9.0).rgb, calm * smoothstep(12.0, 19.0, length(wp - CAMERA_POSITION_WORLD))); vec2 g = vec2(0.0); float pool = 0.0;
	if (fine > 0.5) {
		vec3 t = texture(grain, wp.xz * 0.9).rgb; g = t.rg - 0.5; c *= 0.93 + 0.14 * t.r;
		if (wet > 0.0) { float n = texture(grain, wp.xz * 0.045 + 0.3).b; pool = smoothstep(1.0 - wet, 1.0 - wet + 0.10, n); pool *= smoothstep(7.6, 8.3, max(abs(wp.x), abs(wp.z - 3.93) * 7.5 / 5.5));          // puddles stay off the playing area: the lines come first (CR-030)
			 c *= mix(0.86, 0.62, pool); }
	}
	ALBEDO = hushed(c * mix(1.0 - 0.70 * pool, 1.0, flare)); ROUGHNESS = 1.0; SPECULAR = 0.0;
	if (gloss > 0.0) {
		vec3 v = normalize(wp - CAMERA_POSITION_WORLD); float f = 0.05 + 0.95 * pow(1.0 - abs(v.y), 4.0);
		vec2 k = g * mix(0.16, 0.012, pool); vec3 r = normalize(vec3(v.x + k.x, -v.y + abs(k.y), v.z + k.y));
		vec3 m = mirror(mix(vec3(0.0, wp.y, 4.0), wp, flare), r, mix(4.6, mix(1.4, 1.2, flare), pool)); m += m * m * m * 2.4 * flare;          // lamps and signs are brighter than the picture can hold
		EMISSION = m * mix(mix(f * gloss, 0.80, pool), f * mix(gloss, 1.0, pool), flare); EMISSION = hushed(EMISSION);
	}
}
void light() {
	if (LIGHT_IS_DIRECTIONAL) DIFFUSE_LIGHT += mix(shade, lit, smoothstep(0.2, 0.8, ATTENUATION));
	else DIFFUSE_LIGHT += max(dot(NORMAL, LIGHT), 0.0) * ATTENUATION * LIGHT_COLOR / PI;
}
