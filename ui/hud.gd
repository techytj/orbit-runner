class_name Hud
extends CanvasLayer
## Readouts, level titles, results, the boss's health, and the pause and settings menus.

signal begun      # Play was chosen on the title screen
signal restart
signal go_hub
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
var _extra: Label
var _time: Label
var _help: Label
var _hint: Label
var _title: Control
var _title_name: Label
var _title_sub: Label
var _title_t := 9.0
var _boss: Control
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
var _play_box: VBoxContainer
var busy := false         # the curtain is moving: nothing can be pressed
var hush := false         # clear the screen while he is dying
var waiting := false      # on the title screen
var _wait_t := 0.0
var _fade_to := 0.0
var in_hub := false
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
	_extra = _label(30, Control.PRESET_TOP_LEFT, Vector2(48, 88))
	_time = _label(32, Control.PRESET_CENTER_TOP, Vector2(0, 36), C)
	_speed = _label(40, Control.PRESET_TOP_RIGHT, Vector2(-48, 32), HORIZONTAL_ALIGNMENT_RIGHT)
	_help = _label(22, Control.PRESET_CENTER_BOTTOM, Vector2(0, -62), C)
	_hint = _label(34, Control.PRESET_CENTER_BOTTOM, Vector2(0, -190), C)
	_title = _layer()
	_title_name = _label(92, Control.PRESET_CENTER_TOP, Vector2(0, 130), C, _title, 800)
	_title_sub = _label(30, Control.PRESET_CENTER_TOP, Vector2(0, 246), C, _title, 500)
	_title_sub.add_theme_color_override("font_color", Color(1.0, 0.86, 0.6))
	_boss = _layer()
	var bl := _label(28, Control.PRESET_CENTER_TOP, Vector2(0, 92), C, _boss, 700)
	bl.text = "THE MAGNETAR"
	for i in 3:
		var back := ColorRect.new()
		back.color = Color(0, 0, 0, 0.5)
		_boss.add_child(back)
		back.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
		back.offset_left = -306 + i * 206; back.offset_right = back.offset_left + 200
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
	_done.hide()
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
	sub.text = "T H E   S H A T T E R E D   H A L O"
	sub.add_theme_color_override("font_color", Color(1.0, 0.86, 0.6))
	_intro.hide()
	move_child(_intro, _pause.get_index())      # the menu sits on top of the shading
	_fade = ColorRect.new()
	_fade.color = Color(0.01, 0.01, 0.03, 0.0)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fade)
	_fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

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

func _make_pause() -> void:
	_pause = ColorRect.new()
	_pause.color = Color(0.02, 0.03, 0.08, 0.72)
	add_child(_pause)
	_pause.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_main_box = _box()
	_main_box.add_child(_button("Resume", toggle_pause))
	_main_box.add_child(_button("Start again", func() -> void: toggle_pause(); restart.emit()))
	_main_box.add_child(_button("Back to the Halo", func() -> void: toggle_pause(); go_hub.emit()))
	_two_button = _button("Second player: join", func() -> void: toggle_pause(); second.emit())
	_main_box.add_child(_two_button)
	_main_box.add_child(_button("Settings", func() -> void: _show(_set_box)))
	_main_box.add_child(_button("Quit", func() -> void: get_tree().quit()))
	_play_box = _box()
	_play_box.add_child(_button("Play", _play))
	_play_box.add_child(_button("Settings", func() -> void: _show(_set_box)))
	_play_box.add_child(_button("Quit", func() -> void: get_tree().quit()))
	_play_box.hide()
	_set_box = _box()
	for row: Array in [["quality", "Graphics", ["Low", "Medium", "High", "Ultra"]], ["music", "Music", []], ["sound", "Effects", []], ["ambience", "World sounds", []], ["shake", "Camera shake", []]]:
		var b := _button("", func() -> void: pass)
		b.set_meta("row", row)
		b.pressed.connect(func() -> void: _turn(b, 1, true))
		_set_box.add_child(b)
		_name(b)
	_set_box.add_child(_button("Back", func() -> void: _show(_home())))
	_set_box.hide()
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
	for b in [_main_box, _set_box, _play_box]:
		b.visible = b == box
	(box.get_child(0) as Button).grab_focus()

## The menu that settings goes back to.
func _home() -> VBoxContainer:
	return _play_box if waiting else _main_box

func _play() -> void:
	waiting = false
	closed = true
	_pause.hide()
	_pause.color.a = 0.72
	_lower(0.0)
	_title_t = 0.0
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	begun.emit()

