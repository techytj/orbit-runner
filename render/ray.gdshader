shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
// A swimming ray. Its wings beat in a slow wave from the body outwards; the back he stands on keeps still.
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform vec3 back : source_color = vec3(0.035, 0.11, 0.17);
uniform vec3 belly : source_color = vec3(0.62, 0.74, 0.76);
uniform vec3 lights : source_color = vec3(0.25, 0.95, 1.0);
uniform float beat = 1.0;
varying vec3 lp;
void vertex() {
	lp = VERTEX;
	float out_ = max(abs(VERTEX.z) - 1.5, 0.0);
	float lag = out_ * 0.55 - VERTEX.x * 0.22;
	VERTEX.y += sin(TIME * 2.3 * beat - lag) * out_ * 0.34 + out_ * 0.05;
	float tail = max(-VERTEX.x - 3.4, 0.0);
	VERTEX.y += sin(TIME * 1.9 * beat + tail * 0.7) * tail * 0.10;
	VERTEX.z += sin(TIME * 1.5 * beat + tail * 0.6) * tail * 0.09;
}
void fragment() {
	float n = texture(noise, lp.xz * 0.11).r;
	float fine = texture(noise, lp.xz * 0.9).r;
	float under = smoothstep(0.02, -0.14, lp.y);
	vec3 skin = mix(back * (0.55 + n * 1.1), belly * (0.75 + fine * 0.3), under);
	skin *= 0.82 + 0.36 * fine;
	// rows of small lights that run along him
	vec2 cell = vec2(lp.x * 1.25, abs(lp.z) * 1.15);
	vec2 id = floor(cell);
	vec2 jig = vec2(fract(sin(dot(id, vec2(12.9, 78.2))) * 43758.5), fract(sin(dot(id, vec2(39.3, 11.1))) * 24634.6));
	float dot_ = smoothstep(0.17, 0.04, length(fract(cell) - 0.3 - jig * 0.4)) * step(0.45, jig.x) * (1.0 - under);
	float run = 0.35 + 0.65 * pow(0.5 + 0.5 * sin(TIME * 2.0 + lp.x * 0.9 + abs(lp.z) * 0.7), 3.0);
	float edge = smoothstep(0.62, 1.0, UV.y);
	float rim = pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 3.0);
	ALBEDO = skin;
	ROUGHNESS = mix(0.30, 0.5, fine);
	SPECULAR = 0.6;
	RIM = 0.5;
	EMISSION = lights * (dot_ * run * 2.6 + edge * 0.35 * run + rim * 0.16);
	SSS_STRENGTH = 0.25 * edge;
}
