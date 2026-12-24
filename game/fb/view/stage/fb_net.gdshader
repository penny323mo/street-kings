shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
// The goal net. Its knots live in FbGoal; between them the cloth is drawn as a smooth surface (quadratic spline), and on it the cords, computed like the wires of fb_wire.gdshader.
// CUSTOM0: first knot of the panel, columns, rows, unused. UV: place on the panel counted in knots. UV2: metres on the cloth.
uniform vec3 knot[272];
uniform vec3 cord : source_color = vec3(0.96, 0.95, 0.90);
uniform vec3 shade : source_color = vec3(0.60, 0.56, 0.72);
uniform float power = 1.0;
varying vec3 at;
vec3 g_(int f, int c, int x, int y) { return knot[f + y * c + x]; }
vec3 kx(int f, int c, int x, int y) { return x < 0 ? 2.0 * g_(f, c, 0, y) - g_(f, c, 1, y) : x >= c ? 2.0 * g_(f, c, c - 1, y) - g_(f, c, c - 2, y) : g_(f, c, x, y); }
vec3 k_(int f, int c, int r, int x, int y) { return y < 0 ? 2.0 * kx(f, c, x, 0) - kx(f, c, x, 1) : y >= r ? 2.0 * kx(f, c, x, r - 1) - kx(f, c, x, r - 2) : kx(f, c, x, y); }          // one knot beyond the hem, so that the cloth ends exactly on its last knots
void vertex() {
	int f = int(CUSTOM0.x + 0.5), c = int(CUSTOM0.y + 0.5), r = int(CUSTOM0.z + 0.5); vec2 q = floor(UV + 0.5), t = UV - q; ivec2 i = ivec2(q);
	vec3 wx = vec3(0.5 * (0.5 - t.x) * (0.5 - t.x), 0.75 - t.x * t.x, 0.5 * (0.5 + t.x) * (0.5 + t.x)), wy = vec3(0.5 * (0.5 - t.y) * (0.5 - t.y), 0.75 - t.y * t.y, 0.5 * (0.5 + t.y) * (0.5 + t.y)); vec3 p = vec3(0.0);
	for (int y = -1; y < 2; y++) for (int x = -1; x < 2; x++) p += k_(f, c, r, i.x + x, i.y + y) * wx[x + 1] * wy[y + 1];
	VERTEX = p; at = p;
}
float cords(float x, float gap, float w) { float a = max(length(vec2(dFdx(x), dFdy(x))), 1e-5), d = abs(fract(x / gap + 0.5) - 0.5) * gap; return mix(clamp((w + a * 0.5 - d) / a, 0.0, min(1.0, 2.0 * w / a)), 2.0 * w / gap, smoothstep(0.35, 0.75, a / gap)); }
void fragment() {
	float a = cords(UV2.x, 0.11, 0.0062), b = cords(UV2.y, 0.11, 0.0062); vec3 n = normalize(cross(dFdx(at), dFdy(at)));
	ALBEDO = cord * mix(shade, vec3(1.0), 0.45 + 0.55 * abs(n.y * 0.6 + n.z * 0.5 + n.x * 0.6)) * power; ALPHA = clamp((1.0 - (1.0 - a) * (1.0 - b)) * 1.35, 0.0, 0.96);
}
