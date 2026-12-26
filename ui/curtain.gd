class_name Curtain
extends CanvasLayer
## The opening of the game, and the moment between levels. The sun comes up over a planet while a star
## flies once round it, laying down its ring; then the night opens on to the next place.
## Loading holds up the picture now and then, so nothing moves until it is all done: first a still, then the film.

const O := Vector3(0.1051, 0.4971, 0.0444)      # where the planet sits in the logo (tools/logo.py prints this)
const LEAST := 2.5                              # seconds the star takes to fly round, the first time

var busy := false          # covering the screen, or about to
var _warm := {}
var progress := 0.0        # how much is really loaded, 0 to 1
var _shown := 0.0          # how much the star has drawn
var _sky: ColorRect
var _m: ShaderMaterial
var _logo: TextureRect
var _name: Label
var _sub: Label
var _t := 0.0              # seconds of film
var _age := 0.0            # seconds since the curtain fell, still or not
var _roll := 0.0           # 0 a still, 1 at full speed
var _cover := 0.0
var _want := 0.0
var _open := 0.0
var opening := false
var _first := false
var tint := Color(0.42, 0.66, 1.0)      # the colour of the sky it opens on
var _fly := -1.0           # the planet's flight into the logo, seconds
var _flash := 0.0
var _skip := false
var _done := false         # everything is ready: the star may finish its orbit
var _lit := 0              # how many of the ten stars are lit
var _lit_at := 0.0
var _since := 0
var _bar: ColorRect
var _wait: Label
signal covered
signal ringed              # the ring has closed
signal opened

static func logo_box(size: Vector2) -> Rect2:
	var w := minf(1500.0, size.x * 0.90)
	return Rect2(Vector2((size.x - w) * 0.5, 74.0), Vector2(w, w * 520.0 / 2400.0))

static func logo_node() -> TextureRect:
	var l := TextureRect.new()
	l.texture = load("res://art/ui/logo.png")
	l.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	l.stretch_mode = TextureRect.STRETCH_SCALE
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = load("res://render/logo.gdshader")
	l.material = m
	return l

func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	_sky = ColorRect.new()
	_m = ShaderMaterial.new()
	_m.shader = load("res://render/curtain.gdshader")
	_sky.material = _m
	_sky.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_sky)
	_sky.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_logo = logo_node()
	add_child(_logo)
	for row: Array in [[64, 800, Color(1, 1, 1)], [26, 500, Color(1.0, 0.86, 0.6)]]:
		var l := Label.new()
		l.add_theme_font_override("font", Hud.font(row[1]))
		l.add_theme_font_size_override("font_size", row[0])
		l.add_theme_color_override("font_color", row[2])
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		add_child(l)
		l.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
		l.grow_horizontal = Control.GROW_DIRECTION_BOTH
		if _name: _sub = l
		else: _name = l
	_wait = Label.new()
	_wait.text = "L O A D I N G"
	_wait.add_theme_font_override("font", Hud.font(800))
	_wait.add_theme_font_size_override("font_size", 22)
	_wait.add_theme_color_override("font_color", Color(0.80, 0.90, 1.0))
	_wait.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_wait)
	_wait.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_wait.offset_top = -98.0; _wait.offset_bottom = -66.0
	_bar = ColorRect.new()
	_bar.material = ShaderMaterial.new()
	(_bar.material as ShaderMaterial).shader = load("res://render/loading.gdshader")
	add_child(_bar)
	_bar.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_bar.offset_left = -280.0; _bar.offset_right = 280.0; _bar.offset_top = -68.0; _bar.offset_bottom = -12.0
	_name.position.y += 170
	_sub.position.y += 262
	hide()

## The very first thing you see.
func begin() -> void:
	_first = true
	_reset()
	_name.text = ""
	_sub.text = ""
	_cover = 1.0
	_want = 1.0
	_process(0.0)

## Night falls over the level; "covered" is sent once nothing shows through.
## Draw every letter in every size once, too faint to see, so none has to be made on the frame it is first needed.
func warm(from: Node) -> void:
	var all: Array[Label] = []
	for l: Control in from.find_children("*", "Label", true, false) + from.find_children("*", "Button", true, false):
		var font := l.get_theme_font("font")
		var look := [font, l.get_theme_font_size("font_size"), l.get_theme_constant("outline_size"), l.get_theme_constant("shadow_outline_size") if l is Label else 0]
		if _warm.has(look): continue
		_warm[look] = true
		var c := Label.new()
		c.text = "ABCDEFGHIJKLMNOPQRSTUVWXYZ\nabcdefghijklmnopqrstuvwxyz\n0123456789:.,'!?-+·/%()&\n✦←→↓‹›✓"
		c.add_theme_font_override("font", font)
		c.add_theme_font_size_override("font_size", look[1])
		c.add_theme_constant_override("outline_size", look[2])
		c.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.5))
		c.add_theme_constant_override("shadow_outline_size", look[3])
		c.modulate = Color(1, 1, 1, 0.004)
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(c); all.append(c)
	if all.is_empty(): return
	for i in 3: await get_tree().process_frame
	for c in all: c.queue_free()

func close(title: String, sub: String) -> void:
	_first = false
	_reset()
	_name.text = title
	_sub.text = sub
	_cover = 0.0
	_want = 1.0

func _reset() -> void:
	busy = true
	progress = 0.0
	_shown = 0.0
	_t = 0.0
	_age = 0.0
	_roll = 0.0
	_done = false
	_lit = 0
	_lit_at = 0.0
	_since = Time.get_ticks_msec()
	_fly = -1.0
	_flash = 0.0
	_open = 0.0
	opening = false
	_skip = false
	show()

