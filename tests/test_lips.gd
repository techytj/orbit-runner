extends SceneTree
## The first moments of every level are kind: standing still is safe, and no road in any level ends in an upright wall at the lip of a gap, no land has its underside above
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
	for l in Worlds.ALL:      # nobody is hurt, or dropped, for standing still at the start
		var w := Worlds.build(l)
		var p := PlayerSim.new(w)
		var from := p.pos
		for t in 1200:
			p.step(PlayerInput.new(), DT); w.step(DT)
			p.events.clear(); w.events.clear()
			if p.dead_t > 0.0 or p.deaths > 0 or p.pos.distance_to(from) > 3.0:
				bad += 1; print("FAIL %s: standing still at the start, %s after %.1f s at %s" % [w.name, p.cause if p.dead_t > 0.0 else &"moved", t * DT, p.pos]); break
		for q in w.signs:
			if q.pos.x < from.x - 1.0 and w.way.is_empty(): bad += 1; print("FAIL %s: he starts past its sign" % w.name); break
	print("PASS waited ten seconds at the start of each")
	for l in Worlds.ALL:      # no star, small or big, is cut off by rock
		var w := Worlds.build(l)
		var stone := Tidy.rock(w)
		for d in w.dust + w.medals:
			if Tidy.room(stone, d.pos) < Tidy.CUT: bad += 1; print("FAIL %s: a star in the rock at %s" % [w.name, d.pos])
		if w.dust.size() < 100: bad += 1; print("FAIL %s: only %d small stars" % [w.name, w.dust.size()])
	print("PASS looked at every star")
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
	# Ringway, on foot: over the brick tower with two plain jumps, then past the loop however he hops about
	var goes := 0
	for dash in [false, true]:
		for hop in [0, 60, 90, 130]:
			for from in [84.0, 98.6, 107.0, 113.0]:
				var w := Worlds.build(1)
				w.creatures.clear(); w.chase = {}
				var p := PlayerSim.new(w)
				p.pos = Vector2(from, 0.5); p.spawn = p.pos
				var t := 0
				while t < 2400 and p.pos.x < 134.0 and p.dead_t <= 0.0:
					var inp := PlayerInput.new()
					inp.x = 1.0; inp.dash = dash and p.pos.x > 98.0
					if p.pos.x < 98.0: inp.jump = p.pos.x > 88.2 and p.pos.x < 90.5 or p.pos.x > 93.7 and p.pos.x < 95.3
					elif hop > 0: inp.jump = t % hop < 30
					p.step(inp, DT); w.step(DT)
					p.events.clear(); w.events.clear()
					t += 1
				goes += 1
				if p.pos.x < 134.0: bad += 1; print("FAIL Ringway from %.0f, running %s, hop %d: stuck at %s" % [from, dash, hop, p.pos])
	print("PASS %d ways over the tower and past the loop tried" % goes)
	# the fire gives him all the time he needs at his first loop, then comes on again without a leap
	var r := Worlds.build(1)
	r.creatures.clear()
	var q := PlayerSim.new(r)
	q.pos = Vector2(84, 0.5); q.spawn = q.pos
	r.watch = 84.0; r.chase.x = 58.0
	for t in 7200:
		q.step(PlayerInput.new(), DT); r.step(DT)
		q.events.clear(); r.events.clear()
	if q.dead_t > 0.0 or q.deaths > 0 or r.chase.x > 70.0: bad += 1; print("FAIL the fire does not wait at the loop: it is at %.0f" % r.chase.x)
	r.watch = 131.0
	var leap := 0.0
	for t in 240:
		var x: float = r.chase.x
		r.watch = 131.0; r.step(DT)
		leap = maxf(leap, r.chase.x - x)
	if r.chase.x < 80.0 or leap > 0.2: bad += 1; print("FAIL it should come on again smoothly: at %.0f, leapt %.2f" % [r.chase.x, leap])
	print("PASS the fire waited a minute at the loop, then went to %.0f" % r.chase.x)
	print("ALL PASS" if bad == 0 else "FAILED")
	quit(1 if bad else 0)
