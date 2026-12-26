class_name Devices
extends RefCounted
## The things that make one level unlike another: switches and doors, platforms with a will of their
## own, stampers, turning lances, caps, air, floods, a sleeping eye, an echo, rooms that wrap round.
## Whatever can be is worked out from the clock alone, so it is the same every time.

const PRESS_FALL := 0.16
const PRESS_HOLD := 0.55
const PRESS_WARN := 0.55
const POLE := 0.34           # half as wide as a stamper's pole
const LEFT := 1.6            # seconds a raft waits for him before it goes home

# ---------------------------------------------------------------- the world's side

static func step(w: WorldSim, dt: float) -> void:
	for s in w.switches:
		if s.left > 0.0:
			s.left = maxf(s.left - dt, 0.0)
			if s.left == 0.0:
				w.dials[s.id] = 0
				w.events.append([&"switch_off", s.pos])
	for g in w.gates:
		var c := w.terrain.chains[g.chain]
		var on: bool = int(w.dials.get(g.id, 0)) >= g.need
		if on != g.on:
			g.on = on
			w.events.append([&"gate", g.pos])
		c.solid = on == g.span
	for n in w.nears:
		var close: bool = w.watch_at.distance_to(n.mid) < n.r + (1.5 if n.on else 0.0)
		if close != n.on:
			n.on = close
			w.terrain.chains[n.chain].solid = close
			if close: w.events.append([&"near", n.mid])
	for z in w.zones:
		if z.has("when"): z.off = int(w.dials.get(z.when[0], 0)) != z.when[1]
		if z.has("tank"):
			var levels: Array = z.tank.levels
			var r: Rect2 = z.rect
			r.size.y = move_toward(r.size.y, levels[clampi(int(w.dials.get(z.tank.id, 0)), 0, levels.size() - 1)], z.tank.rate * dt)
			z.rect = r
	if not w.swell.is_empty():
		w.pull = lerpf(w.swell.low, w.swell.high, 0.5 - 0.5 * cos(w.time * TAU / w.swell.secs))
	if not w.flood.is_empty() and w.flood.on:
		w.flood.y = minf(w.flood.y + w.flood.speed * dt, w.flood.to)
	for l in w.lamps:
		if l.has("pts") and w.watch_at.distance_to(l.pos) < l.r + 0.5:      # it waits for him
			l.s = minf(l.s + l.speed * dt, l.len)
			l.pos = along(l.pts, l.s)
	for c in w.caps: c.t = maxf(c.t - dt * 2.5, 0.0)
	movers(w, dt)

static func along(pts: Array, s: float) -> Vector2:
	for i in pts.size() - 1:
		var d: float = (pts[i] as Vector2).distance_to(pts[i + 1])
		if s <= d: return (pts[i] as Vector2).lerp(pts[i + 1], s / maxf(d, 0.001))
		s -= d
	return pts[-1]

static func length(pts: Array) -> float:
	var n := 0.0
	for i in pts.size() - 1: n += (pts[i] as Vector2).distance_to(pts[i + 1])
	return n

## Where a platform is now.
static func spot(w: WorldSim, m: Dictionary) -> Vector2:
	match m.get("kind", ""):
		"round": return m.a + Vector2.from_angle(TAU * (w.time / m.secs + m.lag)) * m.r
		"track": return along(m.pts, m.s)
		"scale": return m.a + Vector2(0, m.off)
		"dial": return (m.a as Vector2).lerp(m.b, smoothstep(0.0, 1.0, m.k))
	return (m.a as Vector2).lerp(m.b, 0.5 - 0.5 * cos((w.time + m.get("lag", 0.0)) * TAU / m.secs))

static func movers(w: WorldSim, dt: float) -> void:
	for m in w.movers:
		match m.get("kind", ""):
			"track":
				if m.ridden: m.on = true
				var away := w.watch_at.distance_to(along(m.pts, m.s))
				m.left = 0.0 if m.ridden or away < 9.0 else m.get("left", 0.0) + dt
				if m.on and m.left > LEFT: m.on = false      # he fell off, or went on without it: it goes back for him
				if m.on and m.s < m.len: m.s = minf(m.s + m.speed * dt, m.len)
				elif not m.on and m.s > 0.0: m.s = maxf(m.s - maxf(m.speed * 4.0, m.len / 3.0) * dt, 0.0)
			"scale":
				var other: Dictionary = w.movers[m.other]
				var load := (1.0 if m.ridden else 0.0) - (1.0 if other.ridden else 0.0)
				m.off = move_toward(m.off, -m.most * load, (3.4 if load != 0.0 else 1.1) * dt)
			"dial":
				m.k = move_toward(m.k, 1.0 if int(w.dials.get(m.id, 0)) >= m.need else 0.0, dt / m.secs)
	place(w, dt)
	for m in w.movers: m.ridden = false

