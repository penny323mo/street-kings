shader_type spatial;
render_mode unshaded, shadows_disabled;
// The sea of the map: the picture says how far every point is from land (1 = land, 0 = six units out). Shallows, two lines of foam that run in, crests and glints further out.
uniform sampler2D shore : filter_linear, repeat_disable;
uniform vec4 box;                                    // x0, z0, width, depth of that picture
uniform float now;
uniform vec3 deep : source_color = vec3(0.13, 0.44, 0.60);
uniform vec3 mid : source_color = vec3(0.24, 0.65, 0.72);
uniform vec3 low : source_color = vec3(0.56, 0.86, 0.80);
uniform vec3 foam : source_color = vec3(0.98, 0.97, 0.92);
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float n(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h(i), h(i + vec2(1.0, 0.0)), f.x), mix(h(i + vec2(0.0, 1.0)), h(i + vec2(1.0, 1.0)), f.x), f.y); }
void fragment() {
	vec2 uv = (wp.xz - box.xy) / box.zw; vec2 e = min(uv, 1.0 - uv); float in_ = smoothstep(0.0, 0.03, min(e.x, e.y)); float d = (1.0 - texture(shore, clamp(uv, 0.0, 1.0)).r * in_) * 6.0;
	float w = n(wp.xz * 1.3 + vec2(now * 0.10, now * 0.06)); float q = d + (w - 0.5) * 0.5;
	vec3 c = mix(low, mid, smoothstep(0.0, 1.5, q)); c = mix(c, deep, smoothstep(1.2, 5.6, q + n(wp.xz * 0.23) * 1.4 - 0.7));
	float run = fract(now * 0.16 + w * 0.35); float ring = 1.15 * (1.0 - run) + 0.10; float line = smoothstep(0.075, 0.03, abs(d - ring)) * smoothstep(0.0, 0.25, run) * step(0.32, n(wp.xz * 2.6));
	c = mix(c, foam, max(line * 0.75, smoothstep(0.17, 0.09, d + (w - 0.5) * 0.12)));
	vec2 p = wp.xz * vec2(0.62, 0.95) + vec2(now * 0.05, 0.0); vec2 id = floor(p); vec2 f = fract(p) - 0.5; float k = h(id); float up = f.y + 0.20 * cos(f.x * 5.0) - 0.10 + (k - 0.5) * 0.4;      // little crests, one to a cell and not in every one
	float live = smoothstep(0.35, 0.5, abs(fract(k * 7.0 + now * 0.11) - 0.5)); c = mix(c, foam, smoothstep(0.045, 0.02, abs(up)) * smoothstep(0.30, 0.18, abs(f.x)) * step(0.62, k) * live * 0.55 * smoothstep(1.0, 2.2, d));
	ALBEDO = c;
}
