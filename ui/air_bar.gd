class_name AirBar
extends Control
## The breath he has left under water: a row of bubbles that go out one by one, and tremble when few are left.
const N := 9
var full := 0.0
var left := 0.0

func _draw() -> void:
	if full <= 0.0: return
	var have := left / full * N
	var low := have < 3.0
	for i in N:
		var on := clampf(have - i, 0.0, 1.0)
		var at := Vector2((i - (N - 1) * 0.5) * 34.0, 0)
		if low: at += Vector2(sin(Time.get_ticks_msec() * 0.05 + i * 2.0), cos(Time.get_ticks_msec() * 0.043 + i)) * 2.0
		var c := Color(1.0, 0.50, 0.42) if low else Color(0.62, 0.90, 1.0)
		draw_arc(at, 12.0, 0, TAU, 40, Color(c, 0.35), 2.0, true)
		if on <= 0.0: continue
		draw_circle(at, 11.0 * on, Color(c, 0.42), true, -1.0, true)
		draw_arc(at, 11.0 * on, 0, TAU, 40, Color(c, 0.95), 2.5, true)
		draw_arc(at, 6.5 * on, PI * 1.05, PI * 1.45, 12, Color(1, 1, 1, 0.9), 2.5, true)
