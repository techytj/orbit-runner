extends SceneTree
## Writes levels/trails.json from the finished play-throughs in tests/level_routes.json.
## Run it after a level or its play-through has changed:
##   .tools/godot/godot --headless --path . -s tools/trails.gd
const DT := 1.0 / 120.0
const Reach := preload("res://tools/reach.gd")

func _initialize() -> void:
	var all := {}
	var jobs: Array = JSON.parse_string(FileAccess.get_file_as_string("res://tests/level_routes.json"))
	var out: Array = []
	out.resize(jobs.size())
	var g := WorkerThreadPool.add_group_task(func(i: int) -> void: out[i] = _one(jobs[i]), jobs.size(), 12)
	WorkerThreadPool.wait_for_group_task_completion(g)
	for i in jobs.size():
		if out[i].is_empty(): print("NOT FINISHED ", jobs[i].level); continue
		all[str(int(jobs[i].level))] = out[i]
		print(int(jobs[i].level), "  ", out[i].line.size() / 2, " points, ", out[i].tasks.size(), " things to do, ", out[i].stops.size(), " stops")
	FileAccess.open("res://levels/trails.json", FileAccess.WRITE).store_string(JSON.stringify(all))
	quit()

func _one(r: Dictionary) -> Dictionary:
	var w := Worlds.build(int(r.level))
	w.dust.clear()
	var p := PlayerSim.new(w)
	var line: Array[Vector2] = [p.pos]
	var kept := 0                 # nothing before this may be cut: something was done there
	var tasks: Array = []
	var stops: Array = []
	var dials := {}
	var lit := {}
	var asked := {}
	for g in w.gates: asked[g.id] = true
	for v in w.way:
		if v.id != "": asked[v.id] = true
	for a: Array in r.presses:
		for t in int(a[2]):
			p.step(Reach.input(a), DT)
			w.step(DT)
			p.events.clear(); w.events.clear()
			var i := line.size() - 1
			if p.pos.distance_to(line[i]) > 1.4:
				var cut := -1      # back where he was, with nothing to show for it
				for k in range(kept, i - 5):
					if line[k].distance_to(p.pos) < 1.3: cut = k; break
				if cut >= 0: line.resize(cut + 1)
				else: line.append(p.pos)
			i = line.size() - 1
			for id: String in w.dials:
				var n := int(w.dials[id])
				if n > int(dials.get(id, 0)) and asked.has(id):
					tasks.append(["dial", i, id, n]); kept = i
				dials[id] = n
			for l in w.locks.size():
				var stones: Array = w.locks[l].get("stones", [])
				for k in stones.size():
					if stones[k].lit and not lit.has([l, k]):
						lit[[l, k]] = true
						tasks.append(["stone", i, l, k]); kept = i
			for c in w.checkpoints.size():
				if w.checkpoints[c].lit and not lit.has(c):
					lit[c] = true
					if i > 2: stops.append([i, w.checkpoints[c].pos.x, w.checkpoints[c].pos.y])
					kept = i
	if not p.finished: return {}
	for q in tasks:
		var till := line.size() - 1
		if q[0] == "dial":
			for g in w.gates:
				if g.id != q[2]: continue
				var near := INF
				for k in range(q[1], line.size()):
					var d: float = line[k].distance_to(g.pos)
					if d < near - 0.5: near = d; till = k
		q.append(till)
	stops.append([line.size() - 1, w.goal_x, w.goal_y])
	var flat: Array = []
	for q in line: flat.append(snappedf(q.x, 0.1)); flat.append(snappedf(q.y, 0.1))
	return {line = flat, tasks = tasks, stops = stops}
