extends SceneTree
## Every star can be caught: each is played for, from the checkpoint before it, with no power-up,
## using the presses tools/reach.gd found, and he has to land safely afterwards.
const DT := 1.0 / 120.0
const Reach := preload("res://tools/reach.gd")

func _initialize() -> void:
	var routes: Array = JSON.parse_string(FileAccess.get_file_as_string("res://tests/star_routes.json"))
	var bad := 0
	for n in Worlds.ALL:
		var got := 0
		for r: Dictionary in routes:
			if int(r.level) != n: continue
			var w := Worlds.build(n)
			for l in w.locks:      # the bot proves the veils can be opened
				l.open = true
				w.terrain.chains[l.chain].solid = false
			var p := PlayerSim.new(w)
			var star: Dictionary = w.medals[int(r.star)]
			p.pos = Reach.setting_off(w, star.pos)
			p.spawn = p.pos
			w.watch = p.pos.x
			if not w.chase.is_empty(): w.chase.x = p.pos.x - 26.0
			for a: Array in r.presses:
				for t in int(a[2]):
					p.step(Reach.input(a), DT)
					w.step(DT)
			if star.taken and p.deaths == 0 and p.dead_t == 0.0 and p.mode == PlayerSim.GROUND:
				got += 1
			else:
				print("FAIL %s star %d: caught %s, safe %s. If the level changed, find a new way with tools/reach.gd" % [w.name, int(r.star) + 1, star.taken, p.dead_t == 0.0 and p.deaths == 0 and p.mode == PlayerSim.GROUND])
		var all := Worlds.build(n).medals.size()
		print("%s %s: %d of %d stars caught, landing safely" % ["PASS" if got == all and all == 5 else "FAIL", Worlds.name(n), got, all])
		if got != all or all != 5: bad += 1
	print("ALL PASS" if bad == 0 else "FAILED")
	quit(1 if bad else 0)
