shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled, depth_draw_always;
// The echo: his own shape cut out of the light, burning at the edges.
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform vec3 edge : source_color = vec3(1.0, 0.28, 0.42);
uniform float form = 1.0;
varying vec3 wp;
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX += NORMAL * (0.010 + 0.018 * sin(wp.y * 9.0 - TIME * 9.0));
}
void fragment() {
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.2);
	float smoke = texture(noise, wp.xy * 0.45 + vec2(0.0, -TIME * 0.35)).r;
	ALBEDO = vec3(0.012, 0.006, 0.022) + edge * rim * (0.9 + smoke * 2.6);
	ALPHA = clamp(0.93 * form - (1.0 - form) * smoke, 0.0, 1.0);
}
