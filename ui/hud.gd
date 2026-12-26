class_name Hud
extends CanvasLayer
## Readouts, level titles, results, the boss's health, and the pause and settings menus.

signal begun      # Play was chosen on the title screen
signal restart
signal go_hub
signal learn      # the tutorial was chosen
signal skip       # past the lesson in front of him
var teaching := false
var _ask_box: VBoxContainer
var _ask_note: Label
var _lesson: PanelContainer
var _lesson_text: Array[Label] = []
var _skip_button: Button
signal second       # player two in or out
var two := false:
	set(v):
		two = v
		if _two_button: _two_button.text = "Second player: leave" if v else "Second player: join"
var _two_button: Button
signal changed      # a setting moved
signal tick(name: StringName)      # a menu sound
var closed := false      # the menu shut: ignore buttons still held from it
var _hold_way := Vector2i.ZERO
var _hold_t := 0.0
var _tap := Vector2i.ZERO      # a quick press, so it counts even between two frames
var _centre := false            # a stick already held when the menu opens does nothing until let go
var _foot: Label
var pad := false
var _speed: Label
var _dust: Label
var _lives: LifeRow
var _extra: Label
var _time: Label
var _where: Label             # which world and level this is
var where := ""
var news: Updates
var _news: Button
var _help: Label
var _hint: Label
var _title: Control
var _title_name: Label
var _title_sub: Label
var _title_t := 9.0
var _boss: Control
var _air: AirBar
var _trail: TrailBar           # how far the next checkpoint is
var _boss_name: Label
var _fps: Label
var _fps_t := 0.0
var _boss_fill: Array[ColorRect] = []
var _done: Control
var _done_text: Array[Label] = []
var _done_t := 0.0
var _pause: Control
var _main_box: VBoxContainer
var _set_box: VBoxContainer
var _fade: ColorRect
var _intro: Control
var _logo: TextureRect
var in_map := false      # out on the star map
var _under: Label      # the line below the logo
var _play_box: VBoxContainer
var busy := false         # the curtain is moving: nothing can be pressed
var hush := false         # clear the screen while he is dying
var waiting := false      # on the title screen
var _wait_t := 0.0
var _fade_to := 0.0
var in_hub := false
var _stars: StarRow
var _before := 0           # stars of this level caught on earlier visits
var _joy: Control          # the five-star banner
var _joy_row: StarRow
var _joy_text: Array[Label] = []
var _joy_t := -1.0
var _done_row: StarRow
var _card: PanelContainer  # says what a power-up does
var _card_orb: ColorRect
var _card_text: Array[Label] = []
var _card_t := 9.0
var _chip: Label           # the power you have now
var _power := 0
var _spare := 0
static var _fonts := {}

static func font(weight: int) -> Font:
	if not _fonts.has(weight):
		var name := "ExtraBold" if weight >= 700 else "SemiBold" if weight >= 600 else "Medium" if weight >= 500 else "Regular"
		_fonts[weight] = load("res://art/fonts/Inter-%s.ttf" % name)
	return _fonts[weight]

func _label(size: int, preset: int, at: Vector2, align := HORIZONTAL_ALIGNMENT_LEFT, up: Control = null, weight := 600) -> Label:
	var l := Label.new()
	l.add_theme_font_override("font", font(weight))
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.55))
	l.add_theme_constant_override("shadow_offset_y", 2)
	l.add_theme_constant_override("shadow_outline_size", 6)
	l.horizontal_alignment = align
	(up if up else self).add_child(l)
	l.set_anchors_and_offsets_preset(preset)
	l.grow_horizontal = Control.GROW_DIRECTION_BOTH if align == HORIZONTAL_ALIGNMENT_CENTER else (Control.GROW_DIRECTION_BEGIN if align == HORIZONTAL_ALIGNMENT_RIGHT else Control.GROW_DIRECTION_END)
	l.position += at
	return l

