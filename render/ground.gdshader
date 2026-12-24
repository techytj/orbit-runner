shader_type spatial;
// Land: scanned moss on whatever faces up, scanned rock on whatever faces sideways.
uniform sampler2D top_d : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D top_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D top_a : filter_linear_mipmap, repeat_enable;
uniform sampler2D side_d : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D side_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D side_a : filter_linear_mipmap, repeat_enable;
uniform vec3 top_tint : source_color = vec3(0.62, 0.92, 0.80);
uniform vec3 side_tint : source_color = vec3(0.62, 0.68, 0.86);
uniform float top_scale = 0.22;
uniform float side_scale = 0.16;
uniform float moss = 1.0;          // 0 = bare rock everywhere
uniform vec4 globe = vec4(0.0);    // centre and radius of a tiny planet, or radius 0
varying vec3 wp;
varying vec3 wn;
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize(mat3(MODEL_MATRIX) * NORMAL);
}
vec3 unpack(vec3 t) { t.xy = t.xy * 2.0 - 1.0; t.z = sqrt(max(0.0, 1.0 - dot(t.xy, t.xy))); return t; }
void fragment() {
	vec3 n = normalize(wn);
	vec3 up = globe.w > 0.0 ? normalize(wp - globe.xyz) : vec3(0.0, 1.0, 0.0);
	vec3 b = pow(abs(n), vec3(5.0));
	b /= b.x + b.y + b.z;
	vec2 ux = wp.zy * side_scale, uy = wp.xz * side_scale, uz = wp.xy * side_scale;
	// a second, larger copy breaks up visible repeats
	vec3 rock = texture(side_d, ux).rgb * b.x + texture(side_d, uy).rgb * b.y + texture(side_d, uz).rgb * b.z;
	vec3 rock2 = texture(side_d, ux * 0.23).rgb * b.x + texture(side_d, uy * 0.23).rgb * b.y + texture(side_d, uz * 0.23).rgb * b.z;
	float grey = dot(rock, vec3(0.3, 0.55, 0.15));
	rock = mix(vec3(grey), rock, 0.45) * mix(0.65, 1.5, dot(rock2, vec3(0.9))) * side_tint * 1.35;
	vec3 ra = texture(side_a, ux).rgb * b.x + texture(side_a, uy).rgb * b.y + texture(side_a, uz).rgb * b.z;
	vec3 nx = unpack(texture(side_n, ux).rgb), ny = unpack(texture(side_n, uy).rgb), nz = unpack(texture(side_n, uz).rgb);
	vec3 rn = normalize(vec3(0.0, nx.y, nx.x) * b.x + vec3(ny.x, 0.0, ny.y) * b.y + vec3(nz.xy, 0.0) * b.z + n * 0.75);

	vec2 ut = globe.w > 0.0 ? (b.y > 0.5 ? uy : (b.z > 0.5 ? uz : ux)) / side_scale * top_scale : wp.xz * top_scale;
	vec3 grass = texture(top_d, ut).rgb;
	vec3 grass2 = texture(top_d, ut * 0.17 + 0.3).rgb;
	grass = grass * mix(vec3(0.7), vec3(1.5), dot(grass2, vec3(1.2))) * top_tint * 1.3;
	vec3 ga = texture(top_a, ut).rgb;
	vec3 gn = unpack(texture(top_n, ut).rgb);
	vec3 tn = normalize(vec3(gn.x, 0.0, gn.y) * 0.9 + n);

	float slope = dot(n, up);
	float k = smoothstep(0.42, 0.72, slope + (grey - 0.35) * 0.7 + (ga.r - 0.6) * 0.25) * moss;
	// moss hangs a little way over the edge
	ALBEDO = mix(rock, grass, k);
	ROUGHNESS = mix(ra.g, ga.g, k);
	AO = mix(ra.r, ga.r, k);
	AO_LIGHT_AFFECT = 0.35;
	SPECULAR = 0.35;
	NORMAL = normalize((VIEW_MATRIX * vec4(mix(rn, tn, k), 0.0)).xyz);
}
