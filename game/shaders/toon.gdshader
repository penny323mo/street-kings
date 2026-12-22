shader_type spatial;
render_mode cull_disabled, ambient_light_disabled;
uniform sampler2D atlas : source_color, filter_linear_mipmap;
uniform vec2 cell = vec2(0.0);
uniform vec3 shade_tint : source_color = vec3(0.62, 0.50, 0.66);
uniform vec3 ambient : source_color = vec3(0.16, 0.15, 0.21);
uniform vec3 rim_col : source_color = vec3(1.0, 0.78, 0.55);
uniform float rim_amount = 0.35;
uniform vec4 flash : source_color = vec4(1.0, 1.0, 1.0, 0.0);
void fragment() {
	vec3 c = texture(atlas, UV + cell).rgb;
	ALBEDO = mix(c, flash.rgb, flash.a);
	if (!FRONT_FACING) NORMAL = -NORMAL;
	ROUGHNESS = 1.0; SPECULAR = 0.0;
	float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION = ALBEDO * ambient + rim_col * smoothstep(0.35, 0.6, f) * rim_amount * 0.35 * clamp(NORMAL.y + 0.55, 0.0, 1.0);
}
void light() {
	float d = dot(NORMAL, LIGHT);
	float k = smoothstep(-0.02, 0.06, d) * mix(1.0, smoothstep(0.35, 0.65, ATTENUATION), LIGHT_IS_DIRECTIONAL ? 1.0 : 0.0);
	if (LIGHT_IS_DIRECTIONAL) DIFFUSE_LIGHT += mix(shade_tint, vec3(1.0), k) * LIGHT_COLOR / PI;
	else DIFFUSE_LIGHT += smoothstep(0.0, 0.5, d) * ATTENUATION * LIGHT_COLOR / PI;
}
