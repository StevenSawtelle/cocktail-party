shader_type spatial;
render_mode unshaded, cull_disabled;
#include "tag.gdshaderinc"
// Two flat skies blended by printed dots.
uniform vec3 top : source_color;
uniform vec3 low : source_color;
uniform float from = .5;
uniform float to = .75;
void vertex() { if (ASKED) VERTEX = vec3(0.); }
void fragment() {
	float t = clamp((UV.y - from) / (to - from), 0., 1.);
	vec2 q = FRAGCOORD.xy / VIEWPORT_SIZE.y * 78.;
	q = mat2(vec2(.707, .707), vec2(-.707, .707)) * q;
	float d = length(fract(q) - .5);
	float r = t * .74;
	ALBEDO = mix(top, low, smoothstep(r + .04, r - .04, d) * step(.001, t));
}
