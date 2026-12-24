extends SceneTree
## Every level of Worlds 2 and 3, and every secret level, can be finished without losing a life.
## Plays back the presses tools/route.gd found. If a level changed, run that again.
const DT := 1.0 / 120.0
const Reach := preload("res://tools/reach.gd")

func _initialize() -> void:
	var bad := 0
	var seen := 0
	for r: Dictionary in JSON.parse_string(FileAccess.get_file_as_string("res://tests/level_routes.json")):
		var w := Worlds.build(int(r.level))
		w.dust.clear()
		var p := PlayerSim.new(w)
		var ticks := 0
		for a: Array in r.presses:
			for t in int(a[2]):
				p.step(Reach.input(a), DT)
				w.step(DT)
				p.events.clear(); w.events.clear()
				ticks += 1
		var ok: bool = p.finished and p.deaths == 0 and w.medals.size() == 5
		print("%s %s finished in %.0f s, %d lost, got to %.0f of %.0f" % ["PASS" if ok else "FAIL", w.name, ticks * DT, p.deaths, p.pos.x, w.goal_x])
		if not ok: bad += 1
		seen += 1
	if seen != Worlds.ALL - 5 + 8: bad += 1; print("FAIL only %d levels checked" % seen)
	print("ALL PASS" if bad == 0 else "FAILED")
	quit(1 if bad else 0)
