shader_type sky;
float hash(vec3 p) { return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453); }
void sky() {
	vec3 d = EYEDIR;
	vec3 col = mix(vec3(0.035, 0.045, 0.13), vec3(0.006, 0.008, 0.028), smoothstep(-0.15, 0.7, d.y));
	col += vec3(0.42, 0.20, 0.38) * pow(clamp(1.0 - abs(d.y + 0.05), 0.0, 1.0), 9.0) * 0.30;
	vec3 q = d * 170.0;
	float h = hash(floor(q));
	float s = step(0.987, h) * smoothstep(0.42, 0.0, length(fract(q) - 0.5));
	col += s * vec3(0.8, 0.9, 1.0) * (0.4 + 2.0 * fract(h * 917.0));
	COLOR = col;
}
