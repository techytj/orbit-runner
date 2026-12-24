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
	i.jump = _hold > 0.0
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
			if _hold <= 0.0 and absf(p.gs) < 0.2 and p.normal.y > 0.7 and p._since_land > 0.1:
				_hold = 0.4
			i.jump = _hold > 0.0 and p._was.jump == false or (_hold > 0.0 and p.mode == PlayerSim.AIR)
		PlayerSim.AIR:
			var a := w.find_anchor(p.pos)
			if a >= 0 and w.anchors[a].pos.x > p.pos.x - 0.5 and p.vel.y < 6.0:
				i.orbit = true
			elif w.find_target(p.pos, Vector2(1, 0), PlayerSim.HOMING_REACH) >= 0 and p.vel.y < 5.0:
				_strike = not _strike
				i.strike = _strike
			elif p.wall_t > 0.0 and p.wall_n.x < 0.0 and p.vel.y < -4.0:
				_hold = 0.3
				i.jump = not p._was.jump
		PlayerSim.ORBIT:
			var at: Vector2 = w.anchors[p.anchor].pos
			# let go on the way up, heading forward
			i.orbit = not (p.pos.x > at.x and p.vel.x > 0.0 and p.vel.y > p.vel.x * 0.7) \
				and not (p.orbit_dir < 0.0 and p.pos.x < at.x and p.vel.x > 0.0 and p.vel.y > 0.0 and p.vel.y < p.vel.x * 1.1)
	return i