## While time is held back, whatever carries him carries him that much slower.
static func ease(w: WorldSim, rate: float) -> void:
	for m in w.movers: w.terrain.chains[m.chain].vel *= rate
	for o in w.orbiters: w.terrain.chains[w.planets[o.planet].chain].vel *= rate

static func place(w: WorldSim, dt: float) -> void:
	for m in w.movers:
		var c := w.terrain.chains[m.chain]
		var at := spot(w, m)
		c.vel = (at - Vector2(c.pts[0].x + m.half, c.pts[0].y)) / dt
		c.pts[0] = at - Vector2(m.half, 0)
		c.pts[1] = at + Vector2(m.half, 0)
	for o in w.orbiters:
		var pl := w.planets[o.planet]
		var at: Vector2 = o.a + Vector2(cos(TAU * (w.time / o.secs + o.lag)) * o.r.x, sin(TAU * (w.time / o.secs + o.lag)) * o.r.y)
		var c := w.terrain.chains[pl.chain]
		c.vel = (at - pl.pos) / dt
		for i in c.pts.size(): c.pts[i] = o.base[i] + at
		pl.pos = at

## A life was lost. What was opened for good stays open; what was running stops.
static func reset(w: WorldSim) -> void:
	for s in w.switches:
		if s.kind == "timer": s.left = 0.0; w.dials[s.id] = 0
		elif s.kind == "bell" and int(w.dials.get(s.id, 0)) < s.of: w.dials[s.id] = 0
	for m in w.movers:
		m.ridden = false
		match m.get("kind", ""):
			"track": m.on = false; m.s = 0.0; m.left = 0.0
			"scale": m.off = 0.0
	for l in w.lamps:
		if l.has("pts"):      # it comes back to the last place he was safe
			l.s = 0.0
			var best := INF
			var s := 0.0
			while s < l.len:
				var d: float = along(l.pts, s).distance_to(w.back_at)
				if d < best: best = d; l.s = s
				s += 1.0
			l.pos = along(l.pts, l.s)
	if not w.flood.is_empty():
		w.flood.on = false
		w.flood.y = maxf(w.flood.y0, w.back_at.y - w.flood.behind)

## How far down a stamper is, 0 to its full drop, and whether it is about to fall.
static func press(w: WorldSim, q: Dictionary) -> Vector2:
	var t := fposmod(w.time - q.lag, q.secs)
	var wait: float = q.secs * 0.45
	if t < wait: return Vector2(0, clampf((t - wait + PRESS_WARN) / PRESS_WARN, 0.0, 1.0))
	t -= wait
	if t < PRESS_FALL: return Vector2(q.drop * pow(t / PRESS_FALL, 2.0), 1.0)
	t -= PRESS_FALL
	if t < PRESS_HOLD: return Vector2(q.drop, 1.0)
	t -= PRESS_HOLD
	return Vector2(q.drop * (1.0 - smoothstep(0.0, 1.0, t / (q.secs - wait - PRESS_FALL - PRESS_HOLD))), 0.0)

## A stamper is solid. Only its face coming down on him does any harm; its sides just stop him. True if he was squashed.
static func _pressed(p: PlayerSim, q: Dictionary, dt: float) -> bool:
	var w := p.world
	const R := PlayerSim.R
	var box := press_box(w, q)
	var side := signf(p.pos.x - q.pos.x + 0.001)
	if p.pos.y > box.end.y + R and p.pos.y < float(q.get("top", box.end.y)) and absf(p.pos.x - q.pos.x) < POLE + R:      # the pole
		_shove(p, q.pos.x + side * (POLE + R), side)
		return false
	if not box.grow(R).has_point(p.pos): return false
	var t: float = fposmod(w.time - q.lag, q.secs) - q.secs * 0.45
	var falling: bool = t > 0.0 and t < PRESS_FALL + dt * 2.0
	var was: float = q.pos.y - (q.drop * pow(clampf((t - dt * 2.0) / PRESS_FALL, 0.0, 1.0), 2.0) if falling else press(w, q).x)      # where its face was a moment ago
	if p.pos.y < was + 0.1 and absf(p.pos.x - q.pos.x) < q.w * 0.5:
		if falling and p.hurt_t <= 0.0:
			p._hurt(side)
			return true
		if not falling:      # he has jumped up against it
			if p.mode != PlayerSim.GROUND:
				p.pos.y = minf(p.pos.y, box.position.y - R)
				p.vel.y = minf(p.vel.y, 0.0)
			return false
	elif p.pos.y > box.end.y and p.mode != PlayerSim.GROUND and not p.turned:      # on top there is nothing to hold on to
		p.pos.y = box.end.y + R
		p.vel = Vector2(side * maxf(absf(p.vel.x), 6.0), maxf(p.vel.y, 0.0))
		return false
	_shove(p, q.pos.x + side * (q.w * 0.5 + R), side)
	return false

