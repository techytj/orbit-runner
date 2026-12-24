extends SceneTree
## Presses every real key and controller button and checks the game reads the right action.
var fails := 0
func check(name: String, ok: bool) -> void:
	print("%s %s" % ["PASS" if ok else "FAIL", name])
	fails += 0 if ok else 1

func key(k: Key, on: bool) -> InputEvent:
	var e := InputEventKey.new()
	e.physical_keycode = k; e.keycode = k; e.pressed = on
	return e
func button(b: JoyButton, on: bool) -> InputEvent:
	var e := InputEventJoypadButton.new()
	e.button_index = b; e.pressed = on; e.pressure = 1.0 if on else 0.0
	return e
func axis(a: JoyAxis, v: float) -> InputEvent:
	var e := InputEventJoypadMotion.new()
	e.axis = a; e.axis_value = v
	return e

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	Save.live = false
	var game: Node = load("res://main.tscn").instantiate()
	game.course = 100
	root.add_child(game)
	await process_frame
	var cases := [
		["keyboard right", key(KEY_RIGHT, true), key(KEY_RIGHT, false), func(i: PlayerInput) -> bool: return i.x == 1.0],
		["keyboard left (A)", key(KEY_A, true), key(KEY_A, false), func(i: PlayerInput) -> bool: return i.x == -1.0],
		["keyboard down", key(KEY_DOWN, true), key(KEY_DOWN, false), func(i: PlayerInput) -> bool: return i.down],
		["keyboard jump", key(KEY_SPACE, true), key(KEY_SPACE, false), func(i: PlayerInput) -> bool: return i.jump],
		["keyboard strike", key(KEY_J, true), key(KEY_J, false), func(i: PlayerInput) -> bool: return i.strike],
		["keyboard dash", key(KEY_K, true), key(KEY_K, false), func(i: PlayerInput) -> bool: return i.dash],
		["keyboard orbit", key(KEY_L, true), key(KEY_L, false), func(i: PlayerInput) -> bool: return i.orbit],
		["stick right", axis(JOY_AXIS_LEFT_X, 1.0), axis(JOY_AXIS_LEFT_X, 0.0), func(i: PlayerInput) -> bool: return i.x == 1.0],
		["stick left", axis(JOY_AXIS_LEFT_X, -1.0), axis(JOY_AXIS_LEFT_X, 0.0), func(i: PlayerInput) -> bool: return i.x == -1.0],
		["stick down", axis(JOY_AXIS_LEFT_Y, 1.0), axis(JOY_AXIS_LEFT_Y, 0.0), func(i: PlayerInput) -> bool: return i.down],
		["pad A = jump", button(JOY_BUTTON_A, true), button(JOY_BUTTON_A, false), func(i: PlayerInput) -> bool: return i.jump],
		["pad X = strike", button(JOY_BUTTON_X, true), button(JOY_BUTTON_X, false), func(i: PlayerInput) -> bool: return i.strike],
		["pad B = dash", button(JOY_BUTTON_B, true), button(JOY_BUTTON_B, false), func(i: PlayerInput) -> bool: return i.dash],
		["pad RB = dash", button(JOY_BUTTON_RIGHT_SHOULDER, true), button(JOY_BUTTON_RIGHT_SHOULDER, false), func(i: PlayerInput) -> bool: return i.dash],
		["pad RT = orbit", axis(JOY_AXIS_TRIGGER_RIGHT, 1.0), axis(JOY_AXIS_TRIGGER_RIGHT, 0.0), func(i: PlayerInput) -> bool: return i.orbit],
	]
	for c in cases:
		Input.parse_input_event(c[1]); Input.flush_buffered_events()
		var on: bool = c[3].call(game._read())
		Input.parse_input_event(c[2]); Input.flush_buffered_events()
		check(c[0], on and not c[3].call(game._read()))
	for pair in [["Esc", key(KEY_ESCAPE, true), key(KEY_ESCAPE, false)], ["pad Menu", button(JOY_BUTTON_START, true), button(JOY_BUTTON_START, false)]]:
		for want in [true, false]:
			Input.parse_input_event(pair[1]); Input.parse_input_event(pair[2]); Input.flush_buffered_events()
			await process_frame
			check("%s %s" % [pair[0], "pauses" if want else "resumes"], paused == want)
	Input.parse_input_event(key(KEY_ESCAPE, true)); Input.parse_input_event(key(KEY_ESCAPE, false)); Input.flush_buffered_events()
	await process_frame
	check("menu starts on Resume", root.gui_get_focus_owner() is Button and root.gui_get_focus_owner().text == "Resume")
	Input.parse_input_event(button(JOY_BUTTON_DPAD_DOWN, true)); Input.parse_input_event(button(JOY_BUTTON_DPAD_DOWN, false)); Input.flush_buffered_events()
	await process_frame
	check("d-pad down moves to Start again", root.gui_get_focus_owner().text == "Start again")
	print("ALL PASS" if fails == 0 else "%d FAILED" % fails)
	game.queue_free()
	await process_frame
	quit(1 if fails else 0)
