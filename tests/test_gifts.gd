extends SceneTree
## Comet Fist, Starlight Steps, Little Moon and Full Moon; and that no wall can be climbed by itself.
const DT := 1.0 / 120.0
var w: WorldSim
var p: PlayerSim
var ok := true
var seen := {}
func check(what: String, good: bool, more := "") -> void:
	print("PASS " if good else "FAIL ", what, "  ", more)
	ok = ok and good
func ground(make: Callable, at := Vector2(0, 0.5)) -> void:
	var c := Course.new()
	c.land(Vector2(-60, 0), 10.0); c.flat(160); c.end()
	make.call(c)
	w = c.w; w.goal_x = 1e6
	p = PlayerSim.new(w); p.pos = at; p.spawn = at
	seen = {}
	run(20)
func run(ticks: int, x := 0.0, jump := false, strike := false, orbit := false, down := false, dash := false) -> void:
	for t in ticks:
		var i := PlayerInput.new()
		i.x = x; i.jump = jump; i.strike = strike; i.orbit = orbit; i.down = down; i.dash = dash
		p.step(i, DT); w.step(DT)
		for e in p.events: seen[e] = int(seen.get(e, 0)) + 1
		p.events.clear(); w.events.clear()

func _init() -> void:
	# Comet Fist
	ground(func(c: Course) -> void: c.creature("trundler", Vector2(7, 0)); c.block(Vector2(40, 0), Vector2(2, 9)))
	run(10, 0, false, true); run(60)
	check("a tap is still the spin", not seen.has(&"fist") and seen.has(&"twirl"))
	run(50, 0, false, true)
	check("held, it is ready", seen.has(&"fist_ready") and p.fist.is_empty())
	run(1)
	check("let go, it flies", not p.fist.is_empty())
	var far := 0.0
	for t in 200:
		run(1)
		if not p.fist.is_empty(): far = maxf(far, p.fist.pos.x - p.pos.x)
	check("out, and home again", p.fist.is_empty() and seen.has(&"fist_home") and far > 7.0 and far < 12.5, "%.1f m" % far)
	check("and it knocks down what it meets", not w.creatures[0].alive)
	ground(func(c: Course) -> void: c.timer(Vector2(6, 0), "a", 3.0); c.key(Vector2(7.6, 0), "k"); c.row(Vector2(8.4, 0), "b"))
	run(50, 0, false, true); run(120)
	check("it works a switch and breaks a brick, but leaves a key", int(w.dials.a) == 1 and int(w.dials.k) == 0 and w.blocks[0].kind == "gone", str(w.dials))
	ground(func(c: Course) -> void: c.block(Vector2(3, 0), Vector2(2, 9)); c.creature("trundler", Vector2(7, 0), 1.0))
	run(50, 0, false, true); run(150)
	check("a wall turns it back", w.creatures[0].alive and p.fist.is_empty())
	# Starlight Steps
	ground(func(c: Course) -> void: c.starry(Vector2(6, -0.6), Vector2(4, 13)))
	run(260, 1.0)
	var top := p.pos.y
	check("he runs up the starlit wall", top > 8.0 and p.mode == PlayerSim.GROUND, "%.1f m" % top)
	run(60)
	check("and stays there when he stops", absf(p.pos.y - top) < 2.0 and p.mode == PlayerSim.GROUND, "%.1f" % p.pos.y)
	run(130, 1.0)
	check("over the top and down the far side", p.pos.x > 7.0, str(p.pos))
	ground(func(c: Course) -> void: c.starry(Vector2(6, -0.6), Vector2(4, 13)))
	run(200, 1.0); run(14, -1.0, true); run(20)
	check("jump throws him clear of it", p.mode == PlayerSim.AIR and p.pos.x < 5.0, str(p.pos))
	ground(func(c: Course) -> void: c.starry(Vector2(6, -0.6), Vector2(4, 13)))
	run(200, 1.0); run(400, -1.0)
	check("and he can walk down again and away", p.pos.x < 2.0 and p.pos.y < 0.6, str(p.pos))
	ground(func(c: Course) -> void: c.starry(Vector2(6, 3), Vector2(16, 3)), Vector2(12, 0.5))
	run(50, 0, true)
	var under := p.mode == PlayerSim.GROUND and p.normal.y < -0.9
	var x0 := p.pos.x
	run(60, 1.0)
	check("he hangs under it and walks along", under and absf(p.pos.x - x0) > 2.0 and p.normal.y < -0.9, "%.1f to %.1f" % [x0, p.pos.x])
	run(6, 0, true); run(60)
	check("and drops off when he jumps", p.pos.y < 0.6, str(p.pos))
	# Little Moon
	ground(func(c: Course) -> void: c.burrow(Vector2(6, 0), 8.0))
	run(240, 1.0)
	check("too big for the way through", p.pos.x < 6.0, "%.1f" % p.pos.x)
	run(60, 0, false, false, true)
	check("curled up small", p.moon == -1)
	run(60, 1.0, false, false, true); run(30, 0.0)
	var mid := p.pos.x
	run(200, 1.0, false, false, true)
	check("as the Little Moon he goes through", p.pos.x > 14.0, "%.1f, then %.1f" % [mid, p.pos.x])
	run(20)
	check("and stands up again outside", p.moon == 0 and seen.has(&"grow"))
	ground(func(c: Course) -> void: c.burrow(Vector2(1.0, 0), 8.0))
	run(100, 1.0, false, false, true)
	p.pos.x = 1.4; p.gs = 0.0; p.u -= 0.0
	run(1, 0, false, false, true); run(30)
	check("let go in the narrow part, he waits to grow", p.moon == -1 or p._low() == false, "%d at %.1f" % [p.moon, p.pos.x])
	# Full Moon
	var jar := func(c: Course) -> void: c.crack(Vector2(-3, 5), 6.0); c.crack(Vector2(-3, 2.6), 6.0)
	ground(jar, Vector2(0, 6.4))
	run(16, 0, true); run(6); run(60, 0, false, false, false, true)
	check("a plain slam does not break the slab", p.pos.y > 5.6, "%.1f" % p.pos.y)
	run(20); run(16, 0, true); run(6); run(90, 0, false, false, true, true)
	check("a slam as the Full Moon goes through both", p.pos.y < 1.0 and seen.get(&"smash", 0) == 2, "%.1f, %s" % [p.pos.y, seen.get(&"smash", 0)])
	run(60)
	check("and he is himself again", not p.full and p.moon == 0)
	# no wall can be climbed alone
	var best := 0.0
	for hold: int in [14, 26, 34, 56]:
		for dash in 3:
			ground(func(c: Course) -> void: c.block(Vector2(10, 0), Vector2(8, 200)), Vector2(6, 0.5))
			var left := 0; var since := 99
			for t in 1100:
				if p.mode == PlayerSim.GROUND: left = 24
				if p.wall_t > 0.0 and left <= 0 and p.vel.y < 1.0: left = hold; since = 0
				run(1, 1.0, left > 0, false, false, false, dash == 1 and since > 20 and since < 40 or dash == 2 and since > 34 and since < 60)
				left -= 1; since += 1
				best = maxf(best, p.pos.y)
	check("a lone wall can't be climbed", best < 10.0, "%.1f m" % best)
	print("ALL PASS" if ok else "FAILED")
	quit(0 if ok else 1)
