class_name Terrain
extends RefCounted
## Collision for the flat gameplay space: x = distance along the course, y = height.
## A chain is a line of points; the solid side is on its right, so the surface normal
## is on its left (a floor runs left to right, a planet runs clockwise).

const CELL := 4.0

class Chain:
	var pts: PackedVector2Array
	var z: PackedFloat32Array          # sideways shift, so loops don't cross themselves
	var half: PackedFloat32Array       # half width of the track, for drawing
	var cum: PackedFloat32Array        # distance along the chain at each point
	var length := 0.0
	var closed := false
	var one_way := false
	var kind := "ground"
	var solid := true
	var base := INF                    # solid land is drawn down to this height
	var floats := false                # an island: thick in the middle, thin at the ends
	var block := -1                    # index in WorldSim.blocks
	var vel := Vector2.ZERO            # for moving platforms
	var drift := 0.0                   # belts and turning gears: how fast the surface itself runs along
	var loops: Array[Dictionary] = []  # {u0, um, u1, x, r, id}

	func finish() -> void:
		if closed and not pts[0].is_equal_approx(pts[pts.size() - 1]):
			pts.append(pts[0]); z.append(z[0]); half.append(half[0])
		cum.resize(pts.size())
		cum[0] = 0.0
		for i in range(1, pts.size()):
			cum[i] = cum[i - 1] + pts[i].distance_to(pts[i - 1])
		length = cum[cum.size() - 1]

	func seg_count() -> int:
		return pts.size() - 1

	func seg_at(u: float) -> int:
		return clampi(cum.bsearch(u, false) - 1, 0, pts.size() - 2)

	func tangent(i: int) -> Vector2:
		return (pts[i + 1] - pts[i]).normalized()

	func point(u: float) -> Vector2:
		var i := seg_at(u)
		return pts[i].lerp(pts[i + 1], clampf((u - cum[i]) / maxf(cum[i + 1] - cum[i], 1e-6), 0.0, 1.0))

	func z_at(u: float) -> float:
		var i := seg_at(u)
		return lerpf(z[i], z[i + 1], clampf((u - cum[i]) / maxf(cum[i + 1] - cum[i], 1e-6), 0.0, 1.0))

var chains: Array[Chain] = []
var loops: Array[Dictionary] = []
var movers: Array[int] = []
var _grid := {}   # column -> PackedInt32Array of chain, segment, chain, segment...

func add(c: Chain, moves := false) -> int:
	c.finish()
	var id := chains.size()
	chains.append(c)
	if moves:
		movers.append(id)
		return id
	for l in c.loops:
		l.id = loops.size()
		loops.append(l)
	for i in c.seg_count():
		var a := c.pts[i].x
		var b := c.pts[i + 1].x
		for col in range(floori(minf(a, b) / CELL), floori(maxf(a, b) / CELL) + 1):
			if not _grid.has(col):
				_grid[col] = PackedInt32Array()
			_grid[col].append(id)
			_grid[col].append(i)
	return id

## 0 = not part of a loop, 1 = first half, 2 = second half
func loop_half(c: Chain, i: int) -> Array:
	var mid := (c.cum[i] + c.cum[i + 1]) * 0.5
	for l in c.loops:
		if mid > l.u0 and mid < l.u1:
			return [1 if mid < l.um else 2, l.id]
	return [0, -1]

## Surfaces a circle touches from their front side.
func contacts(p: Vector2, r: float, sides: PackedInt32Array, skip_chain := -1) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var seen := {}
	var cells: Array[PackedInt32Array] = []
	for col in range(floori((p.x - r) / CELL), floori((p.x + r) / CELL) + 1):
		if _grid.has(col):
			cells.append(_grid[col])
	for id in movers:
		if chains[id].seg_count() == 1: cells.append(PackedInt32Array([id, 0]))
		elif chains[id].pts[0].distance_to(p) < chains[id].length * 0.32 + r + 1.0:      # a planet on its travels
			for i in chains[id].seg_count(): cells.append(PackedInt32Array([id, i]))
	for cell in cells:
		for k in range(0, cell.size(), 2):
			var ci := cell[k]
			if ci == skip_chain:
				continue
			var i := cell[k + 1]
			var c := chains[ci]
			if not c.solid:
				continue
			var a := c.pts[i]
			var ab := c.pts[i + 1] - a
			var len_sq := ab.length_squared()
			if len_sq < 1e-9:
				continue
			var t := (p - a).dot(ab) / len_sq
			if t < -0.001 or t > 1.001:
				continue
			var n := Vector2(-ab.y, ab.x) / sqrt(len_sq)
			var d := (p - a).dot(n)
			if d >= r or d < (0.1 if c.one_way else -0.25):
				continue
			var key := ci * 100000 + i
			if seen.has(key):
				continue
			seen[key] = true
			if not c.loops.is_empty():
				var h := loop_half(c, i)
				# before a loop its far half is open; after it, its near half is
				if h[0] != 0 and h[0] != sides[h[1]] + 1:
					continue
			out.append({chain = ci, seg = i, n = n, d = d, u = c.cum[i] + clampf(t, 0.0, 1.0) * sqrt(len_sq)})
	return out

## Height of the first floor under a point, or -INF.
func floor_below(p: Vector2, reach: float, above := 0.3) -> float:
	var best := -INF
	var cell: PackedInt32Array = _grid.get(floori(p.x / CELL), PackedInt32Array()).duplicate()
	for id in movers:
		cell.append(id); cell.append(0)
	for k in range(0, cell.size(), 2):
		var c := chains[cell[k]]
		if not c.solid:
			continue
		var a := c.pts[cell[k + 1]]
		var b := c.pts[cell[k + 1] + 1]
		if b.x <= a.x or p.x < a.x or p.x > b.x:
			continue
		var y := lerpf(a.y, b.y, (p.x - a.x) / (b.x - a.x))
		if y <= p.y + above and y >= p.y - reach:
			best = maxf(best, y)
	return best
