class_name Bot
extends RefCounted
## Plays a course by looking ahead, to prove it can be finished.

var _hold := 0.0
var _strike := false
var _way := 0.0

var _lost := 0
var _rest := 0.0
var _step := Vector2.INF

func think(p: PlayerSim, dt: float) -> PlayerInput:
	var w := p.world
	var i := PlayerInput.new()
	i.x = 1.0
	_hold = maxf(_hold - dt, 0.0)
	i.dash = p.mode != PlayerSim.GROUND and p._was.dash or absf(p.gs) > 5.0
	if p.deaths != _lost:      # like a person, never set off twice on quite the same beat
		_lost = p.deaths
		_rest = fmod(p.deaths * 0.41, 1.7) if p.deaths > 1 else 0.0
	if _rest > 0.0 and p.mode == PlayerSim.GROUND and p.dead_t == 0.0:
		_rest -= dt
		i.x = 0.0
		i.dash = false
		return i
	if p.deaths % 2 == 1:      # that didn't work, so take it slower this time
		i.dash = false
	i.jump = _hold > 0.0
	if p.wall_t > 0.0 and w.terrain.floor_below(p.pos, 14.0) == -INF and w.terrain.floor_below(p.pos + Vector2(0.8, 3.0), 3.4) == -INF and p.world.goal_bar != 0.0 and not w.creatures.is_empty():
		i.x = -0.3      # missed the ledge: let go
		return i
	if not w.boss.is_empty() and w.boss.state != "dead" and p.pos.x > w.boss.x0 + 4.0:
		return _fight(p, i)
	for l in w.locks:
		if not l.open and p.pos.x > l.x0 - 0.5 and p.pos.x < l.x and absf(p.pos.y - l.y) < 16.0 and p.ride.is_empty():
			return _unlock(p, i, l)
	match p.mode:
		PlayerSim.GROUND:
			var c := w.terrain.chains[p.chain]
			if c.kind == "planet":
				if p.normal.x > 0.55 and p.normal.y > 0.2 and _hold <= 0.0:
					_hold = 0.35
			elif c.kind != "mover" and p.normal.y > 0.7 and _hold <= 0.0 and _lift_away(p):
				i.x = -0.4 if p.gs > 0.5 else 0.0      # stand at the edge until the lift comes near
				i.dash = false
				return i
			elif p.normal.y > 0.7 and _hold <= 0.0 and p.gs > 3.0:
				var ahead := p.pos + Vector2(0.6 + p.gs * 0.06, 0.0)
				if w.terrain.floor_below(ahead + Vector2(0, 0.4), 5.0, 9.0 if p.gs > 11.0 else 0.3) == -INF:
					_hold = 0.4
				elif c.kind == "platform" and w.terrain.floor_below(p.pos + Vector2(0.8, 0), 1.5) == -INF:
					for s in w.terrain.chains:      # another step just above
						if s.kind == "platform" and s.pts[0].x > p.pos.x - 1.0 and s.pts[0].x < p.pos.x + 4.0 and s.pts[0].y - p.pos.y > 0.4 and s.pts[0].y - p.pos.y < 2.8:
							_hold = 0.42
			if w.terrain.chains[p.chain].kind != "rail":
				for h in w.hazards:
					var gap: Vector2 = h.pos - p.pos
					if gap.x > 0.0 and gap.x < 1.4 + p.gs * 0.16 and gap.y < 2.4 and gap.y > -1.2:
						if h.secs > 0.0:
							i.x = 0.0 if gap.x > 1.6 else -1.0      # wait for it to clear
							i.dash = false
							return i
						if _hold <= 0.0: _hold = 0.3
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
			if p.vel.y < 3.0 and p.up.y > 0.99 and not p.gliding and not w.creatures.is_empty() and w.find_anchor(p.pos) < 0:
				if not _lands(p, 0.0):      # would miss: brake just enough to come down on something
					for t: float in [0.08, 0.16, 0.26, 0.4, 0.6]:
						if _lands(p, t):
							i.x = -1.0
							i.dash = false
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

## Light the stones in order, going by way of whatever stands beneath each one.
func _unlock(p: PlayerSim, i: PlayerInput, l: Dictionary) -> PlayerInput:
	var w := p.world
	var to: Vector2 = l.stones.filter(func(s: Dictionary) -> bool: return not s.lit)[0].pos
	i.dash = false
	if p.mode != PlayerSim.GROUND and _step.x < INF:
		to = _step      # in the air he keeps to what he jumped for
	elif to.y - p.pos.y > 3.4:      # too high from here: find the next step up
		var best := INF
		for c in w.terrain.chains:
			if not c.kind in ["platform", "mover"] or c.pts[0].x < l.x0 or c.pts[1].x > l.x: continue
			var mid := (c.pts[0] + c.pts[1]) * 0.5
			var up := mid.y + 0.45 - p.pos.y
			if up < 0.6 and not (c.kind == "mover" and p.mode == PlayerSim.GROUND and w.terrain.chains[p.chain] == c): continue
			if up > 3.2 and c.kind != "mover": continue
			var far := absf(mid.x - to.x) + absf(mid.x - p.pos.x) * 0.2 + (0.0 if c.kind == "platform" else 1.0)
			if far < best:
				best = far
				to = Vector2(clampf(p.pos.x, c.pts[0].x + 0.7, c.pts[1].x - 0.7), mid.y + 0.45)
				if c.kind == "mover": to = mid + Vector2(0, 0.45)
	_step = to
	var gap := to - p.pos
	for h in w.hazards:      # let a rising thorn go by
		var d: float = h.pos.x - p.pos.x
		if h.secs > 0.0 and d * gap.x > 0.0 and absf(d) < 2.4 and absf(gap.x) > absf(d) - 0.5 and h.pos.y - p.pos.y > -2.6 and h.pos.y - p.pos.y < 1.75 and p.mode == PlayerSim.GROUND:
			i.x = -signf(d) if absf(d) < 1.6 else 0.0
			return i
	i.x = clampf(gap.x * 0.8 - p.vel.x * 0.08, -1.0, 1.0)
	var brink := gap.y > -1.0 and absf(gap.x) > 1.0 and w.terrain.floor_below(p.pos + Vector2(signf(gap.x) * 0.8, 0), 1.2) == -INF
	if p.mode == PlayerSim.GROUND and (brink or gap.y > 0.8 and absf(gap.x) < 4.5) and _hold <= 0.0 and not p._was.jump:
		_hold = 0.42
	i.jump = _hold > 0.0
	return i

