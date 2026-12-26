class_name Epilogue
extends CanvasLayer
## The words and the timing of each world's ending, over the pictures course/tale.gd makes. A press moves on.

## Each world: [picture, seconds, line, small line]
const SHOTS := [
	[["watch", 6.0, "The Magnetar falls silent.", ""], ["close", 8.0, "Piece by piece, the Halo closes its ring again.", ""],
		["next", 7.0, "And out in the dark, a comet is going cold.", "Its heart is the last one it has"]],
	[["watch", 6.0, "The Cold Heart is warm once more.", ""], ["close", 8.0, "The ice lets go, and the old sea underneath wakes up.", ""],
		["next", 7.0, "But far ahead, a sun is running down.", "Someone has been winding it like a clock"]],
	[["watch", 6.0, "The Regulator stops. For a moment, so does everything.", ""], ["close", 8.0, "Then the sun takes a breath of its own.", ""],
		["next", 7.0, "Its light reaches a forest that has not seen a morning in years.", "Something down in the roots does not want one"]],
	[["watch", 6.0, "The Rootmother lets go of the earth.", ""], ["close", 8.0, "All over the Grove, the night flowers open.", ""],
		["next", 7.0, "Above them, one by one, the stars are going out.", "There is only one place left to go"]],
	[["watch", 6.5, "The Devourer has eaten every light but one.", ""], ["close", 9.5, "And that one, it cannot keep.", ""],
		["by0", 8.2, "The Shattered Halo", "Whole again"], ["by1", 8.2, "The Sunken Comet", "On its way, with the tide in"], ["by2", 8.2, "The Clockwork Sun", "Keeping its own time"],
		["by3", 8.2, "The Grove", "Awake all night, on purpose"], ["by4", 8.2, "The First Star", "Where all of it began"],
		["home", 32.0, "", ""]]]
## Shown one after the other over the last picture.
const CREDITS := [["Five worlds, still turning, because one small star kept running.", ""], ["ORBIT RUNNER", "A game by techytj"],
	["Special thanks to my son, Gavin", "For all his ideas for the game, and all his help testing it"],
	["Rocks, plants and cloth scanned by Poly Haven", "Typeface: Inter, by Rasmus Andersson     Engine: Godot     Models: Blender"], ["Thank you for playing", "-"]]

signal over
var on := false
var stage: Tale
var _t := 0.0
var _which := 0
var _line := 0
var _lt := 0.0
var _card := 0
var _ct := 0.0
var _text: Label
var _small: Label
var _foot: Label
var _bars: Array[ColorRect] = []
var _dark: ColorRect
var _shade: TextureRect
var _out := 0.0

func _ready() -> void:
	layer = 40
	process_mode = Node.PROCESS_MODE_ALWAYS
	_shade = TextureRect.new()      # keeps the words clear over a bright picture
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(0, 0, 0, 0), Color(0, 0, 0, 0.62)])
	var gt := GradientTexture2D.new()
	gt.gradient = g; gt.fill_to = Vector2(0, 1); gt.width = 4; gt.height = 128
	_shade.texture = gt
	_shade.stretch_mode = TextureRect.STRETCH_SCALE
	add_child(_shade)
	_shade.anchor_right = 1.0; _shade.anchor_top = 0.62; _shade.anchor_bottom = 1.0
	for top in 2:
		var b := ColorRect.new()
		b.color = Color.BLACK
		add_child(b)
		b.anchor_right = 1.0
		b.anchor_top = float(top); b.anchor_bottom = float(top)
		_bars.append(b)
	for row: Array in [[44, 600, 0.838, Color.WHITE], [27, 500, 0.892, Color(1.0, 0.88, 0.66)], [21, 500, 0.965, Color(1, 1, 1, 0.55)]]:
		var l := Label.new()
		l.add_theme_font_override("font", Hud.font(row[1]))
		l.add_theme_font_size_override("font_size", row[0])
		l.add_theme_color_override("font_color", row[3])
		l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.55))
		l.add_theme_constant_override("shadow_outline_size", 9)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		add_child(l)
		l.anchor_left = 0.10; l.anchor_right = 0.90
		l.anchor_top = row[2]; l.anchor_bottom = row[2]
		l.grow_vertical = Control.GROW_DIRECTION_BOTH
		if _text == null: _text = l
		elif _small == null: _small = l
		else: _foot = l
	_dark = ColorRect.new()
	_dark.color = Color.BLACK
	add_child(_dark)
	_dark.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hide()

func begin(which: int, on_stage: Tale) -> void:
	on = true
	_which = which
	stage = on_stage
	_t = 0.0; _line = 0; _lt = 0.0; _out = 0.0; _card = 0; _ct = 0.0
	_words()
	show()

func shot() -> Array: return SHOTS[_which][_line]
func _last() -> bool: return _line == SHOTS[_which].size() - 1
func _ending() -> bool: return _which == Worlds.WORLDS - 1 and _last()

func _words() -> void:
	_text.text = CREDITS[_card][0] if _ending() else shot()[2]
	_small.text = CREDITS[_card][1] if _ending() else shot()[3]
	if _small.text == "-":
		var stars := 0
		var hidden := 0
		for i in Worlds.ALL:
			for k in 5: stars += (Save.stars(i) >> k) & 1
		for i in Worlds.WORLDS: hidden += 1 if Worlds.secret_open(i) else 0
		_small.text = "%d of %d stars     %d of %d secret levels" % [stars, Worlds.ALL * 5, hidden, Worlds.WORLDS]

func next() -> void:
	if not on or _lt < 0.5 or _out > 0.0: return
	if _ending() and _card < CREDITS.size() - 1:
		if _ct < 0.5: return
		_card += 1
		_ct = 0.0
		_words()
	elif not _last():
		_line += 1
		_lt = 0.0; _ct = 0.0
		_words()
	else: _out = 0.001

func update(dt: float) -> void:
	if not on: return
	_t += dt; _lt += dt; _ct += dt
	var secs: float = shot()[1]
	if not _last() and _lt >= secs: next()
	elif _ending() and _card < CREDITS.size() - 1 and _ct > 6.0: next()
	secs = shot()[1]
	stage.update(shot()[0], _lt, secs, dt)
	var hold := 6.0 if _ending() and _card < CREDITS.size() - 1 else secs
	var stays := _last() and not (_ending() and _card < CREDITS.size() - 1)
	var go := 1.0 if stays else 1.0 - smoothstep(hold - 0.7, hold - 0.15, _ct)
	_text.modulate.a = smoothstep(0.5, 1.4, _ct) * go
	_small.modulate.a = smoothstep(1.3, 2.2, _ct) * go
	_foot.text = "%s  Continue" % Pads.named("jump") if not Input.get_connected_joypads().is_empty() else "Space  Continue"
	_foot.modulate.a = smoothstep(1.5, 2.5, _t)
	var tall := get_viewport().get_visible_rect().size.y * 0.075 * smoothstep(0.0, 1.2, _t)
	_bars[0].offset_bottom = tall
	_bars[1].offset_top = -tall
	if _out > 0.0: _out += dt
	var dip := 1.0 - smoothstep(0.0, 0.45, _lt)      # each picture opens out of the dark
	if not _last(): dip = maxf(dip, smoothstep(secs - 0.28, secs, _lt))
	_dark.color.a = maxf(dip, smoothstep(0.0, 0.7, _out))
	if _out > 0.75:
		on = false
		over.emit()
