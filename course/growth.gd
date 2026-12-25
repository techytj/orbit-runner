class_name Growth
extends RefCounted
## What stands on the land in the later worlds: ice, coral, kelp and machinery. All built here, each a little different.

static var _made := {}

static func _limb(st: SurfaceTool, a: Vector3, b: Vector3, r0: float, r1: float, t0: float, t1: float, sides := 6) -> void:
	var d := (b - a).normalized()
	var u := d.cross(Vector3.FORWARD if absf(d.z) < 0.9 else Vector3.RIGHT).normalized()
	var v := d.cross(u)
	for k in sides:
		var p := u * cos(TAU * k / sides) + v * sin(TAU * k / sides)
		var q := u * cos(TAU * (k + 1) / sides) + v * sin(TAU * (k + 1) / sides)
		for x: Array in [[a + p * r0, p, t0], [a + q * r0, q, t0], [b + q * r1, q, t1], [a + p * r0, p, t0], [b + q * r1, q, t1], [b + p * r1, p, t1]]:
			st.set_color(Color(1, 1, 1, x[2])); st.set_normal(x[1]); st.add_vertex(x[0])

static func _branch(st: SurfaceTool, r: RandomNumberGenerator, at: Vector3, dir: Vector3, size: float, wide: float, t: float, left: int, flat: float) -> void:
	var to := at + dir * size
	var t1 := minf(t + 0.8 / (left + 2.0), 1.0)
	_limb(st, at, to, wide, wide * 0.72, t, t1)
	if left == 0:
		_limb(st, to, to + dir * wide * 0.8, wide * 0.72, 0.0, t1, 1.0)
		return
	for i in r.randi_range(2, 3):
		var d := (dir + Vector3(r.randf_range(-0.9, 0.9), r.randf_range(0.0, 0.5), r.randf_range(-0.9, 0.9) * flat)).normalized()
		_branch(st, r, to, d, size * r.randf_range(0.62, 0.85), wide * 0.72, t1, left - 1, flat)

static func coral(i: int) -> ArrayMesh:
	var key := "coral%d" % i
	if not _made.has(key):
		var r := RandomNumberGenerator.new()
		r.seed = 40 + i
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		match i % 3:
			0: _branch(st, r, Vector3(0, -0.2, 0), Vector3.UP, 0.75, 0.15, 0.0, 4, 1.0)
			1: _branch(st, r, Vector3(0, -0.2, 0), Vector3.UP, 0.62, 0.10, 0.0, 5, 0.12)      # a fan
			2:      # a cluster of pipes
				for k in 9:
					var at := Vector3(r.randf_range(-0.55, 0.55), -0.2, r.randf_range(-0.55, 0.55))
					var d := (Vector3.UP + Vector3(at.x, 0, at.z) * 0.5).normalized()
					var tall := r.randf_range(0.7, 1.9)
					_limb(st, at, at + d * tall, 0.11, 0.19, 0.0, 0.85, 10)
					_limb(st, at + d * tall, at + d * (tall - 0.25), 0.19, 0.10, 0.85, 0.3, 10)
		_made[key] = st.commit()
	return _made[key]

static func kelp(i: int) -> ArrayMesh:
	var key := "kelp%d" % i
	if not _made.has(key):
		var r := RandomNumberGenerator.new()
		r.seed = 90 + i
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for s in 5:
			var foot := Vector3(r.randf_range(-0.4, 0.4), -0.1, r.randf_range(-0.4, 0.4))
			var a := r.randf() * TAU
			var side := Vector3(cos(a), 0, sin(a))
			var tall := r.randf_range(2.6, 5.4)
			var n := 20
			for k in n:
				var P := []
				for j in 2:
					var t := (k + j) / float(n)
					var mid := foot + Vector3(sin(t * 7.0 + a) * 0.16, t * tall, cos(t * 5.0 + a) * 0.16)
					var w := (0.05 + 0.15 * sin(t * PI)) * (1.0 + 0.25 * sin(t * 22.0))
					P.append([mid - side * w, mid + side * w, t])
				for q: Array in [[P[0][0], P[0][2]], [P[0][1], P[0][2]], [P[1][1], P[1][2]], [P[0][0], P[0][2]], [P[1][1], P[1][2]], [P[1][0], P[1][2]]]:
					st.set_color(Color(1, 1, 1, q[1])); st.set_normal(side.cross(Vector3.UP)); st.add_vertex(q[0])
		_made[key] = st.commit()
	return _made[key]

