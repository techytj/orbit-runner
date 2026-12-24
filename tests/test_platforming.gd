extends SceneTree
## Blocks, creatures, power-ups, carrying, platforms and wormholes.
const DT := 1.0 / 120.0
var fails := 0
var w: WorldSim
var p: PlayerSim

func check(name: String, ok: bool, info := "") -> void:
	print("%s %s  %s" % ["PASS" if ok else "FAIL", name, info])
	fails += 0 if ok else 1

func run(secs: float, x := 0.0, keys := "") -> void:
	for i in int(secs / DT):
		var k := PlayerInput.new()
		k.x = x
		k.jump = "j" in keys; k.strike = "s" in keys; k.dash = "d" in keys; k.down = "v" in keys
		p.step(k, DT)
		w.step(DT)

func scene(f: Callable, at := Vector2(5, 0.5)) -> void:
	var c := Course.new()
	c.flat(100)
	f.call(c)
	c.end()
	w = c.w
	w.kill_y = -12.0
	p = PlayerSim.new(w)
	p.pos = at
	p.spawn = at
	run(0.3)

func _initialize() -> void:
	scene(func(_c: Course) -> void: pass)
	run(1.5, 1.0)
	check("walks at a careful pace", absf(p.gs - PlayerSim.WALK_TOP) < 0.1, "%.1f m/s" % p.gs)
	run(1.0, 1.0, "d")
	check("dash button sprints", absf(p.gs - PlayerSim.RUN_TOP) < 0.1, "%.1f m/s" % p.gs)
	run(0.8, 1.0)
	check("letting go eases back to a walk", p.gs < 9.0, "%.1f m/s" % p.gs)

	scene(func(c: Course) -> void: c.row(Vector2(4.4, 3.0), "P"))
	run(0.5, 0, "j")
	check("pod gives a power-up once", w.creatures.size() == 1 and w.blocks[0].done == 0 and w.creatures[0].kind == "core")
	var item := w.creatures[0]
	run(1.2)
	check("power-up slides away on the ground", item.pos.x > 6.5 and absf(item.pos.y - 0.45) < 0.1, str(item.pos))
	p.pos.x = item.pos.x; p.u = item.pos.x
	run(0.1)
	check("collecting it powers you up", p.power == 1 and not item.alive)
	run(0.4)
	p.pos = Vector2(5, 0.45); p.u = 5
	w.blocks[0].done = 1
	run(0.5, 0, "j")
	check("when powered the pod gives solar", w.creatures[-1].kind == "solar", w.creatures[-1].kind)

	scene(func(c: Course) -> void: c.row(Vector2(4.4, 3.0), "b"))
	run(0.5, 0, "j"); run(0.6)
	var held: bool = w.blocks[0].kind == "brick"
	p.power = 1
	run(0.5, 0, "j")
	check("bricks break only when powered", held and w.blocks[0].kind == "gone")

	scene(func(c: Course) -> void: c.row(Vector2(8, 0), "#####"), Vector2(8.5, 1.8))
	var hops := 0
	for i in 60:
		run(DT, 1.0)
		hops += 1 if p.mode != PlayerSim.GROUND and p.pos.x < 13.5 else 0
	check("walks smoothly over joined blocks", hops == 0, "%d airborne steps, x %.1f" % [hops, p.pos.x])

	scene(func(c: Course) -> void: c.creature("trundler", Vector2(5, 0)), Vector2(5, 3))
	check("stomp defeats a trundler", not w.creatures[0].alive and p.deaths == 0 and p.vel.y > 0.0, "vy %.1f" % p.vel.y)

	scene(func(c: Course) -> void: c.creature("trundler", Vector2(9, 0)))
	run(0.25, 0, "j"); run(DT, 0, "s")
	check("strike in the air spins, no lock-on to creatures", p.twirl > 0.0 and p.mode == PlayerSim.AIR and w.creatures[0].alive)

	scene(func(c: Course) -> void: c.creature("trundler", Vector2(9, 0)))
	for i in 300:
		if p.dead_t == 0.0: run(DT)
	check("touching one ends the run when small", p.dead_t > 0.0 and p.deaths == 0)
	for i in 240:
		if p.deaths == 0: run(DT)
	check("and he comes back at the checkpoint", p.dead_t == 0.0 and p.deaths == 1 and p.pos.distance_to(p.spawn) < 0.5)
	check("creatures are back after that", w.creatures[0].alive)

	scene(func(c: Course) -> void: c.creature("trundler", Vector2(9, 0)))
	p.power = 2; p.reserve = 1
	for i in 300:
		run(DT)
		if p.power == 0: break
	check("a hit takes your power, not your life", p.deaths == 0 and p.power == 0 and p.hurt_t > 1.0 and p.reserve == 0)
	check("the spare power-up drops in", w.creatures.size() == 2 and w.creatures[1].kind == "core")

	scene(func(c: Course) -> void: c.creature("shellback", Vector2(5, 0)); c.creature("trundler", Vector2(16, 0)); c.row(Vector2(20, 0), "b"), Vector2(5, 3))
	var shell := w.creatures[0]
	check("stomping a shellback leaves its shell", shell.alive and shell.state == "shell")
	p.pos = Vector2(shell.pos.x - 1.1, 1.0); p.vel = Vector2.ZERO; p.facing = 1.0
	run(0.4)
	run(0.4, 0, "s")
	check("strike picks the shell up", shell.state == "held" and shell.pos.distance_to(p.pos) < 1.0)
	run(DT)
	check("letting go throws it", shell.state == "slide")
	run(1.4)
	check("a thrown shell bowls creatures over and breaks bricks", not w.creatures[1].alive and w.blocks[0].kind == "gone")
	check("the shell bounced back or rolled on", shell.pos.x != 16.0, "x %.1f" % shell.pos.x)

	scene(func(c: Course) -> void: c.creature("trundler", Vector2(11, 0)))
	p.power = 2
	run(DT, 0, "s"); run(0.8)
	check("solar fire defeats creatures", not w.creatures[0].alive)

	scene(func(c: Course) -> void: c.mover(Vector2(5, 2), Vector2(15, 5), 4.0), Vector2(5, 2.8))
	run(1.7)
	check("moving platform carries you", p.mode == PlayerSim.GROUND and p.pos.x > 13.0 and p.pos.y > 4.5, str(p.pos))

	scene(func(c: Course) -> void: c.wormhole(Vector2(5, 0), Vector2(40, 0)))
	run(1.3, 0, "v")
	check("wormhole takes you through", p.pos.x > 39.0 and p.deaths == 0, str(p.pos))

	var riding := func(at: Vector2) -> void:
		scene(func(c: Course) -> void:
			c.creature("ride", Vector2(5, 0), 1.0)
			c.creature("trundler", Vector2(12, 0))
			c.row(Vector2(16, 0), "b"); c.row(Vector2(16, 1.2), "b"), at)
	riding.call(Vector2(5, 3))
	check("landing on the ride mounts it", not p.ride.is_empty() and p.deaths == 0)
	run(0.4); run(0.45, 0, "s"); run(0.3, 1.0, "d")
	check("charging defeats creatures and smashes blocks", not w.creatures[1].alive and w.blocks[0].kind == "gone" and p.pos.x > 16.5, "x %.1f" % p.pos.x)
	riding.call(Vector2(5, 3))
	run(0.4)
	var top := 0.0
	for i in 150:
		run(DT, 0, "" if i in range(48, 52) else "j")
		top = maxf(top, p.pos.y)
	check("a second leap goes higher than a jump", top > 5.5, "%.1f m" % top)
	riding.call(Vector2(5, 3))
	run(0.4); run(0.1, 0, "vj"); run(0.2, 0, "j")
	check("down and jump hops off", p.ride.is_empty() and p.pos.y > 2.5 and w.creatures[0].state == "idle")
	riding.call(Vector2(5, 3))
	for i in 600:
		run(DT)
		if i > 60 and p.ride.is_empty(): break
	check("a hit makes the ride bolt, not cost a life", p.ride.is_empty() and p.deaths == 0 and p.power == 0 and w.creatures[0].state == "flee", "ride at %.1f" % w.creatures[0].pos.x)

	w = PlatformCourse.build()
	var slivers := 0
	for c in w.terrain.chains:
		if c.base < INF and c.pts[c.pts.size() - 1].x - c.pts[0].x < 1.0: slivers += 1
	check("no invisible slivers of land", slivers == 0, "%d" % slivers)
	p = PlayerSim.new(w)
	var bot := Bot.new()
	var t := 0.0
	var lost := []
	while not p.finished and t < 90.0 and p.deaths < 10:
		var d := p.deaths
		var at := p.pos
		p.step(bot.think(p, DT), DT)
		w.step(DT)
		p.events.clear(); w.events.clear()
		if p.deaths > d: lost.append("(%.0f,%.0f)" % [at.x, at.y])
		t += DT
	check("bot finishes the platforming course", p.finished and p.deaths <= 3, "%.1fs, %d lost %s, at %.0f,%.0f, %d dust" % [t, p.deaths, lost, p.pos.x, p.pos.y, p.dust])
	print("ALL PASS" if fails == 0 else "%d FAILED" % fails)
	quit(1 if fails else 0)
