shader_type sky;
// Dusk over the Shattered Halo: nebula, stars, and a ringed gas giant lit by the same sun.
uniform vec3 giant_dir = vec3(-0.30, 0.20, -0.93);
uniform float giant_size = 0.30;
uniform vec3 ring_axis = vec3(0.35, 0.90, 0.26);
float hash(vec3 p) { p = fract(p * vec3(0.1031, 0.1030, 0.0973)); p += dot(p, p.yxz + 33.33); return fract((p.x + p.y) * p.z); }
float noise3(vec3 p) {
	vec3 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
float fbm(vec3 p) { float a = 0.5, s = 0.0; for (int i = 0; i < 5; i++) { s += a * noise3(p); p = p * 2.03 + 7.1; a *= 0.5; } return s; }
float stars(vec3 d, float size, float cut) {
	vec3 q = d * size;
	float h = hash(floor(q));
	return step(cut, h) * smoothstep(0.38, 0.05, length(fract(q) - 0.5)) * fract(h * 913.0);
}
void sky() {
	vec3 d = normalize(EYEDIR);
	vec3 sun = LIGHT0_ENABLED ? LIGHT0_DIRECTION : normalize(vec3(0.7, 0.6, 0.4));
	float toward = max(dot(normalize(vec3(d.x, 0.0, d.z) + 1e-4), normalize(vec3(sun.x, 0.0, sun.z))), 0.0);
	float y = d.y;
	vec3 col = mix(vec3(0.075, 0.13, 0.36), vec3(0.008, 0.012, 0.055), smoothstep(0.0, 0.75, y));
	vec3 glow = mix(vec3(0.33, 0.26, 0.46), vec3(1.25, 0.62, 0.34), toward * toward);
	col = mix(col, glow, exp(-max(y, 0.0) * 5.5) * 0.85);
	col = mix(col, vec3(0.20, 0.22, 0.42), smoothstep(0.0, -0.25, y));
	// nebula
	float n1 = fbm(d * 2.1 + vec3(3.0, 1.0, 0.0));
	float n2 = fbm(d * 4.3 + n1 * 1.8);
	float veil = smoothstep(0.42, 0.85, n2) * smoothstep(0.02, 0.35, y);
	col += mix(vec3(0.42, 0.10, 0.48), vec3(0.05, 0.42, 0.55), smoothstep(0.35, 0.65, n1)) * veil * 1.15;
	col *= 1.0 - smoothstep(0.55, 0.75, fbm(d * 3.3 + 11.0)) * 0.45 * smoothstep(0.05, 0.4, y);
	float night = smoothstep(0.03, 0.40, y);
	col += vec3(0.85, 0.92, 1.0) * (stars(d, 210.0, 0.985) * 1.3 + stars(d, 95.0, 0.992) * 2.6) * night;
	// gas giant
	vec3 g = normalize(giant_dir);
	float b = dot(d, g);
	float r = giant_size;
	float disc = b * b - (1.0 - r * r);
	vec3 ax = normalize(ring_axis);
	bool hit = b > 0.0 && disc > 0.0;
	float tball = b - sqrt(max(disc, 0.0));
	if (hit) {
		vec3 n = (d * tball - g) / r;
		float lat = dot(n, ax);
		float swirl = fbm(vec3(lat * 9.0, n.x * 1.6, n.z * 1.6) + fbm(n * 5.0) * 0.8);
		float band = 0.5 + 0.5 * sin(lat * 21.0 + swirl * 5.0);
		vec3 c = mix(vec3(0.80, 0.50, 0.33), vec3(0.96, 0.84, 0.68), band);
		c = mix(c, vec3(0.42, 0.40, 0.62), smoothstep(0.45, 0.95, abs(lat)));
		float lit = smoothstep(-0.12, 0.75, dot(n, sun));
		float rim = pow(1.0 - max(dot(n, -d), 0.0), 3.0);
		c = c * (lit * 1.25 + 0.035) + vec3(0.40, 0.55, 1.0) * rim * (lit * 0.7 + 0.05);
		float haze = exp(-max(y, 0.0) * 7.0) * 0.72;
		col = mix(c, col, haze + 0.10);
	}
	float halo = exp(-max(acos(clamp(b, -1.0, 1.0)) - asin(r), 0.0) * 16.0) * float(!hit);
	col += vec3(0.35, 0.42, 0.75) * halo * 0.22;
	// its rings
	float den = dot(d, ax);
	float t = dot(g, ax) / den;
	if (t > 0.0 && (!hit || t < tball)) {
		vec3 p = d * t - g;
		float rr = length(p) / r;
		float grain = 0.55 + 0.45 * noise3(vec3(rr * 60.0, 1.0, 2.0)) * noise3(vec3(rr * 17.0, 4.0, 2.0)) * 2.0;
		float a = smoothstep(1.28, 1.34, rr) * smoothstep(2.35, 2.2, rr) * (1.0 - 0.85 * smoothstep(0.03, 0.0, abs(rr - 1.82))) * grain;
		float along = dot(p, sun);
		float shadow = along < 0.0 && length(p - sun * along) < r ? 0.12 : 1.0;
		col = mix(col, vec3(0.92, 0.80, 0.72) * shadow, clamp(a, 0.0, 1.0) * 0.62 * (1.0 - exp(-max(y, 0.0) * 9.0) * 0.8));
	}
	// sun
	float s = max(dot(d, sun), 0.0);
	col += vec3(1.0, 0.72, 0.45) * (pow(s, 900.0) * 14.0 + pow(s, 24.0) * 0.35);
	COLOR = max(col, vec3(0.0));
}
