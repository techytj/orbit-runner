extends SceneTree
## The whole loop: title, hub, through a door, finish, results, back to the hub with the next door open.
var ok := true
func check(what: String, good: bool) -> void:
	print("PASS " if good else "FAIL ", what)
	ok = ok and good
func key(code: Key, on: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = code
	e.keycode = code
	e.pressed = on
	Input.parse_input_event(e)
func tap(code: Key) -> void:
	key(code, true)
	for i in 8: await physics_frame
	key(code, false)
	for i in 8: await physics_frame
## Let go of the ground first: on the ground the sim keeps its place along the land, not a free position.
func put(game: Node, at: Vector2) -> void:
	game.player.mode = PlayerSim.AIR
	game.player.chain = -1
	game.player.vel = Vector2.ZERO
	game.player.pos = at + Vector2(0, 0.3)
	for i in 40: await physics_frame
	print("  now at ", game.player.pos, " mode ", game.player.mode)
func _init() -> void:
	_run()
func _run() -> void:
	await process_frame
	Save.live = false
	Save.data.tutorial = 1
	var game: Node = load("res://main.tscn").instantiate()
	root.add_child(game)
	for i in 90: await physics_frame
	check("opens on the title screen, in the hub", game.hud.waiting and game.course == -1)
	await tap(KEY_SPACE)
	check("Space leaves the title without a jump", not game.hud.waiting and game.player.mode == PlayerSim.GROUND)
	await put(game, game.world.portals[1].pos)
	await tap(KEY_S)
	for i in 80: await physics_frame
	check("a locked door stays shut", game.course == -1)
	await put(game, game.world.portals[0].pos)
	await tap(KEY_S)
	for i in 80: await physics_frame
	check("the first door leads to First Light", game.course == 0 and game.world.name == WorldOne.LEVELS[0])
	game.hud.toggle_pause()
	check("pause stops the game", paused)
	game.hud.toggle_pause()
	await put(game, Vector2(game.world.goal_x + 1.0, 1.0))
	for i in 260: await physics_frame
	check("finishing shows the results", game.player.finished and game.hud._done.visible)
	await tap(KEY_SPACE)
	for i in 80: await physics_frame
	check("then back to the hub, with the second door open", game.course == -1 and game.world.portals[1].open and not game.world.portals[2].open)
	check("standing by the next door", absf(game.player.pos.x - game.world.portals[1].pos.x) < 6.0)
	print("ALL PASS" if ok else "FAILED")
	quit(0 if ok else 1)
