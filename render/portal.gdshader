shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec3 a : source_color = vec3(0.4, 0.6, 1.0);
uniform vec3 b : source_color = vec3(1.0, 0.7, 0.4);
uniform float open = 1.0;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float t = atan(p.y, p.x) / TAU;
	float swirl = texture(noise, vec2(t * 2.0 + r * 0.6 - TIME * 0.05, r * 0.7 - TIME * 0.16)).r;
	float fine = texture(noise, vec2(t * 5.0 - r * 1.1 + TIME * 0.08, r * 1.6 - TIME * 0.30)).r;
	float v = smoothstep(0.30, 0.80, swirl * 0.65 + fine * 0.45);
	vec3 col = mix(a * a * 0.10, mix(a, b, fine * fine * 0.55) * 0.55, v) + b * pow(r, 7.0) * 0.5 + b * exp(-r * r * 26.0) * 0.7;
	ALBEDO = mix(vec3(0.02, 0.025, 0.05) + v * 0.03, col * (0.8 + v * 0.7), open);
	ALPHA = smoothstep(1.0, 0.97, r) * mix(0.75, 0.94, open);
}
