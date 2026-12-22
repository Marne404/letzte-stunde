shader_type spatial;
render_mode unshaded, cull_back;
// Spiegel der realistischen Fassung: exaktes Spiegelbild, dazu blinde Raender, Staub und die Stoerung der Handlung.
uniform sampler2D view : filter_linear, source_color, repeat_disable;
uniform float flicker = 0.0;
float h21(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float vn(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y); }
void fragment() {
	vec2 uv = vec2(1.0 - UV.x, UV.y);
	float row = floor(uv.y * 90.0); float t = floor(TIME * 14.0);
	if (flicker > 0.0 && h21(vec2(row, t)) > 1.0 - flicker * 0.45) { uv.x += (h21(vec2(row, t + 3.0)) - 0.5) * 0.22 * flicker; }
	float ca = 0.0012 + flicker * 0.012;
	vec3 c = vec3(texture(view, uv + vec2(ca, 0.0)).r, texture(view, uv).g, texture(view, uv - vec2(ca, 0.0)).b) * vec3(0.86, 0.9, 0.88);
	vec2 e = min(UV, 1.0 - UV) * vec2(1.0, 1.4);
	float n = vn(UV * vec2(9.0, 13.0)) * 0.6 + vn(UV * vec2(31.0, 44.0)) * 0.4;
	float blind = smoothstep(0.1, 0.0, min(e.x, e.y) + (n - 0.5) * 0.1);
	float dust = smoothstep(0.55, 0.95, vn(UV * vec2(5.0, 60.0)) * 0.5 + n * 0.5) * 0.05;
	ALBEDO = mix(c, vec3(0.012, 0.011, 0.009), blind * 0.85) + dust * (0.03 + c * 0.4);
}
