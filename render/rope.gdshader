shader_type spatial;
render_mode cull_back;
// A three-strand rope laid along 24 points that move.
uniform vec3 pts[24];
uniform float len = 7.0;
uniform float rad = 0.066;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform vec3 pale : source_color = vec3(0.62, 0.50, 0.34);
uniform vec3 dark : source_color = vec3(0.20, 0.135, 0.08);
varying float lay;
varying float down;
vec3 along(float u) {
	float f = clamp(u, 0.0, 1.0) * 23.0; int i = int(min(floor(f), 22.0)); float k = f - float(i);
	vec3 a = pts[max(i - 1, 0)]; vec3 b = pts[i]; vec3 c = pts[i + 1]; vec3 d = pts[min(i + 2, 23)];
	return 0.5 * (2.0 * b + (c - a) * k + (2.0 * a - 5.0 * b + 4.0 * c - d) * k * k + (3.0 * b - a - 3.0 * c + d) * k * k * k);
}
void vertex() {
	float u = UV.y;
	vec3 at = along(u);
	vec3 t = normalize(along(min(u + 0.012, 1.0)) - along(max(u - 0.012, 0.0)) + vec3(0.0, -1e-5, 0.0));
	vec3 s = normalize(cross(t, vec3(0.0, 0.0, 1.0)) + vec3(1e-5, 0.0, 0.0));
	vec3 b = cross(s, t);
	float a = UV.x * TAU;
	down = u * len;
	float in_knot = clamp((u - 0.930) * len / 0.155, -1.0, 1.0);
	float knot = sqrt(1.0 - in_knot * in_knot);      // a round, tight knot, its turns lying almost flat
	lay = a + down * 11.0 + sin(in_knot * 1.5708) * 5.0;
	float tail = smoothstep(0.945, 1.0, u);      // frayed below the knot
	float r = rad * (0.80 + 0.22 * abs(cos(lay * 1.5))) * (1.0 + knot * 1.15 + tail * (0.35 + 0.30 * sin(a * 7.0 + down * 9.0)) - 0.55 * smoothstep(0.985, 1.0, u));
	VERTEX = at + (s * cos(a) + b * sin(a)) * r;
	NORMAL = normalize(s * cos(a) + b * sin(a));
	TANGENT = t; BINORMAL = cross(NORMAL, t);
}
void fragment() {
	float strand = abs(cos(lay * 1.5));
	float groove = smoothstep(0.0, 0.55, strand);
	float fibre = texture(noise, vec2(lay * 0.9 + down * 1.5, down * 0.35 + lay * 0.12)).r;
	float fine = texture(noise, vec2(lay * 3.1, down * 1.1)).r;
	ALBEDO = mix(dark, pale, groove * (0.45 + 0.75 * fibre)) * (0.72 + 0.55 * fine);
	AO = 0.35 + 0.65 * groove;
	ROUGHNESS = 0.94;
	SPECULAR = 0.18;
	float slope = -sin(lay * 1.5) * sign(cos(lay * 1.5));
	NORMAL = normalize(NORMAL + BINORMAL * slope * 0.55 + TANGENT * (fine - 0.5) * 0.5);
	RIM = 0.25; RIM_TINT = 0.6;
	BACKLIGHT = pale * 0.12;
}
