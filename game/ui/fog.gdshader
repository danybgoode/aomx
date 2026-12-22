shader_type canvas_item;
// One fog pixel per tile, smoothed on the GPU (cubic B-spline in four bilinear reads) so edges are soft.
void fragment() {
	vec2 cells = 1.0 / TEXTURE_PIXEL_SIZE;
	vec2 at = UV * cells - 0.5;
	vec2 f = fract(at);
	at -= f;
	vec2 w0 = (1.0 - f) * (1.0 - f) * (1.0 - f) / 6.0;
	vec2 w1 = (4.0 - 6.0 * f * f + 3.0 * f * f * f) / 6.0;
	vec2 w3 = f * f * f / 6.0;
	vec2 w2 = 1.0 - w0 - w1 - w3;
	vec2 near = w0 + w1;
	vec2 far = w2 + w3;
	vec2 a = (at - 0.5 + w1 / near) * TEXTURE_PIXEL_SIZE;
	vec2 b = (at + 1.5 + w3 / far) * TEXTURE_PIXEL_SIZE;
	COLOR = (texture(TEXTURE, a) * near.x + texture(TEXTURE, vec2(b.x, a.y)) * far.x) * near.y
		+ (texture(TEXTURE, vec2(a.x, b.y)) * near.x + texture(TEXTURE, b) * far.x) * far.y;
}
