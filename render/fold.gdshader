shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// The seam where one side of a room is sewn to the other. UV.y is 0 at the seam.
uniform vec3 tint : source_color = vec3(0.8, 0.5, 1.0);
uniform float on = 1.0;
uniform vec2 size = vec2(20.0, 2.0);
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
void fragment() {
	vec2 m = UV * size;
	float n = texture(noise, vec2(m.x * 0.19 + TIME * 0.02, m.y * 0.16 - TIME * 0.13)).r;
	float rays = pow(texture(noise, vec2(m.x * 0.42, TIME * 0.03)).r, 2.0) * 1.6;
	float fall = pow(1.0 - UV.y, 2.4);
	float line = exp(-m.y * 14.0) * 1.6;
	ALBEDO = tint * (fall * (0.10 + rays * n * 1.8) + line) * on;
}
