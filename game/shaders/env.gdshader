shader_type spatial;
render_mode unshaded, cull_back;
uniform float bob = 0.0;
uniform float beat = 0.0;
varying vec3 col;
void vertex() {
	col = COLOR.rgb;
	if (bob > 0.0) VERTEX.y += abs(sin(TIME * (2.2 + 2.5 * bob) + UV.x * 6.28)) * (0.015 + 0.16 * beat) * UV.y * clamp(VERTEX.y, 0.0, 1.0);
}
void fragment() { ALBEDO = col; }