## Coral and kelp in one of the level's colours.
static func life(col: Color, sway := 0.10, glow := 0.35) -> ShaderMaterial:
	var key := "life%s%s" % [col, sway]
	if not _made.has(key):
		var m := ShaderMaterial.new()
		m.shader = load("res://render/life.gdshader")
		m.set_shader_parameter("base", col.darkened(0.62))
		m.set_shader_parameter("tip", col.lerp(Color.WHITE, 0.12))
		m.set_shader_parameter("sway", sway)
		m.set_shader_parameter("glow", glow)
		_made[key] = m
	return _made[key]

## Mushroom skin.
static func cap_skin(col: Color) -> ShaderMaterial:
	var key := "cap%s" % col
	if not _made.has(key):
		var m: ShaderMaterial = life(col, 0.02, 0.7).duplicate()
		m.set_shader_parameter("base", col.darkened(0.35))
		m.set_shader_parameter("fleck", 1.0)
		_made[key] = m
	return _made[key]

## Leaves on a string: green at the bough, alight at the tip.
static func strands(col: Color) -> ShaderMaterial:
	var key := "strands%s" % col
	if not _made.has(key):
		var m := ShaderMaterial.new()
		m.shader = load("res://render/life.gdshader")
		m.set_shader_parameter("base", Color(0.05, 0.16, 0.12).lerp(col, 0.14))
		m.set_shader_parameter("tip", col)
		m.set_shader_parameter("sway", 0.24)
		m.set_shader_parameter("glow", 1.5)
		_made[key] = m
	return _made[key]

static func ice() -> StandardMaterial3D:
	if not _made.has("ice"):
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.50, 0.74, 0.90)
		m.albedo_texture = Materials.tex("snow_02", "diff")
		m.normal_enabled = true
		m.normal_texture = Materials.tex("rock_face_03", "nor")
		m.normal_scale = 0.35
		m.uv1_triplanar = true
		m.uv1_scale = Vector3.ONE * 0.22
		m.roughness = 0.10
		m.metallic_specular = 0.8
		m.rim_enabled = true
		m.rim = 0.8
		m.rim_tint = 0.3
		m.emission_enabled = true
		m.emission = Color(0.06, 0.22, 0.36)
		m.emission_energy_multiplier = 0.55
		_made.ice = m
	return _made.ice

## A bunch of ice blades leaning away from each other.
static func spires(i: int) -> ArrayMesh:
	var key := "spire%d" % i
	if not _made.has(key):
		var r := RandomNumberGenerator.new()
		r.seed = 7 + i
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for k in r.randi_range(4, 7):
			var tall := r.randf_range(1.6, 5.2) * (1.0 if k else 1.3)
			var lean := Vector3(r.randf_range(-0.42, 0.42), 1, r.randf_range(-0.35, 0.35)).normalized()
			var foot := Vector3(lean.x * 2.4, -0.5, lean.z * 2.0)
			var u := lean.cross(Vector3.FORWARD).normalized()
			var v := lean.cross(u)
			var n := 5 + k % 2
			var rad := tall * r.randf_range(0.10, 0.15)
			var ring := []
			for j in n: ring.append((u * cos(TAU * j / n) + v * sin(TAU * j / n)) * rad * r.randf_range(0.75, 1.2))
			var peak := foot + lean * tall + u * rad * r.randf_range(-0.5, 0.5)
			for j in n:
				var a: Vector3 = ring[j]
				var b: Vector3 = ring[(j + 1) % n]
				var up := lean * tall * 0.72
				for x: Vector3 in [foot + a, foot + b * 0.8 + up, foot + b, foot + a, foot + a * 0.8 + up, foot + b * 0.8 + up, foot + a * 0.8 + up, peak, foot + b * 0.8 + up]:
					st.set_smooth_group(-1)
					st.add_vertex(x)
		st.generate_normals()
		_made[key] = st.commit()
	return _made[key]

