shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_always, cull_disabled;
// THE INK RULE. Every edge between two things has exactly one line, as wide everywhere. It lies outside the thing in
// front. Where two things touch, it lies outside the smaller one. Between the two it slides over, it never switches:
// what one side loses the other gains, so a line cannot break up into specks, double or go missing.
uniform vec3 ink : source_color;
uniform sampler2D ids : filter_nearest, repeat_disable;
uniform float most = .0042;
varying flat vec2 fit;   // dots of the asking picture for every dot of this one: 1, or 2 on a small screen for smoother lines

void vertex() { POSITION = vec4(VERTEX.xy, 0., 1.); fit = vec2(textureSize(ids, 0)) / VIEWPORT_SIZE; }

const float LESS = .045;   // the same as in tag.gdshaderinc
vec3 raw(vec2 p) {
	vec3 q = texelFetch(ids, ivec2(clamp((p + .5) * fit, vec2(0.), vec2(textureSize(ids, 0)) - 1.)), 0).rgb;
	return q.x < .05 ? q : q + vec3(0., 0., LESS);
}

// number, line, and 1 over the distance (0 where there is nothing)
vec3 far(vec3 q) {
	// the engine turns the colour one way with one sum and back with a slightly different one; this is the difference
	float x = q.z + .026 * exp(-9.5 * (q.z - LESS));
	return vec3(q.xy, q.x < .05 ? 0. : x * x);
}
vec3 none(vec3 q) { return q.x < .05 ? vec3(2., 0., 0.) : q; }

// how much of the line between q and p lies on p. Asked the other way round it is always the rest of it.
// A long lens looks from far away at small things: what counts as a step shrinks with what one dot covers
float share(vec3 q, vec3 p, float lens) {
	float ahead = (q.z - p.z) / max(max(q.z, p.z), .0001) * lens;
	if (abs(q.x - p.x) < .0003) return q.y < .005 ? 0. : smoothstep(.009, .018, ahead);
	if (max(q.y, p.y) < .005) return 0.;
	// something small without a line is a pattern on the bigger thing it touches: no edge between them.
	// Something big without a line is the ground
	if (q.y < .005) return p.x > q.x ? smoothstep(.01, .02, ahead) : 1. - smoothstep(-.03, -.015, -ahead);
	if (p.y < .005) return q.x > p.x ? smoothstep(.01, .02, ahead) : smoothstep(-.03, -.015, ahead);
	return smoothstep(-.005, .005, ahead + (p.x > q.x ? .006 : -.006));
}

// a long way off the line gets finer, or small things turn into blobs
float wide(vec3 q, float k) {
	float z = 1. / max(q.z, .0001);
	return max(q.y, 0.) * .01 * k * (z < 60. ? 1. : (60. + (z - 60.) * .3) / z);
}

void fragment() {
	vec2 me = floor(FRAGCOORD.xy);
	float k = abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y * .5;
	float far_ = most * k * 1.3;
	float lens = clamp(abs(PROJECTION_MATRIX[1][1]) / 3.73, .4, 5.);
	// most of the picture is nowhere near an edge: find that out as cheaply as possible, straight from what is stored
	vec3 c = raw(me);
	float near_by = 0.;
	float widest = c.y > .005 ? wide(vec3(c.xy, c.z * c.z), k) : 0.;
	for (int i = 0; i < 6; i++) {
		vec2 d = vec2[6](vec2(1., 0.), vec2(0., 1.), vec2(.7, .7), vec2(-.7, .7), vec2(.4, .2), vec2(-.2, .4))[i] * far_;
		vec3 q = raw(me + d);
		vec3 r = raw(me - d);
		widest = max(widest, max(wide(vec3(q.xy, q.z * q.z), k), wide(vec3(r.xy, r.z * r.z), k)));
		// another thing, or this one with a step in it. A floor running away from you is even: what one side gains the
		// other loses
		float bend = step(.004 / lens * c.z, abs(q.z + r.z - 2. * c.z));
		near_by += max(step(.0003, max(abs(q.x - c.x), abs(r.x - c.x))), bend);
	}
	if (near_by < .5 || widest < .01) discard;
	// no line nearby is wider than this, so nothing further off matters
	far_ = min(far_, max(widest * 1.3 + 1., 3.));
	bool rim = false;
	if (c.y > .005) for (int i = 0; i < 4; i++) {
		vec3 q = raw(me + vec2[4](vec2(1., 0.), vec2(0., 1.), vec2(-1., 0.), vec2(0., -1.))[i]);
		if (abs(q.x - c.x) > .0003 || abs(q.z - c.z) > .01 / lens * c.z) rim = true;
	}
	vec3 here = none(c);
	vec3 p = far(here);
	float a = 0.;
	float deep = p.z;
	// eight looks round are right to within a dot
	const int looks = 8;
	for (int i = 0; i < looks; i++) {
		// all black already
		if (a > .99) break;
		float an = float(i * 3 % looks) * .785398 + .1;
		vec2 d = vec2(cos(an), sin(an));
		float last = 0.;
		vec3 inner = here;
		for (int j = 1; j <= 3; j++) {
			float r = max(far_ * float(j) / 3., float(j));
			vec3 q = none(raw(me + d * r));
			// its own surface going on (these are roots of distances, so half of what it says everywhere else)
			if (abs(q.x - inner.x) < .0003 && q.z - inner.z < .004 / lens * q.z) { last = r; inner = q; continue; }
			// walk back to the very edge, to the first thing that is not this one
			float lo = last;
			float hi = r;
			for (int n = 0; n < 3; n++) {
				if (hi - lo < .7) break;
				float m = (lo + hi) * .5;
				vec3 t = none(raw(me + d * m));
				if (abs(t.x - inner.x) < .0003 && abs(t.z - inner.z) <= abs(t.z - q.z)) { lo = m; inner = t; } else { hi = m; q = t; }
			}
			vec3 q_ = far(q);
			vec3 in_ = far(inner);
			float s = share(q_, in_, lens);
			// something else lies between: then only what is in front of this one too reaches over it
			if (abs(inner.x - p.x) > .0003) s = min(s, share(q_, p, lens));
			if (s > .01) {
				float w = mix(wide(in_, k), wide(q_, k), inner.y < .005 ? 1. : s) * s * (.95 + .35 * dot(-d, vec2(.7, .7)));
				float b = clamp(w - (lo + hi) * .5 + 1., 0., 1.) * min(w, 1.);
				if (b > a) { a = b; deep = q_.z; }
				if (s > .5) break;
			}
			last = hi;
			inner = q;
		}
	}
	// the last dot of a thing before its line is half and half already: tint it, or a pale seam shows
	if (rim && a < 1.) {
		float n = 0.;
		for (int i = 0; i < 8; i++) {
			vec2 d = vec2(ivec3[8](ivec3(1, 0, 0), ivec3(1, 1, 0), ivec3(0, 1, 0), ivec3(-1, 1, 0), ivec3(-1, 0, 0), ivec3(-1, -1, 0), ivec3(0, -1, 0), ivec3(1, -1, 0))[i].xy);
			n += .16 * share(p, far(none(raw(me + d))), lens);
		}
		if (n > a) { a = min(n, .8); }
	}
	if (a < .02) discard;
	ALBEDO = ink;
	ALPHA = a;
	// the line is as far away as the thing it belongs to, a touch nearer, so a glow behind that thing stays behind its line
	float z = .985 / max(deep, .0001) - .02;
	vec4 v = PROJECTION_MATRIX * vec4(0., 0., -z, 1.);
	DEPTH = v.z / v.w * .5 + .5;
}
