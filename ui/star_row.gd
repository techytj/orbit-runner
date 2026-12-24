class_name StarRow
extends Control
## Five stars in a row: empty, caught on an earlier visit, or caught this time.

const GOLD := Color(1.0, 0.80, 0.38)
const TEAL := Color(0.55, 1.0, 0.94)
var size_px := 15.0
var states: Array[int] = [0, 0, 0, 0, 0]
var centred := false
var dim_old := true        # stars from earlier visits are shown dim
var gold := false          # all five: the row turns to gold
var reveal := -1.0         # seconds into lighting up one by one, below 0 for all at once
var _pop: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0]
var _now := 0.0

func put(run: int, before: int, pop := true) -> void:
	for i in 5:
		var s := 2 if (run >> i) & 1 else 1 if (before >> i) & 1 else 0
		if s != states[i] and s == 2 and pop: _pop[i] = 1.0
		states[i] = s
	gold = (run | before) == 31

func _process(dt: float) -> void:
	_now += dt
	if reveal >= 0.0: reveal += dt
	for i in 5: _pop[i] = maxf(_pop[i] - dt * 1.8, 0.0)
	if is_visible_in_tree(): queue_redraw()

func _shape(at: Vector2, r: float, turn := 0.0) -> PackedVector2Array:
	var p := PackedVector2Array()
	for k in 8: p.append(at + Vector2.from_angle(TAU * k / 8.0 - PI / 2.0 + turn) * (r if k % 2 == 0 else r * 0.40))
	return p

func _draw() -> void:
	var step := size_px * 2.5
	for i in 5:
		var at := Vector2((i - 2.0) * step if centred else size_px + i * step, size_px)
		var k := 1.0
		if reveal >= 0.0: k = clampf((reveal - i * 0.22) / 0.35, 0.0, 1.0)
		var hop := sin(k * PI) * 0.6 if reveal >= 0.0 else sin(_pop[i] * PI) * 0.7
		var r := size_px * (1.0 + hop)
		var s := states[i] if k > 0.0 else 0
		draw_colored_polygon(_shape(at + Vector2(0, 2), r * 1.12), Color(0, 0, 0, 0.35))
		if s == 0:
			var line := _shape(at, size_px)
			line.append(line[0])
			draw_polyline(line, Color(1, 1, 1, 0.55), maxf(size_px * 0.11, 1.5), true)
			continue
		var col := GOLD if gold else TEAL
		if s == 1 and dim_old:      # caught on an earlier visit
			var old := Color(col.lerp(Color(0.45, 0.55, 0.66), 0.45), 0.38)
			draw_colored_polygon(_shape(at, r), old)
			var edge := _shape(at, r)
			edge.append(edge[0])
			draw_polyline(edge, Color(old, 0.6), 1.5, true)
			continue
		var glow := 0.16 + 0.05 * sin(_now * 2.4 + i) if s == 2 or gold else 0.0
		for g in 3: draw_circle(at, r * (1.0 + g * 0.35), Color(col, glow * (0.7 - g * 0.2) + hop * 0.12))
		draw_colored_polygon(_shape(at, r), col)
		var line := _shape(at, r)
		line.append(line[0])
		draw_polyline(line, col.lightened(0.35), 1.5, true)
		draw_colored_polygon(_shape(at, r * 0.45), Color(1, 1, 1, 0.75))
