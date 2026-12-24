extends SceneTree
## Two players: both can run a level together, and a fall by the second never resets it.
const DT := 1.0 / 120.0
var ok := true
func check(what: String, good: bool) -> void:
	print("PASS " if good else "FAIL ", what)
	ok = ok and good
func _init() -> void:
	var w := WorldOne.build(0)
	var a := PlayerSim.new(w)
	var b := PlayerSim.new(w)
	b.lead = a
	var dust: Dictionary = w.dust[0]
	dust.taken = true
	b.pos = Vector2(4, -60)
	b.step(PlayerInput.new(), DT)
	check("falling turns the second player into a comet", b.comet > 0.0 and a.deaths == 0 and dust.taken)
	for i in 360:
		a.step(PlayerInput.new(), DT); b.step(PlayerInput.new(), DT); a.share(b); w.step(DT)
	check("the comet brings them back beside the first", b.comet <= 0.0 and b.pos.distance_to(a.pos) < 5.0)
	b.dust = 7; a.dust = 1; a.share(b)
	check("stardust is shared", a.dust == 8 and b.dust == 0)
	for level in [0, 1, 4]:
		w = WorldOne.build(level)
		a = PlayerSim.new(w); b = PlayerSim.new(w)
		b.lead = a
		b.pos += Vector2(-1.0, 0.4)
		var one := Bot.new(); var two := Bot.new()
		var t := 0; var comets := 0
		while not a.finished and t < 120 * 150:
			a.step(one.think(a, DT), DT)
			b.step(two.think(b, DT), DT)
			if &"comet" in b.events: comets += 1
			a.share(b)
			a.events.clear(); b.events.clear()
			w.step(DT)
			t += 1
		check("%s finished together in %.0f s, %d lost, %d comets" % [WorldOne.LEVELS[level], t * DT, a.deaths, comets], a.finished)
	print("ALL PASS" if ok else "FAILED")
	quit(0 if ok else 1)
