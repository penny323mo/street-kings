shader_type spatial;
render_mode unshaded, shadows_disabled;
// The houses of the map. UV counts windows from left to right and floors from the ground up; below zero there is bare wall. A few windows are lit.
varying vec3 col;
void vertex() { col = COLOR.rgb; }
float h(vec2 p) { return fract(sin(dot(mod(p, 911.0), vec2(127.1, 311.7))) * 43758.5453); }
void fragment() {
	vec3 c = col; vec2 w = max(fwidth(UV), vec2(0.0001)); float tone = max(max(col.r, col.g), col.b);
	if (UV.y > -0.5) {
		vec2 f = fract(UV); vec2 d = min(f - vec2(0.20, 0.26), vec2(0.80, 0.80) - f); vec2 a = clamp(d / w + 0.5, 0.0, 1.0); float in_ = a.x * a.y * step(0.0, UV.y); float far = smoothstep(0.35, 0.9, max(w.x, w.y)); in_ = mix(in_, 0.32, far * step(0.0, UV.y));
		float on = step(0.86, h(floor(UV))) * (1.0 - far); c = mix(c, mix(vec3(0.30, 0.40, 0.49) * (0.35 + 0.72 * tone), vec3(1.0, 0.84, 0.55) * (0.5 + 0.5 * tone), on), in_ * 0.92);
		c *= 1.0 - 0.10 * smoothstep(0.12, 0.0, f.y) * step(0.5, UV.y) * (1.0 - far);
	}
	ALBEDO = c;
}
