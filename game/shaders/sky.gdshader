shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
uniform vec3 top : source_color = vec3(0.24, 0.35, 0.62);
uniform vec3 mid : source_color = vec3(0.93, 0.58, 0.45);
uniform vec3 low : source_color = vec3(1.0, 0.80, 0.52);
uniform vec3 cloud : source_color = vec3(1.0, 0.78, 0.66);
uniform float stars = 0.0;
varying vec3 dir;
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float n(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
void vertex() { dir = VERTEX; }
void fragment() {
	vec3 d = normalize(dir); float y = d.y;
	vec3 c = mix(low, mid, smoothstep(0.0, 0.22, y)); c = mix(c, top, smoothstep(0.16, 0.62, y));
	vec2 u = vec2(atan(d.x, -d.z) * 3.0, y * 11.0) + vec2(TIME * 0.006, 0.0); float f = n(u) * 0.6 + n(u * 2.3) * 0.3 + n(u * 5.1) * 0.1;
	c = mix(c, cloud, smoothstep(0.52, 0.60, f) * smoothstep(0.02, 0.12, y) * smoothstep(0.75, 0.3, y) * 0.75);
	if (stars > 0.0) { vec2 s = vec2(atan(d.x, -d.z) * 40.0, y * 60.0); float k = h(floor(s)); c += stars * step(0.985, k) * smoothstep(0.35, 0.0, length(fract(s) - 0.5)); }
	ALBEDO = c;
}