func _layer() -> Control:
	var c := Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(c)
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return c

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	const C := HORIZONTAL_ALIGNMENT_CENTER
	_dust = _label(40, Control.PRESET_TOP_LEFT, Vector2(48, 32))
	_dust.add_theme_color_override("font_color", Color(1.0, 0.85, 0.5))
	_extra = _label(30, Control.PRESET_TOP_LEFT, Vector2(48, 232))
	_lives = LifeRow.new()
	add_child(_lives)
	_lives.position = Vector2(48, 88)
	_stars = StarRow.new()
	add_child(_stars)
	_stars.position = Vector2(48, 150)
	_chip = _label(26, Control.PRESET_TOP_LEFT, Vector2(48, 196))
	_air = AirBar.new()
	add_child(_air)
	_air.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_air.offset_top = 168
	_trail = TrailBar.new()
	add_child(_trail)
	_trail.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_trail.offset_top = 104
	_time = _label(32, Control.PRESET_CENTER_TOP, Vector2(0, 42), C)
	_where = _label(24, Control.PRESET_CENTER_TOP, Vector2(0, 10), C)
	_where.modulate = Color(0.86, 0.92, 1.0, 0.85)
	_speed = _label(40, Control.PRESET_TOP_RIGHT, Vector2(-48, 32), HORIZONTAL_ALIGNMENT_RIGHT)
	_fps = _label(24, Control.PRESET_BOTTOM_RIGHT, Vector2(-32, -58), HORIZONTAL_ALIGNMENT_RIGHT)
	_fps.modulate.a = 0.8
	_help = _label(22, Control.PRESET_CENTER_BOTTOM, Vector2(0, -62), C)
	_hint = _label(34, Control.PRESET_CENTER_BOTTOM, Vector2(0, -190), C)
	_title = _layer()
	_title_name = _label(92, Control.PRESET_CENTER_TOP, Vector2(0, 130), C, _title, 800)
	_title_sub = _label(30, Control.PRESET_CENTER_TOP, Vector2(0, 246), C, _title, 500)
	_title_sub.add_theme_color_override("font_color", Color(1.0, 0.86, 0.6))
	_boss = _layer()
	var bl := _label(28, Control.PRESET_CENTER_TOP, Vector2(0, 92), C, _boss, 700)
	_boss_name = bl
	for i in 8:
		var back := ColorRect.new()
		back.color = Color(0, 0, 0, 0.5)
		_boss.add_child(back)
		back.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
		back.offset_top = 136; back.offset_bottom = 150
		var fill := ColorRect.new()
		fill.color = Color(1.0, 0.32, 0.42)
		fill.position = Vector2(2, 2)
		fill.size = Vector2(196, 10)
		back.add_child(fill)
		_boss_fill.append(fill)
	_boss.hide()
	_done = _layer()
	var shade := ColorRect.new()
	shade.color = Color(0.01, 0.02, 0.06, 0.55)
	_done.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for row: Array in [[92, -260, 800], [48, -110, 600], [48, -40, 600], [48, 30, 600], [28, 170, 500]]:
		_done_text.append(_label(row[0], Control.PRESET_CENTER, Vector2(0, row[1]), C, _done, row[2]))
	_done_row = StarRow.new()
	_done_row.size_px = 27.0
	_done_row.centred = true
	_done.add_child(_done_row)
	_done_row.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_done_row.position += Vector2(0, 38)
	_done.hide()
	_make_joy()
	_make_card()
	_make_lesson()
	pad = not Input.get_connected_joypads().is_empty()
	_make_pause()
	_intro = _layer()
	var veil := TextureRect.new()      # darker towards the bottom and top so the name reads on any sky
	var g := Gradient.new()
	g.set_color(0, Color(0.01, 0.02, 0.07, 0.62)); g.set_color(1, Color(0.01, 0.02, 0.07, 0.70))
	g.add_point(0.55, Color(0.01, 0.02, 0.07, 0.10))
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill_to = Vector2(0, 1)
	veil.texture = gt
	veil.stretch_mode = TextureRect.STRETCH_SCALE
	_intro.add_child(veil)
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_logo = Curtain.logo_node()
	_intro.add_child(_logo)
	var sub := _label(26, Control.PRESET_CENTER_TOP, Vector2(0, 372), C, _intro, 600)
	_under = sub
	sub.text = "F I V E   B R O K E N   W O R L D S"
	sub.add_theme_color_override("font_color", Color(1.0, 0.86, 0.6))
	_intro.hide()
	move_child(_intro, _pause.get_index())      # the menu sits on top of the shading
	_fade = ColorRect.new()
	_fade.color = Color(0.01, 0.01, 0.03, 0.0)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fade)
	_fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

const GOLD := Color(1.0, 0.82, 0.42)
## The banner for all five stars.
func _make_joy() -> void:
	_joy = _layer()
	var band := TextureRect.new()      # a soft band of night, so gold reads on any sky
	var g := Gradient.new()
	g.set_color(0, Color(0.02, 0.02, 0.08, 0.0)); g.set_color(1, Color(0.02, 0.02, 0.08, 0.0))
	g.add_point(0.5, Color(0.02, 0.02, 0.08, 0.66))
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill_to = Vector2(0, 1)
	band.texture = gt
	band.stretch_mode = TextureRect.STRETCH_SCALE
	_joy.add_child(band)
	band.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	band.offset_top = 70; band.offset_bottom = 390
	for row: Array in [[24, 124, 600], [76, 216, 800], [26, 312, 500]]:
		_joy_text.append(_label(row[0], Control.PRESET_CENTER_TOP, Vector2(0, row[1]), HORIZONTAL_ALIGNMENT_CENTER, _joy, row[2]))
	_joy_text[1].text = "All five stars!"
	_joy_text[1].add_theme_color_override("font_color", GOLD)
	_joy_row = StarRow.new()
	_joy_row.size_px = 22.0
	_joy_row.centred = true
	_joy.add_child(_joy_row)
	_joy_row.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_joy_row.position = Vector2(_joy_row.position.x, 172)
	_joy.hide()

func triumph(level: String, uncovered := -1) -> void:
	_joy_text[2].text = "A golden crown now marks its door" if uncovered < 0 else "Every star in %s! Its secret level is open. Go back to the square to see where" % Worlds.NAMES[uncovered]
	_joy_t = 0.0
	_joy_text[0].text = level.to_upper()
	_joy_row.put(31, 0, false)
	_joy_row.reveal = 0.0

