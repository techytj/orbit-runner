extends "res://tools/reach.gd"
## Every boss can be beaten without a power, on one life, by someone who looks a moment ahead. -- LEVEL [SEED] for just one.
const PLANS := 12

func fight(level: int, luck: int) -> Array:
	w = Worlds.build(level)
	w.creatures.clear(); w.chase = {}; w.dust.clear()
	p = PlayerSim.new(w)
	rng.seed = luck
	vars.clear()
	for q in p.get_property_list():
		if q.usage & PROPERTY_USAGE_SCRIPT_VARIABLE and not q.name in ["world", "events", "_was"]: vars.append(q.name)
	p.pos = Vector2(w.boss.x0 + 6.0, w.boss.floor + 0.6)
	p.spawn = p.pos
	var t := 0.0
	var plan := [[0.0, 0, 6]]
	var best_left := -INF
	while t < 170.0 and w.boss.state != "dead" and p.deaths == 0 and p.dead_t <= 0.0:
		var s := save_state()
		var top := -INF
		var keep: Array = plan
		for k in PLANS:
			var go: Array = plan if k == 0 else []
			if k > 0:
				for j in 3: go.append([[-1.0, 0.0, 1.0][rng.randi() % 3], rng.randi() % 2 | (2 if rng.randf() < 0.25 else 0), rng.randi_range(8, 40)])
			var score := weigh(go)
			load_state(s)
			if score > top: top = score; keep = go
		plan = []
		var left := 12
		for a: Array in keep:      # do the first tenth of a second of it, and think again
			var n := mini(left, a[2])
			for i in n: p.step(input(a), DT); w.step(DT); p.events.clear(); w.events.clear()
			left -= n
			t += n * DT
			if a[2] - n > 0: plan.append([a[0], a[1], a[2] - n])
		if plan.is_empty(): plan = [[0.0, 0, 12]]
	return [w.boss.state == "dead", t, int(w.boss.hp)]

func weigh(go: Array) -> float:
	var hp: int = w.boss.hp
	var t := 0.0
	for a: Array in go:
		for i in int(a[2]):
			p.step(input(a), DT); w.step(DT)
			t += DT
			if p.deaths > 0 or p.dead_t > 0.0: return -1000.0 + t * 50.0
			if w.boss.hp < hp: return 1000.0 - t * 10.0
	var b := w.boss
	var gap: float = absf(p.pos.x - b.pos.x)
	if b.state == "open": return -absf(gap - (0.0 if p.pos.y > b.pos.y + 1.0 else 3.6)) + p.pos.y - b.floor
	return -absf(p.pos.x - (b.x0 + b.x1) * 0.5) * 0.3

func _initialize() -> void:
	var only := OS.get_cmdline_user_args()
	var bad := 0
	for level: int in ([int(only[0])] if only.size() > 0 else range(Worlds.ALL)):
		if Worlds.build(level).boss.is_empty(): continue
		var r: Array = []
		for luck in 5:
			r = fight(level, luck + 1 + (int(only[1]) if only.size() > 1 else 0))
			if r[0]: break
			print("     lost to it after %.0f s with %d left" % [r[1], r[2]])
		if not r[0]: bad += 1
		print("%s %s: %s, %.0f s" % ["ok  " if r[0] else "FAIL", w.boss.name, "beaten" if r[0] else "NOT beaten", r[1]])
	print("ALL PASS" if bad == 0 else "%d FAILED" % bad)
	quit(1 if bad else 0)
