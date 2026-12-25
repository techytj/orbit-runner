shader_type canvas_item;
render_mode unshaded;
// The opening of the game and the sky between levels, drawn as a real scene: a living planet lit by a sun
// that rises over its edge, air that scatters the light, and a ring of ice that a star lays down as it flies round.
// Space is measured in planet radii, y up, z towards the eye. The same planet, ring and star make the O of the logo.
uniform vec2 size = vec2(1920.0, 1080.0);
uniform float cover = 1.0;
uniform float open = 0.0;        // radius of the hole on to the next place, in screen heights
uniform vec2 orb = vec2(960.0, 500.0);
uniform float r = 120.0;         // the planet, in pixels
uniform float progress = 0.0;    // how much of the ring is drawn
uniform float show = 1.0;
uniform float flash = 0.0;       // 1 the moment the ring closes
uniform float now = 0.0;
uniform float day = 1.0;         // 0 the sun is behind the planet, 1 it is over the eye's left shoulder
uniform float neat = 0.0;        // 1 as plain and thin as the ring in the logo
uniform float bars = 0.0;        // the black bands of a film
uniform float detail = 1.0;
uniform vec3 tint : source_color = vec3(0.42, 0.66, 1.0);
const float TILT = 0.42;
const float SQUASH = 0.27;
const float START = 0.62;

