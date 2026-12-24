extends SceneTree
## Ropes behave like ropes, waves like waves, and the frame-rate guard steps in and backs off when it should.
const DT := 1.0 / 120.0
var bad := 0

func check(what: String, ok: bool) -> void:
	if not ok: bad += 1
	print("ok   " if ok else "FAIL ", what)

func _init() -> void:
	var w := Worlds.build(5)
	var r: Dictionary = w.ropes[0]
	r.ang = 0.9
	var peak := 0.0
	for i in 120 * 20:
		w._ropes(DT)
		w.time += DT
		if i > 120 * 17: peak = maxf(peak, absf(r.ang))
	check("a rope let go settles (%.3f)" % peak, peak < 0.08 and peak > 0.0)
	var p := PlayerSim.new(w)
	p.pos = r.pos + Vector2(-0.4, -r.len + 0.4)
	p.vel = Vector2(12, 0)
	p.mode = PlayerSim.AIR
	var far := 0.0
	var jump := 0.0
	var last := p.pos
	var caught := false
	for i in 120 * 6:
		w.step(DT)
		var inp := PlayerInput.new()
		inp.x = signf(r.spin) if caught else 0.0
		p.step(inp, DT)
		if p.mode == PlayerSim.ROPE:
			caught = true
			far = maxf(far, absf(r.ang))
			jump = maxf(jump, p.pos.distance_to(last))
		last = p.pos
	check("he catches it and can build up a swing (%.2f)" % far, caught and far > 0.8 and far < 1.4)
	check("without ever being snatched along (%.2f m in a tick)" % jump, jump < 0.35)
	var g := Pace.new()
	for i in 60: g.decide(1.0 / 140.0, 0.006, 1.0 / 140.0)
	check("fast: full size", g.step == 0)
	for i in 40: g.decide(1.0 / 50.0, 0.019, 1.0 / 50.0)
	check("slow: drawn smaller", g.step >= 1)
	var deep := g.step
	for i in 120 * 60: g.decide(1.0 / 120.0, 0.005, 1.0 / 120.0)
	check("room to spare again: back to full size (from %d)" % deep, g.step == 0)
	for i in 120: g.decide(1.0 / 50.0, 0.004, 1.0 / 50.0)
	check("a slow processor doesn't blur the picture", g.step == 0)
	print("ALL PASS" if bad == 0 else "FAILED")
	quit(bad)
