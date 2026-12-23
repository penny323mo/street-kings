// What the surroundings look like from a point of the court in a direction (picture baked by tools/pano.gd from (0, 1, 4)).
uniform sampler2D pano : source_color, filter_linear_mipmap, repeat_enable;
vec3 mirror(vec3 at, vec3 r, float lod) {
	vec2 p = at.xz - vec2(0.0, 4.0); float q = max(dot(r.xz, r.xz), 1e-4); float b = dot(p, r.xz);
	float t = (-b + sqrt(max(b * b + q * (182.0 - dot(p, p)), 0.0))) / q;          // walls stand 13.5 m from the middle
	vec3 d = normalize(vec3(p.x + r.x * t, at.y + r.y * t - 1.0, p.y + r.z * t));
	return textureLod(pano, vec2(atan(d.x, -d.z) / TAU + 0.5, 1.0 - pow(clamp(asin(clamp(d.y, 0.0, 1.0)) / 1.5708, 0.002, 1.0), 0.588)), lod).rgb;
}
