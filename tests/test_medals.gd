extends SceneTree
## Every medal must be somewhere a player can get to: near ground to jump from, a ring, a rail,
## a drone, a flutter to stomp, a spring's arc, or a planet.
func _initialize() -> void:
	var bad := 0
	for n in 5:
		var w := WorldOne.build(n)
		for m in w.medals:
			var ok := false
			var p: Vector2 = m.pos
			for dx in range(-6, 7):      # triple jump 5.8, plus his height
				var f := w.terrain.floor_below(p + Vector2(dx, 0), 6.6 if absi(dx) < 5 else 4.0)
				if f > -INF: ok = true
			for a in w.anchors:
				if p.distance_to(a.pos) < 9.0: ok = true
			for a in w.targets + w.creatures:
				if p.y - a.pos.y < 6.0 and absf(p.x - a.pos.x) < 5.0: ok = true
			for a in w.planets:
				if p.distance_to(a.pos) < a.r + 5.0: ok = true
			for s in w.springs:
				for k in 40:
					var t := k * 0.05
					if p.distance_to(s.pos + s.vel * t - Vector2(0, 19.0 * t * t)) < 2.5: ok = true
			if not ok:
				bad += 1
				print("FAIL %s medal at %.0f,%.1f is out of reach" % [w.name, p.x, p.y])
		print("PASS %s has %d medals, %d dust, %d checkpoints, %.0f m" % [w.name, w.medals.size(), w.dust.size(), w.checkpoints.size(), w.goal_x])
	print("ALL PASS" if bad == 0 else "FAILED")
	quit(1 if bad else 0)
