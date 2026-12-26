shader_type spatial;
render_mode ambient_light_disabled;
// The street football: 32 panels worked out from the directions of their middles, so the seams stay sharp at any size. Coloured pentagons with a lighter heart, eight of the hexagons tinted: the roll of the ball can be read from far away.
uniform vec3 base : source_color = vec3(0.985, 0.97, 0.93);
uniform vec3 tint : source_color = vec3(0.98, 0.80, 0.34);
uniform vec3 mark : source_color = vec3(0.05, 0.42, 0.50);
uniform vec3 line : source_color = vec3(0.07, 0.07, 0.13);
uniform vec3 lit : source_color = vec3(1.12, 1.09, 1.02);
uniform vec3 shade : source_color = vec3(0.74, 0.72, 0.84);
uniform float grow = 1.0;                                  // from far away it is drawn this much bigger, on the same spot of the floor (FbBallView.GROW)
uniform vec2 from_to = vec2(7.0, 12.0);
uniform float radius = 0.11;
varying vec3 p;
void vertex() {
	p = VERTEX; float k = IN_SHADOW_PASS ? 1.0 : mix(1.0, grow, smoothstep(from_to.x, from_to.y, length(MODELVIEW_MATRIX[3].xyz)));          // for the sun it always has its true size: it would be far from it and stand in its own shadow
	VERTEX = VERTEX * k + transpose(mat3(MODEL_MATRIX)) * vec3(0.0, radius * (k - 1.0), 0.0);
}
const float A = 0.525731, B = 0.850651;                    // corners of an icosahedron: the twelve pentagons
const float C = 0.577350, D = 0.356822, G = 0.934172;      // its faces: the twenty hexagons
void fragment() {
	vec3 q = normalize(p), a = abs(q);
	float five = max(max(A * a.y + B * a.z, A * a.x + B * a.y), A * a.z + B * a.x) / 2.32744;
	float cube = C * (a.x + a.y + a.z), other = max(max(D * a.x + G * a.z, D * a.y + G * a.x), D * a.z + G * a.y);
	// the second nearest hexagon of the first kind: the one mirrored at the smallest of the three
	float low = min(a.x, min(a.y, a.z)), cube2 = cube - 2.0 * C * low;
	float s1 = max(D * a.x + G * a.z, max(D * a.y + G * a.x, D * a.z + G * a.y)), s3 = min(D * a.x + G * a.z, min(D * a.y + G * a.x, D * a.z + G * a.y)), s2 = D * (a.x + a.y + a.z) + G * (a.x + a.y + a.z) - s1 - s3;
	float m1 = max(max(G * a.z - D * a.x, G * a.x - D * a.y), G * a.y - D * a.z); s2 = max(s2, m1);
	float six = max(cube, other) / 2.26728, next = (cube > other ? max(cube2, other) : max(cube, s2)) / 2.26728;
	float best = max(five, six), second = five > six ? six : max(five, next), e = best - second, w = max(fwidth(e), 0.0008);
	vec3 c = five > six ? mix(mark, mix(mark, vec3(1.0), 0.55), smoothstep(0.052, 0.052 + w, e)) : (cube > other ? tint : base);
	ALBEDO = mix(c, line, smoothstep(0.0075 + w, 0.0075 - w * 0.5, e) * clamp(0.030 / w, 0.30, 1.0));          // from far away the seams give way to the colours
	ROUGHNESS = 1.0; SPECULAR = 0.0;
}
void light() {
	if (LIGHT_IS_DIRECTIONAL) DIFFUSE_LIGHT += mix(shade, lit, smoothstep(-0.10, 0.30, dot(NORMAL, LIGHT)) * smoothstep(0.2, 0.8, ATTENUATION));
	else DIFFUSE_LIGHT += max(dot(NORMAL, LIGHT), 0.0) * ATTENUATION * LIGHT_COLOR / PI;
}
