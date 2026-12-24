shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled;
// Outline of the ball: never thinner than about a pixel and a half of a telephone, or a pale ball is lost on a pale floor.
uniform vec3 col : source_color = vec3(0.06, 0.06, 0.12);
void vertex() { float d = length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz); VERTEX += normalize(VERTEX) * clamp(d * 0.0012, 0.004, 0.022); }
void fragment() { ALBEDO = col; }
