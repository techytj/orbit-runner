extends SceneTree
## The bot must finish a level of World 1, twice, with the same result.
const DT := 1.0 / 120.0

func play(n: int) -> Dictionary:
	var w := WorldOne.build(n)
	var q := PlayerSim.new(w)
	var bot := Bot.new()
	var ticks := 0
	var died := []
	var best := 0.0
	while not q.finished and ticks < 120 * 240 and q.deaths < 25:
		var at := q.pos
		var d := q.deaths
		q.step(bot.think(q, DT), DT)
		w.step(DT)
		best = maxf(best, at.x)
		if q.deaths > d: died.append("%d,%d" % [at.x, at.y])
		ticks += 1
	return {ok = q.finished, key = "%.4f %.4f %d" % [q.pos.x, q.pos.y, ticks], info = "%.0f s, %d lost [%s], got to %.0f of %.0f, now %.0f,%.0f mode %d, %d/%d dust, %d/%d medals" % [ticks * DT, q.deaths, " ".join(died), best, w.goal_x, q.pos.x, q.pos.y, q.mode, q.dust, w.dust.size(), q.medals, w.medals.size()]}

func run(n: int) -> void:
	var a := play(n)
	print("%s bot finishes %s  %s" % ["PASS" if a.ok else "FAIL", WorldOne.LEVELS[n], a.info])
	var same: bool = not a.ok or play(n).key == a.key
	print("%s %s plays the same twice" % ["PASS" if same else "FAIL", WorldOne.LEVELS[n]])
	print("ALL PASS" if a.ok and same else "FAILED")
	quit(0 if a.ok and same else 1)
