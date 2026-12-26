extends SceneTree
## What the square gives him goes with him into a level, and a beacon says what it is for.
var ok := true
func check(what: String, good: bool, more := "") -> void:
	print("PASS " if good else "FAIL ", what, "  ", more)
	ok = ok and good
func _init() -> void:
	_run()
func load_at(game: Node, to: int) -> void:
	game._go(to)
	for i in 400:
		await process_frame
		if game.course == to and game._leaving <= 0.0: break
	for i in 5: await process_frame
func _run() -> void:
	await process_frame
	Save.live = false
	Save.data.tutorial = 1
	Save.data.lives = 3
	Save.data.toward = Save.PER_LIFE - 2
	var game: Node = load("res://main.tscn").instantiate()
	game.course = -1
	game.quick = true
	root.add_child(game)
	for i in 5: await process_frame
	game.hud.waiting = false
	game.player.dust += 5
	for i in 5: await process_frame
	check("stardust on the first square counts towards a life", int(Save.data.lives) == 4 and int(Save.data.toward) == 3, "%d lives, %d" % [Save.data.lives, Save.data.toward])
	game.player.power = 1
	game.player.reserve = 2
	await load_at(game, 0)
	check("he keeps his power-up and spare in the level", game.course == 0 and game.player.power == 1 and game.player.reserve == 2)
	var keys: Array = game.world.switches.filter(func(s: Dictionary) -> bool: return s.kind == "key")
	for n in keys.size():
		keys[n].near = false
		Devices.use(game.player, keys[n])
		game._react()
		check("beacon %d says so" % (n + 1), game.hud._card_text[0].text == "Beacon %d of 3" % (n + 1), game.hud._card_text[1].text)
		game.player.events.clear()
	await load_at(game, 0)
	check("starting the level again doesn't give it back", game.player.power == 0 and game.player.reserve == 0)
	game.player.power = 1
	await load_at(game, -1)
	check("nor does a level's own go back to the square", game.player.power == 0)
	print("ALL PASS" if ok else "FAILED")
	quit(0 if ok else 1)
