shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never, shadows_disabled;
// Wire and glass of the street. The wire is the picture Stage.chain() draws. What the camera passes close by fades away: a mesh right before the lens is only a grey bar over the picture.
// Glass has a negative UV.x (tools/pipeline/world_street.py, bus_stop): a breath of colour and two streaks of sky.
uniform sampler2D chain : source_color, filter_linear_mipmap, repeat_enable;
uniform float net = 0.42;
varying vec3 col;
void vertex() { vec3 c = COLOR.rgb; col = mix(pow((c + vec3(0.055)) / 1.055, vec3(2.4)), c / 12.92, lessThan(c, vec3(0.04045))); }
void fragment() {
	float d = length(VERTEX), a;
	if (UV.x < -1.5) { float s = fract(-UV.x * 0.9 + UV.y * 0.55); a = 0.13 + 0.22 * smoothstep(0.30, 0.33, s) * (1.0 - smoothstep(0.44, 0.47, s)) + 0.16 * smoothstep(0.52, 0.54, s) * (1.0 - smoothstep(0.58, 0.60, s)); }
	else a = texture(chain, UV).a * net * smoothstep(1.0, 4.4, d);
	ALBEDO = col; ALPHA = a;
}
