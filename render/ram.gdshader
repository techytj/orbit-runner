shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// The bow wave in front of a charging ride.
uniform float power = 0.0;
void fragment() {
	float edge = pow(1.0 - abs(dot(NORMAL, VIEW)), 2.2);
	float streak = 0.55 + 0.45 * sin(UV.x * 90.0 + sin(UV.y * 11.0 - TIME * 30.0) * 2.0);
	float front = smoothstep(0.62, 0.0, UV.y);
	ALBEDO = mix(vec3(0.25, 0.55, 1.0), vec3(0.85, 0.95, 1.0), edge);
	ALPHA = edge * streak * front * power * 0.9;
}
