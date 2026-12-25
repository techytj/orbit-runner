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
