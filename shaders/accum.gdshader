shader_type canvas_item;
render_mode blend_mix;
// Sensor-Nachzieher: neues Bild wird mit Alpha < 1 auf den alten Puffer gelegt.
uniform sampler2D src : filter_nearest;
uniform float blend = 1.0;
void fragment() {
	COLOR = vec4(texture(src, UV).rgb, blend);
}
