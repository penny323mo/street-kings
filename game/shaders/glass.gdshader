shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
// Tempered glass: nearly clear, with the street in it and two slanting streaks of light that slide as the camera moves.
#include "mirror.gdshaderinc"
uniform vec4 tint : source_color = vec4(0.80, 0.93, 0.95, 0.20);
uniform float jolt = 0.0;                                             // a ball or a dunk has just hit it
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 v = normalize(wp - CAMERA_POSITION_WORLD); vec3 m = mirror(wp, vec3(v.x, v.y + 0.12, -v.z), 2.0);
	float s = wp.x * 0.8 + wp.y + v.x * 2.2; float k = smoothstep(0.10, 0.0, abs(fract(s * 0.42) - 0.5) - 0.07) * 0.20 + smoothstep(0.03, 0.0, abs(fract(s * 0.42 + 0.17) - 0.5) - 0.01) * 0.16;
	ALBEDO = mix(tint.rgb, m, 0.45) + k + jolt * 0.5; ALPHA = clamp(tint.a + 0.20 * dot(m, vec3(0.33)) + k + jolt * 0.35, 0.0, 0.92);
}
