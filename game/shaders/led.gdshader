shader_type spatial;
render_mode unshaded, shadows_disabled;
// A board of moving lights along the fence. Row 0 of the picture runs by; the others flash after a big play.
uniform sampler2D rows : filter_linear_mipmap, repeat_enable;
uniform float row = 0.0;
uniform float since = 9.0;         // seconds since the row was changed
uniform vec3 col : source_color = vec3(1.0, 0.62, 0.15);
const vec2 GRID = vec2(168.0, 22.0);
void fragment() {
	vec2 g = UV * GRID, i = floor(g), f = fract(g) - 0.5; vec2 c = (i + 0.5) / GRID; float shown = 0.0; vec2 q = c;
	if (row < 0.5) q.x = c.x * 0.86 + TIME * 0.055; else q.y = c.y + max(0.0, 0.30 - since) * 3.4;                       // comes up from below
	if (q.y < 1.0) shown = textureLod(rows, vec2(q.x, (row + q.y) / 11.0), 1.0).r;
	float flick = row > 0.5 ? step(0.35, fract(since * 3.4)) * 0.75 + 0.25 : 1.0; float edge = row > 0.5 ? step(0.5, fract((i.x + i.y) * 0.125 - since * 2.5)) * max(step(i.y, 0.5), step(GRID.y - 1.5, i.y)) : 0.0;
	float near = 1.0 - smoothstep(0.25, 0.7, fwidth(g.x)); float dot_ = mix(0.72, smoothstep(0.48, 0.34, length(f)), near); float on = smoothstep(0.35, 0.6, shown) * flick + edge;
	ALBEDO = vec3(0.020, 0.022, 0.032) + (col * 0.05 + mix(col, vec3(1.0), 0.18 * on) * on * 1.25) * dot_;
}
