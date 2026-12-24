shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
// The wall of light that hunts you: rolling fire, dark smoke behind, soft where it meets the ground.
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
void fragment() {
	float a = texture(noise, UV * vec2(1.2, 2.6) + vec2(TIME * -0.16, TIME * 0.34)).r;
	float b = texture(noise, UV * vec2(2.8, 5.0) + vec2(TIME * -0.42, TIME * 0.62)).r;
	float edge = UV.x + (a - 0.5) * 0.34 + (b - 0.5) * 0.12;      // ragged leading edge
	float body = smoothstep(0.0, 0.30, UV.x) * smoothstep(0.93, 0.80, edge);
	float heat = smoothstep(0.42, 0.90, edge) * (0.45 + b * 0.9);
	vec3 smoke = mix(vec3(0.05, 0.012, 0.03), vec3(0.34, 0.03, 0.05), a);
	vec3 fire = mix(vec3(0.95, 0.10, 0.03), vec3(1.0, 0.62, 0.18), smoothstep(0.45, 1.0, heat));
	ALBEDO = mix(smoke, fire * 1.5, smoothstep(0.12, 0.65, heat));
	float z = texture(depth_tex, SCREEN_UV).r;
	vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, z, 1.0);
	float soft = clamp((VERTEX.z - v.z / v.w) / 2.5, 0.0, 1.0);
	ALPHA = body * soft * clamp(0.45 + a * 0.5 + heat * 0.4, 0.0, 1.0) * smoothstep(0.0, 0.08, UV.y) * smoothstep(1.0, 0.8, UV.y);
}
