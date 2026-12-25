extends "res://tools/reach.gd"
## Proves a level can be finished, by playing it from start to goal without losing a life:
## every checkpoint, every moonstone, the boss, then the way out.
## godot --headless --path . -s tools/route.gd -- LEVEL [SECONDS_PER_STEP] [SEED] [OUTFILE]
## tests/test_routes.gd plays the result again, and pictures and timing runs follow it.

func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	var level := int(a[0])
	var secs := float(a[1]) if a.size() > 1 else 12.0
	rng.seed = int(a[2]) if a.size() > 2 else 1
	w = Worlds.build(level)
	w.dust.clear()
	p = PlayerSim.new(w)
	for q in p.get_property_list():
		if q.usage & PROPERTY_USAGE_SCRIPT_VARIABLE and not q.name in ["world", "lead", "events", "_was"]: vars.append(q.name)
	var goals := []      # [x, what, thing]
	for c in w.checkpoints: goals.append([c.pos.x, "checkpoint", c.pos])
	for l in w.locks:
		for k in 3: goals.append([l.x0 + 3.1 + k * 0.01, "stone", w.locks.find(l)])
	if not w.boss.is_empty():
		for k in int(w.boss.most): goals.append([w.boss.x0 + 1.0 + k * 0.01, "boss", w.boss.most - 1 - k])
	if not w.way.is_empty():      # the level says how it is meant to be played
		var fights := goals.filter(func(g: Array) -> bool: return g[1] == "boss")
		goals = []
		for v in w.way: goals.append([v.pos.x, "way", v])
		goals.append_array(fights)
	else: goals.sort_custom(func(x: Array, y: Array) -> bool: return x[0] < y[0])
	goals.append([w.goal_x, "goal", null])
	var route := []
	var t0 := Time.get_ticks_msec()
	_end = t0 + int(float(OS.get_environment("ROUTE_LIMIT")) * 1000.0) if OS.get_environment("ROUTE_LIMIT") != "" else 1 << 60
	var done := 0
	var from := OS.get_environment("ROUTE_FROM")      # carry on from an unfinished route
	if from != "" and FileAccess.file_exists(from):
		var old: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(from))
		route = old.presses
		done = int(old.done)
		for a2: Array in route:
			for t in int(a2[2]):
				p.step(input(a2), DT); w.step(DT)
				p.events.clear(); w.events.clear()
		if p.deaths > 0 or p.dead_t > 0.0: print("STALE: the level has changed since that route"); quit(1); return
	for g: Array in goals.slice(done):
		var got := []
		var was := save_state()
		for go in 3:
			load_state(was)
			got = _step(g, secs)
			if not got.is_empty(): break
		if got.is_empty():
			var near := INF
			var far := -INF
			var spot := Vector2.ZERO
			for q in nodes:
				if q.near < near: spot = q.snap.v.pos
				near = minf(near, q.near)
				far = maxf(far, q.snap.v.pos.x)
			print("%s, goal %d of %d, " % ["OUT OF TIME" if Time.get_ticks_msec() >= _end else "gave up", goals.find(g) + 1, goals.size()])
			print("STUCK %s: %s at %.0f (%s), from %s; %d places, nearest %.1f at %s, furthest x %.0f" % [Worlds.name(level), g[1], g[0], g[2], (was.v.pos as Vector2).snapped(Vector2(0.1, 0.1)), nodes.size(), near, spot.snapped(Vector2(0.1, 0.1)), far])
			_write(a, level, route, false, done)
			quit(1); return
		route.append_array(got)
		done += 1
	if not _again(level, route):
		print("DRIFTED STUCK: found a way, but it does not play back from the start")
		quit(1); return
	var ticks: int = route.reduce(func(s: int, x: Array) -> int: return s + int(x[2]), 0)
	print("FOUND %s: %d goals, %.0f s of play, %d presses, searched for %.0f s" % [Worlds.name(level), goals.size(), ticks * DT, route.size(), (Time.get_ticks_msec() - t0) / 1000.0])
	_write(a, level, route, true, done)
	quit()

## Play the whole thing from the start in a fresh world: only that counts as proof.
func _again(level: int, route: Array) -> bool:
	w = Worlds.build(level)
	w.dust.clear()
	p = PlayerSim.new(w)
	for a: Array in route:
		for t in int(a[2]):
			p.step(input(a), DT); w.step(DT)
			p.events.clear(); w.events.clear()
	return p.finished and p.deaths == 0

