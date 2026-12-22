shader_type spatial;
render_mode unshaded, cull_back, fog_disabled;
// Die ertrunkene Erde: Tag/Nacht-Grenze, Wolkenschatten, Sonnenglanz auf dem Wasser, Lufthuelle
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 sun_dir = vec3(-0.6, 0.3, 0.7);
uniform float spin = 0.0012;
varying vec3 wn;
varying vec3 wp;
void vertex() { wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz); wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 n = normalize(wn), s = normalize(sun_dir), v = normalize(CAMERA_POSITION_WORLD - wp);
	vec2 uv = UV + vec2(TIME * spin, 0.0);
	vec3 c = texture(tex, uv).rgb;
	float cloud = smoothstep(0.12, 0.5, dot(c, vec3(0.33)));
	float d = dot(n, s), day = smoothstep(-0.12, 0.35, d);
	float gl = pow(max(dot(n, normalize(s + v)), 0.0), 60.0) * (1.0 - cloud);
	float f = pow(1.0 - clamp(dot(n, v), 0.0, 1.0), 3.0);
	vec3 col = c * day * (0.35 + 0.75 * max(d, 0.0)) * 1.5;
	col += vec3(1.0, 0.86, 0.66) * gl * day * 0.9;
	col = mix(col, vec3(0.42, 0.24, 0.16) * c * 1.6, smoothstep(0.25, 0.0, abs(d)) * 0.35 * day);
	col += vec3(0.22, 0.46, 1.0) * f * (day * 1.1 + 0.02);
	ALBEDO = col;
}
