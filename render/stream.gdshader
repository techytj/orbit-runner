shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, fog_disabled, depth_draw_never, skip_vertex_transform;
// A river of starlight from a finished level to the next world: mist in strands that wind about each other.
// UV.x runs from the crystal to the far world, UV.y across. The path is a curve worked out here, so it costs nothing to move.
uniform vec3 a;
uniform vec3 b;
uniform vec3 c;
uniform vec3 d;
uniform vec3 tint : source_color = vec3(0.5, 0.9, 1.0);
uniform float power = 1.0;
uniform float reach = 1.0;
uniform float phase = 0.0;
uniform float wide = 1.0;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
vec3 way(float t) { float s = 1.0 - t; return a * s * s * s + b * 3.0 * s * s * t + c * 3.0 * s * t * t + d * t * t * t; }
vec3 along(float t) { float s = 1.0 - t; return normalize((b - a) * s * s + (c - b) * 2.0 * s * t + (d - c) * t * t + vec3(1e-5)); }
void vertex() {
	float t = UV.x;
	vec3 p = way(t);
	vec3 f = along(t);
	vec3 side = normalize(cross(f, normalize(CAMERA_POSITION_WORLD - p)) + vec3(1e-5));
	vec3 up = cross(side, f);
	float open = smoothstep(0.0, 0.16, t) * (1.0 - 0.55 * smoothstep(0.7, 1.0, t));
	float turn = t * 15.0 + phase - TIME * 0.55;
	p += (side * sin(turn) + up * cos(turn)) * open * wide * 0.42;
	p += side * (UV.y - 0.5) * wide * mix(0.22, 1.7, open);
	VERTEX = (VIEW_MATRIX * vec4(p, 1.0)).xyz;
	NORMAL = vec3(0.0, 0.0, 1.0);
}
void fragment() {
	float t = UV.x;
	float v = abs(UV.y - 0.5) * 2.0;
	float n1 = texture(noise, vec2(t * 3.2 - TIME * 0.10 + phase, UV.y * 0.55 + phase * 0.37)).r;
	float n2 = texture(noise, vec2(t * 8.0 - TIME * 0.23, UV.y * 1.1 - phase * 0.21 + TIME * 0.02)).r;
	float bent = clamp(v + (n1 - 0.5) * 0.9, 0.0, 1.0);
	float mist = pow(1.0 - bent, 2.2) * (0.35 + 0.9 * n2);
	float thread = exp(-pow((UV.y - 0.5 + (n1 - 0.5) * 0.45) * 26.0, 2.0)) * (0.45 + 0.9 * n2);
	float lit = 1.0 - smoothstep(reach - 0.10, reach, t);
	float head = exp(-pow((t - reach + 0.06) * 26.0, 2.0)) * step(reach, 0.998);
	float ends = smoothstep(0.0, 0.03, t) * (1.0 - smoothstep(0.93, 1.0, t));
	float edge = 1.0 - smoothstep(0.75, 1.0, v);
	vec3 pale = mix(tint, vec3(0.86, 0.93, 1.0), 0.55);
	ALBEDO = (tint * mist * 0.42 + pale * thread * 0.55 + pale * head * (1.0 - v) * 1.6) * (lit + head) * ends * edge * power;
}
