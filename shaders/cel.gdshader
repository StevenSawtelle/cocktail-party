shader_type spatial;
render_mode unshaded;
#include "tag.gdshaderinc"
uniform vec3 base : source_color;
uniform vec3 shade : source_color;
varying vec3 wn;
void vertex() {
	wn = normalize(mat3(MODEL_MATRIX) * NORMAL);
	tg = tag_of(UV, UV2, MODEL_MATRIX);
	float d;
	POSITION = place(MODELVIEW_MATRIX * vec4(VERTEX, 1.), PROJECTION_MATRIX, ASKED, tg.y, d);
	if (ASKED) tg.y = slim(tg.y, UV2, MODEL_MATRIX, PROJECTION_MATRIX, d);
	td = d;
}
void fragment() {
	float l = dot(normalize(wn), normalize(vec3(-.5, .75, .62)));
	ALBEDO = mix(shade, base, smoothstep(.2, .24, l));
	if (ASKED) ALBEDO = answer(tg, td);
}
