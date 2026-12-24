extends SceneTree
## The first time only, Play asks whether to teach the moves. Both answers work, and Back goes back.
var ok := true
var game: Node
func check(what: String, good: bool, more := "") -> void:
	print("PASS " if good else "FAIL ", what, "  ", more)
	ok = ok and good
func press(b: JoyButton) -> void:
	for on in [true, false]:
		var e := InputEventJoypadButton.new()
		e.button_index = b
		e.pressed = on
		Input.parse_input_event(e)
		for i in 6: await process_frame
func on() -> String:
	var b := root.gui_get_focus_owner() as Button
	return b.text if b else ""
func _init() -> void: _run()
func _run() -> void:
	await process_frame
	Save.live = false
	Save.data.levels = {}
	Save.data.tutorial = 0
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	for i in 20: await process_frame
	check("the title screen starts on Play", game.hud.waiting and on() == "Play", on())
	await press(JOY_BUTTON_A)
	check("a newcomer is asked first", game.hud.waiting and on() == "Yes, show me the moves", on())
	await press(JOY_BUTTON_B)
	check("B goes back to the title menu", game.hud.waiting and on() == "Play", on())
	await press(JOY_BUTTON_A)
	await press(JOY_BUTTON_DPAD_DOWN)
	check("the other answer is below", on() == "No, straight to the game", on())
	await press(JOY_BUTTON_A)
	check("no means straight into the hub", not game.hud.waiting and game.course == -1)
	check("and never asked again", Save.data.tutorial == 1)
	game.hud.intro()
	for i in 6: await process_frame
	await press(JOY_BUTTON_DPAD_DOWN)
	check("the lessons stay on the title menu", on() == "Learn the moves", on())
	await press(JOY_BUTTON_A)
	for i in 150: await physics_frame
	check("they start", game.course == Worlds.TUTORIAL and game.hud._lesson.visible, "course %d" % game.course)
	check("in the buttons of the pad", "stick" in game.hud._lesson_text[2].text, game.hud._lesson_text[2].text)
	await press(JOY_BUTTON_START)
	await press(JOY_BUTTON_DPAD_DOWN)
	check("the pause menu can skip a lesson", on() == "Skip this lesson", on())
	await press(JOY_BUTTON_A)
	check("skipping parts the veil", game.world.locks[0].open and not paused)
	print("ALL PASS" if ok else "FAILED")
	quit(0 if ok else 1)
