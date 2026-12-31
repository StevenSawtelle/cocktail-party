shader_type spatial;
render_mode unshaded, cull_front;
// THE OUTLINE. A slightly bigger black copy of the object, of which only the part sticking out all round is seen. It is
// made of the object's own corners, so it moves when the object moves and its edge is as smooth as any other edge.
// All a black copy can do wrong is stick out through its neighbours. So every dot of it looks up who is there
// (scripts/ink.gd keeps that picture) and follows one rule:
//   in front of something: draw.  Behind something: don't.  Touching: the smaller of the two gets its line.
//   And only where the object itself is seen right beside it: a part sunk into something else has no outline.
#include "tag.gdshaderinc"
uniform vec3 ink : source_color;
uniform bool show = true;   // the checker compares with and without
uniform sampler2D ids0 : filter_nearest, repeat_disable;   // one for every camera that can be at work at once
uniform sampler2D ids1 : filter_nearest, repeat_disable;
uniform sampler2D ids2 : filter_nearest, repeat_disable;
uniform sampler2D ids3 : filter_nearest, repeat_disable;
uniform sampler2D ids4 : filter_nearest, repeat_disable;
uniform sampler2D ids5 : filter_nearest, repeat_disable;
varying flat vec2 me;
varying vec4 own;   // where this dot would be if the copy were not bigger: on the object itself

vec3 look(uint c, vec2 at) {
	return heard((c & 1u) != 0u ? textureLod(ids0, at, 0.).rgb : (c & 2u) != 0u ? textureLod(ids1, at, 0.).rgb
		: (c & 4u) != 0u ? textureLod(ids2, at, 0.).rgb : (c & 8u) != 0u ? textureLod(ids3, at, 0.).rgb
		: (c & 16u) != 0u ? textureLod(ids4, at, 0.).rgb : textureLod(ids5, at, 0.).rgb);
}

void vertex() {
	tg = tag_of(UV, UV2, MODEL_MATRIX);
	me = name_of(tg);
	vec4 p = MODELVIEW_MATRIX * vec4(VERTEX, 1.);
	float d = max(-p.z, .01);
	td = -p.z;
	vec3 n = normalize(MODELVIEW_NORMAL_MATRIX * NORMAL);
	vec2 a = n.xy / max(length(n.xy), .3);
	// a corner behind the camera moves the other way, or the line along a wall beside you would swell on its way there
	float per = reach(PROJECTION_MATRIX, max(abs(p.z), .01)) * (p.z > 0. ? -1. : 1.);
	// a long way off the line gets finer, or small things turn into blobs. And it is a brush: a little heavier lower right
	float far = per < 60. ? per : 60. + (per - 60.) * .3;
	own = PROJECTION_MATRIX * p;
	p.xy += a * far * slim(tg.y, UV2, MODEL_MATRIX, PROJECTION_MATRIX, d) * (.95 + .35 * dot(a, vec2(.7, -.7)));
	POSITION = PROJECTION_MATRIX * p;
	if (ASKED || !show) POSITION = vec4(0., 0., -9., 1.);
}

void fragment() {
	uint c = CAMERA_VISIBLE_LAYERS >> 25u;
	vec3 q = look(c, SCREEN_UV);
	float there = away(q);
	// how far in front of what is there. A long lens looks from far away at small things, so less counts
	float ahead = there > 9000. ? 9. : (there - td) / min(there, td) * clamp(abs(PROJECTION_MATRIX[1][1]) / 3.73, .4, 5.);
	float z = min(td * .985 - .02, there * .97);
	if (same(q.xy, me)) {
		// this object itself: only a part of it that stands well clear of the rest gets a line of its own there
		// Otherwise it goes behind. Behind what is really there: the copy sits a little higher up the screen, which on a
		// floor seen from low down is a little nearer than the floor itself
		if (ahead < .0135) z = max(td, there) * 1.002 + min(fwidth(td), td * .01);
	} else if (q.x > .05) {
		// two small things of a size, like cups in a rack: whichever stands in front has the line, however close they are
		bool twins = lined(q.xy) && abs(q.x - me.x) < .008 && me.x < .3;
		// a side seen edge on runs away from one dot to the next: then count it as the farther of the two
		if (lined(q.xy) && !twins) ahead -= fwidth(td) / td;
		// (a floor never inks over what lies flat on it, however much of the floor shows beside it)
		if (ahead < (twins ? (smaller(me, q.xy) ? -.004 : .003) : !lined(q.xy) ? (smaller(q.xy, me) ? -.002 : -.022) : smaller(me, q.xy) ? -.022 : .022)) discard;
		vec2 o = own.xy / own.w * .5 + .5;
		vec2 in_ = (o - SCREEN_UV) * VIEWPORT_SIZE;
		in_ = in_ / max(length(in_), .01) / VIEWPORT_SIZE;
		if (!same(look(c, o).xy, me) && !same(look(c, o + in_ * 1.2).xy, me) && !same(look(c, o + in_ * 2.6).xy, me)) discard;
	}
	ALBEDO = ink;
	vec4 v = PROJECTION_MATRIX * vec4(0., 0., -z, 1.);
	DEPTH = v.z / v.w * .5 + .5;
}
