shader_type spatial;
// P31-06: a shaft of coloured light in the air. Strong at the lamp, gone at the far end, soft at the sides.
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec3 tint : source_color = vec3(1.0);
uniform float strength = 0.34;

void fragment() {
	float along = clamp(UV.y * 2.0, 0.0, 1.0);
	float side = pow(abs(dot(normalize(NORMAL), normalize(VIEW))), 1.6);
	ALBEDO = tint;
	ALPHA = strength * (1.0 - along) * (1.0 - along * 0.4) * side;
}
