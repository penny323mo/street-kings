shader_type spatial;
render_mode unshaded, cull_back;
#include "res://shaders/hush.gdshaderinc"
// What stands still round a pitch: res://shaders/env.gdshader with air between it and the eye (fb_air.gdshaderinc). No extra pass.
#include "fb_air.gdshaderinc"
uniform sampler2D detail : filter_linear_mipmap, repeat_enable;
uniform float depth = 0.34;
varying vec3 col;
varying vec3 ray;
varying flat vec4 made;
void vertex() { col = COLOR.rgb; float m = floor((1.0 - COLOR.a) * 5.1 + 0.5); made = vec4(float(m == 1.0), float(m == 2.0), float(m == 3.0), float(m == 4.0)); ray = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - CAMERA_POSITION_WORLD; }
void fragment() { ALBEDO = aired(col * (1.0 + (dot(texture(detail, UV), made) - 0.5 * (made.r + made.g + made.b + made.a)) * depth), ray); ALBEDO = hushed(ALBEDO); }
