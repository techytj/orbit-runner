shader_type spatial;
render_mode cull_disabled;
// Measuring-tape surface for the grey test course: a line every metre, brighter every five.
uniform vec3 base : source_color = vec3(0.30, 0.33, 0.40);
uniform vec3 line : source_color = vec3(0.55, 0.80, 1.0);
float grid(vec2 p, float w) {
	vec2 d = fwidth(p);
	vec2 g = abs(fract(p - 0.5) - 0.5);
	vec2 l = 1.0 - smoothstep(vec2(w) , vec2(w) + d * 1.2, g);
	return max(l.x, l.y) * clamp(1.0 - max(d.x, d.y) * 2.0, 0.0, 1.0);
}
void fragment() {
	float a = grid(UV, 0.012);
	float b = grid(UV / 5.0, 0.007);
	ALBEDO = mix(base * COLOR.rgb, line, a * 0.12);
	EMISSION = line * b * 0.35 * COLOR.a;
	ROUGHNESS = 0.62;
	METALLIC = 0.0;
}
