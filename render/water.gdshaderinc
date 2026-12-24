// Shared by the face of the water and its surface.
uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear;
uniform sampler2D depth_tex : hint_depth_texture, repeat_disable, filter_nearest;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform sampler2D cells : repeat_enable, filter_linear_mipmap;
uniform sampler2D waves : repeat_disable, filter_linear;      // r height, g foam, along the course
uniform float x0 = 0.0;
uniform float wide = 10.0;
uniform float level = 0.0;
uniform vec3 absorb = vec3(0.20, 0.045, 0.035);      // how fast each colour is lost, per metre
uniform vec3 body : source_color = vec3(0.02, 0.24, 0.30);
uniform vec3 sunlight = vec3(1.0, 0.95, 0.85);
vec2 live(float x) { return textureLod(waves, vec2((x - x0) / wide, 0.5), 0.0).rg; }
float swell(float x, float z, float t) {
	return 0.050 * sin(x * 0.85 + t * 1.45 + z * 0.25) + 0.030 * sin(x * 1.9 - t * 2.1 + z * 0.9)
		+ 0.018 * sin(x * 3.4 + t * 3.2 - z * 1.6) + 0.010 * sin(x * 6.1 - t * 4.4 + z * 2.7);
}
// Bright curling lines, the way sunlight falls through ripples.
float caustic(vec2 p, float t) {
	vec2 w = vec2(texture(noise, p * 0.05 + t * 0.012).r, texture(noise, p.yx * 0.05 - t * 0.010).r) * 0.9;
	float a = texture(cells, p * 0.105 + w * 0.22 + vec2(t * 0.021, t * 0.013)).r;
	float b = texture(cells, p * 0.128 - w * 0.20 - vec2(t * 0.017, -t * 0.019) + 0.37).r;
	float m = min(a, b);
	return pow(clamp(1.0 - m * 1.55, 0.0, 1.0), 5.0) * 2.6;
}
