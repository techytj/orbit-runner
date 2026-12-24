shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
// Looking into the water from the side. What is behind it is bent, dimmed with distance and lit from above.
#include "res://render/water.gdshaderinc"
uniform float back = 13.0;      // how far in the water goes
varying vec3 wp;
varying vec3 into;
varying float top_y;
varying float low;
varying float open;
void vertex() {
	low = UV2.x; open = UV2.y;
	float h = live(UV.x).r + swell(UV.x, 2.95, TIME);
	top_y = level + h;
	VERTEX.y = UV.y > 0.5 ? max(top_y, low) : low;
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	into = -normalize(mat3(MODEL_MATRIX) * NORMAL);
}
void fragment() {
	vec3 eye = CAMERA_POSITION_WORLD;
	vec3 dir = normalize(wp - eye);
	float mine = distance(wp, eye);
	float under = max(top_y - wp.y, 0.0);
	vec2 q = vec2(UV.x, wp.y);
	vec2 bend = vec2(texture(noise, q * 0.060 + vec2(TIME * 0.020, -TIME * 0.026)).r, texture(noise, q.yx * 0.066 + vec2(-TIME * 0.022, TIME * 0.018)).r) - 0.5;
	vec2 uv = SCREEN_UV;
	vec3 at; float raw; float gone = 0.0;
	for (int i = 0; i < 2; i++) {      // bent first; straight if that lands on something in front
		raw = textureLod(depth_tex, uv, 0.0).r;
		vec4 v = INV_PROJECTION_MATRIX * vec4(uv * 2.0 - 1.0, max(raw, 1e-7), 1.0);
		at = (INV_VIEW_MATRIX * vec4(v.xyz / v.w, 1.0)).xyz;
		gone = distance(at, eye) - mine;
		if (i == 0) {
			vec2 to = SCREEN_UV + bend * 0.045 * smoothstep(0.2, 5.0, gone) * smoothstep(0.0, 0.8, under);
			if (raw < 1e-6) to = SCREEN_UV + bend * 0.03;
			uv = clamp(to, vec2(0.001), vec2(0.999));
		}
	}
	if (gone < 0.0) { uv = SCREEN_UV; raw = textureLod(depth_tex, uv, 0.0).r; vec4 v = INV_PROJECTION_MATRIX * vec4(uv * 2.0 - 1.0, max(raw, 1e-7), 1.0); at = (INV_VIEW_MATRIX * vec4(v.xyz / v.w, 1.0)).xyz; gone = max(distance(at, eye) - mine, 0.0); }
	float limit = back / max(dot(dir, normalize(into)), 0.2);
	bool beyond = gone > limit || raw < 1e-6;
	float thick = min(gone, limit);
	vec3 c = textureLod(screen, uv, 0.0).rgb;
	float ceil_t = dir.y > 0.002 ? (level - wp.y) / dir.y : 1e6;
	float alpha = 1.0;
	float deep = max(top_y - (wp.y + dir.y * thick), 0.0);
	vec3 dim = exp(-absorb * 0.42 * deep);      // sunlight on its way down
	if (ceil_t < thick) {      // the underside of the surface: a rippling mirror with the sky breaking through
		thick = max(ceil_t, 0.0);
		vec3 hit = wp + dir * thick;
		float r1 = texture(noise, hit.xz * vec2(0.10, 0.30) + vec2(TIME * 0.030, TIME * 0.022)).r;
		float r2 = texture(noise, hit.xz * vec2(0.22, 0.60) - vec2(TIME * 0.036, TIME * 0.020)).r;
		float sky = smoothstep(0.50, 0.74, r1 * 0.55 + r2 * 0.45 + dir.y * 0.35);
		c = body * (1.1 + r2 * 1.5) + sunlight * vec3(0.55, 0.95, 1.0) * sky * 0.85;
		dim = vec3(1.0);
	} else if (!beyond) {
		vec3 n = normalize(cross(dFdx(at), dFdy(at)));
		float up = clamp(abs(n.y) * 1.3, 0.15, 1.0);
		float below = max(level - at.y, 0.0);
		float k = caustic(at.xz + vec2(at.y * 0.55, at.y * 0.25), TIME) * up * exp(-below * 0.085) * smoothstep(0.0, 0.5, below);
		c *= dim * 1.10;
		c += (c + 0.03) * sunlight * k * 1.9;
	} else { c *= dim; }
	if (ceil_t >= limit && beyond && (raw < 1e-6 || gone > 60.0)) {      // nothing solid behind: let the sky and cloud show through
		alpha = clamp(1.0 - dot(exp(-absorb * thick * 0.8), vec3(0.33)), 0.0, 0.97);
	}
	vec3 pass = exp(-absorb * thick);
	vec3 glow = body * mix(vec3(1.0), dim, 0.75) * (1.15 + 0.5 * exp(-under * 0.35));
	vec3 out_c = alpha < 1.0 ? glow : c * pass + glow * (1.0 - pass);
	// sun rays leaning through the water
	float lane = UV.x - under * 0.38;
	float ray = texture(noise, vec2(lane * 0.040 + TIME * 0.006, TIME * 0.010)).r * 0.6 + texture(noise, vec2(lane * 0.115 - TIME * 0.009, 0.4 + TIME * 0.013)).r * 0.4;
	out_c += sunlight * vec3(0.45, 0.90, 1.0) * smoothstep(0.50, 0.72, ray) * exp(-under * 0.13) * smoothstep(0.0, 1.2, under) * 0.17 * (1.0 - exp(-thick * 0.35));
	// the waterline: a thin bright lip, a darker band beneath it, and froth where it has been stirred
	float foam = live(UV.x).g;
	float froth = texture(noise, q * vec2(0.9, 1.3) + vec2(TIME * 0.02, TIME * 0.12)).r;
	float fizz = texture(noise, q * vec2(2.6, 2.1) + vec2(-TIME * 0.05, -TIME * 0.32)).r;      // tiny bubbles streaming up
	float cloud = smoothstep(0.30, 0.80, froth * 0.55 + fizz * 0.45);
	float sink = 0.10 + foam * 1.25;
	float churn = cloud * pow(clamp(1.0 - under / sink, 0.0, 1.0), 1.7) * clamp(foam * 1.3, 0.0, 1.0);
	float px = fwidth(wp.y);
	float lip = smoothstep(0.035 + px * 1.5, 0.0, under);
	out_c *= 1.0 - 0.28 * smoothstep(0.30, 0.05, under) * (1.0 - lip);
	out_c = mix(out_c, vec3(0.72, 0.90, 0.95) * (0.55 + 0.45 * sunlight), max(lip * 0.55, churn * 0.85));
	alpha = max(alpha, max(lip * 0.6, churn));
	if (open > 0.5) alpha *= smoothstep(0.0, 7.0, wp.y - low);      // no bed: it thins away into the dark
	alpha *= smoothstep(0.0, 0.03, top_y - low);
	ALBEDO = out_c;
	ALPHA = alpha;
}