## A new level: what was caught here before is shown from the start.
func fresh(before: int) -> void:
	_before = before
	_joy_t = -1.0
	_card_t = 9.0
	_power = 0
	_spare = 0
	_stars.put(0, before, false)

const POWERS := [["", "", Color.WHITE],
	["Star core", "You are bigger, can take one hit, and smash bricks with your head", Color(0.42, 0.76, 1.0)],
	["Solar", "Press %s to throw fire. You can still take one hit and smash bricks", Color(1.0, 0.52, 0.20)],
	["Magnet", "Jump up to dark iron and walk along it upside down. You can take one hit", Color(0.80, 0.45, 1.0)],
	["Time Core", "Press %s to hold time back for a moment, for everything but you", Color(1.0, 0.86, 0.42)]]

func _make_card() -> void:
	_card = PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.03, 0.05, 0.12, 0.82)
	sb.border_color = Color(1, 1, 1, 0.18)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(18)
	sb.content_margin_left = 24; sb.content_margin_right = 30
	sb.content_margin_top = 16; sb.content_margin_bottom = 18
	_card.add_theme_stylebox_override("panel", sb)
	add_child(_card)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	_card.add_child(row)
	_card_orb = ColorRect.new()
	_card_orb.custom_minimum_size = Vector2(64, 64)
	_card_orb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = "shader_type canvas_item; uniform vec4 tint : source_color; void fragment() { vec2 p = UV * 2.0 - 1.0; float r = length(p); float ball = smoothstep(0.60, 0.56, r); float hot = exp(-dot(p + vec2(0.18, 0.22), p + vec2(0.18, 0.22)) * 9.0); float ring = smoothstep(0.05, 0.02, abs(r - 0.80)); COLOR = vec4(mix(tint.rgb * (0.55 + 0.6 * (1.0 - r)), vec3(1.0), hot * 0.85) * ball + vec3(1.0, 0.78, 0.36) * ring, max(ball, ring) + exp(-r * r * 3.0) * 0.25 * (1.0 - ball)); }"
	_card_orb.material = m
	row.add_child(_card_orb)
	var words := VBoxContainer.new()
	words.add_theme_constant_override("separation", 2)
	row.add_child(words)
	for f: Array in [[30, 700], [22, 500]]:
		var l := Label.new()
		l.add_theme_font_override("font", font(f[1]))
		l.add_theme_font_size_override("font_size", f[0])
		words.add_child(l)
		_card_text.append(l)
	_card.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_card.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_card.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_card.offset_top = -126.0; _card.offset_bottom = -126.0
	_card.hide()

## The tutorial's card: what to do now, in the buttons of whatever he is holding.
func _make_lesson() -> void:
	_lesson = PanelContainer.new()
	var sb: StyleBoxFlat = (_card.get_theme_stylebox("panel") as StyleBoxFlat).duplicate()
	sb.content_margin_left = 40; sb.content_margin_right = 40
	sb.border_color = Color(0.62, 0.78, 1.0, 0.45)
	_lesson.add_theme_stylebox_override("panel", sb)
	add_child(_lesson)
	var words := VBoxContainer.new()
	words.add_theme_constant_override("separation", 4)
	_lesson.add_child(words)
	for f: Array in [[20, 600, Color(1.0, 0.86, 0.6)], [40, 800, Color.WHITE], [27, 500, Color(0.90, 0.95, 1.0)]]:
		var l := Label.new()
		l.add_theme_font_override("font", font(f[1]))
		l.add_theme_font_size_override("font_size", f[0])
		l.add_theme_color_override("font_color", f[2])
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		words.add_child(l)
		_lesson_text.append(l)
	_lesson.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_lesson.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_lesson.offset_top = 96.0
	_lesson.hide()

func _lessons(p: PlayerSim) -> void:
	var l := Lessons.now(p.world, p.pos.x)
	_lesson.visible = teaching and _hint.visible and not l.is_empty()
	if not _lesson.visible: return
	var all := p.world.locks.filter(func(o: Dictionary) -> bool: return o.has("what"))
	var done: bool = l.open
	_lesson_text[0].text = "LESSON %d OF %d" % [all.find(l) + 1, all.size()]
	_lesson_text[1].text = "✓  %s" % l.title if done else l.title
	_lesson_text[1].add_theme_color_override("font_color", Color(0.60, 1.0, 0.80) if done else Color.WHITE)
	_lesson_text[2].text = "Well done! Carry on through the veil" if done else (Pads.say(l.pad) if pad else l.keys) + ("     %d of %d" % [l.count, l.need] if l.need > 1 else "")
	if l.what == "jump3" and not done:      # say how far along he is
		var at := 0
		if p.mode == PlayerSim.AIR or p._since_land < PlayerSim.TRIPLE_WINDOW: at = p.jump_count + 1 if absf(p.vel.x) > 6.0 else 0
		_lesson_text[2].text += "\n" + "     ".join([1, 2, 3].map(func(k: int) -> String: return ("● Jump %d" if k <= at else "○ Jump %d") % k))

