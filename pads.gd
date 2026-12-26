class_name Pads
extends RefCounted
## The controller: which button does what, and what each is called on screen. Menus always use A, B and the d-pad,
## so no choice made here can lock anyone out of them.

## The moves that can be put on another button, and their names in the menu.
const MOVES := [["jump", "Jump / Glide"], ["strike", "Strike / Carry"], ["dash", "Run / Dash"], ["orbit", "Orbit / Little Moon"], ["respawn", "Back to checkpoint"], ["pause", "Pause"]]
const TRIGGER := 100      # a trigger is its axis plus this
const STANDARD := {jump = [0], strike = [2], dash = [1, 10], orbit = [3, 105], respawn = [4], pause = [6]}
const NAMES := {0: "A", 1: "B", 2: "X", 3: "Y", 4: "View", 6: "Menu", 7: "Left stick click", 8: "Right stick click", 9: "LB", 10: "RB", 104: "LT", 105: "RT",
	15: "Share", 16: "Paddle 1", 17: "Paddle 2", 18: "Paddle 3", 19: "Paddle 4"}
const DEAD: Array[float] = [0.15, 0.3, 0.45]      # how far the stick must lean before he moves
const KEYS := {jump = [KEY_SPACE], strike = [KEY_J, KEY_X], dash = [KEY_K, KEY_SHIFT], orbit = [KEY_L, KEY_E], respawn = [KEY_R], pause = [KEY_ESCAPE]}

static func has(move: String) -> Array:
	var own: Variant = (Save.data.settings.buttons as Dictionary).get(move)
	var out := []
	if own is Array:
		for c: Variant in own:
			if (c is float or c is int) and NAMES.has(int(c)): out.append(int(c))
	return (STANDARD[move] as Array).duplicate() if out.is_empty() else out

## Put a move on a button. Whatever was there moves to the button this one leaves, so nothing is ever without one.
static func give(move: String, code: int) -> void:
	var all := {}
	for m: Array in MOVES: all[m[0]] = has(m[0])
	var left: int = all[move][0]
	for m: String in all:
		if m == move or not code in all[m]: continue
		all[m].erase(code)
		if all[m].is_empty(): all[m].append(left)
	all[move] = [code]
	Save.data.settings.buttons = all

static func reset() -> void:
	Save.data.settings.merge({buttons = {}, hand = 0, stick = 1, rumble = 1}, true)

## The button in this event, or -1.
static func heard(e: InputEvent) -> int:
	if e is InputEventJoypadButton and e.pressed and NAMES.has(int(e.button_index)): return e.button_index
	if e is InputEventJoypadMotion and e.axis in [JOY_AXIS_TRIGGER_LEFT, JOY_AXIS_TRIGGER_RIGHT] and e.axis_value > 0.6: return TRIGGER + e.axis
	return -1

## Whether this event is that button being let go.
static func let_go(e: InputEvent, code: int) -> bool:
	if code >= TRIGGER: return e is InputEventJoypadMotion and e.axis == code - TRIGGER and e.axis_value < 0.3
	return e is InputEventJoypadButton and not e.pressed and e.button_index == code

static func named(move: String) -> String:
	return " or ".join(has(move).map(func(c: int) -> String: return NAMES[c]))

## Text with {jump}, {strike} and so on, in this player's own buttons.
static func say(text: String) -> String:
	if not "{" in text: return text
	for m: Array in MOVES: text = text.replace("{%s}" % m[0], named(m[0]))
	return text.replace("{move}", "right stick" if hand() == 1 else "left stick")

static func hand() -> int:
	return clampi(int(Save.data.settings.hand), 0, 1)

## The axes of the stick he is moved with.
static func across() -> JoyAxis:
	return JOY_AXIS_RIGHT_X if hand() == 1 else JOY_AXIS_LEFT_X

static func along() -> JoyAxis:
	return JOY_AXIS_RIGHT_Y if hand() == 1 else JOY_AXIS_LEFT_Y

static func dead() -> float:
	return DEAD[clampi(int(Save.data.settings.stick), 0, 2)]

static func apply() -> void:
	_bind("left", [KEY_A, KEY_LEFT], [JOY_BUTTON_DPAD_LEFT], [[across(), -1.0]], dead())
	_bind("right", [KEY_D, KEY_RIGHT], [JOY_BUTTON_DPAD_RIGHT], [[across(), 1.0]], dead())
	_bind("down", [KEY_S, KEY_DOWN], [JOY_BUTTON_DPAD_DOWN], [])
	for m: Array in MOVES:
		var codes := has(m[0])
		_bind(m[0], KEYS[m[0]], codes.filter(func(c: int) -> bool: return c < TRIGGER), codes.filter(func(c: int) -> bool: return c >= TRIGGER).map(func(c: int) -> Array: return [c - TRIGGER, 1.0]))
	_bind("fullscreen", [KEY_F11], [], [])

static func _bind(name: String, keys: Array, buttons: Array, axes: Array, least := 0.3) -> void:
	if InputMap.has_action(name):
		Input.action_release(name)      # or one held just now would never be let go
		InputMap.erase_action(name)
	InputMap.add_action(name, least)
	for k: int in keys:
		var e := InputEventKey.new()
		e.physical_keycode = k as Key
		InputMap.action_add_event(name, e)
	for b: int in buttons:
		var e := InputEventJoypadButton.new()
		e.button_index = b as JoyButton
		e.device = -1
		InputMap.action_add_event(name, e)
	for a: Array in axes:
		var e := InputEventJoypadMotion.new()
		e.axis = int(a[0]) as JoyAxis
		e.axis_value = a[1]
		e.device = -1
		InputMap.action_add_event(name, e)
