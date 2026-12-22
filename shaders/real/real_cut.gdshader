shader_type spatial;
render_mode blend_mix, cull_disabled, diffuse_burley, specular_schlick_ggx;
#include "common.gdshaderinc"
uniform float cut = 0.45;

void vertex() {
	VERTEX = world_glitch(VERTEX, MODEL_MATRIX);
	if (sink.z > 0.0) { vec4 q = MODEL_MATRIX * vec4(VERTEX, 1.0); if (q.x < sink.x) { q.y = min(q.y, sink.y); VERTEX = (inverse(MODEL_MATRIX) * q).xyz; } }
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vc = COLOR;
	UV *= uv_scale;
}

void fragment() {
	vec4 c = texture(tex, UV);
	if (c.a < cut) { discard; }
	vec3 al = grey(c.rgb, sat) * tint;
	al *= mix(vec3(1.0), vc.rgb, vcol);
	vec3 a = texture(arm, UV).rgb;
	vec3 nm = texture(nrm, UV).xyz * 2.0 - 1.0; nm.xy *= nor; nm.z = sqrt(clamp(1.0 - dot(nm.xy, nm.xy), 0.05, 1.0));
	vec3 n = NORMAL;
	if (!FRONT_FACING) { n = -n; }
	float r = clamp(a.g * rough, 0.04, 1.0);
	if (macro > 0.0) {
		vec2 q = wpos.xz + wpos.y * vec2(0.71, 0.57);
		float m = vnoise(q * 0.31) * 0.6 + vnoise(q * 1.13) * 0.4;
		al *= mix(1.0, 0.62 + m * 0.76, macro); al *= mix(vec3(1.0), patchy, smoothstep(0.35, 0.65, vnoise(q * 0.55 + 21.0) * 0.6 + vnoise(q * 2.7) * 0.4)); r = clamp(r + (m - 0.5) * 0.18 * macro, 0.04, 1.0);
	}
	if (grime > 0.0) { al = dirt(al, wpos, (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz); }
	float shine = 1.0;
	if (wet > 0.0) {
		float w = vnoise(wpos.xz * 0.23) * 0.65 + vnoise(wpos.xz * 0.9 + 7.0) * 0.35;
		float hgt = dot(c.rgb, vec3(0.333));
		float damp = smoothstep(0.42, 0.62, w) * wet, pud = smoothstep(0.605, 0.7, w + (0.35 - hgt) * 0.12) * step(0.01, wet);
		al *= 1.0 - damp * 0.45; r = mix(r, 0.35, damp * 0.6); al = mix(al, al * 0.35, pud); r = mix(r, 0.05, pud); nm = mix(nm, vec3((vnoise(wpos.xz * 7.0) - 0.5) * 0.05, (vnoise(wpos.xz * 7.0 + 31.0) - 0.5) * 0.05, 1.0), pud); shine = 1.0 - pud * 0.45;
	}
	n = relief(n, VERTEX, UV, nm);
	NORMAL = n;
	ALBEDO = al; ROUGHNESS = r; METALLIC = metal * a.b; SPECULAR = spec * shine;
	EMISSION = al * emission;
	float ao = mix(1.0, a.r, 0.8);
	if (lit == 1) {
		vec3 l = texture(lm, UV2).rgb; l = l * l * lm_range;
		vec3 x = texture(lx, UV2).rgb; x *= x; l += x.r * live_a + x.g * live_b + x.b * live_c;
		// Relief auch im gebackenen Licht: Unterschied zwischen Flaechen- und Relief-Normale leicht einrechnen
		IRRADIANCE = vec4(l * ao * clamp(1.0 + (nm.y * 0.35 + nm.x * 0.2), 0.45, 1.6), 1.0);
		float oc = clamp(dot(l, vec3(0.5)), 0.04, 1.0); SPECULAR *= oc; METALLIC *= mix(0.2, 1.0, oc);
	} else if (lit == 2) {
		vec3 l = vc.rgb * vc.rgb * lm_range + UV2.x * UV2.x * live_a + UV2.y * UV2.y * live_b + vc.a * vc.a * live_c; IRRADIANCE = vec4(l * ao * clamp(1.0 + nm.y * 0.3 + nm.x * 0.2, 0.5, 1.5), 1.0);
		float oc = clamp(dot(l, vec3(0.5)), 0.04, 1.0); SPECULAR *= oc; METALLIC *= mix(0.2, 1.0, oc);
	} else if (lit == 3) {
		vec3 l = cube_light(normalize((INV_VIEW_MATRIX * vec4(n, 0.0)).xyz)); IRRADIANCE = vec4(l * ao, 1.0);
		float oc = clamp(dot(l, vec3(0.6)), 0.04, 1.0); SPECULAR *= oc; METALLIC *= mix(0.2, 1.0, oc);
	}
}
