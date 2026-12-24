shader_type spatial;
render_mode cull_back;
// Fur grown as a stack of thin layers (see Fur.coat). Strands are fixed to the resting shape,
// so they don't swim when the body bends.
uniform float shell = 0.0;            // 0 skin, 1 tips
uniform float reach = 0.10;           // longest hair, metres
uniform float density = 62.0;
uniform bool baked = true;            // resting position and length come from the UVs
uniform vec3 coat : source_color = vec3(0.60, 0.64, 0.74);
uniform vec3 dark : source_color = vec3(0.075, 0.08, 0.13);
uniform vec3 tips : source_color = vec3(0.92, 0.96, 1.0);
uniform vec3 shine : source_color = vec3(0.30, 0.65, 1.0);
uniform float power = 0.0;            // charging: the mane lights up
uniform vec3 drag = vec3(0.0);        // blown back by speed, in body space
varying vec3 rest;
varying float len;
void vertex() {
	rest = baked ? vec3(UV.x, 1.0 - UV.y, -UV2.x) : VERTEX;
	len = baked ? 1.0 - UV2.y : 0.6;
	vec3 lift = NORMAL * shell + (drag + vec3(0.0, -0.45, 0.0) + vec3(sin(TIME * 2.6 + rest.x * 7.0), 0.0, cos(TIME * 2.1 + rest.y * 6.0)) * 0.10) * shell * shell;
	VERTEX += lift * len * reach;
}
float hash(vec3 p) { p = fract(p * 0.1031 + 0.17); p += dot(p, p.zyx + 31.32); return fract((p.x + p.y) * p.z); }
void fragment() {
	vec3 q = rest * density;
	vec3 id = floor(q);
	float h = hash(id);
	if (shell > 0.0) {
		vec3 c = fract(q) - 0.5 - (vec3(h, hash(id + 7.0), hash(id + 13.0)) - 0.5) * 0.35;
		if (len < 0.03 || shell > 0.35 + h * 0.65 || dot(c, c) > 0.30 * (1.05 - shell)) discard;
	}
	float patchy = sin(rest.x * 9.0 + sin(rest.y * 7.0) * 2.0) * sin(rest.y * 11.0 + rest.x * 3.0);
	vec3 col = coat * (0.90 + 0.14 * patchy);
	if (baked) {
		float leg = smoothstep(0.60, 0.40, rest.y);
		float face = smoothstep(0.86, 0.97, rest.x);
		float back = smoothstep(0.98, 1.08, rest.y) * smoothstep(0.62, 0.40, rest.x) * 0.5;
		float tail = smoothstep(-0.78, -0.90, rest.x);
		col = mix(col, dark, clamp(leg + face + back + tail * 0.6, 0.0, 1.0) * 0.92);
	}
	float longer = smoothstep(0.45, 0.95, len) * float(baked);
	col = mix(col, tips, longer * (0.25 + shell * 0.65));
	col *= mix(0.42, 1.10, pow(shell, 0.7)) * (0.82 + h * 0.32);
	ALBEDO = col;
	ROUGHNESS = 0.78;
	SPECULAR = 0.25;
	RIM = 0.35; RIM_TINT = 0.6;
	EMISSION = shine * longer * shell * shell * (0.30 + power * 3.5);
	AO = mix(0.5, 1.0, shell); AO_LIGHT_AFFECT = 0.3;
}
