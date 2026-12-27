shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled;
#include "res://shaders/hush.gdshaderinc"
// People round a pitch with a sun of its own and air (FbStage "haze"): res://shaders/crowd.gdshader, where the sun is fixed. Keep the two alike.
// People round the court, drawn like the players: flat light and shade, an ink edge, a painted face. VERTEX is the way they stand or sit, CUSTOM0 the way to their second pose, its w the normal there in three times seven bits.
// UV.x who (one more when he sits), UV.y height over his own floor in 64ths of a metre and how lively he is. UV2 place in folk.png: faces, and what is printed on the cloth.
uniform float beat = 0.0;          // 0..1 how good the last thing was
uniform float foe = 0.0;           // 1: the others have done it: only their own people are glad, the rest sinks and shakes its head (CR-190)
uniform float idle = 0.0;          // seconds, comes from the stage so that a pause stops them too
uniform sampler2D folk : source_color, filter_linear_mipmap, repeat_disable;
uniform vec3 lit : source_color = vec3(1.0);
uniform vec3 shade : source_color = vec3(0.5, 0.46, 0.62);
uniform vec3 rim_col : source_color = vec3(1.0, 0.8, 0.55);
#include "fb_air.gdshaderinc"
uniform vec3 key = vec3(0.585, 0.616, 0.527);                          // where the light comes from
varying vec3 col;
varying vec3 nrm;
varying float open_;
varying vec3 ray;
void vertex() {
	float sits = step(1.0, UV.x), p = fract(UV.x), e = fract(UV.y), t = idle, y = floor(UV.y) / 64.0; vec3 v = VERTEX; float late = 0.22 * fract(p * 7.3);
	float up = smoothstep(late, late + 0.35, beat * (0.75 + 0.5 * e)); float wave = 0.5 + 0.5 * sin(t * (7.0 + 3.0 * fract(p * 3.7)) + p * TAU);
	float lone = smoothstep(0.93, 1.0, sin(t * 0.31 + p * 41.0)) * step(0.55, e) * (0.6 + 0.4 * sin(t * 6.0));          // now and then somebody shouts by himself
	float sad = up * foe * step(fract(p * 17.9), 0.72); up -= sad; lone *= 1.0 - sad;
	float go = clamp(up * (0.62 + 0.38 * wave) + lone * 0.8, 0.0, 1.0); v += CUSTOM0.xyz * go;
	v.y += abs(sin(t * (4.6 + 1.6 * fract(p * 5.1)) + p * TAU)) * 0.24 * up * e * (1.0 - sits);          // jump: the feet too
	y *= mix(1.0, 0.6, sits); v.x += sin(t * (1.1 + 0.5 * p) + p * TAU) * 0.022 * y; v.z += sin(t * 0.8 + p * 17.0) * 0.012 * y; v.y -= (0.5 + 0.5 * sin(t * 1.9 + p * TAU)) * 0.012 * y;          // weight from foot to foot, breath
	v.y -= sad * 0.075 * y; v.x += sin(t * 7.5 + p * TAU) * 0.035 * sad * smoothstep(mix(1.30, 0.62, sits), mix(1.50, 0.76, sits), y);
	VERTEX = v; ray = (MODEL_MATRIX * vec4(v, 1.0)).xyz - CAMERA_POSITION_WORLD; col = COLOR.rgb; float w = CUSTOM0.w; vec3 n2 = (vec3(floor(w / 16384.0), floor(mod(w, 16384.0) / 128.0), mod(w, 128.0)) - 64.0) / 60.0; NORMAL = normalize(mix(NORMAL, n2, go) + vec3(0.0, 0.0001, 0.0)); nrm = NORMAL; open_ = step(0.45, max(up, lone));
}
void fragment() {
	vec2 q = UV2; if (q.y < 0.75) q.x += open_ * 0.09375;          // the shouting face is the next one in the picture
	vec4 pic = texture(folk, q); vec3 c = mix(col, pic.rgb, pic.a), n = normalize(nrm); float k = smoothstep(0.02, 0.12, dot(n, key));
	float f = 1.0 - clamp(dot(normalize(NORMAL), VIEW), 0.0, 1.0);
	c *= mix(shade * (0.86 + 0.14 * n.y), lit, k); c += rim_col * c * smoothstep(0.55, 0.70, f) * 0.35 * clamp(n.y + 0.3, 0.0, 1.0);
	ALBEDO = aired(mix(c, vec3(0.012, 0.009, 0.018), smoothstep(0.80, 0.93, f) * 0.75), ray); ALBEDO = hushed(ALBEDO);
}
