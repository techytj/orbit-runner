shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
// The wall of light that hunts you.
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
void fragment() {
	float a = texture(noise, UV * vec2(1.4, 2.2) + vec2(TIME * 0.20, TIME * 0.42)).r;
	float b = texture(noise, UV * vec2(3.0, 4.0) - vec2(TIME * 0.55, TIME * 0.28)).r;
	float lead = smoothstep(0.35, 1.0, UV.x + (a - 0.5) * 0.45);
	float fire = pow(clamp(a * 0.9 + b * 0.75 - 0.30 + lead * 0.35, 0.0, 1.0), 2.2);
	float fade = smoothstep(0.0, 0.25, UV.x) * smoothstep(1.0, 0.94, UV.x + (b - 0.5) * 0.10) * smoothstep(0.0, 0.10, UV.y) * smoothstep(1.0, 0.9, UV.y);
	ALBEDO = mix(vec3(0.85, 0.08, 0.18), vec3(1.0, 0.72, 0.40), fire) * (0.5 + fire * 2.4);
	ALPHA = clamp(fire * 1.4 + lead * 0.25, 0.0, 1.0) * fade;
}
