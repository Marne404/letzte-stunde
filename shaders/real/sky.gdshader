shader_type sky;
// Fotohimmel (Wurzel-kodiert), dazu die Eingriffe der Regie: Sterne, Risse.
uniform sampler2D pano : filter_linear_mipmap, repeat_enable;
uniform sampler2D pano_b : filter_linear_mipmap, repeat_enable;
uniform float mix_b = 0.0;
uniform float gain = 1.0;
uniform float gain_b = 1.0;
uniform float rot = 0.0;
uniform float rot_b = 0.0;
uniform vec3 mul = vec3(1.0);
uniform vec3 ground = vec3(0.03, 0.028, 0.025);
uniform float stars = 0.0;
uniform float tear = 0.0;
float h21(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
vec3 ph(sampler2D s, vec3 d, float r, float g) {
	vec2 uv = vec2(atan(d.x, -d.z) / TAU + 0.5 + r, acos(clamp(d.y, -1.0, 1.0)) / PI * 2.0);
	vec3 c = textureLod(s, vec2(uv.x, clamp(uv.y, 0.002, 0.998)), 0.0).rgb; return c * c * g;
}
void sky() {
	vec3 d = EYEDIR; float h = d.y; float az = atan(d.x, d.z);
	vec3 c = ph(pano, d, rot, gain);
	if (mix_b > 0.0) { c = mix(c, ph(pano_b, d, rot_b, gain_b), mix_b); }
	c *= mul;
	if (stars > 0.0) {
		vec3 q = normalize(d) * 190.0; vec3 i = floor(q); vec3 f = fract(q) - 0.5;
		float s = fract(sin(dot(i, vec3(12.9898, 78.233, 37.719))) * 43758.5453);
		float b = smoothstep(0.32, 0.0, length(f)) * step(0.9955, s); c += vec3(0.9, 0.95, 1.0) * b * (0.4 + fract(s * 9173.0) * 2.4) * stars * smoothstep(-0.02, 0.1, h);
	}
	if (h < 0.0) { c = mix(c, ground * mul, smoothstep(0.0, -0.03, h)); }
	if (tear > 0.0) {
		float row = floor(h * 40.0 + TIME * 3.0); float t = step(1.0 - tear * 0.35, h21(vec2(row, floor(TIME * 6.0))));
		vec2 gp = floor(vec2(az * 30.0, h * 30.0)); float grid = step(0.95, fract(az * 12.0)) + step(0.95, fract(h * 12.0));
		c = mix(c, vec3(0.0, grid * 0.25, grid * 0.12) + vec3(h21(gp + floor(TIME * 8.0)) * 0.06), t);
	}
	COLOR = c;
}
