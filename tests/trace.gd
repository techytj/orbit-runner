extends SceneTree
## Prints what the bot does on the platforming course: -- <from second> <seconds>
func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	var w := PlatformCourse.build()
	var p := PlayerSim.new(w)
	var b := Bot.new()
	for i in int((float(a[0]) + float(a[1])) * 120):
		p.step(b.think(p, 1.0 / 120), 1.0 / 120)
		w.step(1.0 / 120)
		if i >= float(a[0]) * 120 and (not p.events.is_empty() or i % int(a[2] if a.size() > 2 else "60") == 0):
			print("%.2f m%d %.1f,%.1f v %.1f,%.1f pow%d %s" % [i / 120.0, p.mode, p.pos.x, p.pos.y, p.vel.x, p.vel.y, p.power, p.events])
		p.events.clear(); w.events.clear()
	quit()
