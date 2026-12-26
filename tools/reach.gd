extends SceneTree
## Proves a star can be caught, by playing for it: from the checkpoint before it, with no
## power-up, using presses no shorter than a tenth of a second, then landing safely.
## godot --headless --path . -s tools/reach.gd -- LEVEL STAR [SECONDS] [SEED] [OUTFILE]
## The presses it finds are kept in tests/star_routes.json and played again by tests/test_stars.gd.
const DT := 1.0 / 120.0
const CLOSE := 1.0       # nearer than the 1.3 m the game asks, so there is room for error
const ALIKE: Array[String] = ["targets", "blocks", "creatures", "checkpoints", "crumbles", "hazards", "waves", "shots", "medals", "ropes", "bolts", "locks", "switches", "gates", "movers", "lamps", "caps", "nears", "roots"]
const BOOKS: Array[String] = ["dials", "flood", "echo"]

var w: WorldSim
var p: PlayerSim
var star := Vector2.ZERO
var vars: Array[String] = []
var rng := RandomNumberGenerator.new()
var nodes: Array[Dictionary] = []      # {snap, from, act, visits, near}
var cells := {}
var sims := 0
var extra := func() -> Array: return []

static func input(a: Array) -> PlayerInput:
	var i := PlayerInput.new()
	i.x = a[0]
	var b := int(a[1])
	i.jump = b & 1; i.dash = b & 2; i.strike = b & 4; i.orbit = b & 8; i.down = b & 16
	return i

## Where a player who lost a life just before the star would set off from.
static func setting_off(world: WorldSim, at: Vector2) -> Vector2:
	for m in world.medals:
		if m.pos == at and m.has("from"): return m.from + Vector2(0, 0.6)
	var best := world.start
	if not world.way.is_empty():      # a level that doubles back: whichever is nearest
		for c in world.checkpoints:
			if c.pos.distance_to(at) < best.distance_to(at): best = c.pos + Vector2(0, 0.6)
		return best
	for c in world.checkpoints:
		if c.pos.x < at.x - 3.0 and c.pos.y < 40.0 and c.pos.x > best.x: best = c.pos + Vector2(0, 0.6)
	return best

func save_state() -> Dictionary:
	var s := {slow = [w.slow, w.slow_wait], captive = w.captive.duplicate(), v = {}, w = {}, phase = w.phase, t = w.time, pull = w.pull, watch = w.watch, chase = w.chase.duplicate(), boss = w.boss.duplicate(true), solid = PackedByteArray(), ref = {}}
	for k in vars:
		var x: Variant = p.get(k)
		if x is Dictionary and not x.is_empty() and k in ["ride", "carry", "target"]:
			for from: String in ["creatures", "targets"]:
				for i in (w.get(from) as Array).size():
					if is_same(w.get(from)[i], x): s.ref[k] = [from, i]
			continue
		s.v[k] = x.duplicate(true) if x is Dictionary or x is Array else x.duplicate() if x is PackedInt32Array else x
	var q := p._was
	s.was = [q.x, int(q.jump) | int(q.dash) << 1 | int(q.strike) << 2 | int(q.orbit) << 3 | int(q.down) << 4]
	for k in ALIKE: s.w[k] = (w.get(k) as Array).duplicate(true)
	for k in BOOKS: s.w[k] = (w.get(k) as Dictionary).duplicate(true)
	s.back = w.back_at; s.zones = w.zones.map(func(z: Dictionary) -> Rect2: return z.rect); s.offs = w.zones.map(func(z: Dictionary) -> bool: return z.get("off", false))
	for c in w.terrain.chains: s.solid.append(int(c.solid))
	s.vel = w.terrain.chains.map(func(c: Terrain.Chain) -> Vector2: return c.vel)
	return s

func load_state(s: Dictionary) -> void:
	w.slow = s.slow[0]; w.slow_wait = s.slow[1]; w.captive = s.captive.duplicate()
	w.phase = s.phase; w.time = s.t; w.pull = s.pull; w.watch = s.watch; w.chase = s.chase.duplicate(); w.boss = s.boss.duplicate(true)
	for k in ALIKE: (w.get(k) as Array).assign((s.w[k] as Array).duplicate(true))
	for k in BOOKS: w.set(k, (s.w[k] as Dictionary).duplicate(true))
	w.back_at = s.back
	for i in s.zones.size():
		w.zones[i].rect = s.zones[i]
		if w.zones[i].has("off"): w.zones[i].off = s.offs[i]
	for i in s.solid.size(): w.terrain.chains[i].solid = s.solid[i] == 1
	Devices.place(w, DT)
	for i in s.vel.size(): w.terrain.chains[i].vel = s.vel[i]      # not the jump back in time
	for k: String in s.v:
		var x: Variant = s.v[k]
		p.set(k, x.duplicate(true) if x is Dictionary or x is Array else x.duplicate() if x is PackedInt32Array else x)
	for k: String in ["ride", "carry", "target"]:
		if s.ref.has(k): p.set(k, w.get(s.ref[k][0])[s.ref[k][1]])
		elif not s.v.has(k): p.set(k, {})
	p.events.clear()
	p._was = input(s.was)
	w.breathe()

