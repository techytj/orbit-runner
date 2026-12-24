extends SceneTree
## For each level: its size, stars, small stars, and how far holding right gets you.
## godot --headless --path . -s tools/tally.gd -- LEVEL...
func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		var w := Worlds.build(int(a))
		var small := w.dust.size()
		var stars := w.medals.size()
		var best := 0.0
		var won := false
		for beat: int in [0, 45, 70, 100, 140]:      # sprinting, with no jumps or a jump every so often
			w = Worlds.build(int(a))
			var p := PlayerSim.new(w)
			var i := PlayerInput.new()
			i.x = 1.0; i.dash = true
			for t in 120 * 90:
				i.jump = beat > 0 and t % beat < beat * 0.6
				p.step(i, 1.0 / 120.0); w.step(1.0 / 120.0)
				p.events.clear(); w.events.clear()
				if p.deaths > 3 or p.finished: break
			won = won or p.finished
			best = maxf(best, (p.spawn.x - w.start.x) / (w.goal_x - w.start.x))
		print("%s %s: %d stars, %d small stars, holding right gets to %.0f%%%s" % ["PASS" if stars == 5 and small >= 100 and not won else "FAIL", w.name, stars, small, best * 100.0, ", AND WINS" if won else ""])
	quit()
