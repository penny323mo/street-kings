shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
#include "res://shaders/hush.gdshaderinc"
// Everything thinner than a finger: chain-link, window bars, netting, cables. UV is metres on the thing; every wire is computed as wide as it is and no thinner than the pixel, with less colour instead.
// So it grows faint with distance and never flickers or crawls, on any screen and without anti-aliasing. COLOR.a says which kind (tools/pipeline/fb_common.py).
#include "fb_shake.gdshaderinc"
uniform float strength = 0.8;
varying flat float kind;
void vertex() { kind = floor((1.0 - COLOR.a) * 5.1 + 0.5); int s = int(UV2.x + 0.5); VERTEX = gone(s) ? vec3(0.0, -60.0, 0.0) : s > 0 ? shaken(VERTEX, s, UV2.y) : VERTEX; }
float wires(float x, float gap, float w) { float a = max(length(vec2(dFdx(x), dFdy(x))), 1e-5), d = abs(fract(x / gap + 0.5) - 0.5) * gap; return mix(clamp((w + a * 0.5 - d) / a, 0.0, min(1.0, 2.0 * w / a)), 2.0 * w / gap, smoothstep(0.35, 0.75, a / gap)); }
void fragment() {
	float a, b = 0.0;
	if (kind < 0.5) { a = wires((UV.x + UV.y) * 0.70711, 0.155, 0.0068); b = wires((UV.x - UV.y) * 0.70711, 0.155, 0.0068); }          // chain-link
	else if (kind < 1.5) { a = wires(UV.x, 0.125, 0.0115); b = wires(UV.y, 0.52, 0.014); }                                             // bars of a window cage
	else if (kind < 2.5) { float w = UV.x, q = max(length(vec2(dFdx(UV.y), dFdy(UV.y))), 1e-5); a = clamp((w + q * 0.5 - abs(UV.y)) / q, 0.0, min(1.0, 2.0 * w / q)); }          // one cable
	else { a = wires(UV.x, 0.14, 0.0035) * 0.55; b = wires(UV.y, 0.14, 0.0035) * 0.55; }                                             // the net over the cage: thin cord against the sky
	ALBEDO = hushed(COLOR.rgb); ALPHA = (1.0 - (1.0 - a) * (1.0 - b)) * (kind > 0.5 && kind < 2.5 ? 1.0 : strength);
}
