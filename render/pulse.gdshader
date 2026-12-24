shader_type spatial;
render_mode cull_disabled;
// Platforms of light: solid on their beats, a faint outline the rest of the time.
uniform float on = 1.0;
uniform float soon = 0.0;
uniform vec3 tint : source_color = vec3(0.5, 0.6, 1.0);
varying vec3 lp;
void vertex() { lp = VERTEX; }
void fragment() {
	vec2 uv = lp.xz;
	float grid = max(smoothstep(0.46, 0.5, abs(fract(uv.x * 1.25) - 0.5)), smoothstep(0.46, 0.5, abs(fract(uv.y * 1.25) - 0.5)));
	float rim = pow(1.0 - abs(dot(NORMAL, VIEW)), 2.0);
	float hum = 0.8 + 0.2 * sin(TIME * 12.0 + lp.x * 4.0);
	ALBEDO = tint * 0.15;
	ROUGHNESS = 0.1;
	EMISSION = tint * (0.55 + grid * 1.6 + rim * 1.2) * mix(0.12 + soon * 0.7 * hum, 1.0, on);
	ALPHA = mix(0.10 + grid * 0.30 + soon * 0.25, 0.92, on);
}
