shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
// Things you can move through: water, wind, reversed gravity and the pull of magnetic iron.
// UV is in metres from the bottom left; size is the whole sheet.
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform int kind = 0;          // 0 water, 1 wind, 2 reversed gravity, 3 magnet
uniform vec2 size = vec2(10.0);
uniform vec2 push = vec2(0.0);
uniform vec3 tint : source_color = vec3(0.3, 0.7, 1.0);
uniform vec3 deep : source_color = vec3(0.02, 0.14, 0.28);
uniform float strength = 1.0;
float edge(vec2 p, float soft) {
	vec2 d = min(p, size - p);
	return smoothstep(0.0, soft, d.x) * smoothstep(0.0, soft, d.y);
}
void fragment() {
	vec2 p = UV;
	vec3 c = tint;
	float a = 0.0;
	if (kind == 0) {
		if (length(push) > 0.1) {
			vec2 w = normalize(push); vec2 s = vec2(dot(p, w), dot(p, vec2(-w.y, w.x)));
			float st = smoothstep(0.60, 0.78, texture(noise, vec2(s.x * 0.035 - TIME * length(push) * 0.035, s.y * 0.55)).r);
			c = vec3(0.65, 0.92, 1.0); a = st * 0.20 * edge(p, 1.2);
		}
	} else if (kind == 1) {
		vec2 w = normalize(push); vec2 s = vec2(dot(p, w), dot(p, vec2(-w.y, w.x)));
		float bend = (texture(noise, vec2(s.x * 0.02 - TIME * 0.2, 0.7)).r - 0.5) * 0.8;
		float a1 = texture(noise, vec2(s.x * 0.022 - TIME * length(push) * 0.024, (s.y + bend) * 0.42)).r;
		float a2 = texture(noise, vec2(s.x * 0.050 - TIME * length(push) * 0.044, (s.y - bend) * 0.95 + 0.4)).r;
		a = (smoothstep(0.56, 0.80, a1) * 0.42 + smoothstep(0.62, 0.84, a2) * 0.34 + 0.035) * edge(p, 2.0);
		c = mix(tint, vec3(1.0), 0.45);
	} else {
		float rise = kind == 2 ? 1.6 : 2.4;
		float col = floor(p.x * 1.4);
		float r = fract(sin(col * 91.7) * 4731.3);
		float x = abs(fract(p.x * 1.4) - 0.5);
		float y = fract(p.y * (0.10 + r * 0.05) - TIME * rise * (0.10 + r * 0.06) + r * 7.0);
		float spark = smoothstep(0.5, 0.0, x * 5.0) * smoothstep(0.55, 1.0, y) * smoothstep(1.0, 0.97, y);
		float near = kind == 3 ? smoothstep(0.0, size.y, p.y) : 0.55 + 0.45 * smoothstep(size.y * 0.4, size.y, p.y);
		a = (spark * 0.75 + 0.07) * near * edge(p, 1.2);
		c = mix(tint, vec3(1.0), spark * 0.5);
	}
	ALBEDO = c;
	ALPHA = clamp(a * strength, 0.0, 0.92);
}
