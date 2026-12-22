shader_type spatial;
render_mode unshaded, cull_back;
#include "common.gdshaderinc"

void vertex() {
	VERTEX = world_glitch(VERTEX, MODEL_MATRIX);
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vc = COLOR;
	UV *= uv_scale;
}

void fragment() {
	vec4 c = texture(tex, UV);
	ALBEDO = grey(c.rgb, sat) * tint * mix(vec3(1.0), vc.rgb, vcol) * (1.0 + emission);
}
