// Gemeinsamer PSX-Kern: Vertex-Snapping, affine Texturverzerrung, Welt-Glitch.
global uniform vec2 psx_snap;
global uniform float psx_affine;
global uniform float glitch;

uniform sampler2D tex : source_color, filter_nearest, repeat_enable;
uniform vec4 tint : source_color = vec4(1.0);
uniform vec2 uv_scale = vec2(1.0);
uniform vec2 uv_scroll = vec2(0.0);
uniform float emission = 0.0;
uniform float glitch_local = 0.0;

varying vec3 uvw;

float hash31(vec3 p) {
	p = fract(p * 0.1031);
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}

void psx_vertex(inout vec3 vertex, inout vec2 uv, mat4 modelview, mat4 projection, mat4 model, out vec4 position, out vec3 o_uvw) {
	uv = uv * uv_scale + uv_scroll * TIME;
	float g = clamp(glitch + glitch_local, 0.0, 1.0);
	if (g > 0.001) {
		vec3 wp = (model * vec4(vertex, 1.0)).xyz;
		float t = floor(TIME * 9.0);
		float pick = hash31(floor(wp * 0.35) + t * 0.37);
		if (pick > 1.0 - g * 0.22) {
			vec3 d = vec3(hash31(wp + t), hash31(wp.zxy + t * 1.3), hash31(wp.yzx - t)) - 0.5;
			vertex += d * g * 1.6;
		}
	}
	vec4 clip = projection * (modelview * vec4(vertex, 1.0));
	float w = clip.w;
	vec2 grid = psx_snap * mix(1.0, 0.35, g * g);
	vec2 ndc = clip.xy / w;
	ndc = floor(ndc * grid + 0.5) / grid;
	clip.xy = ndc * w;
	float aw = max(abs(w), 0.0001);
	position = clip / aw;
	o_uvw = vec3(uv / aw, 1.0 / aw);
}

vec2 psx_uv(vec2 affine_uv) {
	vec2 persp = uvw.xy / uvw.z;
	return mix(persp, affine_uv, psx_affine);
}
