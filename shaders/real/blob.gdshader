shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
// weicher Standschatten unter Figuren
uniform float strength = 0.6;
void fragment() {
	vec2 q = UV * 2.0 - 1.0; float r = clamp(1.0 - length(q), 0.0, 1.0);
	ALBEDO = vec3(0.0); ALPHA = strength * r * r * (3.0 - 2.0 * r);
}
