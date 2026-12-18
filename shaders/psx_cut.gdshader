shader_type spatial;
render_mode blend_mix, cull_disabled, diffuse_lambert, specular_disabled, vertex_lighting;
#include "psx_common.gdshaderinc"

void vertex() {
	vec3 v = VERTEX; vec2 uv = UV; vec4 pos; vec3 o;
	psx_vertex(v, uv, MODELVIEW_MATRIX, PROJECTION_MATRIX, MODEL_MATRIX, pos, o);
	VERTEX = v; UV = uv; POSITION = pos; uvw = o;
}

void fragment() {
	vec4 c = texture(tex, psx_uv(UV)) * tint * COLOR;
	if (c.a < 0.5) { discard; }
	ALBEDO = c.rgb;
	EMISSION = c.rgb * emission;
}
