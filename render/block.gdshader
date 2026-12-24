shader_type spatial;
// Star pods and moonstone blocks on bevelled cubes, using scanned stone and metal for wear.
uniform sampler2D stone_d : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D stone_a : filter_linear_mipmap, repeat_enable;
uniform sampler2D metal_d : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D metal_a : filter_linear_mipmap, repeat_enable;
uniform vec3 mark : source_color = vec3(1.0, 0.86, 0.55);
uniform int kind = 0;      // 0 star pod, 1 moonstone, 2 empty pod
varying vec3 lp;
varying vec3 ln;
void vertex() { lp = VERTEX; ln = NORMAL; }
void fragment() {
	vec3 b = abs(normalize(ln));
	vec2 p = b.z > b.x && b.z > b.y ? lp.xy : (b.x > b.y ? lp.zy : lp.xz);
	p /= 0.6;
	vec3 st = texture(stone_d, p * 0.35 + 0.5).rgb;
	vec3 sa = texture(stone_a, p * 0.35 + 0.5).rgb;
	vec3 md = texture(metal_d, p * 0.3 + 0.2).rgb;
	float mr = texture(metal_a, p * 0.3 + 0.2).g;
	float m = max(abs(p.x), abs(p.y));
	float frame = smoothstep(0.74, 0.76, m);
	float groove = smoothstep(0.70, 0.73, m) * (1.0 - smoothstep(0.75, 0.78, m));
	if (kind == 1) {
		float c1 = abs(p.x * 0.8 + p.y * 0.5 + 0.18 * sin(p.y * 7.0));
		float c2 = abs(p.y * 0.9 - p.x * 0.4 + 0.25 + 0.15 * sin(p.x * 8.0)) + step(0.0, p.x * 0.8 + p.y * 0.5) * 2.0;
		float crack = 1.0 - smoothstep(0.015, 0.06, min(c1, c2));
		ALBEDO = mix(st * vec3(0.80, 0.86, 1.05), vec3(0.03), crack * 0.9);
		EMISSION = vec3(0.45, 0.35, 1.0) * crack * 1.1;
		ROUGHNESS = sa.g;
		AO = sa.r;
	} else {
		vec3 gold = vec3(dot(md, vec3(0.4, 0.4, 0.2))) * vec3(3.6, 2.55, 1.35);
		vec2 a = abs(p) / 0.60;
		float star = kind == 0 ? 1.0 - smoothstep(0.93, 1.0, pow(a.x, 0.55) + pow(a.y, 0.55)) : 0.0;
		vec3 glass = kind == 0 ? vec3(0.008, 0.018, 0.10) : vec3(0.05, 0.05, 0.07);
		ALBEDO = mix(glass, kind == 0 ? gold : md * 0.9, frame) * (1.0 - groove * 0.8);
		METALLIC = frame * 0.95;
		ROUGHNESS = mix(0.10, clamp(mr * 0.8, 0.22, 1.0), frame);
		CLEARCOAT = (1.0 - frame) * float(kind == 0);
		EMISSION = mark * star * (2.0 + sin(TIME * 3.0) * 0.8) + vec3(0.012, 0.045, 0.22) * (1.0 - frame) * float(kind == 0) * (1.2 - length(p) * 0.8);
	}
}
