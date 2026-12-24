shader_type spatial;
render_mode unshaded, shadows_disabled;
uniform sampler2D tex : source_color, filter_linear_mipmap, repeat_disable;
varying vec3 col;
void vertex() { col = COLOR.rgb; }
void fragment() { ALBEDO = texture(tex, UV).rgb * col; }
