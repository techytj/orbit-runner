shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled;
// A world seen from space: cold grey stone while it sleeps, itself when it wakes.
uniform int kind = 1;           // 0 the Halo's moon, 1 the comet, 2 the clockwork sun, 3 the grove, 4 the brink, 5 the first star
uniform float wake = 0.0;
uniform float crack = 0.0;      // 0 to 1, how far the light has got in
uniform vec3 sun = vec3(-0.55, 0.6, 0.6);
uniform int octaves = 6;
uniform float near = 1.0;       // turns a star down when it fills the picture
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
varying vec3 at;
varying vec3 nw;
float hash(vec3 p) { p = fract(p * vec3(0.1031, 0.1030, 0.0973)); p += dot(p, p.yxz + 33.33); return fract((p.x + p.y) * p.z); }
float n3(vec3 p) {
	vec3 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
float fbm(vec3 p) { float a = 0.5, s = 0.0; for (int i = 0; i < octaves; i++) { s += a * n3(p); p = p * 2.03 + 7.1; a *= 0.5; } return s; }
float ridge(vec3 p) { float a = 0.5, s = 0.0; for (int i = 0; i < octaves - 1; i++) { s += a * (1.0 - abs(n3(p) * 2.0 - 1.0)); p = p * 2.1 + 3.7; a *= 0.5; } return s; }
float craters(vec3 p) {      // bowls with raised lips, at one size
	vec3 c = floor(p); float h = 0.0;
	for (int k = 0; k < 8; k++) {
		vec3 g = c + vec3(float(k & 1), float((k >> 1) & 1), float((k >> 2) & 1));
		vec3 o = g + vec3(hash(g), hash(g + 5.1), hash(g + 9.7)) - 0.5;
		float r = 0.18 + 0.30 * hash(g + 2.3), q = length(p - o) / r;
		h += (smoothstep(1.0, 0.0, q) * -0.8 + exp(-pow((q - 1.0) / 0.16, 2.0)) * 0.45) * r;
	}
	return h;
}
vec3 bump(vec3 n, vec3 v, float h, float k) {
	vec3 px = dFdx(v), py = dFdy(v);
	vec3 r1 = cross(py, n), r2 = cross(n, px);
	float det = dot(px, r1);
	return normalize(abs(det) * n - sign(det) * (dFdx(h) * r1 + dFdy(h) * r2) * k);
}
void vertex() { at = VERTEX; nw = VERTEX; }
void fragment() {
	vec3 d = normalize(at);
	float scale = length(at);
	vec3 s = normalize((VIEW_MATRIX * vec4(sun, 0.0)).xyz);
	float rough = fbm(d * 3.1 + 2.0);
	float h = rough;
	vec3 skin, glow = vec3(0.0), air;
	float gloss = 0.0;
	if (kind == 0) {
		h = rough * 0.8 + craters(d * 3.0) * 0.9 + craters(d * 7.0 + 3.0) * 0.5 + fbm(d * 21.0) * 0.10;
		float green = smoothstep(0.50, 0.60, fbm(d * 2.2 + 8.0) + wake * 0.09) * smoothstep(0.75, 0.45, h);
		skin = mix(mix(vec3(0.17, 0.16, 0.24), vec3(0.62, 0.58, 0.66), smoothstep(0.2, 0.7, h)), mix(vec3(0.07, 0.20, 0.08), vec3(0.24, 0.42, 0.13), fbm(d * 26.0)), green * wake);
		float seam = smoothstep(0.022, 0.0, abs(ridge(d * 1.7 + 1.0) - 0.62));
		glow = vec3(0.35, 0.85, 1.0) * seam * 1.6;
		air = vec3(0.45, 0.62, 1.0);
	} else if (kind == 1) {
		float r = ridge(d * 2.6);
		h = r * 0.55 + fbm(d * 14.0) * 0.16;
		float line = smoothstep(0.05, 0.0, abs(ridge(d * 3.4 + 5.0) - 0.60));
		skin = mix(vec3(0.06, 0.22, 0.40), vec3(0.42, 0.66, 0.84), smoothstep(0.38, 0.80, r + fbm(d * 9.0) * 0.2 - 0.05));
		skin = mix(skin, vec3(0.03, 0.18, 0.32), line * 0.8);
		glow = vec3(0.10, 0.75, 1.0) * (line * 0.9 + smoothstep(0.42, 0.28, r) * 0.7);
		gloss = 0.7; air = vec3(0.35, 0.90, 1.0);
	} else if (kind == 2 || kind == 5) {
		vec3 q = d * 3.4 + vec3(0.0, TIME * 0.015, TIME * 0.022);
		float w = fbm(q + fbm(q * 1.7 + TIME * 0.03) * 1.7);
		float cell = smoothstep(0.0, 0.55, abs(n3(d * 34.0 + w * 3.0 + TIME * 0.12) - 0.5) * 2.0);
		float fil = smoothstep(0.03, 0.0, abs(w - 0.50));
		vec3 lo = kind == 2 ? vec3(0.85, 0.16, 0.02) : vec3(1.0, 0.52, 0.20), hi = kind == 2 ? vec3(1.0, 0.70, 0.26) : vec3(1.0, 0.93, 0.80);
		glow = mix(lo, hi, smoothstep(0.30, 0.66, w)) * (1.1 + cell * 0.9 + fil * 1.4);
		glow *= 0.62 + 0.75 * pow(clamp(dot(NORMAL, VIEW), 0.0, 1.0), 0.6);
		skin = vec3(0.0); air = kind == 2 ? vec3(1.0, 0.55, 0.18) : vec3(1.0, 0.90, 0.72);
	} else if (kind == 3) {
		float land = fbm(d * 2.0 + 4.0) + ridge(d * 4.0) * 0.10;
		float dry = smoothstep(0.485, 0.505, land);
		h = max(land, 0.49) * 1.3 + fbm(d * 24.0) * 0.12 * dry;
		vec3 wood = mix(vec3(0.03, 0.13, 0.06), vec3(0.20, 0.40, 0.12), fbm(d * 30.0));
		skin = mix(mix(vec3(0.01, 0.06, 0.13), vec3(0.03, 0.26, 0.28), smoothstep(0.42, 0.49, land)), wood, dry);
		float groves = smoothstep(0.52, 0.70, fbm(d * 6.0 + 1.0)) * dry * (0.4 + 0.6 * smoothstep(0.4, 0.7, n3(d * 60.0)));
		glow = mix(vec3(1.0, 0.35, 0.62), vec3(0.30, 1.0, 0.70), smoothstep(0.4, 0.6, fbm(d * 1.6))) * groves * 1.25;
		float cloud = smoothstep(0.50, 0.74, fbm(d * vec3(2.4, 4.8, 2.4) + fbm(d * 5.0) * 0.9 + vec3(TIME * 0.006, 0.0, 0.0)));
		skin = mix(skin, vec3(0.90, 0.94, 0.97), cloud * 0.85); glow *= 1.0 - cloud * 0.8;
		gloss = (1.0 - dry) * (1.0 - cloud); air = vec3(0.45, 1.0, 0.72);
	} else {
		vec3 q = d * 2.6;      // plates come apart, with the light of somewhere else between them
		float r = ridge(q);
		h = r * 0.6 + fbm(d * 12.0) * 0.22;
		float seam = smoothstep(0.055, 0.0, abs(r - 0.60));
		skin = mix(vec3(0.05, 0.035, 0.09), vec3(0.34, 0.24, 0.42), smoothstep(0.35, 0.75, r));
		glow = mix(vec3(0.62, 0.25, 1.0), vec3(1.0, 0.55, 0.85), n3(d * 5.0)) * seam * 2.4;
		air = vec3(0.70, 0.42, 1.0);
	}
	vec3 n = bump(NORMAL, VERTEX, h, scale * (kind == 3 ? 0.10 : 0.16));
	float raw = dot(NORMAL, s), lit = clamp(dot(n, s), 0.0, 1.0) * smoothstep(-0.10, 0.25, raw);
	float grey = fbm(d * 5.0) * 0.6 + rough * 0.4;
	vec3 stone = mix(vec3(0.05, 0.055, 0.08), vec3(0.30, 0.32, 0.40), smoothstep(0.25, 0.7, grey)) * (0.03 + lit * 1.35);
	float vein = smoothstep(0.045, 0.0, abs(fbm(d * 2.7 + 9.0) - 0.5)) * smoothstep(0.0, 1.0, crack * 1.4 - rough * 0.5);
	float shine = pow(max(dot(reflect(-s, n), VIEW), 0.0), 42.0) * gloss * step(0.0, raw);
	vec3 alive = skin * (0.02 + lit * 1.75) + glow * (kind == 2 || kind == 5 ? 1.0 : 0.35 + 0.65 * smoothstep(0.35, -0.10, raw)) + vec3(1.0, 0.95, 0.85) * shine * 1.4;
	float front = smoothstep(-0.12, 0.12, wake * 1.5 - 0.25 - fbm(d * 2.0 + 20.0) * 0.9);      // it wakes in patches that spread
	float edge = front * (1.0 - front) * 4.0 * step(0.001, wake) * step(wake, 0.999);
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.2);
	if (kind == 2 || kind == 5) alive *= near;
	ALBEDO = mix(stone + air * vein * (1.5 + 0.5 * sin(TIME * 3.0)), alive, front) + air * edge * 1.4
		+ air * rim * (0.12 + wake * 0.95) * (kind == 2 || kind == 5 ? 1.0 : smoothstep(-0.35, 0.5, raw) + 0.10);
}
