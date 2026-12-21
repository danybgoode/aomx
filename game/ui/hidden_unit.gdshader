shader_type canvas_item;
varying vec4 tint;
void vertex() { tint = COLOR; }
void fragment() {
	float inside = texture(TEXTURE, UV).a;
	float near = 0.0;
	vec2 reach = fwidth(UV) * 2.0;
	for (int x = -1; x <= 1; x++) {
		for (int y = -1; y <= 1; y++) {
			near = max(near, texture(TEXTURE, UV + vec2(float(x), float(y)) * reach).a);
		}
	}
	float edge = step(0.3, near) * (1.0 - step(0.3, inside));
	COLOR = vec4(tint.rgb, tint.a * max(edge, step(0.3, inside) * 0.22));
}
