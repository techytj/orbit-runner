shader_type spatial;
render_mode cull_back;
// A lens of living light in a socket. `lit` is how bright, `left` how much of a timed switch remains.
uniform vec3 tint : source_color = vec3(0.4, 0.85, 1.0);
uniform float lit = 0.2;
uniform float left = 1.0;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
varying vec3 lp;
void vertex() { lp = VERTEX; }
void fragment() {
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5);
	vec3 d = normalize(lp);
	float swirl = texture(noise, d.xy * 0.35 + vec2(TIME * 0.05, d.z * 0.3 - TIME * 0.03)).r;
	float a = atan(d.x, d.y) / TAU + 0.5;
	float ring = step(a, left);
	ALBEDO = tint * 0.10;
	ROUGHNESS = 0.05; SPECULAR = 0.9;
	EMISSION = tint * (0.10 + lit * (0.5 + pow(swirl, 2.0) * 3.4)) * mix(0.25, 1.0, ring) + mix(tint, vec3(1.0), 0.4) * rim * (0.4 + lit * 1.6);
}
