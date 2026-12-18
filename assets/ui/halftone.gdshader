shader_type canvas_item;
// P2-09: comic-book halftone for the mugshot reveal. Posterizes the render and lays a rotated dot screen
// over the shadows. Applied to a TextureRect that shows a SubViewport.

uniform float dot_size = 7.0;
uniform float levels = 4.0;
uniform float strength = 0.65;

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	vec3 post = floor(c.rgb * levels + 0.5) / levels;
	float lum = dot(c.rgb, vec3(0.299, 0.587, 0.114));
	vec2 r = mat2(vec2(0.7071, -0.7071), vec2(0.7071, 0.7071)) * FRAGCOORD.xy;
	vec2 cell = fract(r / dot_size) - 0.5;
	float radius = (1.0 - lum) * 0.62;
	float dot_mask = 1.0 - smoothstep(radius - 0.06, radius + 0.06, length(cell));
	COLOR = vec4(mix(post, post * 0.45, dot_mask * strength), c.a);
}
