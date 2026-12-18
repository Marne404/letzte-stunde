shader_type spatial;
render_mode unshaded, cull_back, fog_disabled;
// Die ertrunkene Erde vor dem Fenster: grob gerastert, mit Tag/Nacht-Grenze.
uniform sampler2D tex : source_color, filter_nearest, repeat_enable;
uniform vec3 sun_dir = vec3(-0.6, 0.3, 0.7);
uniform float spin = 0.004;
varying vec3 wn;
void vertex() {
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
void fragment() {
	vec2 uv = floor((UV + vec2(TIME * spin, 0.0)) * vec2(128.0, 64.0)) / vec2(128.0, 64.0);
	vec3 c = texture(tex, uv).rgb;
	float l = clamp(dot(normalize(wn), normalize(sun_dir)) * 1.4 + 0.25, 0.0, 1.0);
	l = floor(l * 6.0) / 6.0;
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	ALBEDO = c * l * 0.85 + vec3(0.15, 0.3, 0.6) * rim * l;
}
