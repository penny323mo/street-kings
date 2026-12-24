shader_type spatial;
render_mode cull_disabled, ambient_light_disabled;
uniform sampler2D atlas : source_color, filter_linear_mipmap;
uniform vec2 cell = vec2(0.0);
uniform vec3 shade_tint : source_color = vec3(0.62, 0.50, 0.66);
uniform vec3 ambient : source_color = vec3(0.16, 0.15, 0.21);
uniform vec3 rim_col : source_color = vec3(1.0, 0.78, 0.55);
uniform float rim_amount = 0.35;                 // light of the place on the edge of the body, stronger from above
uniform vec4 flash : source_color = vec4(1.0, 1.0, 1.0, 0.0);
uniform float cast = 1.0;                         // 0 on the face: hair would throw a ragged stain on the forehead
uniform vec3 kit = vec3(0.0, 1.0, 1.0);          // hue turn, saturation, value: printed cloth only (upper 3/4 of the atlas)
uniform vec4 tight = vec4(0.0);                  // close-fitting sleeves painted on the skin (CR-059): left arm, right arm, left calf, right calf; UV2 is the place along the limb
uniform vec3 cloth : source_color = vec3(1.0);
uniform vec3 trim : source_color = vec3(1.0);
vec3 sleeve(vec3 c, float at, vec2 ends, float w) {
	float e = min(at - ends.x, ends.y - at), s = fwidth(at) + 0.0001;          // inside the sleeve this is above 0
	vec3 k = mix(trim, cloth, smoothstep(w - s, w + s, e));
	k *= 1.0 - 0.35 * smoothstep(w + s * 2.0, w, e) * smoothstep(w - s * 2.0, w, e);          // the seam
	c *= 1.0 - 0.45 * smoothstep(-0.035, 0.0, e);          // the edge of the cloth throws a thin shadow on the skin
	return mix(c, k, smoothstep(-s, s, e));
}
vec3 dye(vec3 c) {
	float hi = max(c.r, max(c.g, c.b)), d = hi - min(c.r, min(c.g, c.b)), h = 0.0;
	if (d > 0.0001) h = hi == c.r ? (c.g - c.b) / d : (hi == c.g ? 2.0 + (c.b - c.r) / d : 4.0 + (c.r - c.g) / d);
	vec3 k = clamp(abs(mod(h + kit.x * 6.0 + vec3(0.0, 4.0, 2.0), 6.0) - 3.0) - 1.0, 0.0, 1.0);
	return hi * kit.z * mix(vec3(1.0), k, (hi > 0.0 ? d / hi : 0.0) * kit.y);
}
void fragment() {
	vec3 c = texture(atlas, UV + cell).rgb;
	if (kit != vec3(0.0, 1.0, 1.0) && UV.y < 0.75) c = dye(c);
	if (tight != vec4(0.0) && UV.y > 0.75 && UV.x < 0.0625) {
		if ((UV2.x < 0.0 ? tight.x : tight.y) > 0.5) c = sleeve(c, abs(UV2.x), vec2(0.52, 1.93), 0.06);
		if ((UV2.y < 0.0 ? tight.z : tight.w) > 0.5) c = sleeve(c, abs(UV2.y), vec2(1.20, 1.72), 0.045);
	}
	if (!FRONT_FACING) { NORMAL = -NORMAL; c *= vec3(0.40, 0.36, 0.46); }          // the inside of a trouser leg or a sleeve is in the shade (CR-036)
	ALBEDO = mix(c, flash.rgb, flash.a);
	ROUGHNESS = 1.0; SPECULAR = 0.0;
	float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION = ALBEDO * ambient + rim_col * smoothstep(0.30, 0.42, f) * rim_amount * clamp(NORMAL.y * 0.8 + abs(NORMAL.x) * 0.35 + 0.15, 0.0, 1.0) * (0.35 + 0.65 * ALBEDO);
}
void light() {
	float d = dot(NORMAL, LIGHT);
	float k = smoothstep(-0.02, 0.06, d) * mix(1.0, smoothstep(0.35, 0.65, ATTENUATION), LIGHT_IS_DIRECTIONAL ? cast : 0.0);
	if (LIGHT_IS_DIRECTIONAL) DIFFUSE_LIGHT += mix(shade_tint, vec3(1.0), k) * LIGHT_COLOR / PI;
	else DIFFUSE_LIGHT += smoothstep(0.0, 0.5, d) * ATTENUATION * LIGHT_COLOR / PI;
}