## Dodge the drop, jump the waves, then land on it while it lies open.
func _fight(p: PlayerSim, i: PlayerInput) -> PlayerInput:
	var b := p.world.boss
	var gap: float = b.pos.x - p.pos.x
	i.dash = false
	i.jump = _hold > 0.0
	i.x = 0.0
	if b.state == "open" and b.t > 0.15:
		i.x = signf(gap) if absf(gap) > 0.5 else 0.0
		if p.mode == PlayerSim.GROUND and absf(gap) <= 2.9 and _hold <= 0.0: i.x = -signf(gap + 0.01)      # too close: back off for a run-up
		if p.mode == PlayerSim.GROUND and absf(gap) < 4.5 and absf(gap) > 2.9 and _hold <= 0.0 and not p._was.jump:
			_hold = 0.46
	elif b.state != "hit":
		var mid: float = (b.x0 + b.x1) * 0.5
		if b.state == "hover":
			_way = 0.0
		if b.state == "hover":      # wait in the middle, where there is room both ways
			i.x = clampf((mid - p.pos.x) * 0.5, -1.0, 1.0) if absf(mid - p.pos.x) > 1.0 else 0.0
		elif absf(gap) < 5.0:
			if _way == 0.0:
				_way = (-signf(gap) if absf(gap) > 1.0 else 1.0)
				if p.pos.x + _way * 7.0 < b.x0 or p.pos.x + _way * 7.0 > b.x1: _way = -_way
			i.x = _way
			i.dash = p.gs * i.x > 5.0
	for v in p.world.waves:
		var d: float = (p.pos.x - v.pos.x) * v.dir
		if d > 0.0 and d < 3.2 and p.mode == PlayerSim.GROUND and _hold <= 0.0 and not p._was.jump:
			_hold = 0.3
	if b.state == "inhale":      # lean out against it
		i.x = -signf(gap) if absf(gap) > 0.3 else 1.0
	for r in p.world.roots:      # off the glowing places, and over whatever is up
		if r.t < 0.35 and absf(r.x - p.pos.x) < 1.5 and b.state != "open": i.x = signf(p.pos.x - r.x + 0.01)
	for q in p.world.bolts:
		if absf(q.pos.x - p.pos.x) < 1.6 and q.vel.y < 0.0 and q.pos.y > p.pos.y: i.x = signf(p.pos.x - q.pos.x + 0.01)
	i.jump = _hold > 0.0
	return i

## At the edge of a drop whose sideways lift is still too far off to jump to.
func _lift_away(p: PlayerSim) -> bool:
	var w := p.world
	if p.deaths % 2 == 0 or w.terrain.floor_below(p.pos + Vector2(2.4, 0.4), 5.0) > -INF:      # only once caught out
		return false
	for m in w.movers:
		if absf(m.a.x - m.b.x) < 1.0 and w.terrain.chains[p.chain].kind == "ground" and m.a.x > p.pos.x and m.a.x - p.pos.x < 7.0:      # a lift going up: wait until it is down
			var c := w.terrain.chains[m.chain]
			return c.pts[0].y > p.pos.y + 0.6 or c.vel.y > 0.5
		if absf(m.a.x - m.b.x) < 1.0 or p.pos.x > minf(m.a.x, m.b.x) or minf(m.a.x, m.b.x) - p.pos.x > 9.0:
			continue
		var k: float = 0.5 - 0.5 * cos((w.time + 0.55) * TAU / m.secs)
		return absf(lerpf(m.a.x, m.b.x, k) - p.pos.x - 5.0) > 1.6
	return false

## Would braking for this long, then carrying on, bring him down on solid ground?
func _lands(p: PlayerSim, brake: float) -> bool:
	var at := p.pos
	var v := p.vel
	const H := 0.04
	for n in 32:
		if n * H < brake:
			v.x = move_toward(v.x, -8.0, PlayerSim.AIR_ACCEL * H)
		v.y = maxf(v.y - (48.0 if v.y < 0.0 else 38.0) * H, -32.0)
		at += v * H
		if v.y < 0.0:
			var f := p.world.terrain.floor_below(at, 0.45, -v.y * H)
			if f > -INF and p.world.terrain.floor_below(at - Vector2(0.35, 0), 0.6, -v.y * H) > -INF:
				return true
		if at.y < p.world.kill_y:
			return false
	return false
