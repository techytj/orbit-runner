shader_type spatial;
render_mode cull_disabled;
// A broad leaf: UV.x along it, UV.y from the rib out to the edge.
uniform vec3 tint : source_color = vec3(0.35, 0.85, 0.35);
uniform float glow = 0.3;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
void fragment() {
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
	float n = texture(noise, UV * vec2(2.0, 0.7)).r;
	float rib = smoothstep(0.05, 0.015, UV.y);
	float vein = smoothstep(0.07, 0.0, abs(fract(UV.x * 9.0 - UV.y * 1.6) - 0.5) * (0.5 + UV.y)) * (1.0 - UV.y);
	float edge = smoothstep(0.90, 1.0, UV.y);
	vec3 c = mix(tint * 0.30, tint * 0.72, n) * (0.7 + 0.5 * UV.y);
	ALBEDO = mix(c, tint, clamp(rib + vein * 0.6, 0.0, 1.0) * 0.7);
	ROUGHNESS = 0.42;
	SPECULAR = 0.6;
	EMISSION = tint * glow * (rib * 0.9 + vein * 0.6 + edge * 1.4);
	BACKLIGHT = tint * 0.35;
}
