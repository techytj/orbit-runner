shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, depth_test_disabled, shadows_disabled, fog_disabled;
// One card, three jobs: 0 a star bursting, 1 a ring of light, 2 a pillar.
uniform int kind = 0;
uniform vec3 tint : source_color = vec3(0.6, 0.8, 1.0);
uniform float t = 0.0;      // 0 to 1 through its life
uniform float seed = 0.0;
void vertex() {
	if (kind != 2) {
		MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
		MODELVIEW_MATRIX = MODELVIEW_MATRIX * mat4(vec4(length(MODEL_MATRIX[0].xyz), 0, 0, 0), vec4(0, length(MODEL_MATRIX[1].xyz), 0, 0), vec4(0, 0, 1, 0), vec4(0, 0, 0, 1));
	}
}
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float v = 0.0;
	float white = 0.0;
	if (kind == 0) {
		float a = atan(p.y, p.x);
		float rays = 0.0;
		for (int i = 0; i < 5; i++) {
			float f = float(i);
			rays += pow(abs(cos(a * (2.0 + f) + seed * (f + 1.0) + t * (0.7 - f * 0.3))), 60.0 - f * 6.0) * (0.55 - f * 0.07);
		}
		float four = exp(-abs(p.x) * 34.0) * exp(-abs(p.y) * 2.4) + exp(-abs(p.y) * 34.0) * exp(-abs(p.x) * 2.4);
		float core = exp(-r * r * mix(60.0, 160.0, t));
		v = (core * 2.0 + rays * exp(-r * 4.2) * 0.8 + four * 1.6) * pow(1.0 - t, 1.6) * smoothstep(1.0, 0.7, r);
		white = core;
	} else if (kind == 1) {
		float at = 0.15 + 0.78 * (1.0 - pow(1.0 - t, 2.4));
		float w = mix(0.05, 0.012, t);
		v = (exp(-pow((r - at) / w, 2.0)) * 1.5 + smoothstep(at - 0.30, at, r) * step(r, at) * 0.22) * pow(1.0 - t, 1.5);
		white = 0.25;
	} else {
		float x = abs(p.x);
		float up = 1.0 - UV.y;
		float rise = smoothstep(up - 0.12, up + 0.05, min(t * 4.0, 1.2));
		float w = mix(0.55, 0.10, smoothstep(0.0, 0.8, t));
		v = (exp(-pow(x / w, 2.0) * 3.0) * 0.8 + exp(-pow(x / (w * 0.25), 2.0)) * 1.6) * rise * pow(1.0 - up, 1.3) * pow(1.0 - t, 1.2) * smoothstep(0.0, 0.10, up);
		white = exp(-pow(x / (w * 0.3), 2.0)) * 0.6;
	}
	ALBEDO = mix(tint, vec3(1.0), white) * v * 3.2;
	ALPHA = clamp(v, 0.0, 1.0);
}
