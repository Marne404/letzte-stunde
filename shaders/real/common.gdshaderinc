// Realistische Fassung: Foto-Texturen, vorberechnetes Licht, Relief ohne Tangenten.
global uniform float glitch;
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D nrm : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D arm : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform vec3 tint = vec3(1.0);          // linear
uniform float sat = 1.0;
uniform vec2 uv_scale = vec2(1.0);
uniform float rough = 1.0;
uniform float metal = 0.0;
uniform float nor = 1.0;
uniform float macro = 0.0;              // grossflaechige Flecken gegen sichtbare Kachelung
uniform float grime = 0.0;              // Laufspuren und dunkler Sockel an Waenden
uniform vec3 patchy = vec3(1.0);        // zweite Farbe grosser Flecken (Rasen)
uniform float spec = 0.45;
uniform vec3 sink = vec3(0.0);          // unter der Bettdecke: jenseits von x nicht hoeher als y (z = 1: an)
uniform float wet = 0.0;                // Pfuetzen
uniform float emission = 0.0;
uniform float glitch_local = 0.0;
uniform int lit = 0;                    // 0 = Umgebungslicht, 1 = Lichtkarte (UV2), 2 = Lichtfarbe je Ecke, 3 = Lichtwuerfel
uniform sampler2D lm : filter_linear, repeat_disable;
uniform float lm_range = 4.0;
uniform vec3 cube[6];                   // +x -x +y -y +z -z
uniform float vcol = 0.0;               // Eckfarbe faerbt das Material (bewegliche Teile)
uniform sampler2D lx : filter_linear, repeat_disable, hint_default_black;
uniform vec3 live_a = vec3(0.0);        // schaltbare Lampen: Farbe x Helligkeit, Verteilung ist gebacken
uniform vec3 live_b = vec3(0.0);
uniform vec3 live_c = vec3(0.0);
varying vec3 wpos;
varying vec4 vc;

float rh31(vec3 p) { p = fract(p * 0.1031); p += dot(p, p.yzx + 33.33); return fract((p.x + p.y) * p.z); }
float rh21(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float vnoise(vec2 p) {
	vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(rh21(i), rh21(i + vec2(1, 0)), f.x), mix(rh21(i + vec2(0, 1)), rh21(i + vec2(1, 1)), f.x), f.y);
}
vec3 world_glitch(vec3 v, mat4 model) {
	float g = clamp(glitch + glitch_local, 0.0, 1.0);
	if (g > 0.001) {
		vec3 wp = (model * vec4(v, 1.0)).xyz; float t = floor(TIME * 9.0);
		if (rh31(floor(wp * 0.35) + t * 0.37) > 1.0 - g * 0.22) { v += (vec3(rh31(wp + t), rh31(wp.zxy + t * 1.3), rh31(wp.yzx - t)) - 0.5) * g * 1.6; }
	}
	return v;
}
vec3 relief(vec3 n, vec3 p, vec2 uv, vec3 m) {
	vec3 dp1 = dFdx(p), dp2 = dFdy(p); vec2 d1 = dFdx(uv), d2 = dFdy(uv);
	vec3 a = cross(dp2, n), b = cross(n, dp1); vec3 t = a * d1.x + b * d2.x, bt = a * d1.y + b * d2.y;
	float s = inversesqrt(max(max(dot(t, t), dot(bt, bt)), 1e-20));
	return normalize(t * s * m.x - bt * s * m.y + n * m.z);
}
vec3 dirt(vec3 al, vec3 p, vec3 wn) {
	float up = abs(wn.y); float a = (abs(wn.x) > abs(wn.z) ? p.z : p.x);
	float s = vnoise(vec2(a * 5.3, p.y * 0.42)) * 0.6 + vnoise(vec2(a * 17.0, p.y * 1.3)) * 0.4;
	float foot = smoothstep(1.25, 0.05, p.y + vnoise(vec2(a * 2.1, 3.0)) * 0.7);
	float blot = vnoise(vec2(a * 0.9, p.y * 1.1) + 11.0);
	float g = (smoothstep(0.42, 0.85, s) * 0.42 + foot * 0.5 + smoothstep(0.5, 0.9, blot) * 0.25) * grime * (1.0 - up);
	return al * mix(vec3(1.0), vec3(0.34, 0.31, 0.26), clamp(g, 0.0, 0.85));
}
vec3 grey(vec3 c, float s) { return mix(vec3(dot(c, vec3(0.2126, 0.7152, 0.0722))), c, s); }
vec3 cube_light(vec3 n) {
	vec3 q = n * n;
	return q.x * (n.x > 0.0 ? cube[0] : cube[1]) + q.y * (n.y > 0.0 ? cube[2] : cube[3]) + q.z * (n.z > 0.0 ? cube[4] : cube[5]);
}
