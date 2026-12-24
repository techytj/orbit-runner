shader_type spatial;
render_mode cull_disabled, depth_draw_never, shadows_disabled, specular_schlick_ggx;
// The surface from above: it mirrors the sky at a glance and shows the bed when you look down into it.
#include "res://render/water.gdshaderinc"
varying vec3 wp;
varying float zz;
void vertex() {
	zz = UV.y;
	float e = 0.12;
	float edge = smoothstep(-9.5, 1.5, zz);
	float h = live(UV.x).r * edge + swell(UV.x, zz, TIME);
	float hx = live(UV.x + e).r * edge + swell(UV.x + e, zz, TIME);
	float hz = live(UV.x).r * smoothstep(-9.5, 1.5, zz + e) + swell(UV.x, zz + e, TIME);
	VERTEX.y = level + h;
	NORMAL = normalize(vec3(-(hx - h) / e, 1.0, -(hz - h) / e));
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	vec2 p = vec2(UV.x, zz);
	float t = TIME;
	float n0 = texture(noise, p * 0.11 + vec2(t * 0.018, t * 0.012)).r + texture(noise, p * 0.31 - vec2(t * 0.030, -t * 0.021)).r * 0.6;
	float nx = texture(noise, (p + vec2(0.10, 0.0)) * 0.11 + vec2(t * 0.018, t * 0.012)).r + texture(noise, (p + vec2(0.10, 0.0)) * 0.31 - vec2(t * 0.030, -t * 0.021)).r * 0.6;
	float nz = texture(noise, (p + vec2(0.0, 0.10)) * 0.11 + vec2(t * 0.018, t * 0.012)).r + texture(noise, (p + vec2(0.0, 0.10)) * 0.31 - vec2(t * 0.030, -t * 0.021)).r * 0.6;
	vec2 slope = vec2(nx - n0, nz - n0) * 2.6;
	vec3 n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz * (FRONT_FACING ? 1.0 : -1.0) + vec3(-slope.x, 0.0, -slope.y));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	vec3 eye = CAMERA_POSITION_WORLD;
	float mine = distance(wp, eye);
	vec2 uv = clamp(SCREEN_UV + n.xz * vec2(0.05, -0.05), vec2(0.001), vec2(0.999));
	float raw = textureLod(depth_tex, uv, 0.0).r;
	vec4 v = INV_PROJECTION_MATRIX * vec4(uv * 2.0 - 1.0, max(raw, 1e-7), 1.0);
	vec3 at = (INV_VIEW_MATRIX * vec4(v.xyz / v.w, 1.0)).xyz;
	if (distance(at, eye) < mine) {
		uv = SCREEN_UV; raw = textureLod(depth_tex, uv, 0.0).r;
		v = INV_PROJECTION_MATRIX * vec4(uv * 2.0 - 1.0, max(raw, 1e-7), 1.0);
		at = (INV_VIEW_MATRIX * vec4(v.xyz / v.w, 1.0)).xyz;
	}
	float thick = clamp(distance(at, eye) - mine, 0.0, 16.0);
	float below = max(wp.y - at.y, 0.0);
	vec3 c = textureLod(screen, uv, 0.0).rgb * exp(-absorb * 0.42 * below);
	c += (c + 0.02) * sunlight * caustic(at.xz + vec2(at.y * 0.55, at.y * 0.25), t) * exp(-below * 0.10) * 1.3 * step(1e-6, raw);
	vec3 pass = exp(-absorb * thick);
	c = c * pass + body * 1.25 * (1.0 - pass);
	float f = 0.02 + 0.98 * pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 5.0);
	float froth = texture(noise, p * 0.8 + slope * 0.2 + vec2(t * 0.03, 0.0)).r;
	float shore = smoothstep(0.42, 0.0, below) * smoothstep(0.42, 0.62, froth + 0.12 * sin(t * 1.3 + p.x * 0.7));
	float stirred = live(p.x).g * smoothstep(-3.5, 0.5, zz);
	float foam = clamp(shore * 0.75 + smoothstep(0.42 - stirred * 0.2, 0.86 - stirred * 0.2, froth) * clamp(stirred * 1.1, 0.0, 0.9), 0.0, 1.0);
	ALBEDO = vec3(0.88, 0.95, 0.97) * foam;
	EMISSION = c * (1.0 - f) * (1.0 - foam);
	ROUGHNESS = mix(0.045, 0.8, foam);
	SPECULAR = 0.5;
	ALPHA = smoothstep(0.0, 0.10, thick) * smoothstep(-10.4, -8.6, zz);
}
