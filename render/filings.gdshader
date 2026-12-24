shader_type spatial;
render_mode cull_disabled;
// Iron filings standing on end along the pull. They lean to the hero when he carries the Magnet.
uniform vec3 hero = vec3(1e6);
uniform float awake = 0.35;
uniform vec3 pull_col : source_color = vec3(0.62, 0.26, 1.0);
varying float up;
varying float near;
void vertex() {
	up = UV.y;
	vec3 root = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	vec3 to = hero - root;
	near = (1.0 - smoothstep(0.8, 4.5, length(to))) * awake;
	vec3 p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float shiver = sin(TIME * 26.0 + root.x * 17.0 + root.z * 31.0) * 0.012 * (0.3 + near * 2.0);
	p += normalize(to + vec3(1e-4)) * near * up * up * 0.26 + vec3(shiver, 0.0, shiver) * up;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(p, 1.0)).xyz;
}
void fragment() {
	ALBEDO = mix(vec3(0.055, 0.055, 0.075), vec3(0.30, 0.28, 0.36), up);
	METALLIC = 0.95; ROUGHNESS = 0.30;
	EMISSION = pull_col * pow(up, 3.0) * (0.10 + near * 2.4);
}
