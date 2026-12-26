shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled;
// The tail of the Comet Fist: UV.x from the fist to its tip.
uniform vec3 tint : source_color = vec3(0.45, 0.75, 1.0);
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform float power = 1.0;
void fragment() {
	float n = texture(noise, vec2(UV.x * 0.9 - TIME * 2.6, UV.y * 0.7)).r;
	float v = abs(UV.y - 0.5) * 2.0 / mix(1.0, 0.25, UV.x);
	float body = pow(clamp(1.0 - v - (n - 0.5) * 0.7, 0.0, 1.0), 1.6);
	float fade = pow(1.0 - UV.x, 1.3);
	ALBEDO = mix(tint, vec3(1.0, 0.95, 0.85), body * fade) * body * fade * 2.4 * power;
}
