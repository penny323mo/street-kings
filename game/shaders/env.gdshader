shader_type spatial;
render_mode unshaded, cull_back;
// Buildings, street and everything else that stands still: the light is baked into the colours.
varying vec3 col;
void vertex() { col = COLOR.rgb; }
void fragment() { ALBEDO = col; }
