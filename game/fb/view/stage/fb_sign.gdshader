shader_type spatial;
render_mode unshaded, cull_back;
// Painted boards and lit signs, seen through the same air as the walls they hang on.
#include "fb_air.gdshaderinc"
uniform sampler2D art : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
varying vec3 ray;
void vertex() { ray = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - CAMERA_POSITION_WORLD; }
void fragment() { ALBEDO = aired(texture(art, UV).rgb, ray); }
