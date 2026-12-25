shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, fog_disabled, depth_draw_never, skip_vertex_transform;
// The small stars carried along by a river of starlight, each on its own winding way.
uniform vec3 a;
uniform vec3 b;
uniform vec3 c;
uniform vec3 d;
uniform vec3 tint : source_color = vec3(0.5, 0.9, 1.0);
uniform float power = 1.0;
uniform float reach = 1.0;
uniform float wide = 1.0;
varying float shine;
varying vec3 hue;
float h(float n) { return fract(sin(n * 127.1) * 43758.5453); }
vec3 way(float t) { float s = 1.0 - t; return a * s * s * s + b * 3.0 * s * s * t + c * 3.0 * s * t * t + d * t * t * t; }
vec3 along(float t) { float s = 1.0 - t; return normalize((b - a) * s * s + (c - b) * 2.0 * s * t + (d - c) * t * t + vec3(1e-5)); }
void vertex() {
	float i = float(INSTANCE_ID) + 1.0;
	float r = h(i), q = h(i + 71.3), s = h(i + 193.7);
	float t = fract(r + TIME * mix(0.018, 0.050, q));
	vec3 f = along(t);
	vec3 p = way(t);
	vec3 side = normalize(cross(f, vec3(0.0, 1.0, 0.02)));
	vec3 up = cross(side, f);
	float open = smoothstep(0.0, 0.16, t) * (1.0 - 0.6 * smoothstep(0.7, 1.0, t));
	float turn = t * 15.0 + s * 6.283 - TIME * 0.55;
	p += (side * sin(turn) + up * cos(turn)) * open * wide * mix(0.15, 1.15, q);
	vec4 e = VIEW_MATRIX * vec4(p, 1.0);
	float far = -e.z;
	float size = mix(0.08, 0.26, s * s) * (0.6 + far * 0.026);
	float tw = 0.55 + 0.45 * sin(TIME * mix(2.0, 6.0, s) + r * 40.0);
	e.xy += VERTEX.xy * size * (0.7 + 0.5 * tw);
	VERTEX = e.xyz;
	NORMAL = vec3(0.0, 0.0, 1.0);
	shine = tw * smoothstep(0.0, 0.05, t) * (1.0 - smoothstep(0.92, 1.0, t)) * (1.0 - smoothstep(reach - 0.04, reach, t));
	hue = mix(tint, vec3(1.0, 0.96, 0.88), 0.35 + 0.5 * q);
}
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float rays = exp(-abs(p.x) * 18.0) * exp(-abs(p.y) * 3.2) + exp(-abs(p.y) * 18.0) * exp(-abs(p.x) * 3.2);
	ALBEDO = hue * (exp(-r * r * 26.0) * 1.5 + rays * 0.9 + exp(-r * r * 5.0) * 0.16) * shine * power * (1.0 - smoothstep(0.8, 1.0, r));
}
