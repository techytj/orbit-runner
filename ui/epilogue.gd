class_name Epilogue
extends CanvasLayer
## A few quiet lines after each world's last level, over a picture of what comes next. A press moves on.

const LINES := [
	["The Magnetar falls silent.", "Piece by piece, the Halo closes its ring again.", "And out of the dark comes a comet, with something warm still beating inside it."],
	["The Cold Heart is warm once more.", "Under the ice, the old sea wakes, and every bell in the reef is ringing.", "But far ahead a sun is running down."],
	["The Regulator stops. For a moment, so does everything.", "Then the sun takes a breath of its own.", "Halo, comet and sun: three lights in the dark, because one small star kept running."]]
const NEXT := ["Its light is the last one the comet needs", "Its light is the last one the sun needs", "Thank you for playing"]
signal over
var on := false
var _t := 0.0
var _which := 0
var _line := 0
var _lt := 0.0
var _back: ColorRect
var _text: Label
var _small: Label
var _foot: Label
var _out := 0.0

func _ready() -> void:
	layer = 40
	process_mode = Node.PROCESS_MODE_ALWAYS
	_back = ColorRect.new()
	add_child(_back)
	_back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var m := ShaderMaterial.new()
	m.shader = load("res://render/epilogue.gdshader")
	m.set_shader_parameter("noise", Materials.noise())
	_back.material = m
	for row: Array in [[44, 600, 0.80, Color.WHITE], [30, 600, 0.885, Color(1.0, 0.86, 0.6)], [22, 500, 0.945, Color(1, 1, 1, 0.6)]]:
		var l := Label.new()
		l.add_theme_font_override("font", Hud.font(row[1]))
		l.add_theme_font_size_override("font_size", row[0])
		l.add_theme_color_override("font_color", row[3])
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_back.add_child(l)
		l.anchor_left = 0.12; l.anchor_right = 0.88
		l.anchor_top = row[2]; l.anchor_bottom = row[2]
		l.grow_vertical = Control.GROW_DIRECTION_BOTH
		if _text == null: _text = l
		elif _small == null: _small = l
		else: _foot = l
	hide()

func begin(which: int) -> void:
	on = true
	_which = which
	_t = 0.0; _line = 0; _lt = 0.0; _out = 0.0
	(_back.material as ShaderMaterial).set_shader_parameter("kind", which)
	_text.text = LINES[which][0]
	_small.text = ""
	_back.modulate = Color(0, 0, 0, 1)
	show()

func next() -> void:
	if not on or _lt < 0.5 or _out > 0.0: return
	if _line < 2:
		_line += 1
		_lt = 0.0
		_text.text = LINES[_which][_line]
	else:
		_out = 0.001

func _process(dt: float) -> void:
	if not on: return
	_t += dt
	_lt += dt
	if _line < 2 and _lt > 5.0: next()
	if _line == 2 and _lt > 2.0 and _small.text == "":
		_small.text = NEXT[_which]
		if _which == 2:
			var found := 0
			for i in 3: found += 1 if Worlds.secret_open(i) else 0
			_small.text += "     %d of 3 secret levels found" % found
	_small.modulate.a = smoothstep(2.0, 2.8, _lt) if _line == 2 else 0.0
	_text.modulate.a = smoothstep(0.0, 0.8, _lt) * (1.0 - smoothstep(4.4, 5.0, _lt) if _line < 2 else 1.0)
	_foot.text = "A  Continue" if not Input.get_connected_joypads().is_empty() else "Space  Continue"
	_foot.modulate.a = smoothstep(1.2, 2.0, _t)
	var m: ShaderMaterial = _back.material
	m.set_shader_parameter("t", _t)
	m.set_shader_parameter("size", _back.size)
	if _out > 0.0: _out += dt
	var k := smoothstep(0.0, 1.0, _t) * (1.0 - smoothstep(0.0, 0.6, _out))
	_back.modulate = Color(k, k, k, 1)
	if _out > 0.65:
		on = false
		over.emit()
