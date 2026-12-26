shader_type spatial;
render_mode unshaded, blend_mix, cull_back, shadows_disabled, fog_disabled, depth_draw_never;
// The storm that keeps a world locked: slow cloud in its own colour with lightning in it, a burning rim, and a lock
// written in light on the side that faces the eye. It flares as the beams land and flies apart at the end.
uniform vec3 tint : source_color = vec3(0.45, 0.80, 1.0);
uniform float hit = 0.0;
uniform float burst = 0.0;
uniform float lock = 1.0;
varying vec3 at;
float h3(vec3 p) { p = fract(p * 0.1031); p += dot(p, p.zyx + 31.32); return fract((p.x + p.y) * p.z); }
float vn(vec3 p) {
	vec3 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1, 0, 0)), f.x), mix(h3(i + vec3(0, 1, 0)), h3(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(h3(i + vec3(0, 0, 1)), h3(i + vec3(1, 0, 1)), f.x), mix(h3(i + vec3(0, 1, 1)), h3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
float fbm(vec3 p) { return vn(p) * 0.52 + vn(p * 2.1 + 7.0) * 0.28 + vn(p * 4.3 + 3.0) * 0.14 + vn(p * 8.7) * 0.06; }
float box(vec2 p, vec2 b, float r) { vec2 q = abs(p) - b + r; return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r; }
float padlock(vec2 p) {
	float body = box(p + vec2(0.0, 0.075), vec2(0.135, 0.105), 0.03);
	float key = min(length(p + vec2(0.0, 0.055)) - 0.030, box(p + vec2(0.0, 0.10), vec2(0.011, 0.040), 0.008));
	vec2 q = p - vec2(0.0, 0.065);
	float bow = max(abs(length(q) - 0.088) - 0.020, -q.y);
	bow = min(bow, box(vec2(abs(p.x) - 0.088, p.y - 0.045), vec2(0.020, 0.030), 0.0));
	return min(max(body, -key), bow);
}
void vertex() { at = normalize(VERTEX); VERTEX += NORMAL * burst * 1.6; }
void fragment() {
	float face = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float t = TIME * 0.16;
	float a = t * (1.0 - at.y * at.y);                      // the middle turns faster than the poles
	vec3 p = vec3(at.x * cos(a) - at.z * sin(a), at.y * 1.7, at.x * sin(a) + at.z * cos(a)) * 2.4;
	vec3 warp = vec3(fbm(p + t), fbm(p + 5.2 - t), fbm(p + 9.1));
	float cloud = smoothstep(0.30, 0.74, fbm(p + warp * 2.2));
	float vein = pow(1.0 - abs(fbm(p * 1.5 + warp * 1.4 + 20.0) * 2.0 - 1.0), 22.0);
	float bolt = vein * (0.25 + 2.6 * pow(vn(vec3(at.xy * 1.6, TIME * 1.9)), 5.0) + hit * 3.0);
	float rim = pow(1.0 - face, 2.6);
	vec3 col = tint * (0.05 + cloud * 0.42) + tint * tint * cloud * cloud * 0.35;
	col += mix(tint, vec3(1.0), 0.6) * bolt * 1.5 + mix(tint, vec3(1.0), 0.25) * rim * 1.7 + tint * hit * 0.5;
	float alpha = 0.30 + cloud * 0.42 + bolt * 0.5 + rim * 0.55;
	alpha *= smoothstep(0.0, 0.16, face);                    // no hard edge against the sky
	vec3 side = normalize(cross(vec3(0.0, 1.0, 0.0), VIEW));     // square on to the eye, wherever the world hangs
	float d = padlock(vec2(dot(NORMAL, side), dot(NORMAL, cross(VIEW, side))) * 1.0);
	float ink = 1.0 - smoothstep(0.0, fwidth(d) * 1.3, d);
	float halo = exp(-max(d, 0.0) * 17.0);
	float beat = 0.82 + 0.18 * sin(TIME * 2.2);
	col = mix(col, tint * 0.10, halo * 0.55 * lock) + (mix(tint, vec3(1.0), 0.72) * ink * 1.35 + tint * halo * 0.40) * beat * lock;
	alpha = max(alpha, max(ink, halo * 0.6) * lock);
	ALBEDO = col * (1.0 - burst);
	ALPHA = clamp(alpha, 0.0, 1.0) * (1.0 - burst);
}
