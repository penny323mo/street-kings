shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled;
uniform vec3 colour : source_color = vec3(0.09, 0.07, 0.12);
uniform float width = 1.5;                      // pixels at 720 lines
void vertex() {
	vec4 v = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	float k = -v.z / abs(PROJECTION_MATRIX[1][1]) * 2.0 / 720.0 * width;
	VERTEX += NORMAL * clamp(k, 0.0, 0.014);
}
void fragment() { ALBEDO = colour; }
