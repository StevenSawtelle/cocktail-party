// Every surface in the game includes this. Besides its colour, it can answer "which object are you, how thick is
// your line, how far away are you?" The camera that asks (see scripts/ink.gd) sees those answers instead of colours.
//   UV  = number of the object, width of its line (0 none, below 0: paper with no line, a pattern on something)
//   UV2 = size of the object, how thick it is
varying flat vec2 tg;
varying float td;
#define ASKED ((CAMERA_VISIBLE_LAYERS & (1u << 24u)) != 0u)

vec2 tag_of(vec2 uv, vec2 uv2, mat4 m) {
	vec3 q = vec3(uv, uv2.x);
	float s = q.z * max(length(m[0].xyz), max(length(m[1].xyz), length(m[2].xyz)));
	// bigger things have bigger numbers, in 48 steps; things of one size are told apart inside their step
	float step_ = clamp(floor(log2(max(s, .001)) * 4. + 20.), 0., 47.);
	return vec2((step_ + .04 + .92 * floor(q.x * 20.) / 20.) / 48., q.y);
}

// How wide a line is depends on how far away it is. A flat lens has no far away: there it goes by how much of the world fits in
float reach(mat4 proj, float d) { return proj[3][3] > .5 ? 3.73 / abs(proj[1][1]) : max(d, .1); }

// A line is never wide compared with the thing it goes round, as that thing looks from here
float slim(float line, vec2 uv2, mat4 m, mat4 proj, float d) {
	float thick = uv2.y * max(length(m[0].xyz), max(length(m[1].xyz), length(m[2].xyz)));
	return line <= 0. || thick <= 0. ? line : min(line, .4 * thick / reach(proj, d));
}

// The name of an object as two colours: how big it is (48 steps), and which one of that size, plus whether it has a line
vec2 name_of(vec2 q) {
	float s = floor(q.x * 48.);
	return vec2(.1 + s / 48. * .9, .1 + floor(fract(q.x * 48.) * 21.) * .02 + (q.y > .00005 ? .45 : 0.));
}
bool same(vec2 a, vec2 b) { return abs(a.x - b.x) < .008 && abs(a.y - b.y) < .008; }
bool smaller(vec2 a, vec2 b) { return abs(a.x - b.x) < .008 ? a.y < b.y : a.x < b.x; }
bool lined(vec2 a) { return a.y > .53; }

// The answer to "who are you, and how far away?" Distance goes in as 1 over its root, which keeps it equally fine near and far
vec3 answer(vec2 q, float d) { return vec3(name_of(q), clamp(1. / sqrt(max(d, .01)) - .02, .04, 1.)); }
// The engine gives colours back a little different from how they went in, small ones most. Measured, and undone here
vec3 heard(vec3 c) {
	vec3 r = sqrt(c);
	return c + .026103 + r * (.017693 + r * (-.443536 + r * (.91277 + r * (-.679177 + r * .166381))));
}
float away(vec3 q) { return q.x < .05 ? 9999. : 1. / ((q.z + .02) * (q.z + .02)); }

// Where a corner goes on the screen. For the asking camera, paper with no line sits a little further back: a pattern sinks
// into whatever it lies on and has no edge of its own, while paper hanging in front of something still covers it.
// (Never use discard for this. One discard makes every surface in the game slow to draw.)
vec4 place(vec4 v, mat4 proj, bool asked, float line, out float d) {
	d = -v.z;
	if (asked && line < 0. && d > .1) {
		float k = 1. + max(.05, d * .003) / d;
		v.xyz *= k;
		d *= k;
	}
	return proj * v;
}
