class_name Bounds
extends RefCounted
## Closes a level off. Doors, gates, veils and outer walls go on upwards out of sight, and there is a height
## over every part of the course where the air simply carries him no further. See tools/bounds.gd.

const COLUMN := 4.0
const REACH := 5            # columns to each side that count towards the sky over a place
const ROOM := 13.0          # clear air over the highest thing there
const TALL := 30.0          # a wall this high is an edge of the level

static func close(w: WorldSim) -> void:
	_walls(w)
	_sky(w)
	for q in low(w):
		if q.gap < STEP and not q.chain in w.steps: w.steps.append(q.chain)

const STEP := 0.72          # a ledge no higher than this he simply steps up on
const HEAD := 1.75          # and one lower than this he would walk through the middle of

## Thin platforms hanging close over solid ground: {chain, gap, at}.
static func low(w: WorldSim) -> Array[Dictionary]:
	var floors := []
	for c in w.terrain.chains:
		if c.one_way or c.kind in ["bar", "mover", "gate", "veil", "door", "burrow", "crack", "planet"]: continue
		for i in c.seg_count():
			if c.pts[i + 1].x > c.pts[i].x + 0.01: floors.append([c.pts[i], c.pts[i + 1]])
	var out: Array[Dictionary] = []
	var look := func(p: Vector2, half: float, chain: int) -> bool:
		for x: float in [-0.7, 0.0, 0.7]:
			var q := p + Vector2(half * x, 0)
			var gap := INF      # to the nearest ground under it
			for f: Array in floors:
				if q.x < f[0].x or q.x > f[1].x: continue
				var d: float = q.y - lerpf(f[0].y, f[1].y, (q.x - f[0].x) / (f[1].x - f[0].x))
				if d > -0.05: gap = minf(gap, d)
			if gap > 0.12 and gap < HEAD:
				out.append({chain = chain, gap = gap, at = q})
				return true
		return false
	for i in w.terrain.chains.size():
		var c := w.terrain.chains[i]
		if c.one_way and c.pts.size() >= 2 and not i in w.terrain.movers and c.kind != "rail":
			look.call((c.pts[0] + c.pts[-1]) * 0.5, c.pts[0].distance_to(c.pts[-1]) * 0.5, i)
	var was := w.time
	for m in w.movers:
		if m.get("kind", "") == "track": look.call(m.pts[0], m.half, m.chain)
		elif m.has("a"):
			for q in 24:
				w.time = m.get("secs", 1.0) * q / 24.0
				if look.call(Devices.spot(w, m), m.half, m.chain): break
	w.time = was
	return out

## An unseen wall over everything meant to stop him, up to the next ceiling.
static func _walls(w: WorldSim) -> void:
	for i in w.terrain.chains.size():
		var c := w.terrain.chains[i]
		if not c.closed or c.pts.size() < 4 or not c.kind in ["veil", "gate", "door", "block"] or c.block >= 0: continue
		var box := Rect2(c.pts[0], Vector2.ZERO)
		for p in c.pts: box = box.expand(p)
		if c.kind == "block" and box.size.y < TALL or box.size.y < box.size.x: continue
		var top := box.end.y
		if c.kind == "block" and _stands(w, box, -1.0) and _stands(w, box, 1.0): continue      # the way goes over it
		var shut := false       # something solid rests on it, or the road goes over it
		for o in w.terrain.chains:
			if o == c or o.one_way or o.kind == "bar" or o.kind == "planet": continue
			for k in o.seg_count():
				var a := o.pts[k]; var b := o.pts[k + 1]
				if minf(a.x, b.x) > box.end.x - 0.1 or maxf(a.x, b.x) < box.position.x + 0.1: continue
				if maxf(a.y, b.y) >= top - 2.0 and (minf(a.y, b.y) <= top + 2.5 or c.kind == "block"): shut = true      # a wall with anything over it is not an edge: there is a way out between
			if shut: break
		if shut: continue
		var bar := Terrain.Chain.new()
		bar.closed = true
		bar.kind = "bar"
		for q: Vector2 in [Vector2(box.position.x, top + 400), Vector2(box.end.x, top + 400), Vector2(box.end.x, top - 0.5), Vector2(box.position.x, top - 0.5)]:
			bar.pts.append(q); bar.z.append(0.0); bar.half.append(1.0)
		bar.solid = c.solid
		w.bars.append({chain = w.terrain.add(bar), of = i})

