extends SceneTree
## Nobody gets out. From the foot of every door, gate, veil and outer wall, and from both ends of each level,
## he climbs, kicks, dashes and glides for all he is worth, and must still be on the right side of it.
## Also: nothing hangs so low that he would walk through the middle of it, and nothing of a level is out of reach
## of the sky over it.
const DT := 1.0 / 120.0
var out: Array = []

func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	var ids: Array = range(-Worlds.WORLDS, Worlds.ALL)
	if a.size() >= 2: ids = ids.filter(func(i: int) -> bool: return posmod(i, int(a[1])) == int(a[0]))
	out.resize(ids.size())
	var g := WorkerThreadPool.add_group_task(func(k: int) -> void: out[k] = _level(ids[k]), ids.size(), 3)
	WorkerThreadPool.wait_for_group_task_completion(g)
	var bad := 0
	var walls := 0
	if out.any(func(r: Variant) -> bool: return r == null or not r.has("walls")): print("FAILED: a level could not be tried"); quit(1); return
	for r: Dictionary in out:
		walls += r.walls
		for l: String in r.bad: print("FAIL ", l); bad += 1
	print("PASS %d places tried on %d levels" % [walls, ids.size()] if bad == 0 else "FAILED")
	if bad == 0: print("ALL PASS")
	quit(1 if bad else 0)

func _level(id: int) -> Dictionary:
	var r := {walls = 0, bad = []}
	var w := Worlds.build(id)
	var tag := "%s: " % w.name
	for l in Bounds.low(w):
		if l.gap >= Bounds.STEP: r.bad.append(tag + "a platform at %s hangs %.1f over the ground" % [l.at, l.gap])
	for q in w.medals + w.checkpoints:
		if q.pos.y > Bounds.over(w, q.pos.x) - 1.0: r.bad.append(tag + "%s is above the sky" % q.pos)
	var tries: Array = []      # [from, which way is out, x he must not pass, the door or -1, its foot]
	for i in w.terrain.chains.size():
		var c := w.terrain.chains[i]
		if not c.closed or c.pts.size() < 4 or not c.kind in ["door", "gate", "veil"] or not c.solid: continue
		var x0 := c.pts[0].x; var x1 := x0; var y0 := c.pts[0].y; var y1 := y0
		for p in c.pts: x0 = minf(x0, p.x); x1 = maxf(x1, p.x); y0 = minf(y0, p.y); y1 = maxf(y1, p.y)
		if y1 - y0 < x1 - x0: continue
		tries.append([Vector2(x0 - 1.2, y0 + 0.5), 1.0, x1, i, y0])
	for f in w.fences:
		var at := Vector2(f.x - f.dir * 2.0, 0)
		at.y = _ground(w, at.x) + 0.5
		if at.y > -900.0: tries.append([at, f.dir, f.x + f.dir * (w.FENCE_DEEP + 6.0), -1, -INF])
	for t: Array in tries:
		r.walls += 1
		for k in 5:
			var far := _climb(id, t, k)
			if far != Vector2.INF: r.bad.append(tag + "got past %.0f to %s" % [t[2], far.snapped(Vector2(0.1, 0.1))]); break
	return r

func _ground(w: WorldSim, x: float) -> float:
	var y := -999.0
	for c in w.terrain.chains:
		if c.base == INF or c.pts[0].x > x or c.pts[-1].x < x: continue
		for i in c.seg_count():
			if c.pts[i].x <= x and c.pts[i + 1].x >= x: y = maxf(y, lerpf(c.pts[i].y, c.pts[i + 1].y, (x - c.pts[i].x) / maxf(c.pts[i + 1].x - c.pts[i].x, 0.01)))
	return y

## k chooses a way of climbing. Returns where he got out, or INF.
func _climb(id: int, t: Array, k: int) -> Vector2:
	var w := Worlds.build(id)
	w.dust.clear(); w.creatures.clear(); w.hazards.clear()
	if not w.boss.is_empty(): w.boss.state = "sleep"
	var p := PlayerSim.new(w)
	p.pos = t[0]; p.spawn = t[0]
	var rng := RandomNumberGenerator.new()
	rng.seed = id * 31 + k
	var hold := 0
	var way: float = t[1]
	var back := 0
	for s in 960:
		var i := PlayerInput.new()
		if k >= 3 and back <= 0 and rng.randf() < 0.01: back = rng.randi_range(12, 50)
		back -= 1
		i.x = -way if back > 0 else way
		if p.mode == PlayerSim.GROUND and hold < -3: hold = 26
		if p.wall_t > 0.0 and hold <= -2 and p.vel.y < 2.0: hold = 30
		if k == 2 and p.mode == PlayerSim.AIR and p.vel.y < 0.0 and hold < -4: hold = 60      # glides
		i.jump = hold > 0
		hold -= 1
		i.dash = s % 40 > 26 if k != 1 else true
		i.orbit = k == 4 and s % 90 > 60
		p.step(i, DT); w.step(DT)
		p.events.clear(); w.events.clear()
		if p.dead_t > 0.0 or p.pos.y < t[4] - 1.5: return Vector2.INF      # that is a fall, not a way out
		if t[3] >= 0 and not w.terrain.chains[t[3]].solid: return Vector2.INF      # he found the key
		if (p.pos.x - t[2]) * way > 0.3 and p.portal < 0: return p.pos
	return Vector2.INF
