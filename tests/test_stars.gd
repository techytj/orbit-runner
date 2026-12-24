extends SceneTree
## Veils can't be passed until their stones are lit, stay open after a lost life, and the fifth
## star of a level is celebrated once, kept at once, and marked on its door.
var ok := true
func check(what: String, good: bool, more := "") -> void:
	print("PASS " if good else "FAIL ", what, "  ", more)
	ok = ok and good
func _init() -> void:
	_run()
func _run() -> void:
	await process_frame
	Save.live = false
	const DT := 1.0 / 120.0
	for n in 5:
		var w := WorldOne.build(n)
		var held := not w.locks.is_empty()
		for l in w.locks:      # sprint at it, leaping, for six seconds
			var p := PlayerSim.new(w)
			p.pos = Vector2(l.x0 + 1.0, l.y + 0.6)
			p.spawn = p.pos
			w.watch = p.pos.x
			var i := PlayerInput.new()
			i.x = 1.0; i.dash = true
			var far := 0.0
			for t in 720:
				i.jump = t % 90 < 50
				p.step(i, DT); w.step(DT)
				if not l.open: far = maxf(far, p.pos.x)
			if l.open or far > l.x + 0.5: held = false
		check("%s: a sprint is stopped at every veil" % w.name, held, "%d veils" % w.locks.size())
	var w := WorldOne.build(0)
	var l := w.locks[0]
	for s in l.stones: w.light_stone(s.pos)
	check("three stones part the veil", l.open and not w.terrain.chains[l.chain].solid)
	w.reset()
	check("and it stays open after a lost life", l.open and not w.terrain.chains[l.chain].solid)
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
