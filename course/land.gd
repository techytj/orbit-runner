class_name Land
extends RefCounted
## Sculpts land around the flat running lane. The lane itself keeps the exact height the game
## logic uses; everything beside it is shaped by noise.

const ROWS: Array[float] = [-20.0, -16.0, -13.0, -10.5, -8.5, -7.0, -5.6, -4.4, -3.4, -2.5, -1.7, -0.8, 0.0, 0.8, 1.6, 2.1, 2.45, 2.7]
const DROPS: Array[float] = [0.25, 0.55, 1.0, 1.5, 2.1, 2.8, 3.6, 4.5, 5.6, 7.0, 8.6, 10.5, 13.0, 16.0]
static var _n: FastNoiseLite

static func noise(x: float, y: float, z: float) -> float:
	if _n == null:
		_n = FastNoiseLite.new()
		_n.seed = 7
		_n.frequency = 1.0
		_n.fractal_octaves = 4
	return _n.get_noise_3d(x, y, z)

## How far the land rises above the lane at a distance z to the side (negative is behind).
static func swell(x: float, z: float) -> float:
	var side := smoothstep(1.7, 4.0, absf(z))
	var y := noise(x * 0.16, 0.0, z * 0.16) * 0.55 * side
	var back := smoothstep(3.5, 17.0, -z)
	y += back * (1.3 + noise(x * 0.035, 9.0, z * 0.05) * 5.0)
	if z > 2.0:
		y -= pow((z - 2.0) / 0.7, 2.0) * 0.28
	return y

## The lip of the land wanders in and out, so it never looks cut with a ruler.
static func rim(x: float) -> float:
	return noise(x * 0.33, 80.0, 0.0) * 0.55 + noise(x * 1.3, 81.0, 0.0) * 0.18

static func _front(x: float, y: float, drop: float) -> float:
	var grow := smoothstep(0.0, 1.6, drop)
	var bulge := noise(x * 0.09, y * 0.11, 3.0) * 2.6 + absf(noise(x * 0.30, y * 0.42, 5.0)) * 1.3
	return 2.7 + rim(x) + grow * (bulge - 0.2) - drop * 0.05

static func heights(c: Terrain.Chain) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in c.seg_count():
		if absf(c.tangent(i).y) < 0.8:
			if out.is_empty():
				out.append(c.pts[i])
			out.append(c.pts[i + 1])
	return out

static func height_at(line: PackedVector2Array, x: float) -> float:
	for i in line.size() - 1:
		if x <= line[i + 1].x:
			return lerpf(line[i].y, line[i + 1].y, clampf((x - line[i].x) / maxf(line[i + 1].x - line[i].x, 0.001), 0.0, 1.0))
	return line[line.size() - 1].y

static func _grid(st: SurfaceTool, g: Array, flip: bool) -> void:
	var base: int = st.get_meta("count", 0)
	var w: int = g[0].size()
	for row: PackedVector3Array in g:
		for v in row:
			st.add_vertex(v)
	for i in g.size() - 1:
		for j in w - 1:
			var a := base + i * w + j
			for k: int in ([a, a + w, a + 1, a + 1, a + w, a + w + 1] if flip else [a, a + 1, a + w, a + 1, a + w + 1, a + w]):
				st.add_index(k)
	st.set_meta("count", base + g.size() * w)

static func build(c: Terrain.Chain, path: CoursePath) -> ArrayMesh:
	var line := heights(c)
	var x0 := line[0].x
	var x1 := line[line.size() - 1].x
	var depth := line[0].y - c.base
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	var cols := maxi(ceili((x1 - x0) / 0.5), 2)
	var g := []
	for i in cols + 1:
		var x := lerpf(x0, x1, float(i) / cols)
		var y := height_at(line, x)
		var row := PackedVector3Array()
		for z in ROWS:
			row.append(path.to3(Vector2(x, y + swell(x, z)), z + rim(x) * smoothstep(1.5, 2.7, z)))
		for d in DROPS:
			var dd := d / 16.0 * depth
			row.append(path.to3(Vector2(x, y - 0.28 - dd), _front(x, y - dd, dd)))
		g.append(row)
	_grid(st, g, true)
	# the two ends, seen across gaps
	for e in 2:
		var x := x0 if e == 0 else x1
		var y := height_at(line, x)
		var cap := []
		for k in DROPS.size() + 1:
			var dd := 0.0 if k == 0 else DROPS[k - 1] / 16.0 * depth
			var front := 2.7 + rim(x) if k == 0 else _front(x, y - dd, dd)
			var row := PackedVector3Array()
			for j in ROWS.size():
				var z: float = ROWS[j] if j < ROWS.size() - 1 else front
				z = minf(z, front - (ROWS.size() - 1 - j) * 0.05)
				var top := y + swell(x, ROWS[j])
				var inward := absf(noise(z * 0.35, (y - dd) * 0.4, 20.0 + e)) * 0.8 * smoothstep(0.0, 1.0, dd) * smoothstep(0.0, 1.5, front - z)
				row.append(path.to3(Vector2(x + (inward if e == 0 else -inward), top if k == 0 else y - 0.28 - dd), z))
			cap.append(row)
		_grid(st, cap, e == 1)
	st.generate_normals()
	return st.commit()

## A floating island: mossy top, rock tapering away underneath.
static func island(seed_v: float, r: float, tall: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	var g := []
	for i in 30:
		var ring := PackedVector3Array()
		for j in 49:
			var a := TAU * (j % 48) / 48.0
			var edge := r * (1.0 + noise(cos(a) * 0.9 + seed_v, sin(a) * 0.9, 1.0) * 0.75)
			var v: Vector3
			if i < 11:
				var k := i / 10.0
				v = Vector3(cos(a), 0, sin(a)) * edge * k
				v.y = noise(v.x * 0.10 + seed_v, 2.0, v.z * 0.10) * r * 0.30 * (1.0 - k * 0.6) - pow(k, 8.0) * 0.25
			else:
				var k := (i - 10) / 19.0
				var pull := pow(1.0 - k, 0.75) * (1.0 + noise(cos(a) * 2.2, k * 4.0 + seed_v, sin(a) * 2.2) * 0.55 * smoothstep(0.0, 0.2, k))
				v = Vector3(cos(a), 0, sin(a)) * edge * pull
				v.y = -tall * pow(k, 1.25) - 0.4 + noise(cos(a) * 3.0, k * 6.0, sin(a) * 3.0 + seed_v) * tall * 0.10
			ring.append(v)
		g.append(ring)
	_grid(st, g, true)
	st.generate_normals()
	return st.commit()
