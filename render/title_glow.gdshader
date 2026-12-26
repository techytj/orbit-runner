shader_type canvas_item;
render_mode blend_add, unshaded;
// Behind and over the name on the title screen: rays turning slowly round the planet, a breath of colour, glints that
// catch on the letters, and now and then a shooting star.
uniform vec2 size = vec2(1920.0, 1080.0);
uniform vec2 orb = vec2(400.0, 230.0);
uniform vec4 box = vec4(210.0, 74.0, 1500.0, 325.0);
uniform float now = 0.0;
float hash(float n) { n = fract(n * 0.1031); n *= n + 33.33; n *= n + n; return fract(n); }
float n1(float x) { float i = floor(x), f = fract(x); f = f * f * (3.0 - 2.0 * f); return mix(hash(i), hash(i + 1.0), f); }
float star(vec2 d, float r) {
	d = abs(d) / r;
	float cross_ = exp(-d.x * 14.0) * exp(-d.y * 1.6) + exp(-d.y * 14.0) * exp(-d.x * 1.6);
	return cross_ + exp(-dot(d, d) * 9.0);
}
void fragment() {
	vec2 p = UV * size;
	vec2 d = p - orb;
	float a = atan(d.y, d.x), l = length(d) / size.y;
	float turn = (a + PI) / TAU;
	float rays = 0.45 * n1(turn * 17.0 + now * 0.20) + 0.35 * n1(turn * 29.0 - now * 0.15 + 90.0) + 0.20 * n1(turn * 53.0 + now * 0.10 + 40.0);
	rays = smoothstep(0.34, 1.0, rays);
	rays *= smoothstep(0.0, 0.02, turn) * smoothstep(1.0, 0.98, turn) * exp(-l * 1.35) * smoothstep(0.05, 0.16, l);
	vec3 col = mix(vec3(0.25, 0.60, 1.0), vec3(0.62, 0.30, 1.0), smoothstep(0.2, 1.3, l)) * rays * 0.95;
	vec2 m = (p - box.xy - box.zw * vec2(0.5, 0.48)) / (box.zw * vec2(0.62, 0.95));
	col += mix(vec3(0.10, 0.34, 0.95), vec3(0.55, 0.16, 0.85), UV.x) * exp(-dot(m, m) * 2.4) * (0.34 + 0.06 * sin(now * 0.9));
	for (int i = 0; i < 9; i++) {                       // glints on the letters, each in its own time
		float k = float(i), t = now * 0.42 + hash(k) * 7.0, c = floor(t), f = fract(t);
		vec2 q = box.xy + box.zw * vec2(0.16 + 0.80 * hash(c * 3.1 + k), 0.29 + 0.36 * hash(c * 5.7 + k + 40.0));
		float b = pow(sin(f * PI), 6.0);
		col += vec3(1.0, 0.95, 0.80) * star(p - q, 26.0 * b + 1.0) * b * 1.1;
	}
	for (int i = 0; i < 3; i++) {                       // shooting stars
		float k = float(i), t = now / (4.3 + k * 1.9) + hash(k + 9.0), c = floor(t), f = fract(t) * (4.3 + k * 1.9) / 1.1;
		if (f > 1.0) continue;
		vec2 from = size * vec2(0.15 + 0.95 * hash(c * 2.3 + k), 0.02 + 0.40 * hash(c * 4.1 + k));
		vec2 dir = normalize(vec2(-1.0, 0.42)); vec2 e = p - (from + dir * f * size.x * 0.42);
		float along = dot(e, -dir), side = abs(dot(e, vec2(-dir.y, dir.x)));
		float tail = step(0.0, along) * exp(-along / 90.0) * exp(-side * side / (1.0 + 3.0 * exp(-along / 40.0)));
		col += vec3(0.75, 0.90, 1.0) * (tail + exp(-dot(e, e) / 14.0)) * sin(f * PI) * 1.3;
	}
	COLOR = vec4(col, COLOR.a);
}
