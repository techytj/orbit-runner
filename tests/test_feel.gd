extends SceneTree
## How his feet bite, how a level's edges hold him, and how losing a life plays out.
const DT := 1.0 / 120.0
var fails := 0
func check(what: String, good: bool, more := "") -> void:
	print("PASS " if good else "FAIL ", what, "  ", more)
	if not good: fails += 1
func go(p: PlayerSim, secs: float, x := 0.0, dash := false) -> void:
	for i in int(round(secs / DT)):
		var inp := PlayerInput.new()
		inp.x = x
		inp.dash = dash
		p.step(inp, DT)
		p.world.step(DT)
		p.events.clear(); p.world.events.clear()
func flat() -> PlayerSim:
	var c := Course.new()
	c.flat(300); c.end()
	var p := PlayerSim.new(c.w)
	go(p, 0.5)
	return p
func until(p: PlayerSim, x: float, dash: bool, done: Callable) -> float:
	var t := 0.0
	while t < 3.0 and not done.call():
		go(p, DT, x, dash)
		t += DT
	return t
func _init() -> void:
	var p := flat()
	var t := until(p, 1.0, false, func() -> bool: return p.gs >= PlayerSim.WALK_TOP - 0.05)
	check("reaches walking pace at once", t < 0.15, "%.2f s" % t)
	var at := p.pos.x
	t = until(p, 0.0, false, func() -> bool: return absf(p.gs) < 0.05)
	check("stops from a walk in half a step", t < 0.13 and p.pos.x - at < 0.6, "%.2f s, %.2f m" % [t, p.pos.x - at])
	go(p, 1.0, 1.0, true)
	at = p.pos.x
	t = until(p, 0.0, false, func() -> bool: return absf(p.gs) < 0.05)
	check("stops from a sprint in a step or two", t < 0.22 and p.pos.x - at < 1.6, "%.2f s, %.2f m" % [t, p.pos.x - at])
	go(p, 1.0, 1.0)
	t = until(p, -1.0, false, func() -> bool: return p.gs < -PlayerSim.WALK_TOP + 0.1)
	check("turns right round quickly", t < 0.26, "%.2f s" % t)
	p.gs = 32.0
	go(p, 0.5)
	check("but real speed still carries", p.gs > 18.0, "%.1f m/s after half a second" % p.gs)
	# every level: pushing at the ends never kills, never gets away, and always lets him come back
	for l in range(-1, 5):
		var w := Worlds.make_hub(0, 5) if l < 0 else WorldOne.build(l)
		var q := PlayerSim.new(w)
		go(q, 0.4)
		var worst := INF
		for i in 90:
			go(q, 0.1, -1.0, i % 20 > 9)
			worst = minf(worst, q.pos.x)
		var home := w.start.x
		check("%s: the way in holds" % w.name, q.deaths == 0 and q.dead_t == 0.0 and worst > home - 60.0, "got to %.0f from %.0f" % [worst, home])
		go(q, 3.0, 1.0)
		check("%s: and lets him back" % w.name, q.pos.x > worst + 8.0 or q.dead_t > 0.0 or q.deaths > 0, "%.0f" % q.pos.x)
		if w.boss.is_empty():
			var far := w.goal_x if l >= 0 else 128.0
			q = PlayerSim.new(w)
			w.goal_x = INF
			q.pos = Vector2(far, w.terrain.floor_below(Vector2(far, w.goal_y + 6.0), 30.0) + 0.6)
			q.spawn = q.pos
			var most := -INF
			for i in 60:
				go(q, 0.1, 1.0, i % 20 > 9)
				most = maxf(most, q.pos.x)
			check("%s: the way out holds" % w.name, q.deaths == 0 and q.dead_t == 0.0 and most < far + 60.0, "got to %.0f from %.0f" % [most, far])
	for l: int in [0, 2]:      # the floating islands
		var w := WorldOne.build(l)
		for k in w.warps:
			if k.to.y < 30.0: continue
			for way: float in [-1.0, 1.0]:
				var q := PlayerSim.new(w)
				q.pos = k.to
				q.spawn = k.to
				w.portals.clear()
				go(q, 5.0, way, true)
				check("%s: island at %.0f holds, %s" % [w.name, k.to.x, "left" if way < 0.0 else "right"], q.deaths == 0 and q.dead_t == 0.0 and q.pos.y > 40.0, "at %.0f, %.0f" % [q.pos.x, q.pos.y])
	# losing a life
	for why: StringName in [&"hit", &"fall", &"burn"]:
		p = flat()
		p.spawn = Vector2(20, 1)
		p.die(why)
		p.die(why)
		var burst := false
		t = 0.0
		while p.dead_t > 0.0 and t < 4.0:
			p.step(PlayerInput.new(), DT)
			burst = burst or &"burst" in p.events
			p.events.clear()
			t += DT
		check("lost to a %s: bursts, then back at the checkpoint" % why, burst and p.deaths == 1 and p.pos.distance_to(p.spawn) < 0.5 and absf(t - PlayerSim.FAREWELL) < 0.05, "%.2f s" % t)
	p = flat()
	p.die(&"hit")
	go(p, 0.5)
	var j := PlayerInput.new()
	j.jump = true
	p.step(j, DT)
	check("jump hurries it along", p.dead_t == 0.0 and p.deaths == 1)
	check("and that press is not a jump", p.vel.y <= 0.5, "vy %.1f" % p.vel.y)
	print("ALL PASS" if fails == 0 else "%d FAILED" % fails)
	quit(0 if fails == 0 else 1)
