shader_type canvas_item;
// Pixel art at any zoom: every art pixel keeps the same size and only its edge is softened,
// so 110% looks as even as 200%. Needs linear filtering on the node.
varying vec4 tint;
void vertex() { tint = COLOR; }
void fragment() {
	vec2 at = UV / TEXTURE_PIXEL_SIZE;
	vec2 edge = floor(at + 0.5);
	vec2 soft = max(fwidth(at), vec2(0.0001));
	COLOR = texture(TEXTURE, (edge + clamp((at - edge) / soft, -0.5, 0.5)) * TEXTURE_PIXEL_SIZE) * tint;
}
