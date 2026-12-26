extends SceneTree
## The three blows, holding time back, and setting Moonlings free.
const DT := 1.0 / 120.0
var ok := true
var w: WorldSim
var p: PlayerSim
func check(what: String, good: bool, more := "") -> void:
	print("PASS " if good else "FAIL ", what, "  ", more)
	ok = ok and good

func ground(more := Callable()) -> void:
	var c := Course.new()
	c.land(Vector2(-20, 0)); c.flat(80)
	if more.is_valid(): more.call(c)
	c.end()
	w = c.w
	p = PlayerSim.new(w)
	p.pos = Vector2(0, 0.5); p.spawn = p.pos
	run(0.2)

func run(secs: float, strike := false) -> Array:
	var i := PlayerInput.new(); i.strike = strike
	var got := []
	for k in roundi(secs / DT):
		p.step(i, DT); w.step(DT)
		got.append_array(p.events); p.events.clear(); w.events.clear()
	return got

func _initialize() -> void:
	Save.live = false
	ground()
	var got := []
	for k in 3: got += run(0.05, true) + run(0.31)
	check("three presses, three blows, the last a nova", got.count(&"twirl") == 2 and got.count(&"nova") == 1, str(got))
	got = run(1.0)
	for k in 2: got += run(0.05, true) + run(1.0)
	check("slow presses never make one", got.count(&"twirl") == 2 and not got.has(&"nova"), str(got))
	ground(func(c: Course) -> void: c.creature("trundler", Vector2(2.4, 0.5), -1.0))
	p.combo = 2; p._combo_t = 0.5
	run(0.05, true)
	check("the nova reaches where one blow would not", not w.creatures[0].alive)

	ground(func(c: Course) -> void: c.mover(Vector2(-6, 3), Vector2(6, 3), 4.0))
	p.power = 4
	run(0.1)
	var t0 := w.time
	got = run(0.05, true) + run(1.0)
	check("the Time Core slows the world", got.has(&"timehold") and absf(w.time - t0 - 1.05 * WorldSim.SLOW) < 0.03, "%.2f" % (w.time - t0))
	p.pos = Vector2(Devices.spot(w, w.movers[0]).x, 3.5); p.mode = PlayerSim.AIR; p.vel = Vector2.ZERO
	run(0.3)
	var off: float = p.pos.x - Devices.spot(w, w.movers[0]).x
	run(1.0)
	check("and he still rides along on what moves", p.mode == PlayerSim.GROUND and absf(p.pos.x - Devices.spot(w, w.movers[0]).x - off) < 0.15, "%.2f, %.2f" % [off, p.pos.x - Devices.spot(w, w.movers[0]).x])
	run(1.5)
	t0 = w.time
	run(0.05, true); run(0.4)
	check("then it has to rest", absf(w.time - t0 - 0.45) < 0.02)

	var without := []
	for l in Worlds.ALL:
		var made := Worlds.build(l)
		if made.captive.is_empty(): without.append(made.name)
	check("a Moonling waits in every level", without.is_empty(), str(without))
	ground(); w.captive = {pos = Vector2(1.2, 0.6), free = false, t = 0.0}
	run(0.5)
	check("walking up to it is not enough", not w.captive.free)
	got = run(0.05, true)
	check("a blow is, and pays 25", w.captive.free and got.has(&"rescue") and p.dust == 25, str(p.dust))
	Save.data.moonlings = {}
	for k in 8: Save.rescue(8 + k)
	Save.rescue(8)
	check("each is counted once, in its own world", Save.moonlings(1) == 8 and Save.moonlings(0) == 0 and Worlds.hub(1).guests == 8)
	print("ALL PASS" if ok else "FAILED")
	quit(0 if ok else 1)
