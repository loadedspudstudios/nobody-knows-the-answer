// P6-01: inverted-hull outline. Used as a material_overlay, so every surface of a mesh gets a
// dark rim: the hull is pushed out along the normals and only its back faces are drawn.
shader_type spatial;
render_mode unshaded, cull_front, depth_draw_opaque, shadows_disabled, fog_disabled;

uniform vec4 color : source_color = vec4(0.13, 0.10, 0.12, 1.0);
uniform float width = 0.012; // metres, kept constant whatever the node's scale

void vertex() {
	float s = max(length(MODEL_MATRIX[0].xyz), 0.0001);
	VERTEX += normalize(NORMAL) * width / s;
}

void fragment() {
	ALBEDO = color.rgb;
}
