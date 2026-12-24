shader_type spatial;
render_mode cull_disabled;
// Things that grow under water: they sway, more towards the tip (COLOR.a), and glow a little at the ends.
uniform vec3 base : source_color = vec3(0.5, 0.1, 0.25);
uniform vec3 tip : source_color = vec3(1.0, 0.5, 0.6);
uniform float sway = 0.12;
uniform float glow = 0.35;
void vertex() {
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
}
