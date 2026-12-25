extends "res://tools/reach.gd"
## The route search rewinds the game thousands of times. A rewound game must go on exactly like one
## that was never disturbed, or what it finds does not play back.
## With -- I N: every Nth level from the Ith (tools/regress.sh runs all the parts side by side).

func _fresh(level: int) -> void:
	w = Worlds.build(level); w.dust.clear()
	p = PlayerSim.new(w)
	vars.clear()
	for q in p.get_property_list():
		if q.usage & PROPERTY_USAGE_SCRIPT_VARIABLE and not q.name in ["world", "lead", "events", "_was"]: vars.append(q.name)

func _play(act: Array) -> void:
	for t in int(act[2]):
		p.step(input(act), DT); w.step(DT)
		p.events.clear(); w.events.clear()

func _initialize() -> void:
	var bad := 0
	var part := OS.get_cmdline_user_args()
	for r: Dictionary in JSON.parse_string(FileAccess.get_file_as_string("res://tests/level_routes.json")):
		if part.size() == 2 and int(r.level) % int(part[1]) != int(part[0]): continue
		_fresh(int(r.level))
		var calm := []      # where he is after each press, undisturbed
		for a: Array in r.presses:
			_play(a)
			calm.append(_all())
		_fresh(int(r.level))
		rng.seed = 5
		var fault := ""
		for i in r.presses.size():
			var s := save_state()
			for k in 2: _play([[-1.0, 0.0, 1.0][rng.randi() % 3], rng.randi() % 32, rng.randi_range(5, 90)])
			load_state(s)
			_play(r.presses[i])
			var now := _all()
			for k: String in now:
				if str(now[k]) != str(calm[i][k]): fault += "%s %s/%s; " % [k, str(now[k]).left(60), str(calm[i][k]).left(60)]
			if fault != "":
				fault = "press %d: %s" % [i, fault.left(420)]
				break
		print("%s %s %s" % ["PASS" if fault == "" else "FAIL", w.name, fault])
		if fault != "": bad += 1
	print("ALL PASS" if bad == 0 else "FAILED")
	quit(1 if bad else 0)

func _all() -> Dictionary:
	var out := {}
	for k in vars:
		if not k in ["ride", "carry", "target"]: out[k] = str(p.get(k))      # as text: a list would go on changing
	return out
