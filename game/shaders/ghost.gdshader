shader_type spatial;
render_mode unshaded, blend_mix, cull_back, depth_draw_always, shadows_disabled;
// An after-image: the whole figure in one colour, brighter at the rim, see-through in the middle.
uniform vec4 tint : source_color = vec4(0.5, 0.9, 1.0, 1.0);
uniform float fade = 0.0;
void fragment() {
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 1.6);
	ALBEDO = mix(tint.rgb * 0.75, vec3(1.0), rim * 0.55);
	ALPHA = clamp(fade * (0.62 + 0.60 * rim), 0.0, 0.92);
}
