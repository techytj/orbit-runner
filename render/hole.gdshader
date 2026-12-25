shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// The Event Horizon, near enough to touch: light bent over a dark middle, and a burning disc across it.
uniform vec3 warm : source_color = vec3(1.0, 0.72, 0.42);
uniform vec3 cold : source_color = vec3(0.55, 0.35, 1.0);
uniform float shut = 0.0;       // 0 open, 1 fallen in on itself
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
void vertex() {
	vec3 size = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), 1.0);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * size.x, INV_VIEW_MATRIX[1] * size.y, INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}
float swirl(float r, float a, float turn, float fine) {      // streaks that run round, quicker nearer in, without a seam
	float t = turn / (0.25 + r);
	vec2 u = vec2(cos(a + t), sin(a + t));
	return texture(noise, u * 0.30 * fine + vec2(r * 1.9 * fine, r)).r * 0.6 + texture(noise, u * 0.75 * fine - vec2(r * 3.7, 0.0)).r * 0.4;
}
void fragment() {
	vec2 p = (UV * 2.0 - 1.0) * vec2(1.0, -1.0) * 2.7;
	p = mat2(vec2(0.966, 0.259), vec2(-0.259, 0.966)) * p;
	float r = length(p), a = atan(p.y, p.x), rs = mix(0.44, 0.02, shut);
	float turn = TIME * (0.20 + shut * 1.2);
	float dark = smoothstep(rs, rs - 0.015, r);
	float side = 1.0 + 0.65 * p.x / max(r, 0.01);
	vec3 c = vec3(0.0);
	float back = swirl(r * 1.4, a, turn, 1.0);
	c += mix(cold, warm, exp(-(r - rs) * 3.5)) * exp(-pow((r - rs - 0.17) / 0.10, 2.0)) * (0.10 + pow(back, 2.0) * 3.4) * side;
	c += mix(warm, vec3(1.0), 0.6) * exp(-pow((r - rs - 0.018) / 0.009, 2.0)) * 2.4 * side;
	c += cold * exp(-max(r - rs, 0.0) * 2.6) * 0.16;
	c *= 1.0 - dark;
	vec2 q = vec2(p.x, p.y / 0.17);
	float dr = length(q), da = atan(q.y, q.x);
	float size = mix(1.0, 0.25, shut);
	float disk = smoothstep(0.50, 0.70, dr / size) * smoothstep(2.6, 1.2, dr / size);
	float front = p.y < 0.0 ? 1.0 : 1.0 - smoothstep(rs + 0.05, rs - 0.02, r);
	float s1 = swirl(dr * 1.3, da, turn * 1.6, 1.0), s2 = swirl(dr * 2.7, da, turn * 1.9, 1.6);
	vec3 hot = mix(cold, mix(warm, vec3(1.0, 0.95, 0.86), smoothstep(1.0, 0.6, dr)), smoothstep(2.1, 0.75, dr));
	vec3 dc = hot * (0.10 + pow(s1 * 0.6 + s2 * 0.55, 3.0) * 6.0) * (1.0 + 0.7 * p.x / max(dr, 0.01)) * smoothstep(2.7, 0.7, dr);
	float cover = disk * front;
	float vig = smoothstep(2.7, 2.1, r);
	ALBEDO = (mix(c, dc, cover * 0.94)) * vig * (1.0 + shut * 3.0);
	ALPHA = clamp(dark + cover * 0.6, 0.0, 1.0) * vig;
}
