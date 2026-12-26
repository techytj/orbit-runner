shader_type canvas_item;
// Ten small stars that light one after another while a place is made ready. Each is simply off or on: the machine is
// too busy just then to draw anything that glides without a stutter.
uniform float lit = 0.0;
uniform float next = 0.0;
uniform vec3 tint : source_color = vec3(0.42, 0.66, 1.0);
uniform vec2 size = vec2(560.0, 56.0);
void fragment() {
	float n = 10.0, i = floor(UV.x * n);
	vec2 p = (vec2(fract(UV.x * n), UV.y) - 0.5) * vec2(size.x / n, size.y);
	float on = step(i + 0.5, lit);
	float soon = next * step(lit, i + 0.5) * step(i, lit + 0.5);
	float newest = on * step(lit, i + 1.5);
	float r = mix(8.0, mix(12.0, 16.0, newest), on);
	vec2 q = abs(p) / r;
	float d = pow(pow(q.x, 0.55) + pow(q.y, 0.55), 1.0 / 0.55);
	float body = 1.0 - smoothstep(0.86, 1.10, d);
	float glow = on * exp(-dot(p, p) / (90.0 + 110.0 * newest));
	COLOR.rgb = mix(tint * (0.55 + 0.45 * soon), mix(tint, vec3(1.0, 0.90, 0.62), 0.75), on) + vec3(0.25) * body * on;
	COLOR.a *= clamp(body * mix(0.40, 1.0, max(on, soon)) + glow * 0.45, 0.0, 1.0);
}
