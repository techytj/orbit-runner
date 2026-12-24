shader_type canvas_item;
// The logo appears letter by letter behind a line of light; now and then a glint crosses it.
uniform float wipe = 1.0;      // 0 to 1 across the picture
uniform float glint = -1.0;
uniform float hide_o = 0.0;    // the planet has not arrived yet
void fragment() {
	vec4 t = texture(TEXTURE, UV);
	float x = UV.x + (UV.y - 0.5) * 0.10;
	float w = wipe * 1.25 - 0.1;
	float lit = 1.0 - smoothstep(w - 0.05, w, x);
	float edge = exp(-pow((x - w) / 0.035, 2.0)) * step(wipe, 0.999);
	float g = exp(-pow((x - glint) / 0.022, 2.0));
	t.rgb += (vec3(0.6, 0.82, 1.0) * edge * 1.6 + vec3(1.0) * g * 0.55) * smoothstep(0.7, 1.0, t.a);
	t.a *= lit * (1.0 - hide_o * (1.0 - smoothstep(0.150, 0.158, UV.x)));
	COLOR = t;
}
