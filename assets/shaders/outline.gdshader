// P6-01 / P6-12: inverted-hull outline, used as a material_overlay so every surface of a mesh gets a thin
// dark rim: the hull is pushed out and only its back faces are drawn.
// P6-12: the hull follows CUSTOM0, a welded per-position direction that Toon.outline_mesh() bakes, so hard
// edges no longer split the hull into floating shells. CUSTOM1 is the rest normal: the direction is rotated
// by however far skinning turned the normal, so animated characters keep a tight line. Width is in screen
// pixels (at 1080p, whatever the resolution), capped in metres so far-off clutter gets lighter lines.
shader_type spatial;
render_mode unshaded, cull_front, depth_draw_opaque, shadows_disabled, fog_disabled, skip_vertex_transform;

uniform vec4 color : source_color = vec4(0.16, 0.12, 0.15, 1.0);
uniform float pixels = 1.6;
uniform float max_width = 0.012; // metres (thins lines past about 8 m)

void vertex() {
	vec3 dir = NORMAL;
	if (dot(CUSTOM0.xyz, CUSTOM0.xyz) > 0.0001) {
		dir = CUSTOM0.xyz;
		vec3 a = normalize(CUSTOM1.xyz);
		vec3 b = normalize(NORMAL);
		float c = dot(a, b);
		if (c < 0.9999 && c > -0.95) { // rotate dir by the rotation taking the rest normal to the skinned one
			vec3 w = cross(a, b);
			dir = dir * c + cross(w, dir) + w * (dot(w, dir) / (1.0 + c));
		}
	}
	vec3 view_pos = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 view_dir = normalize(MODELVIEW_NORMAL_MATRIX * dir) * length(dir);
	float depth = max(-view_pos.z, 0.05);
	// metres per 1080p pixel at this depth
	float mpp = 2.0 * depth / (abs(PROJECTION_MATRIX[1][1]) * 1080.0); // abs: some backends flip Y in the projection
	float w = min(pixels * mpp, max_width);
	VERTEX = view_pos + view_dir * w;
	NORMAL = normalize(MODELVIEW_NORMAL_MATRIX * NORMAL);
}

void fragment() {
	ALBEDO = color.rgb;
}
