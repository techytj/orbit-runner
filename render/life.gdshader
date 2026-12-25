shader_type spatial;
render_mode cull_disabled;
// Things that grow under water: they sway, more towards the tip (COLOR.a), and glow a little at the ends.
uniform vec3 base : source_color = vec3(0.5, 0.1, 0.25);
uniform vec3 tip : source_color = vec3(1.0, 0.5, 0.6);
uniform float sway = 0.12;
uniform float glow = 0.35;
uniform float fleck = 0.0;     // skin with a grain, spots and ribs, for mushrooms
varying vec3 at_;
float h31(vec3 p) { p = fract(p * vec3(0.1031, 0.1030, 0.0973)); p += dot(p, p.yxz + 33.33); return fract((p.x + p.y) * p.z); }
float n31(vec3 p) { vec3 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(mix(h31(i), h31(i + vec3(1,0,0)), f.x), mix(h31(i + vec3(0,1,0)), h31(i + vec3(1,1,0)), f.x), f.y), mix(mix(h31(i + vec3(0,0,1)), h31(i + vec3(1,0,1)), f.x), mix(h31(i + vec3(0,1,1)), h31(i + vec3(1,1,1)), f.x), f.y), f.z); }
void vertex() {
	at_ = VERTEX;
	vec3 at = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float w = COLOR.a * COLOR.a * sway;
	VERTEX.x += sin(TIME * 1.1 + at.x * 0.6 + VERTEX.y * 0.7) * w;
	VERTEX.z += cos(TIME * 0.8 + at.z * 0.5 + VERTEX.y * 0.5) * w * 0.7;
}
void fragment() {
	vec3 n = FRONT_FACING ? NORMAL : -NORMAL;
	NORMAL = n;
	ALBEDO = mix(base, tip, COLOR.a) * (0.75 + 0.25 * COLOR.r);
	ROUGHNESS = 0.62;
	EMISSION = tip * glow * smoothstep(0.45, 1.0, COLOR.a);
	BACKLIGHT = tip * 0.25;
	if (fleck > 0.0) {
		float g = n31(at_ * vec3(26.0, 5.0, 26.0)) * 0.6 + n31(at_ * 60.0) * 0.4;
		float spot = smoothstep(0.66, 0.72, n31(at_ * 5.5 + 4.0)) * step(0.33, COLOR.a) * step(COLOR.a, 0.6);
		ALBEDO = mix(ALBEDO * (0.45 + g * 0.9), vec3(0.95, 0.90, 0.80), spot * 0.75 * fleck);
		ROUGHNESS = 0.45 + g * 0.4;
	}
}
