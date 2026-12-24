shader_type spatial;
// Star pods and bricks. BoxMesh lays its six faces out 3 x 2, so fract() gives one face.
uniform vec3 body : source_color = vec3(0.95, 0.58, 0.14);
uniform vec3 mark : source_color = vec3(1.0, 0.93, 0.7);
uniform int kind = 0;      // 0 star pod, 1 brick, 2 empty pod
uniform float pulse = 1.0;
void fragment() {
	vec2 p = fract(UV * vec2(3.0, 2.0)) * 2.0 - 1.0;
	float edge = smoothstep(0.80, 0.86, max(abs(p.x), abs(p.y)));
	vec3 col = mix(body, body * 0.55, edge);
	vec3 glow = vec3(0.0);
	METALLIC = 0.0; ROUGHNESS = 0.45;
	if (kind == 0) {
		vec2 a = abs(p) / 0.62;
		float star = pow(a.x, 0.55) + pow(a.y, 0.55);
		float s = 1.0 - smoothstep(0.92, 1.0, star);
		col = mix(col, mark, s);
		col = mix(col, vec3(0.95, 0.66, 0.26), edge);
		glow = mark * s * (0.9 + 0.7 * sin(TIME * 3.0)) * pulse;
		METALLIC = edge * 0.8; ROUGHNESS = 0.3;
	} else if (kind == 1) {
		// cracked moonstone, with light showing through the cracks
		float c1 = abs(p.x * 0.8 + p.y * 0.5 + 0.18 * sin(p.y * 7.0));
		float c2 = abs(p.y * 0.9 - p.x * 0.4 + 0.25 + 0.15 * sin(p.x * 8.0)) + step(0.0, p.x * 0.8 + p.y * 0.5) * 2.0;
		float crack = 1.0 - smoothstep(0.02, 0.07, min(c1, c2));
		col = mix(col, vec3(0.05, 0.05, 0.12), crack);
		glow = vec3(0.45, 0.35, 1.0) * crack * (1.0 - edge) * 0.5;
		ROUGHNESS = 0.8;
	} else {
		float dots = 1.0 - smoothstep(0.08, 0.11, length(abs(p) - 0.62));
		col = mix(body * 0.5, body * 0.25, max(edge, dots));
		ROUGHNESS = 0.7;
	}
	ALBEDO = col;
	EMISSION = glow;
}