## On the title screen the menus sit lower, under the logo.
func _lower(by: float) -> void:
	for b: Control in [_play_box, _set_box]:
		b.offset_top = by
		b.offset_bottom = by

## One step back: from settings to the menu, from the menu to the game.
func back() -> void:
	if waiting and not _set_box.visible:
		return
	tick.emit(&"menu_back")
	if _set_box.visible:
		_show(_home())
		(_home().get_child(1 if waiting else 4) as Button).grab_focus()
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
		(_set_box if _set_box.visible else _home()).get_child(0).grab_focus()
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
		(_main_box.get_child(2) as Button).visible = not in_hub
		_show(_main_box)

func _input(e: InputEvent) -> void:
	if e is InputEventJoypadButton or (e is InputEventJoypadMotion and absf(e.axis_value) > 0.4):
		pad = true
	elif e is InputEventKey:
		pad = false
	if busy:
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
	if e.is_action_pressed("pause") and not waiting:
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

func fade(to: float) -> void:
	_fade_to = to

func results(p: PlayerSim, secs: float, best: Dictionary, note: String) -> void:
	var slots := ""
	for m in p.world.medals: slots += "★ " if m.taken else "☆ "
	_done_text[0].text = "Hidden exit found!" if p.secret else "Star caught!" if p.bonus == 50 else "Level complete"
	_done_text[1].text = "%s%s" % [clock(secs), "     New best time!" if best.get("record", false) else ""]
	_done_text[2].text = "✦ %d" % p.dust
	_done_text[3].text = slots
	_done_text[4].text = note
	_done_t = 0.001

static func clock(secs: float) -> String:
	return "%d:%05.2f" % [int(secs) / 60, fmod(secs, 60.0)]

func _process(dt: float) -> void:
	_fade.color.a = move_toward(_fade.color.a, _fade_to, dt * 3.2)
	_title_t += dt
	_wait_t += dt
	if _pause.visible:
		if not waiting: Mixer.muffle(0.75, dt)      # the world goes on behind a door
		_foot.text = ("A  Choose" if pad else "Enter  Choose") + ("" if _play_box.visible else "      B  Back" if pad else "      Esc  Back") + ("      ‹ ›  Change" if _set_box.visible else "")
		_steer(dt)
	if _intro.visible:
		var at := Curtain.logo_box(_intro.size)
		_logo.position = at.position
		_logo.size = at.size
		_logo.material.set_shader_parameter("glint", fmod(_wait_t, 7.0) * 0.9 - 2.6)
		if not waiting:
			_intro.modulate.a -= dt * 2.5
			_intro.visible = _intro.modulate.a > 0.0
		else:
			_title_t = 9.0
	for l in [_dust, _extra, _time, _speed, _help, _hint]:
		l.visible = not waiting and _done_t == 0.0 and not hush and not _pause.visible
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
	_dust.text = "✦ %d" % (p.dust + (int(Save.data.dust) if in_hub else 0))
	_speed.text = "" if in_hub else "%d m/s" % roundi(p.speed())
	var slots := ""
	for m in p.world.medals:
		slots += "★" if m.taken else "☆"
	_extra.text = slots + ("\nSpare: %s" % ["", "Star core", "Solar"][p.reserve] if p.reserve > 0 else "")
	_time.text = "" if in_hub else clock(secs)
	var riding := not p.ride.is_empty()
	_help.text = ("A Jump, again in the air     X Charge     B or RB Gallop     Down + A Hop off" if pad else "Space Jump, again in the air     J Charge     K or Shift Gallop     ↓ + Space Hop off") if riding \
		else "A Jump / Glide     X Strike / Carry     B or RB Run / Dash     RT Orbit     Down Roll / Slam / Enter     Menu Pause" if pad \
		else "←→ or A D Run     Space Jump / Glide     J Strike / Carry     K or Shift Run / Dash     L Orbit     ↓ or S Roll / Slam / Enter     Esc Pause"
	# the controls strip bows out once you're under way
	_help.modulate.a = 0.75 * (1.0 if in_hub or riding else 1.0 - smoothstep(20.0, 24.0, secs))
	_hint.text = ""
	for q in p.world.portals:
		if p.pos.distance_to(q.pos) < 2.2:
			var best := Save.level(q.level)
			_hint.text = WorldOne.LEVELS[q.level] + ("\nPress %s to enter" % ("Down" if pad else "↓") if q.open else "\nFinish the level before to open") \
				+ ("     Best %s" % clock(best.time) if best.has("time") else "")
	var b := p.world.boss
	_boss.visible = not b.is_empty() and not b.state in ["sleep", "dead"]
	if _boss.visible:
		for i in 3: _boss_fill[i].visible = i < b.hp
