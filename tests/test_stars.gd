extends SceneTree
## The fifth star of a level is celebrated once, kept at once, and marked on its door.
var ok := true
func check(what: String, good: bool, more := "") -> void:
	print("PASS " if good else "FAIL ", what, "  ", more)
	ok = ok and good
func _init() -> void:
	_run()
func _run() -> void:
	await process_frame
	Save.live = false
	var game: Node = load("res://main.tscn").instantiate()
	game.course = 0
	root.add_child(game)
	for i in 5: await process_frame
	game.hud.waiting = false
	for k in 4:
		game.world.medals[k].taken = true
		game._starred()
	check("four stars are kept, without a fuss", Save.stars(0) == 15 and not game.joy.on() and Save.unlocked() == 1)
	game.world.medals[4].taken = true
	game.player.events.append(&"medal")
	game._react()
	for i in 12: await process_frame
	check("the fifth is celebrated", game.joy.on() and game.hud._joy_t > 0.0 and game.sfx.played.get(&"allstars", 0) == 1 and Save.stars(0) == 31)
	game._starred()
	check("but only once", game.sfx.played.get(&"allstars", 0) == 1)
	for i in 500:
		if game.joy._t < 1.7: await process_frame
	check("time runs normally again", Engine.time_scale == 1.0)
	game.player.power = 1
	for i in 3: await process_frame
	check("a power-up says what it does", game.hud._card_t < 1.0 and game.hud._card_text[0].text == "Star core" and "Star core" in game.hud._chip.text)
	print("ALL PASS" if ok else "FAILED")
	quit(0 if ok else 1)
