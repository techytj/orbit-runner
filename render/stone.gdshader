shader_type spatial;
// Built stonework, projected from all three sides, with a polished metal edge on tracks.
uniform sampler2D tex_d : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_a : filter_linear_mipmap, repeat_enable;
uniform sampler2D metal_d : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D metal_a : filter_linear_mipmap, repeat_enable;
uniform vec3 tint : source_color = vec3(0.80, 0.86, 1.0);
uniform vec3 light : source_color = vec3(0.30, 0.75, 1.0);
uniform float scale = 0.5;
uniform bool track = false;
uniform bool metal = false;
uniform bool own = false;      // pattern moves with the object
varying vec3 wp;
varying vec3 wn;
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize(mat3(MODEL_MATRIX) * NORMAL);
	if (own) { wp = VERTEX; wn = NORMAL; }
}
vec3 unpack(vec3 t) { t.xy = t.xy * 2.0 - 1.0; t.z = sqrt(max(0.0, 1.0 - dot(t.xy, t.xy))); return t; }
void fragment() {
	vec3 n = normalize(wn);
	if (track) {
		// UV is metres along and across; COLOR.r holds the half width, COLOR.g is 1 on the running surface
		vec2 uv = UV * scale;
		vec3 p1 = dFdx(VERTEX), p2 = dFdy(VERTEX);
		vec2 t1 = dFdx(uv), t2 = dFdy(uv);
		vec3 N = normalize(NORMAL);
		vec3 T = normalize(cross(p2, N) * t1.x + cross(N, p1) * t2.x + 1e-6);
		vec3 B = normalize(cross(p2, N) * t1.y + cross(N, p1) * t2.y + 1e-6);
		vec3 m = unpack(textureGrad(tex_n, uv, t1, t2).rgb);
		float across = abs(UV.y) / max(COLOR.r * 4.0, 0.1);
		float down = UV.y;
		float rail = COLOR.g > 0.5 ? smoothstep(0.86, 0.875, across) : 1.0 - smoothstep(0.115, 0.12, down) * (1.0 - smoothstep(0.62, 0.625, down));
		float glow = COLOR.g > 0.5 ? smoothstep(0.80, 0.815, across) * (1.0 - smoothstep(0.845, 0.86, across)) : 0.0;
		vec3 stone = texture(tex_d, uv).rgb * tint;
		vec3 a = texture(tex_a, uv).rgb;
		vec3 met = texture(metal_d, uv * 0.8).rgb;
		vec3 ma = texture(metal_a, uv * 0.8).rgb;
		ALBEDO = mix(stone, vec3(dot(met, vec3(0.4, 0.4, 0.2))) * vec3(3.0, 2.45, 1.75), rail);
		ROUGHNESS = mix(a.g, clamp(ma.g * 0.75, 0.2, 1.0), rail);
		METALLIC = rail * 0.9;
		AO = mix(a.r, 1.0, rail);
		float beat = 0.75 + 0.25 * sin(UV.x * 0.9 - TIME * 5.0);
		EMISSION = light * glow * 3.0 * beat;
		NORMAL = normalize(mix(T * m.x + B * m.y + N * m.z, N, rail * 0.8));
	} else {
		vec3 b = pow(abs(n), vec3(8.0));
		b /= b.x + b.y + b.z;
		vec2 ux = wp.zy * scale, uy = wp.xz * scale, uz = wp.xy * scale;
		vec3 a = texture(tex_a, ux).rgb * b.x + texture(tex_a, uy).rgb * b.y + texture(tex_a, uz).rgb * b.z;
		ALBEDO = (texture(tex_d, ux).rgb * b.x + texture(tex_d, uy).rgb * b.y + texture(tex_d, uz).rgb * b.z) * tint;
		vec3 nx = unpack(texture(tex_n, ux).rgb), ny = unpack(texture(tex_n, uy).rgb), nz = unpack(texture(tex_n, uz).rgb);
		vec3 rn = normalize(vec3(0.0, nx.y, nx.x) * b.x + vec3(ny.x, 0.0, ny.y) * b.y + vec3(nz.xy, 0.0) * b.z + n);
		if (metal) { ALBEDO = vec3(dot(ALBEDO, vec3(0.4, 0.4, 0.2))) * vec3(1.35, 1.12, 0.82); METALLIC = 0.9; }
		ROUGHNESS = a.g;
		AO = a.r;
		NORMAL = normalize((VIEW_MATRIX * vec4(own ? mat3(MODEL_MATRIX) * rn : rn, 0.0)).xyz);
	}
	AO_LIGHT_AFFECT = 0.4;
}
