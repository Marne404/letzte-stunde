shader_type canvas_item;
// Bodycam-Sensor + Linse, gerechnet in PSX-Aufloesung.
uniform sampler2D src : filter_nearest, repeat_disable;
uniform sampler2D cloth : filter_nearest, repeat_enable;
uniform vec2 res = vec2(480.0, 270.0);
uniform float distort = 0.42;
uniform float fit = 0.86;
uniform float ca = 1.4;
uniform float exposure = 1.0;
uniform float gain_noise = 0.06;
uniform float vignette = 0.55;
uniform float levels = 31.0;
uniform float dither = 1.0;
uniform float desat = 0.0;
uniform vec3 grade : source_color = vec3(1.0);
uniform float black_lift = 0.012;
uniform float glitch = 0.0;
uniform float blocks = 0.0;
uniform float fade = 0.0;          // 0 = Bild, 1 = schwarz
uniform vec3 fade_color : source_color = vec3(0.0);
uniform float cloth_amt = 0.0;     // Tuch ueber der Linse
uniform float white = 0.0;
uniform float tunnel = 0.0;        // Panik-Tunnelblick
uniform float roll_bar = 0.0;
uniform float seed = 0.0;

const float bayer[16] = float[16](0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0);

float h21(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }

vec2 lens(vec2 uv, float k) {
	vec2 c = uv - 0.5;
	float asp = res.x / res.y;
	c.x *= asp;
	float r2 = dot(c, c);
	c *= (1.0 + k * r2 + k * 0.35 * r2 * r2) * fit;
	c.x /= asp;
	return c + 0.5;
}

vec3 grab(vec2 uv) {
	if (uv.x < 0.0 || uv.x > 1.0 || uv.y < 0.0 || uv.y > 1.0) { return vec3(0.0); }
	return texture(src, uv).rgb;
}

void fragment() {
	vec2 px = floor(UV * res);
	vec2 uv = (px + 0.5) / res;
	float t = floor(TIME * 24.0) + seed;

	// Glitch: Zeilenversatz, Blockspruenge
	if (glitch > 0.0) {
		float row = floor(uv.y * 34.0);
		float n = h21(vec2(row, floor(TIME * 11.0)));
		if (n > 1.0 - glitch * 0.5) { uv.x += (h21(vec2(row, t)) - 0.5) * 0.35 * glitch; }
		vec2 bl = floor(uv * vec2(12.0, 7.0));
		if (h21(bl + floor(TIME * 5.0) * 3.1) > 1.0 - glitch * 0.12) { uv += (vec2(h21(bl), h21(bl.yx)) - 0.5) * 0.25; }
	}
	if (blocks > 0.0) {
		vec2 b = vec2(8.0) / res;
		vec2 buv = (floor(uv / b) + 0.5) * b;
		float pick = step(1.0 - blocks, h21(floor(uv / b) + floor(TIME * 7.0)));
		uv = mix(uv, buv, pick);
	}

	vec2 c0 = uv - 0.5;
	float asp = res.x / res.y;
	float rr = length(vec2(c0.x * asp, c0.y));
	float k = distort;
	float spread = ca * 0.012 * (0.3 + rr * 1.8) + glitch * 0.02;
	vec3 col;
	col.r = grab(lens(uv, k * (1.0 + spread))).r;
	col.g = grab(lens(uv, k)).g;
	col.b = grab(lens(uv, k * (1.0 - spread))).b;

	// Sensor: Belichtung, Schwarzanhebung, Highlight-Clipping
	col *= exposure;
	col = col / (1.0 + max(max(col.r, col.g), col.b) * 0.18);
	col = min(col * 1.16, vec3(1.0));
	float l = dot(col, vec3(0.299, 0.587, 0.114));
	col = mix(col, vec3(l), desat);
	col *= grade;
	col += black_lift;

	// Rauschen skaliert mit Gain (dunkel = mehr Rauschen)
	float n1 = h21(px + t * 1.7) - 0.5;
	float n2 = h21(px * 1.3 + t * 2.9 + 7.0) - 0.5;
	float ng = gain_noise * (0.35 + 1.4 * (1.0 - smoothstep(0.0, 0.5, l)));
	col += vec3(n1 + n2 * 0.4, n1 - n2 * 0.3, n1 * 0.8 + n2 * 0.6) * ng;

	// Vignette + Linsenrand
	float v = smoothstep(0.38, 1.02, rr);
	col *= 1.0 - v * v * vignette * 1.9;
	col *= 1.0 - smoothstep(0.98, 1.1, rr);
	if (tunnel > 0.0) { col *= 1.0 - smoothstep(0.75 - tunnel * 0.6, 0.95 - tunnel * 0.45, rr) * tunnel; }

	if (roll_bar > 0.0) {
		float bar = fract(uv.y * 1.0 - TIME * 0.35);
		col *= 1.0 - roll_bar * 0.45 * smoothstep(0.0, 0.08, bar) * (1.0 - smoothstep(0.08, 0.2, bar));
	}

	// Tuch
	if (cloth_amt > 0.0) {
		vec2 cuv = uv * vec2(3.0 * asp, 3.0) + vec2(sin(TIME * 13.0) * 0.01, TIME * 0.08);
		vec3 cl = texture(cloth, cuv).rgb * (0.16 + 0.1 * sin(uv.y * 9.0 + TIME * 6.0));
		float edge = smoothstep(1.0 - cloth_amt * 1.6, 1.25 - cloth_amt * 1.6, uv.y + h21(vec2(floor(uv.x * 30.0), 3.0)) * 0.12 + (1.0 - cloth_amt) * 0.2);
		col = mix(col, cl, clamp(edge + step(0.999, cloth_amt), 0.0, 1.0));
	}

	col = mix(col, vec3(1.0), white);
	col = mix(col, fade_color, fade);

	// 15-Bit + Bayer
	float d = (bayer[int(mod(px.x, 4.0)) + int(mod(px.y, 4.0)) * 4] / 16.0 - 0.5) * dither;
	col = floor(col * levels + 0.5 + d) / levels;
	COLOR = vec4(clamp(col, 0.0, 1.0), 1.0);
}
