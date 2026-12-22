// P29-06: the item highlight. A thin pale line just outside the dark outline of whatever you can use, plus a
// wider, faint copy of it (soft_alpha < 1) that reads as a glow. Same welded hull as outline.gdshader: the mesh
// needs Toon.outline_mesh() first. Width is in 1080p pixels, so it is equally small up close and across a room.
shader_type spatial;
render_mode unshaded, cull_front, depth_draw_opaque, shadows_disabled, fog_disabled, skip_vertex_transform;

uniform vec4 color : source_color = vec4(0.74, 0.95, 1.0, 1.0);
uniform float pixels = 4.0;
uniform float max_width = 0.03; // metres
uniform float pulse = 0.12; // how much the brightness breathes
uniform float pulse_speed = 3.2;

void vertex() {
	vec3 dir = NORMAL;
	if (dot(CUSTOM0.xyz, CUSTOM0.xyz) > 0.0001) {
		dir = CUSTOM0.xyz;
		vec3 a = normalize(CUSTOM1.xyz);
		vec3 b = normalize(NORMAL);
		float c = dot(a, b);
		if (c < 0.9999 && c > -0.95) {
			vec3 w = cross(a, b);
			dir = dir * c + cross(w, dir) + w * (dot(w, dir) / (1.0 + c));
		}
	}
	vec3 view_pos = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 view_dir = normalize(MODELVIEW_NORMAL_MATRIX * dir) * length(dir);
	float depth = max(-view_pos.z, 0.05);
	float mpp = 2.0 * depth / (abs(PROJECTION_MATRIX[1][1]) * 1080.0);
	VERTEX = view_pos + view_dir * min(pixels * mpp, max_width);
	NORMAL = normalize(MODELVIEW_NORMAL_MATRIX * NORMAL);
}

void fragment() {
	ALBEDO = color.rgb * (1.0 + pulse * sin(TIME * pulse_speed));
	ALPHA = color.a;
}
