shader_type spatial;
render_mode blend_mix, cull_disabled, specular_schlick_ggx, depth_draw_never;
// Fensterglas: Schmutz, Schlieren, Spiegelung
uniform vec3 tint = vec3(0.03, 0.035, 0.04);
uniform float alpha = 0.1;
uniform sampler2D dirt : hint_default_black, filter_linear_mipmap, repeat_enable;
void fragment() {
	float d = texture(dirt, UV * 0.7).r;
	ALBEDO = tint + vec3(d * 0.12); ROUGHNESS = 0.05 + d * 0.3; METALLIC = 0.0; SPECULAR = 0.6;
	float f = pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 4.0);
	ALPHA = clamp(alpha + d * 0.12 + f * 0.5, 0.0, 1.0);
}
