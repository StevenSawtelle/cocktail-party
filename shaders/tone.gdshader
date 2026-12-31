shader_type spatial;
render_mode unshaded, cull_disabled;
#include "tag.gdshaderinc"
// Two flat colours blended by printed dots, from one height to another. Works on any cut-out.
uniform vec3 top : source_color;
uniform vec3 low : source_color;
uniform float y0 = 0.;
uniform float y1 = 5.;
varying float h;
void vertex() {
	h = (MODEL_MATRIX * vec4(VERTEX, 1.)).y;
	tg = tag_of(UV, UV2, MODEL_MATRIX);
	float d;
	POSITION = place(MODELVIEW_MATRIX * vec4(VERTEX, 1.), PROJECTION_MATRIX, ASKED, tg.y, d);
	if (ASKED) tg.y = slim(tg.y, UV2, MODEL_MATRIX, PROJECTION_MATRIX, d);
	td = d;
}
void fragment() {
	float t = clamp((y1 - h) / (y1 - y0), 0., 1.);
	vec2 q = FRAGCOORD.xy / VIEWPORT_SIZE.y * 78.;
	q = mat2(vec2(.707, .707), vec2(-.707, .707)) * q;
	float d = length(fract(q) - .5);
	float r = t * .74;
	ALBEDO = mix(top, low, smoothstep(r + .04, r - .04, d) * step(.001, t));
	if (ASKED) ALBEDO = answer(tg, td);
}