func _tell(kind: int, title: String, words: String) -> void:
	_card_text[0].text = title
	_card_text[0].add_theme_color_override("font_color", POWERS[kind][2])
	_card_text[1].text = words
	(_card_orb.material as ShaderMaterial).set_shader_parameter("tint", POWERS[kind][2])
	_card_t = 0.0

func _hold(p: PlayerSim) -> String:
	if p.world.slow > 0.0: return "time is holding its breath"
	if p.world.slow_wait > 0.0: return "ready in %d" % ceili(p.world.slow_wait)
	return "%s to hold time back" % (Pads.named("strike") if pad else "J")

## A Moonling is free: which of how many.
func freed(n: int, of: int, where: String) -> void:
	_tell(1, "Moonling set free", "%d of %d in %s. %s" % [n, of, where, "They are all home, and have left you a life" if n == of else "You can meet them on the square"])

## A beacon is lit: which of how many, and what they are for.
func beacon(n: int, of: int) -> void:
	_tell(1, "Beacon %d of %d" % [n, of], "Light them all to build the bridge" if n < of else "The bridge is built. It is at the far end of the valley")

func _powers(p: PlayerSim) -> void:
	if p.power != _power and p.power > 0:
		var words: String = POWERS[p.power][1]
		_tell(p.power, POWERS[p.power][0], words % (Pads.named("strike") if pad else "J") if "%s" in words else words)
	elif p.reserve > _spare:
		_tell(p.reserve, "Spare %s" % (POWERS[p.reserve][0] as String).to_lower(), "Kept safe. It floats down to you the next time you are hit")
	_power = p.power
	_spare = p.reserve
	_chip.text = "" if p.power == 0 else "● %s   %s" % [POWERS[p.power][0], ["takes one hit", "%s to throw fire" % (Pads.named("strike") if pad else "J"), "walks on iron ceilings", _hold(p)][p.power - 1]]
	_chip.add_theme_color_override("font_color", POWERS[p.power][2])

