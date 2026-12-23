shader_type spatial;
render_mode unshaded, shadows_disabled;
// A board of moving lights along the fence. Row 0 of the picture runs by; the others flash after a big play.
uniform sampler2D rows : filter_linear_mipmap, repeat_enable;
uniform float row = 0.0;
uniform float since = 9.0;         // seconds since the row was changed
uniform vec3 col : source_color = vec3(1.0, 0.62, 0.15);
const vec2 GRID = vec2(168.0, 22.0);
void fragment() {
	// A lamp needs about six pixels to look like one. Smaller ones only made stripes that jumped with every movement of the camera (KI-47): then the letters are drawn plain.
	vec2 g = UV * GRID, w = fwidth(g), i = floor(g), f = fract(g) - 0.5; float far = smoothstep(0.14, 0.24, max(w.x, w.y)); vec2 c = mix((i + 0.5) / GRID, UV, step(0.5, far)); float shown = 0.0; vec2 q = c;
	if (row < 0.5) q.x = c.x * 0.86 + TIME * 0.055; else q.y = c.y + max(0.0, 0.30 - since) * 3.4;                       // comes up from below
	vec2 px = w / GRID * vec2(textureSize(rows, 0)) * vec2(0.86, 1.0 / 11.0); float lod = clamp(log2(max(max(px.x, px.y), 1.0)), 1.0, 2.5);
	if (q.y < 1.0) shown = textureLod(rows, vec2(q.x, (row + clamp(q.y, 0.02, 0.98)) / 11.0), lod).r;
	float flick = row > 0.5 ? step(0.35, fract(since * 3.4)) * 0.75 + 0.25 : 1.0; float edge = row > 0.5 ? step(0.5, fract((i.x + i.y) * 0.125 - since * 2.5)) * max(step(i.y, 0.5), step(GRID.y - 1.5, i.y)) : 0.0;
	float dot_ = mix(smoothstep(0.48, 0.34, length(f)), 0.80, far); float soft = mix(0.12, 0.34, far); float on = smoothstep(0.48 - soft, 0.48 + soft, shown) * flick + edge;
	ALBEDO = vec3(0.020, 0.022, 0.032) + (col * 0.05 + mix(col, vec3(1.0), 0.18 * on) * on * 1.25) * dot_;
}
