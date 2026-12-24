shader_type spatial;
render_mode cull_disabled, diffuse_burley;
// The skin of a springing cap: translucent, veined, freckled with light. It flares as it throws him.
uniform vec3 tint : source_color = vec3(1.0, 0.35, 0.45);
uniform vec3 glow : source_color = vec3(1.0, 0.75, 0.45);
uniform float hit = 0.0;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform sampler2D cells : repeat_enable, filter_linear_mipmap;
varying vec3 lp;
void vertex() { lp = VERTEX; }
void fragment() {
	float a = atan(lp.z, lp.x);
	float r = length(lp.xz);
	bool under = !FRONT_FACING || NORMAL.y < -0.2;
	float gill = 0.5 + 0.5 * sin(a * 64.0);
	float vein = pow(1.0 - texture(cells, lp.xz * 0.16 + 0.3).r, 5.0);
	float spot = smoothstep(0.62, 0.72, texture(noise, lp.xz * 0.24 + 0.7).r);
	float rim = pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 2.0);
	vec3 top = mix(tint * (0.55 + 0.5 * texture(noise, lp.xz * 0.7).r), vec3(1.0, 0.92, 0.80), spot * 0.85);
	ALBEDO = under ? mix(vec3(0.95, 0.82, 0.70), tint, 0.35) * (0.45 + 0.55 * gill) : top;
	ROUGHNESS = under ? 0.8 : mix(0.30, 0.6, spot);
	SPECULAR = 0.55;
	BACKLIGHT = tint * 0.55;
	EMISSION = glow * (vein * 0.22 + rim * 0.16 + spot * 0.14) + glow * hit * (0.5 + rim * 2.0) + (under ? glow * gill * (0.18 + hit) : vec3(0.0));
}
