shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
#include "res://shaders/hush.gdshaderinc"
// Time may be multiplied only by something constant and equal at every corner of a piece: t * wind grew without end and tore the leaves into lines (KI-53).
// Everything in the surroundings that moves, in one mesh: the graphics chip does all the moving. UV.x phase, UV.y kind + share, CUSTOM0 data (tools/pipeline/env.py).
uniform float now = 0.0;            // seconds, comes from the stage: a pause and slow motion hold for leaves and birds too
uniform float show = 99.0;         // seconds since the fireworks were lit
uniform float gust = 0.0;          // 0..1, a big basket shakes leaves and flags
varying vec3 col;
void vertex() {
	col = COLOR.rgb; float k = floor(UV.y + 0.001), w = (UV.y - k) / 0.99, p = UV.x * TAU, t = now; vec3 d = CUSTOM0.xyz, v = VERTEX; float wind = 0.75 + 0.25 * sin(t * 0.37) + 0.10 * sin(t * 1.13 + v.x * 0.2) + 0.5 * gust;
	if (k == 1.0) { v.x += w * w * wind * (0.16 * sin(t * 0.9 + p) + 0.10); v.z += w * w * wind * 0.10 * sin(t * 0.73 + p * 1.7); v += w * wind * 0.022 * vec3(sin(t * 3.3 + v.y * 2.0 + p), sin(t * 2.7 + v.x * 2.3), cos(t * 3.1 + v.z * 2.1)); }          // tree
	else if (k == 2.0) { float a = sin(t * 2.0 + p + w * 1.8) * 0.20 + 0.10; v += d * w * a * wind; v.y += w * a * a * 0.4; }                                    // cloth that hangs
	else if (k == 3.0) { float a = (0.13 * sin(t * 1.5 + p) + 0.04) * wind; vec3 r = v - d; v.x = d.x + r.x * cos(a) - r.y * sin(a); v.y = d.y + r.x * sin(a) + r.y * cos(a); v.z += r.y * 0.10 * sin(t * 1.2 + p * 2.0) * wind; col *= 0.94 + 0.08 * sin(t * 5.0 + p * 3.0); }          // lantern
	else if (k == 4.0) { v.x += mod(t * d.y + UV.x * 2.0 * d.x, 2.0 * d.x) - d.x; v.y += d.z * sin(t * (d.z > 0.05 ? 1.1 : 17.0) + p); }                               // goes across and comes again
	else if (k == 5.0) {                                                                                                                                                   // bird: glides, beats, glides
		float beat = smoothstep(-0.2, 0.5, sin(t * 0.8 + p * 3.0)); v.y += w * (0.10 + 0.24 * beat * sin(t * 11.0 + p * 5.0)); v.x -= w * 0.06;
		float r = 5.0 + 4.0 * fract(UV.x * 7.0), a = t * (0.42 + 0.14 * fract(UV.x * 5.0)) + p; v.y += 0.35 * v.z; vec2 f = vec2(-sin(a), cos(a)); v = d + vec3(cos(a) * r * 1.7, 0.9 * sin(t * 0.5 + p), sin(a) * r) + vec3(f.x * v.x - f.y * v.z, v.y, f.y * v.x + f.x * v.z); }
	else if (k == 6.0) { float a = t * 7.0 + p; vec3 r = v - d; v.xy = d.xy + vec2(r.x * cos(a) - r.y * sin(a), r.x * sin(a) + r.y * cos(a)); }                           // fan
	else if (k == 7.0) { float a = pow(0.5 + 0.5 * sin(t * 2.6 + p), 6.0); col *= 0.25 + 0.9 * a; }                                                                        // warning light
	else if (k == 8.0) { vec3 c = floor((v - d) * 64.0 + 0.5) / 64.0; float s = 0.35 + 0.35 * UV.x; c.y = mod(c.y - t * s, 6.0); c.x = mod(c.x + 13.0 + t * (0.30 + 0.35 * UV.x) + 0.7 * sin(t * 0.37 + p) + 0.4 * sin(t * 0.9 + p), 26.0) - 13.0; c.z += 0.4 * sin(t * 0.7 + p * 2.0);
		float a = t * (1.5 + 2.0 * UV.x) + p, b = t * 1.9 + p * 2.0; vec3 o = vec3(d.x * cos(a) - d.z * sin(a), 0.0, d.x * sin(a) + d.z * cos(a)); o.y = o.x * sin(b); o.x *= cos(b); v = c + o * smoothstep(0.0, 0.3, c.y) * smoothstep(6.0, 5.6, c.y) * smoothstep(13.0, 12.0, abs(c.x)); }          // leaf: c is its middle, exactly the same at all four corners; it shrinks away before it starts again
	else if (k == 9.0) { float a = sin(t * 5.0 + p - w * 5.0); v += d * a * 0.16 * w * wind; v.y -= w * w * 0.16 - 0.03 * w * sin(t * 3.1 + p - w * 3.0); col *= 1.0 + 0.16 * a * w; }          // flag: waves run away from the pole
	else if (k == 10.0) { float c = clamp(show - UV.x * 1.4, 0.0, 3.0), a = 1.0 - exp(-3.4 * c), b = 1.0 - exp(-3.4 * max(c - 0.30, 0.0)); v = d + (v - d) * mix(b, a, w); v.y -= 0.42 * c * c * step(0.001, a); col *= 0.9 + 0.8 * exp(-5.0 * c); if (a - b < 0.012) v = d; }          // firework: a streak from b to a
	VERTEX = v;
}
void fragment() { ALBEDO = hushed(col); }
