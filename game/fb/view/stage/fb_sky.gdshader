shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
#include "res://shaders/hush.gdshaderinc"
// The sky over a football pitch: res://shaders/sky.gdshader with a sun that stands in it. Its colours come from fb_air.gdshaderinc, because the haze before it needs the same ones.
#include "fb_air.gdshaderinc"
uniform vec3 cloud : source_color = vec3(1.0, 0.78, 0.66);
uniform float stars = 0.0;
varying vec3 dir;
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float n(vec2 p, float per) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f); float a = mod(i.x, per); float b = mod(i.x + 1.0, per); return mix(mix(h(vec2(a, i.y)), h(vec2(b, i.y)), f.x), mix(h(vec2(a, i.y + 1.0)), h(vec2(b, i.y + 1.0)), f.x), f.y); }          // per: whole cells round the sky, or the clouds break off where the circle closes
void vertex() { dir = VERTEX; POSITION = PROJECTION_MATRIX * (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)); POSITION.z = POSITION.w * CLIP_SPACE_FAR * 0.99999; }          // as far as anything can be
void fragment() {
	vec3 d = normalize(dir); float y = d.y, s = max(dot(d, sun_at.xyz), 0.0); vec3 c = sky_at(d);
	float turn = atan(d.x, -d.z) / 6.2831853 + TIME * 0.0003; float f = n(vec2(turn * 19.0, y * 11.0), 19.0) * 0.6 + n(vec2(turn * 44.0, y * 25.3), 44.0) * 0.3 + n(vec2(turn * 96.0, y * 56.1), 96.0) * 0.1;
	float k = smoothstep(0.52, 0.60, f); c = mix(c, mix(cloud, glow, 0.6 * sun_at.w * pow(s, 8.0)), k * smoothstep(0.02, 0.12, y) * smoothstep(0.75, 0.3, y) * 0.75);
	c = mix(c, vec3(1.0, 0.98, 0.86), smoothstep(0.99900, 0.99935, s) * step(0.05, sun_at.y) * (1.0 - 0.6 * k));          // the disc, half behind a cloud when one passes
	if (stars > 0.0) { vec2 p = vec2(atan(d.x, -d.z) / 6.2831853 * 252.0, y * 60.0); float q = h(floor(p)); c += stars * step(0.985, q) * smoothstep(0.35, 0.0, length(fract(p) - 0.5)) * smoothstep(0.18, 0.5, y); }
	ALBEDO = hushed(c);
}
