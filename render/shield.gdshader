shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, fog_disabled, depth_draw_never;
// The lock round a world: a cage of plates that weakens as the beams land and flies apart at the end.
uniform vec3 tint : source_color = vec3(1.0, 0.35, 0.30);
uniform float hit = 0.0;
uniform float burst = 0.0;
varying vec3 at;
void vertex() { at = normalize(VERTEX); VERTEX += NORMAL * burst * 1.6; }
void fragment() {
	vec2 g = vec2(atan(at.z, at.x) * 3.0, asin(at.y) * 5.2);
	g.x += step(1.0, mod(g.y, 2.0)) * 0.5;
	vec2 f = abs(fract(g) - 0.5);
	float line = smoothstep(0.43, 0.49, max(f.x, f.y));
	float rim = pow(1.0 - abs(dot(NORMAL, VIEW)), 2.0);
	float sweep = pow(0.5 + 0.5 * sin(at.y * 5.0 - TIME * 1.6), 8.0);
	ALBEDO = tint * (line * (0.30 + sweep * 0.5) + rim * 0.55 + hit * (0.35 + line)) * (1.0 - burst);
}
