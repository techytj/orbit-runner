extends SceneTree
## Each special piece does what it promises: switches, doors, rafts, scales, lances and the rest.
const DT := 1.0 / 120.0
var bad := 0
var p: PlayerSim
var w: WorldSim

func check(what: String, ok: bool, info := "") -> void:
	if not ok: bad += 1
	print("%s %s  %s" % ["PASS" if ok else "FAIL", what, info])

func ground(more: Callable) -> void:
	var c := Course.new()
	c.land(Vector2(-20, 0)); c.flat(80)
	more.call(c)
	c.end()
	w = c.w
	w.start = Vector2(0, 0.5)
	p = PlayerSim.new(w)
	p.pos = w.start; p.spawn = p.pos

func put(at: Vector2) -> void:
	p._leave(Vector2.ZERO)
	p.pos = at; p.hurt_t = 0.0

func run(secs: float, x := 0.0, jump := false) -> void:
	var i := PlayerInput.new()
	i.x = x; i.jump = jump
	for t in int(secs / DT):
		p.step(i, DT); w.step(DT)

func _initialize() -> void:
	ground(func(c: Course) -> void: c.key(Vector2(3, 0), "a"); c.key(Vector2(6, 0), "a"); c.door(Vector2(10, 0), Vector2(1, 12), "a", 2); c.span(Vector2(20, 3), 4.0, "a", 2))
	run(0.45, 1.0)
	var c0 := w.terrain.chains[w.gates[0].chain]
	check("one key is not enough", c0.solid and int(w.dials.a) == 1, "dial %s" % w.dials.a)
	run(1.0, 1.0)
	check("two open the door and light the span", not c0.solid and w.terrain.chains[w.gates[1].chain].solid and p.pos.x > 6.0)

	ground(func(c: Course) -> void: c.timer(Vector2(1.5, 0), "t", 1.0); c.door(Vector2(12, 0), Vector2(1, 12), "t"))
	run(0.3, 1.0); var on := int(w.dials.t) == 1
	run(1.6, 1.0)
	check("a timed door shuts again", on and int(w.dials.t) == 0 and p.pos.x < 12.0, "x %.1f" % p.pos.x)

	ground(func(c: Course) -> void: c.raft([Vector2(0, 2), Vector2(20, 2), Vector2(20, 8)], 5.0))
	p.pos = Vector2(0, 3.0)
	run(2.0)
	check("a raft carries him", absf(p.pos.x - 10.0) < 1.5 and absf(p.pos.y - 2.45) < 0.2, str(p.pos))
	run(4.0)
	check("round the corner and up", p.pos.distance_to(Vector2(20, 8.45)) < 0.6, str(p.pos))
	put(Vector2(0, 0.5)); run(1.0)
	var waits := w.terrain.chains[w.movers[0].chain].pts[0].y > 7.0
	run(6.0)
	check("left behind, it waits a moment and comes home for him", waits and w.terrain.chains[w.movers[0].chain].pts[0].distance_to(Vector2(-2.5, 2)) < 0.3, str(w.terrain.chains[w.movers[0].chain].pts[0]))

	ground(func(c: Course) -> void: c.way_back(Vector2(3, 0)); c.platform(Vector2(18, 20), 8.0))
	run(0.2); var shut: bool = w.warps[0].shut
	p.spawn = Vector2(20, 20.5); put(Vector2(3, 0.5)); run(0.2)
	var open: bool = not w.warps[0].shut
	var i := PlayerInput.new(); i.down = true
	for t in 30: p.step(i, DT); w.step(DT)
	run(2.5)
	check("the way-back flower opens once he has been higher, and takes him there", shut and open and p.pos.distance_to(Vector2(20, 20.45)) < 2.0, "%s %s %s" % [shut, open, p.pos])

	ground(func(c: Course) -> void: c.scales(Vector2(0, 6), Vector2(8, 6), 3.0))
	p.pos = Vector2(0, 6.6)
	run(2.0)
	check("a scale sinks under him, the other climbs", w.movers[0].off < -2.9 and w.movers[1].off > 2.9 and p.pos.y < 4.0)

	ground(func(c: Course) -> void: c.seat(Vector2(0, 8), 5.0, 8.0, 0.0, 4.0))
	p.pos = Vector2(5, 8.6)
	run(1.5)
	check("a wheel's seat carries him round", p.pos.distance_to(Devices.spot(w, w.movers[0])) < 1.2 and p.mode == PlayerSim.GROUND, str(p.pos))

	ground(func(c: Course) -> void: c.cap(Vector2(0, 0.2), 24.0))
	run(0.35)
	check("a cap throws him up", p.pos.y > 2.5, str(p.pos))

	ground(func(c: Course) -> void: c.stamper(Vector2(0, 5), 4.8, 3.0))
	p.pos = Vector2(-8, 0.5); p.spawn = p.pos
	run(3.0)
	var safe := p.deaths == 0 and p.dead_t == 0.0
	put(Vector2(0, 0.5)); run(3.2)
	check("a stamper only hurts what is under it", safe and (p.deaths > 0 or p.dead_t > 0.0), "%s %d %s" % [safe, p.deaths, p.pos])
	for from: float in [-6.0, 6.0]:
		for dash in 2:
			ground(func(c: Course) -> void: c.stamper(Vector2(0, 5), 4.8, 3.0))
			w.time = 1.35 + Devices.PRESS_FALL + 0.02      # just down
			p.pos = Vector2(from * (0.5 if dash == 0 else 0.7), 0.5); p.spawn = p.pos; p.facing = -signf(from)
			run(0.2, -signf(from)); run(0.25, -signf(from), dash == 1)
			check("running or jumping into its side only stops him", p.deaths == 0 and p.dead_t == 0.0 and absf(p.pos.x) > 1.6 and absf(p.pos.x) < 2.4 and p.pos.x * from > 0.0, str(p.pos))
	ground(func(c: Course) -> void: c.stamper(Vector2(0, 2.6), 2.4, 3.0))
	p.pos = Vector2(0, 0.5); p.spawn = p.pos
	run(0.1); run(0.5, 0.0, true)
	ground(func(c: Course) -> void: c.stamper(Vector2(0, 1), 0.88, 3.0))
	Tidy.stampers(w)
	put(Vector2(-3, 6)); p.vel = Vector2(12, 3)
	var most := -INF
	for k in 60: run(1.0 / 120.0, 1.0); most = maxf(most, p.pos.x)
	check("he can't jump through the pole", most < 0.0 and p.deaths == 0, "%.2f" % most)
	for at: float in [-0.9, 0.9]:
		put(Vector2(at, 6)); run(1.5)
		check("or stand on the head", p.pos.y < 1.2 and p.deaths == 0 and p.dead_t == 0.0, str(p.pos))
	ground(func(c: Course) -> void: c.stamper(Vector2(0, 2.6), 2.4, 3.0))
	p.pos = Vector2(0, 0.5); p.spawn = p.pos
	run(0.1); run(0.5, 0.0, true)
	check("nor does bumping his head on one that waits", p.deaths == 0 and p.dead_t == 0.0 and p.pos.y < 2.3, str(p.pos))

	ground(func(c: Course) -> void: c.lance(Vector2(0, 4), 9.0, 4.0); c.shelter(Vector2(1.5, 2.0), Vector2(5, 0.8)))
	p.pos = Vector2(4, 0.5); p.spawn = p.pos
	run(5.0)
	var hid := p.deaths == 0 and p.dead_t == 0.0
	put(Vector2(-4, 0.5)); run(4.5)
	check("a lance stops at a shelter and nowhere else", hid and (p.deaths > 0 or p.dead_t > 0.0), "%s %d %s" % [hid, p.deaths, p.pos])

	ground(func(c: Course) -> void: c.water(Vector2(-10, 0), Vector2(20, 9)); c.w.air = 3.0; c.vent(Vector2(6, 0)))
	run(2.0)
	var alive := p.deaths == 0
	run(2.0)
	check("breath runs out", alive and p.deaths > 0)
	p.deaths = 1; p.spawn = Vector2(6, 0.8); p.respawn(); p.deaths = 1; run(5.0)
	check("but not in a vent", p.deaths == 1 and p.air > 2.5, "%.1f, %d" % [p.air, p.deaths])

	ground(func(c: Course) -> void: c.rising(-6.0, 2.0, 30.0, 0.3, -50, 50))
	run(1.0); check("a flood waits, then climbs", w.flood.on and w.flood.y > -5.0)
	run(4.0); check("and catches the slow", p.deaths > 0 and w.flood.y < 0.0)

	ground(func(c: Course) -> void: c.w.dark = true; c.lamp(Vector2(0, 1), 4.0))
	run(3.0); var lit := p.deaths == 0 and p.dead_t == 0.0
	put(Vector2(15, 0.5)); run(3.4)
	check("the dark bites", lit and p.deaths + int(p.dead_t > 0.0) > 0, "%s %d %s %.1f" % [lit, p.deaths, p.pos, p.gloom])

	ground(func(c: Course) -> void: c.w.dark = true; c.moth([Vector2(0, 1), Vector2(30, 1)], 4.0, 4.0))
	run(1.0); var led: float = w.lamps[0].pos.x
	put(Vector2(-15, 0.5)); run(1.0)
	check("a moth leads, and waits", led > 3.0 and w.lamps[0].pos.x < led + 0.5, "%.1f" % led)

	ground(func(c: Course) -> void: c.w.eye = {pos = Vector2(10, 20), secs = 4.0, shut = 2.0, x0 = -30.0, x1 = 60.0}; c.shade(Vector2(-12, 0), Vector2(6, 6)))
	run(1.5, 1.0); run(2.4)
	var still := p.deaths == 0 and p.dead_t == 0.0
	run(2.2); run(1.0, 1.0)
	check("stand still while it looks", still and p.deaths + int(p.dead_t > 0.0) > 0)

	ground(func(c: Course) -> void: c.w.echo = {delay = 1.0, x0 = -5.0, x1 = 60.0, trail = PackedVector2Array()})
	run(2.0, 1.0); var away := p.deaths == 0 and p.dead_t == 0.0
	run(1.2)
	check("an echo catches whoever stops", away and p.deaths + int(p.dead_t > 0.0) > 0)

	ground(func(c: Course) -> void: c.w.wrap = {rect = Rect2(-10, -1, 20, 12), id = "k", need = 1}; c.key(Vector2(0, 30), "k"))
	run(2.0, 1.0)
	check("a joined room brings him round", p.pos.x < 10.1 and p.pos.x > -10.1 and p.deaths == 0, str(p.pos))

	ground(func(c: Course) -> void: c.wanderer(Vector2(0, 12), 2.5, 6.0, Vector2(6, 0), 10.0))
	p.pos = Vector2(w.planets[0].pos.x + 6.0, 15.6)
	run(4.0)
	check("a travelling planet keeps him", p.pos.distance_to(w.planets[0].pos) < 3.4, "%.2f away" % p.pos.distance_to(w.planets[0].pos))

	ground(func(c: Course) -> void: c.bell(Vector2(3, 0), "s", 0, 3); c.bell(Vector2(9, 0), "s", 1, 3); c.bell(Vector2(6, 0), "s", 2, 3))
	run(1.4, 1.0); var wrong := int(w.dials.s) != 3
	run(0.75, -1.0)
	check("bells want their order", wrong, "dial %s" % w.dials.s)
	print("ALL PASS" if bad == 0 else "FAILED")
	quit(bad)
