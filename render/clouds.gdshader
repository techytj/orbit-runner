shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
// A sea of cloud with real depth: each pixel steps down through a layer of billows.
uniform vec3 lit : source_color = vec3(1.0, 0.80, 0.70);
uniform vec3 dark : source_color = vec3(0.17, 0.19, 0.40);
uniform vec3 haze : source_color = vec3(0.45, 0.40, 0.62);
uniform vec3 sun = vec3(0.70, 0.60, 0.40);
uniform float thick = 20.0;
uniform sampler2D noise : repeat_enable, filter_linear;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
float tops(vec2 p) {
	float a = textureLod(noise, p * 0.0022 + TIME * 0.0006, 0.0).r;
	float b = textureLod(noise, p * 0.0075 - TIME * 0.0010, 0.0).r;
	float c = textureLod(noise, p * 0.0260 + TIME * 0.0020, 0.0).r;
	return smoothstep(0.30, 0.78, a * 0.62 + b * 0.30 + c * 0.12);
}
void fragment() {
	vec3 eye = CAMERA_POSITION_WORLD;
	vec3 dir = normalize(wp - eye);
	float d = texture(depth_tex, SCREEN_UV).r;
	vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, d, 1.0);
	float solid = length(v.xyz / v.w);
	float start = distance(wp, eye);
	float through = min(thick / max(-dir.y, 0.05), 95.0);
	float n = fract(sin(dot(FRAGCOORD.xy, vec2(12.9898, 78.233))) * 43758.5453);
	float step_len = through / 22.0;
	float clear = 1.0;
	vec3 col = vec3(0.0);
	for (int i = 0; i < 22; i++) {
		float t = start + (float(i) + n) * step_len;
		if (t > solid || clear < 0.03) break;
		vec3 p = eye + dir * t;
		float h = (wp.y - p.y) / thick;                      // 0 at the top, 1 at the bottom
		float body = tops(p.xz) - (1.0 - h);
		if (body > 0.0) {
			float dens = 1.0 - exp(-body * step_len * 1.1);
			float shade = tops(p.xz + sun.xz * 9.0) - (1.0 - h) - 0.18;   // is there cloud between here and the sun?
			float light = exp(-max(shade, 0.0) * 5.0) * mix(0.55, 1.0, 1.0 - h);
			dens *= smoothstep(0.0, 3.0, solid - t);
			col += clear * dens * mix(dark, lit, light);
			clear *= 1.0 - dens;
		}
	}
	float a = 1.0 - clear;
	float far = smoothstep(150.0, 520.0, start);
	ALBEDO = mix(a > 0.001 ? col / a : lit, haze, far * 0.85);
	ALPHA = a * smoothstep(640.0, 420.0, start);
}
