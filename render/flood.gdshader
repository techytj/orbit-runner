shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
// What rises under him: scalding melt, or shadow. UV.x runs along the course, UV.y is depth below the surface.
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform vec3 deep : source_color = vec3(0.02, 0.10, 0.16);
uniform vec3 hot : source_color = vec3(0.35, 0.95, 1.0);
uniform vec3 foam : source_color = vec3(0.92, 1.0, 1.0);
uniform bool top = false;
varying vec3 wp;
void vertex() {
	float s = sin(UV.x * 0.9 + TIME * 2.6) * 0.13 + sin(UV.x * 2.3 - TIME * 3.7) * 0.06 + sin(UV.x * 0.31 + TIME * 1.1) * 0.16;
	if (top) VERTEX.y += s + sin(UV.y * 1.7 + TIME * 2.0) * 0.07;
	else VERTEX.y += s * (1.0 - smoothstep(0.0, 1.5, UV.y));
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	vec2 p = UV;
	float a = texture(noise, p * vec2(0.055, 0.075) + vec2(TIME * 0.022, -TIME * 0.065)).r;
	float b = texture(noise, p * vec2(0.17, 0.21) + vec2(-TIME * 0.05, TIME * 0.11) + a * 0.35).r;
	float boil = smoothstep(0.50, 0.78, a * 0.55 + b * 0.55);
	if (top) {
		float froth = smoothstep(0.52, 0.74, b * 0.7 + a * 0.4);
		ALBEDO = mix(mix(deep, hot, 0.35 + boil * 0.5), foam, froth * 0.75) * (0.8 + froth * 0.7);
		ALPHA = 0.94;
	} else {
		float edge = exp(-UV.y * 1.9);
		float froth = smoothstep(0.38, 0.70, b + edge * 0.45) * exp(-UV.y * 1.1);
		float cracks = pow(1.0 - abs(b * 2.0 - 1.0), 9.0) * exp(-UV.y * 0.16);
		vec3 c = mix(deep, hot, clamp(edge * 0.8 + boil * 0.35 * exp(-UV.y * 0.22), 0.0, 1.0));
		ALBEDO = c + hot * cracks * 0.55 + foam * froth * 0.95;
		ALPHA = clamp(0.90 + UV.y * 0.05, 0.0, 0.99);
	}
}