func pick(old: Array) -> Array:
	var x: float = old[0]
	if rng.randf() < 0.3: x = [1.0, 1.0, 0.0, -1.0][rng.randi() % 4]
	if p.mode == PlayerSim.GROUND and _ride_near() and rng.randf() < 0.30: return [0.0, 0, rng.randi_range(50, 200)]      # or to be carried
	if rng.randf() < 0.14: return [1.0, 2, rng.randi_range(60, 190)]      # sometimes the answer is just to run
	var b := 0
	if rng.randf() < 0.55: b |= 1
	if rng.randf() < 0.45: b |= 2
	if rng.randf() < 0.15: b |= 4
	if rng.randf() < 0.30 and (w.find_anchor(p.pos) >= 0 or _low_way()): b |= 8
	if rng.randf() < 0.10: b |= 16
	return [x, b, rng.randi_range(12, 54)]

## Close to a way through that only the Little Moon fits, or a slab only the Full Moon breaks.
func _low_way() -> bool:
	for c in w.terrain.chains:
		if c.kind in ["burrow", "crack"] and c.solid and c.pts[0].distance_to(p.pos) < 9.0: return true
	return false

## Something that would carry him is within reach.
func _ride_near() -> bool:
	for c in w.terrain.chains:
		if c.kind == "mover" and c.pts[0].distance_to(p.pos) < 9.0: return true
	return false

func off(at: Vector2, goal: Vector2) -> float:
	var d := at.distance_to(goal)
	for v in w.warps: d = minf(d, at.distance_to(v.pos) + (v.to as Vector2).distance_to(goal))
	return d

func add(from: int, act: Array, goal: Vector2) -> void:
	var key: Array = [floori(p.pos.x), floori(p.pos.y), p.mode + p.moon * 10, roundi(p.vel.x / 6.0), roundi(p.vel.y / 8.0), p.jump_count, not p.ride.is_empty(), p.power, p.rope] + extra.call()
	if not w.eye.is_empty() or not w.swell.is_empty(): key.append(int(w.time * 3.0) % 18)      # standing still is a move too
	if p.mode == PlayerSim.GROUND and absf(p.vel.x) < 1.0 and _ride_near(): key.append(int(w.time * 2.0) % 24)      # and so is waiting for a ride
	if cells.has(key): return
	cells[key] = true
	nodes.append({snap = save_state(), from = from, act = act, visits = 0, near = off(p.pos, goal)})

func settled() -> bool:
	if p.mode != PlayerSim.GROUND: return false
	var kind: String = w.terrain.chains[p.chain].kind
	return kind in ["planet", "platform", "near", "mover", "gear", "belt"] or kind == "pulse" and w.swaps or kind in ["ground", "block", "slab"] and absf(p.normal.y) > 0.8

## Grow a tree of things tried until the goal is met. Returns the presses, or nothing.
func look(goal: Vector2, landing: bool, until: int, done := Callable()) -> Array:
	nodes = []; cells = {}
	add(-1, [1.0, 0, 0], goal)
	var x0 := minf(p.pos.x, goal.x) - 22.0
	var x1 := maxf(p.pos.x, goal.x) + (60.0 if landing else 22.0)
	while Time.get_ticks_msec() < until:
		var best := -1
		var score := INF
		for k in 7:
			var i := rng.randi() % nodes.size()
			var s: float = nodes[i].visits * 2.0 + (0.0 if landing else nodes[i].near * 0.5) + rng.randf() * 4.0
			if s < score: score = s; best = i
		nodes[best].visits += 1
		load_state(nodes[best].snap)
		var act := pick(nodes[best].act)
		var lives := p.deaths
		sims += 1
		if rng.randf() < (0.35 if p.wall_t > 0.0 else 0.05):
			var climb := _shaft(goal, done)
			if climb.found:
				var whole: Array = climb.acts
				var n := best
				while nodes[n].from >= 0:
					whole = nodes[n].get("acts", [nodes[n].act]) + whole; n = nodes[n].from
				return whole
			if climb.alive and p.pos.x >= x0 and p.pos.x <= x1 and not p.finished:
				var had := nodes.size()
				add(best, climb.acts[-1], goal)
				if nodes.size() > had: nodes[-1].acts = climb.acts
			continue
		for t in int(act[2]):
			p.step(input(act), DT)
			w.step(DT)
			p.events.clear(); w.events.clear()
			if p.dead_t > 0.0 or p.deaths > lives: break
			if (done.is_valid() and done.call()) or not done.is_valid() and ((landing and settled()) or not landing and p.pos.distance_to(goal) < CLOSE and p.mode != PlayerSim.WARP):
				var out := [[act[0], act[1], t + 1]]
				var n := best
				while nodes[n].from >= 0:
					out = nodes[n].get("acts", [nodes[n].act]) + out; n = nodes[n].from
				return out
		if p.dead_t > 0.0 or p.deaths > lives or p.pos.x < x0 or p.pos.x > x1 or p.finished: continue
		add(best, act, goal)
	return []

