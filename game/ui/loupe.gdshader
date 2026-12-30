shader_type canvas_item;
// A round glass over the street: what the finger hides, twice as big.
uniform sampler2D street : hint_screen_texture, repeat_disable, filter_nearest;
uniform vec2 view = vec2(390.0, 844.0);
uniform vec2 to_finger = vec2(0.0);
uniform vec2 side = vec2(116.0);
uniform float power = 2.0;

void fragment() {
	vec2 from_middle = UV - vec2(0.5);
	float far = length(from_middle);
	vec2 step_px = to_finger + from_middle * side * (1.0 / power - 1.0);
	COLOR = vec4(texture(street, SCREEN_UV + step_px / view).rgb, 1.0);
	if (far > 0.46) {
		COLOR.rgb = vec3(1.0, 0.95, 0.86);
	}
	if (far > 0.5) {
		COLOR.a = 0.0;
	}
}