func _button(text: String, act: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(520, 68)
	b.add_theme_font_override("font", font(600))
	b.add_theme_font_size_override("font_size", 28)
	for state: String in ["normal", "hover", "focus", "pressed"]:
		var sb := StyleBoxFlat.new()
		var hot := state != "normal"
		sb.bg_color = Color(0.20, 0.40, 0.92, 0.72) if hot else Color(0.03, 0.05, 0.12, 0.55)
		sb.border_color = Color(0.6, 0.8, 1.0, 0.9) if hot else Color(1, 1, 1, 0.14)
		sb.set_border_width_all(2 if hot else 1)
		sb.set_corner_radius_all(16)
		b.add_theme_stylebox_override(state, sb)
	b.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS
	b.pressed.connect(func() -> void: tick.emit(&"menu_pick"))
	b.pressed.connect(act)
	b.mouse_entered.connect(b.grab_focus)      # only ever one lit button, whichever hand you use
	return b

func _box() -> VBoxContainer:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	_pause.add_child(box)
	box.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	box.grow_vertical = Control.GROW_DIRECTION_BOTH
	return box

var _pad_box: VBoxContainer
var _pad_button: Button
var _wanted: Button       # waiting to hear which button this move should have
var _wanted_t := 0.0
var _got := -1
var _pause_down := false

func _make_pause() -> void:
	_pause = ColorRect.new()
	_pause.color = Color(0.02, 0.03, 0.08, 0.72)
	add_child(_pause)
	_pause.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_main_box = _box()
	_main_box.add_child(_button("Resume", toggle_pause))
	_skip_button = _button("Skip this lesson", func() -> void: toggle_pause(); skip.emit())
	_main_box.add_child(_skip_button)
	_main_box.add_child(_button("Start again", func() -> void: toggle_pause(); restart.emit()))
	_main_box.add_child(_button("Leave the level", func() -> void: toggle_pause(); go_hub.emit()))
	_two_button = _button("Second player: join", func() -> void: toggle_pause(); second.emit())
	_main_box.add_child(_two_button)
	_main_box.add_child(_button("Settings", func() -> void: _show(_set_box)))
	_main_box.add_child(_button("Quit", func() -> void: get_tree().quit()))
	_play_box = _box()
	_play_box.add_child(_button("Play", _play))
	_play_box.add_child(_button("Learn the moves", func() -> void: _play(true); learn.emit()))
	_play_box.add_child(_button("Settings", func() -> void: _show(_set_box)))
	_play_box.add_child(_button("Quit", func() -> void: get_tree().quit()))
	_play_box.hide()
	_ask_box = _box()      # only the very first time
	_ask_box.add_child(_button("Yes, show me the moves", func() -> void: _play(true); learn.emit()))
	_ask_box.add_child(_button("No, straight to the game", func() -> void:
		Save.data.tutorial = 1
		Save.store()
		_play(true)))
	_ask_box.hide()
	_ask_note = _label(32, Control.PRESET_CENTER, Vector2(0, 66), HORIZONTAL_ALIGNMENT_CENTER, _pause, 600)
	_ask_note.text = "New here? A short lesson teaches every move"
	_set_box = _box()
	for row: Array in [["quality", "Graphics", ["Low", "Medium", "High", "Ultra"]], ["music", "Music", []], ["sound", "Effects", []], ["ambience", "World sounds", []], ["shake", "Camera shake", []], ["fps", "Show FPS", ["Off", "On"]]]:
		var b := _button("", func() -> void: pass)
		b.set_meta("row", row)
		b.pressed.connect(func() -> void: _turn(b, 1, true))
		_set_box.add_child(b)
		_name(b)
	_pad_button = _button("Controller", func() -> void: _show(_pad_box))
	_set_box.add_child(_pad_button)
	news = Updates.new()
	add_child(news)
	news.leaving.connect(func(run: String) -> void:
		Save.store()
		if run != "": OS.create_process(run, [])
		get_tree().quit())
	_news = _button(news.text, news.press)
	_set_box.add_child(_news)
	_set_box.add_child(_button("Back", func() -> void: _show(_home())))
	_set_box.hide()
	_pad_box = _box()
	_pad_box.add_theme_constant_override("separation", 10)
	for m: Array in Pads.MOVES:
		var b := _button("", func() -> void: pass)
		b.set_meta("move", m)
		b.pressed.connect(func() -> void: _listen(b))
		_pad_box.add_child(b)
	for row: Array in [["hand", "Move with", ["Left stick", "Right stick"]], ["stick", "Stick response", ["Quick", "Standard", "Steady"]], ["rumble", "Controller vibration", ["Off", "On"]]]:
		var b := _button("", func() -> void: pass)
		b.set_meta("row", row)
		b.pressed.connect(func() -> void: _turn(b, 1, true))
		_pad_box.add_child(b)
	_pad_box.add_child(_button("Standard controls", func() -> void:
		Pads.reset()
		_kept()))
	_pad_box.add_child(_button("Back", back))
	for b: Button in _pad_box.get_children(): b.custom_minimum_size.y = 60
	_relabel()
	_pad_box.hide()
	_foot = Label.new()
	_foot.add_theme_font_override("font", font(500))
	_foot.add_theme_font_size_override("font_size", 22)
	_foot.modulate = Color(1, 1, 1, 0.7)
	_foot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_pause.add_child(_foot)
	_foot.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_foot.offset_top = -80.0
	_foot.offset_bottom = -44.0
	_pause.hide()

## The next button pressed is the one for this move.
func _listen(b: Button) -> void:
	_wanted = b
	_wanted_t = 6.0
	_got = -1
	_relabel()

func _relabel() -> void:
	for b: Button in _pad_box.get_children():
		if b.has_meta("row"): _name(b)
		elif b.has_meta("move"):
			var m: Array = b.get_meta("move")
			b.text = "%s     %s" % [m[1], "Press a button" if b == _wanted else Pads.named(m[0])]

func _kept() -> void:
	_wanted = null
	_relabel()
	Save.store()
	changed.emit()

func _name(b: Button) -> void:
	var row: Array = b.get_meta("row")
	var v: Variant = Save.data.settings[row[0]]
	b.text = "%s     ‹  %s  ›" % [row[1], row[2][int(v)] if not row[2].is_empty() else "%d%%" % roundi(float(v) * 100.0)]

func _turn(b: Button, by: int, wrap: bool) -> void:
	var row: Array = b.get_meta("row")
	var top := (row[2] as Array).size() - 1 if not row[2].is_empty() else 5
	var v: float = Save.data.settings[row[0]]
	var i := roundi(v if not row[2].is_empty() else v * 5.0) + by
	i = posmod(i, top + 1) if wrap else clampi(i, 0, top)
	Save.data.settings[row[0]] = i if not row[2].is_empty() else i / 5.0
	_name(b)
	Save.store()
	changed.emit()

func _show(box: VBoxContainer) -> void:
	_wanted = null
	for b in [_main_box, _set_box, _pad_box, _play_box, _ask_box]:
		b.visible = b == box
	_ask_note.visible = box == _ask_box
	(box.get_child(0) as Button).grab_focus()

## The menu that settings goes back to.
func _home() -> VBoxContainer:
	return _play_box if waiting else _main_box

## In the settings, or a page of them.
func _deep() -> bool:
	return _set_box.visible or _pad_box.visible

func _play(sure := false) -> void:
	if not sure and Save.data.tutorial == 0 and Save.data.levels.is_empty():
		_show(_ask_box)
		return
	waiting = false
	closed = true
	_pause.hide()
	_pause.color.a = 0.72
	_lower(0.0)
	_title_t = 0.0
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	begun.emit()

## On the title screen the short menus sit lower, under the logo. Settings is a long list: it keeps
## the middle of the screen, and the logo makes way for it.
func _lower(by: float) -> void:
	for b: Control in [_play_box, _ask_box]:
		b.offset_top = by
		b.offset_bottom = by

## One step back: from settings to the menu, from the menu to the game.
func back() -> void:
	if waiting and _ask_box.visible:
		tick.emit(&"menu_back")
		_show(_play_box)
		return
	if waiting and not _deep():
		return
	tick.emit(&"menu_back")
	if _pad_box.visible:
		_show(_set_box)
		_pad_button.grab_focus()
		return
	if _set_box.visible:
		_show(_home())
		(_home().get_child(2 if waiting else 5) as Button).grab_focus()
	else:
		toggle_pause()

## Move through the menu with stick, d-pad or arrow keys; holding a direction repeats.
func _steer(dt: float) -> void:
	if busy:
		return
	var v := Vector2(Input.get_axis("ui_left", "ui_right"), Input.get_axis("ui_up", "ui_down"))
	var way := Vector2i.ZERO
	if _centre:
		_centre = v.length() > 0.3
		_tap = Vector2i.ZERO
		return
	if v.length() > 0.5:
		way = Vector2i(int(signf(v.x)), 0) if absf(v.x) > absf(v.y) else Vector2i(0, int(signf(v.y)))
	if _tap != Vector2i.ZERO:
		way = _tap
		_hold_way = _tap
		_hold_t = 0.38
		_tap = Vector2i.ZERO
	elif way != _hold_way:
		_hold_way = way
		_hold_t = 0.38
	elif way != Vector2i.ZERO:
		_hold_t -= dt
		if _hold_t > 0.0:
			return
		_hold_t = 0.11
	if way == Vector2i.ZERO:
		return
	var at := get_viewport().gui_get_focus_owner()
	if at == null or not at.is_visible_in_tree():
		(_set_box if _set_box.visible else _ask_box if _ask_box.visible else _home()).get_child(0).grab_focus()
		return
	if way.x != 0 and at.has_meta("row"):
		_turn(at as Button, way.x, false)
		tick.emit(&"menu_move")
		return
	var to := at.find_valid_focus_neighbor({Vector2i.UP: SIDE_TOP, Vector2i.DOWN: SIDE_BOTTOM, Vector2i.LEFT: SIDE_LEFT, Vector2i.RIGHT: SIDE_RIGHT}[way])
	if to and to != at:
		to.grab_focus()
		tick.emit(&"menu_move")

func toggle_pause() -> void:
	_pause.visible = not _pause.visible
	closed = not _pause.visible
	_hold_way = Vector2i.ZERO
	_centre = true
	Engine.time_scale = 1.0
	get_tree().paused = _pause.visible
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if _pause.visible else Input.MOUSE_MODE_HIDDEN
	if _pause.visible:
		(_main_box.get_child(3) as Button).visible = not in_hub and not in_map
		(_main_box.get_child(2) as Button).visible = not in_map
		_two_button.visible = not in_map
		(_main_box.get_child(3) as Button).text = "Leave the lesson" if teaching else "Leave the level"
		_skip_button.visible = teaching
		_show(_main_box)

func _input(e: InputEvent) -> void:
	if e is InputEventJoypadButton or (e is InputEventJoypadMotion and absf(e.axis_value) > 0.4):
		pad = true
	elif e is InputEventKey:
		pad = false
	if busy:
		return
	if _wanted and _pause.visible:      # all that matters now is which button it is
		var code := Pads.heard(e)
		if code >= 0 and _got < 0: _got = code
		elif _got >= 0 and Pads.let_go(e, _got):      # taken as it comes up, so nothing is held when the buttons change
			Pads.give(_wanted.get_meta("move")[0], _got)
			tick.emit(&"menu_pick")
			_kept()
		elif e is InputEventKey and e.pressed and not e.is_echo() and e.physical_keycode == KEY_ESCAPE:
			_wanted = null
			_relabel()
		get_viewport().set_input_as_handled()
		return
	if _pause.visible:
		if e.is_action_pressed("ui_cancel"):      # B or Esc
			back()
			get_viewport().set_input_as_handled()
			return
		for a in ["ui_up", "ui_down", "ui_left", "ui_right"]:      # _steer reads these
			if e.is_action(a):
				if e.is_action_pressed(a) and not e is InputEventJoypadMotion:
					_centre = false
					_tap = {"ui_up": Vector2i.UP, "ui_down": Vector2i.DOWN, "ui_left": Vector2i.LEFT, "ui_right": Vector2i.RIGHT}[a]
				get_viewport().set_input_as_handled()
				return
	if not e.is_action("pause"): return
	var fresh := e.is_action_pressed("pause") and not _pause_down      # a trigger sends many readings on its way down
	_pause_down = e.is_action_pressed("pause", true)
	if fresh and not waiting and not (_pause.visible and e.is_action("ui_accept")):
		tick.emit(&"menu_back" if _pause.visible else &"menu_pick")
		toggle_pause()
		get_viewport().set_input_as_handled()

func title(text: String, sub: String) -> void:
	_title_name.text = text
	_title_sub.text = sub
	_title_t = 0.0
	_done.hide()
	_done_t = 0.0

## The title screen, over the hub, until a button is pressed.
func intro() -> void:
	waiting = true
	_wait_t = 0.0
	_intro.modulate.a = 1.0
	_intro.show()
	_centre = true
	_lower(190.0)
	_pause.color.a = 0.0
	_pause.show()
	_show(_play_box)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

## A hundred small stars: one more life.
func life() -> void:
	_tell(2, "One more life", "Every %d small stars bring another" % Save.PER_LIFE)

func fade(to: float) -> void:
	_fade_to = to

func results(p: PlayerSim, secs: float, best: Dictionary, note: String) -> void:
	var got := 0
	for i in p.world.medals.size(): got |= int(p.world.medals[i].taken) << i
	var all := (got | _before) == 31 and got > 0 and not p.secret
	_done_row.put(got, _before, false)
	_done_row.reveal = -1.0
	_done_text[0].add_theme_color_override("font_color", GOLD if all else Color.WHITE)
	_done_text[0].text = "All five stars!" if all else "Hidden exit found!" if p.secret else "Star caught!" if p.bonus == 50 else "Level complete"
	_done_text[1].text = "%s%s" % [clock(secs), "     New best time!" if best.get("record", false) else ""]
	_done_text[2].text = "✦ %d" % p.dust
	_done_text[3].text = ""
	_done_text[4].text = note
	_done_t = 0.001

static func clock(secs: float) -> String:
	return "%d:%05.2f" % [int(secs) / 60, fmod(secs, 60.0)]

func _process(dt: float) -> void:
	_fps.visible = int(Save.data.settings.fps) == 1 and not busy
	if _fps.visible:
		_fps_t -= dt
		if _fps_t <= 0.0:      # twice a second, so it can be read
			_fps_t = 0.5
			_fps.text = "%d FPS" % roundi(Engine.get_frames_per_second())
	_fade.color.a = move_toward(_fade.color.a, _fade_to, dt * 3.2)
	_title_t += dt
	_wait_t += dt
	if _pause.visible:
		if not waiting: Mixer.muffle(0.75, dt)      # the world goes on behind a door
		else: _pause.color.a = move_toward(_pause.color.a, 0.72 if _deep() else 0.0, dt * 4.0)
		if _news.text != news.text: _news.text = news.text
		if _wanted:
			_wanted_t -= dt
			if _wanted_t <= 0.0:
				_wanted = null
				_relabel()
		var lit := get_viewport().gui_get_focus_owner()
		_foot.text = "Press the button you want for this     Any button already in use swaps over     Esc  Cancel" if _wanted else ("A  Choose" if pad else "Enter  Choose") + ("" if _play_box.visible else "      B  Back" if pad else "      Esc  Back") + ("      ‹ ›  Change" if lit and lit.has_meta("row") else "")
		if not _wanted: _steer(dt)
	if _intro.visible:
		_logo.visible = not _deep()
		_under.visible = _logo.visible
		var at := Curtain.logo_box(_intro.size)
		_logo.position = at.position
		_logo.size = at.size
		_logo.material.set_shader_parameter("glint", fmod(_wait_t, 7.0) * 0.9 - 2.6)
		if not waiting:
			_intro.modulate.a -= dt * 2.5
			_intro.visible = _intro.modulate.a > 0.0
		else:
			_title_t = 9.0
	if _joy_t >= 0.0:
		_joy_t += dt / maxf(Engine.time_scale, 0.1)
		_joy_row.reveal = _joy_t
	var joy := smoothstep(0.0, 0.25, _joy_t) * (1.0 - smoothstep(4.6, 5.4, _joy_t)) if _joy_t >= 0.0 else 0.0
	_joy.visible = joy > 0.0 and not _pause.visible and _done_t == 0.0
	_joy.modulate.a = joy
	for i in 3: _joy_text[i].modulate.a = smoothstep([0.1, 1.05, 1.7][i], [0.4, 1.3, 2.1][i], _joy_t)
	_joy_text[1].pivot_offset = _joy_text[1].size * 0.5
	_joy_text[1].scale = Vector2.ONE * lerpf(1.5, 1.0, smoothstep(1.05, 1.35, _joy_t))
	_card_t += dt
	var card := smoothstep(0.0, 0.25, _card_t) * (1.0 - smoothstep(5.5, 6.0, _card_t))
	_card.modulate.a = card
	if _done_t > 0.0 and _done_row.reveal < 0.0 and _done_t > 1.5: _done_row.reveal = 0.0
	_done_row.visible = _done_row.reveal >= 0.0
	for l in [_lives, _stars, _chip, _card, _dust, _extra, _time, _where, _speed, _help, _hint]:
		l.visible = not waiting and _done_t == 0.0 and not hush and not _pause.visible
	_air.visible = _dust.visible and _air.full > 0.0 and _air.left < _air.full * 0.985
	_trail.visible = _dust.visible and not in_hub and not teaching and not _boss.visible
	_stars.visible = _stars.visible and not in_hub and not teaching
	_lives.visible = _lives.visible and not teaching
	if teaching: _help.visible = false
	if not _hint.visible: _lesson.hide()
	_card.visible = _card.visible and card > 0.0
	_help.visible = _help.visible and card == 0.0
	var show := smoothstep(0.2, 0.9, _title_t) * (1.0 - smoothstep(2.8, 3.6, _title_t))
	_title.modulate.a = show if not _pause.visible else 0.0
	_title.position.y = (1.0 - smoothstep(0.2, 1.0, _title_t)) * 24.0
	if _done_t > 0.0:
		_done_t += dt
		_done.visible = _done_t > 0.9
		_done.modulate.a = smoothstep(0.9, 1.4, _done_t)
		for i in _done_text.size():
			_done_text[i].modulate.a = smoothstep(1.0 + i * 0.22, 1.3 + i * 0.22, _done_t)
	else:
		_done.hide()

func update(p: PlayerSim, secs: float) -> void:
	# the count towards the next life; in a lesson, just what was caught
	_dust.text = "✦ %d" % p.dust if teaching else "✦ %d / %d" % [int(Save.data.toward), Save.PER_LIFE]
	_lives.put(int(Save.data.lives))
	if not in_hub: _trail.follow(p)
	_speed.text = "" if in_hub else "%d m/s" % roundi(p.speed())
	var got := 0
	for i in p.world.medals.size(): got |= int(p.world.medals[i].taken) << i
	_stars.put(got, _before)
	_powers(p)
	_extra.text = "Spare: %s" % POWERS[p.reserve][0] if p.reserve > 0 else ""
	_time.text = "" if in_hub else clock(secs)
	_where.text = where
	var riding := not p.ride.is_empty()
	_help.text = (Pads.say("{jump} Jump, again in the air     {strike} Charge     {dash} Gallop     Down + {jump} Hop off") if pad else "Space Jump, again in the air     J Charge     K or Shift Gallop     ↓ + Space Hop off") if riding \
		else Pads.say("{jump} Jump / Glide     {strike} Strike / Carry, hold for Comet Fist     {dash} Run / Dash     {orbit} Orbit, hold for Little Moon     Down Roll / Slam / Enter     {pause} Pause") if pad \
		else "←→ or A D Run     Space Jump / Glide     J Strike / Carry, hold for Comet Fist     K or Shift Run / Dash     L Orbit, hold for Little Moon     ↓ or S Roll / Slam / Enter     Esc Pause"
	# the controls strip bows out once you're under way
	_help.modulate.a = 0.75 * (1.0 if in_hub or riding else 1.0 - smoothstep(20.0, 24.0, secs))
	_hint.text = ""
	_lessons(p)
	for l in p.world.locks:
		if not l.has("what") and not l.open and p.pos.x > l.x0 - 1.0 and p.pos.x < l.x + 1.0 and absf(p.pos.y - l.y) < 16.0 and _card_t > 6.0:
			_hint.text = "Light the moonstones to part the veil     %d of 3" % l.stones.filter(func(s: Dictionary) -> bool: return s.lit).size()
	for q in p.world.portals:
		if p.pos.distance_to(q.pos) < 2.2:
			var best := Save.level(q.level)
			var name := Worlds.door(q.level)
			if q.level < Worlds.ALL: name = "World %d-%s   %s" % [q.level / Worlds.PER + 1, "Secret" if Worlds.is_secret(q.level) else str(q.level % Worlds.PER + 1), name]
			elif q.level >= Worlds.WAY and q.level != Worlds.MAP: name = "World %d   %s" % [q.level - Worlds.WAY + 1, name]
			var home := Worlds.world(q.level) if q.level < Worlds.WAY else 0
			if q.open and q.level >= Worlds.WAY: _hint.text = name + "\nPress %s to climb in" % ("Down" if pad else "↓")
			elif q.open: _hint.text = name + "\nPress %s to enter" % ("Down" if pad else "↓") + ("     Best %s" % clock(best.time) if best.has("time") else "")
			elif q.get("hidden", false): _hint.text = "Something is hidden here\n%d of %d stars caught in %s" % [Worlds.stars(home), Worlds.STARS, Worlds.NAMES[home]]
			elif q.level >= Worlds.WAY: _hint.text = name + "\nFinish every level here to unlock it     %d of %d" % [Worlds.finished(q.level - Worlds.WAY - 1), Worlds.LEVELS]
			else: _hint.text = name + "\nFinish the level before to open"
	_air.full = p.world.air
	_air.left = p.air
	_air.queue_redraw()
	if _hint.text == "":      # what a shut door is waiting for
		for g in p.world.gates:
			if g.on or p.pos.distance_to(g.pos) > (9.0 if g.span else 5.0) or absf(p.pos.x - g.pos.x) > 5.0: continue
			var lit := int(p.world.dials.get(g.id, 0))
			if g.need > 1: _hint.text = "%s     %d of %d" % ["This bridge needs its lights" if g.span else "Locked", lit, g.need]
			elif not g.span: _hint.text = "Locked. Something nearby opens it"
			break
	var b := p.world.boss
	if _hint.text == "" and not b.is_empty(): _hint.text = Duel.hint(b)
	_boss.visible = not b.is_empty() and not b.state in ["sleep", "dead"]
	if _boss.visible:
		_boss_name.text = String(b.name).to_upper()
		var wide: float = 612.0 / float(b.most)
		for i in 8:
			var back := _boss_fill[i].get_parent() as Control
			back.visible = i < b.most
			back.offset_left = -306.0 + i * wide; back.offset_right = back.offset_left + wide - 6.0
			_boss_fill[i].size.x = wide - 10.0
			_boss_fill[i].visible = i < b.hp