## A wheel with teeth, spokes and a hub, facing the player.
static func gear(r: float, teeth: int, deep: float) -> ArrayMesh:
	var key := "gear%s %d %s" % [r, teeth, deep]
	if not _made.has(key):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var hi := r
		var lo := r - TAU * r / teeth * 0.42
		var hole := lo * 0.80
		var out := PackedVector2Array()
		for i in teeth:
			for k: Array in [[0.0, lo], [0.22, lo], [0.32, hi], [0.68, hi], [0.78, lo]]:
				out.append(Vector2.from_angle(TAU * (i + k[0]) / teeth) * k[1])
		var n := out.size()
		for i in n:
			var a := out[i]
			var b := out[(i + 1) % n]
			_slab(st, a, b, a.normalized() * hole, b.normalized() * hole, deep)
		for i in 6:
			var d := Vector2.from_angle(TAU * i / 6.0)
			var s := d.orthogonal() * r * 0.055
			_slab(st, d * hole * 1.02 - s, d * hole * 1.02 + s, d * r * 0.16 - s * 1.5, d * r * 0.16 + s * 1.5, deep * 0.6)
		for i in 24:
			var a := Vector2.from_angle(TAU * i / 24.0) * r * 0.22
			var b := Vector2.from_angle(TAU * (i + 1) / 24.0) * r * 0.22
			_slab(st, a, b, Vector2.ZERO, Vector2.ZERO, deep * 1.3)
		st.generate_normals()
		_made[key] = st.commit()
	return _made[key]

## A block with an outer edge a-b, an inner edge c-d, and a front and back.
static func _slab(st: SurfaceTool, a: Vector2, b: Vector2, c: Vector2, d: Vector2, deep: float) -> void:
	var z := deep * 0.5
	var A := [Vector3(a.x, a.y, z), Vector3(b.x, b.y, z), Vector3(c.x, c.y, z), Vector3(d.x, d.y, z)]
	var B := [Vector3(a.x, a.y, -z), Vector3(b.x, b.y, -z), Vector3(c.x, c.y, -z), Vector3(d.x, d.y, -z)]
	for t: Array in [[A[0], A[2], A[1]], [A[1], A[2], A[3]], [B[0], B[1], B[2]], [B[1], B[3], B[2]], [A[0], A[1], B[0]], [A[1], B[1], B[0]], [A[2], B[2], A[3]], [A[3], B[2], B[3]], [A[0], B[0], A[2]], [B[0], B[2], A[2]], [A[1], A[3], B[1]], [B[1], A[3], B[3]]]:
		st.set_smooth_group(-1)
		for v: Vector3 in t: st.add_vertex(v)

static func brass() -> ShaderMaterial:
	return Materials.stone("rusty_metal_02", 0.35, Color(1.15, 0.86, 0.52), false, true)

static func steel() -> ShaderMaterial:
	return Materials.stone("metal_plate_02", 0.4, Color(0.62, 0.60, 0.66), false, true)

