shader_type spatial;
render_mode unshaded, cull_back;
#include "res://shaders/hush.gdshaderinc"
// Buildings, street and everything else that stands still: the light is baked into the colours. The alpha of a colour says what the thing is made of (env.py):
// one channel of detail.png makes it lighter and darker round the same mean, so plaster, foliage, timber and clay tiles can be told apart and no hue changes.
uniform sampler2D detail : filter_linear_mipmap, repeat_enable;
uniform float depth = 0.34;
// Air (CR-051): what stands far away melts into the sky, most of it near the ground. The court and the people round it are nearer than haze.x and stay as they are.
uniform vec3 air : source_color = vec3(1.0);
uniform vec3 haze = vec3(30.0, 60.0, 0.0);       // m where it begins, m for 63 %, the most of it
uniform float lamps = 0.0;
uniform vec3 warm = vec3(1.0);                      // light of the hour over the baked colours
varying vec4 far_air;
varying vec3 col;
varying flat vec4 made;
void vertex() { col = COLOR.rgb; float m = floor((1.0 - COLOR.a) * 5.1 + 0.5); made = vec4(float(m == 1.0), float(m == 2.0), float(m == 3.0), float(m == 4.0));
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; float d = distance(w, CAMERA_POSITION_WORLD); far_air = vec4(air, haze.z * (1.0 - exp(-max(d - haze.x, 0.0) / haze.y)) * mix(1.0, 0.7, smoothstep(4.0, 45.0, w.y))); }
void fragment() { vec3 c = col * warm * (1.0 + (dot(texture(detail, UV), made) - 0.5 * (made.r + made.g + made.b + made.a)) * depth);
	ALBEDO = mix(c, far_air.rgb, far_air.a * (1.0 - lamps * smoothstep(0.55, 0.85, max(col.r, col.g)))); ALBEDO = hushed(ALBEDO); }          // at night a lit window shines through the air
