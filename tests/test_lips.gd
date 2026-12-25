extends SceneTree
## No road in any level ends in an upright wall at the lip of a gap, no land has its underside above
## its own surface, and the first gap of Ringway clears with an ordinary press, walking or running.
const DT := 1.0 / 120.0
func _init() -> void:
	var bad := 0
	for l in Worlds.ALL:
		var w := Worlds.build(l)
		for i in w.terrain.chains.size():
			var c = w.terrain.chains[i]
			if c.kind != "ground" or c.closed: continue
			var n: int = c.pts.size()
			var a: Vector2 = c.pts[n - 2]; var b: Vector2 = c.pts[n - 1]
			if absf(b.x - a.x) < 0.05 and b.y > a.y + 0.05: bad += 1; print("FAIL %s: a wall of %.1f m at the end of the road, x %.1f" % [w.name, b.y - a.y, a.x])
			if c.base == INF: continue
			for k in range(1, n - 1):
				if c.pts[k].y < c.base - 0.01: bad += 1; print("FAIL %s: land upside down at %s" % [w.name, c.pts[k]]); break
	print("PASS looked along the roads of %d levels" % Worlds.ALL)
	var over := 0
	for dash in [false, true]:
		for hold in [18, 40]:
			for off in [25.5, 26.5, 27.5]:
				if hold == 18 and off < 27.0: continue      # a short press well before the edge is meant to fall short
				var w := Worlds.build(1)
				w.creatures.clear()
				var p := PlayerSim.new(w)
				var held := 0
				for t in 900:
					var inp := PlayerInput.new()
					inp.x = 1.0; inp.dash = dash
					if p.pos.x >= off and held < hold: inp.jump = true; held += 1
					p.step(inp, DT); w.step(DT)
					p.events.clear(); w.events.clear()
					if p.dead_t > 0.0 or p.mode == PlayerSim.GROUND and p.pos.x > 32.0: break
				if p.dead_t <= 0.0 and p.pos.x > 32.0: over += 1
				else: bad += 1; print("FAIL Ringway's first gap, from %.1f, running %s, held %d: got to %s" % [off, dash, hold, p.pos])
	print("%d of 8 ordinary jumps clear Ringway's first gap" % over)
	print("ALL PASS" if bad == 0 else "FAILED")
	quit(1 if bad else 0)
