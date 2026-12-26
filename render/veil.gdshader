shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// A moon veil: threads of light hanging across the way. It brightens as stones are lit, then parts.
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform vec3 cold : source_color = vec3(0.42, 0.62, 1.0);
uniform vec3 warm : source_color = vec3(0.80, 0.70, 1.0);
uniform float lit = 0.0;       // 0 to 1, how many stones are lit
uniform float open = 0.0;      // 0 shut, 1 gone
void fragment() {
	float x = UV.x * 2.0 - 1.0;
	float up = 1.0 - UV.y;
	float sway = (texture(noise, vec2(up * 0.7 - TIME * 0.03, 0.2)).r - 0.5) * 0.5;
	float thread = texture(noise, vec2((x + sway) * 1.9, up * 0.35 + TIME * 0.05)).r;
	float fine = texture(noise, vec2((x + sway * 0.6) * 6.0, up * 0.8 - TIME * 0.12)).r;
	float part = smoothstep(open * 1.25 - 0.22, open * 1.25, abs(x) + (fine - 0.5) * 0.25 * step(0.001, open) + step(open, 0.001));
	float body = smoothstep(0.34, 0.82, thread * 0.6 + fine * 0.5);
	float edge = smoothstep(1.0, 0.55, abs(x));
	float foot = exp(-up * 9.0);
	float tall = smoothstep(1.0, 0.35, up);
	vec3 c = mix(cold, warm, fine);
	ALBEDO = c * (0.05 + body * (0.42 + lit * 0.5) + foot * 0.6) * edge * tall * part * (1.0 - smoothstep(0.7, 1.0, open));
}
