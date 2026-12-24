class_name Hud
extends CanvasLayer
## Clean readouts plus a controls strip that follows whichever device was used last.

signal restart
signal next_course
var _extra: Label
var _speed: Label
var _dust: Label
var _time: Label
var _help: Label
var _done: Label
var _pause: Control
var pad := false

func _label(size: int, preset: int, at: Vector2, align := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Label.new()
	var f := SystemFont.new()
	f.font_names = PackedStringArray(["Inter", "Noto Sans", "sans-serif"])
	f.font_weight = 600
	l.add_theme_font_override("font", f)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.5))
	l.add_theme_constant_override("shadow_offset_y", 2)
	l.horizontal_alignment = align
	add_child(l)
	l.set_anchors_and_offsets_preset(preset)
	l.grow_horizontal = Control.GROW_DIRECTION_BOTH if align == HORIZONTAL_ALIGNMENT_CENTER else (Control.GROW_DIRECTION_BEGIN if align == HORIZONTAL_ALIGNMENT_RIGHT else Control.GROW_DIRECTION_END)
	l.position += at
	return l

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_dust = _label(40, Control.PRESET_TOP_LEFT, Vector2(48, 32))
	_dust.add_theme_color_override("font_color", Color(1.0, 0.85, 0.5))
	_extra = _label(30, Control.PRESET_TOP_LEFT, Vector2(48, 88))
	_time = _label(32, Control.PRESET_CENTER_TOP, Vector2(0, 36), HORIZONTAL_ALIGNMENT_CENTER)
	_speed = _label(40, Control.PRESET_TOP_RIGHT, Vector2(-48, 32), HORIZONTAL_ALIGNMENT_RIGHT)
	_help = _label(22, Control.PRESET_CENTER_BOTTOM, Vector2(0, -62), HORIZONTAL_ALIGNMENT_CENTER)
	_help.modulate.a = 0.75
	_done = _label(76, Control.PRESET_CENTER_TOP, Vector2(0, 120), HORIZONTAL_ALIGNMENT_CENTER)
	pad = not Input.get_connected_joypads().is_empty()
	_make_pause()

func _make_pause() -> void:
	_pause = ColorRect.new()
	_pause.color = Color(0.02, 0.03, 0.08, 0.72)
	add_child(_pause)
	_pause.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	_pause.add_child(box)
	box.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	box.grow_vertical = Control.GROW_DIRECTION_BOTH
	for item: Array in [["Resume", func() -> void: toggle_pause()], ["Start again", func() -> void: toggle_pause(); restart.emit()], ["Next course", func() -> void: toggle_pause(); next_course.emit()], ["Quit", func() -> void: get_tree().quit()]]:
		var b := Button.new()
		b.text = item[0]
		b.custom_minimum_size = Vector2(380, 68)
		b.add_theme_font_size_override("font_size", 28)
		for state: String in ["normal", "hover", "focus", "pressed"]:
			var sb := StyleBoxFlat.new()
			var hot := state != "normal"
			sb.bg_color = Color(0.32, 0.55, 1.0, 0.32) if hot else Color(1, 1, 1, 0.06)
			sb.border_color = Color(0.6, 0.8, 1.0, 0.9) if hot else Color(1, 1, 1, 0.14)
			sb.set_border_width_all(2 if hot else 1)
			sb.set_corner_radius_all(16)
			b.add_theme_stylebox_override(state, sb)
		b.pressed.connect(item[1])
		box.add_child(b)
	_pause.hide()

func toggle_pause() -> void:
	_pause.visible = not _pause.visible
	get_tree().paused = _pause.visible
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if _pause.visible else Input.MOUSE_MODE_HIDDEN
	if _pause.visible:
		(_pause.get_child(0).get_child(0) as Button).grab_focus()

func _input(e: InputEvent) -> void:
	if e is InputEventJoypadButton or (e is InputEventJoypadMotion and absf(e.axis_value) > 0.4):
		pad = true
	elif e is InputEventKey:
		pad = false
	if e.is_action_pressed("pause"):
		toggle_pause()
		get_viewport().set_input_as_handled()

func update(p: PlayerSim, secs: float) -> void:
	_dust.text = "✦ %d" % p.dust
	_speed.text = "%d m/s" % roundi(p.speed())
	var slots := ""
	for m in p.world.medals:
		slots += "★" if m.taken else "☆"
	_extra.text = slots + ("\nSpare: %s" % ["", "Star core", "Solar"][p.reserve] if p.reserve > 0 else "")
	_time.text = "%d:%05.2f" % [int(secs) / 60, fmod(secs, 60.0)]
	var riding := not p.ride.is_empty()
	_help.text = ("A Jump, again in the air     X Charge     B or RB Gallop     Down + A Hop off" if pad else "Space Jump, again in the air     J Charge     K or Shift Gallop     ↓ + Space Hop off") if riding \
		else "A Jump / Glide     X Strike / Carry     B or RB Run / Dash     RT Orbit     Down Roll / Slam / Enter     Menu Pause" if pad \
		else "←→ or A D Run     Space Jump / Glide     J Strike / Carry     K or Shift Run / Dash     L Orbit     ↓ or S Roll / Slam / Enter     Esc Pause"
	_done.text = "%s\n%s   +%d\n%s" % ["Star caught!" if p.bonus == 50 else "Course complete", _time.text, p.bonus, "A for the next course" if pad else "Space for the next course"] if p.finished else ""
