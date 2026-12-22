shader_type canvas_item;
// P30-03: everything behind an open screen goes soft and a little warmer.
uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform float spread = 0.0042;

void fragment() {
	vec3 sum = vec3(0.0);
	float ratio = SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x;
	for (int ring = 1; ring <= 2; ring++) {
		for (int i = 0; i < 8; i++) {
			float a = 0.7854 * float(i) + 0.39 * float(ring);
			vec2 at = vec2(cos(a), sin(a) * ratio) * spread * float(ring);
			sum += textureLod(screen, SCREEN_UV + at, 1.9).rgb;
		}
	}
	vec3 c = sum / 16.0;
	COLOR = vec4(mix(c, c * vec3(1.0, 0.86, 0.72), 0.45) * 0.90, COLOR.a);
}