## A mushroom taller than he is: a bent stem, a frill, and a cap whose edge glows.
static func mushroom(i: int) -> ArrayMesh:
	var key := "mushroom%d" % i
	if not _made.has(key):
		var r := RandomNumberGenerator.new()
		r.seed = 70 + i
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for k in ([1, 3, 1, 4, 2, 1][i % 6] as int):
			var at := Vector3.ZERO if k == 0 else Vector3(r.randf_range(-1.1, 1.1), 0, r.randf_range(-1.1, 1.1))
			var s := 1.0 if k == 0 else r.randf_range(0.3, 0.6)
			var tall := r.randf_range(1.6, 3.0) * s
			var wide := r.randf_range(0.8, 1.4) * s
			var high: float = [0.35, 0.75, 0.22][i % 3] * wide
			var lean := Vector3(r.randf_range(-0.35, 0.35), 0, r.randf_range(-0.2, 0.2)) * s
			var rows := [[0.20, -0.3, 0.0], [0.13, 0.25, 0.10], [0.10, 0.6, 0.2], [0.12, 0.93, 0.35]]      # radius, how far up, light
			for q in rows.size() - 1:
				_hoop(st, at + lean * rows[q][1] * rows[q][1] + Vector3(0, tall * rows[q][1], 0), at + lean * rows[q + 1][1] * rows[q + 1][1] + Vector3(0, tall * rows[q + 1][1], 0), rows[q][0] * wide * 1.3, rows[q + 1][0] * wide * 1.3, rows[q][2], rows[q + 1][2])
			var o := at + lean + Vector3(0, tall, 0)
			var cap := [[0.10, -0.06, 0.95], [0.55, -0.10, 0.80], [0.97, -0.16, 1.0], [1.0, -0.08, 1.0], [0.93, 0.18, 0.55], [0.74, 0.52, 0.42], [0.45, 0.84, 0.36], [0.16, 0.98, 0.34], [0.0, 1.0, 0.34]]      # gills, the lit rim, then over the top
			for q in cap.size() - 1:
				_hoop(st, o + Vector3(0, cap[q][1] * high, 0), o + Vector3(0, cap[q + 1][1] * high, 0), cap[q][0] * wide, cap[q + 1][0] * wide, cap[q][2], cap[q + 1][2], 26)
		st.index()
		st.generate_normals()
		_made[key] = st.commit()
	return _made[key]

static func _hoop(st: SurfaceTool, a: Vector3, b: Vector3, r0: float, r1: float, t0: float, t1: float, sides := 18) -> void:
	for k in sides:
		var p := Vector3(cos(TAU * k / sides), 0, sin(TAU * k / sides))
		var q := Vector3(cos(TAU * (k + 1) / sides), 0, sin(TAU * (k + 1) / sides))
		for x: Array in [[a + p * r0, t0], [a + q * r0, t0], [b + q * r1, t1], [a + p * r0, t0], [b + q * r1, t1], [b + p * r1, t1]]:
			st.set_color(Color(1, 1, 1, x[1])); st.add_vertex(x[0])

## The wood of a great old tree: a twisted trunk on spreading roots. Its hair is `willow_hair`.
static func willow(i: int) -> ArrayMesh:
	return _willow(i)[0]

static func willow_hair(i: int) -> ArrayMesh:
	return _willow(i)[1]

static func _willow(i: int) -> Array:
	var key := "willow%d" % i
	if not _made.has(key):
		var r := RandomNumberGenerator.new()
		r.seed = 110 + i
		var wood := SurfaceTool.new()
		wood.begin(Mesh.PRIMITIVE_TRIANGLES)
		var hair := SurfaceTool.new()
		hair.begin(Mesh.PRIMITIVE_TRIANGLES)
		var spine: Array[Vector3] = [Vector3(0, -0.5, 0)]
		for k in 7: spine.append(spine[-1] + Vector3(r.randf_range(-0.35, 0.35), 0.85, r.randf_range(-0.25, 0.25)))
		for k in 7: _limb(wood, spine[k], spine[k + 1], 0.75 * pow(0.80, k) + 0.12, 0.75 * pow(0.80, k + 1) + 0.12, k / 9.0, (k + 1) / 9.0, 14)
		for k in 7:      # roots
			var a := TAU * k / 7.0 + r.randf_range(-0.3, 0.3)
			var at := Vector3(0, 0.55, 0)
			for j in 5:
				var to := Vector3(cos(a), 0, sin(a)) * (0.55 + j * 0.42) + Vector3(0, 0.45 - j * 0.20 + sin(j * 1.9 + k) * 0.06, 0)
				_limb(wood, at, to, 0.34 * (1.0 - j / 5.5), 0.34 * (1.0 - (j + 1) / 5.5), 0.0, 0.0, 9)
				at = to
		for k in 11:      # boughs that arch over and let their hair down
			var a := k * 2.4 + r.randf_range(-0.3, 0.3)
			var at: Vector3 = spine[4 + k % 4]
			var out := Vector3(cos(a), 0, sin(a))
			var reach := r.randf_range(1.8, 3.4)
			for j in 6:
				var u := (j + 1) / 6.0
				var to: Vector3 = spine[4 + k % 4] + out * reach * u + Vector3(0, sin(u * 2.3) * 1.15, 0)
				_limb(wood, at, to, 0.17 * (1.0 - j / 7.0), 0.17 * (1.0 - (j + 1) / 7.0), 0.6, 0.7, 7)
				at = to
				if j < 1: continue
				for h in 13:
					var from := to + Vector3(r.randf_range(-0.35, 0.35), 0, r.randf_range(-0.35, 0.35))
					var long := r.randf_range(1.2, 3.6)
					var last := from
					for n in 5:
						var v := (n + 1) / 5.0
						var next := from + Vector3(sin(v * 2.0 + h) * 0.10, -long * v, cos(v * 2.4 + h) * 0.10) + out * 0.25 * v
						_limb(hair, last, next, 0.013, 0.013 if n < 4 else 0.034, maxf(v - 0.2, 0.0) * 0.8, v * 0.92, 3)
						last = next
		_made[key] = [wood.commit(), hair.commit()]
	return _made[key]