float hash(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float hash3(vec3 p) { p = fract(p * 0.1031); p += dot(p, p.zyx + 31.32); return fract((p.x + p.y) * p.z); }
float vnoise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
float fbm(vec2 p) { float a = 0.5, s = 0.0; for (int i = 0; i < 5; i++) { s += a * vnoise(p); p = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * p * 2.03 + 7.1; a *= 0.5; } return s; }
float noise3(vec3 p) {
	vec3 i = floor(p), f = fract(p);
	f = f * f * f * (f * (f * 6.0 - 15.0) + 10.0);
	vec2 e = vec2(0.0, 1.0);
	return mix(mix(mix(hash3(i), hash3(i + e.yxx), f.x), mix(hash3(i + e.xyx), hash3(i + e.yyx), f.x), f.y),
		mix(mix(hash3(i + e.xxy), hash3(i + e.yxy), f.x), mix(hash3(i + e.xyy), hash3(i + e.yyy), f.x), f.y), f.z);
}
float fbm3(vec3 p, int n) {
	float a = 0.5, s = 0.0;
	for (int i = 0; i < n; i++) { s += a * noise3(p); p = vec3(0.8 * p.x + 0.6 * p.z, p.y, -0.6 * p.x + 0.8 * p.z) * 2.02 + 3.7; p.yz = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * p.yz; a *= 0.52; }
	return s;
}

vec3 stars(vec2 p, float n, float bright) {
	vec2 g = p * n, i = floor(g);
	float h = hash(i);
	if (h < 0.74) return vec3(0.0);
	vec2 c = vec2(hash(i + 3.1), hash(i + 8.7)) * 0.7 + 0.15;
	float d = length(g - i - c) * size.y / n;
	float big = pow((h - 0.74) / 0.26, 7.0);
	float tw = 0.78 + 0.22 * sin(now * (1.2 + h * 5.0) + h * 90.0);
	float glow = exp(-d * d / (0.7 + 3.0 * big)) + big * 0.22 / (1.0 + d * d * 0.05) * exp(-d * 0.10);
	return mix(vec3(0.58, 0.74, 1.0), vec3(1.0, 0.82, 0.62), hash(i + 1.7)) * glow * tw * bright * (0.45 + 2.6 * big);
}

// Clouds of gas far away: folded twice so they curl, with dark dust in front.
vec3 deep(vec2 p, float wide) {
	vec2 w = vec2(fbm(p * 1.3 + now * 0.004), fbm(p * 1.3 + 5.2 - now * 0.003));
	float a = fbm(p * 1.9 + w * 2.3 + 1.7);
	float b = fbm(p * 3.4 - w * 1.9 + 8.3);
	float lane = exp(-pow((p.x * 0.50 + p.y * 0.95 + (w.x - 0.5) * 1.1) / 0.42, 2.0));
	vec3 c = vec3(0.0035, 0.0055, 0.016);
	c += tint * vec3(0.10, 0.12, 0.22) * pow(a, 2.4) * (0.35 + lane * 1.5);
	c += vec3(0.30, 0.09, 0.26) * pow(max(a * b * 2.2 - 0.22, 0.0), 1.6) * lane * 0.9;
	c += mix(tint, vec3(1.0, 0.75, 0.55), b) * pow(max(b - 0.42, 0.0) * 2.0, 3.0) * lane * 0.55;
	c *= 1.0 - 0.72 * smoothstep(0.50, 0.74, fbm(p * 2.6 + w * 1.4 + 20.0)) * lane;
	vec3 s = stars(p, 34.0, 0.75) + stars(p * 1.01 + 4.0, 13.0, 1.2) + stars(p + 9.0, 78.0, 0.42) * (0.4 + 1.6 * lane);
	return c + s * wide;
}

float bands(float d, float ang) {      // how thick the ring is at a distance from the planet
	float in_ = mix(1.27, 1.33, neat), out_ = mix(2.02, 1.55, neat);
	float t = (d - in_) / (out_ - in_);
	if (t < 0.0 || t > 1.0) return 0.0;
	float v = 0.30 + 0.70 * vnoise(vec2(t * 9.0, 2.0));
	v *= 0.62 + 0.38 * vnoise(vec2(t * 46.0, 7.0));
	v *= 0.80 + 0.20 * vnoise(vec2(t * 170.0, 3.0));
	v *= 1.0 - 0.93 * exp(-pow((t - 0.64) / 0.028, 2.0));      // the great gap
	v *= 1.0 - 0.60 * exp(-pow((t - 0.86) / 0.010, 2.0));
	return v * smoothstep(0.0, 0.05, t) * (1.0 - smoothstep(0.96, 1.0, t));
}

vec3 film(vec3 x) { return clamp((x * (2.51 * x + 0.03)) / (x * (2.43 * x + 0.59) + 0.14), 0.0, 1.0); }

void fragment() {
	vec2 px = UV * size;
	vec2 p = (px - size * 0.5) / size.y;
	p.y = -p.y;
	vec2 q = (px - orb) / r;
	q.y = -q.y;
	vec2 far = p + (orb / size - 0.5) * vec2(-0.05, 0.05);      // the stars hang back as the planet moves
	vec3 col = deep(far * (1.0 + 0.05 * (1.0 - day)), 1.0);
	float dq = length(q);

	// the sun comes round from behind the planet's edge
	float turn = mix(2.62, 0.72, smoothstep(0.0, 1.0, day));
	vec2 from = normalize(vec2(-0.70, 0.66));
	vec3 L = normalize(vec3(from * sin(turn), cos(turn)));
	vec3 sunlight = mix(vec3(1.0, 0.74, 0.50), vec3(1.0, 0.95, 0.88), smoothstep(0.15, 0.7, day));

	float ct = cos(TILT), st = sin(TILT);
	float lean = sqrt(1.0 - SQUASH * SQUASH);
	vec3 pole = vec3(-st * lean, ct * lean, SQUASH);

	if (show > 0.001) {
		vec3 scene = col;
		float aa = 1.4 / r;
		// ---- the planet
		float disc = 1.0 - smoothstep(1.0 - aa, 1.0 + aa * 0.4, dq);
		vec3 ball = vec3(0.0);
		if (disc > 0.0) {
			vec3 n = vec3(q, sqrt(max(1.0 - dq * dq, 0.0)));
			float a = now * 0.028;
			vec3 m = vec3(n.x * ct + n.y * st, -n.x * st + n.y * ct, n.z);
			m = vec3(m.x * cos(a) + m.z * sin(a), m.y, -m.x * sin(a) + m.z * cos(a));
			int fine = r > 260.0 ? 7 : r > 110.0 ? 6 : 5;
			vec3 warp = vec3(fbm3(m * 1.7 + 2.0, 4), fbm3(m * 1.7 + 11.0, 4), fbm3(m * 1.7 + 23.0, 3)) - 0.5;
			float sea = fbm3(m * 2.1 + warp * 1.5, fine);
			vec3 cp = m * vec3(2.2, 3.4, 2.2) + warp * 2.8 + vec3(now * 0.012, 0.0, 0.0);
			float cloud = fbm3(cp, fine);
			vec3 lm = vec3(L.x * ct + L.y * st, -L.x * st + L.y * ct, L.z);
			lm = vec3(lm.x * cos(a) + lm.z * sin(a), lm.y, -lm.x * sin(a) + lm.z * cos(a));
			float higher = fbm3(cp + lm * 0.16, fine - 1);      // the cloud between here and the sun
			float c = smoothstep(0.47, 0.72, cloud) * (1.0 - 0.80 * neat);
			float relief = clamp((cloud - higher) * 4.5, -0.6, 0.7);
			float shade = 1.0 - 0.55 * smoothstep(0.48, 0.74, higher) * (1.0 - c);
			float nl = dot(n, L);
			float lit = smoothstep(-0.10, 0.34, nl) * max(nl * 0.88 + 0.12, 0.0);
			vec3 water = mix(vec3(0.010, 0.050, 0.210), vec3(0.030, 0.230, 0.560), smoothstep(0.38, 0.62, sea));
			water = mix(water, vec3(0.13, 0.52, 0.72), smoothstep(0.60, 0.74, sea));
			vec3 skin = water * shade;
			skin = mix(skin, vec3(0.86, 0.94, 1.0) * (0.92 + relief), c * 0.88);
			vec3 h = normalize(L + vec3(0.0, 0.0, 1.0));
			float gleam = pow(max(dot(n, h), 0.0), 90.0) * 1.8 + pow(max(dot(n, h), 0.0), 14.0) * 0.16;
			// the ring throws its shadow across the globe
			float along = -dot(n, pole) / (abs(dot(L, pole)) < 0.001 ? 0.001 : dot(L, pole));
			if (along > 0.0) {
				vec3 hit = n + L * along;
				float ha = mod(START - atan(dot(hit, vec3(-st * SQUASH, ct * SQUASH, -lean)), dot(hit, vec3(ct, st, 0.0))), TAU) / TAU;
				lit *= 1.0 - 0.72 * bands(length(hit), 0.0) * (progress >= 0.999 ? 1.0 : 1.0 - step(progress, ha));
			}
			ball = skin * sunlight * lit * 1.75 + sunlight * gleam * (1.0 - c) * lit * shade;
			ball *= mix(vec3(1.0), vec3(1.25, 0.62, 0.36), exp(-pow((nl - 0.05) / 0.11, 2.0)) * 0.75);      // sunset along the edge of night
			// night: veins of light under the sea, and a cold glow at the poles
			float dark = 1.0 - smoothstep(-0.18, 0.10, nl);
			float vein = pow(1.0 - abs(fbm3(m * 5.0 + warp * 2.0, 4) * 2.0 - 0.98), 26.0) * smoothstep(0.44, 0.60, sea);
			ball += vec3(0.20, 0.75, 1.0) * vein * dark * (1.0 - c * 0.8) * 0.75;
			ball += vec3(0.004, 0.010, 0.026) * (0.6 + sea);
			float north = abs(dot(n, pole));
			ball += vec3(0.10, 0.85, 0.55) * exp(-pow((north - 0.86 - warp.x * 0.10) / 0.035, 2.0)) * dark * (0.35 + 0.65 * noise3(m * 9.0 + now * 0.25)) * 0.22;
			// air, thick towards the edge
			float edge = pow(1.0 - n.z, 3.2);
			float air = smoothstep(-0.32, 0.40, nl);
			ball += mix(vec3(1.0, 0.38, 0.14), vec3(0.26, 0.60, 1.0), smoothstep(-0.12, 0.28, nl)) * edge * air * 1.35;
			ball += vec3(0.55, 0.82, 1.0) * pow(1.0 - n.z, 9.0) * air * 0.9;
		}
		// the thin shell of air outside it, blazing where the sun is just behind
		float up = max(dq - 1.0, 0.0);
		vec3 rim = vec3(q / max(dq, 0.001), 0.0);
		float side = dot(rim, vec3(from, 0.0));
		float behind = smoothstep(0.25, -0.75, L.z);
		float sunny = mix(smoothstep(-0.35, 0.65, dot(rim, L)), pow(max(side * 0.5 + 0.5, 0.0), 7.0) + 0.05, behind);
		vec3 halo = (vec3(0.24, 0.56, 1.0) * exp(-up * 17.0) * 0.62 + vec3(0.62, 0.86, 1.0) * exp(-up * 70.0) * 0.8) * sunny * (1.0 + behind * 0.9);
		halo += vec3(1.0, 0.48, 0.20) * exp(-up * 34.0) * behind * pow(max(side * 0.5 + 0.5, 0.0), 26.0) * 1.8;

		// ---- the ring
		float U = q.x * ct + q.y * st, W = -q.x * st + q.y * ct, V = W / SQUASH;
		float D = length(vec2(U, V));
		float ang = atan(V, U);
		float gone = mod(START - ang, TAU) / TAU;      // how long ago the star went by here
		float drawn = progress >= 0.999 ? 1.0 : 1.0 - smoothstep(progress - 0.004, progress + 0.001, gone);
		float ago = progress - gone;
		float fresh = drawn * exp(-max(ago, 0.0) * 15.0) * (1.0 - smoothstep(0.9, 1.0, progress) * step(1.0, progress));
		bool front = W < 0.0;
		vec3 P = vec3(q, front ? -V * lean : -V * lean);
		float body = bands(D, ang);
		// it fans out from the star: a thread at first, the whole width a little way behind
		float width = mix(0.02, 0.46, smoothstep(0.0, 0.085, ago));
		if (progress < 0.9995) body *= (1.0 - smoothstep(width * 0.7, width, abs(D - 1.68))) * smoothstep(0.0, 0.05, gone);
		float spin = ang + now * 0.05 / (D * sqrt(D));
		float close = smoothstep(90.0, 420.0, r);
		float grit = mix(0.85, 0.35 + 1.1 * vnoise(vec2(spin * 260.0, D * 150.0)), close * detail);
		float b = dot(P, L);
		float miss = sqrt(max(dot(P, P) - b * b, 0.0));
		float eclipse = b < 0.0 ? smoothstep(0.93, 1.05, miss) : 1.0;
		float through = pow(max(dot(normalize(P), -L) * 0.5 + 0.5, 0.0), 2.0);
		vec3 ice = mix(vec3(0.66, 0.82, 1.0), vec3(1.0, 0.76, 0.46), smoothstep(1.42, mix(1.86, 1.50, neat), D + 0.05 * vnoise(vec2(D * 30.0, 1.0))));
		float light = 0.22 + 0.95 * smoothstep(-0.7, 0.7, L.z) + 1.5 * behind * pow(max(side * 0.5 + 0.5, 0.0), 3.0);
		vec3 rings = ice * sunlight * grit * light * (0.03 + 0.97 * eclipse);
		// single stones that catch the sun
		vec2 cell = vec2(floor(spin * 420.0), floor(D * 170.0));
		float glint = pow(hash(cell), 60.0) * pow(0.5 + 0.5 * sin(now * 2.6 + hash(cell + 4.0) * 60.0), 6.0);
		rings += vec3(1.0, 0.95, 0.86) * glint * 7.0 * eclipse * close * detail;
		// newly laid: white hot, cooling through gold
		rings += mix(vec3(1.0, 0.50, 0.16), vec3(1.0, 0.92, 0.72), fresh) * fresh * 3.4 * (0.5 + 0.9 * grit);
		float solid = clamp(body * 1.25, 0.0, 1.0) * drawn;
		// sparks thrown wide of the ring behind the star
		float wake = drawn * exp(-max(ago, 0.0) * 26.0) * exp(-pow((D - 1.62) / (0.10 + max(ago, 0.0) * 3.0), 2.0));
		vec2 sc = vec2(ang * 90.0, D * 42.0);
		float spark = pow(hash(floor(sc)), 26.0) * exp(-dot(fract(sc) - 0.5, fract(sc) - 0.5) * 26.0);
		vec3 dusting = vec3(1.0, 0.72, 0.36) * wake * (0.22 + spark * 9.0) * step(progress, 0.9995);
		// a wave of light runs out through the plane as it closes
		float reach = 1.0 + (1.0 - flash) * 5.5;
		vec3 wave = (vec3(0.65, 0.86, 1.0) * exp(-pow((D - reach) / (0.05 + 0.20 * (1.0 - flash)), 2.0)) * 1.5
			+ vec3(1.0, 0.80, 0.50) * exp(-pow((D - reach * 0.93) / 0.30, 2.0)) * 0.35) * flash * flash;
		float blaze = body * flash * flash * 2.2;

		// put together from the back to the front
		scene *= 1.0 - 0.75 * exp(-up * 5.0) * smoothstep(0.0, 0.4, sunny) * 0.4;
		if (!front) scene = mix(scene, rings, solid * 0.94) + dusting + wave + ice * blaze;
		scene += halo * (1.0 - disc);
		scene = mix(scene, ball, disc);
		if (front) scene = mix(scene, rings, solid * 0.94) + dusting + wave + ice * blaze;

		// ---- the star that draws it
		float at = START - TAU * progress;
		vec2 so = vec2(cos(at), sin(at)) * mix(1.70, 1.50, neat);
		vec2 sp = vec2(so.x * ct - so.y * SQUASH * st, so.x * st + so.y * SQUASH * ct);
		float hid = so.y > 0.0 ? smoothstep(0.93, 1.03, length(sp)) : 1.0;
		vec2 d = (q - sp) * mix(1.0, 1.0, neat);
		float dd = length(d);
		float pulse = 1.0 + 0.06 * sin(now * 9.0) + flash * 1.6;
		float point = 0.0020 / (dd * dd + 0.0012) + 0.05 / (dd + 0.09) * exp(-dd * 2.2);
		float arms = 0.0011 / (abs(d.x) + 0.0035) * exp(-abs(d.y) * 6.5) + 0.0011 / (abs(d.y) + 0.0035) * exp(-abs(d.x) * 6.5);
		float shape = smoothstep(0.34, 0.0, pow(abs(d.x), 0.55) + pow(abs(d.y), 0.55) - 0.24);
		vec3 star = vec3(1.0, 0.80, 0.46) * (point * 0.8 + arms) * pulse + vec3(1.0, 0.95, 0.82) * shape * 1.6;
		star += vec3(1.0, 0.62, 0.30) * exp(-abs(d.y) * 60.0) * exp(-abs(d.x) * 1.1) * 0.35 * (1.0 - neat);      // the streak a film lens makes
		scene += star * hid;

		// ---- the sun over the edge, and what it does to the lens
		float peek = smoothstep(0.0, 0.62, day);
		vec2 sun = from * mix(0.985, 3.4, peek * peek);
		vec2 e = q - sun;
		float ed = length(e);
		float bright = behind * smoothstep(0.02, 0.16, day) * (0.25 + 0.75 * smoothstep(0.02, 0.35, day));
		float mask = mix(1.0, 0.10, disc);
		float ray = atan(e.y, e.x);
		float rays = 0.55 + 0.45 * vnoise(vec2(ray * 9.0, now * 0.35)) * vnoise(vec2(ray * 23.0, 4.0 - now * 0.2)) * 2.4;
		scene += vec3(1.0, 0.90, 0.74) * (0.012 / (ed * ed + 0.0022)) * mask * bright;
		scene += vec3(1.0, 0.66, 0.36) * exp(-ed * 2.6) * rays * bright * 0.85 * mix(1.0, 0.35, disc);
		scene += vec3(0.45, 0.66, 1.0) * exp(-abs(e.y) * 46.0) * exp(-abs(e.x) * 0.75) * bright * 0.55;
		vec2 mid = (size * 0.5 - orb) / r; mid.y = -mid.y;
		for (int i = 0; i < 4; i++) {
			float f = float(i);
			vec2 g = mix(sun, mid, 0.7 + f * 0.42);
			float wide = (0.05 + 0.045 * hash(vec2(f, 3.0))) * (1.0 + f * 0.4);
			float gd = length(q - g) / wide;
			scene += mix(vec3(0.3, 0.7, 1.0), vec3(1.0, 0.55, 0.3), hash(vec2(f, 9.0))) * (smoothstep(1.0, 0.8, gd) * 0.35 + exp(-pow((gd - 0.92) * 12.0, 2.0)) * 0.5) * bright * 0.07;
		}
		scene += vec3(0.60, 0.80, 1.0) * flash * flash * (0.10 + 0.55 * exp(-dq * 0.8));
		col = mix(col, scene, show);
	}

	// dust close to the lens, out of focus
	for (int i = 0; i < 2; i++) {
		float n = 3.2 + float(i) * 2.6;
		vec2 g = (p + vec2(now * (0.010 + 0.008 * float(i)), now * 0.004)) * n + float(i) * 17.0, c = floor(g);
		float h = hash(c + 40.0);
		if (h > 0.70) {
			float rr = 0.05 + 0.10 * hash(c + 2.0);
			float gd = length(g - c - 0.25 - 0.5 * vec2(hash(c + 5.0), hash(c + 6.0)));
			col += mix(tint, vec3(1.0, 0.85, 0.65), hash(c + 7.0)) * (1.0 - smoothstep(rr * 0.75, rr, gd)) * (0.6 + 0.4 * smoothstep(0.0, rr, gd)) * 0.030 * (0.6 + 0.4 * sin(now + h * 40.0));
		}
	}

	col = film(col * 1.12);
	col = pow(col, vec3(0.94));
	col *= 1.0 - 0.42 * smoothstep(0.35, 1.15, length(p * vec2(0.85, 1.1)));
	float band = 0.115 * bars;
	col *= smoothstep(band - 0.0010, band + 0.0010, 0.5 - abs(p.y));

	float alpha = cover;
	if (open > 0.0) {
		float ang2 = atan(p.y, p.x);
		float rough = (vnoise(vec2(ang2 * 5.0, now * 1.4)) + vnoise(vec2(ang2 * 5.0 + TAU * 5.0, now * 1.4))) * 0.045 + vnoise(p * 26.0 + now) * 0.030;
		float edge2 = length(p) - open + rough;
		alpha *= smoothstep(-0.004, 0.012, edge2);
		col += vec3(0.55, 0.80, 1.0) * exp(-max(edge2, 0.0) * 24.0) * 1.3 + vec3(0.9, 0.96, 1.0) * exp(-max(edge2, 0.0) * 120.0);
	}
	// fine grain, so the dark never shows bands
	col += (hash(px + fract(now * 0.37) * 191.0) - 0.5) / 110.0;
	COLOR = vec4(col, alpha);
}
