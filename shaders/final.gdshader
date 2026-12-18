shader_type canvas_item;
// Letzte Stufe in Bildschirmaufloesung: scharfes Pixel-Upscaling, feines Korn, runde Ecken.
uniform sampler2D src : filter_linear;
uniform vec2 res = vec2(480.0, 270.0);
uniform float grain = 0.035;
uniform float scan = 0.06;
void fragment() {
	vec2 p = UV * res;
	vec2 f = fract(p);
	vec2 fw = max(fwidth(p), vec2(0.0001));
	vec2 s = clamp((f - 0.5) / fw + 0.5, 0.0, 1.0);
	vec2 uv = (floor(p) + s) / res;
	vec3 c = texture(src, uv).rgb;
	float n = fract(sin(dot(FRAGCOORD.xy + floor(TIME * 30.0) * 17.0, vec2(12.9898, 78.233))) * 43758.5453) - 0.5;
	c += n * grain;
	c *= 1.0 - scan * (0.5 + 0.5 * sin(p.y * 6.28318));
	COLOR = vec4(c, 1.0);
}
