shader_type spatial;
render_mode unshaded;
// Seven-bar numbers of the box over the board: time left on top, shot clock below.
uniform int shot = 12;
uniform int secs = 180;
uniform vec3 big : source_color = vec3(1.0, 0.25, 0.16);
uniform vec3 small : source_color = vec3(1.0, 0.78, 0.25);
float bar(vec2 p, vec2 a, vec2 b) { vec2 d = b - a; float t = clamp(dot(p - a, d) / dot(d, d), 0.0, 1.0); return length(p - a - d * t); }
float digit(vec2 p, int n) {                                          // p in 0..1 x 0..2, y down
	int m[10] = int[10](119, 36, 93, 109, 46, 107, 123, 37, 127, 111); int k = m[n]; float d = 9.0;
	if ((k & 1) != 0) d = min(d, bar(p, vec2(0.12, 0.0), vec2(0.88, 0.0))); if ((k & 2) != 0) d = min(d, bar(p, vec2(0.0, 0.12), vec2(0.0, 0.88)));
	if ((k & 4) != 0) d = min(d, bar(p, vec2(1.0, 0.12), vec2(1.0, 0.88))); if ((k & 8) != 0) d = min(d, bar(p, vec2(0.12, 1.0), vec2(0.88, 1.0)));
	if ((k & 16) != 0) d = min(d, bar(p, vec2(0.0, 1.12), vec2(0.0, 1.88))); if ((k & 32) != 0) d = min(d, bar(p, vec2(1.0, 1.12), vec2(1.0, 1.88)));
	if ((k & 64) != 0) d = min(d, bar(p, vec2(0.12, 2.0), vec2(0.88, 2.0))); return d;
}
void fragment() {
	vec2 u = UV * vec2(6.2, 4.4); float a = 9.0, b = 9.0;
	if (shot >= 0) { vec2 q = (u - vec2(1.75, 1.95)) / 0.98; a = min(digit(q - vec2(0.0, 0.0), shot / 10), digit(q - vec2(1.72, 0.0), shot % 10)); }
	int s = max(secs, 0); vec2 r = (u - vec2(1.62, 0.50)) / 0.46; b = min(digit(r, (s / 60) % 10), min(digit(r - vec2(2.6, 0.0), (s % 60) / 10), digit(r - vec2(4.6, 0.0), s % 10))); b = min(b, min(length(r - vec2(1.8, 0.6)), length(r - vec2(1.8, 1.4))));
	float w = fwidth(u.y) * 1.2; vec3 c = vec3(0.025, 0.03, 0.05);
	c = mix(c, big, smoothstep(0.17 + w, 0.17 - w, a)); c += big * 0.30 * exp(-a * 4.0); c = mix(c, small, smoothstep(0.17 + w * 2.0, 0.17 - w * 2.0, b)); ALBEDO = c;
}
