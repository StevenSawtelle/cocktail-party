// Every surface in the game includes this. Besides its colour, it can answer "which object are you, how thick is
// your line, how far away are you?" The camera that asks (see scripts/ink.gd) sees those answers instead of colours.
//   UV  = number of the object, width of its line (0 none, below 0: paper with no line, a pattern on something)
//   UV2 = size of the object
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

// Kept well above nothing: the engine rounds very small colours down to black. Distance goes in as 1 over its root
vec3 answer(vec2 q, float d) { return vec3(.1 + q.x * .9, q.y * 100., 1. / sqrt(max(d, .01))); }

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
