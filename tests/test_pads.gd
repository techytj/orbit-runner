extends SceneTree
## The controller page: every move can go on another button, and nobody can end up without one.
var ok := true
var game: Node
func check(what: String, good: bool, more := "") -> void:
	print("PASS " if good else "FAIL ", what, "  ", more)
	ok = ok and good
func send(which: JoyButton, down: bool, pad := 0) -> void:
	var e := InputEventJoypadButton.new()
	e.button_index = which
	e.pressed = down
	e.device = pad
	Input.parse_input_event(e)
	for i in 3: await process_frame
func press(which: JoyButton) -> void:
	await send(which, true)
	await send(which, false)
func pull(axis: JoyAxis, to: float) -> void:
	for k: float in [0.4, 0.7, 0.9, 1.0]:      # a trigger sends many readings on its way
		var e := InputEventJoypadMotion.new()
		e.axis = axis
		e.axis_value = to * k
		Input.parse_input_event(e)
		await process_frame
	for i in 2: await process_frame
func key(code: Key) -> void:
	for down: bool in [true, false]:
		var e := InputEventKey.new()
		e.keycode = code
		e.physical_keycode = code
		e.pressed = down
		Input.parse_input_event(e)
		for i in 3: await process_frame
func on() -> String:
	var b := root.gui_get_focus_owner() as Button
	return b.text if b else "nothing"
func go(move: int) -> void:
	(game.hud._pad_box.get_child(move) as Button).grab_focus()
	await process_frame
	await press(JOY_BUTTON_A)
func _init() -> void:
	_run()
func _run() -> void:
	await process_frame
	Save.live = false
	Save.data.tutorial = 1
	game = load("res://main.tscn").instantiate()
	game.course = 0
	root.add_child(game)
	for i in 5: await process_frame
	game.hud.waiting = false
	await press(JOY_BUTTON_START)
	for i in 4: await press(JOY_BUTTON_DPAD_DOWN)
	await press(JOY_BUTTON_A)
	for i in 7: await press(JOY_BUTTON_DPAD_DOWN)
	await press(JOY_BUTTON_A)
	check("Settings leads to the controller page", game.hud._pad_box.visible and on() == "Jump / Glide     A", on())
	var help: String = Pads.say("{jump}, {strike}, {dash}, {orbit}, {respawn}, {pause}, {move}")
	check("which starts as it always was", help == "A, X, B or RB, Y or RT, View, Menu, left stick", help)
	await press(JOY_BUTTON_A)
	check("A asks for a button", on().ends_with("Press a button"), on())
	await press(JOY_BUTTON_DPAD_DOWN)
	check("the d-pad is not one of them", on() == "Jump / Glide     Press a button", on())
	await press(JOY_BUTTON_X)
	check("jump goes on X, and the page stays put", on() == "Jump / Glide     X" and game.hud._pad_box.visible, on())
	check("and strike takes A in return", Pads.has("strike") == [0], str(Pads.has("strike")))
	await send(JOY_BUTTON_X, true)
	check("X now jumps", Input.is_action_pressed("jump") and not Input.is_action_pressed("strike"))
	await send(JOY_BUTTON_X, false)
	await go(3)
	await pull(JOY_AXIS_TRIGGER_LEFT, 1.0)
	await pull(JOY_AXIS_TRIGGER_LEFT, 0.0)
	check("a trigger can be chosen", Pads.has("orbit") == [104], on())
	await go(1)
	await key(KEY_ESCAPE)
	check("Esc changes nothing", Pads.has("strike") == [0] and game.hud._pad_box.visible and game.hud._wanted == null, on())
	await go(1)
	game.hud._wanted_t = 0.01
	for i in 4: await process_frame
	check("nor does waiting too long", Pads.has("strike") == [0] and game.hud._wanted == null, on())
	await go(5)
	await pull(JOY_AXIS_TRIGGER_RIGHT, 1.0)
	await pull(JOY_AXIS_TRIGGER_RIGHT, 0.0)
	check("pause on a trigger leaves the menu open", paused and Pads.has("pause") == [105])
	await press(JOY_BUTTON_B)
	check("B goes back to Settings, on its item", game.hud._set_box.visible and on() == "Controller", on())
	await press(JOY_BUTTON_B)
	await press(JOY_BUTTON_B)
	check("and out to the game", not paused)
	await pull(JOY_AXIS_TRIGGER_RIGHT, 1.0)
	check("one pull of that trigger pauses, once", paused)
	await pull(JOY_AXIS_TRIGGER_RIGHT, 0.0)
	check("and it stays paused when let go", paused)
	await pull(JOY_AXIS_TRIGGER_RIGHT, 1.0)
	await pull(JOY_AXIS_TRIGGER_RIGHT, 0.0)
	check("a second pull carries on", not paused)
	# nobody is ever left without a button, whatever is chosen
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var bare := ""
	for i in 3000:
		Pads.give(Pads.MOVES[rng.randi() % 6][0], Pads.NAMES.keys()[rng.randi() % Pads.NAMES.size()])
		var used := []
		for m: Array in Pads.MOVES:
			if Pads.has(m[0]).is_empty(): bare = "%s has none" % m[0]
			for c: int in Pads.has(m[0]):
				if c in used: bare = "%s twice" % Pads.NAMES[c]
				used.append(c)
	check("3,000 changes: every move has a button and no button has two moves", bare == "", bare)
	var kept: Variant = JSON.parse_string(JSON.stringify(Save.data.settings.buttons))
	var was := Pads.say("{jump} {strike} {dash} {orbit} {respawn} {pause}")
	Save.data.settings.buttons = kept
	check("they come back the same from the save file", Pads.say("{jump} {strike} {dash} {orbit} {respawn} {pause}") == was, was)
	Save.data.settings.buttons = {jump = ["?", 99], strike = 3}
	check("a spoiled file falls back to the usual buttons", Pads.has("jump") == [0] and Pads.has("strike") == [2])
	Save.data.settings.hand = 1
	Pads.apply()
	await pull(JOY_AXIS_RIGHT_X, 1.0)
	check("the right stick can move him", Input.is_action_pressed("right"))
	await pull(JOY_AXIS_RIGHT_X, 0.0)
	await pull(JOY_AXIS_LEFT_X, 1.0)
	check("and then the left one doesn't", not Input.is_action_pressed("right"))
	await pull(JOY_AXIS_LEFT_X, 0.0)
	game.hud.toggle_pause()
	game.hud._show(game.hud._pad_box)
	(game.hud._pad_box.get_child(9) as Button).grab_focus()
	await press(JOY_BUTTON_A)
	check("and no move is left held down", Pads.MOVES.all(func(m: Array) -> bool: return not Input.is_action_pressed(m[0])))
	check("one item puts everything back", Pads.say("{jump}, {strike}, {dash}, {orbit}, {respawn}, {pause}, {move}") == help and Pads.hand() == 0)
	print("ALL PASS" if ok else "FAILED")
	quit(0 if ok else 1)
