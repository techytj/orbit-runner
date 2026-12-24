shader_type canvas_item;
// The picture behind a world's ending: 0 the Halo and the comet, 1 the comet and the sun, 2 all three at peace.
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform int kind = 0;
uniform float t = 0.0;
uniform vec2 size = vec2(1920.0, 1080.0);
float h21(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5); }
vec3 stars(vec2 p, float s) {
	vec2 c = floor(p * s); vec2 f = fract(p * s) - 0.5; float r = h21(c);
	vec2 o = vec2(h21(c + 3.0), h21(c + 7.0)) - 0.5;
	return vec3(0.85, 0.92, 1.0) * smoothstep(0.06, 0.0, length(f - o * 0.7)) * step(0.86, r) * (0.5 + 0.5 * sin(t * 1.5 + r * 60.0));
}
vec3 ball(vec2 p, vec2 at, float r, vec3 lit, vec3 dark, float rough, inout float cover) {
	vec2 q = (p - at) / r; float d = length(q);
	float m = smoothstep(1.0, 0.985, d); cover = m;
	float z = sqrt(max(1.0 - d * d, 0.0));
	float n = texture(noise, q * 0.35 + vec2(t * 0.004, 0.0)).r * 0.6 + texture(noise, q * 0.9).r * 0.4;
	float l = clamp(dot(vec3(q.x, -q.y, z), normalize(vec3(-0.6, 0.5, 0.45))), 0.0, 1.0);
	vec3 c = mix(dark, lit, l * mix(1.0, 0.45 + n * 1.1, rough)) + lit * pow(1.0 - z, 3.0) * 0.35;
	return c * m;
}
void fragment() {
	vec2 p = (UV - 0.5) * vec2(size.x / size.y, 1.0);
	float neb = texture(noise, p * 0.35 + vec2(t * 0.003, 0.1)).r * texture(noise, p * 0.8 - vec2(t * 0.004, 0.3)).r;
	vec3 hue = kind == 0 ? vec3(0.42, 0.40, 0.95) : kind == 1 ? vec3(0.15, 0.55, 0.85) : vec3(1.0, 0.55, 0.25);
	vec3 c = vec3(0.008, 0.012, 0.035) + hue * smoothstep(0.18, 0.55, neb) * 0.40 + stars(p, 26.0) + stars(p + 4.0, 48.0) * 0.6;
	float m;
	float ease = smoothstep(0.0, 16.0, t);
	if (kind != 1) {      // the Halo: a moon inside its ring, whole again
		vec2 at = kind == 0 ? vec2(-0.30, 0.02) : vec2(-0.56, 0.06); float r = kind == 0 ? 0.21 : 0.10;
		vec2 q = (p - at) / r; q = mat2(vec2(0.94, 0.34), vec2(-0.34, 0.94)) * q;
		vec2 e = vec2(q.x, q.y * 3.4); float d = length(e);
		float ring = smoothstep(1.52, 1.56, d) * smoothstep(2.02, 1.98, d) * (0.55 + 0.45 * texture(noise, vec2(d * 1.6, 0.2)).r);
		float heal = smoothstep(-0.1, 0.1, ease * 7.0 - abs(atan(e.y, e.x)) - 0.4);
		vec3 rc = vec3(0.72, 0.80, 1.0) * ring * (0.35 + 0.65 * heal);
		if (q.y < 0.0) c = mix(c, rc, ring);
		vec3 b = ball(p, at, r, vec3(0.62, 0.86, 0.78), vec3(0.03, 0.06, 0.14), 1.0, m); c = mix(c, b, m);
		if (q.y >= 0.0) c = mix(c, rc, ring);
	}
	{      // the comet and its tail
		vec2 at = kind == 0 ? mix(vec2(1.05, -0.62), vec2(0.42, -0.16), ease) : kind == 1 ? vec2(-0.32, 0.04) : vec2(-0.02, -0.10);
		float r = kind == 0 ? 0.045 + 0.03 * ease : kind == 1 ? 0.17 : 0.07;
		vec2 dir = normalize(vec2(0.86, -0.50)); vec2 q = (p - at) / r; float along = dot(q, dir); float across = dot(q, vec2(-dir.y, dir.x));
		float w = 0.75 + along * 0.22; float fl = texture(noise, vec2(along * 0.05 - t * 0.05, across / w * 0.22)).r;
		float tail = smoothstep(0.0, 1.2, along) * exp(-along * 0.17) * smoothstep(1.0, 0.1, abs(across) / w) * (0.35 + 0.9 * fl);
		c += vec3(0.40, 0.80, 1.0) * tail * 0.95 + vec3(0.4, 0.8, 1.0) * exp(-length(q) * 0.9) * 0.45;
		vec3 b = ball(p, at, r, vec3(0.78, 0.93, 1.0), vec3(0.04, 0.12, 0.26), 1.0, m); c = mix(c, b, m);
		float beat = 0.6 + 0.4 * sin(t * 2.4); c += vec3(1.0, 0.45, 0.18) * exp(-length(q) * 2.6) * beat * (kind == 1 ? 0.7 : 0.4);
	}
	if (kind > 0) {      // the sun, and the machine round it
		vec2 at = kind == 1 ? mix(vec2(1.0, -0.36), vec2(0.62, -0.20), ease) : vec2(0.50, 0.02); float r = kind == 1 ? 0.12 : 0.23;
		vec2 q = (p - at) / r; float d = length(q); float a = atan(q.y, q.x);
		float ray = texture(noise, vec2(a * 0.8, d * 0.15 - t * 0.03)).r;
		float up = kind == 2 ? 0.55 + 0.45 * ease : 0.45;
		c += vec3(1.0, 0.60, 0.22) * exp(-max(d - 1.0, 0.0) * 1.9) * (0.35 + ray * 0.7) * up * step(1.0, d);
		float n = texture(noise, q * 0.4 + vec2(t * 0.01, 0.0)).r;
		c = mix(c, mix(vec3(1.0, 0.42, 0.10), vec3(1.0, 0.92, 0.62), n * up * 1.5), smoothstep(1.0, 0.97, d));
		for (int i = 0; i < 2; i++) {
			float R = 1.45 + float(i) * 0.42; float s = i == 0 ? 1.0 : -0.7;
			float tooth = 0.05 * smoothstep(-0.3, 0.3, sin(a * (26.0 + float(i) * 10.0) + t * s * (kind == 2 ? 1.2 : 0.25)));
			float g = smoothstep(R - 0.075, R - 0.06, d) * smoothstep(R + 0.05 + tooth, R + 0.035 + tooth, d);
			c = mix(c, vec3(0.62, 0.42, 0.20) * (0.45 + 0.7 * n) , g * 0.92);
		}
	}
	c *= 1.0 - 0.45 * dot(UV - 0.5, UV - 0.5) * 2.0;
	c *= mix(1.0, 0.45, smoothstep(0.60, 0.78, UV.y));
	COLOR = vec4(c, 1.0);
}
