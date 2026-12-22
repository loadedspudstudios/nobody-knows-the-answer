shader_type canvas_item;
// P31-07: comic speed lines. Thin wedges of ink and white rushing out from a calm middle.

uniform vec4 ray_a : source_color = vec4(1.0, 0.86, 0.3, 1.0);
uniform vec4 ray_b : source_color = vec4(0.98, 0.72, 0.2, 1.0);
uniform vec4 core : source_color = vec4(1.0, 0.97, 0.8, 1.0);
uniform vec2 centre = vec2(0.3, 0.5);
uniform float aspect = 1.78;

float hash(float n) {
	return fract(sin(n * 91.7) * 4375.5);
}

void fragment() {
	vec2 d = UV - centre;
	d.x *= aspect;
	float r = length(d);
	float a = (atan(d.y, d.x) + PI) / TAU;
	vec4 c = mix(core, ray_a, smoothstep(0.15, 0.9, r));
	float beat = floor(TIME * 9.0);  // redrawn a few times a second, like a flip book
	for (int k = 0; k < 2; k++) {
		float n = k == 0 ? 74.0 : 46.0;
		float id = floor(a * n);
		float h = hash(id + beat * 7.0 + float(k) * 31.0);
		float from = 0.34 + 0.34 * h;
		float wide = 0.30 * smoothstep(from, from + 0.7, r);
		float line = step(abs(fract(a * n) - 0.5), wide) * step(0.35, hash(id * 1.7 + beat));
		c = mix(c, k == 0 ? vec4(1.0) : mix(ray_b, vec4(0.16, 0.13, 0.13, 1.0), 0.75), line);
	}
	COLOR = c;
}