func _write(a: PackedStringArray, level: int, route: Array, whole: bool, done: int) -> void:
	if a.size() > 3:
		var f := FileAccess.open(a[3], FileAccess.WRITE)
		f.store_string(JSON.stringify({level = level, whole = whole, done = done, presses = route}))

var _end := 1 << 60      # the whole search stops here (ROUTE_LIMIT, seconds)

func s_on(at: Vector2, id: String) -> bool:
	for s in w.switches:
		if s.id == id and s.kind == "key" and (s.pos as Vector2).distance_to(at) < 1.5 and s.on: return true
	return false

func _step(g: Array, secs: float) -> Array:
	var till := mini(Time.get_ticks_msec() + int(secs * 1000.0), _end)
	extra = func() -> Array: return []
	match g[1]:
		"checkpoint":
			var at: Vector2 = g[2]
			return look(at + Vector2(0, 0.45), false, till, func() -> bool: return p.mode == PlayerSim.GROUND and absf(p.pos.x - at.x) < 2.5 and absf(p.pos.y - at.y) < 2.0)
		"way":
			var v: Dictionary = g[2]
			for s in w.switches:      # that very key, not just any of them
				if s.kind == "key" and s.id == v.id and (s.pos as Vector2).distance_to(v.pos) < 1.5: return look(v.pos, false, till, func() -> bool: return s_on(v.pos, v.id) and p.mode != PlayerSim.AIR)      # caught in passing on the way down is no use
			if v.id != "": return look(v.pos, false, till, func() -> bool: return int(w.dials[v.id]) >= v.need)
			return look(v.pos, false, till, func() -> bool: return p.mode == PlayerSim.GROUND and p.seen_t <= 0.0 and absf(p.pos.x - v.pos.x) < 2.4 and absf(p.pos.y - v.pos.y) < 1.2)
		"stone":
			var l: Dictionary = w.locks[g[2]]
			var n: int = l.stones.filter(func(s: Dictionary) -> bool: return s.lit).size()
			if n == 3: return [[0.0, 0, 1]]
			var best := Vector2.ZERO
			var near := INF
			for s in l.stones:
				if not s.lit and p.pos.distance_to(s.pos) < near:
					near = p.pos.distance_to(s.pos); best = s.pos
			var i: int = g[2]
			return look(best, false, till, func() -> bool: return w.locks[i].stones.filter(func(s: Dictionary) -> bool: return s.lit).size() > n)
		"boss":
			var left: int = g[2]
			extra = func() -> Array: return [w.boss.state, int(w.boss.t * 2.0)]
			var how := _duel(left)
			return how if not how.is_empty() else look(Vector2(w.boss.x0 + 18.0, w.boss.floor + 2.0), false, till + 20000, func() -> bool: return w.boss.hp <= left and p.hurt_t < 0.8)
	return look(Vector2(w.goal_x, w.goal_y + 1.0), false, till, func() -> bool: return p.finished)

## The bot knows how to fight; let it try a few times, starting on slightly different beats.
func _duel(left: int) -> Array:
	var was := save_state()
	for go in 60:
		load_state(was)
		var out := [[1.0 if p.pos.x < w.boss.x0 + 6.0 else 0.0, 0, 1 + go * 3]]
		for t in int(out[0][2]):
			p.step(input(out[0]), DT); w.step(DT)
		var bot := Bot.new()
		var power := p.power
		for t in 2400:
			var i := bot.think(p, DT)
			if go > 0 and rng.randf() < 0.004: i.jump = not i.jump
			var act := [snappedf(i.x, 0.01), int(i.jump) | int(i.dash) << 1 | int(i.strike) << 2 | int(i.orbit) << 3 | int(i.down) << 4, 1]
			if out[-1][0] == act[0] and out[-1][1] == act[1]: out[-1][2] += 1
			else: out.append(act)
			p.step(input(act), DT); w.step(DT)
			p.events.clear(); w.events.clear()
			if p.dead_t > 0.0 or p.power < power: break
			if w.boss.hp <= left:
				return out
	load_state(was)
	return []
