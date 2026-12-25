extends SceneTree
## After each world's boss: the ending plays all its pictures and words by itself, a press moves it on,
## and it leaves him by the way to the next world. After the last one, at the last door.
var ok := true
func check(what: String, good: bool, more := "") -> void:
	print("PASS " if good else "FAIL ", what, "  ", more)
	ok = ok and good

func _init() -> void:
	_run()

func _run() -> void:
	await process_frame
	Save.live = false
	Save.data.tutorial = 1
	Save.data.opened = Worlds.WORLDS
	var game: Node = load("res://main.tscn").instantiate()
	root.add_child(game)
	for i in 5: await process_frame
	game.hud.waiting = false
	for which in Worlds.WORLDS:
		var boss := which * Worlds.PER + Worlds.LEVELS - 1
		game.course = boss
		game._start()
		check("%s ends its world" % game.world.name, Worlds.is_last(boss) and not game.world.boss.is_empty())
		game.course = Tale.FIRST + which
		game._start()
		var tale: Epilogue = game.tale
		check("its ending has a stage", game.stage != null and tale.on and tale.visible)
		var seen := {}
		var finite := true
		var words := 0
		var secs := 0.0
		while tale._out == 0.0 and secs < 200.0:
			tale.update(0.1)
			secs += 0.1
			seen[tale.shot()[0]] = true
			if tale._text.text != "": words += 1
			if not game.stage.film_at.is_finite() or game.stage.film_at.distance_to(game.stage.film_to) < 0.5: finite = false
			if tale._last() and tale._ct > 5.0: tale.next()
		check("every picture is shown", seen.size() == Epilogue.SHOTS[which].size(), "%d in %.0f s" % [seen.size(), secs])
		check("the camera always has somewhere to look", finite)
		check("there are words throughout", words > secs * 9.0)
		var there := -1
		for i in 200:
			await physics_frame
			if game.course < 0: there = game.course; break
			if not tale.on: pass
		check("then back to the square of World %d" % (which + 1), there == -1 - which, str(there))
		var way: Dictionary = {}
		for q in game.world.portals:
			if q.level == (Worlds.WAY + which + 1 if which < Worlds.WORLDS - 1 else boss): way = q
		check("beside the way on", not way.is_empty() and absf(game.player.pos.x - way.pos.x) < 8.0)
		check("and the stage is struck", game.stage == null and not tale.visible)
	print("ALL PASS" if ok else "FAILED")
	quit(0 if ok else 1)
