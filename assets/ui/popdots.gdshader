shader_type canvas_item;
// P31-07: pop-art dots. Big near the edges, gone behind the agent, drifting slowly upwards.

uniform vec4 ray_a : source_color = vec4(1.0, 0.86, 0.3, 1.0);
uniform vec4 ray_b : source_color = vec4(0.98, 0.72, 0.2, 1.0);
uniform vec4 core : source_color = vec4(1.0, 0.97, 0.8, 1.0);
uniform vec2 centre = vec2(0.3, 0.5);
uniform float aspect = 1.78;

void fragment() {
	vec2 p = UV;
	p.x *= aspect;
	vec2 mid = vec2(centre.x * aspect, centre.y);
	vec2 q = mat2(vec2(0.7071, 0.7071), vec2(-0.7071, 0.7071)) * (p + vec2(0.0, TIME * 0.02)) * 15.0;
	float r = length(p - mid);
	float size = mix(0.06, 0.52, smoothstep(0.12, 0.95, r));
	float d = length(fract(q) - 0.5);
	float soft = fwidth(d) + 0.0001;
	COLOR = mix(core, mix(ray_b, vec4(0.80, 0.16, 0.20, 1.0), 0.35), 1.0 - smoothstep(size - soft, size + soft, d));
}
