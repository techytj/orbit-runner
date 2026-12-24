shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap;
// Grass blades: sway in the wind and lean away from the hero.
uniform vec3 hero = vec3(0.0, -999.0, 0.0);
uniform vec3 root : source_color = vec3(0.16, 0.26, 0.10);
uniform vec3 tip : source_color = vec3(0.56, 0.70, 0.36);
varying float h;
varying float shade;
void vertex() {
	h = UV.y;
	vec3 at = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	shade = INSTANCE_CUSTOM.x;
	float gust = sin(TIME * 1.7 + at.x * 0.35 + at.z * 0.2) * 0.5 + sin(TIME * 3.9 + at.x * 1.3) * 0.25 + 0.35;
	vec3 push = at - hero;
	float near = clamp(1.0 - length(push) / 1.3, 0.0, 1.0);
	push.y = 0.0;
	vec3 bend = vec3(gust * 0.10, 0.0, gust * 0.03) + normalize(push + vec3(1e-4)) * near * 0.40;
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz + bend * h * h;
	w.y -= dot(bend, bend) * h * 0.6;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(w, 1.0)).xyz;
	NORMAL = normalize(mix(NORMAL, vec3(0.0, 1.0, 0.0), 0.75));
}
void fragment() {
	vec3 c = mix(root, tip, h * h * 0.8 + h * 0.2);
	ALBEDO = c * mix(vec3(0.65, 0.85, 0.95), vec3(1.35, 1.12, 0.72), shade);
	ROUGHNESS = 0.75;
	SPECULAR = 0.25;
	BACKLIGHT = tip * h * 0.55;
	AO = mix(0.35, 1.0, h);
	AO_LIGHT_AFFECT = 0.6;
}
