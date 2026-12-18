shader_type spatial;
render_mode blend_mix, cull_disabled, unshaded;
#include "psx_common.gdshaderinc"
uniform float fade = 1.0;

void vertex() {
	vec3 v = VERTEX; vec2 uv = UV; vec4 pos; vec3 o;
	psx_vertex(v, uv, MODELVIEW_MATRIX, PROJECTION_MATRIX, MODEL_MATRIX, pos, o);
	VERTEX = v; UV = uv; POSITION = pos; uvw = o;
}

void fragment() {
	vec4 c = texture(tex, psx_uv(UV)) * tint * COLOR;
	if (c.a < 0.5) { discard; }
	ALBEDO = c.rgb * (1.0 + emission) * fade;
}
