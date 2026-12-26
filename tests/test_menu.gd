extends SceneTree
## Every menu item, reached and chosen with a gamepad alone, then with keys alone.
var ok := true
var game: Node
func check(what: String, good: bool, more := "") -> void:
	print("PASS " if good else "FAIL ", what, "  ", more)
	ok = ok and good
func press(which: JoyButton) -> void:
	for on: bool in [true, false]:
		var e := InputEventJoypadButton.new()
		e.button_index = which
		e.pressed = on
		Input.parse_input_event(e)
		for i in 3: await process_frame
func stick(axis: JoyAxis, v: float) -> void:
	for k: float in [v * 0.6, v * 0.8, v, v * 0.5, 0.0]:      # a real stick sends many readings on the way
		var e := InputEventJoypadMotion.new()
		e.axis = axis
		e.axis_value = k
		Input.parse_input_event(e)
		for i in 2: await process_frame
func key(code: Key) -> void:
	for on: bool in [true, false]:
		var e := InputEventKey.new()
		e.keycode = code
		e.physical_keycode = code
		e.pressed = on
		Input.parse_input_event(e)
		for i in 3: await process_frame
func on() -> String:
	var b := root.gui_get_focus_owner() as Button
	return b.text.get_slice("  ", 0) if b else "nothing"
func setting(k: String) -> float:
	return float(Save.data.settings[k])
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
	check("Menu opens on Resume", paused and on() == "Resume")
	var seen := [on()]
	for i in 5:
		await press(JOY_BUTTON_DPAD_DOWN)
		seen.append(on())
	check("d-pad reaches every item in order", seen == ["Resume", "Start again", "Leave the level", "Second player: join", "Settings", "Quit"], str(seen))
	await stick(JOY_AXIS_LEFT_Y, -1.0)
	check("one push of the stick moves one item", on() == "Settings", on())
	await press(JOY_BUTTON_A)
	check("A opens Settings", game.hud._set_box.visible and on() == "Graphics", on())
	var q := setting("quality")
	await stick(JOY_AXIS_LEFT_X, -1.0)
	check("one push left lowers graphics by one", setting("quality") == q - 1.0, str(setting("quality")))
	await press(JOY_BUTTON_DPAD_RIGHT)
	check("d-pad right raises it again", setting("quality") == q)
	await press(JOY_BUTTON_DPAD_DOWN)
	var kept := setting("window")
	check("full screen or a window comes next, and says F11 does it", "F11" in on(), on())
	await press(JOY_BUTTON_DPAD_LEFT if kept == 1.0 else JOY_BUTTON_DPAD_RIGHT)
	check("it can be changed", setting("window") != kept, on())
	var f11 := InputEventKey.new()
	f11.keycode = KEY_F11
	f11.physical_keycode = KEY_F11
	f11.pressed = true
	Input.parse_input_event(f11)
	for i in 3: await process_frame
	check("and F11 changes it back, even in the menu", setting("window") == kept, on())
	for k: String in ["music", "sound", "ambience", "shake"]:
		await press(JOY_BUTTON_DPAD_DOWN)
		var was := setting(k)
		await press(JOY_BUTTON_DPAD_LEFT)
		check("%s can be changed" % on(), setting(k) < was, "%.1f to %.1f" % [was, setting(k)])
	await press(JOY_BUTTON_DPAD_DOWN)
	await press(JOY_BUTTON_DPAD_RIGHT)
	check("Show FPS turns on", setting("fps") == 1.0, on())
	await process_frame
	check("and the number is on the screen", game.hud._fps.visible and game.hud._fps.text.ends_with("FPS"), game.hud._fps.text)
	await press(JOY_BUTTON_DPAD_LEFT)
	check("and off again", setting("fps") == 0.0 and not game.hud._fps.visible)
	await press(JOY_BUTTON_DPAD_DOWN)
	check("then the controller's own page", on() == "Controller", on())
	await press(JOY_BUTTON_DPAD_DOWN)
	check("then a way to look for updates, which does nothing until pressed", on() == "Check for updates" and not game.hud.news.asking)
	await press(JOY_BUTTON_DPAD_DOWN)
	check("the last item is Back", on() == "Back")
	await press(JOY_BUTTON_A)
	check("A on Back returns to the menu", game.hud._main_box.visible and paused)
	for i in 5: await press(JOY_BUTTON_DPAD_DOWN)
	await press(JOY_BUTTON_DPAD_UP)
	await press(JOY_BUTTON_A)
	await press(JOY_BUTTON_B)
	check("B leaves Settings, back on its item", game.hud._main_box.visible and on() == "Settings", on())
	await press(JOY_BUTTON_B)
	check("B again returns to the game", not paused)
	for i in 10: await physics_frame
	check("without a dash", game.player.mode == PlayerSim.GROUND and absf(game.player.gs) < 1.0)
	await press(JOY_BUTTON_START)
	await press(JOY_BUTTON_A)
	for i in 6: await physics_frame
	check("A on Resume returns, without a jump", not paused and game.player.mode == PlayerSim.GROUND)
	game.player.gs = 0.0
	var before: PlayerSim = game.player
	await press(JOY_BUTTON_START)
	await press(JOY_BUTTON_DPAD_DOWN)
	await press(JOY_BUTTON_A)
	check("A on Start again starts the level again", not paused and game.player != before)
	await press(JOY_BUTTON_START)
	for i in 3: await press(JOY_BUTTON_DPAD_DOWN)
	await press(JOY_BUTTON_A)
	check("A on Second player brings them in", not paused and game.buddy != null)
	await press(JOY_BUTTON_START)
	for i in 2: await press(JOY_BUTTON_DPAD_DOWN)
	await press(JOY_BUTTON_A)
	for i in 90: await physics_frame
	check("A on Leave the level goes there", game.course == -1 and not paused, str(game.course))
	await key(KEY_ESCAPE)
	for i in 3: await key(KEY_DOWN)
	check("arrow keys work, and skip the hidden item", paused and on() == "Settings", on())
	await key(KEY_ENTER)
	check("Enter chooses", game.hud._set_box.visible)
	await key(KEY_ESCAPE)
	check("Esc goes back one step", paused and game.hud._main_box.visible)
	await key(KEY_ESCAPE)
	check("and then to the game", not paused)
	root.size = Vector2i(1920, 1080)
	# nothing in any menu sits on anything else, on the title screen or in a level
	for title: bool in [false, true]:
		if title: game.hud.intro()
		else: game.hud._pause.show()
		for box: VBoxContainer in [game.hud._main_box, game.hud._set_box, game.hud._pad_box, game.hud._play_box, game.hud._ask_box]:
			if title and box == game.hud._main_box or not title and box in [game.hud._play_box, game.hud._ask_box]: continue
			game.hud._show(box)
			for i in 4: await process_frame
			var r := box.get_global_rect()
			var under: Rect2 = game.hud._foot.get_global_rect()
			var logo: Rect2 = game.hud._logo.get_global_rect()
			var clear: bool = r.end.y < under.position.y - 8.0 and r.position.y > 8.0 and not (title and game.hud._logo.visible and logo.intersects(r))
			check("%s menu %d has room" % ["title" if title else "level", box.get_index()], clear, "%.0f to %.0f, hints at %.0f" % [r.position.y, r.end.y, under.position.y])
	print("ALL PASS" if ok else "FAILED")
	quit(0 if ok else 1)
