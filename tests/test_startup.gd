extends SceneTree
## The opening, the start menu and the curtain between levels, as a player goes through them.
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
func on() -> String:
	var b := root.gui_get_focus_owner() as Button
	return b.text.get_slice("  ", 0) if b else "nothing"
func until(done: Callable, secs := 12.0) -> float:
	var t := Time.get_ticks_msec()
	while not done.call() and Time.get_ticks_msec() - t < secs * 1000.0: await process_frame
	return (Time.get_ticks_msec() - t) / 1000.0
func _init() -> void:
	_run()
func _run() -> void:
	await process_frame
	Save.live = false
	Save.data.tutorial = 1
	game = load("res://main.tscn").instantiate()
	game.curtained = true
	root.add_child(game)
	check("the opening shows at once, before anything is loaded", game.curtain.visible and game.player == null)
	await press(JOY_BUTTON_A)
	var t: float = await until(func() -> bool: return not game.curtain.busy)
	check("it ends on the start menu", game.hud.waiting and on() == "Play" and game.course == Atlas.ID, "%.1f s, %s" % [t, on()])
	check("pressing A during the opening does not press Play", game.hud.waiting)
	for i in 2: await press(JOY_BUTTON_DPAD_DOWN)
	check("d-pad moves to Settings", on() == "Settings", on())
	await press(JOY_BUTTON_A)
	check("A opens it", game.hud._set_box.visible and on() == "Graphics", on())
	await press(JOY_BUTTON_B)
	check("B goes back to the start menu", game.hud._play_box.visible and on() == "Settings", on())
	await press(JOY_BUTTON_B)
	await press(JOY_BUTTON_START)
	check("B and Menu do nothing there", game.hud._play_box.visible and game.hud.waiting and not paused)
	for i in 2: await press(JOY_BUTTON_DPAD_UP)
	await press(JOY_BUTTON_A)
	for i in 10: await physics_frame
	var map: Atlas = game.stage
	check("Play opens the star map, and the same press picks nothing", not game.hud.waiting and not game.hud._pause.visible and map.awake and map._go < 0.0 and map.at == 0)
	check("only World 1 is open", str(map._open) == "[true, false, false, false, false]", str(map._open))
	for i in 15: await physics_frame
	await press(JOY_BUTTON_DPAD_RIGHT)
	check("right looks at World 2", map.at == 1, str(map.at))
	await press(JOY_BUTTON_A)
	check("a locked world only shakes its shield", map._go < 0.0 and map._hit[1] > 0.0)
	await press(JOY_BUTTON_START)
	check("the map can be paused", paused and on() == "Resume")
	check("with only what makes sense there", not (game.hud._main_box.get_child(2) as Button).visible and not (game.hud._main_box.get_child(3) as Button).visible)
	await press(JOY_BUTTON_B)
	await press(JOY_BUTTON_DPAD_LEFT)
	for i in 30: await process_frame
	await press(JOY_BUTTON_A)
	check("A sends the rocket to World 1", map._go >= 0.0 and map.at == 0)
	await until(func() -> bool: return game.course == -1 and not game.curtain.busy, 25.0)
	check("he lands there", game.course == -1 and absf(game.player.pos.x + 4.0) < 6.0, "%d at %s" % [game.course, game.player.pos])
	check("and is let go", await until(func() -> bool: return not game.trip.busy, 12.0) < 11.0 and game.hero.visible)
	game._fly(Worlds.MAP)
	await until(func() -> bool: return game.course == Atlas.ID and not game.curtain.busy, 25.0)
	check("the rocket there leads back to the map", game.stage is Atlas and (game.stage as Atlas).awake and (game.stage as Atlas).at == 0)
	for to: int in [0, 3, -1]:
		game._go(to)
		await until(func() -> bool: return game.loading, 3.0)
		check("level %d: loads behind the curtain" % (to + 1), game.curtain._cover >= 0.99 and game.loading)
		await press(JOY_BUTTON_START)
		check("  and cannot be paused meanwhile", not paused)
		await until(func() -> bool: return game.curtain.opening)
		var late: float = game.secs
		await until(func() -> bool: return not game.curtain.busy)
		check("  the clock waits for it to open", late < 0.1 and game.course == to and not game.hud.busy, "%.2f s" % late)
	await press(JOY_BUTTON_START)
	check("pause works again after", paused and on() == "Resume", on())
	await press(JOY_BUTTON_B)
	var began := Time.get_ticks_msec()
	game.player.die(&"hit")
	await until(func() -> bool: return game.player.dead_t == 0.0)
	t = (Time.get_ticks_msec() - began) / 1000.0
	check("losing a life takes about a second, slow motion and all", t > 0.6 and t < 1.25, "%.2f s" % t)
	print("ALL PASS" if ok else "FAILED")
	quit(0 if ok else 1)
