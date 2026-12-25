shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// What streams from a comet: UV.y runs from its head to nothing.
uniform vec3 tint : source_color = vec3(0.4, 0.85, 1.0);
uniform float power = 1.0;
uniform float fast = 1.0;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
void fragment() {
	float face = pow(abs(dot(NORMAL, VIEW)), 1.6);
	float s = texture(noise, vec2(UV.x * 2.0, UV.y * 0.55 - TIME * 0.22 * fast)).r;
	float t = texture(noise, vec2(UV.x * 5.0 + 0.3, UV.y * 0.30 - TIME * 0.40 * fast)).r;
	float streak = smoothstep(0.25, 0.85, s * 0.6 + t * 0.5);
	float fall = pow(1.0 - UV.y, 1.8) * smoothstep(0.0, 0.03, UV.y);
	ALBEDO = mix(tint, vec3(1.0), pow(1.0 - UV.y, 7.0) * 0.8) * face * fall * (0.18 + streak * 1.3) * power;
}
