shader_type canvas_item;
// Koerperkamera: starkes Weitwinkel, unscharfer dunkler Linsenrand, Farbsaeume, Bewegungsunschaerfe, Nachschaerfung, Sensorrauschen.
uniform sampler2D src : filter_linear, repeat_disable;
uniform sampler2D cloth : filter_linear, repeat_enable;
uniform vec2 res = vec2(1280.0, 720.0);
uniform float distort = 0.42;
uniform float fit = 0.745;
uniform float ca = 1.0;
uniform float exposure = 1.0;
uniform float gain_noise = 0.05;
uniform float desat = 0.0;
uniform vec3 grade : source_color = vec3(1.0);
uniform vec2 mblur = vec2(0.0);
uniform float glitch = 0.0;
uniform float blocks = 0.0;
uniform float fade = 0.0;
uniform vec3 fade_color : source_color = vec3(0.0);
uniform float cloth_amt = 0.0;
uniform float white = 0.0;
uniform float tunnel = 0.0;
uniform float roll_bar = 0.0;
uniform float seed = 0.0;
float h21(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
vec2 lens(vec2 uv, float k) {
	vec2 c = uv - 0.5; float asp = res.x / res.y; c.x *= asp; float r2 = dot(c, c);
	c *= (1.0 + k * r2 + k * 0.35 * r2 * r2) * fit; c.x /= asp; return c + 0.5;
}
float vnoise1(float x) { float i = floor(x), f = fract(x); return mix(h21(vec2(i, 3.0)), h21(vec2(i + 1.0, 3.0)), f * f * (3.0 - 2.0 * f)); }
vec3 grab(vec2 uv) { return texture(src, clamp(uv, vec2(0.001), vec2(0.999))).rgb; }
void fragment() {
	vec2 uv = UV; vec2 px = floor(UV * res); float t = floor(TIME * 24.0) + seed;
	if (glitch > 0.0) {
		float row = floor(uv.y * 34.0); float n = h21(vec2(row, floor(TIME * 11.0)));
		if (n > 1.0 - glitch * 0.5) { uv.x += (h21(vec2(row, t)) - 0.5) * 0.35 * glitch; }
		vec2 bl = floor(uv * vec2(12.0, 7.0));
		if (h21(bl + floor(TIME * 5.0) * 3.1) > 1.0 - glitch * 0.12) { uv += (vec2(h21(bl), h21(bl.yx)) - 0.5) * 0.25; }
	}
	if (blocks > 0.0) {
		vec2 b = vec2(24.0) / res; float pick = step(1.0 - blocks, h21(floor(uv / b) + floor(TIME * 7.0))); uv = mix(uv, (floor(uv / b) + 0.5) * b, pick);
	}
	float asp = res.x / res.y; vec2 c0 = uv - 0.5; float rr = length(vec2(c0.x * asp, c0.y));
	float edge = smoothstep(0.5, 1.0, rr);
	float spread = ca * 0.02 * (0.12 + rr * rr * 1.7) + glitch * 0.02;
	float j = h21(px + t) ;
	vec3 col = vec3(0.0); vec3 ws = vec3(0.0);
	vec2 dir = normalize(c0 + 1e-5);
	for (int i = 0; i < 9; i++) {      // Spektrum + Randunschaerfe + Bewegung in einem Durchgang
		float f = (float(i) + j) / 9.0 * 2.0 - 1.0;
		vec3 w = vec3(max(0.0, f) * 1.5 + 0.12, 1.0 - abs(f) * 0.85, max(0.0, -f) * 1.5 + 0.12);
		vec2 q = lens(uv, distort * (1.0 + spread * f * 2.0)) + mblur * f * 0.5;
		float a = float(i) * 2.399 + j * 6.28; q += vec2(cos(a), sin(a) * asp) * sqrt(float(i) / 9.0) * edge * edge * 0.007;
		col += grab(q) * w; ws += w;
	}
	col /= ws;
	// Nachschaerfung wie bei billigen Videokameras: helle Saeume an Kanten
	vec2 e = 1.35 / res; vec2 lu = lens(uv, distort);
	vec3 sm = (grab(lu + vec2(e.x, 0.0)) + grab(lu - vec2(e.x, 0.0)) + grab(lu + vec2(0.0, e.y)) + grab(lu - vec2(0.0, e.y))) * 0.25;
	vec3 ct = grab(lu); float mot = clamp(length(mblur) * 60.0, 0.0, 1.0);
	col += clamp(vec3(dot(ct - sm, vec3(0.333))), -0.12, 0.12) * 0.85 * (1.0 - edge) * (1.0 - mot);
	col *= exposure;
	float l = dot(col, vec3(0.299, 0.587, 0.114));
	col = mix(col, vec3(l), clamp(0.12 + desat * 0.8, 0.0, 1.0)); col *= grade;
	col = mix(vec3(0.016, 0.017, 0.019), vec3(1.0), col);
	float n1 = h21(px + t * 1.7) - 0.5, n2 = h21(px * 1.3 + t * 2.9 + 7.0) - 0.5, n3 = h21(floor(px * 0.5) + t * 3.1) - 0.5;
	col += vec3(n1 + n2 * 0.4 + n3 * 0.5, n1 - n2 * 0.3 + n3 * 0.4, n1 * 0.8 + n2 * 0.6 + n3 * 0.7) * gain_noise * (0.25 + 1.1 * (1.0 - smoothstep(0.0, 0.55, l)));
	float v = smoothstep(0.35, 1.0, rr); col *= 1.0 - v * v * 0.72; col *= 1.0 - smoothstep(0.9, 1.06, rr);
	vec2 bd = min(lu, 1.0 - lu); col *= smoothstep(-0.012, 0.07, bd.x + (h21(px + t) - 0.5) * 0.012) * smoothstep(-0.02, 0.05, bd.y);
	if (tunnel > 0.0) { col *= 1.0 - smoothstep(0.75 - tunnel * 0.6, 0.95 - tunnel * 0.45, rr) * tunnel; }
	if (roll_bar > 0.0) { float bar = fract(uv.y - TIME * 0.35); col *= 1.0 - roll_bar * 0.45 * smoothstep(0.0, 0.08, bar) * (1.0 - smoothstep(0.08, 0.2, bar)); }
	if (cloth_amt > 0.0) {
		vec2 cuv = uv * vec2(2.2 * asp, 2.2) + vec2(sin(TIME * 13.0) * 0.01, TIME * 0.08);
		vec3 cl = texture(cloth, cuv).rgb * (0.13 + 0.08 * sin(uv.y * 9.0 + TIME * 6.0));
		float ed = smoothstep(1.0 - cloth_amt * 1.6, 1.25 - cloth_amt * 1.6, uv.y + vnoise1(uv.x * 9.0) * 0.12 + (1.0 - cloth_amt) * 0.2);
		col = mix(col, cl, clamp(ed + step(0.999, cloth_amt), 0.0, 1.0));
	}
	col = mix(col, vec3(1.0), white); col = mix(col, fade_color, fade);
	COLOR = vec4(clamp(col, 0.0, 1.0), 1.0);
}
