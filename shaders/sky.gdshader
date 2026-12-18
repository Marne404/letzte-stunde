shader_type sky;
uniform vec3 top : source_color = vec3(0.05, 0.05, 0.14);
uniform vec3 mid : source_color = vec3(0.32, 0.18, 0.30);
uniform vec3 horizon : source_color = vec3(0.85, 0.42, 0.20);
uniform vec3 ground : source_color = vec3(0.05, 0.05, 0.07);
uniform float stars = 0.0;
uniform float tear = 0.0;
uniform float bands = 18.0;
uniform sampler2D clouds : filter_nearest, repeat_enable;
uniform float cloud_amt = 0.6;

float h21(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }

void sky() {
	vec3 d = EYEDIR;
	float h = d.y;
	float hq = floor(h * bands) / bands;
	vec3 c = mix(horizon, mid, smoothstep(0.0, 0.28, hq));
	c = mix(c, top, smoothstep(0.2, 0.75, hq));
	// Sonnenrest im Westen
	float az = atan(d.x, d.z);
	float glow = pow(max(0.0, dot(normalize(vec3(d.x, 0.0, d.z)), normalize(vec3(-0.8, 0.0, -0.6)))), 6.0);
	c += horizon * glow * 0.55 * (1.0 - smoothstep(0.0, 0.35, h));
	vec2 cuv = vec2(az / 6.2831 * 3.0 + TIME * 0.0015, clamp(h, 0.0, 1.0) * 2.2);
	float cl = texture(clouds, cuv).r;
	c = mix(c, c * 0.45 + horizon * 0.12, cl * cloud_amt * smoothstep(0.02, 0.2, h) * (1.0 - smoothstep(0.45, 0.8, h)));
	if (stars > 0.0) {
		vec2 sp = floor(vec2(az * 80.0, h * 120.0));
		float s = step(0.995, h21(sp));
		c += vec3(s) * stars * step(0.05, h);
	}
	if (h < 0.0) { c = mix(horizon * 0.35, ground, smoothstep(0.0, -0.12, h)); }
	if (tear > 0.0) {
		float row = floor(h * 40.0 + TIME * 3.0);
		float t = step(1.0 - tear * 0.35, h21(vec2(row, floor(TIME * 6.0))));
		vec2 gp = floor(vec2(az * 30.0, h * 30.0));
		float grid = step(0.9, fract(az * 12.0)) + step(0.9, fract(h * 12.0));
		c = mix(c, vec3(0.0, grid * 0.25, grid * 0.12) + vec3(h21(gp + floor(TIME * 8.0)) * 0.06), t);
	}
	COLOR = c;
}