## Put him beside something solid, and take away what speed he had into it.
static func _shove(p: PlayerSim, x: float, side: float) -> void:
	if p.mode == PlayerSim.GROUND:
		var c := p.world.terrain.chains[p.chain]
		var along_x := c.tangent(c.seg_at(p.u)).x
		if absf(along_x) > 0.2: p.u += (x - p.pos.x) / along_x
		if p.gs * p.right().x * side < 0.0: p.gs = 0.0
	elif p.vel.x * side < 0.0: p.vel.x = 0.0
	p.pos.x = x

static func press_box(w: WorldSim, q: Dictionary) -> Rect2:
	return Rect2(q.pos.x - q.w * 0.5, q.pos.y - press(w, q).x, q.w, q.h)

## A lance reaches until it meets something it can't pass.
static func reach(w: WorldSim, q: Dictionary, arm: int) -> Array:
	var ang: float = q.ang + w.time * q.spin + TAU * arm / q.arms
	var d := Vector2.from_angle(ang)
	var far: float = q.len
	for r: Rect2 in w.covers:
		var hit := _ray(q.pos, d, r)
		if hit > 0.0: far = minf(far, hit)
	return [d, far]

static func lance_on(w: WorldSim, q: Dictionary) -> bool:
	return q.secs <= 0.0 or fposmod(w.time - q.lag, q.secs) < q.on

static func _ray(o: Vector2, d: Vector2, r: Rect2) -> float:
	var near := -INF
	var far := INF
	for k in 2:
		if absf(d[k]) < 1e-6:
			if o[k] < r.position[k] or o[k] > r.end[k]: return -1.0
			continue
		var a := (r.position[k] - o[k]) / d[k]
		var b := (r.end[k] - o[k]) / d[k]
		near = maxf(near, minf(a, b)); far = minf(far, maxf(a, b))
	return near if near <= far and near > 0.0 else -1.0

## The sleeper: 0 fast asleep, up to 1 as it stirs, 2 awake and looking.
static func eye(w: WorldSim) -> float:
	var t := fposmod(w.time, w.eye.secs)
	if t < w.eye.shut - 0.9: return 0.0
	if t < w.eye.shut: return (t - w.eye.shut + 0.9) / 0.9
	return 2.0

# ---------------------------------------------------------------- the player's side

