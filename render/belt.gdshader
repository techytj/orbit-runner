shader_type spatial;
// The top of a moving belt: worn plates sliding past, with a bright arrow on every other one.
uniform float speed = 4.0;
uniform vec3 tint : source_color = vec3(1.0, 0.62, 0.2);
void fragment() {
	float x = UV.x - TIME * speed;
	float way = sign(speed);
	float cell = fract(x / 1.2);
	float seam = smoothstep(0.04, 0.02, min(cell, 1.0 - cell));
	float v = abs(UV.y - 0.5) * 2.0;
	float ar = fract((x * way + v * 0.55) / 1.2);
	float arrow = smoothstep(0.02, 0.05, ar) * smoothstep(0.30, 0.27, ar) * step(v, 0.62);
	ALBEDO = mix(vec3(0.10, 0.09, 0.09), vec3(0.02), seam);
	METALLIC = 0.7; ROUGHNESS = 0.45;
	EMISSION = tint * arrow * 1.5;
}
