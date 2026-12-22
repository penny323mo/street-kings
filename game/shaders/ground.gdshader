shader_type spatial;
render_mode ambient_light_disabled;
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 lit : source_color = vec3(1.0, 0.92, 0.80);
uniform vec3 shade : source_color = vec3(0.46, 0.42, 0.58);
void fragment() { ALBEDO = texture(tex, UV).rgb; ROUGHNESS = 1.0; SPECULAR = 0.0; }
void light() {
	if (LIGHT_IS_DIRECTIONAL) DIFFUSE_LIGHT += mix(shade, lit, smoothstep(0.2, 0.8, ATTENUATION));
	else DIFFUSE_LIGHT += max(dot(NORMAL, LIGHT), 0.0) * ATTENUATION * LIGHT_COLOR / PI;
}
