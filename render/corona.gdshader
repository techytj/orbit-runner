shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Light around a body in space (always turned to the camera): the glow and rays of a star, or a ring of light flung outwards.
uniform vec3 tint : source_color = vec3(1.0, 0.7, 0.3);
uniform float edge = 0.4;       // where the body's rim is, 0 at the middle to 1 at the border
uniform float power = 1.0;
uniform float rays = 1.0;
uniform float wave = 0.0;       // 0 to 1: the ring's way out
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
void vertex() {
	vec3 size = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), 1.0);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * size.x, INV_VIEW_MATRIX[1] * size.y, INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	vec2 a = p / max(r, 0.001);
	float out_ = max(r - edge, 0.0) / (1.0 - edge);
	float n = texture(noise, a * 0.16 + vec2(TIME * 0.006, 0.0)).r * 0.6 + texture(noise, a * 0.41 - vec2(0.0, TIME * 0.011)).r * 0.4;
	float lick = texture(noise, a * 0.5 + p * 0.25 - a * TIME * 0.03).r;
	float body = exp(-out_ * 7.0) * 1.1 + exp(-out_ * 2.6) * 0.22;
	float ray = pow(smoothstep(0.35, 0.85, n), 2.0) * exp(-out_ * 3.2) * 1.5 * rays + smoothstep(0.45, 0.8, lick) * exp(-out_ * 11.0) * 1.6 * rays;
	float fade = smoothstep(1.0, 0.7, r);
	vec3 c = (mix(tint, vec3(1.0), exp(-out_ * 9.0) * 0.6)) * (body + ray) * fade * power;
	float rr = mix(edge * 0.6, 0.97, wave);
	float ring = exp(-pow((r - rr) / 0.012, 2.0)) * 1.6 + smoothstep(rr - 0.30, rr, r) * step(r, rr) * 0.30 * (0.4 + n);
	c += mix(tint, vec3(1.0), 0.45) * ring * step(0.001, wave) * pow(1.0 - wave, 1.3) * 2.2 * smoothstep(1.0, 0.93, r);
	ALBEDO = c;
}
