// The air of a place, measured as on the basketball courts (CR-051, env.gdshader). What is far away takes the colour the sky has behind it, more with every metre, so the last houses melt into the sky; whatever is nearer than haze.x keeps its own colours.
// fb_sky.gdshader draws the sky with the same function: there is no seam between a hazy house and the sky over it.
uniform vec3 top : source_color = vec3(0.24, 0.35, 0.62);
uniform vec3 mid : source_color = vec3(0.93, 0.58, 0.45);
uniform vec3 low : source_color = vec3(1.0, 0.80, 0.52);
uniform vec3 glow : source_color = vec3(1.0, 0.78, 0.45);              // round the sun
uniform vec4 sun_at = vec4(0.0, 0.3, -1.0, 0.0);                      // where it stands, and how strong its glow is
uniform vec3 haze = vec3(30.0, 60.0, 0.0);                            // metres where it begins, metres for 63 %, the most of it
uniform float lamps = 0.0;                                             // 1: at night a lit window shines through
uniform vec3 warm = vec3(1.0);                                         // light of the hour over the baked colours
vec3 sky_at(vec3 d) {
	float y = max(d.y, 0.0), s = max(dot(d, sun_at.xyz), 0.0); vec3 c = mix(mix(low, mid, smoothstep(0.0, 0.22, y)), top, smoothstep(0.16, 0.62, y));
	return mix(c, glow, sun_at.w * (0.60 * pow(s, 6.0) + 0.35 * pow(s, 50.0)));
}
vec3 aired(vec3 c, vec3 ray) {
	float l = length(ray), f = haze.z * (1.0 - exp(-max(l - haze.x, 0.0) / haze.y)) * (1.0 - lamps * smoothstep(0.55, 0.85, max(c.r, c.g)));
	return mix(c * warm, min(sky_at(ray / l), vec3(1.0)), f);
}