## Is there somewhere to stand just below the top of a wall, on this side of it?
static func _stands(w: WorldSim, box: Rect2, side: float) -> bool:
	var x := box.position.x if side < 0.0 else box.end.x
	for c in w.terrain.chains:
		if c.kind in ["bar", "veil", "gate", "door", "rail"]: continue
		for i in c.seg_count():
			var a := c.pts[i]; var b := c.pts[i + 1]
			if b.x < a.x + 0.5 or a.y < box.end.y - 12.0 or a.y > box.end.y - 0.5: continue
			if side < 0.0 and b.x > x - 6.0 and b.x < x + 0.6 or side > 0.0 and a.x < x + 6.0 and a.x > x - 0.6: return true
	return false

static func _sky(w: WorldSim) -> void:
	var top := {}
	var put := func(p: Vector2, over := 0.0) -> void:
		var k := floori(p.x / COLUMN)
		top[k] = maxf(top.get(k, -INF), p.y + over)
	for c in w.terrain.chains:
		if c.kind in ["bar", "veil", "gate", "door"]: continue
		var low := INF; var high := -INF
		for p in c.pts: low = minf(low, p.y); high = maxf(high, p.y)
		if c.kind == "block" and high - low >= 14.0 and c.closed: continue      # a wall is no place to stand
		for k in c.seg_count():
			var n := maxi(ceili(absf(c.pts[k + 1].x - c.pts[k].x) / COLUMN), 1)
			for j in n + 1: put.call(c.pts[k].lerp(c.pts[k + 1], float(j) / n))
	for l: Array in [w.medals, w.dust, w.checkpoints, w.targets, w.ropes, w.switches]:
		for q in l: put.call(q.pos)
	for q in w.anchors: put.call(q.pos, 4.0)
	for q in w.springs: put.call(q.pos + Vector2(q.vel.x * 0.4, 0), pow(maxf(q.vel.y, 0.0), 2) / 76.0 - 8.0)
	for q in w.caps: put.call(q.pos + Vector2(q.lean * 0.5, 0), pow(q.power * 1.22, 2) / 76.0 - 8.0)
	for m in w.movers:
		for k in 24:
			if m.get("kind", "") == "track": put.call(Devices.along(m.pts, m.len * k / 23.0))
			elif m.get("kind", "") == "round": put.call(m.a + Vector2.from_angle(TAU * k / 24.0) * m.r)
			else: put.call((m.a as Vector2).lerp(m.b, k / 23.0), m.get("most", 0.0))
	for o in w.orbiters:
		for k in 24: put.call(o.a + Vector2(cos(TAU * k / 24.0) * o.r.x, sin(TAU * k / 24.0) * o.r.y), w.planets[o.planet].r + 3.0)
	for z in w.zones:
		if not z.kind in ["wind", "water"]: continue
		var r: Rect2 = z.rect
		var n := maxi(ceili(r.size.x / COLUMN), 1)
		for k in n + 1: put.call(Vector2(r.position.x + r.size.x * k / n, r.end.y))
	for q in w.warps: put.call(q.to)
	put.call(Vector2(w.goal_x, w.goal_y) if w.goal_x < INF else w.start)
	if top.is_empty(): return
	var a: int = top.keys().min(); var b: int = top.keys().max()
	w.sky_from = a
	for k in range(a, b + 1):
		var best := -INF
		for j in range(-REACH, REACH + 1): best = maxf(best, top.get(k + j, -INF))
		w.sky.append(best + ROOM)
	for k in range(1, w.sky.size()):      # nowhere is a hole without a lid
		if w.sky[k] == -INF: w.sky[k] = w.sky[k - 1]

## How high he can go here.
static func over(w: WorldSim, x: float) -> float:
	if w.sky.is_empty(): return INF
	var f := x / COLUMN - 0.5 - w.sky_from
	var k := clampi(floori(f), 0, w.sky.size() - 1)
	return lerpf(w.sky[k], w.sky[mini(k + 1, w.sky.size() - 1)], clampf(f - k, 0.0, 1.0))
