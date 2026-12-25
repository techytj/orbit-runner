shader_type spatial;
// A slab ready to give way: scanned stone with moonlight showing through its cracks.
uniform sampler2D tex_d : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_a : filter_linear_mipmap, repeat_enable;
uniform sampler2D cells : repeat_enable, filter_linear_mipmap;
uniform vec3 tint : source_color = vec3(0.80, 0.90, 1.0);
varying vec3 wp;
varying vec3 wn;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = normalize(mat3(MODEL_MATRIX) * NORMAL); }
void fragment() {
	vec3 n = normalize(wn);
	bool top = abs(n.y) > 0.5;
	vec2 p = top ? wp.xz : (abs(n.x) > 0.6 ? wp.zy : wp.xy);
	vec3 a = texture(tex_a, p * 0.45).rgb;
	vec3 bump = texture(tex_n, p * 0.45).rgb * 2.0 - 1.0;
	float e = 0.012;
	float h0 = texture(cells, p * 0.16).r, hx = texture(cells, p * 0.16 + vec2(e, 0.0)).r, hy = texture(cells, p * 0.16 + vec2(0.0, e)).r;
	float crack = smoothstep(0.045, 0.0, abs(h0 - 0.46) - 0.004) ;
	ALBEDO = texture(tex_d, p * 0.45).rgb * vec3(0.95, 1.0, 1.12) * (1.0 - 0.8 * crack);
	ROUGHNESS = a.g; AO = a.r;
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(bump.xy, 0.0, 0.0)).xyz * 0.5 + vec3(h0 - hx, h0 - hy, 0.0) * 1.2);
	EMISSION = tint * crack * (1.1 + 0.5 * sin(TIME * 2.0 + p.x));
}
