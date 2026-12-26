class_name LifeRow
extends Control
## The lives left: the hero himself for each, looking about.

const SHOWN := 5            # more than this and it becomes a number
const PICS := preload("res://art/ui/life.png")      # the hero himself, turning a little: see tools/life_icon.gd
const SIDE := 160.0
const COUNT := 24
var lives := 3
var _gain := 0.0
var _loss := 0.0
var _clock := 0.0
var _font: Font

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	_font = get_theme_default_font()
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

func put(n: int) -> void:
	if n > lives: _gain = 1.0
	elif n < lives: _loss = 1.0
	lives = n

func _process(dt: float) -> void:
	_gain = move_toward(_gain, 0.0, dt * 1.1)
	_loss = move_toward(_loss, 0.0, dt * 1.3)
	_clock += dt
	queue_redraw()

## One of him, his middle at `at`. Each is at another point of the turn, so they don't move as one.
func _him(at: Vector2, tall: float, which: int, tint := Color.WHITE) -> void:
	var k := int(_clock * 5.0 + which * 5) % COUNT
	var box := Rect2(at - Vector2.ONE * tall * 0.5, Vector2.ONE * tall)
	var from := Rect2(Vector2(k % 6, k / 6) * SIDE, Vector2.ONE * SIDE)
	draw_texture_rect_region(PICS, Rect2(box.position + Vector2(1.5, 2.5), box.size), from, Color(0, 0.01, 0.05, 0.45 * tint.a))
	draw_texture_rect_region(PICS, box, from, tint)

func _draw() -> void:
	const TALL := 62.0
	const STEP := 50.0
	var many := lives > SHOWN
	var n := 1 if many else maxi(lives, 0)
	var at := Vector2(22, 18)
	for i in n:
		var new := float(i == n - 1)
		_him(at + Vector2(i * STEP, 0), TALL * (1.0 + 0.45 * sin(_gain * PI) * new), i, Color.WHITE.lerp(Color(1.7, 1.6, 1.3), _gain * new))
	if _loss > 0.0 and not many:      # the one just lost lifts away
		_him(at + Vector2(n * STEP, -26.0 * (1.0 - _loss)), TALL * (1.0 + 0.4 * (1.0 - _loss)), n, Color(1, 1, 1, _loss))
	if many: draw_string(_font, at + Vector2(32, 10), "× %d" % lives, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color.WHITE)
