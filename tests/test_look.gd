extends SceneTree
## Loading shows that it is working, and the controls are in the pause menu instead of along the bottom of the screen.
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
	var c := Curtain.new()
	root.add_child(c)
	c.begin()
	var lit: Array[int] = []
	for i in 6:      # stars light as it gets further; the picture waits, for nothing could move smoothly yet
		c.progress = i / 6.0
		OS.delay_msec(240)
		c._process(0.05)
		lit.append(c._lit)
	var more := lit[0] >= 1
	for i in 5: more = more and lit[i + 1] > lit[i]
	check("a row of stars lights up while the game loads", more and lit[-1] < 10 and c._bar.modulate.a == 1.0, str(lit))
	check("and the picture holds still", c._shown == 0.0 and c._t == 0.0)
	c._done = true
	c._process(0.05)
	check("all ten are lit when it is ready", c._lit == 10)
	for i in 120: c._process(0.05)
	check("then the film runs and they are gone", c._shown >= 1.0 and c._bar.modulate.a < 0.01)
	c.queue_free()
	var game: Node = load("res://main.tscn").instantiate()
	game.course = -1
	game.quick = true
	root.add_child(game)
	for i in 5: await process_frame
	game.hud._play(true)
	game.hud.toggle_pause()
	for i in 3: await process_frame
	var words := func() -> String: return " ".join(game.hud._moves.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text))
	check("the pause menu shows the controls", game.hud._moves.visible and "Space" in words.call() and "Jump" in words.call() and "F11" in words.call(), words.call())
	check("and no line of them under it", not game.hud._foot.visible)
	game.hud.pad = true
	Save.data.settings.buttons = {jump = [3], orbit = [0]}
	game.hud._show_moves()
	check("on a controller, in his own buttons", "Y Jump" in words.call() and "A Orbit" in words.call(), words.call())
	game.hud._show(game.hud._set_box)
	game.hud._show_moves()
	check("they make way for the settings", not game.hud._moves.visible)
	print("ALL PASS" if ok else "FAILED")
	quit(0 if ok else 1)
