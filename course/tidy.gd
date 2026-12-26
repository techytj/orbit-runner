class_name Tidy
extends RefCounted
## Keeps the small stars out of the rock: any that would be cut off by a cliff, a stone or a ledge
## is moved to the nearest open spot, away from thorns and its neighbours.

const ROOM := 0.85      # from a star's middle to the nearest rock, once moved
const CUT := 0.7        # nearer than this and it is moved
const NOT_ROCK: Array[String] = ["mover", "rail", "crumble", "pulse", "gate", "veil", "gear", "iron", "door", "span", "near", "bar"]

## The rock of a level: [outline, its bounds, whether it has an inside]
static func rock(w: WorldSim) -> Array:
	var out := []
	for c in w.terrain.chains:
		if c.kind in NOT_ROCK or c.pts.size() < 2: continue
		var pts := PackedVector2Array(c.pts)
		var whole: bool = c.closed or c.base < INF
		if not whole and c.one_way:      # a ledge is drawn as a slab under its top
			var a := pts[0]; var b := pts[pts.size() - 1]
			pts = PackedVector2Array([a, b, b - Vector2(0, 0.5), a - Vector2(0, 0.5)]); whole = true
		var box := Rect2(pts[0], Vector2.ZERO)
		for q in pts: box = box.expand(q)
		out.append([pts, box.grow(ROOM), whole and c.loops.is_empty()])
	return out

## How far p is from the nearest rock, up to ROOM; below zero is inside it.
static func room(stone: Array, p: Vector2) -> float:
	var best := ROOM
	for r: Array in stone:
		if not r[1].has_point(p): continue
		var pts: PackedVector2Array = r[0]
		var d := INF
		for i in pts.size() if r[2] else pts.size() - 1:
			d = minf(d, p.distance_to(Geometry2D.get_closest_point_to_segment(p, pts[i], pts[(i + 1) % pts.size()])))
		if r[2] and Geometry2D.is_point_in_polygon(p, pts): d = -d
		best = minf(best, d)
	return best

static func _free(w: WorldSim, stone: Array, p: Vector2, me: int) -> bool:
	if room(stone, p) < ROOM: return false
	for h in w.hazards:
		if h.pos.distance_to(p) < 1.6: return false
	for i in w.dust.size():
		if i != me and w.dust[i].pos.distance_squared_to(p) < 0.6: return false
	return true

## Returns how many were moved, and how many had nowhere to go.
static func stars(w: WorldSim) -> Vector2i:
	var stone := rock(w)
	var moved := 0; var stuck := 0
	for i in w.dust.size():
		var p: Vector2 = w.dust[i].pos
		if room(stone, p) >= CUT: continue
		var found := false
		for ring in range(1, 25):
			var n := 8 + ring * 2
			for k in n:
				var q := p + Vector2.from_angle(PI / 2 + TAU * k / n) * ring * 0.25      # upwards first
				if _free(w, stone, q, i):
					w.dust[i].pos = q; found = true; break
			if found: break
		if found: moved += 1
		else: stuck += 1
	return Vector2i(moved, stuck)

## A stamper comes right down on whatever lies under it; one that stopped short would be no danger to anyone.
## Over a gap there is nothing to measure, and the drop the level gives it stands.
static func stampers(w: WorldSim) -> void:
	for q in w.presses:
		var floor := -INF
		for k in 5:
			floor = maxf(floor, w.terrain.floor_below(q.pos + Vector2((k * 0.25 - 0.5) * (q.w - 0.1), 0), 40.0, 0.0))
		if floor > -INF: q.drop = q.pos.y - floor - 0.12
		q.top = q.pos.y + q.h + 15.8      # its pole ends at the first thing over it
		for c in w.terrain.chains:
			if not c.solid or c.vel != Vector2.ZERO: continue
			for i in c.pts.size() - 1:
				var a := c.pts[i]
				var b := c.pts[i + 1]
				if minf(a.x, b.x) > q.pos.x or maxf(a.x, b.x) < q.pos.x or absf(a.x - b.x) < 0.01: continue
				var y := lerpf(a.y, b.y, (q.pos.x - a.x) / (b.x - a.x))
				if y > q.pos.y + q.h - 0.1: q.top = minf(q.top, y)

