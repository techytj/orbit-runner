extends SceneTree
## Joining from the menu, keyboard for player two, a second pad's own buttons, and leaving again.
var ok := true
func check(what: String, good: bool) -> void:
	print("PASS " if good else "FAIL ", what)
	ok = ok and good
func key(code: Key, on: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = code
	e.pressed = on
	Input.parse_input_event(e)
func button(pad: int, on: bool, which := JOY_BUTTON_A) -> void:
	var e := InputEventJoypadButton.new()
	e.device = pad
	e.button_index = which
	e.pressed = on
	Input.parse_input_event(e)
func _init() -> void:
	_run()
func _run() -> void:
	await process_frame
	Save.live = false
	var game: Node = load("res://main.tscn").instantiate()
	game.course = 0
	root.add_child(game)
	for i in 5: await physics_frame
	check("starts alone", game.buddy == null)
	game._join(true, -1)
	check("joins from the menu", game.buddy != null and game.friend != null)
	key(KEY_D, true)
	await process_frame; await physics_frame
	check("keyboard moves only its own player", game._controls(-1, true).x == 1.0 and game._controls(3, false).x == 0.0)
	key(KEY_D, false)
	button(1, true)
	await process_frame; await physics_frame
	check("each pad drives only its own player", game._controls(1, false).jump and not game._controls(0, false).jump and not game._controls(-1, true).jump)
	button(1, false)
	await process_frame
	game._start()
	check("the second player stays for the next level", game.buddy != null and game.buddy.lead == game.player)
	game._pad_two = 1
	var lost: int = game.player.deaths
	button(1, true, JOY_BUTTON_BACK)
	for i in 5: await physics_frame
	game._pad_two = 1      # no real pads here to look it up from
	check("View on pad two leaves", game.buddy == null)
	button(1, false, JOY_BUTTON_BACK)
	await process_frame
	button(0, true, JOY_BUTTON_BACK)
	for i in 5: await physics_frame
	check("View on pad one still returns to the checkpoint", game.player.deaths == lost + 1)
	button(0, false, JOY_BUTTON_BACK)
	await process_frame; await physics_frame
	check("leaves cleanly", game.buddy == null and game.friend == null and game.cam.friend == null)
	print("ALL PASS" if ok else "FAILED")
	quit(0 if ok else 1)
