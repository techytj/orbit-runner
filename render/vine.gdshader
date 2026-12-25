shader_type spatial;
render_mode cull_disabled;
// A stem that grows along its path: UV.y is metres from the root, `grown` how far it has got.
uniform float grown = 1.0;
uniform vec3 young : source_color = vec3(0.55, 1.0, 0.35);
uniform vec3 old : source_color = vec3(0.13, 0.24, 0.08);
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
void vertex() {
	float near = grown - UV.y;
	float thick = smoothstep(0.0, 5.0, near) * 0.75 + 0.25;
	VERTEX += NORMAL * (thick - 1.0) * 0.30;
	VERTEX.z += sin(TIME * 0.9 + UV.y * 0.8) * 0.05;
}
void fragment() {
	if (UV.y > grown) discard;
	float n = texture(noise, vec2(UV.x * 2.0 + UV.y * 0.22, UV.y * 0.30)).r;
	float fresh = exp(-(grown - UV.y) * 0.30);
	ALBEDO = mix(old, young * 0.75, clamp(fresh + n * 0.35, 0.0, 1.0)) * (0.55 + n * 0.8);
	NORMAL = normalize(NORMAL + (n - 0.5) * 0.5 * TANGENT);
	ROUGHNESS = 0.55;
	EMISSION = young * (fresh * fresh * 0.9 + smoothstep(0.02, 0.0, abs(n - 0.5)) * 0.25);
	BACKLIGHT = young * 0.2;
}
