shader_type spatial;
render_mode unshaded, cull_disabled;
#include "tag.gdshaderinc"
uniform vec3 c : source_color;
uniform bool tint = false;   // coloured by its corners instead
varying vec3 vc;
void vertex() {
	vc = OUTPUT_IS_SRGB ? COLOR.rgb : mix(pow((COLOR.rgb + .055) / 1.055, vec3(2.4)), COLOR.rgb / 12.92, lessThan(COLOR.rgb, vec3(.04045)));
	tg = tag_of(UV, UV2, MODEL_MATRIX);
	float d;
	POSITION = place(MODELVIEW_MATRIX * vec4(VERTEX, 1.), PROJECTION_MATRIX, ASKED, tg.y, d);
	if (ASKED) tg.y = slim(tg.y, UV2, MODEL_MATRIX, PROJECTION_MATRIX, d);
	td = d;
}
void fragment() {
	ALBEDO = tint ? vc : c;
	if (ASKED) ALBEDO = answer(tg, td);
}
