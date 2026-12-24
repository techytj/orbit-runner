shader_type canvas_item;
render_mode unshaded;
// Over the whole picture when a life is lost: colour drains away from him, a ripple of bent
// light runs outwards, then night closes in to a star and opens again at the checkpoint.
uniform sampler2D screen : hint_screen_texture, filter_linear;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform vec2 centre = vec2(0.5);
uniform float aspect = 1.777;
uniform float drain = 0.0;
uniform float ripple = -1.0;     // how far out the ripple is, below 0 for none
uniform float open = 2.0;        // size of the opening, 0 is all night
uniform vec3 rim : source_color = vec3(0.55, 0.75, 1.0);
uniform float now = 0.0;

void fragment() {
	vec2 d = (UV - centre) * vec2(aspect, 1.0);
	float r = length(d);
	vec2 dir = d / max(r, 0.0001);
	vec2 uv = UV;
	float wave = 0.0;
	if (ripple >= 0.0) {
		float fade = 1.0 - smoothstep(0.2, 1.3, ripple);
		wave = exp(-pow((r - ripple) * 14.0, 2.0)) * fade;
		uv -= dir / vec2(aspect, 1.0) * wave * 0.055;
	}
	float split = (0.0016 * drain + wave * 0.010) * min(r * 2.0, 1.0);
	vec3 c = vec3(texture(screen, uv + dir * split).r, texture(screen, uv).g, texture(screen, uv - dir * split).b);
	float grey = dot(c, vec3(0.25, 0.62, 0.13));
	float far = smoothstep(0.10, 0.75, r);
	vec3 cold = grey * vec3(0.62, 0.74, 1.06);
	c = mix(c, cold, drain * mix(0.35, 0.92, far));
	c *= 1.0 - drain * 0.62 * smoothstep(0.25, 1.05, r);
	c += rim * wave * 0.30;
	// the night: a slow swirl of deep blue with stars in it, and a frayed, glowing edge
	float a = atan(d.y, d.x) / TAU;
	float fray = (texture(noise, vec2(a * 3.0, now * 0.10)).r - 0.5) * 0.09 + (texture(noise, vec2(a * 9.0, 0.3 - now * 0.22)).r - 0.5) * 0.022;
	float edge = r - open - fray * smoothstep(0.0, 0.25, open);
	if (edge > -0.10) {
		vec2 q = d * 1.4 + vec2(now * 0.015, 0.0);
		float cloud = texture(noise, q * 0.35 + 0.15 * texture(noise, q * 0.8 + now * 0.01).r).r;
		vec3 night = mix(vec3(0.006, 0.010, 0.030), vec3(0.030, 0.040, 0.120), smoothstep(0.35, 0.8, cloud));
		vec2 cell = floor(d * 46.0);
		vec2 h = fract(sin(vec2(dot(cell, vec2(127.1, 311.7)), dot(cell, vec2(269.5, 183.3)))) * 43758.5453);
		float star = smoothstep(0.16, 0.0, length(fract(d * 46.0) - 0.25 - h * 0.5)) * step(0.90, h.x) * (0.55 + 0.45 * sin(now * 5.0 + h.y * 40.0));
		night += star * vec3(0.8, 0.9, 1.1);
		c = mix(c, night, smoothstep(0.0, 0.03, edge));
		c += rim * (exp(-pow(edge * 60.0, 2.0)) * 0.8 + exp(-abs(edge) * 14.0) * 0.28) * smoothstep(0.0, 0.08, open) * (1.0 - smoothstep(1.0, 1.3, open));
	}
	COLOR = vec4(c, 1.0);
}
