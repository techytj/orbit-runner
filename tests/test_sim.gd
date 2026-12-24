extends SceneTree
## Movement checks without graphics: godot --headless -s tests/test_sim.gd
const DT := 1.0 / 120.0
var fails := 0

func check(name: String, ok: bool, info := "") -> void:
	print("%s %s  %s" % ["PASS" if ok else "FAIL", name, info])
	fails += 0 if ok else 1

func inp(x := 0.0, keys := "") -> PlayerInput:
	var i := PlayerInput.new()
	i.x = x
	i.jump = "j" in keys; i.strike = "s" in keys; i.dash = "d" in keys
	i.orbit = "o" in keys; i.down = "v" in keys
	return i

func flat_world(f := Callable()) -> PlayerSim:
	var c := Course.new()
	c.at = Vector2.ZERO
	if f.is_valid():
		f.call(c)
	else:
		c.flat(400)
	c.end()
	var p := PlayerSim.new(c.w)
	for i in 120:
		p.step(inp(), DT)
	return p

func jump_height(hold: int) -> float:
	var p := flat_world()
	var y0 := p.pos.y
	var top := 0.0
	for i in 200:
		p.step(inp(0, "j" if i < hold else ""), DT)
		top = maxf(top, p.pos.y - y0)
	return top

func loop_at(speed: float, r: float, keys := "d") -> bool:
	var p := flat_world(func(c: Course) -> void: c.flat(10); c.loop(r); c.flat(60))
	p.gs = speed
	for i in 900:
		p.step(inp(1.0, keys if i > 2 else ""), DT)
		if p.pos.x > 10 + 18 + 12:
			return p.sides[0] == 1 and top_seen(p)
		_top = maxf(_top, p.pos.y)
	return false
var _top := 0.0
func top_seen(_p: PlayerSim) -> bool:
	return _top > 9.0

func _initialize() -> void:
	var p := flat_world()
	check("rests on the floor", p.mode == PlayerSim.GROUND and absf(p.pos.y - PlayerSim.R) < 0.01)
	for i in 240: p.step(inp(1.0, "d"), DT)
	check("reaches run speed", absf(p.gs - PlayerSim.RUN_TOP) < 0.1, "%.1f m/s" % p.gs)
	var hi := jump_height(120)
	var lo := jump_height(3)
	check("full jump height", absf(hi - 3.3) < 0.25, "%.2f m" % hi)
	check("tap jump is lower", lo < hi * 0.55, "%.2f m" % lo)

	p = flat_world()
	for i in 120: p.step(inp(0, "d"), DT)
	p.step(inp(), DT)
	check("charge dash", p.gs > 35.0, "%.1f m/s" % p.gs)

	_top = 0.0
	check("loop at 20 m/s", loop_at(20, 6), "top %.1f" % _top)
	_top = 0.0
	check("walking can't clear a loop", not loop_at(8, 6, ""), "top %.1f" % _top)

	p = flat_world(func(c: Course) -> void: c.flat(200); c.wall(6); c.flat(30))
	for i in 1900: p.step(inp(1.0, "d" if i > 60 else ""), DT)
	check("runs up a 6 m wall", p.pos.y > 6.0, "y %.1f" % p.pos.y)

	# fall as fast as possible onto thin floors
	var through := 0
	for k in 40:
		p = flat_world(func(c: Course) -> void: c.flat(60); c.hill(40, 6); c.flat(100))
		p._leave(Vector2(k, 0))
		p.pos = Vector2(20 + k, 40 + k * 0.137)
		p.mode = PlayerSim.POUND
		for i in 300: p.step(inp(0.3), DT)
		through += 1 if p.deaths > 0 or p.pos.y < 0.0 else 0
	check("never falls through the floor", through == 0, "%d of 40" % through)

	p = flat_world(func(c: Course) -> void: c.flat(5); c.planet(Vector2(40, 0), 5))
	p._leave(Vector2.ZERO)
	p.pos = Vector2(40, 9)
	for i in 1200:
		p.step(inp(1.0), DT)
		_top = minf(_top, p.pos.y)
	check("runs right round a planet", p.mode == PlayerSim.GROUND and _top < -5.0, "lowest %.1f" % _top)

	p = flat_world(func(c: Course) -> void: c.flat(5); c.anchor(Vector2(30, 20)))
	p._leave(Vector2(14, -4))
	p.pos = Vector2(26, 17)
	for i in 60: p.step(inp(1.0, "o"), DT)
	var held := p.mode == PlayerSim.ORBIT
	p.step(inp(1.0), DT)
	check("orbit and slingshot", held and p.mode == PlayerSim.AIR and p.vel.length() > 17.0, "%.1f m/s" % p.vel.length())

	print("ALL PASS" if fails == 0 else "%d FAILED" % fails)
	quit(1 if fails else 0)
