shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// Pigeons, all of them in one MultiMesh (pigeons.gd). UV.x which wing a point belongs to (-1, 0 none, 1), UV.y how far out on it, UV2.x how far forward it goes when the bird pecks, UV2.y 0 the front edge of a wing, 1 the back.
// INSTANCE_CUSTOM: x 0 on the ground .. 1 in the air, y the beat of the wings (turns), z how low the head is, w grey or white.
uniform vec3 lit : source_color = vec3(1.0);
uniform vec3 shade : source_color = vec3(0.5, 0.46, 0.62);
const vec3 SUN = vec3(0.585, 0.616, 0.527);
varying vec3 col;
varying vec3 nrm;
void vertex() {
	vec3 v = VERTEX, n = NORMAL; float fly = INSTANCE_CUSTOM.x, w = UV.y;
	if (abs(UV.x) > 0.5) {          // folded it lies along the body, in the air it goes out and beats from the shoulder
		float a = sin(INSTANCE_CUSTOM.y * TAU) * 1.05 * fly + 0.12; vec3 open_ = vec3(UV.x * (0.030 + w * 0.30 * cos(a * (0.55 + 0.45 * w))), 0.045 + w * 0.30 * sin(a * (0.55 + 0.45 * w)), mix(0.060 - 0.075 * w * w, -0.075 + 0.015 * w, UV2.y));
		v = mix(v, open_, fly); n = normalize(mix(n, vec3(-UV.x * sin(a), cos(a), 0.0), fly));
	} else { float k = UV2.x * INSTANCE_CUSTOM.z; v.y -= k * 0.085; v.z += k * 0.045; }
	VERTEX = v; nrm = normalize(mat3(MODEL_MATRIX) * n); col = mix(COLOR.rgb, vec3(0.86, 0.82, 0.76), INSTANCE_CUSTOM.w * 0.85);
}
void fragment() { float k = smoothstep(-0.05, 0.20, dot(normalize(nrm), SUN)); ALBEDO = col * mix(shade, lit, k); }
