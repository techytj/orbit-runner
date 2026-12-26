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
	# a rescued Moonling says how many are home
	Save.data.moonlings = {"0": 1, "1": 1}
	game._at = PackedStringArray(["22", "0.5"])
	await load_at(game, -1)
	var said := func() -> bool: return "Moonlings rescued: 2 of 8" in game.hud._hint.text
	var by := Time.get_ticks_msec() + 5000
	while not said.call() and Time.get_ticks_msec() < by: await process_frame
	check("beside a Moonling, how many are free", said.call(), game.hud._hint.text.replace("\n", " / "))
	game._at = PackedStringArray(["66", "0.5"])
	await load_at(game, -1)
	for i in 30: await process_frame
	check("and nothing about them further off", not "Moonlings" in game.hud._hint.text)
	Save.data.moonlings = {}
	game._at = PackedStringArray(["18", "-9.5"])      # above a bubble on the sea bed
	await load_at(game, 9)
	check("the reef opens without a word about bubbles", not game._breathed)
	await drift(game, func() -> bool: return game.view.works.gasp > 0.9, 0.2, Vector2(18, -9.5))
	check("short of breath, the bubbles shine", game.view.works.gasp > 0.9 and not game._breathed, "%.2f" % game.view.works.gasp)
	await drift(game, func() -> bool: return game.view.works.gasp < 0.05, 0.0, game.world.vents[1].pos)
	check("in the first one, he is told what it is", game._breathed and game.hud._card_text[0].text == "Air bubble", game.hud._card_text[1].text)
	check("and with his breath back they calm down", game.view.works.gasp < 0.05 and game.player.air > game.world.air * 0.9, "%.2f" % game.view.works.gasp)
	print("ALL PASS" if ok else "FAILED")
	quit(0 if ok else 1)

## Lets him float to a place and stay there until something is so, or six seconds are up.
func drift(game: Node, done: Callable, air: float, to: Vector2) -> void:
	var until := Time.get_ticks_msec() + 6000
	while not done.call() and Time.get_ticks_msec() < until:
		game.player.pos = game.player.pos.move_toward(to, 0.1)
		game.player.vel = Vector2.ZERO
		if air > 0.0: game.player.air = game.world.air * air
		await process_frame
