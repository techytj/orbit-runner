extends SceneTree
## The three bombs on the hill in the Ringway can't be ignored, and can be run under.
var ok := true
func check(what: String, good: bool, more := "") -> void:
	print("PASS " if good else "FAIL ", what, "  ", more)
	ok = ok and good
func _init() -> void:
	var w := Worlds.build(1)
	var hill := w.hazards.filter(func(h: Dictionary) -> bool: return h.has("a") and h.a.x > 280.0 and h.a.x < 298.0)
	check("three bombs on the hill", hill.size() == 3)
	for h: Dictionary in hill:
		var hit := 0
		var tries := 24
		for k in tries:      # runs straight through, at a different moment each time
			var world := Worlds.build(1)
			var p := PlayerSim.new(world)
			p.pos = Vector2(h.a.x - 5.0, h.a.y + 1.6); p.spawn = p.pos
			world.time = k * h.secs / tries
			var go := PlayerInput.new()
			go.x = 1.0
			for i in 360:
				p.step(go, 1.0 / 120.0)
				world.step(1.0 / 120.0)
				if p.events.has(&"hurt") or p.dead_t > 0.0:
					hit += 1
					break
				if p.pos.x > h.a.x + 3.0: break
		check("the one at %d m hits some careless runs, not all" % h.a.x, hit > 2 and hit < tries - 4, "%d of %d" % [hit, tries])
	var w2 := Worlds.build(1)
	var q := PlayerSim.new(w2)
	q.pos = Vector2(100, 0.5); q.spawn = q.pos
	var on := PlayerInput.new()
	on.x = 1.0
	for i in 900:
		q.step(on, 1.0 / 120.0)
		w2.step(1.0 / 120.0)
		if q.pos.x > 132.0: break
	check("going right round the loop gathers its stardust", q.dust >= 16, "%d" % q.dust)
	print("ALL PASS" if ok else "FAILED")
	quit(0 if ok else 1)
