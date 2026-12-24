extends SceneTree
## The bot must finish the course, and the same input must always give the same result.
const DT := 1.0 / 120.0
var fails := 0

func check(name: String, ok: bool, info := "") -> void:
	print("%s %s  %s" % ["PASS" if ok else "FAIL", name, info])
	fails += 0 if ok else 1

func _initialize() -> void:
	var runs: Array[String] = []
	for k in 2:
		var w := TestCourse.build()
		var q := PlayerSim.new(w)
		var bot := Bot.new()
		var ticks := 0
		var died := []
		var last := Vector2.ZERO
		while not q.finished and ticks < 120 * 150 and q.deaths < 12:
			last = q.pos
			var d := q.deaths
			q.step(bot.think(q, DT), DT)
			if q.deaths > d: died.append("(%.0f,%.0f)" % [last.x, last.y])
			w.step(DT)
			ticks += 1
		runs.append("%.4f %.4f %d" % [q.pos.x, q.pos.y, ticks])
		if k == 0:
			check("bot finishes the test course", q.finished, "%.1fs, %d deaths %s, at %.0f,%.0f mode %d, %d/%d dust" % [ticks * DT, q.deaths, died, q.pos.x, q.pos.y, q.mode, q.dust, w.dust.size()])
	check("same input gives same result", runs[0] == runs[1])
	print("ALL PASS" if fails == 0 else "%d FAILED" % fails)
	quit(1 if fails else 0)
