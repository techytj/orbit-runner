extends SceneTree
## Rockets between worlds, the beams that unlock them, the level label and the update check.
var ok := true
func check(what: String, good: bool) -> void:
	print("PASS " if good else "FAIL ", what)
	ok = ok and good
func _init() -> void:
	_run()
func until(good: Callable, most := 3600) -> bool:
	for i in most:
		if good.call(): return true
		await process_frame
	return false
func done(n: int, from := 0) -> void:
	for i in n: Save.data.levels[str(from + i)] = {time = 60.0}
func _run() -> void:
	await process_frame
	Save.live = false
	Save.data.tutorial = 1
	check("World 2 starts locked", not Worlds.open(1))
	Save.data.levels = {"4": {time = 60.0}}
	check("beating the boss early is not enough", not Worlds.open(1))
	Save.data.levels = {}
	done(4)
	check("four levels are not enough", not Worlds.open(1) and Worlds.finished(0) == 4)
	check("labels", Worlds.sign(6).begins_with("WORLD 2-2 ") and Worlds.sign(-3).begins_with("WORLD 3 ") and Worlds.sign(15).begins_with("WORLD 1-SECRET") and Worlds.sign(Worlds.TUTORIAL) == "Learn the moves")
	var game: Node = load("res://main.tscn").instantiate()
	root.add_child(game)
	for i in 5: await process_frame
	game.hud.waiting = false
	game.quick = false
	game._shown = false
	await until(func() -> bool: return game.trip.busy)
	check("four new beams are shown", game.trip.busy)
	check("and the show ends by itself", await until(func() -> bool: return not game.trip.busy))
	check("four beams kept", int(Save.data.beams) == 0b1111 and not game.trip.awake)
	check("he can move again", game.hero.visible and game.cam.film == 0.0)
	game.trip.welcome()
	check("they are not shown twice", not game.trip.busy)
	done(5)
	game.quick = true
	game._start()
	game.trip.welcome()
	var left := [false]
	game.trip.go.connect(func(_l: int) -> void: left[0] = true)
	check("the fifth beam breaks the lock and the rocket leaves", await until(func() -> bool: return left[0]))
	check("for World 2", await until(func() -> bool: return game.course == -2))
	check("with all five beams kept", int(Save.data.beams) == 0b11111)
	check("and he comes out by the rocket home", absf(game.player.pos.x - (-4.0)) < 6.0)
	game.trip.arrive(Worlds.WAY)
	check("the landing ends with him on his feet", await until(func() -> bool: return not game.trip.busy) and game.hero.visible and game.trip.hero_at == Vector3.INF)
	check("newer versions are recognised", Updates.newer("v0.10.0", "0.9.9") and Updates.newer("1.0", "0.9.0") and not Updates.newer("v0.9.0", "0.9.0") and not Updates.newer("0.8.9", "0.9.0"))
	var u := Updates.new()
	root.add_child(u)
	u.read('{"tag_name": "v99.0.0", "html_url": "https://example.com/bad"}')
	check("the update page is always the game's own", u.page.begins_with(Updates.PAGE) and u.text.contains("99.0.0"))
	u.page = ""
	u.read('{"tag_name": "v0.0.1"}')
	check("nothing newer says so", u.page == "" and u.text.contains("newest"))
	u.read("nonsense")
	check("a bad answer says so", u.text.contains("Couldn't"))
	print("ALL PASS" if ok else "FAILED")
	quit(0 if ok else 1)
