shader_type canvas_item;
// The night sky between places: it covers the screen, a star draws a planet's ring as things load, and it opens again.
uniform vec2 size = vec2(1920.0, 1080.0);
uniform float cover = 1.0;
uniform float open = 0.0;          // radius of the opening, in screen heights
uniform vec2 orb = vec2(960.0, 500.0);
uniform float r = 120.0;           // the planet, in pixels
uniform float ring = 1.5;
uniform float progress = 0.0;
uniform float show = 1.0;          // the planet and its ring
uniform float flash = 0.0;
uniform float now = 0.0;
uniform sampler2D planet : source_color, filter_linear_mipmap;
const float TILT = -0.42;
const float SQUASH = 0.27;
const float START = -0.62;
float hash(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float vnoise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 p) { float s = 0.0, a = 0.5; for (int i = 0; i < 5; i++) { s += a * vnoise(p); p = p * 2.03 + 17.1; a *= 0.5; } return s; }
vec3 stars(vec2 p, float cells, float bright) {
	vec2 g = p * cells, i = floor(g);
	float h = hash(i);
	vec2 at = i + 0.2 + 0.6 * vec2(hash(i + 3.1), hash(i + 7.7));
	float d = length(g - at) / cells * size.y;
	float tw = 0.65 + 0.35 * sin(now * (0.6 + h * 2.4) + h * 50.0);
	return mix(vec3(0.65, 0.80, 1.0), vec3(1.0, 0.88, 0.70), hash(i + 1.7)) * exp(-d * d / (0.6 + 1.6 * h)) * step(0.72, h) * tw * bright;
}
void fragment() {
	vec2 px = UV * size;
	vec2 p = (px - size * 0.5) / size.y;
	vec2 drift = vec2(now * 0.006, -now * 0.002);
	float n = fbm(p * 1.7 + drift), m = fbm(p * 3.1 - drift * 1.6 + n * 1.4);
	vec3 col = vec3(0.006, 0.009, 0.026) + vec3(0.035, 0.050, 0.130) * n * n * 1.6;
	float lane = exp(-pow((p.x * 0.55 + p.y + (m - 0.5) * 0.55) / 0.27, 2.0));
	col += (vec3(0.085, 0.050, 0.165) * m + vec3(0.02, 0.07, 0.15) * n) * lane * 1.7;
	col += stars(p + drift * 0.5, 26.0, 0.9) + stars(p + drift * 0.9 + 3.0, 11.0, 1.3) + stars(p + drift * 0.2 + 9.0, 60.0, 0.45) * (0.4 + lane);

	if (show > 0.001) {
		vec2 q = (px - orb) / r;
		float aa = 1.5 / r;
		float c = cos(TILT), s = sin(TILT);
		float U = q.x * c + q.y * s, W = -q.x * s + q.y * c, V = W / SQUASH;
		float D = length(vec2(U, V));
		float rel = mod(atan(V, U) - START, TAU) / TAU;
		float done = 1.0 - smoothstep(progress - 0.006, progress + 0.002, rel);
		if (progress >= 0.999) done = 1.0;
		float band = smoothstep(ring - 0.27, ring - 0.27 + aa * 4.0, D) * (1.0 - smoothstep(ring + 0.02, ring + 0.02 + aa * 4.0, D));
		float groove = (0.55 + 0.45 * pow(cos((D - ring) * 62.0), 2.0)) * (1.0 - 0.85 * exp(-pow((D - ring + 0.11) / 0.018, 2.0)));
		float lit = 0.55 + 0.45 * clamp(-U / ring * 0.9 + 0.35, 0.0, 1.0);
		vec3 metal = mix(vec3(0.72, 0.86, 1.0), vec3(1.0, 0.80, 0.47), smoothstep(ring - 0.16, ring - 0.04, D)) * lit;
		float fresh = exp(-(progress - rel) * 9.0) * step(rel, progress) * step(progress, 0.999);      // still hot just behind the star
		metal += vec3(0.5, 0.75, 1.0) * fresh * 1.3;
		float path = exp(-pow((D - ring + 0.10) / 0.010, 2.0)) * 0.16;                               // where the ring is going to be
		float a = band * groove * done;
		float front = step(0.0, W);
		vec3 halo = vec3(0.16, 0.34, 0.85) * exp(-max(length(q) - 1.0, 0.0) * 2.6) * 0.30 * step(1.0, length(q));
		col += halo * show;
		col = mix(col, metal, a * (1.0 - front) * show) + vec3(0.5, 0.7, 1.0) * path * (1.0 - done) * (1.0 - front) * show;
		vec2 tuv = q / 2.2 + 0.5;
		if (all(greaterThan(tuv, vec2(0.0))) && all(lessThan(tuv, vec2(1.0)))) {
			vec4 t = texture(planet, tuv);
			col = mix(col, t.rgb, t.a * show);
		}
		col = mix(col, metal, a * front * show) + vec3(0.5, 0.7, 1.0) * path * (1.0 - done) * front * show;
		float ang = START + progress * TAU;
		vec2 on = vec2(cos(ang), sin(ang) * SQUASH) * ring * 0.93;
		vec2 at = vec2(on.x * c - on.y * s, on.x * s + on.y * c);
		float depth = sin(ang) > 0.0 ? 1.0 : smoothstep(0.94, 1.02, length(at));                    // hidden while it is behind the planet
		vec2 k = abs(q - at);
		float pulse = 1.0 + 0.10 * sin(now * 9.0) * step(progress, 0.999) + flash * 1.6;
		float star = 1.0 - smoothstep(0.62 - aa * 8.0, 0.62 + aa * 8.0, pow(sqrt(k.x) + sqrt(k.y), 2.0) / pulse);
		float d = length(q - at);
		col += (vec3(0.45, 0.68, 1.0) * exp(-d * d / 0.10) * 0.55 + vec3(1.0, 0.85, 0.6) * exp(-d * 9.0) * 0.6) * depth * show * (1.0 + flash * 2.0);
		col = mix(col, vec3(1.0, 0.94, 0.80), star * depth * show);
		// the ring closing sends one wave of light outwards
		float wave = length(q) - (1.0 - flash) * 9.0;
		col += vec3(0.45, 0.68, 1.0) * exp(-wave * wave * 3.0) * flash * flash * 0.55 * show;
		col += vec3(0.55, 0.75, 1.0) * exp(-length(q) * 0.7) * pow(flash, 3.0) * 0.8 * show;
	}
	float alpha = cover;
	if (open > 0.0) {
		vec2 e = p * vec2(1.0, 1.0);
		float ang = atan(e.y, e.x);
		float rough = (vnoise(vec2(ang * 5.0, now * 1.4)) + vnoise(vec2(ang * 5.0 + TAU * 5.0, now * 1.4))) * 0.045 + vnoise(e * 26.0 + now) * 0.030;
		float edge = length(e) - open + rough;
		alpha *= smoothstep(-0.004, 0.012, edge);
		col += vec3(0.55, 0.80, 1.0) * exp(-max(edge, 0.0) * 24.0) * 1.3 + vec3(0.9, 0.96, 1.0) * exp(-max(edge, 0.0) * 120.0);
	}
	// fine grain, so the dark never shows bands
	col += (hash(px + fract(now) * 91.0) - 0.5) / 160.0;
	COLOR = vec4(col, alpha);
}
