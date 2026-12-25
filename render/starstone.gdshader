shader_type spatial;
// Stone with the night in it: scanned rock, polished dark, a constellation drawn under the surface that wakes as he comes near.
uniform sampler2D tex_d : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_a : filter_linear_mipmap, repeat_enable;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform vec3 hero = vec3(0.0, -999.0, 0.0);
uniform vec3 tint : source_color = vec3(0.45, 0.75, 1.0);
varying vec3 wp;
varying vec3 wn;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = normalize(mat3(MODEL_MATRIX) * NORMAL); }
vec2 h2(vec2 p) { return fract(sin(vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)))) * 43758.5453); }
vec2 star(vec2 c) { return c + 0.18 + 0.64 * h2(c); }
float line(vec2 p, vec2 a, vec2 b) { vec2 d = b - a; float t = clamp(dot(p - a, d) / dot(d, d), 0.0, 1.0); return length(p - a - d * t); }
void fragment() {
	vec3 n = normalize(wn);
	vec3 k = pow(abs(n), vec3(8.0)); k /= k.x + k.y + k.z;
	vec2 ux = wp.zy * 0.42, uy = wp.xz * 0.42, uz = wp.xy * 0.42;
	vec3 rock = texture(tex_d, ux).rgb * k.x + texture(tex_d, uy).rgb * k.y + texture(tex_d, uz).rgb * k.z;
	vec3 arm = texture(tex_a, ux).rgb * k.x + texture(tex_a, uy).rgb * k.y + texture(tex_a, uz).rgb * k.z;
	vec3 bump = texture(tex_n, k.z > 0.5 ? uz : (k.y > 0.5 ? uy : ux)).rgb * 2.0 - 1.0;
	float grey = dot(rock, vec3(0.33));
	float mist = texture(noise, wp.xy * 0.09 + vec2(TIME * 0.004, 0.0)).r;
	ALBEDO = mix(vec3(0.030, 0.050, 0.115), vec3(0.085, 0.10, 0.24), mist) * (0.55 + grey * 1.7);
	ROUGHNESS = clamp(arm.g * 0.62, 0.16, 0.9);
	SPECULAR = 0.65;
	AO = arm.r;
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(bump.x, bump.y, 0.0, 0.0)).xyz * 0.42);
	// stars on a loose grid, each joined to one or two neighbours
	vec2 p = (k.z > 0.4 ? wp.xy : (k.y > 0.5 ? wp.xz : wp.zy)) / 1.2;
	vec2 cell = floor(p);
	float web = 9.0, dots = 0.0, big = 0.0;
	for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
		vec2 c = cell + vec2(float(x), float(y));
		vec2 a = star(c);
		vec2 r = h2(c + 7.0);
		if (r.x > 0.24) web = min(web, line(p, a, star(c + vec2(0.0, 1.0))));
		if (r.y > 0.62) web = min(web, line(p, a, star(c + vec2(1.0, 0.0))));
		float d = length(p - a);
		float tw = 0.7 + 0.3 * sin(TIME * (1.5 + r.x * 3.0) + r.y * 20.0);
		float size = 0.045 + 0.055 * r.x;
		dots += smoothstep(size, size * 0.35, d) * tw;
		vec2 q = abs(p - a);
		big += (exp(-q.x * 34.0) * exp(-q.y * 9.0) + exp(-q.y * 34.0) * exp(-q.x * 9.0)) * tw * step(0.45, r.x);
	}
	float near = exp(-pow(length(wp - hero) / 3.4, 2.0));
	float wave = 0.62 + 0.38 * sin(wp.y * 1.3 - TIME * 2.2);
	float thread = smoothstep(0.030, 0.008, web) * (0.30 + 0.35 * wave) + exp(-web * 22.0) * 0.10;
	EMISSION = tint * thread * (0.9 + 3.2 * near) + mix(tint, vec3(1.0), 0.6) * (dots * 1.9 + big * 0.9) * (0.8 + 1.8 * near) + vec3(0.06, 0.05, 0.16) * mist * mist;
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION += tint * rim * (0.10 + 0.6 * near);
}
