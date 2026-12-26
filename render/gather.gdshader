shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled;
// Light drawn into a point: thin rays running inwards to a bright heart. Faces the camera.
uniform float full = 0.0;
uniform float ready = 0.0;
uniform vec3 tint : source_color = vec3(0.45, 0.75, 1.0);
void vertex() { MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]); }
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = atan(p.y, p.x);
	float ray = pow(abs(sin(a * 7.0 + sin(a * 3.0) * 1.4)), 14.0);
	float run = fract(r * 1.6 + TIME * 3.2 + sin(a * 5.0) * 0.4);
	float in_rays = ray * smoothstep(0.35, 1.0, run) * smoothstep(1.0, 0.45, r) * (1.0 - ready * 0.5);
	float heart = exp(-r * r * mix(70.0, 26.0, full));
	float star = (exp(-abs(p.x) * 26.0) * exp(-abs(p.y) * 4.5) + exp(-abs(p.y) * 26.0) * exp(-abs(p.x) * 4.5)) * ready * (0.8 + 0.2 * sin(TIME * 24.0));
	ALBEDO = (tint * in_rays * 0.8 + mix(tint, vec3(1.0), 0.6) * (heart * 1.8 + star * 1.4)) * full * smoothstep(1.0, 0.8, r);
}
