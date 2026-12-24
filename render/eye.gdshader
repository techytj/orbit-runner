shader_type spatial;
render_mode cull_back;
// A sleeper's eye. `lid` 1 is shut; `look` is where the pupil points, in the eye's own flat space.
uniform float lid = 1.0;
uniform vec2 look = vec2(0.0);
uniform vec3 iris_a : source_color = vec3(1.0, 0.55, 0.12);
uniform vec3 iris_b : source_color = vec3(0.45, 0.10, 0.02);
uniform vec3 skin : source_color = vec3(0.12, 0.20, 0.15);
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform sampler2D hide_d : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D hide_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 lp;
void vertex() { lp = normalize(VERTEX); }
void fragment() {
	vec2 p = lp.xy;
	float gap = mix(0.72, 0.0, lid);
	float upper = gap * sqrt(max(1.0 - p.x * p.x * 1.15, 0.0));
	float inside = smoothstep(0.0, 0.02, upper - abs(p.y + 0.02 * lid)) * step(0.01, gap);
	vec2 q = p - look * 0.34;
	float d = length(q);
	float ang = atan(q.y, q.x);
	float fibre = texture(noise, vec2(ang * 1.9, d * 0.55 + 0.1)).r;
	vec3 iris = mix(iris_b, iris_a, smoothstep(0.10, 0.42, d) * (0.45 + fibre * 0.9));
	iris += iris_a * pow(fibre, 3.0) * 1.8;
	float slit = smoothstep(0.02, 0.05, abs(q.x) * 2.7 + max(abs(q.y) - 0.30, 0.0) * 3.0 - 0.045);
	float ring = smoothstep(0.50, 0.44, d);
	vec3 white = vec3(0.80, 0.70, 0.52) * (0.55 + 0.45 * texture(noise, p * 0.5).r);
	vec3 ball = mix(white, iris * slit, ring) * (1.0 - 0.5 * smoothstep(0.40, 0.47, d) * ring);
	ball *= smoothstep(-0.02, 0.22, upper - abs(p.y));      // the lid's shadow
	vec2 hu = lp.xy * 1.7;
	vec3 hide = texture(hide_d, hu).rgb * skin * 2.6;
	float fold = 0.65 + 0.35 * sin((abs(p.y) - upper) * 34.0) * exp(-(abs(p.y) - upper) * 5.0);
	ALBEDO = mix(hide * fold, ball, inside);
	EMISSION = ball * inside * vec3(1.5) * ring * slit * (1.0 - lid);
	ROUGHNESS = mix(0.72, 0.06, inside);
	SPECULAR = mix(0.35, 0.8, inside);
	NORMAL_MAP = mix(texture(hide_n, hu).rgb, vec3(0.5, 0.5, 1.0), inside);
	NORMAL_MAP_DEPTH = 1.4;
}