static func touch(p: PlayerSim, inp: PlayerInput, dt: float) -> void:
	var w := p.world
	if p.lead == null: w.watch_at = p.pos
	for s in w.switches: _switch(p, s)
	for c in w.caps:
		if p.vel.y <= 0.5 and p.mode in [PlayerSim.AIR, PlayerSim.POUND, PlayerSim.GROUND] and absf(p.pos.x - c.pos.x) < c.w * 0.5 + 0.2 and p.pos.y > c.pos.y - 0.4 and p.pos.y < c.pos.y + 0.62:
			var up: float = c.power * (1.22 if inp.jump else 1.0)
			p._leave(Vector2(p.vel.x + c.lean, up))
			p._no_attach = 0.08
			p.gliding = false
			p.jump_count = 0
			c.t = 1.0
			p.events.append(&"cap")
	if w.air > 0.0:
		var fresh := not p.wet
		for v in w.vents:
			if p.pos.distance_squared_to(v.pos) < v.r * v.r: fresh = true
		var was := p.air
		p.air = minf(p.air + dt * w.air * 1.4, w.air) if fresh else p.air - dt
		if fresh and was < w.air * 0.6 and p.wet and p.air >= w.air * 0.6: p.events.append(&"breath")
		if p.air <= 0.0:
			p.air = w.air
			p.die(&"drown")
			return
	if not w.flood.is_empty():
		if not w.flood.on and p.pos.y > w.flood.wake: w.flood.on = true; w.events.append([&"flood", p.pos])
		if p.pos.y < w.flood.y + 0.1 and p.pos.x > w.flood.x0 and p.pos.x < w.flood.x1: p.die(&"burn"); return
	if w.dark:
		var safe := false
		for l in w.lamps:
			if p.pos.distance_to(l.pos) < l.r: safe = true
		p.gloom = maxf(p.gloom - dt * 2.5, 0.0) if safe else p.gloom + dt
		if p.gloom > w.nerve:
			p.gloom = 0.0
			p._hurt(-p.facing)
			return
	if not w.eye.is_empty() and p.pos.x > w.eye.x0 and p.pos.x < w.eye.x1:
		var hidden := not w.zone(p.pos, "shade").is_empty()
		var stirring := eye(w) >= 2.0 and not hidden and (absf(p.vel.x) > 1.2 or absf(p.vel.y) > 3.0)
		p.seen_t = p.seen_t + dt if stirring else maxf(p.seen_t - dt * 2.0, 0.0)
		if p.seen_t > 0.22:
			p.seen_t = 0.0
			w.events.append([&"glare", p.pos])
			p._hurt(-p.facing)
			return
	if not w.echo.is_empty(): _echo(p)
	if not w.boss.is_empty() and w.boss.state == "inhale" and w.boss.t > 0.35:
		var pull := signf(w.boss.pos.x - p.pos.x) * 21.0 * dt * smoothstep(0.35, 1.0, w.boss.t)
		if p.mode == PlayerSim.GROUND: p.gs += pull * 0.8
		else: p.vel.x += pull
	if not w.wrap.is_empty() and int(w.dials.get(w.wrap.id, 0)) < w.wrap.need:
		var r: Rect2 = w.wrap.rect
		if r.grow(3.0).has_point(p.pos):
			var from := p.pos
			if p.pos.x > r.end.x: p.pos.x -= r.size.x
			elif p.pos.x < r.position.x: p.pos.x += r.size.x
			if p.pos.y < r.position.y: p.pos.y += r.size.y
			elif p.pos.y > r.end.y: p.pos.y -= r.size.y
			if from != p.pos:
				if p.mode == PlayerSim.GROUND: p._leave(p.vel)
				p.events.append(&"wrapped")
	if w.chase.has("lead") and w.watch > w.chase.from and w.chase.x < w.chase.to and p.pos.x > w.chase.x + w.chase.lead and p.vel.x > w.chase.speed:
		p.pos.x = minf(p.pos.x, w.chase.x + w.chase.lead + 0.5)      # the light ahead gives way only at its own pace
		p.vel.x = w.chase.speed
		if p.mode == PlayerSim.GROUND: p.gs = w.chase.speed
	for q in w.presses:
		if _pressed(p, q, dt): return
	for q in w.lances:
		if p.pos.distance_to(q.pos) > q.len + 1.0 or not lance_on(w, q): continue
		for a in int(q.arms):
			var got := reach(w, q, a)
			var on: float = clampf((p.pos - q.pos).dot(got[0]), q.r0, maxf(got[1], q.r0))
			if p.pos.distance_to(q.pos + got[0] * on) < 0.18 + PlayerSim.R * 0.6 and got[1] > q.r0:
				p._hurt(signf(p.pos.x - q.pos.x))
				return

static func _switch(p: PlayerSim, s: Dictionary) -> void:
	var near := p.pos.distance_squared_to(s.pos) < 1.5
	if not near:
		s.near = false
		return
	use(p, s)

static func use(p: PlayerSim, s: Dictionary) -> void:
	var w := p.world
	if s.near and s.kind != "timer": return
	var fresh: bool = not s.near
	s.near = true
	match s.kind:
		"key":
			if s.on: return
			s.on = true
			w.dials[s.id] = int(w.dials.get(s.id, 0)) + 1
			p.events.append(&"key")
		"timer":
			if s.left <= 0.0 or fresh: p.events.append(&"switch")
			s.left = s.hold
			w.dials[s.id] = 1
		"lever":
			w.dials[s.id] = posmod(int(w.dials.get(s.id, 0)) + 1, s.of) if s.to < 0 else s.to
			p.events.append(&"lever")
		"bell":      # each has its place in the tune
			var at := int(w.dials.get(s.id, 0))
			if at >= s.of: return
			w.dials[s.id] = at + 1 if s.n == at else (1 if s.n == 0 else 0)
			s.rung = w.time
			w.events.append([StringName("bell%d" % s.n), s.pos])
			if int(w.dials[s.id]) == s.of: p.events.append(&"key")
			elif s.n != at: p.events.append(&"wrong")

## The echo walks where he walked, a little while ago.
static func _echo(p: PlayerSim) -> void:
	var w := p.world
	var e := w.echo
	if p.lead != null: return
	if p.pos.x < e.x0 or p.pos.x > e.x1:
		if not e.trail.is_empty(): e.trail = PackedVector2Array()
		return
	var t: PackedVector2Array = e.trail
	t.append(p.pos)
	var n := int(e.delay * 120.0)
	if t.size() > n: t = t.slice(t.size() - n)
	e.trail = t
	if t.size() == n and p.pos.distance_squared_to(t[0]) < 0.62: p._hurt(p.facing)
