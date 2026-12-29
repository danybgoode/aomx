shader_type canvas_item;
// Pixel art at any zoom: every art pixel keeps the same size and only its edge is softened,
// so 110% looks as even as 200%. Needs linear filtering on the node.
//
// It also moves the light from morning to night. The art says what each pixel is in its alpha
// (art/pixel/px.py, tag): 254 anything, 253-251 windows that light early, later or last, 250 bulbs, 249 neon, 248 a person.
// Everything else drawn on the board (marks, bars, labels) has no tag and keeps its own colour at any hour.
varying vec4 tint;
uniform vec3 sun = vec3(1.0);
uniform vec3 shade = vec3(0.0);
uniform float haze = 0.0;
uniform float dark = 0.0;   // 0 by day, 1 when it is night
uniform float power = 1.0;  // 0 in a blackout
uniform sampler2D lamps : filter_linear, repeat_disable;
uniform vec2 view_size = vec2(1.0);
uniform vec2 view_origin = vec2(0.0);
uniform float zoom = 1.0;
uniform vec2 board_origin = vec2(0.0);
uniform vec2 lamp_low = vec2(0.0);
uniform vec2 lamp_size = vec2(1.0);

void vertex() { tint = COLOR; }

void fragment() {
	vec2 at = UV / TEXTURE_PIXEL_SIZE;
	vec2 edge = floor(at + 0.5);
	vec2 soft = max(fwidth(at), vec2(0.0001));
	vec4 art = texture(TEXTURE, (edge + clamp((at - edge) / soft, -0.5, 0.5)) * TEXTURE_PIXEL_SIZE);
	float tag = floor(textureLod(TEXTURE, (floor(at) + 0.5) * TEXTURE_PIXEL_SIZE, 0.0).a * 255.0 + 0.5);
	if (tag < 247.5 || tag > 254.5) {
		COLOR = art * tint;
	} else {
		float light = dot(art.rgb, vec3(0.3, 0.59, 0.11));
		vec3 day = art.rgb * sun;
		day = mix(day, shade, haze * (1.0 - light));
		// Lamplight falls in four steps, on whole pixels of the board.
		vec2 spot = floor((SCREEN_UV * view_size - view_origin) / zoom);
		vec2 way = (spot - board_origin) / vec2(24.0, 12.0);
		vec2 tile = vec2(way.x + way.y, way.y - way.x) * 0.5 + 0.5;
		float lit = texture(lamps, (tile - lamp_low) / lamp_size).r;
		float grain = mod(spot.x + spot.y, 2.0) * 0.5;
		lit = min(floor(lit * 4.0 + 0.25 + grain) / 4.0, 1.0) * dark * power;
		if (tag < 248.5) {
			day = mix(day, art.rgb, 0.5 * dark);
		}
		vec3 color = mix(day, art.rgb * vec3(1.06, 0.93, 0.70), lit * 0.8);
		vec3 kept = tint.rgb;
		if (tag > 248.5 && tag < 253.5) {
			float on = 1.0;
			vec3 glow = art.rgb;
			if (tag > 250.5) {
				float turn = 253.0 - tag;
				on = smoothstep(0.25 + turn * 0.22, 0.38 + turn * 0.22, dark);
				glow = mix(vec3(0.86, 0.47, 0.20), vec3(1.0, 0.93, 0.66), smoothstep(0.12, 0.72, light));
			} else {
				on = smoothstep(0.2, 0.4, dark);
				glow = tag > 249.5 ? mix(art.rgb, vec3(1.0, 0.95, 0.72), 0.6) : art.rgb * 1.12;
			}
			on *= power;
			color = mix(color, glow, on);
			kept = mix(kept, vec3(1.0), 0.35 * on);
		}
		COLOR = vec4(color * kept, min(art.a * 255.0 / tag, 1.0) * tint.a);
	}
}
