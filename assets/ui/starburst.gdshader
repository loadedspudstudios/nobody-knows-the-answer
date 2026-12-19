shader_type canvas_item;
// P6-07: comic starburst. Alternating rays around a centre, slowly turning, with a soft hot core.

uniform vec4 ray_a : source_color = vec4(1.0, 0.86, 0.3, 1.0);
uniform vec4 ray_b : source_color = vec4(0.98, 0.72, 0.2, 1.0);
uniform vec4 core : source_color = vec4(1.0, 0.97, 0.8, 1.0);
uniform vec2 centre = vec2(0.3, 0.5);
uniform float rays = 18.0;
uniform float spin = 0.08;
uniform float aspect = 1.78;

void fragment() {
	vec2 d = UV - centre;
	d.x *= aspect;
	float a = atan(d.y, d.x) + TIME * spin;
	float stripe = step(0.5, fract(a / TAU * rays));
	vec4 c = mix(ray_a, ray_b, stripe);
	float r = length(d);
	c = mix(core, c, smoothstep(0.08, 0.32, r));
	COLOR = c;
}
