shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, fog_disabled, depth_draw_never;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform float power = 1.0;
void fragment() {
	float k = UV.y;      // 0 at the nozzle
	float n = texture(noise, vec2(UV.x * 2.0, k * 0.5 - TIME * 2.2)).r;
	float rim = pow(clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 1.5);
	float a = smoothstep(1.0, 0.1, k + (n - 0.5) * 0.5) * rim;
	vec3 c = mix(vec3(0.75, 0.92, 1.0) * 2.2, vec3(1.0, 0.45, 0.12) * 1.6, smoothstep(0.0, 0.55, k));
	ALBEDO = c * a * power;
}
