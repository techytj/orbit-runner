class_name Bot
extends RefCounted
## Plays a course by looking ahead, to prove it can be finished.

var _hold := 0.0
var _strike := false

func think(p: PlayerSim, dt: float) -> PlayerInput:
	var w := p.world
	var i := PlayerInput.new()
	i.x = 1.0
	_hold = maxf(_hold - dt, 0.0)
	i.dash = p.mode != PlayerSim.GROUND and p._was.dash or absf(p.gs) > 5.0
	if p.deaths % 2 == 1:      # that didn't work, so take it slower this time
		i.dash = false
	i.jump = _hold > 0.0
	if p.wall_t > 0.0 and w.terrain.floor_below(p.pos, 14.0) == -INF and w.terrain.floor_below(p.pos + Vector2(0.8, 3.0), 3.4) == -INF and p.world.goal_bar != 0.0 and not w.creatures.is_empty():
		i.x = -0.3      # missed the ledge: let go
		return i
	match p.mode:
		PlayerSim.GROUND:
			var c := w.terrain.chains[p.chain]
			if c.kind == "planet":
				if p.normal.x > 0.55 and p.normal.y > 0.2 and _hold <= 0.0:
					_hold = 0.35
			elif p.normal.y > 0.7 and _hold <= 0.0 and p.gs > 3.0:
				var ahead := p.pos + Vector2(0.6 + p.gs * 0.06, 0.0)
				if w.terrain.floor_below(ahead + Vector2(0, 0.4), 5.0, 9.0 if p.gs > 11.0 else 0.3) == -INF:
					_hold = 0.4
			for e in w.creatures:      # hop onto anything in the way
				var gap: Vector2 = e.pos - p.pos
				if e.alive and not e.kind in WorldSim.FRIENDLY and gap.x > 0.0 and gap.x < 1.8 + p.gs * 0.22 and absf(gap.y) < 1.2 and _hold <= 0.0:
					_hold = 0.12
			if _hold <= 0.0 and absf(p.gs) < 0.2 and p.normal.y > 0.7 and p._since_land > 0.1:
				_hold = 0.4
			i.jump = _hold > 0.0 and p._was.jump == false or (_hold > 0.0 and p.mode == PlayerSim.AIR)
		PlayerSim.AIR:
			var prey := {}
			for e in w.creatures:
				var gap: Vector2 = e.pos - p.pos
				if e.alive and not e.kind in WorldSim.FRIENDLY and gap.x > -0.6 and gap.x < 3.5 and gap.y < 1.5 and gap.y > -5.0:
					if prey.is_empty() or absf(gap.x) < absf(prey.pos.x - p.pos.x):
						prey = e
			if not p.ride.is_empty():      # riding: second leap over drops, charge at trouble
				i.strike = not prey.is_empty() and absf(prey.pos.y - p.pos.y) < 1.2 and not p._was.strike
				if p.vel.y < -4.0 and w.terrain.floor_below(p.pos + Vector2(p.vel.x * 0.25, 0), 6.0) == -INF:
					i.jump = not p._was.jump
				return i
			if not prey.is_empty():      # line up to land on it, and spin when close
				var to: Vector2 = prey.pos - p.pos
				i.x = clampf((to.x - p.vel.x * 0.12) * 1.5, -1.0, 1.0)
				i.strike = to.length() < 2.0 and not p._was.strike
				return i
			if p.world.planets.is_empty() and p.vel.y < -3.0 and w.terrain.floor_below(p.pos, 14.0) == -INF and p.wall_t <= 0.0 and w.find_anchor(p.pos) < 0 and w.find_target(p.pos, Vector2(1, 0), 12.0).is_empty():
				i.jump = p.gliding or not p._was.jump      # nothing below: glide
				return i
			var a := w.find_anchor(p.pos)
			if a >= 0 and w.anchors[a].pos.x > p.pos.x - 0.5 and p.vel.y < 6.0:
				i.orbit = true
			elif not w.find_target(p.pos, Vector2(1, 0), PlayerSim.HOMING_REACH).is_empty() and p.vel.y < 5.0:
				_strike = not _strike
				i.strike = _strike
			elif p.wall_t > 0.0 and p.wall_n.x < 0.0 and p.vel.y < -4.0 and w.terrain.floor_below(p.pos + Vector2(0.8, 3.0), 3.4) == -INF:
				_hold = 0.3
				i.jump = not p._was.jump
		PlayerSim.ORBIT:
			var at: Vector2 = w.anchors[p.anchor].pos
			# let go on the way up, heading forward
			i.orbit = not (p.pos.x > at.x and p.vel.x > 0.0 and p.vel.y > p.vel.x * 0.7) \
				and not (p.orbit_dir < 0.0 and p.pos.x < at.x and p.vel.x > 0.0 and p.vel.y > 0.0 and p.vel.y < p.vel.x * 1.1)
	return i
