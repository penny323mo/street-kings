shader_type spatial;
render_mode unshaded;
uniform vec3 col : source_color = vec3(1.0);
uniform float power = 1.0;
void fragment() { ALBEDO = col * (0.30 + power); }
