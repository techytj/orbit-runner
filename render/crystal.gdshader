shader_type spatial;
// Crystal: dark glassy faces with light trapped inside, brighter where you look straight in.
uniform vec3 tint : source_color = vec3(0.25, 0.75, 1.0);
uniform float glow = 1.0;
varying vec3 lp;
void vertex() { lp = VERTEX; }
float hash(vec3 p) { p = fract(p * 0.1031); p += dot(p, p.zyx + 31.32); return fract((p.x + p.y) * p.z); }
float n3(vec3 p) {
	vec3 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
void fragment() {
	float face = max(dot(NORMAL, VIEW), 0.0);
	// step a little way inside for depth
	vec3 inwards = (inverse(MODEL_MATRIX) * INV_VIEW_MATRIX * vec4(-VIEW, 0.0)).xyz;
	float veins = 0.0;
	for (int i = 0; i < 3; i++) {
		vec3 p = lp + inwards * float(i) * 0.06;
		veins += smoothstep(0.52, 0.80, n3(p * vec3(9.0, 3.5, 9.0) + float(i) * 5.0)) * (1.0 - float(i) * 0.25);
	}
	ALBEDO = tint * 0.10 + 0.02;
	ROUGHNESS = 0.06 + n3(lp * 14.0) * 0.12;
	SPECULAR = 0.9;
	METALLIC = 0.15;
	EMISSION = tint * (0.10 + pow(face, 1.6) * 0.38 + veins * 0.55) * glow + mix(tint, vec3(1.0), 0.5) * pow(1.0 - face, 4.0) * 0.30 * glow;
}