## Broken masonry from somewhere that no longer is: a pillar, an arch, a stair, a cracked slab.
static func ruin(i: int) -> ArrayMesh:
	var key := "ruin%d" % i
	if not _made.has(key):
		var r := RandomNumberGenerator.new()
		r.seed = 170 + i
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var bit := func(at: Vector3, size: Vector3, turn := Vector3.ZERO) -> void: st.append_from(CourseView.bevel(size, 0.05), 0, Transform3D(Basis.from_euler(turn), at))
		match i % 4:
			0:      # drums of a pillar, drifting apart
				var y := 0.0
				for k in 6:
					y += 0.52 + k * k * 0.035
					bit.call(Vector3(r.randf_range(-0.05, 0.05) * k, y, r.randf_range(-0.05, 0.05) * k), Vector3(0.86, 0.46, 0.86), Vector3(r.randf_range(-0.05, 0.05) * k, r.randf_range(0, 1.5), r.randf_range(-0.05, 0.05) * k))
				bit.call(Vector3.ZERO, Vector3(1.25, 0.4, 1.25))
			1:      # half an arch and the ghost of the other half
				for k in 11:
					var a := PI * k / 10.0
					var gone := maxf(k - 6.0, 0.0)
					bit.call(Vector3(cos(a) * 1.8 - gone * 0.12, 1.4 + sin(a) * 1.8 + gone * 0.22, 0) , Vector3(0.52, 0.50, 0.7) * (1.0 - gone * 0.07), Vector3(gone * 0.25, gone * 0.2, a))
				for k in 3: bit.call(Vector3(1.8, k * 0.55 - 0.1, 0), Vector3(0.56, 0.5, 0.74))
			2:      # a stair to nowhere
				for k in 8: bit.call(Vector3(k * 0.46 - 1.4, k * 0.36 + maxf(k - 4, 0) * 0.13, 0), Vector3(0.62, 0.24, 1.5 - maxf(k - 4, 0) * 0.2), Vector3(0, maxf(k - 4, 0) * 0.12, maxf(k - 5, 0) * 0.16))
			3:      # a great slab, split
				bit.call(Vector3(-0.42, 1.5, 0), Vector3(0.72, 3.4, 0.42), Vector3(0, 0, 0.06))
				bit.call(Vector3(0.46, 1.9, 0.05), Vector3(0.70, 2.7, 0.42), Vector3(0.05, 0.1, -0.09))
				bit.call(Vector3(0.62, 3.7, 0.1), Vector3(0.5, 0.45, 0.36), Vector3(0.4, 0.3, 0.6))
		_made[key] = st.commit()
	return _made[key]