## Where this level's Moonling is shut in: on firm, level ground on the way through, clear of anything that moves or hurts.
static func captive(w: WorldSim, level: int) -> void:
	if w.trail == null or w.trail.pts.size() < 10: return
	var want := 0.30 + 0.45 * fposmod(level * 0.618, 1.0)
	for room: float in [1.6, 1.2, 0.9]:      # a level with hardly any ground gets the best there is
		var best := INF
		for i in w.trail.pts.size():
			var off := absf(w.trail.cum[i] / w.trail.long - want)
			if off >= best: continue
			var p := w.trail.pts[i]
			var f := w.terrain.floor_below(p, 0.9)
			if f == -INF or not _firm(w, Vector2(p.x, f), room): continue
			best = off
			w.captive = {pos = Vector2(p.x, f + 0.6), free = false, t = 0.0}
		if best < INF: return
	var x := w.goal_x - 5.0      # nothing on the way will do: beside the goal, then
	w.captive = {pos = Vector2(x, w.terrain.floor_below(Vector2(x, w.goal_y + 2.0), 8.0) + 0.6), free = false, t = 0.0}

static func _firm(w: WorldSim, p: Vector2, room: float) -> bool:
	for d: float in [-1.0, -0.5, 0.5, 1.0]:
		if absf(w.terrain.floor_below(p + Vector2(d * room, 0.3), 1.0) - p.y) > 0.15 * (1.0 if room > 1.5 else 3.0): return false
	if not w.boss.is_empty() and p.x > w.boss.x0 - 3.0 and p.x < w.boss.x1 + 3.0: return false
	if p.distance_to(w.start) < room * 8.0 - 6.0 or absf(p.x - w.goal_x) < room * 5.0: return false
	if w.flipped(p + Vector2(0, 0.6), false): return false
	var under := false      # on the ground itself, not on something that swims off
	for c in w.terrain.chains:
		if not c.solid or not c.kind in ["ground", "block", "platform", "slab"]: continue
		for i in c.pts.size() - 1:
			if minf(c.pts[i].x, c.pts[i + 1].x) <= p.x and maxf(c.pts[i].x, c.pts[i + 1].x) >= p.x and absf(c.pts[i].x - c.pts[i + 1].x) > 0.01:
				if absf(lerpf(c.pts[i].y, c.pts[i + 1].y, (p.x - c.pts[i].x) / (c.pts[i + 1].x - c.pts[i].x)) - p.y) < 0.1: under = true
	if not under: return false
	for h in w.hazards:      # nor anywhere a thorn passes
		if h.has("a") and Geometry2D.get_closest_point_to_segment(p + Vector2(0, 0.6), h.a, h.b).distance_to(p + Vector2(0, 0.6)) < 3.0: return false
	for list: Array in [w.hazards, w.checkpoints, w.switches, w.springs, w.medals, w.anchors, w.targets, w.creatures, w.warps, w.caps, w.gates]:
		for q in list:
			if (q.pos as Vector2).distance_to(p) < room * 2.0 + 0.4: return false
	for q in w.presses:
		if absf(q.pos.x - p.x) < 3.4: return false
	for b in w.blocks:
		if (b.rect as Rect2).grow(1.2).has_point(p + Vector2(0, 1.0)): return false
	for l in w.lances:
		if (l.pos as Vector2).distance_to(p) < l.len + 1.0: return false
	for c in w.terrain.chains:
		if c.kind in ["ground", "block", "platform", "slab"]: continue
		for q in c.pts:
			if q.distance_to(p) < room * 2.0: return false
	return true
