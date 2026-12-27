shader_type spatial;
render_mode ambient_light_disabled;
#include "res://shaders/hush.gdshaderinc"
// Boards, posts and rails of the cage in one mesh. UV: place in the picture of the boards, or below zero: painted, the colour is COLOR. UV2: side (0 none, 1 far, 2 right, 3 near, 4 left) and softness.
#include "fb_shake.gdshaderinc"
uniform sampler2D art : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 lit : source_color = vec3(1.0, 0.92, 0.80);
uniform vec3 shade : source_color = vec3(0.46, 0.42, 0.58);
void vertex() { int s = int(UV2.x + 0.5); VERTEX = gone(s) ? vec3(0.0, -60.0, 0.0) : shaken(VERTEX, s, UV2.y); }
void fragment() { ALBEDO = hushed(UV.x < 0.0 ? COLOR.rgb : texture(art, UV).rgb * COLOR.rgb); ROUGHNESS = 1.0; SPECULAR = 0.0; }
void light() {
	float d = dot(NORMAL, LIGHT);
	if (LIGHT_IS_DIRECTIONAL) DIFFUSE_LIGHT += mix(shade, lit, smoothstep(-0.05, 0.35, d) * smoothstep(0.2, 0.8, ATTENUATION));
	else DIFFUSE_LIGHT += max(d, 0.0) * ATTENUATION * LIGHT_COLOR / PI;
}
