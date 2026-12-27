shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
#include "res://shaders/hush.gdshaderinc"
uniform vec3 top : source_color = vec3(0.24, 0.35, 0.62);
uniform vec3 mid : source_color = vec3(0.93, 0.58, 0.45);
uniform vec3 low : source_color = vec3(1.0, 0.80, 0.52);
uniform vec3 cloud : source_color = vec3(1.0, 0.78, 0.66);
uniform float stars = 0.0;
varying vec3 dir;
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
// per: cells round the whole sky; a whole number, or the clouds break off in a straight line where the circle closes
float n(vec2 p, float per) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f); float a = mod(i.x, per); float b = mod(i.x + 1.0, per); return mix(mix(h(vec2(a, i.y)), h(vec2(b, i.y)), f.x), mix(h(vec2(a, i.y + 1.0)), h(vec2(b, i.y + 1.0)), f.x), f.y); }
// as far as anything can be: at its own 110 m it cut the houses that stand behind that
void vertex() { dir = VERTEX; POSITION = PROJECTION_MATRIX * (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)); POSITION.z = POSITION.w * CLIP_SPACE_FAR * 0.99999; }
void fragment() {
	vec3 d = normalize(dir); float y = d.y;
	vec3 c = mix(low, mid, smoothstep(0.0, 0.22, y)); c = mix(c, top, smoothstep(0.16, 0.62, y));
	float turn = atan(d.x, -d.z) / 6.2831853 + TIME * 0.0003; float f = n(vec2(turn * 19.0, y * 11.0), 19.0) * 0.6 + n(vec2(turn * 44.0, y * 25.3), 44.0) * 0.3 + n(vec2(turn * 96.0, y * 56.1), 96.0) * 0.1;
	c = mix(c, cloud, smoothstep(0.52, 0.60, f) * smoothstep(0.02, 0.12, y) * smoothstep(0.75, 0.3, y) * 0.75);
	if (stars > 0.0) { vec2 s = vec2(atan(d.x, -d.z) / 6.2831853 * 252.0, y * 60.0); float k = h(floor(s)); c += stars * step(0.985, k) * smoothstep(0.35, 0.0, length(fract(s) - 0.5)); }
	ALBEDO = hushed(c);
}
