shader_type spatial;
// Magnetic iron: forged plates with heat-blued steel, copper seams, and the pull running through it as light.
uniform sampler2D tex_d : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_a : filter_linear_mipmap, repeat_enable;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform vec3 pull_col : source_color = vec3(0.62, 0.26, 1.0);
uniform float awake = 0.35;         // brighter when he carries the Magnet
uniform vec3 hero = vec3(1e6);
varying vec3 lp;
varying vec3 ln;
varying vec3 wp;
void vertex() { lp = VERTEX + vec3(MODEL_MATRIX[3].x * 0.93 + MODEL_MATRIX[3].z * 0.61, 0.0, 0.0); ln = NORMAL; wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
vec3 unpack(vec3 t) { t.xy = t.xy * 2.0 - 1.0; t.z = sqrt(max(0.0, 1.0 - dot(t.xy, t.xy))); return t; }
float hexes(vec2 p, out vec2 id) {      // distance to the edge of a honeycomb cell
	vec2 s = vec2(1.0, 1.7320508);
	vec4 c = floor(vec4(p, p - vec2(0.5, 0.8660254)) / s.xyxy) + 0.5;
	vec4 h = vec4(p - c.xy * s, p - (c.zw + 0.5) * s);
	bool a = dot(h.xy, h.xy) < dot(h.zw, h.zw);
	vec2 q = abs(a ? h.xy : h.zw);
	id = a ? c.xy : c.zw + 7.3;
	return 0.5 - max(dot(q, vec2(0.5, 0.8660254)), q.x);
}
void fragment() {
	vec3 n = normalize(ln);
	vec3 b = pow(abs(n), vec3(8.0)); b /= b.x + b.y + b.z;
	vec2 ux = lp.zy * 0.42, uy = lp.xz * 0.42, uz = lp.xy * 0.42;
	vec3 d = texture(tex_d, ux).rgb * b.x + texture(tex_d, uy).rgb * b.y + texture(tex_d, uz).rgb * b.z;
	vec3 arm = texture(tex_a, ux).rgb * b.x + texture(tex_a, uy).rgb * b.y + texture(tex_a, uz).rgb * b.z;
	vec3 nx = unpack(texture(tex_n, ux).rgb), ny = unpack(texture(tex_n, uy).rgb), nz = unpack(texture(tex_n, uz).rgb);
	vec3 rn = normalize(vec3(0.0, nx.y, nx.x) * b.x + vec3(ny.x, 0.0, ny.y) * b.y + vec3(nz.xy, 0.0) * b.z + n);
	float grey = dot(d, vec3(0.35, 0.45, 0.2));
	// steel coloured by heat: straw, violet, blue, in slow patches
	float heat = texture(noise, lp.xy * 0.055 + lp.z * 0.06).r * 1.25 + grey * 0.35;
	vec3 steel = mix(vec3(0.20, 0.21, 0.26), vec3(0.42, 0.40, 0.46), grey * 1.4);
	steel = mix(steel, vec3(0.46, 0.30, 0.16), smoothstep(0.42, 0.56, heat) * 0.75);
	steel = mix(steel, vec3(0.36, 0.14, 0.44), smoothstep(0.56, 0.68, heat) * 0.85);
	steel = mix(steel, vec3(0.10, 0.20, 0.50), smoothstep(0.68, 0.84, heat) * 0.85);
	ALBEDO = steel * (0.55 + grey);
	METALLIC = 0.92;
	ROUGHNESS = clamp(arm.g * 0.62 + 0.06, 0.16, 0.8);
	AO = arm.r;
	// underneath, where he walks: honeycomb plates with the pull glowing in the joints
	float under = smoothstep(0.55, 0.9, -n.y);
	vec2 id;
	float e = hexes(lp.xz * 1.55, id);
	float joint = 1.0 - smoothstep(0.030, 0.075, e);
	float bevel = smoothstep(0.02, 0.16, e);
	float wave = 0.5 + 0.5 * sin(TIME * 2.4 - length(id) * 0.9 + texture(noise, id * 0.07).r * 9.0);
	float near = 1.0 - smoothstep(0.6, 4.2, distance(wp, hero));
	rn = normalize(rn + vec3(dFdx(bevel), 0.0, dFdy(bevel)) * under * 2.0);
	ALBEDO = mix(ALBEDO, ALBEDO * (0.55 + 0.6 * bevel), under);
	ROUGHNESS = mix(ROUGHNESS, ROUGHNESS * 0.75, under);
	float veins = pow(1.0 - abs(texture(noise, lp.xy * 0.10 + vec2(0.0, TIME * 0.008)).r * 2.0 - 1.0), 16.0) * (1.0 - under) * smoothstep(0.35, 0.6, b.z);
	EMISSION = pull_col * (joint * under * (0.35 + wave * 1.1 + near * 5.0) + veins * (0.5 + 0.8 * wave)) * (0.35 + awake * 1.6);
	EMISSION += vec3(1.0, 0.85, 1.0) * joint * under * near * near * awake * 3.0;
	NORMAL = normalize((VIEW_MATRIX * vec4(mat3(MODEL_MATRIX) * rn, 0.0)).xyz);
}
