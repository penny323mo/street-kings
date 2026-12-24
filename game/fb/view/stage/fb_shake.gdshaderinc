// Where the ball struck boards and wire: they give way there and ring. hit: place and strength, age: seconds since (FbCage keeps the last four).
uniform vec4 hit[4];
uniform float age[4];
uniform vec4 hide = vec4(0.0);                                        // far, right, near, left: a side the camera looks through from outside is not there
uniform float lid = 0.0;                                              // 1: nor is the net over the cage, for a camera above it
vec3 outward(int s) { return s == 1 ? vec3(0.0, 0.0, -1.0) : (s == 2 || s == 6) ? vec3(1.0, 0.0, 0.0) : s == 3 ? vec3(0.0, 0.0, 1.0) : (s == 4 || s == 7) ? vec3(-1.0, 0.0, 0.0) : vec3(0.0, 1.0, 0.0); }
bool gone(int s) { return s == 5 ? lid > 0.5 : s > 0 && s < 5 && hide[s - 1] > 0.5; }          // 6 and 7: the goals right and left, always there
// soft: 1 wire, about 0.25 a pipe, 0.12 a board. A soft thing swings wide and slowly, a stiff one shivers
vec3 shaken(vec3 p, int s, float soft) {
	float o = 0.0; vec3 n = outward(s);
	for (int i = 0; i < 4; i++) {
		if (age[i] > 1.6) continue;
		vec3 d = p - hit[i].xyz; if (abs(dot(d, n)) > 0.8) continue;
		float r = length(d), t = age[i] - r / 24.0; if (t <= 0.0) continue;
		o += hit[i].w * soft * exp(-r * r / mix(3.2, 1.1, soft)) * exp(-t * mix(9.0, 5.0, soft)) * sin(t * mix(70.0, 26.0, soft));
	}
	return p + n * o;
}
