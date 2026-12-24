shader_type spatial;
render_mode cull_disabled, depth_draw_never, shadows_disabled;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
void fragment() {
	float a = texture(noise, vec2(UV.x * 0.7, UV.y * 0.55 - TIME * 0.33)).r;
	float b = texture(noise, vec2(UV.x * 1.9 + 0.3, UV.y * 1.1 - TIME * 0.60)).r;
	float side = smoothstep(0.0, 0.22, UV.x) * smoothstep(1.0, 0.78, UV.x);
	ALBEDO = vec3(0.75, 0.88, 1.0);
	EMISSION = vec3(0.35, 0.55, 0.75) * 0.35;
	ALPHA = side * smoothstep(0.32, 0.68, a * 0.6 + b * 0.5) * (1.0 - UV.y * UV.y) * 0.9;
	ROUGHNESS = 0.3;
}
