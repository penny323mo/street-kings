shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled, depth_draw_never;
// Trees, palms and clouds of the map: painted pictures that stand up. The mesh holds the far ones first, so they cover each other the right way round.
uniform sampler2D tex : source_color, filter_linear_mipmap, repeat_disable;
void fragment() { vec4 t = texture(tex, UV); ALBEDO = t.rgb * COLOR.rgb * 1.11; ALPHA = t.a; }
