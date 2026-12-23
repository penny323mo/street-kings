shader_type spatial;
render_mode unshaded, cull_back;
// Buildings, street and everything else that stands still: the light is baked into the colours. The alpha of a colour says what the thing is made of (env.py):
// one channel of detail.png makes it lighter and darker round the same mean, so plaster, foliage, timber and clay tiles can be told apart and no hue changes.
uniform sampler2D detail : filter_linear_mipmap, repeat_enable;
uniform float depth = 0.34;
varying vec3 col;
varying flat vec4 made;
void vertex() { col = COLOR.rgb; float m = floor((1.0 - COLOR.a) * 5.1 + 0.5); made = vec4(float(m == 1.0), float(m == 2.0), float(m == 3.0), float(m == 4.0)); }
void fragment() { ALBEDO = col * (1.0 + (dot(texture(detail, UV), made) - 0.5 * (made.r + made.g + made.b + made.a)) * depth); }
