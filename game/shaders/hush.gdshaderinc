// For a moment everything round the players goes dark and takes one colour, so that the light of what has just happened is seen by day too (CR-140, Fx.quiet). rgb: the light that is left, a: how far it has gone.
global uniform vec4 hush;
vec3 hushed(vec3 c) { return c * mix(vec3(1.0), hush.rgb, hush.a); }
