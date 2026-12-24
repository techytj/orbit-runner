shader_type spatial;
render_mode unshaded, blend_add, cull_back, shadows_disabled, fog_disabled, depth_draw_never;
// One beam of light from a finished level. UV.y runs from its far end to the lens.
uniform vec3 tint : source_color = vec3(0.5, 0.9, 1.0);
uniform float power = 1.0;
varying float face;
void vertex() { face = 0.0; }
void fragment() {
	float rim = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float flow = 0.78 + 0.22 * sin(UV.y * 90.0 + TIME * 26.0);
	float core = pow(rim, 5.0);
	ALBEDO = (tint * pow(rim, 1.6) * 0.9 + vec3(1.0) * core * 0.9) * power * flow;
}
