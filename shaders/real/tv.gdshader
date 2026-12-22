shader_type spatial;
render_mode unshaded, cull_back;
// Bildschneien auf der Roehre; power folgt der Lampe des Fernsehers
uniform float power = 0.0;
float h21(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
void fragment() {
	vec2 q = UV * 2.0 - 1.0; vec2 a = abs(q);
	float edge = smoothstep(1.0, 0.93, a.x + 0.05 * q.y * q.y) * smoothstep(1.0, 0.92, a.y + 0.05 * q.x * q.x);
	float t = floor(TIME * 25.0);
	float n = h21(floor(UV * vec2(190.0, 144.0)) + t * 1.7) * 0.75 + h21(vec2(floor(UV.y * 144.0), t)) * 0.25;
	float bar = 0.7 + 0.3 * smoothstep(0.0, 0.25, abs(fract(UV.y + TIME * 0.21) - 0.5));
	vec3 c = vec3(0.62, 0.78, 1.0) * n * bar * (1.0 - dot(q, q) * 0.28) * power * 2.6;
	ALBEDO = (c + vec3(0.004, 0.005, 0.006)) * edge;
	ALPHA = clamp(edge * 0.97, 0.0, 1.0);
}
