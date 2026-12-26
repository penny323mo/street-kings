shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled;
// Outline of the ball: never thinner than about a pixel and a half of a telephone, or a pale ball is lost on a pale floor.
uniform vec3 col : source_color = vec3(0.06, 0.06, 0.12);
uniform float grow = 1.0;
uniform vec2 from_to = vec2(7.0, 12.0);
uniform float radius = 0.11;
uniform float wide = 1.0;                                  // a second, paler line outside the first is wider
void vertex() {
	float k = mix(1.0, grow, smoothstep(from_to.x, from_to.y, length(MODELVIEW_MATRIX[3].xyz))), d = length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz);
	VERTEX = VERTEX * k + normalize(VERTEX) * clamp(d * 0.0012, 0.004, 0.022) * wide + transpose(mat3(MODEL_MATRIX)) * vec3(0.0, radius * (k - 1.0), 0.0);
}
void fragment() { ALBEDO = col; }
