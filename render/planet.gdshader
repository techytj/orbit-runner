shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled;
// The next world, far off: a cold grey stone while it is locked, itself when it wakes.
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform int kind = 1;           // 1 the comet, 2 the sun
uniform float wake = 0.0;
uniform float crack = 0.0;      // 0 to 1, how far the light has got in
varying vec3 at;
void vertex() { at = VERTEX; }
float tri(vec3 p, float s) {
	vec3 w = pow(abs(normalize(p)), vec3(4.0)); w /= w.x + w.y + w.z;
	return texture(noise, p.zy * s).r * w.x + texture(noise, p.xz * s).r * w.y + texture(noise, p.xy * s).r * w.z;
}
void fragment() {
	vec3 d = normalize(at);
	float n = tri(d, 0.35) * 0.6 + tri(d + 3.0, 1.1) * 0.4;
	float lit = clamp(dot(NORMAL, normalize((VIEW_MATRIX * vec4(-0.55, 0.6, 0.6, 0.0)).xyz)), 0.0, 1.0);
	vec3 dead = mix(vec3(0.05, 0.06, 0.09), vec3(0.24, 0.27, 0.34), n) * (0.25 + lit * 1.1);
	vec3 hot = kind == 1 ? vec3(0.35, 0.90, 1.0) : vec3(1.0, 0.62, 0.20);
	float vein = smoothstep(0.05, 0.0, abs(tri(d + 9.0, 0.55) - 0.5)) * smoothstep(0.0, 1.0, crack * 1.3 - n * 0.3);
	vec3 alive = kind == 1
		? mix(vec3(0.05, 0.24, 0.42), mix(vec3(0.35, 0.75, 0.92), vec3(0.95, 0.99, 1.0), smoothstep(0.5, 0.65, n)), smoothstep(0.38, 0.52, n)) * (0.15 + lit * 1.25)
		: mix(vec3(1.0, 0.34, 0.06), vec3(1.0, 0.92, 0.60), smoothstep(0.35, 0.65, tri(d + vec3(TIME * 0.02), 0.6))) * 1.5;
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	ALBEDO = mix(dead + hot * vein * (1.6 + 0.5 * sin(TIME * 3.0)), alive, wake) + hot * rim * (0.25 + wake * 0.9);
}
