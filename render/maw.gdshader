shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_premul_alpha, shadows_disabled, fog_disabled;
// The Devourer: a hole with a ring of falling light bent round it. Always faces the camera.
uniform float open = 0.0;     // how far the mouth has calmed
uniform float pull = 0.0;     // 1 while it breathes in
uniform float gone = 0.0;
uniform vec3 hot : source_color = vec3(1.0, 0.86, 0.62);
uniform vec3 cool : source_color = vec3(0.62, 0.26, 1.0);
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
void vertex() {
	float s = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * s, INV_VIEW_MATRIX[1] * s, INV_VIEW_MATRIX[2] * s, MODEL_MATRIX[3]);
}
float band(vec2 d, float t) {      // the disk: streaks that wind inwards
	float r = length(d);
	float a = atan(d.y, d.x) / TAU;
	float w = a + 0.42 / max(r, 0.08) + t * 0.16 / max(r, 0.15);
	float n = texture(noise, vec2(w * 2.0, r * 0.9 - t * 0.10)).r * 0.65 + texture(noise, vec2(w * 6.0, r * 2.6 - t * 0.22)).r * 0.35;
	return smoothstep(0.30, 0.78, n);
}
void fragment() {
	vec2 p = (UV * 2.0 - 1.0) * 1.0;
	p.y = -p.y;
	float t = TIME * (1.0 + pull * 2.6);
	float r = length(p);
	float hole = 0.235 * (1.0 + pull * 0.10 - open * 0.12);
	vec3 col = vec3(0.0);
	float cover = 0.0;
	// the far side of the disk, lifted over the top and under the bottom by the bending
	float halo = exp(-pow((r - hole * 1.42) / (hole * 0.20), 2.0));
	float streak = band(p * 1.4, t);
	float side = 1.0 + 0.75 * p.x / max(r, 0.001);      // brighter where it comes towards you
	col += mix(cool, hot, exp(-(r - hole) * 7.0)) * halo * (0.55 + streak * 1.3) * side * 1.5;
	// the thin ring of light that only just escapes
	col += hot * exp(-pow((r - hole * 1.07) / 0.0085, 2.0)) * 2.6;
	// darkness inside
	float dark = 1.0 - smoothstep(hole * 0.985, hole * 1.03, r);
	col *= 1.0 - dark;
	cover = dark;
	// the near side of the disk, across the front
	float tilt = 0.20 + open * 0.16;
	float turn = 0.22;
	vec2 q = mat2(vec2(cos(turn), -sin(turn)), vec2(sin(turn), cos(turn))) * p;
	vec2 d = vec2(q.x, q.y / tilt);
	float dr = length(d);
	float disk = smoothstep(hole * 1.25, hole * 1.7, dr) * smoothstep(0.97, 0.42, dr);
	float front = step(q.y, 0.0) + (1.0 - step(q.y, 0.0)) * smoothstep(hole * 0.98, hole * 1.08, r);
	float s2 = band(d, t);
	vec3 dc = mix(cool * 0.8, hot, smoothstep(0.85, hole * 1.3, dr)) * (0.16 + s2 * 1.7) * disk * front * (1.0 + 0.7 * q.x / max(dr, 0.001));
	col = col * (1.0 - clamp(disk * front * 0.5, 0.0, 1.0)) + dc * 1.7;
	cover = max(cover, disk * front * s2 * 0.55);
	// what it is drinking in
	float rays = pow(texture(noise, vec2(atan(p.y, p.x) / TAU * 5.0, r * 0.35 + t * 0.35)).r, 3.0);
	col += mix(cool, hot, 0.35) * rays * pull * smoothstep(1.0, 0.45, r) * smoothstep(hole, hole * 1.6, r) * 2.2;
	float edge = smoothstep(1.0, 0.86, r) * (1.0 - gone);
	ALBEDO = col * edge * 1.35;
	ALPHA = clamp(cover, 0.0, 1.0) * edge;
}