## Up between two walls, kicking off one and then the other, as a player would. {acts, found, alive}
func _shaft(goal: Vector2, done: Callable) -> Dictionary:
	var acts: Array = []
	var way := 1.0 if rng.randf() < 0.5 else -1.0
	var hold := 20 if p.mode == PlayerSim.GROUND else 0
	var long := rng.randi_range(26, 38)
	var wait := rng.randi_range(0, 8)
	var on := 0
	var lives := p.deaths
	for t in rng.randi_range(60, 420):
		on = on + 1 if p.wall_t > 0.0 else 0
		if on > wait and hold <= -2:
			hold = long; way = -way
		var bits := 1 if hold > 0 else 0
		hold -= 1
		if not acts.is_empty() and acts[-1][0] == way and acts[-1][1] == bits: acts[-1][2] += 1
		else: acts.append([way, bits, 1])
		p.step(input(acts[-1]), DT); w.step(DT)
		p.events.clear(); w.events.clear()
		if p.dead_t > 0.0 or p.deaths > lives: return {acts = acts, found = false, alive = false}
		if done.is_valid() and done.call() or not done.is_valid() and p.pos.distance_to(goal) < CLOSE and p.mode != PlayerSim.WARP: return {acts = acts, found = true, alive = true}
		if t > 40 and p.mode == PlayerSim.GROUND: break
	return {acts = acts, found = false, alive = true}

func begin(level: int, n: int) -> void:
	w = Worlds.build(level)
	star = w.medals[n].pos
	w.dust.clear()
	for l in w.locks:      # the bot proves the veils can be opened
		l.open = true
		w.terrain.chains[l.chain].solid = false
	p = PlayerSim.new(w)
	p.pos = setting_off(w, star)
	p.spawn = p.pos
	w.watch = p.pos.x
	if not w.chase.is_empty(): w.chase.x = p.pos.x - 26.0

func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	var level := int(a[0]); var n := int(a[1])
	var secs := float(a[2]) if a.size() > 2 else 50.0
	rng.seed = int(a[3]) if a.size() > 3 else 1
	begin(level, n)
	for q in p.get_property_list():
		if q.usage & PROPERTY_USAGE_SCRIPT_VARIABLE and not q.name in ["world", "lead", "events", "_was"]: vars.append(q.name)
	for i in range(w.creatures.size() - 1, -1, -1):
		if absf(w.creatures[i].pos.x - star.x) > 90.0: w.creatures.remove_at(i)
	var name := "%s star %d at %.0f,%.1f from %.0f" % [Worlds.name(level), n + 1, star.x, star.y, p.pos.x]
	var t0 := Time.get_ticks_msec()
	var till := t0 + int(secs * 1000.0)
	var there := look(star, false, till)
	if there.is_empty():
		var near := INF
		for q in nodes: near = minf(near, (q.snap.v.pos as Vector2).distance_to(star))
		print("NONE %s: %d tries, %d places, nearest %.1f m" % [name, sims, nodes.size(), near])
		quit(1); return
	var tries := sims
	var back := [] if settled() else look(star, true, till + 15000)
	if back.is_empty() and not settled():
		print("STUCK %s: caught after %d tries but no safe way down" % [name, tries])
		quit(1); return
	var route := there + back
	print("FOUND %s: %d tries, %d presses, %.1f s" % [name, tries, there.size(), there.reduce(func(s: int, x: Array) -> int: return s + int(x[2]), 0) * DT])
	if a.size() > 4:
		var f := FileAccess.open(a[4], FileAccess.WRITE)
		f.store_string(JSON.stringify({level = level, star = n, tries = tries, presses = route}))
	quit()
