shader_type spatial;
render_mode unshaded, cull_back;
// Spiegel: zeigt das Bild einer zweiten Kamera, PSX-grob, mit Flimmern.
uniform sampler2D view : filter_nearest, source_color;
uniform float flicker = 0.0;
uniform float dark = 0.75;
float h21(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
void fragment() {
	vec2 uv = vec2(1.0 - UV.x, UV.y);
	float row = floor(uv.y * 40.0);
	float t = floor(TIME * 14.0);
	if (flicker > 0.0 && h21(vec2(row, t)) > 1.0 - flicker * 0.6) { uv.x += (h21(vec2(row, t + 3.0)) - 0.5) * 0.3 * flicker; }
	vec3 c = texture(view, uv).rgb * dark;
	c += vec3(0.02, 0.03, 0.05);
	c += (h21(floor(uv * vec2(64.0, 96.0)) + t) - 0.5) * 0.12 * flicker;
	ALBEDO = c;
}
