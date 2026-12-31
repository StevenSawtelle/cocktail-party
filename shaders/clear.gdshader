shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never;
#include "tag.gdshaderinc"
uniform vec4 c : source_color;
void vertex() {
	tg = tag_of(UV, UV2, MODEL_MATRIX);
	td = -(MODELVIEW_MATRIX * vec4(VERTEX, 1.)).z;
	if (ASKED) tg.y = slim(tg.y, UV2, MODEL_MATRIX, PROJECTION_MATRIX, td);
}
void fragment() {
	ALBEDO = c.rgb;
	ALPHA = c.a;
	if (ASKED) {
		// you see through it, so only its far side answers: whatever is inside it stays in front
		if (tg.y <= 0. || FRONT_FACING) discard;
		ALBEDO = answer(tg, td);
		ALPHA = 1.;
	}
}
