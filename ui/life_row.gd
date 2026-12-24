class_name LifeRow
extends Control
## The lives left: a little star-tailed hood for each, and how far the next one is.

const SHOWN := 5            # more than this and it becomes a number
const BLUE := Color(0.36, 0.60, 1.0)
const GOLD := Color(1.0, 0.80, 0.42)
var lives := 3
var part := 0.0              # 0 to 1 towards the next life
var _show := 0.0
var _gain := 0.0
var _loss := 0.0
var _font: Font

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	_font = get_theme_default_font()

func put(n: int, toward: int) -> void:
	if n > lives: _gain = 1.0
	elif n < lives: _loss = 1.0
	lives = n
	part = toward / 100.0

func _process(dt: float) -> void:
	_show = lerpf(_show, part, 1.0 - exp(-10.0 * dt)) if part >= _show else part
	_gain = move_toward(_gain, 0.0, dt * 1.1)
	_loss = move_toward(_loss, 0.0, dt * 1.3)
	queue_redraw()

func _hood(at: Vector2, s: float, fill: Color, trim: Color) -> void:
	var tail := PackedVector2Array([at + Vector2(-0.35, -0.80) * s, at + Vector2(-1.05, -1.12) * s, at + Vector2(-1.75, -0.78) * s, at + Vector2(-1.10, -0.62) * s, at + Vector2(-0.80, -0.10) * s])
	draw_colored_polygon(tail, fill)
	draw_circle(at, s, fill, true, -1.0, true)
	draw_circle(at + Vector2(0.32, 0.12) * s, s * 0.60, trim, true, -1.0, true)
	draw_circle(at + Vector2(0.34, 0.13) * s, s * 0.49, Color(0.93, 0.96, 1.0, fill.a), true, -1.0, true)
	for x: float in [0.22, 0.60]:
		draw_line(at + Vector2(x, 0.0) * s, at + Vector2(x, 0.28) * s, Color(0.07, 0.10, 0.22, fill.a), s * 0.15, true)
	var pts := PackedVector2Array()
	for i in 8: pts.append(at + Vector2(-1.80, -0.76) * s + Vector2.from_angle(i * PI / 4.0) * s * (0.42 if i % 2 == 0 else 0.17))
	draw_colored_polygon(pts, Color(GOLD, fill.a))

func _draw() -> void:
	const S := 13.0
	const STEP := 46.0
	var many := lives > SHOWN
	var n := 1 if many else maxi(lives, 0)
	var at := Vector2(26, 20)
	for i in n:
		var pop := 1.0 + 0.5 * sin(_gain * PI) * float(i == n - 1)
		_hood(at + Vector2(i * STEP, 0), S * pop, BLUE.lerp(Color.WHITE, _gain * 0.6 * float(i == n - 1)), GOLD)
	if _loss > 0.0 and not many:      # the one just lost lifts away
		_hood(at + Vector2(n * STEP, -26.0 * (1.0 - _loss)), S * (1.0 + 0.4 * (1.0 - _loss)), Color(BLUE, _loss), Color(GOLD, _loss))
	if many: draw_string(_font, at + Vector2(24, 9), "× %d" % lives, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color.WHITE)
	# a fine line fills as small stars are caught
	draw_line(Vector2(6, 44), Vector2(146, 44), Color(1, 1, 1, 0.18), 3.0, true)
	if _show > 0.01: draw_line(Vector2(6, 44), Vector2(6 + 140.0 * _show, 44), GOLD, 3.0, true)
