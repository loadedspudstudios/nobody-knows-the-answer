shader_type canvas_item;
// P18-03: a cheap office photocopy: black and white, dots for the greys, a few streaks from the dirty glass.

uniform float dot_px = 5.0;

void fragment() {
	float g = dot(texture(TEXTURE, UV).rgb, vec3(0.3, 0.59, 0.11));
	g = clamp((g - 0.12) * 1.25, 0.0, 1.0);
	vec2 px = UV / TEXTURE_PIXEL_SIZE;
	vec2 r = mat2(vec2(0.707, 0.707), vec2(-0.707, 0.707)) * px / dot_px;
	float d = length(fract(r) - 0.5);
	float ink = smoothstep(0.08, -0.08, d - sqrt(1.0 - g) * 0.72);
	ink = g > 0.93 ? 0.0 : ink;
	float streak = step(0.985, fract(sin(floor(px.x / 2.0) * 12.9898) * 43758.5453)) * 0.25;
	COLOR = vec4(vec3(1.0 - max(ink * 0.9, streak)), 1.0);
}
