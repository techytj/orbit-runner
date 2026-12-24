extends SceneTree
## Prints what the bot does: -- <from tick> <count> <every>
func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	var w := TestCourse.build()
	var p := PlayerSim.new(w)
	var b := Bot.new()
	for i in int(a[0]) + int(a[1]):
		var inp := b.think(p, 1.0 / 120)
		p.events.clear()
		p.step(inp, 1.0 / 120)
		w.step(1.0 / 120)
		if p.deaths > 0 or p.finished:
			print("%d stop: deaths %d finished %s at %s" % [i, p.deaths, p.finished, p.pos])
			break
		if i >= int(a[0]) and (i % int(a[2]) == 0 or not p.events.is_empty()):
			print("%d m%d ch%d pos %.2f,%.2f vel %.1f,%.1f gs %.1f n %.1f,%.1f j%d s%d o%d %s" % [i, p.mode, p.chain, p.pos.x, p.pos.y, p.vel.x, p.vel.y, p.gs, p.normal.x, p.normal.y, int(inp.jump), int(inp.strike), int(inp.orbit), p.events])
	quit()