## Everything is ready: finish the orbit and open.
func finish() -> void:
	progress = 1.0
	_done = true
	while _shown < 1.0:
		await get_tree().process_frame
	_flash = 1.0
	ringed.emit()
	if _first:
		_fly = 0.0
		while _fly < 1.55 and not _skip:
			await get_tree().process_frame
		_fly = 9.0
	opening = true

func _input(e: InputEvent) -> void:
	if not busy:
		return
	if e.is_pressed() and not e.is_echo() and not e is InputEventMouseMotion:      # any button hurries the opening along
		_skip = _skip or _age > 0.3
	get_viewport().set_input_as_handled()

func _process(dt: float) -> void:
	if not visible:
		return
	dt = minf(dt, 0.05)
	_age += dt
	# The picture holds still while the place is made: the machine is too busy then to move anything smoothly.
	# The row of stars shows that it is working. Once frames come evenly, the film begins.
	if _done: _roll = move_toward(_roll, 1.0, dt / (0.7 if _first and not _skip else 0.12))
	_t += dt * _roll
	_flash = maxf(_flash - dt * 1.7, 0.0)
	var was := _cover
	_cover = move_toward(_cover, _want, dt * 2.8)
	if was < 1.0 and _cover >= 1.0:
		covered.emit()
	if _done: _shown = minf(_shown + dt * _roll * (1.0 / LEAST if _first and not _skip else 1.7), 1.0)
	if opening:
		_open += dt * (0.35 + _open * 3.4)
		if _open > 1.6:
			hide()
			busy = false
			opening = false
			opened.emit()
	var size := _sky.size
	var box := logo_box(size)
	var land := Vector3(box.position.x + O.x * box.size.x, box.position.y + O.y * box.size.y, O.z * box.size.x)
	# the first time the eye starts close over the dark side, and draws back as the sun comes up
	var back := 1.0 - pow(1.0 - _shown, 2.4)
	var near := Vector3(size.x * 0.66, size.y * 1.12, size.y * 0.86)
	var from := near.lerp(Vector3(size.x * 0.5, size.y * 0.50, size.y * 0.21), smoothstep(0.0, 1.0, back)) if _first else Vector3(size.x * 0.5, size.y * 0.40, size.y * 0.125)
	from += Vector3(sin(_t * 0.31) * 0.004, cos(_t * 0.23) * 0.004, 0.0) * size.y * (1.0 if _first else 0.6)      # held by hand, just
	var k := 0.0
	if _fly > 0.0 or _first and _fly >= 0.0:
		_fly += dt
		k = smoothstep(0.18, 0.95, _fly)
		k = k * k * (3.0 - 2.0 * k)
	var at := from.lerp(land, k)
	at.y -= sin(k * PI) * size.y * 0.035
	_m.set_shader_parameter("size", size)
	_m.set_shader_parameter("orb", Vector2(at.x, at.y))
	_m.set_shader_parameter("r", at.z)
	_m.set_shader_parameter("progress", _shown)
	_m.set_shader_parameter("flash", _flash)
	_m.set_shader_parameter("now", _t + 40.0)
	_m.set_shader_parameter("day", smoothstep(-0.04, 0.96, _shown) if _first else 0.86)
	_m.set_shader_parameter("neat", k)
	_m.set_shader_parameter("tint", Vector3(tint.r, tint.g, tint.b))
	_m.set_shader_parameter("bars", (1.0 - smoothstep(0.1, 0.9, _fly)) if _first else 0.0)
	_m.set_shader_parameter("cover", smoothstep(0.0, 1.0, _cover))
	_m.set_shader_parameter("open", _open)
	var arrive := smoothstep(0.92, 1.0, _fly) if _fly >= 0.0 else 0.0
	var dark := 1.0 if _first else smoothstep(0.5, 1.0, _cover)
	_m.set_shader_parameter("show", dark * (1.0 - arrive) * (1.0 if _first else 1.0 - smoothstep(0.0, 0.12, _open)))
	# by how far it has got, but never long without a new one, and never several at once
	var real := (Time.get_ticks_msec() - _since) / 1000.0
	var want := 10 if _done else clampi(1 + int(8.0 * maxf(minf(progress, 1.0), 1.0 - exp(-real / 3.6))), 1, 9)
	if want > _lit and (_done or real - _lit_at > 0.22 or _lit == 0):
		_lit = 10 if _done else _lit + 1
		_lit_at = real
	var busy_yet := (1.0 - smoothstep(0.02, 0.16, _shown)) * (1.0 if _first or _cover >= 1.0 else 0.0)
	_bar.modulate.a = busy_yet
	_bar.material.set_shader_parameter("lit", float(_lit))
	_bar.material.set_shader_parameter("next", float(not _done and fmod(real, 0.7) < 0.35))      # the one to come blinks
	_bar.material.set_shader_parameter("tint", Vector3(tint.r, tint.g, tint.b))
	_wait.modulate.a = busy_yet * 0.9
	_logo.visible = _first and _fly >= 0.0
	_logo.position = box.position
	_logo.size = box.size
	_logo.material.set_shader_parameter("wipe", smoothstep(0.55, 1.5, _fly))
	_logo.material.set_shader_parameter("hide_o", 1.0 - arrive)
	_name.modulate.a = smoothstep(0.55, 1.0, _cover) * (1.0 - smoothstep(0.0, 0.18, _open))
	_sub.modulate.a = _name.modulate.a
